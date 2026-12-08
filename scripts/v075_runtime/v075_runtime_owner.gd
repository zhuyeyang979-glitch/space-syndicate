extends "res://scripts/v074_runtime/v074_runtime_owner.gd"
class_name V075RuntimeOwner

const MilitaryWithdrawalIdentity := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")
const ChapterRuntimeSetup := preload("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd")
const ChapterCommoditySupply := preload("res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd")
var _v076_chapter_start_contract: Dictionary = {}

const CommodityEconomyCore := preload("res://scripts/v076/economy/v076_commodity_runtime_core.gd")
const CommodityInstallBridge := preload("res://scripts/v076/economy/v076_commodity_install_authority_bridge.gd")
const CommodityNativeFacade := preload("res://scripts/v076/economy/v076_commodity_native_owner_facade.gd")
const CommodityCandidateProfile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const StandardCommodityCandidate := preload("res://scripts/v076/economy/v076_standard_commodity_candidate_contract.gd")
const CommoditySourceAdapter := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const CommodityWire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
var _v076_commodity_requested_setup: Dictionary = {}
var _v076_commodity_policy := "legacy_facility_proxy"
var _v076_commodity_session := ""
var _v076_commodity_core: RefCounted = null
var _v076_commodity_bridge: RefCounted = null
var _v076_commodity_facade: RefCounted = null
var _v076_commodity_facts_revision := 0
var _v076_commodity_world_tick := 0
var _v076_commodity_facts_dirty := false
var _v076_commodity_reservations: Dictionary = {}
var _v076_commodity_gdp_cache: Dictionary = {}

signal combat_presentation_receipt_ready(receipt: Dictionary)
signal deck_lifecycle_presentation_receipt_ready(receipt: Dictionary)
signal track_presentation_receipt_ready(receipt: Dictionary)
signal map_projection_capture_ready(sequence: int)

const CardDefinitionsV075 := preload(
	"res://scripts/v075/cards/v075_card_definition_registry.gd"
)
const ALPHA01_CONTENT_MANIFEST := preload(
	"res://resources/content/alpha01/alpha01_content_manifest.tres"
)
const PublicActionBatchCore := preload(
	"res://scripts/v075/runtime/v075_public_action_batch_core.gd"
)
const CombatCatalog := preload(
	"res://scripts/v075/combat/v075_combat_catalog.gd"
)
const CapabilityCatalog := preload(
	"res://scripts/v075/combat/v075_combat_capability_catalog.gd"
)
const MonsterAutonomyCore := preload(
	"res://scripts/v075/monster/v075_monster_autonomy_core.gd"
)
const MonsterArcMetric := preload("res://scripts/v076/monster/v076_integer_geodesic_metric_v1.gd")
const MonsterL1Codec := preload("res://scripts/v076/monster/v076_monster_l1_authority_codec_v1.gd")
const MonsterSourceCore := preload(
	"res://scripts/v075/monster/v075_monster_source_core.gd"
)
const CombatProjectionAdapter := preload(
	"res://scripts/v075/player/v075_combat_projection_adapter.gd"
)
const CombatAIAdapter := preload(
	"res://scripts/v075/ai/v075_combat_ai_adapter.gd"
)
const V074AIMapAdapter := preload(
	"res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd"
)
const CombatCandidate := preload(
	"res://scripts/v075/ai/v075_ai_combat_action_candidate_v1.gd"
)
const FacilityDamageBridge := preload(
	"res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd"
)
const RegionIntegrityProjection := preload(
	"res://scripts/v075/region/v075_derived_region_integrity_projection_v1.gd"
)
const RegionIntegrityStandardPolicy := preload(
	"res://scripts/v075/region/v075_region_integrity_standard_policy_v1.gd"
)
const RegionIntegrityPlanetAdapter := preload(
	"res://scripts/v075/region/v075_region_integrity_planet_presentation_adapter_v1.gd"
)
const FacilityDamageIntent := preload(
	"res://scripts/v075/combat/facility_combat_damage_intent_v1.gd"
)
const CombatTelemetryBridge := preload(
	"res://scripts/v075/telemetry/v075_combat_telemetry_bridge.gd"
)
const CombatPresentationConsumer := preload(
	"res://scripts/v075/presentation/v075_combat_presentation_consumer.gd"
)
const PresentationReceiptIdentity := preload(
	"res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd"
)
const V076StateCodec := preload(
	"res://scripts/v076/simulation/v076_authority_state_codec.gd"
)
const V076CombatDamageCore := preload(
	"res://scripts/v075/combat/v075_combat_damage_core.gd"
)
const MilitaryMissionCore := preload(
	"res://scripts/v075/military/v075_military_mission_core.gd"
)

const FacilityDamagePlanWorkerJob := preload("res://scripts/presentation/v076_facility_damage_plan_worker_job.gd")
const BatchMaintenancePending := preload("res://scripts/presentation/v076_batch_combat_maintenance_pending.gd")

const ManualMacroBoundary := preload("res://scripts/presentation/v076_manual_macro_boundary_continuation.gd")
var _v076_manual_macro: Callable = ManualMacroBoundary.create(self):
	set(_incoming):
		if not _v076_manual_macro.is_valid():
			_v076_manual_macro = ManualMacroBoundary.create(self)

func begin_v076_manual_macro_boundary(port: Node, intent_id: String, actor_id: String) -> Dictionary:
	return _v076_manual_macro.call("admit", {"port": port, "intent_id": intent_id, "actor": actor_id}) as Dictionary

func resume_v076_manual_macro_boundary(port: Node) -> Dictionary:
	return _v076_manual_macro.call("resume", {"port": port}) as Dictionary

func take_v076_manual_macro_boundary_receipt(port: Node) -> Dictionary:
	return _v076_manual_macro.call("take_receipt", {"port": port}) as Dictionary

func release_v076_manual_macro_boundary_after_fifo(port: Node) -> Dictionary:
	return _v076_manual_macro.call("fifo_complete", {"port": port}) as Dictionary

func close_v076_manual_macro_boundary_for_shutdown(port: Node) -> void:
	_v076_manual_macro.call("shutdown", {"port": port})

func manual_macro_boundary_snapshot() -> Dictionary:
	return _v076_manual_macro.call("status") as Dictionary

func manual_macro_boundary_metrics() -> Dictionary:
	return _v076_manual_macro.call("metrics") as Dictionary

func _v076_manual_original_piece(record: Dictionary) -> Dictionary:
	if not bool((_v076_manual_macro.call("owned", record) as Dictionary).get("owned", false)):
		return {"ok": false}
	match str(record.get("stage", "")):
		"original_finish":
			return {"ok": true, "receipt": super.finish_maintenance(str(record["actor"]))}
		"original_macro":
			_finish_macro_boundary()
		"owner_prepare":
			_v076_begin_batch_owner_prepare()
		"base_prepare":
			return {"ok": _v076_begin_batch_base_prepare()}
		"base_actor":
			_v076_begin_batch_base_actor(str(record["players"][int(record["actor_index"])]))
		"base_finish":
			_v076_begin_batch_base_finish()
		"owner_finish":
			return {"ok": _v076_begin_batch_owner_finish()}
		_:
			return {"ok": false}
	return {"ok": _phase != "failed"}


var _v076_macro_projection_flush_tick: int = 0
var _v076_batch_completion_armed: bool = false
var _v076_batch_maintenance: Callable = BatchMaintenancePending.create(self):
	set(_incoming):
		# Reflection cannot replace the owned producer or drop a live job.
		if _v076_batch_maintenance.is_valid() and bool((_v076_batch_maintenance.call("status") as Dictionary).get("active", false)):
			return
		_v076_batch_maintenance = BatchMaintenancePending.create(self)
var _v076_damage_plan_job: RefCounted = null
var _v076_damage_plan_lease: Dictionary = {}
var _v076_damage_plan_token: String = ""
var _v076_damage_plan_serial: int = 0
var _v076_damage_plan_authority_witness: PackedByteArray = PackedByteArray()
var _v076_monster_result_plan: Callable = _create_v076_monster_result_plan():
	set(_incoming):
		# Retain the sole private producer; no caller replaces its owned record.
		if not _v076_monster_result_plan.is_valid():
			_v076_monster_result_plan = _create_v076_monster_result_plan()

const MapProjectionWorkerJob := preload("res://scripts/presentation/v076_map_projection_worker_job.gd")
const SnapshotTail := preload("res://scripts/presentation/v076_player_snapshot_tail.gd")
const PublicDbgMonster := preload("res://scripts/presentation/v076_public_dbg_monster_arrangement.gd")
const FrozenNativeContext := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const PrimitiveProfileMerge := preload("res://scripts/presentation/v076_primitive_operation_profile_merge.gd")
var _v076_tail_capture_active := false
var _v076_tail_capture_inputs: Dictionary = {}


var _v076_projection_port: Node
var _v076_projection_scope := false
var _v076_military_projection_continuation: Dictionary = {}
var _v076_projection_session := ""
var _v076_projection_sequence := 0
var _v076_projection_records: Dictionary = {}
var _v076_projection_order: Array[int] = []
const V076_MAP_WORKER_MAX_IN_FLIGHT := 2
var _v076_projection_job_start_frame := -1
var _v076_last_published_projection: Dictionary = {}
var _v076_last_published_sun := Vector3.ZERO
var _v076_projection_capture_failure := ""
var _v076_capture_cache_metadata: Dictionary = {}

const V075_RULESET_ID := "v0.7.5"
const V075_SAMPLE_MODE_ID := "NEW_V075_GAME"
const V075_CONSTITUTION_ID := "space_syndicate.v075.complete"
const V075_CARD_CAPACITY := 10
const V075_CUTOVER_DOMAIN_COUNT := 29
const V075_TRACK_ACQUISITION_POLICY_ID := (
	"v075.economy_dominant_combat_opportunity_v1"
)
const V075_COMBAT_ACQUISITION_PERIOD := 4
const V075_COMBAT_ACQUISITION_MAX_PER_PERIOD := 1
const V075_INITIAL_FACILITY_ACQUISITIONS_BEFORE_COMBAT := 0
const V075_FACILITY_ACQUISITIONS_BETWEEN_COMBAT := 3
const V075_AUTO_ACTION_LIMIT := 5
const FACILITY_EFFECT_WITNESS_SCHEMA := "V075FacilityEffectCommitWitnessV1"
const FACILITY_EFFECT_WITNESS_FIELDS := [
	"schema",
	"input_fingerprint",
	"outcome_class",
	"receipt_fingerprint",
]
const FACILITY_EFFECT_OUTCOMES := ["committed", "fizzled"]
const FACILITY_EFFECT_PROCESSED_FIELDS := ["fingerprint", "receipt"]
const V076_PRIVATE_SKILL_BUNDLE_CONTRACT := (
	"V076AuthorizedPrivateMonsterSkillBundleV1"
)
const V076_PRIVATE_SKILL_BUNDLE_FIELDS := [
	"schema_version",
	"contract_id",
	"actor_id",
	"source_instance_id",
	"source_generation",
	"skill_definition_id",
	"parameters",
	"target_request_fingerprint",
	"authorization_fingerprint",
]

const V075_MONSTER_UPGRADE_COHORT_MODULUS := 3
const V075_MONSTER_UPGRADE_COHORT_BUCKET := 0
const V075_TRACK_REFILL_MODE_ID := "shared_scroll_vacancy"
const V075_TRACK_SLOW_SUSHI_MOTION := true
const V075_TRACK_IMMEDIATE_REFILL_ON_ACQUISITION := false
const PLAYTEST_PACE_MULTIPLIERS := [0, 1, 2, 4]
const V076_AI_OBSERVATION_ALLOWED_FIELDS := [
	"ruleset_id",
	"actor_id",
	"phase",
	"batch_number",
	"canonical_observation",
	"legal_actions",
	"public_roster",
	"public_history",
	"self_is_local_human",
	"combat_private_facts",
	"combat_public_facts",
	"combat_candidates",
	"monster_mode_capabilities",
	"military_mission_capabilities",
	"combat_hidden_info_violation_count",
]
const V076_AI_OBSERVATION_EXTRA_FORBIDDEN_FIELDS := [
	"opponent_hand",
	"opponent_hands",
	"other_hand",
	"other_player_hand",
	"private_plan",
	"private_plans",
	"private_queue",
	"private_queues",
	"hidden_order",
]
const CARD_ACTION_LIFECYCLE_ID := (
	"v075.combat.queue_resolve_personal_discard"
)
const COMBAT_OWNER_METHODS := [
	"initialize",
	"cleanup_failed_initialization",
	"begin_initialization_transaction",
	"begin_batch",
	"set_phase",
	"prebind_monster_card_action",
	"resolve_monster_card_action",
	"build_military_lock",
	"resolve_military_action",
	"begin_public_receipt",
	"complete_public_receipt",
	"request_private_skill",
	"resolve_private_skill_safe_boundary",
	"plan_autonomy",
	"resolve_autonomy",
	"public_monsters",
	"owner_private_skill_zone",
	"projection_authority_for_viewer",
	"capture_checkpoint",
	"rollback_checkpoint",
	"debug_snapshot",
]
const COMBAT_TELEMETRY_METHODS := [
	"consume_public_receipt",
	"consume_public_cue",
	"recent_events",
	"reset_for_new_match",
	"debug_snapshot",
]
const PUBLIC_COMBAT_FIELDS := [
	"public_effect_id",
	"source_public_name",
	"source_instance_id",
	"source_generation",
	"source_rank",
	"monster_family_id",
	"monster_card_mode",
	"old_rank",
	"new_rank",
	"refresh_percent",
	"hp_before",
	"hp_after",
	"armor_before",
	"armor_after",
	"preferred_industry_color",
	"movement_profile",
	"movement_id",
	"trample_region_receipt_id",
	"start_region_id",
	"destination_region_id",
	"region_id",
	"target_region_id",
	"target_facility_id",
	"target_monster_source_instance_id",
	"target_kind",
	"ordered_region_path",
	"distance_milli_arc",
	"route_sha256",
	"total_distance_mu",
	"eta_ticks",
	"region_damage_budget",
	"allocated_damage",
	"unallocated_damage",
	"damage_amount",
	"damage_before",
	"damage_after",
	"max_hp",
	"destroyed",
	"facility_type",
	"military_tier",
	"task_kind",
	"outcome",
	"status",
	"reason_code",
	"public_summary",
	"public_presentation_key",
	"effect_summary_key",
	"armor_absorbed",
	"status_changes",
	"facility_damage_receipt_ids",
	"facility_damage_state",
]

var _combat_owner: Node
var _combat_projection_adapter: RefCounted = CombatProjectionAdapter.new()
var _combat_ai_adapter: RefCounted = CombatAIAdapter.new()
var _combat_initialized := false
var _combat_autonomy_completed_batch_id := ""
var _combat_public_receipt_count := 0
var _combat_facility_damage_receipt_count := 0
var _combat_facility_damage_fizzle_count := 0
var _combat_private_skill_request_count := 0
var _private_skill_submission_entry_count := 0
var _combat_monster_purchase_count := 0
var _combat_military_purchase_count := 0
var _combat_first_monster_purchase_batch := -1
var _combat_first_military_purchase_batch := -1
var _combat_ai_private_skill_count := 0
var _combat_ai_military_region_count := 0
var _combat_ai_military_monster_count := 0
var _combat_ai_invalid_target_count := 0
var _processed_facility_damage_intents: Dictionary = {}
var _facility_effect_commit_witness: Dictionary = {}
var _facility_effect_attempt_count := 0
var _facility_effect_replay_count := 0
var _facility_effect_duplicate_commit_count := 0
var _facility_effect_identity_collision_count := 0
var _facility_effect_orphan_replay_count := 0
var _facility_damage_bridge_state: Dictionary = {}
var _combat_telemetry_bridge: Object = CombatTelemetryBridge.new()
var _combat_presentation_consumer: Node
var _combat_public_history: Array = []
var _combat_request_sequence := 0
var _presentation_identity_rejection_count := 0
var _v075_acquisition_opportunities: Dictionary = {}
var _v075_acquisition_facility_count: Dictionary = {}
var _v075_acquisition_monster_count: Dictionary = {}
var _v075_acquisition_military_count: Dictionary = {}
var _v075_acquisition_deferred_count: Dictionary = {}
var _v075_acquisition_last_domain: Dictionary = {}
var _v075_acquisition_facility_since_combat: Dictionary = {}
var _v075_acquisition_last_combat_opportunity: Dictionary = {}
var _v075_acquisition_hook_count := 0
var _v075_acquisition_rejection_count := 0
var _v075_acquisition_no_mutation_violation_count := 0
var _v075_submission_rollback_count := 0
var _v075_public_card_identity_rejection_count := 0
var _v075_submission_legal_actions_cache: Dictionary = {}
var _v075_submission_card_cache: Dictionary = {}
var _v075_ai_submission_asset_preview_cache: Dictionary = {}
var _v075_filter_hand_reader: Callable
var _v075_filter_asset_reader: Callable
var _v076_ai_available_read_scope_enabled: bool = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER") == "1"
var _v076_ai_available_read_scope: Dictionary = {}
var _v076_ai_available_read_record: Dictionary = {}
var _v075_track_projection_cache: Dictionary = {}
var _v075_public_facility_slots_cache: Array = []
var _v075_snapshot_generation := 0
var _v075_player_snapshot_cache_by_viewer: Dictionary = {}
var _v075_debug_snapshot_cache: Dictionary = {}
var _v075_ai_public_action_by_actor: Dictionary = {}
var _v075_ai_observation_count_by_actor: Dictionary = {}
var _v075_ai_observation_witness_by_actor: Dictionary = {}
var _v075_ai_observation_witness_sequence := 0
var _v075_ai_public_action_sequence := 0
var _v076_projection_flush_scheduled := false
var _v076_last_track_advance_msec := -1
var _v076_last_track_advance_sequence := -1
var _v076_track_presentation_receipt_count := 0
var _v076_last_track_presentation_receipt_id := ""
var _v076_production_asset_reservations: Dictionary = {}
var _v076_last_asset_consequence_witness: Dictionary = {}
var _v076_production_military_submission_by_uid: Dictionary = {}
var _v076_military_consequence_fingerprint_by_id: Dictionary = {}
var _v076_asset_consequence_projection_count := 0
var _v076_asset_consequence_projection_failure_count := 0
var _v076_asset_consequence_duplicate_suppression_count := 0
var _v076_military_consequence_presentation_count := 0
var _v076_military_consequence_duplicate_count := 0
var _v076_military_consequence_collision_count := 0
var _v076_monster_production_adapter: Node
var _v076_monster_production_receipt_fingerprint_by_id: Dictionary = {}
var _v076_monster_production_commit_count := 0
var _v076_monster_production_duplicate_count := 0
var _v076_monster_production_collision_count := 0
var _v076_deck_lifecycle_receipt_count := 0
var _v076_deck_lifecycle_receipt_ids: Dictionary = {}
var _v076_deck_lifecycle_duplicate_count := 0
var _v076_deck_lifecycle_collision_count := 0
var _v076_deck_lifecycle_lineage_failure_count := 0
var _new_game_transaction_stage := "idle"
var _new_game_transaction: Dictionary = {}
var _new_game_publication_count := 0
var _new_game_abort_count := 0
var _new_game_cleanup_failure_count := 0
var _new_game_initialization_attempt_sequence := 0
var _new_game_publication_stage_authority: Callable = Callable()
var _new_game_publication_stage_authority_required := false
var _playtest_pace_multiplier := 1


func set_playtest_pace_multiplier(multiplier: int) -> Dictionary:
	if multiplier not in PLAYTEST_PACE_MULTIPLIERS:
		return {
			"accepted": false,
			"reason_code": "playtest_pace_multiplier_invalid",
		}
	_playtest_pace_multiplier = multiplier
	_invalidate_v075_snapshot_caches()
	return {
		"accepted": true,
		"reason_code": "playtest_pace_multiplier_applied",
		"multiplier": _playtest_pace_multiplier,
	}


func playtest_pace_multiplier() -> int:
	return _playtest_pace_multiplier


func human_decision_snapshot() -> Dictionary:
	var match_started := not _match_id.is_empty()
	var decision_required := false
	var reason_code := "no_human_decision"
	if match_started and _phase == "submission":
		decision_required = not bool(
			_locked_by_player.get(_local_player_id, false)
		)
		if decision_required:
			reason_code = "local_submission_decision_required"
	elif match_started and _phase == "maintenance":
		decision_required = not bool(
			_maintenance_done.get(_local_player_id, false)
		)
		if decision_required:
			reason_code = "local_maintenance_decision_required"
	return {
		"schema": "V076HumanDecisionPacingSnapshotV1",
		"match_started": match_started,
		"phase": _phase,
		"decision_required": decision_required,
		"reason_code": reason_code,
		"terminal": _phase in ["settled", "failed"],
		"reads_local_decision_state_only": true,
		"writes_authority": false,
	}


func presentation_authority_guard_snapshot() -> Dictionary:
	var dbg_authority_by_player: Dictionary = {}
	var dbg_sources_valid := true
	for player_id in _player_ids:
		var dbg_core: Variant = _dbg_by_player.get(player_id)
		if dbg_core == null or not dbg_core.has_method("core_authority_snapshot"):
			dbg_sources_valid = false
			continue
		var dbg_snapshot := dbg_core.call("core_authority_snapshot") as Dictionary
		if dbg_snapshot.is_empty():
			dbg_sources_valid = false
			continue
		dbg_authority_by_player[player_id] = (
			PresentationReceiptIdentity.canonical_sha256(dbg_snapshot)
		)

	var track_authority: Dictionary = {}
	var track_source_valid := _track_core == null and _match_id.is_empty()
	if _track_core != null and _track_core.has_method("core_authority_snapshot"):
		track_authority = _track_core.call("core_authority_snapshot") as Dictionary
		track_source_valid = not track_authority.is_empty()

	var authority_state := {
		"match_id": _match_id,
		"seed": _seed,
		"phase": _phase,
		"batch_number": _batch_number,
		"submission_identity_sequence": _submission_identity_sequence,
		"clock_msec": _clock_msec,
		"opened_at_msec": _opened_at_msec,
		"submission_deadline_msec": _submission_deadline_msec,
		"player_ids": _player_ids.duplicate(),
		"local_player_id": _local_player_id,
		"hidden_order": _hidden_order.duplicate(),
		"dbg_authority_by_player": dbg_authority_by_player,
		"cash_by_player": _cash_by_player.duplicate(true),
		"track_authority_sha256": (
			PresentationReceiptIdentity.canonical_sha256(track_authority)
		),
		"asset_state": _asset_state.duplicate(true),
		"asset_balances": _asset_balances.duplicate(true),
		"facility_state": _facility_state.duplicate(true),
		"facility_slots": _facility_slots.duplicate(true),
		"solar_state": _solar_state.duplicate(true),
		"region_sunlit": _region_sunlit.duplicate(true),
		"queued_by_player": _queued_by_player.duplicate(true),
		"locked_by_player": _locked_by_player.duplicate(true),
		"maintenance_done": _maintenance_done.duplicate(true),
		"public_history": _public_history.duplicate(true),
		"public_progress_points": _public_progress_points,
		"final_settlement": _final_settlement.duplicate(true),
		"combat_public_history": _combat_public_history.duplicate(true),
		"processed_facility_damage_intents": (
			_processed_facility_damage_intents.duplicate(true)
		),
		"facility_effect_commit_witness": (
			_facility_effect_commit_witness.duplicate(true)
		),
		"facility_damage_bridge_state": (
			_facility_damage_bridge_state.duplicate(true)
		),
		"v076_production_asset_reservations": (
			_v076_production_asset_reservations.duplicate(true)
		),
		"v076_production_military_submission_by_uid": (
			_v076_production_military_submission_by_uid.duplicate(true)
		),
		"v076_military_consequence_fingerprint_by_id": (
			_v076_military_consequence_fingerprint_by_id.duplicate(true)
		),
		"v076_monster_production_receipt_fingerprint_by_id": (
			_v076_monster_production_receipt_fingerprint_by_id.duplicate(true)
		),
		"v076_deck_lifecycle_receipt_ids": (
			_v076_deck_lifecycle_receipt_ids.duplicate(true)
		),
		"new_game_transaction_stage": _new_game_transaction_stage,
		"new_game_transaction": _new_game_transaction.duplicate(true),
		"new_game_publication_count": _new_game_publication_count,
		"new_game_abort_count": _new_game_abort_count,
		"new_game_cleanup_failure_count": _new_game_cleanup_failure_count,
		"new_game_initialization_attempt_sequence": (
			_new_game_initialization_attempt_sequence
		),
		"playtest_pace_multiplier": _playtest_pace_multiplier,
	}
	var state_sha256 := PresentationReceiptIdentity.canonical_sha256(
		authority_state
	)
	return {
		"schema": "V076RuntimePresentationAuthorityGuardV1",
		"component_id": "V075RuntimeOwner",
		"valid": (
			state_sha256.length() == 64
			and dbg_sources_valid
			and track_source_valid
		),
		"match_id": _match_id,
		"phase": _phase,
		"batch_number": _batch_number,
		"player_authority_count": dbg_authority_by_player.size(),
		"track_authority_present": track_source_valid,
		"state_sha256": state_sha256,
		"card_zone_state_sha256": (
			PresentationReceiptIdentity.canonical_sha256(
				dbg_authority_by_player
			)
		),
		"track_state_sha256": (
			PresentationReceiptIdentity.canonical_sha256(track_authority)
		),
		"facility_state_sha256": (
			PresentationReceiptIdentity.canonical_sha256({
				"state": _facility_state,
				"slots": _facility_slots,
				"damage": _facility_damage_bridge_state,
			})
		),
		"settlement_state_sha256": (
			PresentationReceiptIdentity.canonical_sha256(
				_final_settlement
			)
		),
		"contains_private_values": false,
		"writes_authority": false,
	}


var _v076_time_kernel: Node = null
var _v076_boundary_leaf_profile_enabled: bool = OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE") == "1"
# Optional bounded timing trace attached only by the rollover diagnostic.
var _v076_boundary_hand_spans: Variant = null
var _v076_world_time_enabled := false
var _v076_last_committed_tick := 0
var _v076_ai_pending_state: Dictionary = {}
var _v076_ai_pending_lane_active := false


func enable_v076_world_time(kernel: Node) -> Dictionary:
	if _v076_world_time_enabled or not is_instance_valid(kernel) or kernel.get_script() != preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd") or _match_id.is_empty() or _phase != "submission":
		return _reject_action("v076_world_time_binding_invalid")
	var capture := kernel.call("capture_snapshot") as Dictionary
	if not bool(capture.get("accepted", false)):
		return _reject_action("v076_world_time_initial_capture_failed")
	var domains: Array = ((capture.get("snapshot", {}) as Dictionary).get("domain_states", {}) as Dictionary).keys()
	domains.sort()
	var enabled := kernel.call("enable_world_time", _match_id, domains) as Dictionary
	if not bool(enabled.get("accepted", false)):
		return _reject_action("v076_world_time_profile_rejected")
	for actor_id in _player_ids:
		var dbg := _dbg_by_player.get(actor_id) as RefCounted
		if dbg == null or not bool((dbg.call("bind_maintenance_clock_v1", kernel, _match_id) as Dictionary).get("bound", false)):
			return _reject_action("v076_dbg_maintenance_clock_binding_failed")
	_v076_time_kernel = kernel
	_v076_world_time_enabled = true
	_v076_last_committed_tick = 0
	return {"accepted": true, "reason_code": "v076_world_time_bound"}


func run_accelerated_until_settled(max_steps: int = 2000) -> Dictionary:
	if not _v076_world_time_enabled:
		return super.run_accelerated_until_settled(max_steps)
	if not _match_id.is_empty() and _phase == "settled":
		return {"accepted": true, "reason_code": "sample_match_completed",
			"steps": 0, "phase": _phase, "final_settlement": _final_settlement.duplicate(true),
			"debug": debug_snapshot(), "advance_failure": {}}
	if _match_id.is_empty() or _playtest_pace_multiplier == 0:
		return _reject_action("v076_accelerated_run_not_available")
	var prior_accelerated := _accelerated
	var prior_automate := _automate_local_human
	var prior_coalesced := _projection_emit_coalesced
	_accelerated = true
	_automate_local_human = true
	_projection_emit_coalesced = true
	var steps := 0
	var advance_failure: Dictionary = {}
	while _phase not in ["settled", "failed"] and steps < max_steps and advance_failure.is_empty():
		for _tick in range(150):
			if _phase in ["settled", "failed"]:
				break
			var advanced := _v076_time_kernel.call("advance_ticks", 1) as Dictionary
			if not bool(advanced.get("accepted", false)) or int(advanced.get("advanced_tick_count", 0)) != 1:
				advance_failure = advanced
				break
		steps += 1
	_accelerated = prior_accelerated
	_automate_local_human = prior_automate
	_projection_emit_coalesced = prior_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced:
		_projection_emit_pending = false
		_emit_local_state()
	return {"accepted": _phase == "settled" and advance_failure.is_empty(),
		"reason_code": "sample_match_completed" if _phase == "settled" and advance_failure.is_empty() else "sample_match_step_limit_reached" if advance_failure.is_empty() else "v076_accelerated_kernel_advance_failed",
		"steps": steps, "phase": _phase, "final_settlement": _final_settlement.duplicate(true),
		"debug": debug_snapshot(), "advance_failure": advance_failure}


func can_v076_pend_submission_tick() -> bool:
	return _v076_world_time_enabled and _phase == "submission" \
		and not _ai_submission_started and not _v076_commodity_enabled() \
		and _v076_ai_pending_state.is_empty()


func can_v076_pend_batch_maintenance_tick() -> bool:
	if not Thread.is_main_thread() or not _v076_world_time_enabled \
			or get_script() != (V075RuntimeOwner as Script) or not _combat_initialized \
			or OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING") != "1":
		return false
	# Request before expiry as well: the next committed Tick can be the first
	# expired one. Resolving retains its original incomplete-autonomy gate.
	if _phase == "resolving":
		if _combat_autonomy_completed_batch_id == _batch_id():
			return false
	elif _phase != "maintenance":
		return false
	return bool((_v076_batch_maintenance.call("qualified") as Dictionary).get("accepted", false))


func consume_v076_committed_tick_batch_pending(port: Node, tick: int) -> Dictionary:
	if port != _v076_projection_port:
		return {"accepted": false, "reason_code": "batch_maintenance_port_invalid"}
	if not can_v076_pend_batch_maintenance_tick() or not bool(_v076_time_kernel.get("_tick_consumer_active")) \
		or not bool(_v076_time_kernel.get("_tick_consumer_pending_mode")):
		return consume_v076_committed_tick(tick)
	_v076_batch_completion_armed = true
	var consumed: Dictionary = consume_v076_committed_tick(tick)
	_v076_batch_completion_armed = false
	return consumed


func v076_batch_maintenance_waiting_for_plan() -> bool:
	return bool((_v076_batch_maintenance.call("status") as Dictionary).get("pending", false))


func close_v076_batch_maintenance_for_shutdown(port: Node) -> void:
	if port == _v076_projection_port:
		_v076_batch_maintenance.call("close", {"port": port})
		_v076_batch_completion_armed = false


func consume_v076_committed_tick_pending(port: Node, tick: int) -> Dictionary:
	if port != _v076_projection_port:
		return {"accepted": false, "reason_code": "pending_submission_boundary_invalid"}
	if not can_v076_pend_submission_tick():
		return consume_v076_committed_tick(tick) # Drain may have changed the phase.
	_v076_ai_pending_lane_active = true
	return consume_v076_committed_tick(tick)


func resume_v076_committed_tick_pending(port: Node, tick: int) -> Dictionary:
	if port == _v076_projection_port and bool((_v076_batch_maintenance.call("status") as Dictionary).get("active", false)):
		if tick != _v076_last_committed_tick:
			return {"accepted": false, "reason_code": "batch_maintenance_tick_changed"}
		var started_usec: int = Time.get_ticks_usec()
		var resumed: Dictionary = _v076_batch_maintenance.call("resume") as Dictionary
		_record_combat_projection_performance("consume_committed_tick_total", Time.get_ticks_usec() - started_usec)
		return {"accepted": bool(resumed.get("accepted", false)), "reason_code": str(resumed.get("reason_code", "v076_runtime_tick_consumed")),
			"current_tick": tick, "phase": _phase, "consumer_pending": bool(resumed.get("pending", false))}
	if port != _v076_projection_port or not _v076_ai_pending_lane_active \
		or _v076_ai_pending_state.is_empty() or tick != _v076_last_committed_tick \
		or tick != int(_v076_time_kernel.call("current_tick")) \
		or _v076_ai_pending_state.get("match_id") != _match_id \
		or int(_v076_ai_pending_state.get("batch", -1)) != _batch_number \
		or int(_v076_ai_pending_state.get("clock", -1)) != _clock_msec:
		return {"accepted": false, "reason_code": "pending_submission_cursor_invalid"}
	var started := Time.get_ticks_usec()
	_v076_process_submission_one_step()
	_record_combat_projection_performance("consume_committed_tick_total", Time.get_ticks_usec() - started)
	return {"accepted": _phase != "failed", "reason_code": "v076_runtime_tick_consumed",
		"current_tick": tick, "phase": _phase, "consumer_pending": _v076_ai_pending_lane_active}


func _v076_finish_pending_submission() -> void:
	var was_coalesced := bool(_v076_ai_pending_state.get("was_coalesced", false))
	_v076_ai_pending_lane_active = false
	_v076_ai_pending_state = {}
	_projection_emit_coalesced = was_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced \
		and not _v076_projection_flush_scheduled:
		_v076_projection_flush_scheduled = true
		get_tree().create_timer(0.05).timeout.connect(_flush_v076_coalesced_projection)


func _v076_process_submission_one_step() -> void:
	if _v076_ai_pending_state.is_empty():
		_ai_submission_started = true
		var actors: Array[String] = []
		for player_id in _player_ids:
			if player_id != _local_player_id:
				actors.append(player_id)
		if _automate_local_human:
			actors.append(_local_player_id) # Original local automation comes LAST.
		_v076_ai_pending_state = {"match_id": _match_id, "tick": _v076_last_committed_tick,
			"batch": _batch_number, "clock": _clock_msec, "actors": actors,
			"actor_index": 0, "step": "actor_begin", "was_coalesced": _projection_emit_coalesced}
		_projection_emit_coalesced = true
	var continuation := _v076_ai_pending_state
	var actor_id := str(continuation.get("actor_id", ""))
	var step := str(continuation["step"])
	var started := Time.get_ticks_usec()
	var section := ""
	var rejected: Dictionary = {}
	match step:
		"actor_begin":
			var actors := continuation["actors"] as Array
			var actor_index := int(continuation["actor_index"])
			if actor_index >= actors.size():
				continuation["step"] = "submission_tail"
				return
			actor_id = str(actors[actor_index])
			continuation["actor_id"] = actor_id
			continuation["cpu_usec"] = 0
			var stage_elapsed: Dictionary = {}
			for stage in V076_LEGACY_AI_PROFILE_STAGES:
				stage_elapsed[stage] = 0
			continuation["stage_elapsed"] = stage_elapsed
			continuation["action_index"] = 0
			continuation["observation"] = {}
			continuation["legal"] = []
			continuation["result"] = {"accepted": true, "reason_code": "submission_already_locked"}
			continuation["step"] = "actor_finish" if bool(_locked_by_player.get(actor_id, false)) else "private_skill"
		"private_skill":
			section = "ai_legacy_private_skill"
			var requested: Dictionary = _auto_request_private_skill(actor_id, true)
			if bool(requested.get("pending", false)):
				continuation["private_skill_plan_token"] = str(requested.get("plan_token", ""))
				continuation["step"] = "private_skill_wait"
			else:
				continuation["step"] = "acquire" if (_queued_by_player.get(actor_id, []) as Array).is_empty() else "lock"
		"private_skill_wait":
			section = "ai_legacy_private_skill"
			var completed: Dictionary = _v076_monster_result_plan.call("resume_private", {
				"port": _v076_projection_port, "tick": _v076_last_committed_tick,
				"plan_token": str(continuation.get("private_skill_plan_token", "")),
			}) as Dictionary
			if bool(completed.get("accepted", false)) and bool(completed.get("pending", false)):
				pass # Flow polls an unfinished pure producer once per render.
			elif bool(completed.get("accepted", false)) and completed.get("consumer_result") is Dictionary:
				_v076_complete_auto_private_skill(completed.get("consumer_result") as Dictionary)
				continuation.erase("private_skill_plan_token")
				continuation["step"] = "acquire" if (_queued_by_player.get(actor_id, []) as Array).is_empty() else "lock"
			else:
				rejected = completed
		"acquire":
			section = "ai_legacy_acquire"
			var acquisition := _auto_acquire_track_item(actor_id)
			if not bool(acquisition.get("accepted", false)):
				_v075_record_ai_public_action(actor_id, "PASS_NO_ACQUISITION", str(acquisition.get("reason_code", "acquisition_rejected")))
				rejected = acquisition
			else:
				continuation["step"] = "observation"
		"observation":
			section = "ai_legacy_observation"
			var observation := ai_observation(actor_id)
			if observation.is_empty():
				_v075_record_ai_public_action(actor_id, "PASS_OBSERVATION_FAILED", "canonical_ai_observation_failed")
				rejected = {"accepted": false, "reason_code": "canonical_ai_observation_failed", "actor_id": actor_id}
			else:
				_v075_ai_observation_count_by_actor[actor_id] = int(_v075_ai_observation_count_by_actor.get(actor_id, 0)) + 1
				continuation["observation"] = observation
				continuation["step"] = "witness"
		"witness":
			section = "ai_legacy_observation_witness"
			_v075_record_ai_observation_witness(actor_id, continuation["observation"] as Dictionary)
			continuation["step"] = "legal_query"
		"legal_query":
			section = "ai_legacy_legal_query"
			var observed_actions := (continuation["observation"] as Dictionary).get("legal_actions", []) as Array
			var queried := _auto_legal_actions(actor_id)
			var legal: Array = []
			for option_variant in queried:
				if not option_variant is Dictionary:
					continue
				var option := option_variant as Dictionary
				var domain := str(option.get("action_domain", "facility"))
				if domain in ["monster", "military"] or _v075_observed_option_matches(option, observed_actions):
					legal.append(option.duplicate(true))
			continuation["legal"] = legal
			continuation["step"] = "available"
		"available":
			section = "ai_legacy_available"
			if int(continuation["action_index"]) >= V075_AUTO_ACTION_LIMIT:
				continuation["step"] = "lock"
			else:
				var queue := _queued_by_player.get(actor_id, []) as Array
				var available := _auto_available_actions(actor_id, queue, continuation["legal"] as Array)
				continuation["available"] = available
				continuation["step"] = "lock" if available.is_empty() else "preference"
		"preference":
			section = "ai_legacy_preference"
			var preferred := _preferred_v075_ai_action(continuation["available"] as Array, actor_id)
			continuation["preferred"] = preferred
			continuation["step"] = "lock" if preferred.is_empty() else "queue_commit"
		"queue_commit":
			section = "ai_legacy_queue_commit"
			var preferred := continuation["preferred"] as Dictionary
			var domain := str(preferred.get("action_domain", "facility"))
			var queue_receipt := _v076_commit_auto_card_action(actor_id, preferred)
			continuation["queue_receipt"] = queue_receipt
			if not bool(queue_receipt.get("accepted", false)):
				_combat_ai_invalid_target_count += 1
				_v075_record_ai_public_action(actor_id, "PASS_COMMIT_REJECTED", str(queue_receipt.get("reason_code", "commit_rejected")), domain)
				rejected = queue_receipt
			else:
				continuation["step"] = "public_receipt"
		"public_receipt":
			section = "ai_legacy_public_receipt"
			var preferred := continuation["preferred"] as Dictionary
			var domain := str(preferred.get("action_domain", "facility"))
			_v075_record_ai_public_action(actor_id, "PUBLIC_CARD_QUEUED" if domain == "facility" else "PRIVATE_DIRECT_ACTION_QUEUED", str((continuation["queue_receipt"] as Dictionary).get("reason_code", "queued")), domain, true)
			if str(preferred.get("action_domain", "")) == "military":
				if str(preferred.get("task_kind", "")) == "assault_region":
					_combat_ai_military_region_count += 1
				else:
					_combat_ai_military_monster_count += 1
			continuation["action_index"] = int(continuation["action_index"]) + 1
			continuation["step"] = "available"
		"lock":
			section = "ai_legacy_lock"
			var locked := lock_player_submission(actor_id)
			continuation["result"] = locked
			if bool(locked.get("accepted", false)) and (_queued_by_player.get(actor_id, []) as Array).is_empty():
				_v075_record_ai_public_action(actor_id, "PASS_NO_LEGAL_CARD", "no_legal_public_card")
				_emit_local_state()
			if not bool(locked.get("accepted", false)):
				rejected = locked
			else:
				continuation["step"] = "actor_finish"
		"actor_finish":
			var cpu_usec := int(continuation["cpu_usec"])
			_record_combat_projection_performance("ai_legacy_queue_total", cpu_usec)
			_v076_consume_ai_actor_traces.append({"match_sha256": _match_id.sha256_text(),
				"actor_seat": _player_ids.find(actor_id), "actor_is_local": actor_id == _local_player_id,
				"tick": continuation["tick"], "batch_before": continuation["batch"], "batch_after": _batch_number,
				"phase_before": "submission", "phase_after": _phase,
				"accepted": true, "elapsed_usec": cpu_usec,
				"stage_elapsed_usec": (continuation["stage_elapsed"] as Dictionary).duplicate(true)})
			if _v076_consume_ai_actor_traces.size() > V076_CONSUME_PROFILE_TRACE_CAPACITY:
				_v076_consume_ai_actor_traces.pop_front()
				_v076_consume_ai_actor_omitted_count += 1
			continuation["actor_index"] = int(continuation["actor_index"]) + 1
			continuation["step"] = "actor_begin"
			return
		"submission_tail":
			super._process_submission()
			_v076_finish_pending_submission()
			return
		_:
			rejected = {"accepted": false, "reason_code": "pending_submission_step_invalid"}
	var elapsed := Time.get_ticks_usec() - started
	continuation["cpu_usec"] = int(continuation.get("cpu_usec", 0)) + elapsed
	if not section.is_empty():
		_record_combat_projection_performance(section, elapsed)
		var stages := continuation["stage_elapsed"] as Dictionary
		stages[section] = int(stages.get(section, 0)) + elapsed
	if not rejected.is_empty():
		var failure_code := "automated_local_submission_failed" if actor_id == _local_player_id else "ai_submission_failed"
		_fail(failure_code, {"actor_id": actor_id, "receipt": rejected})
		_v076_finish_pending_submission()


func consume_v076_committed_tick(tick: int) -> Dictionary:
	if not _v076_world_time_enabled or not is_instance_valid(_v076_time_kernel) or tick != _v076_last_committed_tick + 1 or tick != int(_v076_time_kernel.call("current_tick")):
		return _reject_action("v076_runtime_tick_not_current")
	var consume_started_usec := Time.get_ticks_usec()
	var consume_phase_before := _phase
	var consume_batch_before := _batch_number
	var clock := _v076_time_kernel.call("world_phase_snapshot") as Dictionary
	if not bool(clock.get("valid", false)) or str(clock.get("match_id", "")) != _match_id:
		return _reject_action("v076_runtime_clock_binding_lost")
	_v076_last_committed_tick = tick
	_clock_msec = tick * 50
	if _v076_commodity_enabled():
		var economic_tick := _v076_commodity_advance_committed_world(tick, clock)
		if not bool(economic_tick.get("accepted", false)):
			return _fail("commodity_authoritative_world_tick_failed", economic_tick)
	elif _v076_commodity_core is CommodityInstallBridge.StandardPlacements:
		if not _v076_commodity_core.advance_standard_work(_v076_commodity_session, tick, clock.world_tick,
				_facility_slots, _current_sun_direction, _facility_damage_bridge_state, _region_solar_projection):
			return _fail("standard_commodity_work_clock_invalid", {"tick":tick, "world_tick":clock.world_tick})
		_v076_commodity_world_tick = clock.world_tick
		var due_sales: Array = _v076_commodity_core.drain_due_sale_receipts(_v076_commodity_session)
		if not due_sales.is_empty():
			var settled_sales := apply_standard_sale_receipt_batch(due_sales)
			if not bool(settled_sales.get("accepted", false)):
				return _fail("standard_commodity_sale_settlement_failed", settled_sales)
	var consume_phase_started_usec := Time.get_ticks_usec()
	match _phase:
		"submission":
			_process_submission()
		"resolving":
			resolve_next_action()
		"maintenance":
			_process_maintenance()
		"terminal_draining":
			_process_terminal_drain()
	var consume_phase_elapsed_usec := Time.get_ticks_usec() - consume_phase_started_usec
	var consume_phase_section := "consume_phase_" + consume_phase_before
	if _combat_projection_performance.has(consume_phase_section):
		_record_combat_projection_performance(consume_phase_section, consume_phase_elapsed_usec)
	var consume_elapsed_usec := Time.get_ticks_usec() - consume_started_usec
	_record_combat_projection_performance("consume_committed_tick_total", consume_elapsed_usec)
	if consume_elapsed_usec >= V076_CONSUME_PROFILE_SLOW_USEC:
		_v076_consume_slow_tick_traces.append({
			"match_sha256": _match_id.sha256_text(), "tick": tick, "clock_msec": _clock_msec,
			"batch_before": consume_batch_before, "batch_after": _batch_number,
			"phase_before": consume_phase_before, "phase_after": _phase,
			"elapsed_usec": consume_elapsed_usec, "phase_elapsed_usec": consume_phase_elapsed_usec,
		})
		if _v076_consume_slow_tick_traces.size() > V076_CONSUME_PROFILE_TRACE_CAPACITY:
			_v076_consume_slow_tick_traces.pop_front()
			_v076_consume_slow_tick_omitted_count += 1
	var consumed := {"accepted": _phase != "failed", "reason_code": "v076_runtime_tick_consumed", "current_tick": tick, "phase": _phase}
	if _v076_ai_pending_lane_active or bool((_v076_batch_maintenance.call("status") as Dictionary).get("active", false)):
		consumed["consumer_pending"] = true
	return consumed


func submission_seconds_for_window(match_id: String, batch_number: int) -> float:
	if match_id != _match_id or batch_number != _batch_number:
		return 0.0
	return submission_seconds_remaining()


func _v076_clock_phase() -> Dictionary:
	if not is_instance_valid(_v076_time_kernel):
		return {}
	return (_v076_time_kernel.call("world_phase_snapshot") as Dictionary).get("phase", {}) as Dictionary


func _v076_enter_phase(kind: String) -> bool:
	var result := _v076_time_kernel.call("enter_world_phase", _match_id, _batch_id(), kind) as Dictionary
	if not bool(result.get("accepted", false)):
		_fail("v076_world_phase_enter_failed", result)
		return false
	return true


func _v076_close_phase(reason: String) -> bool:
	var phase := _v076_clock_phase()
	if str(phase.get("batch_id", "")) != _batch_id():
		_fail("v076_world_phase_batch_mismatch", {})
		return false
	var result := _v076_time_kernel.call("close_world_phase", str(phase.get("boundary_id", "")), reason) as Dictionary
	if not bool(result.get("accepted", false)):
		_fail("v076_world_phase_close_failed", result)
		return false
	return true


func _begin_resolution() -> void:
	if _v076_world_time_enabled and not _v076_enter_phase("resolving"):
		return
	super._begin_resolution()


func _finish_macro_boundary() -> void:
	if bool((_v076_manual_macro.call("intercept_macro") as Dictionary).get("suppress", false)):
		return
	var macro_started_usec := _v076_boundary_profile_start()
	if _v076_world_time_enabled:
		var close_started_usec := _v076_boundary_profile_start()
		var reason := "system_expiry" if bool(_v076_clock_phase().get("expired", false)) else "manual_complete"
		if not _v076_close_phase(reason):
			_record_v076_boundary_profile("macro_boundary_world_close", close_started_usec)
			_record_v076_boundary_profile("macro_boundary_owner_total", macro_started_usec)
			return
		_record_v076_boundary_profile("macro_boundary_world_close", close_started_usec)
	if str(_v076_chapter_start_contract.get("match_victory_policy", "")) == "chapter_goal_only":
		var advance_started_usec := _v076_boundary_profile_start()
		var advance_intent := _track_core.call("build_intent_v1", "intent.track.advance.%d" % _batch_number, "system", TRACK_CORE.ACTION_ADVANCE_TRACK, {"steps": 1}) as Dictionary
		var advanced := _track_core.call("apply_intent_v1", advance_intent) as Dictionary
		_record_v076_boundary_profile("macro_boundary_track_advance", advance_started_usec)
		if not bool(advanced.get("accepted", false)):
			_fail("track_advance_failed", advanced)
			_record_v076_boundary_profile("macro_boundary_owner_total", macro_started_usec)
			return
		var observer_started_usec := _v076_boundary_profile_start()
		_on_authoritative_track_advanced(advanced)
		_record_v076_boundary_profile("macro_boundary_track_observers", observer_started_usec)
		var begin_started_usec := _v076_boundary_profile_start()
		_begin_batch()
		_record_v076_boundary_profile("macro_boundary_begin_batch", begin_started_usec)
		_record_v076_boundary_profile("macro_boundary_owner_total", macro_started_usec)
		return
	super._finish_macro_boundary()
	_record_v076_boundary_profile("macro_boundary_owner_total", macro_started_usec)


func _v076_expire_maintenance() -> void:
	var expiry_started_usec := _v076_boundary_profile_start()
	var clock_started_usec := _v076_boundary_profile_start()
	var phase := _v076_clock_phase()
	_record_v076_boundary_profile("maintenance_expiry_clock", clock_started_usec)
	if _phase != "maintenance" or not bool(phase.get("expired", false)) or str(phase.get("batch_id", "")) != _batch_id():
		_fail("v076_maintenance_expiry_not_current", {})
		_record_v076_boundary_profile("maintenance_expiry_total", expiry_started_usec)
		return
	# No automatic player action, merge, draw, or RNG is created on expiry.
	if _v076_batch_completion_armed and can_v076_pend_batch_maintenance_tick():
		var begun: Dictionary = _v076_batch_maintenance.call("begin_macro") as Dictionary
		if not bool(begun.get("fallback_required", false)):
			if not bool(begun.get("accepted", false)) and _phase != "failed":
				_fail("v076_macro_maintenance_failed", begun)
			_record_v076_boundary_profile("maintenance_expiry_total", expiry_started_usec)
			return # The same committed Tick is owned or failed closed.
	for actor_id in _player_ids:
		if not _v076_expire_maintenance_actor(actor_id, str(phase["boundary_id"])):
			_record_v076_boundary_profile("maintenance_expiry_total", expiry_started_usec)
			return
	if _all_maintenance_done():
		var macro_started_usec := _v076_boundary_profile_start()
		_finish_macro_boundary()
		_record_v076_boundary_profile("maintenance_expiry_finish_macro", macro_started_usec)
	_record_v076_boundary_profile("maintenance_expiry_total", expiry_started_usec)


func _v076_expire_maintenance_actor(actor_id: String, boundary_id: String) -> bool:
	if bool(_maintenance_done.get(actor_id, false)):
		return true
	var actor_started_usec := _v076_boundary_profile_start()
	var dbg := _dbg_by_player.get(actor_id) as RefCounted
	var intent_started_usec := _v076_boundary_profile_start()
	var intent := dbg.call("create_authority_intent", "intent.maintenance.expiry.%s.%d" % [actor_id, _batch_number], DBG_CORE.ACTION_END_MAINTENANCE, {"boundary_id": boundary_id}) as Dictionary
	_record_v076_boundary_profile("maintenance_expiry_dbg_intent", intent_started_usec)
	var apply_started_usec := _v076_boundary_profile_start()
	var receipt := dbg.call("apply_intent", intent) as Dictionary
	_record_v076_boundary_profile("maintenance_expiry_dbg_apply", apply_started_usec)
	_record_v076_boundary_profile("maintenance_expiry_dbg_actor", actor_started_usec)
	if not bool(receipt.get("success", false)):
		_fail("v076_maintenance_system_end_failed", receipt)
		return false
	_maintenance_done[actor_id] = true
	return true


func _process(delta: float) -> void:
	if _v076_world_time_enabled:
		return
	if _phase in ["idle", "settled", "failed"]:
		return
	if _playtest_pace_multiplier == 0:
		return
	var scaled_delta := (
		delta
		* float(_playtest_pace_multiplier)
		* (30.0 if _accelerated else 1.0)
	)
	_clock_msec += maxi(1, int(round(scaled_delta * 1000.0)))
	match _phase:
		"submission":
			_process_submission()
		"resolving":
			resolve_next_action()
		"maintenance":
			_process_maintenance()
		"terminal_draining":
			_process_terminal_drain()


func bind_combat_owner(owner: Node) -> Dictionary:
	if not is_instance_valid(owner):
		return _reject_action("combat_runtime_owner_missing")
	for method_name in COMBAT_OWNER_METHODS:
		if not owner.has_method(method_name):
			return _reject_action(
				"combat_runtime_owner_method_missing:%s" % method_name
			)
	_combat_owner = owner
	_connect_combat_observers()
	return {
		"accepted": true,
		"reason_code": "v075_combat_runtime_owner_bound",
		"combat_runtime_owner_count": 1,
		"combat_state_writer_count": 1,
	}


func bind_combat_telemetry_service(service: Object) -> Dictionary:
	if not is_instance_valid(service):
		return _reject_action("combat_telemetry_service_missing")
	if is_instance_valid(_combat_presentation_consumer):
		return _reject_action("combat_observers_already_connected")
	for method_name in COMBAT_TELEMETRY_METHODS:
		if not service.has_method(method_name):
			return _reject_action(
				"combat_telemetry_method_missing:%s" % method_name
			)
	_combat_telemetry_bridge = service
	return {
		"accepted": true,
		"reason_code": "v075_combat_telemetry_service_bound",
		"combat_telemetry_gameplay_owner_count": 0,
		"combat_telemetry_rng_owner_count": 0,
		"combat_telemetry_world_mutation_count": 0,
	}


func bind_v076_monster_production_adapter(adapter: Node) -> Dictionary:
	if not is_instance_valid(adapter):
		return _reject_action("v076_monster_production_adapter_missing")
	if is_instance_valid(_v076_monster_production_adapter):
		return _reject_action("v076_monster_production_adapter_already_bound")
	for method_name in [
		"prepare_monster_autonomy_cutover",
		"submit_prepared_monster_autonomy",
		"production_face_for_region",
	]:
		if not adapter.has_method(method_name):
			return _reject_action(
				"v076_monster_production_adapter_method_missing:%s" % method_name
			)
	_v076_monster_production_adapter = adapter
	return {
		"accepted": true,
		"reason_code": "v076_monster_production_adapter_bound",
		"monster_production_adapter_count": 1,
	}


func _new_game_publication_stage_authorized(required_stage: String) -> bool:
	if not _new_game_publication_stage_authority_required:
		return true
	if not _new_game_publication_stage_authority.is_valid():
		return false
	var authorization: Variant = (
		_new_game_publication_stage_authority.call(required_stage)
	)
	return typeof(authorization) == TYPE_BOOL and bool(authorization)


func _clear_new_game_publication_stage_authority() -> void:
	_new_game_publication_stage_authority = Callable()
	_new_game_publication_stage_authority_required = false

func start_new_game(
	player_count: int = 4,
	seed_value: int = DEFAULT_MATCH_SEED,
	accelerated: bool = false,
	automate_local_human: bool = false,
	map_request: Dictionary = {}
) -> Dictionary:
	var prepared := prepare_new_game(
		player_count,
		seed_value,
		accelerated,
		automate_local_human,
		map_request,
		true
	)
	if not bool(prepared.get("accepted", false)):
		return prepared
	var transaction_id := str(prepared.get("transaction_id", ""))
	var activated := activate_prepared_new_game(transaction_id)
	if not bool(activated.get("accepted", false)):
		return abort_prepared_new_game(transaction_id, activated)
	var sealed := seal_prepared_new_game_publication(transaction_id)
	if not bool(sealed.get("accepted", false)):
		return abort_prepared_new_game(transaction_id, sealed)
	var finalized := finalize_prepared_new_game_publication(
		transaction_id
	)
	if not bool(finalized.get("accepted", false)):
		return abort_prepared_new_game(transaction_id, finalized)
	emit_finalized_new_game_signals(transaction_id)
	complete_finalized_new_game_publication(transaction_id)
	return finalized


func validate_new_game_initialization_idle() -> Dictionary:
	if _new_game_transaction_stage != "idle":
		return _reject("new_game_transaction_in_progress")
	if not _new_game_runtime_idle_for_initialization():
		return _reject("new_game_requires_idle_runtime")
	if not is_instance_valid(_combat_owner):
		return _reject("combat_runtime_owner_not_bound")
	return {
		"accepted": true,
		"reason_code": "v075_new_game_initialization_idle",
	}


func _new_game_runtime_idle_for_initialization() -> bool:
	if (
		_phase != "idle"
		or not _player_ids.is_empty()
		or not _match_id.is_empty()
		or _track_core != null
		or not _map_genesis_receipt.is_empty()
		or _combat_initialized
	):
		return false
	if (
		is_instance_valid(_combat_owner)
		and _combat_owner.has_method("debug_snapshot")
	):
		var combat_debug := (
			_combat_owner.call("debug_snapshot") as Dictionary
		)
		var residuals := (
			combat_debug.get(
				"failed_initialization_residuals",
				{}
			) as Dictionary
		)
		if (
			bool(combat_debug.get("initialized", false))
			or str(combat_debug.get("phase", "idle")) != "idle"
			or bool(combat_debug.get(
				"initialization_transaction_active",
				false
			))
			or (
				not residuals.is_empty()
				and int(residuals.get(
					"remaining_state_entry_count",
					-1
				)) != 0
			)
		):
			return false
	return true


func _initialization_signal_connection_signatures(
	source: Object,
	signal_name: StringName
) -> Array:
	var signatures: Array = []
	if not is_instance_valid(source) or not source.has_signal(signal_name):
		return signatures
	for connection_variant in source.get_signal_connection_list(signal_name):
		var connection := connection_variant as Dictionary
		var target_callable: Callable = connection.get(
			"callable",
			Callable()
		)
		signatures.append({
			"signal": str(signal_name),
			"target_instance_id": (
				target_callable.get_object_id()
				if target_callable.is_valid()
				else 0
			),
			"method": (
				str(target_callable.get_method())
				if target_callable.is_valid()
				else ""
			),
			"flags": int(connection.get("flags", 0)),
		})
	signatures.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return JSON.stringify(left) < JSON.stringify(right)
	)
	return signatures


func _initialization_composition_delta_count(
	before: Dictionary,
	after: Dictionary,
	field_names: Array
) -> int:
	var delta_count := 0
	for field_name_variant in field_names:
		var field_name := str(field_name_variant)
		if before.get(field_name) != after.get(field_name):
			delta_count += 1
	return delta_count


func _add_cleanup_residual_delta(
	result: Dictionary,
	field_name: String,
	delta_count: int
) -> void:
	if (
		delta_count <= 0
		or not result.has(field_name)
		or typeof(result.get(field_name)) != TYPE_INT
	):
		return
	result[field_name] = int(result.get(field_name)) + delta_count


func _capture_initialization_composition_state() -> Dictionary:
	var telemetry_debug: Dictionary = {}
	if (
		is_instance_valid(_combat_telemetry_bridge)
		and _combat_telemetry_bridge.has_method("debug_snapshot")
	):
		telemetry_debug = (
			_combat_telemetry_bridge.call("debug_snapshot") as Dictionary
		).duplicate(true)
	var presentation_debug: Dictionary = {}
	if (
		is_instance_valid(_combat_presentation_consumer)
		and _combat_presentation_consumer.has_method("debug_snapshot")
	):
		presentation_debug = (
			_combat_presentation_consumer.call("debug_snapshot") as Dictionary
		).duplicate(true)
	var combat_owner_parent := (
		_combat_owner.get_parent()
		if is_instance_valid(_combat_owner)
		else null
	)
	var presentation_parent := (
		_combat_presentation_consumer.get_parent()
		if is_instance_valid(_combat_presentation_consumer)
		else null
	)
	return {
		"combat_owner_instance_id": (
			_combat_owner.get_instance_id()
			if is_instance_valid(_combat_owner)
			else 0
		),
		"combat_owner_parent_instance_id": (
			combat_owner_parent.get_instance_id()
			if is_instance_valid(combat_owner_parent)
			else 0
		),
		"combat_projection_adapter_instance_id": (
			_combat_projection_adapter.get_instance_id()
			if is_instance_valid(_combat_projection_adapter)
			else 0
		),
		"combat_ai_adapter_instance_id": (
			_combat_ai_adapter.get_instance_id()
			if is_instance_valid(_combat_ai_adapter)
			else 0
		),
		"combat_telemetry_instance_id": (
			_combat_telemetry_bridge.get_instance_id()
			if is_instance_valid(_combat_telemetry_bridge)
			else 0
		),
		"combat_presentation_instance_id": (
			_combat_presentation_consumer.get_instance_id()
			if is_instance_valid(_combat_presentation_consumer)
			else 0
		),
		"combat_presentation_parent_instance_id": (
			presentation_parent.get_instance_id()
			if is_instance_valid(presentation_parent)
			else 0
		),
		"match_started_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"match_started"
			)
		),
		"state_changed_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"state_changed"
			)
		),
		"runtime_fault_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"runtime_fault"
			)
		),
		"final_settlement_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"final_settlement_committed"
			)
		),
		"resolution_presented_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"resolution_presented"
			)
		),
		"playtest_observation_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"playtest_observation_ready"
			)
		),
		"presentation_cue_connections": (
			_initialization_signal_connection_signatures(
				_combat_presentation_consumer,
				&"presentation_cue_ready"
			)
		),
		"presentation_receipt_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"combat_presentation_receipt_ready"
			)
		),
		"telemetry_debug": telemetry_debug,
		"presentation_debug": presentation_debug,
	}


func _reset_new_game_observers() -> void:
	if (
		is_instance_valid(_combat_telemetry_bridge)
		and _combat_telemetry_bridge.has_method("reset_for_new_match")
	):
		_combat_telemetry_bridge.call("reset_for_new_match")
	if (
		is_instance_valid(_combat_presentation_consumer)
		and _combat_presentation_consumer.has_method("reset_for_new_match")
	):
		_combat_presentation_consumer.call("reset_for_new_match")


func prepare_new_game(
	player_count: int = 4,
	seed_value: int = DEFAULT_MATCH_SEED,
	accelerated: bool = false,
	automate_local_human: bool = false,
	map_request: Dictionary = {},
	publish_fault_on_failure: bool = false,
	publication_stage_authority: Callable = Callable(),
	chapter_start_contract: Dictionary = {},
	commodity_setup: Dictionary = {},
	standard_restore_trade_id: String = ""
) -> Dictionary:
	var commodity_setup_reason := _v076_commodity_setup_reason(commodity_setup, chapter_start_contract)
	if not commodity_setup_reason.is_empty():
		return _reject(commodity_setup_reason)
	var chapter_game_parameters := {
		"player_count": player_count, "seed": seed_value,
		"map_seed": int(map_request.get("map_seed", seed_value)),
		"region_count": int(map_request.get("region_count", 16)),
		"geography_complexity": str(map_request.get("geography_complexity", "STANDARD")),
		"land_ocean_profile": str(map_request.get("land_ocean_profile", "BALANCED")),
	}
	var chapter_validation := ChapterRuntimeSetup.validate_request(chapter_start_contract, chapter_game_parameters)
	if not bool(chapter_validation.get("valid", false)):
		return _reject(str(chapter_validation.get("reason_code", "chapter_setup_invalid")))
	if not chapter_start_contract.is_empty() and (accelerated or automate_local_human):
		return _reject("chapter_setup_human_mode_required")
	var preflight := validate_new_game_initialization_idle()
	if not bool(preflight.get("accepted", false)):
		return preflight
	_new_game_publication_stage_authority = publication_stage_authority
	_new_game_publication_stage_authority_required = (
		publication_stage_authority.is_valid()
	)
	var signals_were_blocked := is_blocking_signals()
	var previous_match_sequence := _match_sequence
	var composition_checkpoint := (
		_capture_initialization_composition_state()
	)
	_new_game_initialization_attempt_sequence += 1
	var transaction_id := "runtime.new_game.%s.%06d" % [
		str(absi(seed_value)),
		previous_match_sequence + 1,
	]
	var initialization_ownership_token := JSON.stringify({
		"runtime_instance_id": get_instance_id(),
		"attempt_sequence": _new_game_initialization_attempt_sequence,
		"transaction_id": transaction_id,
	}).sha256_text().to_lower()
	_new_game_transaction_stage = "prepare"
	_new_game_transaction = {
		"schema": "V075RuntimeNewGameTransactionV1",
		"transaction_id": transaction_id,
		"initialization_ownership_token": initialization_ownership_token,
		"previous_match_sequence": previous_match_sequence,
		"signals_were_blocked": signals_were_blocked,
		"publish_fault_on_failure": publish_fault_on_failure,
		"composition_checkpoint": composition_checkpoint.duplicate(true),
	}
	set_block_signals(true)
	var begin_transaction_variant: Variant = _combat_owner.call(
		"begin_initialization_transaction",
		{
			"schema": "V075CombatInitializationTransactionContextV1",
			"ownership_token": initialization_ownership_token,
		}
	)
	var begin_transaction: Dictionary = {}
	if begin_transaction_variant is Dictionary:
		begin_transaction = (
			begin_transaction_variant as Dictionary
		).duplicate(true)
	if (
		begin_transaction.get("schema")
			!= "V075CombatInitializationTransactionReceiptV1"
		or typeof(begin_transaction.get("accepted")) != TYPE_BOOL
		or not bool(begin_transaction.get("accepted"))
	):
		return _abort_v075_new_game(
			"combat_initialization_transaction_begin_failed",
			begin_transaction,
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	_v076_commodity_requested_setup = commodity_setup.duplicate(true)
	# Stage only the already-validated current contract before inherited genesis
	# creates Track. Reading _v076_chapter_start_contract here would use the old
	# match (it is assigned only after super.start_new_game succeeds).
	_new_game_transaction["commodity_track_pool"] = ChapterCommoditySupply.track_config_for_contract(chapter_start_contract)
	var started := super.start_new_game(
		player_count,
		seed_value,
		accelerated,
		automate_local_human,
		map_request
	)
	if not bool(started.get("accepted", false)):
		var failure_detail: Dictionary = {}
		if started.get("detail", {}) is Dictionary:
			failure_detail = (
				started.get("detail", {}) as Dictionary
			).duplicate(true)
		return _abort_v075_new_game(
			_strict_public_failure_reason_code(started, "v075_new_game_failed"),
			failure_detail,
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	# Optional read optimization for exact native instances owned by this match.
	# Unsupported authorities retain the original readiness path.
	for actor_id: String in _player_ids:
		var native_dbg: RefCounted = _dbg_by_player.get(actor_id) as RefCounted
		if native_dbg != null and native_dbg.get_script() == DBG_CORE:
			native_dbg.call("enable_owner_ready_epoch_v1", self)
	var chapter_setup := ChapterRuntimeSetup.resolve(chapter_start_contract, chapter_game_parameters, _local_player_id, _player_ids)
	if not bool(chapter_setup.get("accepted", false)):
		return _abort_v075_new_game("chapter_runtime_setup_failed", chapter_setup, previous_match_sequence, signals_were_blocked, publish_fault_on_failure)
	_v076_chapter_start_contract = chapter_start_contract.duplicate(true)
	var commodity_started := _v076_commodity_prepare_session(initialization_ownership_token, standard_restore_trade_id)
	if not bool(commodity_started.get("accepted", false)):
		return _abort_v075_new_game("commodity_runtime_initialization_failed", commodity_started, previous_match_sequence, signals_were_blocked, publish_fault_on_failure)
	_new_game_transaction_stage = "owner_initialize"
	var initialized := _combat_owner.call(
		"initialize",
		_player_ids,
		_map_genesis_receipt,
		chapter_setup.get("character_semantics_by_player", {})
	) as Dictionary
	if not bool(initialized.get("accepted", false)):
		return _abort_v075_new_game(
			"combat_runtime_initialization_failed",
			initialized,
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	_combat_initialized = true
	var batch_started := _begin_combat_batch()
	if not bool(batch_started.get("accepted", false)):
		return _abort_v075_new_game(
			"combat_batch_initialization_failed",
			batch_started,
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	var snapshot := player_snapshot(_local_player_id)
	if snapshot.is_empty():
		return _abort_v075_new_game(
			"v075_initial_player_projection_failed",
			{},
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	var result := started.duplicate(true)
	result["reason_code"] = "v075_new_game_prepared"
	result["ruleset_id"] = V075_RULESET_ID
	result["constitution_id"] = V075_CONSTITUTION_ID
	result["combat_runtime_owner_count"] = 1
	result["combat_state_writer_count"] = 1
	result["combat_cutover_domain_count"] = V075_CUTOVER_DOMAIN_COUNT
	result["transaction_id"] = transaction_id
	result["transaction_stage"] = "owner_initialized"
	_new_game_transaction["started"] = result.duplicate(true)
	_new_game_transaction["snapshot"] = snapshot.duplicate(true)
	_new_game_transaction_stage = "owner_initialized"
	return result


func activate_prepared_new_game(transaction_id: String) -> Dictionary:
	if (
		_new_game_transaction_stage != "owner_initialized"
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get("transaction_id", ""))
	):
		return _reject("prepared_new_game_transaction_invalid")
	var snapshot := player_snapshot(_local_player_id)
	var combat_debug := _combat_owner.call("debug_snapshot") as Dictionary
	if (
		not _combat_initialized
		or snapshot.is_empty()
		or str(snapshot.get("ruleset_id", "")) != V075_RULESET_ID
		or _map_genesis_receipt.is_empty()
		or _player_ids.size() < 3
		or not bool(combat_debug.get("initialized", false))
		or str(combat_debug.get("phase", "")) == "idle"
	):
		return _reject("prepared_new_game_activation_validation_failed")
	var state_fingerprint := JSON.stringify(snapshot).sha256_text().to_lower()
	if state_fingerprint.is_empty():
		return _reject("prepared_new_game_fingerprint_failed")
	_new_game_transaction["snapshot"] = snapshot.duplicate(true)
	_new_game_transaction["final_state_fingerprint"] = state_fingerprint
	_new_game_transaction_stage = "owner_activated"
	return {
		"accepted": true,
		"reason_code": "v075_new_game_owner_activated",
		"transaction_id": transaction_id,
		"transaction_stage": _new_game_transaction_stage,
		"final_state_fingerprint": state_fingerprint,
	}


func seal_prepared_new_game_publication(transaction_id: String) -> Dictionary:
	if (
		_new_game_transaction_stage != "owner_activated"
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get("transaction_id", ""))
	):
		return _reject("prepared_new_game_publication_not_ready")
	_new_game_transaction_stage = "publication_sealed"
	return {
		"accepted": true,
		"reason_code": "v075_new_game_publication_sealed",
		"transaction_id": transaction_id,
		"pending_initialization_rollback": true,
	}


func finalize_prepared_new_game_publication(
	transaction_id: String
) -> Dictionary:
	if (
		_new_game_transaction_stage != "publication_sealed"
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get("transaction_id", ""))
	):
		return _reject("prepared_new_game_publication_not_sealed")
	var result := (
		_new_game_transaction.get("started", {}) as Dictionary
	).duplicate(true)
	result["reason_code"] = "v075_new_game_started"
	result["transaction_stage"] = "complete"
	result["pending_initialization_rollback"] = false
	result["runtime_signal_publication_count"] = 1
	_new_game_transaction["finalized_receipt"] = result.duplicate(true)
	_new_game_transaction_stage = "publication_finalized"
	return result


func emit_finalized_new_game_signals(transaction_id: String) -> void:
	if (
		_new_game_transaction_stage != "publication_finalized"
		or not _new_game_publication_stage_authorized(
			"publish_runtime_signals"
		)
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get(
			"transaction_id",
			""
		))
		or (
			_new_game_transaction.get(
				"finalized_receipt",
				{}
			) as Dictionary
		).is_empty()
	):
		return
	var snapshot := (
		_new_game_transaction.get("snapshot", {}) as Dictionary
	).duplicate(true)
	if snapshot.is_empty():
		return
	var signals_were_blocked := bool(
		_new_game_transaction.get("signals_were_blocked", false)
	)
	_new_game_transaction_stage = "publishing"
	_reset_new_game_observers()
	set_block_signals(signals_were_blocked)
	_new_game_publication_count += 1
	if not signals_were_blocked:
		match_started.emit(snapshot.duplicate(true))
		state_changed.emit(snapshot.duplicate(true))
	_new_game_transaction_stage = "published_waiting_completion"
	_invalidate_v075_debug_snapshot_cache()


func complete_finalized_new_game_publication(
	transaction_id: String
) -> void:
	if (
		_new_game_transaction_stage != "published_waiting_completion"
		or not _new_game_publication_stage_authorized(
			"complete_runtime_publication"
		)
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get(
			"transaction_id",
			""
		))
	):
		return
	_new_game_transaction = {}
	_new_game_transaction_stage = "idle"
	_invalidate_v075_debug_snapshot_cache()
	_clear_new_game_publication_stage_authority()


func publish_prepared_new_game(transaction_id: String) -> Dictionary:
	var finalized := finalize_prepared_new_game_publication(
		transaction_id
	)
	if not bool(finalized.get("accepted", false)):
		return finalized
	emit_finalized_new_game_signals(transaction_id)
	complete_finalized_new_game_publication(transaction_id)
	return finalized


func _strict_public_failure_reason_code(
	source: Dictionary,
	fallback: String
) -> String:
	var value: Variant = source.get("reason_code")
	if (
		typeof(value) == TYPE_STRING
		and not str(value).is_empty()
	):
		return str(value)
	return fallback

func abort_prepared_new_game(
	transaction_id: String,
	primary_failure: Dictionary
) -> Dictionary:
	if (
		_new_game_transaction_stage in [
			"idle",
			"publishing",
			"published_waiting_completion",
		]
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get("transaction_id", ""))
	):
		return _reject("prepared_new_game_abort_transaction_invalid")
	return _abort_v075_new_game(
		_strict_public_failure_reason_code(
			primary_failure,
			"v075_prepared_new_game_aborted"
		),
		primary_failure,
		int(_new_game_transaction.get(
			"previous_match_sequence",
			_match_sequence
		)),
		bool(_new_game_transaction.get("signals_were_blocked", false)),
		bool(_new_game_transaction.get("publish_fault_on_failure", false))
	)


func _abort_v075_new_game(
	reason_code: String,
	detail: Dictionary,
	previous_match_sequence: int,
	signals_were_blocked: bool,
	publish_fault: bool
) -> Dictionary:
	var failed_stage := _new_game_transaction_stage
	var transaction_id := str(_new_game_transaction.get(
		"transaction_id",
		""
	))
	var primary_failure := {
		"accepted": false,
		"reason_code": reason_code,
		"failed_stage": failed_stage,
		"detail": _sanitize_initialization_failure_detail(detail),
	}
	var cleanup_result: Dictionary = {}
	var cleanup_invoked := false
	if (
		is_instance_valid(_combat_owner)
		and _combat_owner.has_method("cleanup_failed_initialization")
	):
		cleanup_invoked = true
		var cleanup_variant: Variant = _combat_owner.call(
			"cleanup_failed_initialization",
			{
				"schema": "V075FailedInitializationCleanupContextV1",
				"ownership_token": str(_new_game_transaction.get(
					"initialization_ownership_token",
					""
				)),
				"failed_stage": failed_stage,
				"primary_reason_code": reason_code,
			}
		)
		if cleanup_variant is Dictionary:
			cleanup_result = (
				cleanup_variant as Dictionary
			).duplicate(true)
	else:
		cleanup_result = {
			"accepted": false,
			"reason_code": "cleanup_failed_initialization_contract_missing",
			"failed_cleanup_stage": "contract",
			"remaining_binding_count": -1,
			"remaining_subscription_count": -1,
		}
	var combat_cleanup_verification := (
		_verify_combat_cleanup_residuals()
	)
	var actual_combat_residuals := (
		combat_cleanup_verification.get("residuals", {}) as Dictionary
	)
	var cleanup_contract_valid := (
		_failed_initialization_cleanup_result_contract_valid(
			cleanup_result
		)
	)
	if not cleanup_contract_valid:
		cleanup_result = _failed_initialization_cleanup_contract_failure(
			actual_combat_residuals,
			cleanup_invoked,
			cleanup_result
		)
	if not bool(combat_cleanup_verification.get("verified", false)):
		cleanup_result = cleanup_result.duplicate(true)
		var cleanup_reported_success := (
			typeof(cleanup_result.get("accepted")) == TYPE_BOOL
			and bool(cleanup_result.get("accepted"))
		)
		cleanup_result["accepted"] = false
		if (
			not cleanup_contract_valid
			or cleanup_reported_success
			or not cleanup_result.has("failed_cleanup_stage")
			or typeof(cleanup_result.get("failed_cleanup_stage"))
				!= TYPE_STRING
			or str(cleanup_result.get("failed_cleanup_stage")).is_empty()
		):
			cleanup_result["failed_cleanup_stage"] = (
				"combat_residual_verification"
			)
		for residual_field in [
			"remaining_binding_count",
			"remaining_subscription_count",
			"remaining_private_skill_count",
			"remaining_instant_sequence_count",
			"remaining_military_mission_count",
			"remaining_receipt_count",
			"remaining_ai_binding_count",
			"remaining_player_projection_binding_count",
			"remaining_telemetry_binding_count",
			"remaining_state_entry_count",
		]:
			if (
				actual_combat_residuals.has(residual_field)
				and typeof(actual_combat_residuals.get(residual_field))
					== TYPE_INT
			):
				var reported_count := 0
				if (
					cleanup_result.has(residual_field)
					and typeof(cleanup_result.get(residual_field))
						== TYPE_INT
				):
					reported_count = maxi(
						0,
						int(cleanup_result.get(residual_field))
					)
				cleanup_result[residual_field] = maxi(
					reported_count,
					maxi(
						0,
						int(actual_combat_residuals.get(
							residual_field
						))
					)
				)
	var composition_checkpoint := (
		_new_game_transaction.get(
			"composition_checkpoint",
			{}
		) as Dictionary
	).duplicate(true)
	_reset_runtime()
	var composition_after := _capture_initialization_composition_state()
	var object_binding_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			[
				"combat_owner_instance_id",
				"combat_owner_parent_instance_id",
			]
		)
	)
	var ai_binding_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			["combat_ai_adapter_instance_id"]
		)
	)
	var player_projection_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			[
				"combat_projection_adapter_instance_id",
				"combat_presentation_instance_id",
				"combat_presentation_parent_instance_id",
				"presentation_debug",
			]
		)
	)
	var telemetry_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			[
				"combat_telemetry_instance_id",
				"telemetry_debug",
			]
		)
	)
	var subscription_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			[
				"match_started_connections",
				"state_changed_connections",
				"runtime_fault_connections",
				"final_settlement_connections",
				"resolution_presented_connections",
				"playtest_observation_connections",
				"presentation_cue_connections",
				"presentation_receipt_connections",
			]
		)
	)
	var external_state_mutation_count := (
		object_binding_delta_count
		+ ai_binding_delta_count
		+ player_projection_delta_count
		+ telemetry_delta_count
		+ subscription_delta_count
	)
	var composition_binding_parity := (
		not composition_checkpoint.is_empty()
		and external_state_mutation_count == 0
	)
	cleanup_result = cleanup_result.duplicate(true)
	cleanup_result["composition_object_binding_delta_count"] = (
		object_binding_delta_count
	)
	cleanup_result["composition_ai_binding_delta_count"] = (
		ai_binding_delta_count
	)
	cleanup_result["composition_player_projection_delta_count"] = (
		player_projection_delta_count
	)
	cleanup_result["composition_telemetry_delta_count"] = (
		telemetry_delta_count
	)
	cleanup_result["composition_subscription_delta_count"] = (
		subscription_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_binding_count",
		object_binding_delta_count
			+ ai_binding_delta_count
			+ player_projection_delta_count
			+ telemetry_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_subscription_count",
		subscription_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_ai_binding_count",
		ai_binding_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_player_projection_binding_count",
		player_projection_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_telemetry_binding_count",
		telemetry_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"external_state_mutation_count",
		external_state_mutation_count
	)
	if not composition_binding_parity:
		var combat_cleanup_was_accepted := (
			typeof(cleanup_result.get("accepted")) == TYPE_BOOL
			and bool(cleanup_result.get("accepted"))
		)
		cleanup_result["accepted"] = false
		if (
			combat_cleanup_was_accepted
			or not cleanup_result.has("failed_cleanup_stage")
			or str(cleanup_result.get("failed_cleanup_stage")).is_empty()
		):
			cleanup_result["failed_cleanup_stage"] = (
				"composition_binding_parity"
			)
		cleanup_result["cleanup_owned_state_only"] = false
	cleanup_result["composition_binding_parity"] = (
		composition_binding_parity
	)
	var cleanup_accepted := _failed_initialization_cleanup_accepted(
		cleanup_result
	)
	_match_sequence = previous_match_sequence
	_new_game_transaction = {}
	_new_game_transaction_stage = "idle"
	_clear_new_game_publication_stage_authority()
	_new_game_abort_count += 1
	_runtime_error_count += 1
	var receipt: Dictionary
	var sanitized_cleanup_result := (
		_sanitize_initialization_failure_detail(cleanup_result)
	)
	if cleanup_accepted:
		receipt = {
			"schema": "V075InitializationFailureV1",
			"accepted": false,
			"reason_code": reason_code,
			"detail": _sanitize_initialization_failure_detail(detail),
			"failed_stage": failed_stage,
			"cleanup": sanitized_cleanup_result.duplicate(true),
		}
	else:
		_new_game_cleanup_failure_count += 1
		receipt = {
			"schema": "V075InitializationFailureV1",
			"accepted": false,
			"reason_code": "initialization_failed_and_cleanup_failed",
			"failed_stage": failed_stage,
			"primary_initialization_failure": primary_failure.duplicate(true),
			"cleanup_failure": sanitized_cleanup_result.duplicate(true),
		}
		for cleanup_field in [
			"failed_cleanup_stage",
			"cleanup_invocation_count",
			"already_clean",
			"external_state_mutation_count",
			"cleanup_owned_state_only",
			"composition_binding_parity",
			"composition_object_binding_delta_count",
			"composition_ai_binding_delta_count",
			"composition_player_projection_delta_count",
			"composition_telemetry_delta_count",
			"composition_subscription_delta_count",
			"remaining_binding_count",
			"remaining_subscription_count",
			"remaining_private_skill_count",
			"remaining_instant_sequence_count",
			"remaining_military_mission_count",
			"remaining_receipt_count",
			"remaining_ai_binding_count",
			"remaining_player_projection_binding_count",
			"remaining_telemetry_binding_count",
			"remaining_state_entry_count",
		]:
			if sanitized_cleanup_result.has(cleanup_field):
				receipt[cleanup_field] = sanitized_cleanup_result.get(
					cleanup_field
				)
	set_block_signals(signals_were_blocked)
	if publish_fault and not signals_were_blocked:
		runtime_fault.emit(receipt.duplicate(true))
	return receipt


func _verify_combat_cleanup_residuals() -> Dictionary:
	var verification := {
		"verified": false,
		"residuals": {},
	}
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("debug_snapshot")
	):
		return verification
	var debug_variant: Variant = _combat_owner.call("debug_snapshot")
	if not (debug_variant is Dictionary):
		return verification
	var combat_debug := debug_variant as Dictionary
	var residual_variant: Variant = combat_debug.get(
		"failed_initialization_residuals"
	)
	if not (residual_variant is Dictionary):
		return verification
	var residuals := residual_variant as Dictionary
	verification["residuals"] = residuals.duplicate(true)
	if (
		not combat_debug.has("initialized")
		or typeof(combat_debug.get("initialized")) != TYPE_BOOL
		or bool(combat_debug.get("initialized"))
		or not combat_debug.has("phase")
		or typeof(combat_debug.get("phase")) != TYPE_STRING
		or str(combat_debug.get("phase")) != "idle"
	):
		return verification
	for residual_field in [
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]:
		if (
			not residuals.has(residual_field)
			or typeof(residuals.get(residual_field)) != TYPE_INT
			or int(residuals.get(residual_field)) != 0
		):
			return verification
	verification["verified"] = true
	return verification


func _failed_initialization_cleanup_result_contract_valid(
	result: Dictionary
) -> bool:
	var string_fields := [
		"schema",
		"reason_code",
		"failed_cleanup_stage",
	]
	var boolean_fields := [
		"accepted",
		"already_clean",
		"cleanup_owned_state_only",
	]
	var integer_fields := [
		"cleanup_invocation_count",
		"external_state_mutation_count",
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]
	for field_name in string_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_STRING
		):
			return false
	for field_name in boolean_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_BOOL
		):
			return false
	for field_name in integer_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_INT
			or int(result.get(field_name)) < 0
		):
			return false
	if (
		result.get("schema")
			!= "V075FailedInitializationCleanupResultV1"
		or int(result.get("cleanup_invocation_count")) < 1
	):
		return false
	if bool(result.get("accepted")):
		if (
			result.get("reason_code")
				!= "combat_failed_initialization_cleaned"
			or not str(result.get("failed_cleanup_stage")).is_empty()
			or not bool(result.get("cleanup_owned_state_only"))
			or int(result.get("external_state_mutation_count")) != 0
		):
			return false
		for count_field in integer_fields:
			if (
				count_field != "cleanup_invocation_count"
				and int(result.get(count_field)) != 0
			):
				return false
	else:
		if (
			str(result.get("reason_code")).is_empty()
			or str(result.get("failed_cleanup_stage")).is_empty()
		):
			return false
	return true


func _failed_initialization_cleanup_contract_failure(
	actual_residuals: Dictionary,
	cleanup_invoked: bool,
	raw_result: Dictionary
) -> Dictionary:
	var invocation_count := 1 if cleanup_invoked else 0
	if (
		raw_result.has("cleanup_invocation_count")
		and typeof(raw_result.get("cleanup_invocation_count")) == TYPE_INT
	):
		invocation_count = maxi(
			invocation_count,
			maxi(0, int(raw_result.get("cleanup_invocation_count")))
		)
	var result := {
		"schema": "V075FailedInitializationCleanupResultV1",
		"accepted": false,
		"reason_code": "cleanup_failed_initialization_result_invalid",
		"failed_cleanup_stage": "cleanup_result_contract",
		"cleanup_invocation_count": invocation_count,
		"already_clean": false,
		"external_state_mutation_count": 0,
		"cleanup_owned_state_only": false,
	}
	for residual_field in [
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]:
		result[residual_field] = (
			int(actual_residuals.get(residual_field))
			if (
				actual_residuals.has(residual_field)
				and typeof(actual_residuals.get(residual_field)) == TYPE_INT
			)
			else -1
		)
	return result

func _failed_initialization_cleanup_accepted(result: Dictionary) -> bool:
	var string_fields := [
		"schema",
		"reason_code",
		"failed_cleanup_stage",
	]
	var boolean_fields := [
		"accepted",
		"already_clean",
		"cleanup_owned_state_only",
		"composition_binding_parity",
	]
	var integer_fields := [
		"cleanup_invocation_count",
		"external_state_mutation_count",
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]
	for field_name in string_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_STRING
		):
			return false
	for field_name in boolean_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_BOOL
		):
			return false
	for field_name in integer_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_INT
		):
			return false
	if (
		result.get("schema")
			!= "V075FailedInitializationCleanupResultV1"
		or not bool(result.get("accepted"))
		or result.get("reason_code")
			!= "combat_failed_initialization_cleaned"
		or not str(result.get("failed_cleanup_stage")).is_empty()
		or int(result.get("cleanup_invocation_count")) < 1
		or not bool(result.get("cleanup_owned_state_only"))
		or not bool(result.get("composition_binding_parity"))
	):
		return false
	for count_field in integer_fields:
		if (
			count_field != "cleanup_invocation_count"
			and int(result.get(count_field)) != 0
		):
			return false
	return true


func _initialization_failure_field_has_safe_type(
	field_name: String,
	value: Variant
) -> bool:
	if field_name in [
		"schema",
		"reason_code",
		"ruleset_id",
		"failed_stage",
		"failed_cleanup_stage",
	]:
		return typeof(value) == TYPE_STRING
	if field_name in [
		"accepted",
		"already_clean",
		"cleanup_owned_state_only",
		"composition_binding_parity",
	]:
		return typeof(value) == TYPE_BOOL
	if field_name in [
		"cleanup_invocation_count",
		"external_state_mutation_count",
		"composition_object_binding_delta_count",
		"composition_ai_binding_delta_count",
		"composition_player_projection_delta_count",
		"composition_telemetry_delta_count",
		"composition_subscription_delta_count",
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]:
		return typeof(value) == TYPE_INT
	return false


func _sanitize_initialization_failure_detail(source: Dictionary) -> Dictionary:
	var sanitized: Dictionary = {}
	for field_name in [
		"schema",
		"accepted",
		"reason_code",
		"ruleset_id",
		"failed_stage",
		"failed_cleanup_stage",
		"already_clean",
		"cleanup_invocation_count",
		"external_state_mutation_count",
		"cleanup_owned_state_only",
		"composition_binding_parity",
		"composition_object_binding_delta_count",
		"composition_ai_binding_delta_count",
		"composition_player_projection_delta_count",
		"composition_telemetry_delta_count",
		"composition_subscription_delta_count",
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]:
		if (
			source.has(field_name)
			and _initialization_failure_field_has_safe_type(
				field_name,
				source.get(field_name)
			)
		):
			sanitized[field_name] = source.get(field_name)
	return sanitized


func lock_player_submission(actor_id: String) -> Dictionary:
	if not _combat_initialized or not is_instance_valid(_combat_owner):
		return _reject_action("combat_runtime_unavailable")
	var runtime_checkpoint := _v075_capture_submission_checkpoint(actor_id)
	if runtime_checkpoint.is_empty():
		return _reject_action("submission_checkpoint_unavailable")
	var checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.submission.%s.%s" % [_batch_id(), actor_id]
	) as Dictionary
	if checkpoint.is_empty():
		return _reject_action("combat_submission_checkpoint_unavailable")
	var commodity_lock := _v076_commodity_prepare_lock(actor_id)
	if not bool(commodity_lock.get("accepted", false)):
		return commodity_lock
	var result := super.lock_player_submission(actor_id)
	var commodity_finish := _v076_commodity_finish_lock(actor_id, commodity_lock, bool(result.get("accepted", false)))
	if not bool(commodity_finish.get("accepted", false)):
		return _fail("commodity_submission_joint_transaction_failed", commodity_finish)
	if not bool(result.get("accepted", false)):
		var runtime_rollback := _v075_restore_submission_checkpoint(
			runtime_checkpoint
		)
		var combat_rollback := _combat_owner.call(
			"rollback_checkpoint",
			checkpoint
		) as Dictionary
		if (
			not bool(runtime_rollback.get("accepted", false))
			or not _rollback_result_accepted(combat_rollback)
		):
			return _fail("submission_rollback_failed", {
				"runtime_rollback": runtime_rollback,
				"combat_rollback": combat_rollback,
			})
		_v075_submission_rollback_count += 1
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	return result


func _v075_capture_submission_checkpoint(actor_id: String) -> Dictionary:
	var dbg_checkpoint := _v075_capture_dbg_checkpoint(actor_id)
	if dbg_checkpoint.is_empty():
		return {}
	return {
		"accepted": true,
		"phase": _phase,
		"runtime_error_count": _runtime_error_count,
		"dbg_checkpoints": [dbg_checkpoint],
	}


func _v075_restore_submission_checkpoint(checkpoint: Dictionary) -> Dictionary:
	var rollback_ok := true
	var rollback_results: Array = []
	var rows := checkpoint.get("dbg_checkpoints", []) as Array
	for row_index in range(rows.size() - 1, -1, -1):
		var row_variant: Variant = rows[row_index]
		var row := row_variant as Dictionary
		var owner := row.get("owner") as Object
		var method_name := str(row.get("rollback_method", ""))
		if (
			owner != null
			and is_instance_valid(owner)
			and not method_name.is_empty()
			and owner.has_method(method_name)
		):
			var result := owner.call(
				method_name,
				row.get("checkpoint", {}) as Dictionary
			) as Dictionary
			rollback_results.append(result.duplicate(true))
			if not _rollback_result_accepted(result):
				rollback_ok = false
		else:
			rollback_ok = false
	_phase = str(checkpoint.get("phase", _phase))
	_runtime_error_count = int(
		checkpoint.get("runtime_error_count", _runtime_error_count)
	)
	return {
		"accepted": rollback_ok,
		"reason_code": "submission_checkpoint_restored"
			if rollback_ok
			else "submission_checkpoint_restore_failed",
		"rollback_results": rollback_results,
	}


func _v075_capture_dbg_checkpoint(owner_id: String) -> Dictionary:
	var owner_variant: Variant = _dbg_by_player.get(owner_id)
	var owner := owner_variant as Object
	if owner == null or not is_instance_valid(owner):
		return {}
	var checkpoint: Variant = {}
	var rollback_method := ""
	if owner.has_method("capture_checkpoint_v1") and owner.has_method(
		"rollback_v1"
	):
		checkpoint = owner.call("capture_checkpoint_v1")
		rollback_method = "rollback_v1"
	elif owner.has_method("capture_checkpoint") and owner.has_method(
		"rollback"
	):
		checkpoint = owner.call("capture_checkpoint")
		rollback_method = "rollback"
	if not checkpoint is Dictionary or (checkpoint as Dictionary).is_empty():
		return {}
	return {
		"owner_id": owner_id,
		"owner": owner,
		"checkpoint": (checkpoint as Dictionary).duplicate(true),
		"rollback_method": rollback_method,
	}


func _rollback_result_accepted(result: Dictionary) -> bool:
	return bool(result.get("accepted", result.get("rolled_back", false)))


func _record_v076_acquisition_leaf_performance(section: String, elapsed_usec: int) -> void:
	_record_combat_projection_performance(section, elapsed_usec)


func acquire_track_item(
	actor_id: String,
	source_instance_id: String
) -> Dictionary:
	var domain := ""
	var source_item: Dictionary = {}
	var v076_leaf_started_ai_acquire_private_before := Time.get_ticks_usec()
	var private_before := _v076_owner_private_card_zone_snapshot(actor_id) if actor_id == _local_player_id else {}
	_record_combat_projection_performance("ai_acquire_private_before", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_private_before)
	if _track_core != null:
		var v076_leaf_started_ai_acquire_v075_track_read := Time.get_ticks_usec()
		var projection := _v075_track_projection(actor_id)
		_record_combat_projection_performance("ai_acquire_v075_track_read", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_v075_track_read)
		var private_facts := (
			projection.get("viewer_private_facts", {}) as Dictionary
		)
		for item_variant in private_facts.get("own_segment_items", []) as Array:
			var item := item_variant as Dictionary
			if str(item.get("instance_id", "")) != source_instance_id:
				continue
			source_item = item.duplicate(true)
			var definition := CardDefinitionsV075.definition(
				str(item.get("card_definition_id", ""))
			)
			domain = CardDefinitionsV075.card_domain(
				str(definition.get("card_type", ""))
			)
			break
	var v076_leaf_started_ai_acquire_super_authority := Time.get_ticks_usec()
	var receipt := super.acquire_track_item(actor_id, source_instance_id)
	_record_combat_projection_performance("ai_acquire_super_authority", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_super_authority)
	_clear_v075_track_projection_cache()
	if bool(receipt.get("accepted", false)):
		var v076_leaf_started_ai_acquire_private_after := Time.get_ticks_usec()
		var private_after := _v076_owner_private_card_zone_snapshot(actor_id) if actor_id == _local_player_id else {}
		_record_combat_projection_performance("ai_acquire_private_after", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_private_after)
		var v076_leaf_started_ai_acquire_presentation := Time.get_ticks_usec()
		_v076_publish_track_acquisition_presentation(
			actor_id,
			source_instance_id,
			source_item,
			receipt,
			private_before,
			private_after
		)
		_record_combat_projection_performance("ai_acquire_presentation", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_presentation)
		_clear_v075_submission_caches()
		if domain == "monster":
			_combat_monster_purchase_count += 1
			if _combat_first_monster_purchase_batch < 0:
				_combat_first_monster_purchase_batch = _batch_number
		elif domain == "military":
			_combat_military_purchase_count += 1
			if _combat_first_military_purchase_batch < 0:
				_combat_first_military_purchase_batch = _batch_number
		if domain in ["monster", "military"]:
			receipt["combat_card_domain"] = domain
			receipt["event_kind"] = "%s_card_purchased" % domain
	return receipt


func _v076_publish_track_acquisition_presentation(
	actor_id: String,
	source_instance_id: String,
	source_item: Dictionary,
	application_receipt: Dictionary,
	private_before: Dictionary,
	private_after: Dictionary
) -> void:
	if actor_id != _local_player_id or source_item.is_empty() or _track_core == null:
		return
	var request_id := "request.track.%s.%d.%s" % [
		actor_id,
		_batch_number,
		source_instance_id.sha256_text().left(12),
	]
	var track_receipt := _track_core.call(
		"authoritative_receipt_v1",
		request_id
	) as Dictionary
	var target_zone := _v076_normalized_card_zone(str(
		application_receipt.get("destination_zone", "")
	))
	var target_collection := (
		"commodity_inventory"
		if target_zone == "commodity_inventory"
		else target_zone
	)
	var new_cards := _v076_new_cards_in_zone(
		private_before,
		private_after,
		target_collection
	)
	if track_receipt.is_empty() or new_cards.size() != 1:
		_v076_deck_lifecycle_lineage_failure_count += 1
		return
	var card_projection := _v076_card_lifecycle_projection(
		new_cards[0] as Dictionary
	)
	if card_projection.is_empty():
		_v076_deck_lifecycle_lineage_failure_count += 1
		return
	_v076_emit_deck_lifecycle_receipt(
		_v076_build_deck_lifecycle_receipt(
		"CARD_ACQUIRE",
		track_receipt,
		{
			"source_zone": "track",
			"target_zone": target_zone,
			"source_track_instance_id": source_instance_id,
			"card_instance_id": str(card_projection.get("instance_id", "")),
			"card_definition_id": str(card_projection.get(
				"definition_id",
				card_projection.get("card_definition_id", "")
			)),
			"card_projection": card_projection,
			"before_zone_counts": _v076_card_zone_counts(private_before),
			"after_zone_counts": _v076_card_zone_counts(private_after),
			"refill_count": 0,
			"reshuffle_count": 0,
		}
		)
	)


func _v076_owner_private_card_zone_snapshot(actor_id: String) -> Dictionary:
	var dbg := _dbg_by_player.get(actor_id) as RefCounted
	if dbg == null or not dbg.has_method("player_projection"):
		return {}
	var projection := dbg.call("player_projection", actor_id) as Dictionary
	var facts := projection.get("facts", {}) as Dictionary
	if facts.is_empty():
		return {}
	return {
		"revision": int(projection.get("revision", -1)),
		"hand": (facts.get("hand", []) as Array).duplicate(true),
		"hand_count": int(facts.get("hand_count", 0)),
		"draw_pile_count": int(facts.get("draw_pile_count", 0)),
		"discard": (facts.get("discard", []) as Array).duplicate(true),
		"discard_count": int(facts.get("discard_count", 0)),
		"commodity_inventory": (
			facts.get("commodity_inventory", []) as Array
		).duplicate(true),
		"commodity_inventory_count": int(facts.get(
			"commodity_inventory_count",
			0
		)),
	}


func _v076_new_cards_in_zone(
	before: Dictionary,
	after: Dictionary,
	zone_name: String
) -> Array:
	var prior_ids: Dictionary = {}
	for card_variant in before.get(zone_name, []) as Array:
		if card_variant is Dictionary:
			prior_ids[str((card_variant as Dictionary).get("instance_id", ""))] = true
	var result: Array = []
	for card_variant in after.get(zone_name, []) as Array:
		if not (card_variant is Dictionary):
			continue
		var card := card_variant as Dictionary
		var instance_id := str(card.get("instance_id", ""))
		if not instance_id.is_empty() and not prior_ids.has(instance_id):
			result.append(card.duplicate(true))
	return result


func _v076_card_lifecycle_projection(card: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for field_name in [
		"instance_id",
		"definition_id",
		"card_definition_id",
		"card_kind",
		"card_type",
		"primary_color",
		"level",
		"origin_class",
		"authority_zone",
		"projection_role",
		"name",
		"title",
		"short_effect",
		"effect",
		"illustration_key",
		"card_frame_key",
	]:
		if card.has(field_name):
			result[field_name] = card.get(field_name)
	if not result.has("definition_id") and result.has("card_definition_id"):
		result["definition_id"] = str(result.get("card_definition_id", ""))
	return result


func _v076_card_projection_by_instance(
	snapshot: Dictionary,
	instance_id: String
) -> Dictionary:
	if instance_id.is_empty():
		return {}
	for zone_name in ["hand", "discard", "commodity_inventory"]:
		for card_variant in snapshot.get(zone_name, []) as Array:
			if (
				card_variant is Dictionary
				and str((card_variant as Dictionary).get("instance_id", ""))
				== instance_id
			):
				return _v076_card_lifecycle_projection(
					card_variant as Dictionary
				)
	return {}


func _v076_card_zone_counts(snapshot: Dictionary) -> Dictionary:
	return {
		"hand_count": int(snapshot.get("hand_count", 0)),
		"draw_pile_count": int(snapshot.get("draw_pile_count", 0)),
		"discard_count": int(snapshot.get("discard_count", 0)),
		"commodity_inventory_count": int(snapshot.get(
			"commodity_inventory_count",
			0
		)),
	}


func _v076_normalized_card_zone(zone_name: String) -> String:
	var value := zone_name.to_lower()
	return {
		"personal_discard": "discard",
		"discard_pile": "discard",
		"player_deck": "draw_pile",
		"deck": "draw_pile",
	}.get(value, value) as String


func _auto_acquire_track_item(actor_id: String) -> Dictionary:
	var v076_leaf_started_ai_acquire_facts := Time.get_ticks_usec()
	var facts := _v075_track_acquisition_facts(actor_id)
	_record_combat_projection_performance("ai_acquire_facts", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_facts)
	if facts.is_empty():
		return _v075_acquisition_noop(
			actor_id,
			"v075_track_acquisition_context_unavailable"
		)
	var v076_leaf_started_ai_acquire_policy := Time.get_ticks_usec()
	var baseline := _combat_ai_adapter.call(
		"choose_track_acquisition",
		facts,
		{"phase": _phase}
	) as Dictionary
	_record_combat_projection_performance("ai_acquire_policy", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_policy)
	_v075_acquisition_hook_count += 1
	var baseline_reason := str(baseline.get("reason_code", ""))
	if not bool(baseline.get("accepted", false)):
		if baseline_reason == "no_legal_track_acquisition":
			return _v075_acquisition_noop(
				actor_id,
				"no_claimable_track_item"
			)
		_v075_acquisition_rejection_count += 1
		return _reject_action(
			"v075_track_acquisition_policy_rejected:%s" % baseline_reason
		)
	var baseline_action := (
		baseline.get("action", {}) as Dictionary
	).duplicate(true)
	if baseline_action.is_empty():
		return _v075_acquisition_noop(
			actor_id,
			"v075_track_acquisition_action_missing"
		)
	var audit := (
		baseline.get("acquisition_audit", {}) as Dictionary
	).duplicate(true)
	var opportunity := int(
		_v075_acquisition_opportunities.get(actor_id, 0)
	) + 1
	_v075_acquisition_opportunities[actor_id] = opportunity
	var warehouse_action := _v075_choose_warehouse_action(
		actor_id,
		facts
	)
	if (
		str(baseline_action.get("card_domain", "")) == "facility"
		and not warehouse_action.is_empty()
		and not _v075_player_has_warehouse(actor_id)
	):
		baseline_action = warehouse_action
	var facility_available := int(
		audit.get("facility_candidate_count", 0)
	) > 0
	var combat_available := int(
		audit.get("monster_candidate_count", 0)
	) > 0 or int(
		audit.get("military_candidate_count", 0)
	) > 0
	var selected := baseline_action
	var selection_reason := "facility_economy_dominant"
	if combat_available and _v075_combat_slot_open(
		actor_id,
		facility_available,
		facts
	):
		var combat_action := _v075_choose_combat_track_action(
			actor_id,
			facts
		)
		if not combat_action.is_empty():
			selected = combat_action
			selection_reason = "bounded_combat_opportunity"
		elif not facility_available:
			_v075_acquisition_deferred_count[actor_id] = int(
				_v075_acquisition_deferred_count.get(actor_id, 0)
			) + 1
			return _v075_acquisition_noop(
				actor_id,
				"v075_combat_candidate_probe_empty"
			)
	elif not facility_available and combat_available:
		_v075_acquisition_deferred_count[actor_id] = int(
			_v075_acquisition_deferred_count.get(actor_id, 0)
		) + 1
		return _v075_acquisition_noop(
			actor_id,
			"v075_combat_acquisition_rate_limited"
		)
	var source_instance_id := str(
		selected.get("source_instance_id", selected.get(
			"card_instance_id",
			""
		))
	)
	if source_instance_id.is_empty():
		_v075_acquisition_rejection_count += 1
		return _reject_action("v075_track_acquisition_source_missing")
	var v076_leaf_started_ai_acquire_supply_proof_before := Time.get_ticks_usec()
	var before := _v075_track_supply_probe()
	_record_combat_projection_performance("ai_acquire_supply_proof_before", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_supply_proof_before)
	if before.is_empty():
		_v075_acquisition_rejection_count += 1
		return _reject_action("v075_track_supply_probe_unavailable")
	var v076_leaf_started_ai_acquire_full_commit := Time.get_ticks_usec()
	var receipt := acquire_track_item(actor_id, source_instance_id)
	_record_combat_projection_performance("ai_acquire_full_commit", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_full_commit)
	var v076_leaf_started_ai_acquire_supply_proof_after := Time.get_ticks_usec()
	var after := _v075_track_supply_probe()
	_record_combat_projection_performance("ai_acquire_supply_proof_after", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_supply_proof_after)
	if after.is_empty():
		_v075_acquisition_no_mutation_violation_count += 1
		return _fail("v075_track_supply_probe_lost_after_acquisition", {})
	var delta := _v075_track_supply_delta(before, after)
	if not _v075_track_delta_is_safe(delta):
		_v075_acquisition_no_mutation_violation_count += 1
		return _fail("v075_track_acquisition_supply_mutation", delta)
	receipt["v075_acquisition_policy_id"] = (
		V075_TRACK_ACQUISITION_POLICY_ID
	)
	receipt["v075_acquisition_opportunity"] = opportunity
	receipt["v075_acquisition_selection_reason"] = selection_reason
	receipt["v075_acquisition_domain"] = str(
		selected.get("card_domain", "")
	)
	receipt["v075_track_delta"] = delta.duplicate(true)
	receipt["track_refill_mode_id"] = V075_TRACK_REFILL_MODE_ID
	receipt["track_slow_sushi_motion"] = V075_TRACK_SLOW_SUSHI_MOTION
	receipt["immediate_refill_on_acquisition"] = (
		V075_TRACK_IMMEDIATE_REFILL_ON_ACQUISITION
	)
	if bool(receipt.get("accepted", false)):
		var domain := str(selected.get("card_domain", ""))
		_v075_acquisition_last_domain[actor_id] = domain
		if domain == "facility":
			_v075_acquisition_facility_count[actor_id] = int(
				_v075_acquisition_facility_count.get(actor_id, 0)
			) + 1
			_v075_acquisition_facility_since_combat[actor_id] = int(
				_v075_acquisition_facility_since_combat.get(actor_id, 0)
			) + 1
		elif domain == "monster":
			_v075_acquisition_monster_count[actor_id] = int(
				_v075_acquisition_monster_count.get(actor_id, 0)
			) + 1
			_v075_acquisition_facility_since_combat[actor_id] = 0
			_v075_acquisition_last_combat_opportunity[actor_id] = (
				opportunity
			)
		elif domain == "military":
			_v075_acquisition_military_count[actor_id] = int(
				_v075_acquisition_military_count.get(actor_id, 0)
			) + 1
			_v075_acquisition_facility_since_combat[actor_id] = 0
			_v075_acquisition_last_combat_opportunity[actor_id] = (
				opportunity
			)
	else:
		if str(receipt.get("reason_code", "")).contains("fixed_purchase_credit_unavailable"):
			return _v075_acquisition_noop(actor_id, "fixed_purchase_credit_unavailable")
		_v075_acquisition_rejection_count += 1
	return receipt


func _v075_track_acquisition_facts(actor_id: String) -> Dictionary:
	if (
		_track_core == null
		or _asset_state.is_empty()
		or not _player_ids.has(actor_id)
	):
		return {}
	var v076_leaf_started_ai_acquire_facts_track_read := Time.get_ticks_usec()
	var projection := _v075_track_projection(actor_id)
	_record_combat_projection_performance("ai_acquire_facts_track_read", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_facts_track_read)
	var private_facts := (
		projection.get("viewer_private_facts", {}) as Dictionary
	)
	var own_items := private_facts.get("own_segment_items", []) as Array
	var v076_leaf_started_ai_acquire_facts_asset_read := Time.get_ticks_usec()
	var asset_observation := ASSET_BATCH_CORE.asset_ai_observation(
		_asset_state,
		actor_id
	) as Dictionary
	_record_combat_projection_performance("ai_acquire_facts_asset_read", Time.get_ticks_usec() - v076_leaf_started_ai_acquire_facts_asset_read)
	var available := (
		asset_observation.get("own_available_assets", {}) as Dictionary
	)
	if own_items.is_empty() or not _v075_complete_asset_projection(available):
		return {}
	var cash_acct := _cash_by_player.get(actor_id) as RefCounted
	var can_afford_normal := true
	if cash_acct != null and cash_acct.has_method("normal_card_cash_quote_v1"):
		can_afford_normal = bool((cash_acct.call("normal_card_cash_quote_v1") as Dictionary).get("credits_affordable", true))
	var filtered_items: Array = []
	for item_v in own_items:
		if not (item_v is Dictionary):
			continue
		var item_copy := (item_v as Dictionary).duplicate(true)
		if not can_afford_normal and str(item_copy.get("card_kind", "")) == "normal_card":
			item_copy["claimable"] = false
		filtered_items.append(item_copy)
	return {
		"viewer_player_id": actor_id,
		"own_segment_items": filtered_items,
		"available_unreserved_assets": available.duplicate(true),
	}


func _v075_complete_asset_projection(available: Dictionary) -> bool:
	for color_id in COLORS:
		if not available.has(color_id):
			return false
		var value: Variant = available.get(color_id)
		if typeof(value) != TYPE_INT or int(value) < 0:
			return false
	return true


func _v075_combat_slot_open(
	actor_id: String,
	facility_available: bool,
	facts: Dictionary = {}
) -> bool:
	if (
		not facts.is_empty()
		and _v075_pending_monster_merge_candidate(actor_id, facts)
	):
		return true
	var opportunity := int(
		_v075_acquisition_opportunities.get(actor_id, 0)
	)
	var last_combat_opportunity := int(
		_v075_acquisition_last_combat_opportunity.get(actor_id, -1)
	)
	if (
		last_combat_opportunity >= 0
		and opportunity - last_combat_opportunity
			< V075_COMBAT_ACQUISITION_PERIOD
	):
		return false
	if not facility_available:
		return true
	var facility_count := int(
		_v075_acquisition_facility_count.get(actor_id, 0)
	)
	var combat_count := (
		int(_v075_acquisition_monster_count.get(actor_id, 0))
		+ int(_v075_acquisition_military_count.get(actor_id, 0))
	)
	if combat_count == 0:
		return facility_count >= (
			V075_INITIAL_FACILITY_ACQUISITIONS_BEFORE_COMBAT
		)
	return int(
		_v075_acquisition_facility_since_combat.get(actor_id, 0)
	) >= V075_FACILITY_ACQUISITIONS_BETWEEN_COMBAT


func _v075_pending_monster_merge_candidate(
	actor_id: String,
	facts: Dictionary
) -> bool:
	if not _v075_actor_prefers_monster_upgrade(actor_id):
		return false
	var active_families: Array[String] = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) == "active"
			and int(source.get("rank", 0)) == 1
		):
			var family_id := str(source.get("monster_family_id", ""))
			if not family_id.is_empty() and family_id not in active_families:
				active_families.append(family_id)
	if active_families.is_empty():
		return false
	var known_merge_families := _v075_known_monster_merge_families(
		actor_id,
		active_families
	)
	if known_merge_families.is_empty():
		return false
	for item_variant in facts.get("own_segment_items", []) as Array:
		var item := item_variant as Dictionary
		if (
			not bool(item.get("claimable", false))
			or str(item.get("card_kind", "")) != "normal_card"
		):
			continue
		var definition := CardDefinitionsV075.definition(str(item.get(
			"card_definition_id",
			""
		)))
		if (
			CardDefinitionsV075.card_domain(str(definition.get("card_type", "")))
			== "monster"
			and active_families.has(
				CardDefinitionsV075.monster_family_id_from_card_type(
					str(definition.get("card_type", ""))
				)
			)
			and known_merge_families.has(str(definition.get(
				"merge_family_id",
				""
			)))
		):
			return true
	return false


func _v075_choose_combat_track_action(
	actor_id: String,
	facts: Dictionary
) -> Dictionary:
	var options: Dictionary = {}
	var monster_merge_progress_action: Dictionary = {}
	for domain in ["monster", "military"]:
		var filtered := _v075_filter_track_facts_by_domain(
			facts,
			domain
		)
		if filtered.is_empty():
			continue
		var result := _combat_ai_adapter.call(
			"choose_track_acquisition",
			filtered,
			{"phase": _phase}
		) as Dictionary
		if not bool(result.get("accepted", false)):
			continue
		var action := result.get("action", {}) as Dictionary
		if action.is_empty():
			continue
		if domain == "monster" and _v075_actor_prefers_monster_upgrade(
			actor_id
		):
			var matching_family_action := _v075_choose_matching_monster_action(
				actor_id,
				filtered
			)
			if not matching_family_action.is_empty():
				action = matching_family_action
				if _v075_monster_action_advances_known_merge(actor_id, action):
					monster_merge_progress_action = action.duplicate(true)
		options[domain] = action.duplicate(true)
	if options.is_empty():
		return {}
	# A visible exact merge-family duplicate is the only natural path from the
	# L1-only supply track to a higher-rank monster card. It is owner-private,
	# deterministic information from the player's own hand/discard, so prefer
	# it before alternating between otherwise equivalent combat domains.
	if not monster_merge_progress_action.is_empty():
		return monster_merge_progress_action
	if (
		_v075_actor_prefers_monster_upgrade(actor_id)
		and _v075_has_active_monster(actor_id)
	):
		# Do not dilute an active rank-one family with unrelated replacement
		# cards. A same-family duplicate was handled above; otherwise use a
		# military opportunity or let the caller retain facility dominance.
		if options.has("military"):
			return (options.get("military", {}) as Dictionary).duplicate(true)
		return {}
	if options.size() == 1:
		return (options.values()[0] as Dictionary).duplicate(true)
	var monster_count := int(
		_v075_acquisition_monster_count.get(actor_id, 0)
	)
	var military_count := int(
		_v075_acquisition_military_count.get(actor_id, 0)
	)
	var last_domain := str(
		_v075_acquisition_last_domain.get(actor_id, "")
	)
	var preferred_domain := ""
	if monster_count < military_count:
		preferred_domain = "monster"
	elif military_count < monster_count:
		preferred_domain = "military"
	elif last_domain == "monster":
		preferred_domain = "military"
	elif last_domain == "military":
		preferred_domain = "monster"
	if not preferred_domain.is_empty() and options.has(preferred_domain):
		return (options.get(preferred_domain, {}) as Dictionary).duplicate(
			true
		)
	var best: Dictionary = {}
	for action_variant in options.values():
		var action := action_variant as Dictionary
		if best.is_empty() or _v075_action_precedes(action, best):
			best = action.duplicate(true)
	return best


func _v075_has_active_monster(actor_id: String) -> bool:
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
		):
			return true
	return false


func _v075_filter_track_facts_by_domain(
	facts: Dictionary,
	domain: String
) -> Dictionary:
	var filtered := facts.duplicate(true)
	var items: Array = []
	for item_variant in facts.get("own_segment_items", []) as Array:
		var item := item_variant as Dictionary
		var definition := CardDefinitionsV075.definition(
			str(item.get("card_definition_id", ""))
		)
		var item_domain := CardDefinitionsV075.card_domain(
			str(definition.get("card_type", ""))
		)
		if item_domain == domain:
			items.append(item.duplicate(true))
	if items.is_empty():
		return {}
	filtered["own_segment_items"] = items
	return filtered


func _v075_choose_matching_monster_action(
	actor_id: String,
	facts: Dictionary
) -> Dictionary:
	var active_families: Array[String] = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
		):
			var family_id := str(source.get("monster_family_id", ""))
			if not family_id.is_empty() and family_id not in active_families:
				active_families.append(family_id)
	active_families.sort()
	# While an active rank-one source exists, acquisition is an upgrade
	# commitment: only that source family may be selected. An unrelated family
	# would force a Replace transition before a merge and can strand the two
	# equal-rank cards in different DBG zones. Once no rank-one source remains,
	# normal deployment/replacement choice may consider the owner's other
	# families again.
	var active_rank_one_families: Array[String] = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
			and int(source.get("rank", 0)) == 1
		):
			var family_id := str(source.get("monster_family_id", ""))
			if not family_id.is_empty() and family_id not in active_rank_one_families:
				active_rank_one_families.append(family_id)
	active_rank_one_families.sort()
	var candidate_families := active_families.duplicate()
	if not active_rank_one_families.is_empty():
		candidate_families = active_rank_one_families.duplicate()
	else:
		var personal_families: Array[String] = []
		var dbg_facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
		for zone_name in ["hand", "discard"]:
			for card_variant in dbg_facts.get(zone_name, []) as Array:
				var card := card_variant as Dictionary
				var card_type := str(card.get("card_type", ""))
				if CardDefinitionsV075.card_domain(card_type) != "monster":
					continue
				var family_id := (
					CardDefinitionsV075.monster_family_id_from_card_type(card_type)
				)
				if (
					not family_id.is_empty()
					and family_id not in candidate_families
					and family_id not in personal_families
				):
					personal_families.append(family_id)
		personal_families.sort()
		candidate_families.append_array(personal_families)
	var known_merge_families := _v075_known_monster_merge_families(
		actor_id,
		candidate_families
	)
	for family_id in candidate_families:
		var exact_merge_items: Array = []
		var items: Array = []
		for item_variant in facts.get("own_segment_items", []) as Array:
			var item := item_variant as Dictionary
			if (
				not bool(item.get("claimable", false))
				or str(item.get("card_kind", "")) != "normal_card"
			):
				continue
			var definition := CardDefinitionsV075.definition(
				str(item.get("card_definition_id", ""))
			)
			var card_type := str(definition.get("card_type", ""))
			if (
				CardDefinitionsV075.card_domain(card_type) == "monster"
				and CardDefinitionsV075.monster_family_id_from_card_type(
					card_type
				) == family_id
			):
				items.append(item.duplicate(true))
				if known_merge_families.has(str(definition.get(
					"merge_family_id",
					""
				))):
					exact_merge_items.append(item.duplicate(true))
		if items.is_empty():
			continue
		var filtered := facts.duplicate(true)
		if not exact_merge_items.is_empty():
			filtered["own_segment_items"] = exact_merge_items
		else:
			filtered["own_segment_items"] = items
		var chosen := _combat_ai_adapter.call(
			"choose_track_acquisition",
			filtered,
			{"phase": _phase}
		) as Dictionary
		if bool(chosen.get("accepted", false)):
			return (chosen.get("action", {}) as Dictionary).duplicate(true)
	return {}


func _v075_known_monster_merge_families(
	actor_id: String,
	active_families: Array[String]
) -> Dictionary:
	var result := {}
	# The active rank-one source was created from a normal DBG card that remains
	# in the owner's deck lineage even while its hidden draw-pile position is not
	# projected. The public source proves family membership without exposing or
	# inspecting draw order.
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		var family_id := str(source.get("monster_family_id", ""))
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
			and int(source.get("rank", 0)) == 1
			and family_id in active_families
		):
			result["unit.monster.%s" % family_id] = true
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	for zone_name in ["hand", "discard"]:
		for card_variant in facts.get(zone_name, []) as Array:
			var card := card_variant as Dictionary
			var card_type := str(card.get("card_type", ""))
			if CardDefinitionsV075.card_domain(card_type) != "monster":
				continue
			var family_id := (
				CardDefinitionsV075.monster_family_id_from_card_type(card_type)
			)
			if family_id not in active_families:
				continue
			var merge_family_id := str(card.get("merge_family_id", ""))
			if not merge_family_id.is_empty():
				result[merge_family_id] = true
	return result


func _v075_monster_action_advances_known_merge(
	actor_id: String,
	action: Dictionary
) -> bool:
	var definition := CardDefinitionsV075.definition(
		str(action.get("card_definition_id", ""))
	)
	if CardDefinitionsV075.card_domain(str(definition.get(
		"card_type",
		""
	))) != "monster":
		return false
	var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
		str(definition.get("card_type", ""))
	)
	return _v075_known_monster_merge_families(
		actor_id,
		[family_id]
	).has(str(definition.get("merge_family_id", "")))


func _v075_choose_warehouse_action(
	actor_id: String,
	facts: Dictionary
) -> Dictionary:
	var filtered := facts.duplicate(true)
	var items: Array = []
	for item_variant in facts.get("own_segment_items", []) as Array:
		var item := item_variant as Dictionary
		var definition := CardDefinitionsV075.definition(
			str(item.get("card_definition_id", ""))
		)
		if str(definition.get("card_type", "")) == "warehouse":
			items.append(item.duplicate(true))
	if items.is_empty():
		return {}
	filtered["own_segment_items"] = items
	var chosen := _combat_ai_adapter.call(
		"choose_track_acquisition",
		filtered,
		{"phase": _phase, "actor_id": actor_id}
	) as Dictionary
	if not bool(chosen.get("accepted", false)):
		return {}
	return (chosen.get("action", {}) as Dictionary).duplicate(true)


func _v075_player_has_warehouse(actor_id: String) -> bool:
	for facility_variant in _public_occupied_facilities():
		var facility := facility_variant as Dictionary
		if (
			_facility_owner_id(facility) == actor_id
			and str(facility.get("facility_type", "")) == "warehouse"
		):
			return true
	return false


func _v075_action_precedes(
	left: Dictionary,
	right: Dictionary
) -> bool:
	var left_slot := int(left.get("local_slot_index", 0))
	var right_slot := int(right.get("local_slot_index", 0))
	if left_slot != right_slot:
		return left_slot < right_slot
	var left_score := int(left.get("score", 0))
	var right_score := int(right.get("score", 0))
	if left_score != right_score:
		return left_score > right_score
	return str(left.get("stable_action_key", "")) < str(
		right.get("stable_action_key", "")
	)


func _v075_acquisition_noop(
	actor_id: String,
	reason_code: String
) -> Dictionary:
	return {
		"accepted": true,
		"reason_code": reason_code,
		"actor_id": actor_id,
		"v075_acquisition_policy_id": (
			V075_TRACK_ACQUISITION_POLICY_ID
		),
		"track_refill_mode_id": V075_TRACK_REFILL_MODE_ID,
		"track_slow_sushi_motion": V075_TRACK_SLOW_SUSHI_MOTION,
		"immediate_refill_on_acquisition": (
			V075_TRACK_IMMEDIATE_REFILL_ON_ACQUISITION
		),
		"replacement_count": 0,
		"supply_cursor_delta_on_acquisition": 0,
		"supply_instance_sequence_delta_on_acquisition": 0,
		"supply_rng_draw_delta_on_acquisition": 0,
	}


func _v075_track_supply_probe() -> Dictionary:
	if _track_core == null:
		return {}
	if not _track_core.has_method("debug_snapshot_v074"):
		return {}
	var debug := _track_core.call("debug_snapshot_v074") as Dictionary
	if (
		str(debug.get("schema", "")) != "V074SharedSushiTrackDebugV1"
		or str(debug.get("refill_mode_id", ""))
			!= V075_TRACK_REFILL_MODE_ID
	):
		return {}
	for field_name in [
		"track_revision",
		"item_count",
		"vacancy_count",
		"next_instance_sequence",
		"supply_cursor_total",
		"supply_rng_draw_total",
		"immediate_authoritative_refill_count",
	]:
		if (
			not debug.has(field_name)
			or typeof(debug.get(field_name)) != TYPE_INT
			or int(debug.get(field_name, -1)) < 0
		):
			return {}
	return {
		"track_revision": int(debug.get("track_revision", 0)),
		"item_count": int(debug.get("item_count", 0)),
		"vacancy_count": int(debug.get("vacancy_count", 0)),
		"next_instance_sequence": int(
			debug.get("next_instance_sequence", 0)
		),
		"supply_cursor_total": int(debug.get("supply_cursor_total", 0)),
		"supply_rng_draw_total": int(
			debug.get("supply_rng_draw_total", 0)
		),
		"immediate_authoritative_refill_count": int(
			debug.get("immediate_authoritative_refill_count", 0)
		),
	}


func _v075_track_supply_delta(
	before: Dictionary,
	after: Dictionary
) -> Dictionary:
	return {
		"track_revision_delta": int(after.get("track_revision", 0))
			- int(before.get("track_revision", 0)),
		"track_item_count_delta": int(after.get("item_count", 0))
			- int(before.get("item_count", 0)),
		"vacancy_delta": int(after.get("vacancy_count", 0))
			- int(before.get("vacancy_count", 0)),
		"supply_cursor_delta_on_acquisition": int(
			after.get("supply_cursor_total", 0)
		) - int(before.get("supply_cursor_total", 0)),
		"supply_instance_sequence_delta_on_acquisition": int(
			after.get("next_instance_sequence", 0)
		) - int(before.get("next_instance_sequence", 0)),
		"supply_rng_draw_delta_on_acquisition": int(
			after.get("supply_rng_draw_total", 0)
		) - int(before.get("supply_rng_draw_total", 0)),
		"immediate_authoritative_refill_delta": int(
			after.get("immediate_authoritative_refill_count", 0)
		) - int(before.get("immediate_authoritative_refill_count", 0)),
		"replacement_count": 0,
	}


func _v075_track_delta_is_safe(delta: Dictionary) -> bool:
	return (
		int(delta.get("track_item_count_delta", 0)) in [0, -1]
		and int(delta.get("vacancy_delta", 0)) in [0, 1]
		and int(delta.get("supply_cursor_delta_on_acquisition", 0)) == 0
		and int(delta.get(
			"supply_instance_sequence_delta_on_acquisition",
			0
		)) == 0
		and int(delta.get("supply_rng_draw_delta_on_acquisition", 0)) == 0
		and int(delta.get("immediate_authoritative_refill_delta", 0)) == 0
	)


func legal_card_actions(actor_id: String) -> Array:
	if _phase == "submission" and _v075_submission_legal_actions_cache.has(
		actor_id
	):
		return _append_queued_action_options(actor_id, (
			_v075_submission_legal_actions_cache.get(actor_id, []) as Array
		).duplicate(true))
	if not _combat_initialized or _phase != "submission" or not _player_ids.has(actor_id):
		return super.legal_card_actions(actor_id)
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	return _v075_build_legal_card_actions(actor_id, facts)


func _v075_build_legal_card_actions(actor_id: String, facts: Dictionary) -> Array:
	var result := _facility_actions_for_projected_hand(actor_id, facts)
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		var domain := CardDefinitionsV075.card_domain(
			str(card.get("card_type", ""))
		)
		var raw_combat_options: Array = []
		if domain == "monster":
			raw_combat_options = _monster_card_options(actor_id, card)
		elif domain == "military":
			raw_combat_options = _military_card_options(actor_id, card)
		for raw_variant in raw_combat_options:
			var raw_option := raw_variant as Dictionary
			var typed_candidate: Dictionary = {}
			if domain == "monster":
				typed_candidate = CombatCandidate.monster_candidate(raw_option, 0)
			elif domain == "military":
				typed_candidate = CombatCandidate.military_candidate(raw_option, 0)
			if not typed_candidate.is_empty():
				result.append(typed_candidate)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("option_id", "")) < str(
			right.get("option_id", "")
		)
	)
	if _phase == "submission":
		_v075_submission_legal_actions_cache[actor_id] = result.duplicate(true)
	return result


func _auto_legal_actions(actor_id: String) -> Array:
	var all_options := legal_card_actions(actor_id)
	var result: Array = []
	var known: Dictionary = {}
	for option_variant in all_options:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		var domain := str(option.get("action_domain", "facility"))
		if domain == "monster":
			var candidate: Dictionary = option.duplicate(true)
			if not bool(CombatCandidate.validation_report(candidate).get(
				"valid",
				false
			)):
				candidate = CombatCandidate.monster_candidate(option, 0)
			if candidate.is_empty():
				continue
			candidate["stable_action_key"] = str(
				candidate.get("candidate_fingerprint", "")
			)
			option = candidate
		elif domain == "military":
			var candidate: Dictionary = option.duplicate(true)
			if not bool(CombatCandidate.validation_report(candidate).get(
				"valid",
				false
			)):
				candidate = CombatCandidate.military_candidate(option, 0)
			if candidate.is_empty():
				continue
			candidate["stable_action_key"] = str(
				candidate.get("candidate_fingerprint", "")
			)
			option = candidate
		else:
			result.append(option.duplicate(true))
			continue
		var identity := _combat_option_identity(option)
		if not known.has(identity):
			result.append(option.duplicate(true))
			known[identity] = true
	return result


func _combat_option_identity(option: Dictionary) -> String:
	return "%s|%s|%s|%s" % [
		str(option.get("action_domain", "")),
		str(option.get("card_instance_id", "")),
		str(option.get("target_slot_id", "")),
		str(option.get("monster_card_mode", option.get("task_kind", ""))),
	]


func _dbg_projection(actor_id: String) -> Dictionary:
	if not _v076_boundary_leaf_profile_enabled:
		return super._dbg_projection(actor_id)
	var started := Time.get_ticks_usec()
	var projection := super._dbg_projection(actor_id)
	if projection.get("facts") is Dictionary:
		_record_combat_projection_performance("diagnostic_owner_hand_and_escrow_projection", Time.get_ticks_usec() - started)
	return projection


func _card_in_hand(actor_id: String, card_instance_id: String) -> Dictionary:
	return _v075_read_submission_hand_card(actor_id, card_instance_id, null)


func _v075_read_submission_hand_card(
	actor_id: String, card_instance_id: String, projected_facts: Variant
) -> Dictionary:
	if _phase == "submission":
		var actor_cache := _v075_submission_card_cache.get(
			actor_id,
			{}
		) as Dictionary
		if actor_cache.has(card_instance_id):
			return (
				actor_cache.get(card_instance_id, {}) as Dictionary
			).duplicate(true)
	if projected_facts == null:
		projected_facts = _v075_active_filter_hand(actor_id)
	var result: Dictionary = {}
	if projected_facts is Dictionary:
		for card: Dictionary in (projected_facts as Dictionary).get("hand", []) as Array:
			if str(card.get("instance_id", "")) == card_instance_id:
				result = card.duplicate(true)
				break
	else:
		result = super._card_in_hand(actor_id, card_instance_id)
	if _phase == "submission":
		var actor_cache := _v075_submission_card_cache.get(
			actor_id,
			{}
		) as Dictionary
		actor_cache[card_instance_id] = result.duplicate(true)
		_v075_submission_card_cache[actor_id] = actor_cache
	return result


func queue_card_action(
	actor_id: String,
	card_instance_id: String,
	target_slot_id: String,
	target_binding: Dictionary = {}
) -> Dictionary:
	var card := _card_in_hand(actor_id, card_instance_id)
	var domain := CardDefinitionsV075.card_domain(
		str(card.get("card_type", ""))
	)
	if domain not in ["monster", "military"]:
		var facility_receipt := super.queue_card_action(
			actor_id,
			card_instance_id,
			target_slot_id,
			target_binding
		)
		if bool(facility_receipt.get("accepted", false)):
			_clear_v075_submission_caches()
		return facility_receipt
	if _phase != "submission":
		return _reject_action("submission_window_not_open")
	if not _player_ids.has(actor_id) or bool(
		_locked_by_player.get(actor_id, false)
	):
		return _reject_action("actor_not_available")
	var queue := _queued_by_player.get(actor_id, []) as Array
	if queue.size() >= MAX_ACTIONS_PER_PLAYER:
		return _reject_action("local_queue_full")
	for row_variant in queue:
		if str((row_variant as Dictionary).get(
			"card_instance_id",
			""
		)) == card_instance_id:
			return _reject_action("card_already_queued")
	var selected := _combat_option_by_identity(
		actor_id,
		card_instance_id,
		target_slot_id,
		target_binding
	)
	if selected.is_empty():
		return _reject_action("combat_target_binding_invalid_or_stale")
	var card_action_validation := _validate_card_action_binding(
		actor_id,
		selected.get("card_action_binding", {}) as Dictionary
	)
	if not bool(card_action_validation.get("accepted", false)):
		return _reject_action(str(card_action_validation.get(
			"reason_code",
			"combat_card_action_binding_invalid_or_stale"
		)))
	var card_action_binding := (
		card_action_validation.get("binding", {}) as Dictionary
	).duplicate(true)
	if (
		str(card_action_binding.get("card_instance_id", ""))
			!= card_instance_id
		or str(card_action_binding.get("card_definition_id", ""))
			!= str(card.get("definition_id", ""))
	):
		return _reject_action("combat_card_action_binding_identity_mismatch")
	var action_id := _next_submission_action_id(actor_id)
	var reservation_binding := {
		"actor_id": actor_id,
		"action_id": action_id,
		"card_instance_id": card_instance_id,
		"card_definition_id": str(card.get("definition_id", "")),
	}
	var reservation := _reserve_card_submission(actor_id, reservation_binding)
	if not bool(reservation.get("accepted", false)):
		return _reject_action(str(reservation.get(
			"reason_code",
			"combat_card_submission_reservation_failed"
		)))
	card_action_binding = _authoritative_card_action_binding(
		actor_id,
		card_instance_id
	)
	if (
		card_action_binding.is_empty()
		or str(card_action_binding.get("authoritative_zone", ""))
			!= "committed_escrow"
	):
		_release_card_submission(actor_id, reservation_binding)
		return _reject_action("combat_card_escrow_binding_unavailable")
	var binding := {
		"actor_id": actor_id,
		"action_id": action_id,
		"card_instance_id": card_instance_id,
		"card_definition_id": str(card.get("definition_id", "")),
		"target_slot_id": target_slot_id,
		"target_region_id": str(selected.get("target_region_id", "")),
		"target_source_instance_id": str(
			selected.get("target_source_instance_id", "")
		),
		"target_monster_source_instance_id": str(
			selected.get("target_monster_source_instance_id", "")
		),
		"monster_card_mode": str(selected.get("monster_card_mode", "")),
		"task_kind": str(selected.get("task_kind", "")),
		"action_domain": domain,
		"target_bound": true,
		"card_action_binding": card_action_binding,
		"authority_zone": "committed_escrow",
		"card_reservation_request_id": str(
			reservation.get("request_id", "")
		),
	}
	for lineage_field in [
		"option_id",
		"candidate_id",
		"variant_type",
		"candidate_fingerprint",
		"target_binding",
		"prebound_monster_action",
		"military_target_envelope",
		"expected_world_revision",
		"expected_region_revision",
		"expected_hp_revision",
		"target_source_generation",
		"card_generation",
	]:
		if not selected.has(lineage_field):
			continue
		var lineage_value: Variant = selected.get(lineage_field)
		if lineage_value is Dictionary:
			binding[lineage_field] = (
				lineage_value as Dictionary
			).duplicate(true)
		elif lineage_value is Array:
			binding[lineage_field] = (
				lineage_value as Array
			).duplicate(true)
		else:
			binding[lineage_field] = lineage_value
	queue.append(binding)
	_queued_by_player[actor_id] = queue
	_clear_v075_submission_caches()
	var receipt := {
		"accepted": true,
		"reason_code": "v075_combat_card_action_prebound",
		"actor_id": actor_id,
		"action_domain": domain,
		"binding": binding.duplicate(true),
		"queue_size": queue.size(),
	}
	action_queued.emit(receipt)
	_emit_local_state()
	return receipt


func queue_monster_card_action(
	actor_id: String,
	card_instance_id: String,
	monster_card_mode: String,
	target_region_id: String = "",
	target_source_instance_id: String = "",
	prebound_candidate: Dictionary = {}
) -> Dictionary:
	if (
		prebound_candidate.is_empty()
		or not bool(CombatCandidate.validation_report(
			prebound_candidate
		).get("valid", false))
		or str(prebound_candidate.get("action_domain", "")) != "monster"
		or str(prebound_candidate.get("card_instance_id", "")) != card_instance_id
		or str(prebound_candidate.get("monster_card_mode", "")) != monster_card_mode
		or str(prebound_candidate.get("target_region_id", "")) != target_region_id
		or str(prebound_candidate.get("target_source_instance_id", ""))
			!= target_source_instance_id
		or str(prebound_candidate.get("candidate_fingerprint", "")).is_empty()
	):
		return _reject_action("monster_prebound_candidate_missing_or_mismatched")
	return queue_card_action(
		actor_id,
		card_instance_id,
		str(prebound_candidate.get("target_slot_id", "")),
		prebound_candidate
	)


func _reserve_card_submission(
	actor_id: String,
	binding: Dictionary
) -> Dictionary:
	var pending := (_queued_by_player.get(actor_id, []) as Array).duplicate(true)
	pending.append(binding.duplicate(true))
	var preview := _v075_submission_asset_plan(actor_id, pending)
	if not bool(preview.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": str(preview.get("reason_code", "submission_asset_preview_failed")),
		}
	return super._reserve_card_submission(actor_id, binding)


func _v076_ai_available_open_read_scope(actor_id: String) -> Dictionary:
	var previous := {"scope": _v076_ai_available_read_scope, "record": _v076_ai_available_read_record}
	_v076_ai_available_read_scope = {}
	_v076_ai_available_read_record = {}
	if _v076_ai_available_read_scope_enabled and Thread.is_main_thread():
		_v076_ai_available_read_scope = {"actor_id": actor_id}
		# Private Owner-issued identity witness; a supplied Dictionary, even if
		# readonly, cannot claim that it came from these actual native producers.
		_v076_ai_available_read_record = {"scope": _v076_ai_available_read_scope, "actor_id": actor_id}
	return previous


func _v076_ai_available_close_read_scope(previous: Dictionary) -> void:
	_v076_ai_available_read_scope = previous.get("scope", {}) as Dictionary
	_v076_ai_available_read_record = previous.get("record", {}) as Dictionary


func _v076_ai_available_scope_matches(actor_id: String) -> bool:
	return _v076_ai_available_read_scope_enabled and Thread.is_main_thread() \
		and _v076_ai_available_read_scope.get("actor_id") == actor_id \
		and _v076_ai_available_read_record.get("actor_id") == actor_id \
		and is_same(_v076_ai_available_read_scope, _v076_ai_available_read_record.get("scope"))


func _v076_ai_available_asset_view(actor_id: String) -> Dictionary:
	if _v076_ai_available_scope_matches(actor_id):
		var captured: Variant = _v076_ai_available_read_record.get("asset_view")
		if captured is Dictionary and (captured as Dictionary).is_read_only():
			_record_combat_projection_performance("ai_available_scope_asset_hit", 0)
			return captured as Dictionary
	# Keep the original complete native validation and projection producer. This
	# call is lazy at the original planner position, including invalid states.
	var started_usec := Time.get_ticks_usec()
	var actual := ASSET_BATCH_CORE.monster_skill_available_asset_view(_asset_state, actor_id)
	_record_combat_projection_performance("ai_available_scope_asset_native", Time.get_ticks_usec() - started_usec)
	if _v076_ai_available_scope_matches(actor_id) and FrozenNativeContext.is_detachable_data(actual):
		_v076_ai_available_read_record["asset_view"] = FrozenNativeContext.detached_read_only(actual)
	return actual


func _v076_ai_available_store_deck_projection(actual: Dictionary) -> bool:
	if not FrozenNativeContext.is_detachable_data(actual):
		return false
	var frozen := FrozenNativeContext.detached_read_only(actual)
	var cards := _v075_submission_preview_cards_by_instance(frozen.get("facts", {}) as Dictionary)
	_v076_ai_available_read_record["dbg_projection"] = frozen
	_v076_ai_available_read_record["queued_cards"] = FrozenNativeContext.detached_read_only(cards)
	return true


func _v076_ai_available_queued_card(actor_id: String, card_id: String) -> Dictionary:
	if not _v076_ai_available_scope_matches(actor_id):
		return _card_for_queued_action(actor_id, card_id)
	var captured: Variant = _v076_ai_available_read_record.get("dbg_projection")
	var cards_variant: Variant = _v076_ai_available_read_record.get("queued_cards")
	if not (captured is Dictionary and cards_variant is Dictionary \
			and (captured as Dictionary).is_read_only() \
			and (cards_variant as Dictionary).is_read_only()):
		var started_usec := Time.get_ticks_usec()
		var actual := _dbg_projection(actor_id)
		_record_combat_projection_performance("ai_available_scope_dbg_native", Time.get_ticks_usec() - started_usec)
		if not _v076_ai_available_store_deck_projection(actual):
			return _card_for_queued_action(actor_id, card_id)
		cards_variant = _v076_ai_available_read_record["queued_cards"]
	else:
		_record_combat_projection_performance("ai_available_scope_dbg_hit", 0)
	# Original native lookup scans committed escrow before hand and returns the
	# first detached match. The existing advisory map preserves that exact order.
	return ((cards_variant as Dictionary).get(card_id, {}) as Dictionary).duplicate(true)


func _v075_submission_asset_plan(actor_id: String, pending: Array) -> Dictionary:
	# This is read-only. Card escrow and six-color reservation keep their existing
	# owners; the batch core still reserves assets only at successful queue lock.
	var v076_leaf_started_ai_available_plan_asset_read := Time.get_ticks_usec()
	var asset_view := _v076_ai_available_asset_view(actor_id)
	_record_combat_projection_performance("ai_available_plan_asset_read", Time.get_ticks_usec() - v076_leaf_started_ai_available_plan_asset_read)
	var available := asset_view.get("own_available_assets", {}) as Dictionary
	var v076_leaf_started_plan := Time.get_ticks_usec()
	var result := _v075_submission_asset_plan_with_available(actor_id, pending, available)
	_record_combat_projection_performance("ai_available_plan_full_queue", Time.get_ticks_usec() - v076_leaf_started_plan)
	return result


func _v075_submission_asset_plan_with_available(
	actor_id: String,
	pending: Array,
	available: Dictionary,
	preview_cards_by_instance: Variant = null
) -> Dictionary:
	# Advisory callers may supply their own index. A live plan can read its
	# native actor once while checking multiple cards in this synchronous call.
	if not _v075_complete_asset_projection(available):
		return {"accepted": false, "reason_code": "submission_asset_authority_invalid"}
	var actions: Array = []
	var known_card_ids := {}
	var read_live_cards := preview_cards_by_instance == null and pending.size() > 1 \
			and _phase == "submission" and _v076_ai_available_read_scope.is_empty() \
			and _v076_ai_available_read_record.is_empty() and _v075_has_native_hand_source(actor_id)
	for index in range(pending.size()):
		if not pending[index] is Dictionary:
			return {"accepted": false, "reason_code": "submission_card_identity_invalid"}
		var binding := pending[index] as Dictionary
		var card_id := str(binding.get("card_instance_id", ""))
		if str(binding.get("action_domain", "")) == "commodity":
			var goods: Dictionary = binding.get("commodity_install_binding", {})
			if not _v076_installation_enabled() or not CommodityWire.closed(goods, ["owner_id", "card", "facility", "mode"]) \
					or goods.owner_id != actor_id or not (goods.card is Dictionary) or not (goods.facility is Dictionary) \
					or goods.mode not in ["production", "demand"] or known_card_ids.has(card_id) \
					or not bool(CommoditySourceAdapter.native_commodity_rows(actor_id, [goods.card]).get("accepted", false)) \
					or goods.card.instance_id != card_id or goods.card.commodity_id != binding.get("card_definition_id") \
					or not CommodityWire.closed(goods.facility, CommoditySourceAdapter.FACILITY_NATIVE_FIELDS):
				return {"accepted": false, "reason_code": "submission_commodity_identity_invalid"}
			known_card_ids[card_id] = true
			var goods_action_id := str(binding.get("action_id", ""))
			var goods_target := ASSET_BATCH_CORE.build_target_binding("binding.asset_preview.%s" % goods_action_id, [goods.facility.facility_id], maxi(1, _batch_number))
			var goods_action := ASSET_BATCH_CORE.build_prebound_action(goods_action_id, "commodity_card", card_id, index, goods.card.commodity_id, goods_target, "commodity." + str(goods.mode), _v076_commodity_zero_cost(), _zero_colors())
			if goods_action.is_empty():
				return {"accepted": false, "reason_code": "submission_commodity_cost_invalid"}
			actions.append(goods_action)
			continue
		var v076_leaf_started_ai_available_plan_card_lookup := Time.get_ticks_usec()
		if read_live_cards:
			var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
			preview_cards_by_instance = _v075_submission_preview_cards_by_instance(facts)
			read_live_cards = false
		var card := (
			((preview_cards_by_instance as Dictionary).get(
				card_id,
				{}
			) as Dictionary).duplicate(true)
			if preview_cards_by_instance is Dictionary
			else _v076_ai_available_queued_card(actor_id, card_id)
		)
		_record_combat_projection_performance("ai_available_plan_card_lookup", Time.get_ticks_usec() - v076_leaf_started_ai_available_plan_card_lookup)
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
			maxi(1, _batch_number)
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
	var v076_leaf_started_ai_available_plan_reservation := Time.get_ticks_usec()
	var plan := ASSET_BATCH_CORE._reservation_plan(actions, available)
	_record_combat_projection_performance("ai_available_plan_reservation", Time.get_ticks_usec() - v076_leaf_started_ai_available_plan_reservation)
	return {
		"accepted": bool(plan.get("affordable", false)),
		"reason_code": str(plan.get("reason_code", "full_queue_unaffordable")),
		"asset_actions": actions,
		"available_assets": available.duplicate(true),
	}


func _v075_can_share_native_hand_projection(actor_id: String) -> bool:
	return not _v076_ai_available_read_scope_enabled and _v075_has_native_hand_source(actor_id)


func _v075_has_native_hand_source(actor_id: String) -> bool:
	var native_dbg := _dbg_by_player.get(actor_id) as RefCounted
	return Thread.is_main_thread() and get_script() == (V075RuntimeOwner as Script) \
			and is_instance_valid(native_dbg) and native_dbg.get_script() == DBG_CORE


func _v075_active_filter_hand(actor_id: String) -> Variant:
	if Thread.is_main_thread() and _v075_filter_hand_reader.is_valid():
		return _v075_filter_hand_reader.call(actor_id)
	return null


func _v075_active_filter_asset(actor_id: String) -> Variant:
	if Thread.is_main_thread() and _v075_filter_asset_reader.is_valid():
		return _v075_filter_asset_reader.call(actor_id)
	return null


func _auto_action_affordable(actor_id: String, option: Dictionary, queue: Array) -> bool:
	var card_id := str(option.get("card_instance_id", ""))
	var queue_ids: Array = []
	for binding_variant in queue:
		var binding := binding_variant as Dictionary
		queue_ids.append([binding.get("action_id"), binding.get("card_instance_id"), binding.get("card_definition_id")])
	var cache_key := JSON.stringify([actor_id, int(_asset_state.get("revision", -1)), card_id, queue_ids])
	if _v075_ai_submission_asset_preview_cache.has(cache_key):
		var v076_leaf_started_hit := Time.get_ticks_usec()
		var cached_affordable := bool(_v075_ai_submission_asset_preview_cache.get(cache_key, false))
		_record_combat_projection_performance("ai_available_affordable_cache_hit", Time.get_ticks_usec() - v076_leaf_started_hit)
		return cached_affordable
	var share_facts := _v075_can_share_native_hand_projection(actor_id)
	var available: Dictionary = {}
	var facts: Variant = null
	if share_facts:
		var shared_asset_view: Variant = _v075_active_filter_asset(actor_id)
		if not (shared_asset_view is Dictionary):
			shared_asset_view = _v076_ai_available_asset_view(actor_id)
		available = (shared_asset_view as Dictionary).get("own_available_assets", {}) as Dictionary
		if _v075_complete_asset_projection(available):
			facts = _v075_active_filter_hand(actor_id)
			if facts == null:
				facts = _dbg_projection(actor_id).get("facts", {}) as Dictionary
	# Current hand eligibility and queued costs use different zone precedence.
	# They can read the same owner projection during this native advisory call.
	var v076_leaf_started_ai_available_affordable_hand_read := Time.get_ticks_usec()
	var card := _v075_read_submission_hand_card(actor_id, card_id, facts) if facts is Dictionary else _card_in_hand(actor_id, card_id)
	_record_combat_projection_performance("ai_available_affordable_hand_read", Time.get_ticks_usec() - v076_leaf_started_ai_available_affordable_hand_read)
	var pending := queue.duplicate(true)
	pending.append({
		"action_id": "asset.preview.%s" % card_id,
		"card_instance_id": card_id,
		"card_definition_id": str(card.get("definition_id", "")),
	})
	var v076_leaf_started_ai_available_affordable_preview := Time.get_ticks_usec()
	var preview: Dictionary
	if share_facts:
		var preview_cards := _v075_submission_preview_cards_by_instance(facts) if facts is Dictionary else {}
		preview = _v075_submission_asset_plan_with_available(actor_id, pending, available, preview_cards)
	else:
		preview = _v075_submission_asset_plan(actor_id, pending)
	var affordable := bool(preview.get("accepted", false))
	_record_combat_projection_performance("ai_available_affordable_preview", Time.get_ticks_usec() - v076_leaf_started_ai_available_affordable_preview)
	_v075_ai_submission_asset_preview_cache[cache_key] = affordable
	return affordable


func _v075_submission_preview_cards_by_instance(facts: Dictionary) -> Dictionary:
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


func _v075_submission_asset_affordability_by_card(
	actor_id: String,
	snapshot_dbg_facts: Variant = null
) -> Dictionary:
	var result := {}
	var available: Dictionary = {}
	var available_loaded := false
	var facts := (
		snapshot_dbg_facts as Dictionary
		if snapshot_dbg_facts is Dictionary
		else _dbg_projection(actor_id).get("facts", {}) as Dictionary
	)
	var preview_cards := _v075_submission_preview_cards_by_instance(facts)
	var queue := (_queued_by_player.get(actor_id, []) as Array).duplicate(true)
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		# Production facility/monster card_play commits to this public queue.
		# Military cards use the separate private direct-action confirmation.
		if CardDefinitionsV075.card_domain(str(card.get("card_type", ""))) not in ["facility", "monster"]:
			continue
		if not available_loaded:
			var asset_view := ASSET_BATCH_CORE.monster_skill_available_asset_view(_asset_state, actor_id)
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
			preview_cards
		)
		result[card_id] = {
			"accepted": bool(preview.get("accepted", false)),
			"reason_code": str(preview.get("reason_code", "submission_asset_preview_failed")),
		}
	return result


func _v075_release_unaffordable_deadline_actions(actor_id: String) -> Dictionary:
	var queue := (_queued_by_player.get(actor_id, []) as Array).duplicate(true)
	var preview := _v075_submission_asset_plan(actor_id, queue)
	if bool(preview.get("accepted", false)):
		return {"accepted": true, "reason_code": "deadline_queue_affordable", "released_action_ids": []}
	if str(preview.get("reason_code", "")) != "full_queue_unaffordable":
		return {"accepted": false, "reason_code": str(preview.get("reason_code", "submission_asset_preview_failed"))}
	# Every identity was validated above before any release. Keep affordable
	# actions in their original order; return only excess cards to the same hand.
	var available := preview.get("available_assets", {}) as Dictionary
	var retained: Array = []
	var release_ids: Array[String] = []
	var actions := preview.get("asset_actions", []) as Array
	for index in range(actions.size()):
		var trial := retained.duplicate(true)
		trial.append(actions[index])
		if bool(ASSET_BATCH_CORE._reservation_plan(trial, available).get("affordable", false)):
			retained = trial
		else:
			release_ids.append(str((queue[index] as Dictionary).get("action_id", "")))
	var checkpoint := _v075_capture_submission_checkpoint(actor_id)
	if checkpoint.is_empty():
		return {"accepted": false, "reason_code": "submission_checkpoint_unavailable"}
	for action_id in release_ids:
		var released := remove_queued_action(actor_id, action_id)
		if not bool(released.get("accepted", false)):
			var rolled_back := _v075_restore_submission_checkpoint(checkpoint)
			_queued_by_player[actor_id] = queue
			_clear_v075_submission_caches()
			_emit_local_state()
			return {
				"accepted": false,
				"reason_code": "deadline_card_release_failed"
					if bool(rolled_back.get("accepted", false)) else "deadline_card_release_rollback_failed",
			}
	return {
		"accepted": true,
		"reason_code": "unaffordable_deadline_cards_returned_to_hand",
		"released_action_ids": release_ids,
	}


func reorder_queued_action(
	actor_id: String,
	from_index: int,
	to_index: int
) -> Dictionary:
	var receipt := super.reorder_queued_action(
		actor_id,
		from_index,
		to_index
	)
	if bool(receipt.get("accepted", false)):
		_clear_v075_submission_caches()
	return receipt


func remove_queued_action(actor_id: String, action_id: String) -> Dictionary:
	if _v076_installation_enabled():
		var commodity_receipt := _v076_remove_queued_commodity_action(actor_id, action_id)
		if not commodity_receipt.is_empty():
			return commodity_receipt
	var receipt := super.remove_queued_action(actor_id, action_id)
	if bool(receipt.get("accepted", false)):
		_clear_v075_submission_caches()
	return receipt


func queue_military_card_action(
	actor_id: String,
	card_instance_id: String,
	task_kind: String,
	target_region_id: String = "",
	target_monster_source_instance_id: String = "",
	prebound_candidate: Dictionary = {}
) -> Dictionary:
	if (
		card_instance_id.is_empty()
		or prebound_candidate.is_empty()
		or not bool(CombatCandidate.validation_report(
			prebound_candidate
		).get("valid", false))
		or not CapabilityCatalog.is_military_mission_kind(task_kind)
		or str(prebound_candidate.get("action_domain", "")) != "military"
		or str(prebound_candidate.get("card_instance_id", "")) != card_instance_id
		or str(prebound_candidate.get("task_kind", "")) != task_kind
		or str(prebound_candidate.get("target_region_id", "")) != target_region_id
		or str(prebound_candidate.get(
			"target_monster_source_instance_id",
			""
		)) != target_monster_source_instance_id
		or str(prebound_candidate.get("candidate_fingerprint", "")).is_empty()
		or prebound_candidate.get("target_binding")
			!= prebound_candidate.get("military_target_envelope")
	):
		return _reject_action("military_prebound_candidate_missing_or_mismatched")
	return queue_card_action(
		actor_id,
		card_instance_id,
		str(prebound_candidate.get("target_slot_id", "")),
		prebound_candidate
	)


func queue_selected_military_mission(
	actor_id: String,
	task_kind: String,
	parameters: Dictionary = {}
) -> Dictionary:
	var card_instance_id := str(parameters.get("card_instance_id", ""))
	if card_instance_id.is_empty():
		return _reject_action("military_card_option_identity_missing")
	if str(parameters.get("option_id", "")).is_empty():
		return _reject_action("military_option_id_missing")
	if str(parameters.get("target_slot_id", "")).is_empty():
		return _reject_action("military_target_slot_missing")
	if str(parameters.get("owner_player_id", "")) != actor_id:
		return _reject_action("military_option_owner_identity_mismatch")
	var card_action_binding := parameters.get(
		"card_action_binding",
		{}
	) as Dictionary
	if (
		card_action_binding.is_empty()
		or str(parameters.get("candidate_fingerprint", "")).is_empty()
		or not bool(CombatCandidate.validation_report(parameters).get(
			"valid",
			false
		))
		or parameters.get("target_binding")
			!= parameters.get("military_target_envelope")
	):
		return _reject_action("military_card_action_binding_missing")
	var target_region_id := str(parameters.get("target_region_id", ""))
	var target_monster_id := str(parameters.get(
		"target_monster_source_instance_id",
		""
	))
	if (
		(task_kind == "assault_region" and (
			target_region_id.is_empty()
			or not target_monster_id.is_empty()
			or parameters.has("target_source_generation")
		))
		or (task_kind == "assault_monster" and (
			target_monster_id.is_empty()
			or not target_region_id.is_empty()
			or not _positive_int_field(
				parameters,
				"target_source_generation"
			)
		))
		or not CapabilityCatalog.is_military_mission_kind(task_kind)
	):
		return _reject_action("military_target_identity_missing_or_mixed")
	return queue_card_action(
		actor_id,
		card_instance_id,
		str(parameters.get("target_slot_id", "")),
		parameters
	)


## V0.7.6 production composition bridge.  The V075 runtime remains the
## authority for hand membership, card identity, assets and combat state; the
## V076 input Owner only receives this sealed consumer envelope.
func authorize_v076_production_military_bundle(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	if not _combat_initialized or _phase != "submission":
		return _reject_action("v076_production_military_submission_window_closed")
	if not _player_ids.has(actor_id):
		return _reject_action("v076_production_military_actor_invalid")
	var closed_parameters := _v076_closed_military_parameters(parameters)
	if closed_parameters.is_empty():
		return _reject_action("v076_production_military_parameters_not_closed")
	var option := _v076_current_military_option(actor_id, closed_parameters)
	if option.is_empty():
		return _reject_action("v076_production_military_option_stale")
	var card_instance_id := str(option.get("card_instance_id", ""))
	var card := _card_in_hand(actor_id, card_instance_id)
	if card.is_empty():
		return _reject_action("v076_production_military_card_not_in_hand")
	var binding := _validate_card_action_binding(
		actor_id,
		option.get("card_action_binding", {}) as Dictionary
	)
	if not bool(binding.get("accepted", false)):
		return _reject_action(str(binding.get(
			"reason_code",
			"v076_production_military_card_binding_invalid"
		)))
	var actor_index := _player_ids.find(actor_id)
	var envelope := (option.get("military_target_envelope", {}) as Dictionary).duplicate(true)
	if envelope.is_empty():
		return _reject_action("v076_production_military_target_envelope_missing")
	var instance_state := {
		"source_kind": "own_hand",
		"visibility_scope_id": "actor_private",
		"viewer_ref": {
			"actor_ref_id": actor_id,
			"actor_index": actor_index,
		},
		"instance_id": card_instance_id,
		# The Crosswalk consumes the canonical V06 semantic military identity;
		# the existing V075 card definition remains separately bound in the
		# request as catalog_card_id for exact gameplay-definition lookup.
		"card_id": _v076_military_source_card_id(card),
		"queued": false,
		"locked": false,
		"cooldown_remaining_microseconds": 0,
		"card_action_binding": (binding.get("binding", {}) as Dictionary).duplicate(true),
	}
	var authorized_envelope := {
		"envelope": envelope.duplicate(true),
		"envelope_fingerprint": V076StateCodec.fingerprint(envelope),
		"target_region_id": str(option.get("target_region_id", "")),
		"target_monster_source_instance_id": str(option.get(
			"target_monster_source_instance_id", ""
		)),
	}
	var bundle := {
		"schema_version": 1,
		"contract_id": "V076AuthorizedProductionMilitaryBundleV1",
		"actor_id": actor_id,
		"instance_decision_state": instance_state,
		"authorized_envelope_ref": authorized_envelope,
		"parameters": closed_parameters,
		"option": option.duplicate(true),
		"authorization_fingerprint": "",
	}
	bundle["authorization_fingerprint"] = V076StateCodec.fingerprint(
		_v076_without_field(bundle, "authorization_fingerprint")
	)
	if str(bundle.get("authorization_fingerprint", "")).is_empty():
		return _reject_action("v076_production_military_bundle_not_closed")
	return {
		"accepted": true,
		"reason_code": "v076_production_military_bundle_authorized",
		"bundle": bundle,
	}


func validate_v076_production_military_bundle(bundle: Dictionary) -> Dictionary:
	if bundle.is_empty() or str(bundle.get("contract_id", "")) \
		!= "V076AuthorizedProductionMilitaryBundleV1":
		return _reject_action("v076_production_military_bundle_contract_invalid")
	var expected := V076StateCodec.fingerprint(
		_v076_without_field(bundle, "authorization_fingerprint")
	)
	if expected != str(bundle.get("authorization_fingerprint", "")):
		return _reject_action("v076_production_military_bundle_fingerprint_invalid")
	var actor_id := str(bundle.get("actor_id", ""))
	var parameters := bundle.get("parameters", {}) as Dictionary
	var fresh := authorize_v076_production_military_bundle(actor_id, parameters)
	if not bool(fresh.get("accepted", false)):
		return _reject_action(str(fresh.get(
			"reason_code", "v076_production_military_bundle_stale"
		)))
	var fresh_bundle := fresh.get("bundle", {}) as Dictionary
	if fresh_bundle != bundle:
		return _reject_action("v076_production_military_bundle_stale")
	return {
		"accepted": true,
		"reason_code": "v076_production_military_bundle_current",
		"bundle_fingerprint": str(bundle.get("authorization_fingerprint", "")),
		"instance_decision_state": (
			bundle.get("instance_decision_state", {}) as Dictionary
		).duplicate(true),
		"authorized_envelope_ref": (
			bundle.get("authorized_envelope_ref", {}) as Dictionary
		).duplicate(true),
	}


func build_v076_production_military_request(
	actor_id: String,
	submission_id: String,
	parameters: Dictionary,
	bundle: Dictionary
) -> Dictionary:
	var validation := validate_v076_production_military_bundle(bundle)
	if not bool(validation.get("accepted", false)):
		return {"accepted": false, "reason": str(validation.get("reason_code", "bundle_invalid"))}
	var option := bundle.get("option", {}) as Dictionary
	var card := _card_in_hand(actor_id, str(option.get("card_instance_id", "")))
	if card.is_empty():
		return {"accepted": false, "reason": "v076_production_military_card_missing"}
	var task_kind := str(option.get("task_kind", ""))
	var mission_kind := "ASSAULT_REGION" if task_kind == "assault_region" else (
		"ASSAULT_MONSTER" if task_kind == "assault_monster" else ""
	)
	if mission_kind.is_empty():
		return {"accepted": false, "reason": "v076_production_military_mission_invalid"}
	var target_region_id := str(option.get("target_region_id", ""))
	var target_monster_id := str(option.get(
		"target_monster_source_instance_id", ""
	))
	var physical_target_region_id := target_region_id
	if physical_target_region_id.is_empty():
		physical_target_region_id = _v076_production_region_for_monster(
			target_monster_id
		)
	var target_face_id := _v076_production_face_for_target(
		physical_target_region_id
	)
	var source_face_id := _v076_production_source_face_for_actor(actor_id)
	if source_face_id < 0 or target_face_id < 0:
		return {
			"accepted": false,
			"reason": "v076_production_military_physical_face_binding_missing",
		}
	var cost := _zero_colors()
	var color := str(card.get("primary_color", ""))
	var amount := int(card.get("primary_asset_cost", 0))
	if color not in COLORS or amount <= 0:
		return {"accepted": false, "reason": "v076_production_military_asset_cost_invalid"}
	cost[color] = amount
	var reservation_id := "reservation.private.direct.action.%s" % submission_id
	var reservation_request := {
		"schema_version": 1,
		"contract_id": "V076PrivateDirectActionAssetReservationRequestV1",
		"reservation_id": reservation_id,
		"request_id": "request.%s" % submission_id,
		"owner_player_id": actor_id,
		"source_instance_id": str(option.get("card_instance_id", "")),
		"source_generation": maxi(1, int(option.get("card_generation", 1))),
		"asset_snapshot_revision": int(_asset_state.get("revision", 0)),
		"asset_cost_by_color": cost,
		"purpose": "private_direct_action",
		"request_fingerprint": str(bundle.get(
			"authorization_fingerprint", ""
		)),
		"reservation_request_fingerprint": "",
	}
	reservation_request["reservation_request_fingerprint"] = V076StateCodec.fingerprint(
		_v076_without_field(
			reservation_request,
			"reservation_request_fingerprint"
		)
	)
	var request := {
		"schema_version": 1,
		"submission_id": submission_id,
		"actor_id": actor_id,
		"mission_kind": mission_kind,
		"military_unit_uid": v076_military_unit_uid_for_card(
			str(option.get("card_instance_id", ""))
		),
		"catalog_card_id": str(option.get("card_definition_id", "")),
		"card_instance_id": str(option.get("card_instance_id", "")),
		"action_slot_id": str(option.get("target_slot_id", "")),
		"asset_reservation_plan": reservation_request,
		"source_face_id": source_face_id,
		"target_face_id": target_face_id,
		"target_region_id": target_region_id,
		"target_monster_source_instance_id": target_monster_id,
		"target_region_revision": int(option.get(
			"expected_region_revision", _facility_authority_revision()
		)),
		"public_targets": _v076_production_public_targets(),
		"source_effect_id": "effect.%s" % submission_id,
		"producer_sequence": int(parameters.get("producer_sequence", 0)),
	}
	return {"accepted": true, "reason": "", "request": request}


func v076_production_face_binding(value: String) -> int:
	return _v076_production_face_for_target(value)


func v076_production_public_targets() -> Array:
	return _v076_production_public_targets()


func _v076_current_military_option(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	var card_instance_id := str(parameters.get("card_instance_id", ""))
	var target_slot_id := str(parameters.get("target_slot_id", ""))
	if card_instance_id.is_empty() or target_slot_id.is_empty():
		return {}
	var option := _combat_option_by_identity(
		actor_id,
		card_instance_id,
		target_slot_id,
		parameters
	)
	if not option.is_empty():
		return option
	# Another seat may advance the Combat Owner's global revision during the
	# simultaneous submission window. Revalidate the published fingerprint
	# against the otherwise-current canonical candidate so unrelated combat
	# activity cannot strand a still-authorized private military target.
	for option_variant in legal_card_actions(actor_id):
		if not (option_variant is Dictionary):
			continue
		var current := option_variant as Dictionary
		if (
			str(current.get("action_domain", "")) != "military"
			or str(current.get("card_instance_id", "")) != card_instance_id
			or str(current.get("target_slot_id", "")) != target_slot_id
		):
			continue
		if not bool(CombatCandidate.validation_report(current).get(
			"valid",
			false
		)):
			current = CombatCandidate.military_candidate(current, 0)
		if _v076_military_published_candidate_is_current(
			actor_id,
			parameters,
			current
		):
			return current.duplicate(true)
	return {}


func _v076_military_published_candidate_is_current(
	actor_id: String,
	published: Dictionary,
	current: Dictionary
) -> bool:
	if (
		current.is_empty()
		or not bool(CombatCandidate.validation_report(current).get(
			"valid",
			false
		))
		or str(published.get("owner_player_id", "")) != actor_id
		or str(current.get("owner_player_id", "")) != actor_id
		or published.get("target_binding")
			!= published.get("military_target_envelope")
		or current.get("target_binding")
			!= current.get("military_target_envelope")
	):
		return false
	for field_name in [
		"option_id",
		"owner_player_id",
		"card_instance_id",
		"card_action_binding",
		"target_slot_id",
		"task_kind",
		"target_region_id",
		"target_monster_source_instance_id",
		"military_target_envelope",
		"target_binding",
	]:
		if published.get(field_name) != current.get(field_name):
			return false
	var published_world_revision := int(published.get(
		"expected_world_revision",
		0
	))
	var current_world_revision := int(current.get(
		"expected_world_revision",
		0
	))
	if (
		published_world_revision <= 0
		or current_world_revision < published_world_revision
	):
		return false
	var published_fingerprint := str(published.get(
		"candidate_fingerprint",
		""
	))
	if published_fingerprint == str(current.get("candidate_fingerprint", "")):
		return true
	var historical_source := current.duplicate(true)
	historical_source["expected_world_revision"] = published_world_revision
	var historical := CombatCandidate.military_candidate(
		historical_source,
		int(current.get("score", 0))
	)
	return (
		not historical.is_empty()
		and published_fingerprint == str(historical.get(
			"candidate_fingerprint",
			""
		))
	)


func _v076_closed_military_parameters(parameters: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for field_name in [
		"option_id",
		"candidate_fingerprint",
		"owner_player_id",
		"card_instance_id",
		"card_action_binding",
		"target_slot_id",
		"task_kind",
		"target_region_id",
		"target_monster_source_instance_id",
		"military_target_envelope",
		"target_binding",
		"target_source_generation",
		"expected_world_revision",
		"producer_sequence",
	]:
		if parameters.has(field_name):
			result[field_name] = parameters.get(field_name)
	var validation := V076StateCodec.validate(result)
	return result if bool(validation.get("valid", false)) else {}


func _v076_production_public_targets() -> Array:
	var result: Array = []
	for row_variant in _public_occupied_facilities():
		var row := (row_variant as Dictionary).duplicate(true)
		row["facility_generation"] = int(row.get(
			"facility_generation", row.get("generation", 1)
		))
		row["owner_player_id"] = str(row.get(
			"owner_player_id", row.get("owner_id", "")
		))
		row["status"] = str(row.get("status", "active"))
		result.append(row)
	for row_variant in _v075_public_monsters():
		var row := (row_variant as Dictionary).duplicate(true)
		row["runtime_monster_uid"] = _v076_monster_uid_for_source(
			str(row.get("source_instance_id", ""))
		)
		row["source_revision"] = int(row.get("source_revision", 0))
		result.append(row)
	return result


func _v076_production_face_for_target(value: String) -> int:
	if is_instance_valid(_v076_monster_production_adapter):
		return int(_v076_monster_production_adapter.call(
			"production_face_for_region",
			value
		))
	var region_ids := _runtime_region_ids()
	var region_index := region_ids.find(value)
	if region_index < 0:
		return -1
	# Consumer-only binding into the V076 320-face topology. Multiplication by
	# 53 is a full permutation modulo 320, so every production region receives
	# one distinct canonical physical anchor without owning topology or paths.
	return posmod(region_index * 53 + 17, 320)


func _v076_production_source_face_for_actor(actor_id: String) -> int:
	var source_region_id := _v076_production_source_region_for_actor(actor_id)
	return _v076_production_face_for_target(source_region_id)


func _v076_production_source_region_for_actor(actor_id: String) -> String:
	var owned_region_ids: Array[String] = []
	for row_variant in _public_occupied_facilities():
		var row := row_variant as Dictionary
		if str(row.get("owner_player_id", row.get("owner_id", ""))) \
				== actor_id:
			owned_region_ids.append(str(row.get("region_id", "")))
	owned_region_ids.sort()
	if not owned_region_ids.is_empty():
		return owned_region_ids[0]
	var region_ids := _runtime_region_ids()
	var actor_index := _player_ids.find(actor_id)
	if actor_index < 0 or region_ids.is_empty():
		return ""
	# Before the actor owns a facility, its stable seat-index deployment anchor
	# supplies a physical origin. It is a location binding only, never a second
	# military-unit or map-topology state.
	return str(region_ids[actor_index % region_ids.size()])


func _v076_production_region_for_monster(source_id: String) -> String:
	for row_variant in _v075_public_monsters():
		var row := row_variant as Dictionary
		if str(row.get("source_instance_id", "")) == source_id:
			return str(row.get("region_id", ""))
	return ""


func v076_monster_production_consumer_context(source_id: String) -> Dictionary:
	if not _combat_initialized or not is_instance_valid(_combat_owner):
		return {
			"accepted": false,
			"reason_code": "v076_monster_production_combat_not_ready",
		}
	for source_variant in _combat_owner.call("_source_snapshots") as Array:
		var source := source_variant as Dictionary
		if str(source.get("source_instance_id", "")) == source_id:
			return {
				"accepted": true,
				"reason_code": "v076_monster_production_context_ready",
				"source": source.duplicate(true),
				"facilities": _public_occupied_facilities(),
			}
	return {
		"accepted": false,
		"reason_code": "v076_monster_production_source_missing",
	}


func v076_monster_production_receipt_status(movement_id: String) -> Dictionary:
	return {
		"consumed": _v076_monster_production_receipt_fingerprint_by_id.has(
			movement_id
		),
		"result_fingerprint": str(
			_v076_monster_production_receipt_fingerprint_by_id.get(
				movement_id,
				""
			)
		),
	}


static func _committed_monster_region_path(
	state: Dictionary, movement: Dictionary, sequence: int, region_ids: Array
) -> Array[String]:
	var profile := str(movement.get("movement_profile", ""))
	if profile not in ["ground_trample", "flying_no_trample"] or sequence <= 0:
		return []
	var source_id := str(movement.get("source_instance_id", ""))
	var actor: Dictionary = (state.get("monsters", {}) as Dictionary).get(source_id, {})
	if (actor.get("production_cutover") != true or actor.get("status") not in ["ARRIVED", "MAX_DISTANCE"]
		or actor.get("monster_id") != source_id or actor.get("source_generation") != movement.get("source_generation")
		or actor.get("production_movement_id") != movement.get("movement_id") or actor.get("last_move_authority_sequence") != sequence
		or actor.get("movement_class") != ("GROUND" if profile == "ground_trample" else "FLYING")):
		return []
	var route: Dictionary = actor.get("route", {})
	var faces: Array = route.get("face_path", [])
	var index := int(actor.get("route_segment_index", -1))
	var progress := int(actor.get("segment_progress_mu", -1))
	if index < 0 or index >= faces.size() or progress < 0:
		return []
	var travelled := int(movement.get("distance_milli_arc", -1))
	var before := MonsterArcMetric.distance_before_segment(route, index)
	if before < 0 or before + progress != travelled or actor.get("travelled_distance_mu") != travelled:
		return []
	# On a partially travelled edge, the reducer changes physical face exactly at the integer midpoint.
	var last_face_index := index
	if progress > 0:
		var length := MonsterArcMetric.segment_distance_at(route, index)
		if index + 1 >= faces.size() or progress >= length:
			return []
		if progress >= MonsterArcMetric.segment_midpoint_mu(length):
			last_face_index += 1
	if faces[last_face_index] != actor.get("current_face_id"):
		return []
	var owners: Array = state.get("owner_by_face", [])
	var regions: Array[String] = []
	for i in range(last_face_index + 1):
		var face: int = faces[i]
		if face < 0 or face >= owners.size():
			return []
		var owner: int = owners[face]
		if owner < 0 or owner >= region_ids.size():
			return []
		var region: String = region_ids[owner]
		if regions.is_empty() or regions.back() != region:
			regions.append(region)
	if regions.front() != movement.get("start_region_id") or regions.back() != movement.get("destination_region_id"):
		return []
	return regions


func consume_v076_monster_production_result(result: Dictionary) -> Dictionary:
	var plan_entry: Dictionary = _v076_monster_result_plan.call("consume_entry", {"result": result}) as Dictionary
	if bool(plan_entry.get("active", false)) and not bool(plan_entry.get("owned", false)):
		return {"accepted": false, "reason_code": "monster_plan_owned_consume_required"}
	if (
		str(result.get("contract_id", ""))
			!= "V076MonsterProductionConsumerResultV1"
		or str(result.get("movement_id", "")).is_empty()
		or str(result.get("source_instance_id", "")).is_empty()
		or typeof(result.get("source_generation")) != TYPE_INT
		or int(result.get("source_generation", 0)) <= 0
		or not (result.get("movement_payload") is Dictionary)
		or not (result.get("trample_payloads") is Array)
		or not (result.get("facility_damage_intents") is Array)
		or str(result.get("result_fingerprint", "")).is_empty()
	):
		return _reject_action("v076_monster_production_result_shape_invalid")
	var expected_fingerprint := V076StateCodec.fingerprint(
		_v076_without_field(result, "result_fingerprint")
	)
	if expected_fingerprint != str(result.get("result_fingerprint", "")):
		return _reject_action("v076_monster_production_result_fingerprint_invalid")
	var movement_id := str(result.get("movement_id", ""))
	if _v076_monster_production_receipt_fingerprint_by_id.has(movement_id):
		if str(_v076_monster_production_receipt_fingerprint_by_id[movement_id]) \
				!= expected_fingerprint:
			_v076_monster_production_collision_count += 1
			return _reject_action("v076_monster_production_result_collision")
		_v076_monster_production_duplicate_count += 1
		return {
			"accepted": true,
			"reason_code": "v076_monster_production_result_exact_once_replay",
			"duplicate": true,
			"movement_id": movement_id,
		}
	var movement_payload := result.get("movement_payload", {}) as Dictionary
	if (
		str(movement_payload.get("movement_id", "")) != movement_id
		or str(movement_payload.get("source_instance_id", ""))
			!= str(result.get("source_instance_id", ""))
		or int(movement_payload.get("source_generation", 0))
			!= int(result.get("source_generation", 0))
	):
		return _reject_action("v076_monster_production_result_cross_binding_invalid")
	var context := v076_monster_production_consumer_context(
		str(result.get("source_instance_id", ""))
	)
	if not bool(context.get("accepted", false)):
		return context
	var source := context.get("source", {}) as Dictionary
	if int(source.get("source_generation", 0)) != int(result.get(
		"source_generation", -1
	)):
		return _reject_action("v076_monster_production_source_generation_stale")
	var combat_checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.v076.monster.%s" % movement_id
	) as Dictionary
	if combat_checkpoint.is_empty():
		return _reject_action("v076_monster_production_checkpoint_unavailable")
	var runtime_checkpoint := _capture_combat_transaction_state()
	var facility_before := _facility_state.duplicate(true)
	var operation := MonsterSourceCore.build_movement_transition_operation(
		"operation.%s" % movement_id,
		str(result.get("source_instance_id", "")),
		int(result.get("source_generation", 0)),
		str(movement_payload.get("destination_region_id", ""))
	)
	if operation.is_empty():
		return _reject_action("v076_monster_production_transition_invalid")
	var moved := _combat_owner.call(
		"_commit_monster_transition_operation",
		operation,
		"monster_transition"
	) as Dictionary
	if not bool(moved.get("accepted", false)):
		return _rollback_v076_monster_production_failure(
			moved, combat_checkpoint, runtime_checkpoint, facility_before
		)
	var synchronized := _combat_owner.call("_synchronize_skill_sources") as Dictionary
	if not bool(synchronized.get("accepted", false)):
		return _rollback_v076_monster_production_failure(
			synchronized, combat_checkpoint, runtime_checkpoint, facility_before
		)
	var applied := _consume_v076_monster_facility_boundary(
		facility_before,
		result.get("facility_damage_intents", []) as Array
	)
	if not bool(applied.get("accepted", false)):
		return _rollback_v076_monster_production_failure(
			applied, combat_checkpoint, runtime_checkpoint, facility_before
		)
	_facility_state = (
		applied.get("public_batch_state", facility_before) as Dictionary
	).duplicate(true)
	_sync_facility_slots()
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	_v076_monster_production_receipt_fingerprint_by_id[movement_id] = (
		expected_fingerprint
	)
	_v076_monster_production_commit_count += 1
	_combat_owner.call(
		"_record_receipt",
		"monster_moved",
		moved.get("receipt", {}) as Dictionary,
		str(operation.get("operation_id", ""))
	)
	var authority_sequence := int(result.get("kernel_authority_sequence", -1))
	# The rules receipt keeps its original fingerprint. Only the public cue uses the committed travel order.
	var public_movement := movement_payload.duplicate()
	public_movement["ordered_region_path"] = []
	if is_instance_valid(_v076_time_kernel) and movement_payload.get("movement_profile") in ["ground_trample", "flying_no_trample"]:
		var monster_state: Dictionary = _v076_time_kernel.call("domain_state", MonsterL1Codec.DOMAIN_ID)
		public_movement["ordered_region_path"] = _committed_monster_region_path(
			monster_state, movement_payload, authority_sequence, _runtime_region_ids()
		)
	_publish_combat_event(
		"monster_moved",
		public_movement,
		movement_id,
		movement_id,
		str(movement_payload.get("movement_receipt_fingerprint", "")),
		authority_sequence
	)
	for trample_variant in result.get("trample_payloads", []) as Array:
		var trample := trample_variant as Dictionary
		var trample_id := str(trample.get("trample_region_receipt_id", ""))
		# Keep the original source witness. The public observer can join this movement
		# to the same committed facility receipts that will be published below.
		var linked_ids: Array[String] = []
		var intent_ids: Array = trample.get("facility_damage_intent_receipt_ids", [])
		for receipt: Dictionary in applied.get("newly_committed_receipts", []):
			if receipt.get("accepted", false) and receipt.get("combat_receipt_id") in intent_ids:
				linked_ids.append(receipt["receipt_id"])
		var public_trample := trample.duplicate()
		public_trample["facility_damage_receipt_ids"] = linked_ids
		_publish_combat_event(
			"monster_trample_resolved",
			public_trample,
			trample_id,
			trample_id,
			PresentationReceiptIdentity.source_fingerprint(trample_id, trample),
			authority_sequence
		)
	_emit_facility_damage_events(
		applied.get("newly_committed_receipts", []) as Array
	)
	return {
		"accepted": true,
		"reason_code": "v076_monster_production_result_consumed",
		"duplicate": false,
		"movement_id": movement_id,
		"movement_presentation_count": 1,
		"trample_presentation_count": (
			result.get("trample_payloads", []) as Array
		).size(),
		"facility_damage_receipt_count": (
			applied.get("newly_committed_receipts", []) as Array
		).size(),
	}


# Same-receipt scheduling only. The private producer retains the complete
# primitive plan, its native job, and its input witness; no caller supplies a
# trusted plan or a certificate. The original consume function commits once.
func _create_v076_monster_result_plan() -> Callable:
	var weak_owner: WeakRef = weakref(self)
	var record: Dictionary = {}
	var source_cache: Dictionary = {}
	var serial: Array[int] = [0]
	var last_metrics: Dictionary = {}
	var last_private_metrics: Dictionary = {}
	return func(operation: String, arguments: Dictionary = {}) -> Dictionary:
		var private_lane: bool = operation in ["request_private", "resume_private"]
		if private_lane:
			operation = "begin" if operation == "request_private" else "resume"
		var plan_kind: String = "private_skill" if private_lane else "movement"
		var live: Variant = weak_owner.get_ref()
		if not is_instance_valid(live) or not Thread.is_main_thread():
			return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "monster_plan_main_owner_required"}
		if operation == "status":
			return {"accepted": true, "active": not record.is_empty(), "pending": not record.is_empty(),
				"guard_blocked": not str(record.get("fault", "")).is_empty(), "fault_reason": str(record.get("fault", "")),
				"tick": int(record.get("tick", -1)), "plan_token": str(record.get("token", "")),
				"plan_kind": str(record.get("kind", "")), "last_metrics": last_metrics.duplicate(true),
				"last_private_metrics": last_private_metrics.duplicate(true), "writes_authority": false}
		if operation == "consume_entry":
			if record.is_empty():
				return {"active": false, "owned": false}
			var owned_entry: bool = str(record.get("kind", "")) == "movement" and bool(record.get("executing", false)) and not bool(record.get("consume_entered", false)) and is_same(arguments.get("result"), record.get("result"))
			if owned_entry:
				record["consume_entered"] = true
			return {"active": true, "owned": owned_entry}
		if operation == "close":
			if not is_instance_valid(arguments.get("port")) or not is_same(arguments.get("port"), live._v076_projection_port):
				return {"accepted": false, "reason_code": "monster_plan_shutdown_port_invalid", "authority_writes": 0}
			if not record.is_empty():
				var closing_job: Variant = record.get("job")
				if closing_job != null:
					closing_job.call("cancel")
					# Teardown is the only permitted wait for still-running work.
					closing_job.call("close_for_shutdown")
				record.clear()
			return {"accepted": true, "pending": false, "authority_writes": 0}
		if operation == "apply":
			# No public caller can access record or turn on this owned execution.
			if record.is_empty():
				return {"handled": false}
			if not bool(record.get("executing", false)) or not bool(record.get("consume_entered", false)):
				return {"handled": true, "result": {"accepted": false, "reason_code": "monster_plan_owned_execution_required"}}
			if bool(record.get("apply_taken", false)):
				return {"handled": true, "result": {"accepted": false, "reason_code": "monster_plan_apply_already_taken"}}
			if var_to_bytes([arguments.get("public_batch_state"), arguments.get("intents")]) != record.get("apply_input_witness"):
				record["apply_fault"] = "monster_plan_apply_input_changed"
				return {"handled": true, "result": {"accepted": false, "reason_code": "monster_plan_apply_input_changed"}}
			var joined_plan: Dictionary = record.get("plan", {}) as Dictionary
			if joined_plan.is_empty():
				return {"handled": true, "result": {"accepted": false, "reason_code": "monster_plan_owned_output_missing"}}
			record["apply_taken"] = true
			# Original entry invalidation occurs here, at its original authority
			# boundary, even on failure. The worker only calculated private data.
			live._invalidate_v075_debug_snapshot_cache()
			var deltas: Dictionary = joined_plan.get("counter_deltas", {}) as Dictionary
			for counter: String in ["_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count", "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count"]:
				live.set(counter, int(live.get(counter)) + int(deltas.get(counter, 0)))
			var applied: Dictionary = joined_plan.get("result", {}) as Dictionary
			# Keep failed attempt/replay/collision audit deltas. The original
			# caller's rollback restores exactly its original checkpoint fields.
			if bool(applied.get("accepted", false)):
				var updates: Dictionary = joined_plan.get("updates", {}) as Dictionary
				if not updates.is_empty():
					live._processed_facility_damage_intents = (updates.get("processed", {}) as Dictionary).duplicate(true)
					live._facility_effect_commit_witness = (updates.get("witnesses", {}) as Dictionary).duplicate(true)
					live._facility_damage_bridge_state = (updates.get("bridge_state", {}) as Dictionary).duplicate(true)
			# Do not publish or assign _facility_state here. The unchanged original
			# movement consume owns its final assignment/sync/event order.
			return {"handled": true, "result": applied}
		if operation not in ["begin", "resume"]:
			return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "monster_plan_operation_invalid"}
		if operation == "begin":
			if not record.is_empty():
				return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "monster_plan_already_active"}
			var flag: String = "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_SKILL_FACILITY_PENDING" if private_lane else "SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_FACILITY_PLAN_PENDING"
			if OS.get_environment(flag) != "1":
				if private_lane:
					return live.request_private_monster_skill(str(arguments.get("actor_id", "")), arguments.get("parameters", {}) as Dictionary)
				return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "monster_plan_experiment_disabled"}
		else:
			if record.is_empty():
				return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "monster_plan_cursor_missing"}
			if str(record.get("kind", "")) != plan_kind:
				return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "monster_plan_owned_kind_changed"}
			if not str(record.get("fault", "")).is_empty():
				return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
		var started_usec: int = Time.get_ticks_usec()
		var port: Variant = arguments.get("port")
		var tick: int = int(arguments.get("tick", -1))
		var binding: Dictionary
		if private_lane:
			binding = live._v076_private_skill_facility_plan_binding(port, tick, source_cache)
		else:
			binding = live._v076_monster_result_plan_binding(port, tick, source_cache)
		if not bool(binding.get("accepted", false)):
			if operation == "begin":
				if private_lane:
					# Before the request runs, the same original synchronous entry
					# is safe exactly once. Never replay a post-request context.
					return live.request_private_monster_skill(str(arguments.get("actor_id", "")), arguments.get("parameters", {}) as Dictionary)
				return binding
			record["fault"] = str(binding.get("reason_code", "monster_plan_source_or_tick_changed"))
			return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
		if operation == "begin":
			# Technical transport checks only. Full business validation remains in
			# the original consume once after join, before any plan is committed.
			var result_value: Variant = arguments.get("result")
			var private_context: Dictionary = {}
			var frozen_private_context: Dictionary = {}
			if private_lane:
				var actor_id: String = str(arguments.get("actor_id", ""))
				if actor_id != str(live._v076_ai_pending_state.get("actor_id", "")) or not (arguments.get("parameters") is Dictionary):
					return {"accepted": false, "pending": false, "reason_code": "private_skill_plan_request_actor_invalid"}
				# Native producer executes the original entry/request/checkpoints
				# once. No caller supplies its result, fee or rollback data.
				var prepared: Dictionary = live._prepare_private_monster_skill_facility_transaction(actor_id, arguments.get("parameters") as Dictionary, "")
				if not bool(prepared.get("accepted", false)):
					return prepared
				private_context = prepared.get("private_context") as Dictionary
				result_value = private_context.get("result")
				if ((result_value as Dictionary).get("facility_damage_intents", []) as Array).is_empty():
					return live._finish_private_monster_skill_facility_synchronously(private_context)
				frozen_private_context = FrozenNativeContext.detached_read_only(private_context)
				if frozen_private_context.is_empty():
					return live._finish_private_monster_skill_facility_synchronously(private_context)
			if not (result_value is Dictionary) or not ((result_value as Dictionary).get("facility_damage_intents") is Array):
				if private_lane:
					return live._finish_private_monster_skill_facility_synchronously(private_context)
				return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "monster_plan_input_requires_original_path"}
			var consumer_result: Dictionary = FrozenNativeContext.detached_read_only(result_value as Dictionary)
			var public_context: Dictionary = PublicActionBatchCore.capture_read_context()
			var policy: PackedByteArray = BatchMaintenancePending._policy_packet(live)
			if consumer_result.is_empty() or public_context.is_empty() or policy.is_empty():
				if private_lane:
					return live._finish_private_monster_skill_facility_synchronously(private_context)
				return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "monster_plan_native_capture_requires_original_path"}
			var input: Dictionary = FrozenNativeContext.detached_read_only({
				"public_batch_state": live._facility_state, "intents": consumer_result.get("facility_damage_intents"),
				"processed": live._processed_facility_damage_intents, "witnesses": live._facility_effect_commit_witness,
				"bridge_state": live._facility_damage_bridge_state, "public_context": public_context,
			})
			if input.is_empty():
				if private_lane:
					return live._finish_private_monster_skill_facility_synchronously(private_context)
				return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "monster_plan_input_requires_original_path"}
			var lease_values: Dictionary = {"binding": binding.get("binding"),
				"movement_id": consumer_result.get("movement_id", ""), "result_fingerprint": consumer_result.get("result_fingerprint", "")}
			if private_lane:
				lease_values["plan_kind"] = "private_skill"
				lease_values["private_request_id"] = (private_context.get("request", {}) as Dictionary).get("request_id", "")
			var lease: Dictionary = FrozenNativeContext.detached_read_only(lease_values)
			if lease.is_empty():
				if private_lane:
					return live._finish_private_monster_skill_facility_synchronously(private_context)
				return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "monster_plan_lease_requires_original_path"}
			var job: RefCounted = FacilityDamagePlanWorkerJob.new()
			var begun: Dictionary = job.call("begin", input, lease) as Dictionary
			if not bool(begun.get("accepted", false)):
				job.call("close_for_shutdown")
				if private_lane:
					return live._finish_private_monster_skill_facility_synchronously(private_context)
				return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": str(begun.get("reason_code", "monster_plan_worker_admission_failed"))}
			serial[0] += 1
			record["job"] = job
			record["kind"] = plan_kind
			if private_lane:
				record["private_context"] = frozen_private_context
				var request_start: int = int(private_context.get("private_request_started_usec", 0))
				record["request_prefix_cpu_usec"] = Time.get_ticks_usec() - request_start if request_start > 0 else 0
			record["token"] = "monster.plan.%d.%d" % [live.get_instance_id(), serial[0]]
			record["tick"] = tick
			record["binding"] = binding.get("binding")
			record["lease"] = lease
			record["result"] = consumer_result
			record["authority_witness"] = live._v076_monster_result_plan_authority_packet(private_lane)
			record["policy_witness"] = policy
			record["apply_input_witness"] = var_to_bytes([input.get("public_batch_state"), input.get("intents")])
			record["admission_usec"] = Time.get_ticks_usec() - started_usec
			record["input_bytes"] = begun.get("input_bytes", 0)
			return {"accepted": true, "pending": true, "fallback_required": false, "plan_token": record["token"], "admission_usec": record["admission_usec"]}
		if binding.get("binding") != record.get("binding") or str(arguments.get("plan_token", "")) != str(record.get("token", "")):
			record["fault"] = "monster_plan_owned_binding_changed"
			return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
		var active_job: Variant = record.get("job")
		if active_job == null or active_job.get_script() != FacilityDamagePlanWorkerJob:
			record["fault"] = "monster_plan_owned_job_changed"
			return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
		if not bool(active_job.call("is_completed")):
			return {"accepted": true, "pending": true, "fallback_required": false, "plan_token": record["token"]}
		var current_context: Dictionary = PublicActionBatchCore.capture_read_context()
		if live._v076_monster_result_plan_authority_packet(private_lane) != record.get("authority_witness") or BatchMaintenancePending._policy_packet(live) != record.get("policy_witness"):
			record["fault"] = "monster_plan_authority_or_policy_changed"
			return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
		var completed: Dictionary = active_job.call("finish", record.get("lease"), current_context) as Dictionary
		if not bool(completed.get("accepted", false)) or bool(completed.get("pending", true)):
			# Never recompute synchronously after an admitted owned job, including
			# a producer result requesting fallback. Preserve the failed tick.
			record["fault"] = str(completed.get("reason_code", "monster_plan_join_failed"))
			if private_lane:
				return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
			return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": record["fault"]}
		var plan: Dictionary = active_job.call("take_finished_plan") as Dictionary
		if plan.is_empty():
			record["fault"] = "monster_plan_one_use_output_missing"
			if private_lane:
				return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
			return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": record["fault"]}
		record["plan"] = plan
		record["executing"] = true
		var commit_started_usec: int = Time.get_ticks_usec()
		var consumed: Dictionary
		if private_lane:
			# Combat/request/cost ran once before admission. Only its facility
			# boundary and unchanged suffix resume; never enter the request again.
			record["consume_entered"] = true
			# Detached mutable locals preserve the original rollback/container
			# mutability; the sealed producer input remains private and frozen.
			var context: Dictionary = (record.get("private_context") as Dictionary).duplicate(true)
			var facility_started_usec: int = live._v076_boundary_profile_start()
			var damage_result: Dictionary = live._consume_v076_monster_facility_boundary(
				context.get("next_public_state") as Dictionary,
				(record.get("result") as Dictionary).get("facility_damage_intents", []) as Array)
			live._record_v076_boundary_profile("private_skill_facility_apply", facility_started_usec)
			if not str(record.get("apply_fault", "")).is_empty() or not bool(record.get("apply_taken", false)):
				record["executing"] = false
				record["fault"] = str(record.get("apply_fault", "private_skill_plan_output_not_taken"))
				return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
			# Keep this diagnostic as CPU segments, excluding producer wall wait.
			var request_started_usec: int = commit_started_usec - int(record.get("request_prefix_cpu_usec", 0))
			consumed = live._complete_private_monster_skill_facility_transaction(context, damage_result, request_started_usec)
		else:
			# This is the unchanged original authoritative movement transaction.
			# Its one facility call consumes only this closure's joined native plan.
			consumed = live.consume_v076_monster_production_result(record.get("result") as Dictionary)
		record["executing"] = false
		var commit_usec: int = Time.get_ticks_usec() - commit_started_usec
		if bool(consumed.get("accepted", false)) and not bool(consumed.get("duplicate", false)) and not bool(record.get("apply_taken", false)):
			record["fault"] = "monster_plan_original_consume_did_not_take_output"
			if private_lane:
				return {"accepted": true, "pending": true, "fallback_required": false, "guard_blocked": true, "reason_code": record["fault"], "plan_token": record.get("token", "")}
			return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": record["fault"]}
		var completed_metrics: Dictionary = {"tick": tick, "plan_kind": plan_kind, "movement_id": (record.get("result") as Dictionary).get("movement_id", ""),
			"facility_intent_count": ((record.get("result") as Dictionary).get("facility_damage_intents", []) as Array).size(),
			"input_bytes": record.get("input_bytes", 0), "admission_usec": record.get("admission_usec", 0),
			"worker_usec": completed.get("worker_usec", 0), "ready_resume_usec": Time.get_ticks_usec() - started_usec,
			"main_original_commit_usec": commit_usec, "accepted": consumed.get("accepted", false),
			"apply_taken_once": record.get("apply_taken", false), "writes_authority_in_worker": false}
		if private_lane:
			last_private_metrics.clear()
			last_private_metrics.merge(completed_metrics, true)
		else:
			last_metrics.clear()
			last_metrics.merge(completed_metrics, true)
		var token: String = str(record.get("token", ""))
		active_job.call("close_for_shutdown")
		record.clear()
		# A legitimate original private-skill rejection is a completed owner
		# result, not a producer/Kernel failure. Its AI rejection audit runs once.
		return {"accepted": true if private_lane else bool(consumed.get("accepted", false)), "pending": false, "fallback_required": false,
			"plan_token": token, "consumer_result": consumed, "reason_code": str(consumed.get("reason_code", "")), "metrics": completed_metrics.duplicate(true)}


func _v076_monster_result_plan_binding(port: Variant, tick: int, cache: Dictionary) -> Dictionary:
	if not Thread.is_main_thread() or not is_instance_valid(port) or not is_same(port, _v076_projection_port) or tick <= 0:
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "monster_plan_native_port_required"}
	if _v076_damage_plan_job != null:
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "monster_plan_other_facility_job_active"}
	if not BatchMaintenancePending._native_sources(self, cache):
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "monster_plan_native_source_unqualified"}
	# Check the physical normalized Owner too. The private native source closure
	# above qualifies all actual Plan/Job/Core imports and their compiled bodies.
	var literal: String = 'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := "%s"' % _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST
	var physical: String = FileAccess.get_file_as_string("res://scripts/v075_runtime/v075_runtime_owner.gd")
	if physical.count(literal) != 1 or physical.replace(literal, 'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := ""').sha256_text().to_upper() != _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST:
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "monster_plan_physical_owner_unqualified"}
	var bound: Dictionary = _v076_monster_production_adapter.call("_monster_receipt_drain_binding", port, tick) as Dictionary
	if not bool(bound.get("accepted", false)):
		return {"accepted": false, "pending": false, "fallback_required": bool(bound.get("fallback_required", false)), "reason_code": str(bound.get("reason", "monster_plan_tick_binding_invalid"))}
	return {"accepted": true, "binding": bound.get("binding")}


# The same producer is permitted only inside the existing AI Runtime consumer.
# Its original movement prefix binding stays unchanged and remains exclusive.
func _v076_private_skill_facility_plan_binding(port: Variant, tick: int, cache: Dictionary) -> Dictionary:
	if not Thread.is_main_thread() or not is_instance_valid(port) or not is_same(port, _v076_projection_port) or tick <= 0:
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "private_skill_plan_native_port_required"}
	if _v076_damage_plan_job != null or not _v076_ai_pending_lane_active or _v076_ai_pending_state.is_empty() or _phase != "submission":
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "private_skill_plan_ai_lane_required"}
	if not BatchMaintenancePending._native_sources(self, cache):
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "private_skill_plan_native_source_unqualified"}
	var literal: String = 'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := "%s"' % _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST
	var physical: String = FileAccess.get_file_as_string("res://scripts/v075_runtime/v075_runtime_owner.gd")
	if physical.count(literal) != 1 or physical.replace(literal, 'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := ""').sha256_text().to_upper() != _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST:
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "private_skill_plan_physical_owner_unqualified"}
	if not is_instance_valid(_v076_monster_production_adapter) or not bool(_v076_monster_production_adapter.call("_monster_receipt_drain_program_qualified", port)):
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "private_skill_plan_physical_composition_unqualified"}
	if not (port is Node) or get_parent() != port or not is_instance_valid(_v076_time_kernel) or _v076_time_kernel.get_parent() != port or _v076_monster_production_adapter.get_parent() != port:
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "private_skill_plan_parent_binding_invalid"}
	if port.get("_runtime_owner") != self or port.get("_v076_kernel") != _v076_time_kernel or port.get("_v076_production_adapter") != _v076_monster_production_adapter \
			or int(port.get("_v076_ai_pending_tick")) != tick or not bool(port.get("_v076_private_tick_active")) \
			or not bool(port.get("_v076_private_runtime_ai_lane")) or not bool(port.get("_v076_private_runtime_started")) \
			or not bool(port.get("_v076_map_worker_candidate_enabled")) or not bool(port.get("_v076_private_damage_pending_enabled")) \
			or not bool(port.get("_v076_ai_tick_pending_enabled")) or str(port.get("_v076_private_phase_cursor")) not in ["runtime_begin", "runtime_resume"]:
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "private_skill_plan_composition_lane_invalid"}
	if tick != _v076_last_committed_tick or tick != int(_v076_time_kernel.call("current_tick")) \
			or int(_v076_ai_pending_state.get("tick", -1)) != tick or _v076_ai_pending_state.get("match_id") != _match_id \
			or int(_v076_ai_pending_state.get("batch", -1)) != _batch_number or int(_v076_ai_pending_state.get("clock", -1)) != _clock_msec \
			or str(_v076_ai_pending_state.get("step", "")) not in ["private_skill", "private_skill_wait"]:
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "private_skill_plan_ai_cursor_invalid"}
	var actor_id: String = str(_v076_ai_pending_state.get("actor_id", ""))
	if actor_id not in _player_ids or (actor_id == _local_player_id and not _automate_local_human):
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "private_skill_plan_ai_actor_invalid"}
	var pending: Dictionary = _v076_time_kernel.call("pending_tick_consumer_snapshot", Callable(port, "_on_v076_tick_committed")) as Dictionary
	if not bool(pending.get("accepted", false)) or int(pending.get("current_tick", -1)) != tick or not str(pending.get("reason", "")).is_empty() \
			or not bool(_v076_time_kernel.get("_tick_consumer_ack_required")) or not bool(_v076_time_kernel.get("_tick_consumer_active")) \
			or not bool(_v076_time_kernel.get("_tick_consumer_pending_mode")) or bool(_v076_time_kernel.get("_tick_consumer_acknowledged")) or bool(_v076_time_kernel.get("_tick_consumer_pending")):
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "private_skill_plan_kernel_pending_contract_invalid"}
	return {"accepted": true, "binding": {
		"consumer_instance_id": port.get_instance_id(), "owner_instance_id": get_instance_id(),
		"adapter_instance_id": _v076_monster_production_adapter.get_instance_id(), "kernel_instance_id": _v076_time_kernel.get_instance_id(),
		"session_sequence": int(port.get("_session_sequence")), "kernel_tick": tick,
		"match_id": _match_id, "batch_number": _batch_number, "owner_clock_msec": _clock_msec,
		"ai_actor_id": actor_id,
	}}


func v076_private_skill_facility_plan_waiting() -> bool:
	var status: Dictionary = _v076_monster_result_plan.call("status") as Dictionary
	return bool(status.get("active", false)) and str(status.get("plan_kind", "")) == "private_skill"


func _v076_monster_result_plan_authority_packet(include_private_skill: bool = false) -> PackedByteArray:
	# Typed authority bytes only. Private request has staged Combat results but
	# Owner assets still contain the pre-request balances until its suffix.
	var values: Dictionary = {"facility_authority": _v076_facility_damage_plan_authority_values(),
		"runtime_transaction": _capture_combat_transaction_state(),
		"combat_authority": _combat_owner.call("_checkpoint_state", false)}
	if include_private_skill:
		var actor_id: String = str(_v076_ai_pending_state.get("actor_id", ""))
		values["private_skill_owner_authority"] = {
			"asset_state": _asset_state, "request_sequence": _combat_request_sequence,
			"submission_entry_count": _private_skill_submission_entry_count,
			"private_request_count": _combat_private_skill_request_count,
			"ai_private_skill_count": _combat_ai_private_skill_count,
			"ai_invalid_target_count": _combat_ai_invalid_target_count,
			"actor_queue": _queued_by_player.get(actor_id, []), "actor_locked": _locked_by_player.get(actor_id, false),
		}
	return var_to_bytes(values)

func begin_v076_monster_production_result_plan(result: Dictionary, port: Object, tick: int) -> Dictionary:
	return _v076_monster_result_plan.call("begin", {"result": result, "port": port, "tick": tick}) as Dictionary


func resume_v076_monster_production_result_plan(port: Object, tick: int, plan_token: String) -> Dictionary:
	return _v076_monster_result_plan.call("resume", {"port": port, "tick": tick, "plan_token": plan_token}) as Dictionary


func close_v076_monster_production_result_plan_for_shutdown(port: Object) -> Dictionary:
	return _v076_monster_result_plan.call("close", {"port": port}) as Dictionary


func v076_monster_production_result_plan_status() -> Dictionary:
	return _v076_monster_result_plan.call("status") as Dictionary


func _consume_v076_monster_facility_boundary(public_batch_state: Dictionary, intents: Array) -> Dictionary:
	var owned: Dictionary = _v076_monster_result_plan.call("apply", {"public_batch_state": public_batch_state, "intents": intents}) as Dictionary
	if bool(owned.get("handled", false)):
		return owned.get("result", {}) as Dictionary
	return _apply_facility_damage_intents(public_batch_state, intents)


func _rollback_v076_monster_production_failure(
	failure: Dictionary,
	combat_checkpoint: Dictionary,
	runtime_checkpoint: Dictionary,
	facility_before: Dictionary
) -> Dictionary:
	var rollback := _rollback_combat_authority_transaction(
		combat_checkpoint,
		runtime_checkpoint
	)
	_facility_state = facility_before.duplicate(true)
	_sync_facility_slots()
	return {
		"accepted": false,
		"reason_code": str(failure.get(
			"reason_code",
			"v076_monster_production_consumer_failed"
		)),
		"rollback_accepted": bool(rollback.get("accepted", false)),
	}


func v076_military_unit_uid_for_card(card_instance_id: String) -> int:
	return absi(card_instance_id.hash()) + 1


func _v076_military_source_card_id(card: Dictionary) -> String:
	var card_type := str(card.get("card_type", ""))
	var rank := int(card.get("level", 0))
	if CardDefinitionsV075.card_domain(card_type) != "military" \
			or rank < 1 or rank > 4:
		return ""
	return "unit.military.%s.rank_%d" % [
		CardDefinitionsV075.military_definition_id_from_card_type(card_type),
		rank,
	]


func _v076_monster_uid_for_source(source_id: String) -> int:
	return absi(source_id.hash()) + 1


func _v076_asset_quantities_for_actor(
	state: Dictionary,
	actor_id: String
) -> Dictionary:
	var players := state.get("players", {}) as Dictionary
	var player := players.get(actor_id, {}) as Dictionary
	var assets := player.get("assets", {}) as Dictionary
	var result := {}
	for color_id in COLORS:
		result[color_id] = int(assets.get(color_id, 0))
	return result


func _v076_bind_asset_consequence_witness(
	envelope: Dictionary,
	projection_count_before: int
) -> void:
	var witness := _v076_last_asset_consequence_witness.duplicate(true)
	if witness.is_empty():
		return
	var mission_receipt := envelope.get("mission_receipt", {}) as Dictionary
	var source_fingerprint := str(mission_receipt.get(
		"receipt_fingerprint", ""
	))
	if source_fingerprint.is_empty() or source_fingerprint != str(witness.get(
		"mission_receipt_fingerprint", ""
	)):
		return
	witness["consequence_id"] = str(envelope.get("consequence_id", ""))
	witness["consequence_fingerprint"] = str(envelope.get(
		"consequence_fingerprint", ""
	))
	witness["task_kind"] = str(mission_receipt.get("task_kind", ""))
	witness["target_region_id"] = str(mission_receipt.get(
		"public_target_region_id",
		mission_receipt.get("target_region_id", "")
	))
	witness["allocated_damage_total"] = int(mission_receipt.get(
		"allocated_damage_total", 0
	))
	witness["facility_damage_intent_count"] = int((
		mission_receipt.get("facility_damage_intents", []) as Array
	).size())
	witness["monster_damage_intent_count"] = int((
		mission_receipt.get("monster_damage_intents", []) as Array
	).size())
	witness["projection_count_before"] = projection_count_before
	witness["projection_count_after"] = _v076_asset_consequence_projection_count
	witness["projection_failure_count"] = (
		_v076_asset_consequence_projection_failure_count
	)
	witness["presentation_count"] = _v076_military_consequence_presentation_count
	witness["consequence_bound"] = true
	witness["witness_fingerprint"] = (
		PresentationReceiptIdentity.canonical_sha256(
			_v076_without_field(witness, "witness_fingerprint")
		)
	)
	_v076_last_asset_consequence_witness = witness
	_invalidate_v075_debug_snapshot_cache()


func v076_commit_production_asset_reservation(plan: Dictionary) -> Dictionary:
	var reservation_id := str(plan.get("reservation_id", ""))
	if reservation_id.is_empty() or _v076_production_asset_reservations.has(reservation_id):
		if _v076_production_asset_reservations.has(reservation_id):
			return (_v076_production_asset_reservations[reservation_id] as Dictionary).duplicate(true)
		return {"accepted": false, "reason": "v076_production_reservation_id_invalid"}
	var request := plan.duplicate(true)
	var prepared := ASSET_BATCH_CORE.prepare_private_direct_action_asset_reservation(
		_asset_state,
		request
	)
	if not bool(prepared.get("accepted", false)):
		return {"accepted": false, "reason": str(prepared.get("reason_code", "v076_production_asset_reservation_rejected"))}
	_asset_state = (prepared.get("state", _asset_state) as Dictionary).duplicate(true)
	_sync_asset_balances()
	var receipt := {
		"accepted": true,
		"authorized": true,
		"committed": true,
		"transaction_id": reservation_id,
		"revision": int(_asset_state.get("revision", 0)),
		"reservation_receipt": (prepared.get("reservation_receipt", {}) as Dictionary).duplicate(true),
		"outcome": "reserved",
	}
	_v076_production_asset_reservations[reservation_id] = receipt.duplicate(true)
	return receipt


func v076_release_production_asset_reservation(
	reservation_id: String,
	reason: String
) -> Dictionary:
	return _v076_settle_production_asset_reservation(
		reservation_id,
		"release",
		{"reason": reason}
	)


func v076_consume_production_asset_reservation(
	reservation_id: String,
	settlement: Dictionary
) -> Dictionary:
	return _v076_settle_production_asset_reservation(
		reservation_id,
		"commit",
		settlement
	)


func _v076_settle_production_asset_reservation(
	reservation_id: String,
	action: String,
	settlement: Dictionary
) -> Dictionary:
	var prior := _v076_production_asset_reservations.get(reservation_id, {}) as Dictionary
	if prior.is_empty():
		return {"accepted": false, "reason": "v076_production_reservation_missing"}
	if str(prior.get("outcome", "")) in ["consumed", "released"]:
		_v076_asset_consequence_duplicate_suppression_count += 1
		return prior.duplicate(true)
	var reservation_receipt := prior.get("reservation_receipt", {}) as Dictionary
	# V07AssetBatchCore seals the original reservation cost under the
	# reservation receipt contract's reserved_asset_cost_by_color field.
	# Keep the production bridge consuming that canonical receipt instead of
	# reconstructing or owning a second asset-cost representation.
	var cost := (reservation_receipt.get("reserved_asset_cost_by_color", {}) as Dictionary).duplicate(true)
	if cost.is_empty():
		cost = _zero_colors()
	var intent := {
		"schema_version": 1,
		"contract_id": "V076PrivateDirectActionAssetSettlementIntentV1",
		"settlement_intent_id": "settlement.%s.%s" % [
			action,
			reservation_id,
		],
		"action": action,
		"reservation_id": reservation_id,
		"request_id": str(reservation_receipt.get("request_id", "")),
		"owner_player_id": str(reservation_receipt.get("owner_player_id", "")),
		"source_instance_id": str(reservation_receipt.get(
			"source_instance_id", ""
		)),
		"asset_cost_by_color": cost,
		"full_reservation_release": action == "release",
		"effect_receipt_id": "effect.receipt.%s" % V076StateCodec.fingerprint(
			settlement
		).substr(0, 24),
		"settlement_fingerprint": "",
	}
	intent["settlement_fingerprint"] = V076StateCodec.fingerprint(
		_v076_without_field(intent, "settlement_fingerprint")
	)
	var owner_player_id := str(reservation_receipt.get(
		"owner_player_id", ""
	))
	var asset_revision_before := int(_asset_state.get("revision", 0))
	var asset_quantities_before := _v076_asset_quantities_for_actor(
		_asset_state,
		owner_player_id
	)
	var settled := (
		ASSET_BATCH_CORE.commit_private_direct_action_asset_reservation(_asset_state, intent)
		if action == "commit"
		else ASSET_BATCH_CORE.release_private_direct_action_asset_reservation(_asset_state, intent)
	)
	if not bool(settled.get("accepted", false)):
		return {"accepted": false, "reason": str(settled.get("reason_code", "v076_production_asset_settlement_rejected"))}
	_asset_state = (settled.get("state", _asset_state) as Dictionary).duplicate(true)
	_sync_asset_balances()
	prior["outcome"] = "consumed" if action == "commit" else "released"
	var settlement_receipt := settled.get("receipt", {}) as Dictionary
	prior["settlement_receipt"] = settlement_receipt.duplicate(true)
	prior["revision"] = int(_asset_state.get("revision", 0))
	_v076_production_asset_reservations[reservation_id] = prior.duplicate(true)
	var asset_quantities_after := _v076_asset_quantities_for_actor(
		_asset_state,
		owner_player_id
	)
	var asset_delta_by_color := {}
	for color_id in COLORS:
		asset_delta_by_color[color_id] = int(asset_quantities_after.get(
			color_id, 0
		)) - int(asset_quantities_before.get(color_id, 0))
	_v076_last_asset_consequence_witness = {
		"schema": "V076AssetConsequenceAuthorityWitnessV1",
		"reservation_id": reservation_id,
		"owner_player_id": owner_player_id,
		"action": action,
		"outcome": str(prior.get("outcome", "")),
		"asset_revision_before": asset_revision_before,
		"asset_revision_after": int(_asset_state.get("revision", 0)),
		"asset_quantities_before": asset_quantities_before,
		"asset_quantities_after": asset_quantities_after,
		"asset_delta_by_color": asset_delta_by_color,
		"reserved_asset_cost_by_color": cost.duplicate(true),
		"reservation_receipt_id": str(reservation_receipt.get(
			"receipt_id", ""
		)),
		"reservation_receipt_fingerprint": str(reservation_receipt.get(
			"receipt_fingerprint", ""
		)),
		"settlement_receipt_id": str(settlement_receipt.get(
			"receipt_id", ""
		)),
		"settlement_receipt_fingerprint": str(settlement_receipt.get(
			"receipt_fingerprint", ""
		)),
		"mission_receipt_fingerprint": str(settlement.get(
			"mission_receipt_fingerprint", ""
		)),
		"asset_debit_count": int(settled.get("asset_debit_count", 0)),
		"consequence_bound": false,
		"witness_fingerprint": "",
	}
	_v076_last_asset_consequence_witness["witness_fingerprint"] = (
		PresentationReceiptIdentity.canonical_sha256(_v076_without_field(
			_v076_last_asset_consequence_witness,
			"witness_fingerprint"
		))
	)
	_invalidate_v075_debug_snapshot_cache()
	return prior.duplicate(true)


func _publish_v076_asset_consequence_projection() -> void:
	_invalidate_v075_snapshot_caches()
	if _v076_projection_scope:
		if _capture_v076_local_projection():
			_v076_asset_consequence_projection_count += 1
		else:
			_v076_asset_consequence_projection_failure_count += 1
		return
	var snapshot := player_snapshot(_local_player_id)
	if snapshot.is_empty():
		_v076_asset_consequence_projection_failure_count += 1
		return
	_v076_asset_consequence_projection_count += 1
	state_changed.emit(snapshot.duplicate(true))


# Candidate only: split production projection AFTER all native damage/fees/
# withdrawal commits, inside the SAME Kernel consumer and authority lease.
# No partial player snapshot is emitted and no mutation is resumed here.
func _v076_military_projection_continuation_authorized(
	flow_port: Object, lease: Dictionary, input_port: Object
) -> bool:
	if not Thread.is_main_thread() or OS.get_environment("V076_MILITARY_PROJECTION_CONTINUATION") != "1" \
			or not is_instance_valid(flow_port) or not is_instance_valid(input_port) \
			or flow_port != get_parent() or flow_port != _v076_projection_port \
			or get_script() != load("res://scripts/v075_runtime/v075_runtime_owner.gd") \
			or flow_port.get_script() != load("res://scripts/v075_runtime/v075_application_flow.gd") \
			or input_port.get_script() != load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") \
			or flow_port.get("_v076_private_direct_action_owner") != input_port \
			or input_port.get_parent() != flow_port or flow_port.get("_runtime_owner") != self \
			or not _v076_projection_scope or not bool(flow_port.get("_v076_projection_capture_active")) \
			or not bool(input_port.get("_private_damage_call_active")) \
			or not bool(input_port.get("_private_damage_finishing")) \
			or not bool(input_port.get("_private_damage_result_used")):
		return false
	var held_lease: Variant = flow_port.get("_v076_private_submission_lease")
	if not held_lease is Dictionary or held_lease != lease:
		return false
	return bool(input_port.call("_private_damage_authorized", flow_port, lease,
		int(flow_port.get("_v076_ai_pending_nonce"))))


func v076_military_projection_continuation_pending_v1() -> bool:
	if not _v076_military_projection_continuation.is_empty() \
			and _v076_military_projection_continuation.get("phase") in ["armed", "projection_pending", "capturing"]:
		return true
	# Before the consequence envelope, an applied native damage result can wait
	# one render under the SAME withdrawal lease. Reuse Flow's existing pacing
	# queue; no caller-supplied port and no Kernel/state mutation in this getter.
	var flow_port: Node = get_parent()
	if not Thread.is_main_thread() or OS.get_environment("V076_MILITARY_PROJECTION_CONTINUATION") != "1" \
			or not is_instance_valid(flow_port) or flow_port != _v076_projection_port \
			or get_script() != load("res://scripts/v075_runtime/v075_runtime_owner.gd") \
			or flow_port.get_script() != load("res://scripts/v075_runtime/v075_application_flow.gd") \
			or flow_port.get("_runtime_owner") != self:
		return false
	var input_port: Variant = flow_port.get("_v076_private_direct_action_owner")
	if not (input_port is Node) or not is_instance_valid(input_port) \
			or input_port.get_parent() != flow_port \
			or input_port.get_script() != load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") \
			or input_port.get("_facility_damage_intent_owner") != self \
			or not input_port.has_method("v076_military_ready_suffix_pending_v1"):
		return false
	return bool(input_port.call("v076_military_ready_suffix_pending_v1"))


func consume_v076_military_consequence_projection_pending(
	envelope: Dictionary, flow_port: Object, lease: Dictionary, input_port: Object
) -> Dictionary:
	if not _v076_military_projection_continuation_authorized(flow_port, lease, input_port) \
			or not _v076_military_projection_continuation.is_empty():
		return _reject_action("military_projection_continuation_begin_invalid")
	_v076_military_projection_continuation = {
		"phase": "armed", "flow_id": flow_port.get_instance_id(),
		"input_id": input_port.get_instance_id(), "lease": lease.duplicate(true),
	}
	# This executes the original validation, dedupe and TWO combat publications.
	# Its one pending branch below replaces only the synchronous snapshot call.
	var result := consume_v076_military_consequence(envelope)
	if not bool(result.get("pending", false)):
		_v076_military_projection_continuation = {}
	return result


func resume_v076_military_consequence_projection_pending(
	flow_port: Object, lease: Dictionary, input_port: Object
) -> Dictionary:
	if not _v076_military_projection_continuation_authorized(flow_port, lease, input_port):
		return _reject_action("military_projection_continuation_resume_invalid")
	var held := _v076_military_projection_continuation
	if held.get("phase") != "projection_pending" \
			or held.get("flow_id") != flow_port.get_instance_id() \
			or held.get("input_id") != input_port.get_instance_id() \
			or held.get("lease") != lease \
			or held.get("generation") != _v075_snapshot_generation \
			or held.get("projection_session") != _v076_projection_session:
		return _reject_action("military_projection_continuation_lease_changed")
	if Engine.get_process_frames() <= int(held.get("admitted_frame", -1)):
		return {"accepted": true, "pending": true}
	# The existing Flow waiting flag permits only one resume per render. Runtime
	# advance, a later submission, an ACK and all publication remain held.
	held["phase"] = "capturing"
	var envelope: Dictionary = held["envelope"]
	var projection_count_before: int = held["projection_count_before"]
	var failure_count_before: int = _v076_asset_consequence_projection_failure_count
	if _capture_v076_local_projection(int(held["reserved_sequence"])):
		_v076_asset_consequence_projection_count += 1
	else:
		_v076_asset_consequence_projection_failure_count += 1
	if _v076_asset_consequence_projection_count != projection_count_before + 1 \
			or _v076_asset_consequence_projection_failure_count != failure_count_before:
		held["phase"] = "failed"
		return _reject_action("military_projection_continuation_capture_failed")
	_v076_bind_asset_consequence_witness(envelope, projection_count_before)
	var consequence_id: String = envelope["consequence_id"]
	_v076_military_projection_continuation = {}
	return {
		"accepted": true, "pending": false, "duplicate": false,
		"reason_code": "v076_military_consequence_presented",
		"consequence_id": consequence_id,
	}


func close_v076_military_projection_continuation_for_shutdown(flow_port: Object) -> void:
	if Thread.is_main_thread() and is_instance_valid(flow_port) and flow_port == _v076_projection_port:
		# Discard transport state only. Never undo/replay committed native effects.
		_v076_military_projection_continuation = {}


func consume_v076_military_consequence(envelope: Dictionary) -> Dictionary:
	var consequence_id := str(envelope.get("consequence_id", ""))
	var supplied_fingerprint := str(envelope.get("consequence_fingerprint", ""))
	var expected_fingerprint := V076StateCodec.fingerprint(
		_v076_without_field(envelope, "consequence_fingerprint")
	)
	var mission_receipt := envelope.get("mission_receipt", {}) as Dictionary
	if (
		str(envelope.get("contract_id", ""))
			!= "V076MilitaryProductionConsequenceEnvelopeV1"
		or consequence_id.is_empty()
		or int(envelope.get("source_authority_sequence", 0)) < 1
		or int(envelope.get("execution_tick", -1)) < 0
		or str(envelope.get("route_sha256", "")).length() != 64
		or int(envelope.get("total_distance_mu", -1)) < 0
		or int(envelope.get("eta_ticks", -1)) < 0
		or supplied_fingerprint.is_empty()
		or supplied_fingerprint != expected_fingerprint
		or not bool(MilitaryMissionCore.receipt_validation_report(
			mission_receipt
		).get("valid", false))
	):
		return _reject_action("v076_military_consequence_envelope_invalid")
	if _v076_military_consequence_fingerprint_by_id.has(consequence_id):
		if str(_v076_military_consequence_fingerprint_by_id[consequence_id]) \
				!= supplied_fingerprint:
			_v076_military_consequence_collision_count += 1
			return _reject_action("v076_military_consequence_collision")
		_v076_military_consequence_duplicate_count += 1
		return {
			"accepted": true,
			"reason_code": "v076_military_consequence_duplicate",
			"duplicate": true,
			"consequence_id": consequence_id,
		}
	var task_kind := str(mission_receipt.get("task_kind", ""))
	var event_kind := (
		"military_region_assault"
		if task_kind == MilitaryMissionCore.TASK_ASSAULT_REGION
		else "military_monster_assault"
	)
	var target_region_id := str(mission_receipt.get(
		"public_target_region_id",
		mission_receipt.get("target_region_id", "")
	))
	var public_payload := {
		"start_region_id": _v076_production_source_region_for_actor(str(
			mission_receipt.get("owner_player_id", "")
		)),
		"target_region_id": target_region_id,
		"target_monster_source_instance_id": str(mission_receipt.get(
			"target_monster_source_instance_id", ""
		)),
		"target_kind": "region" if event_kind == "military_region_assault" else "monster",
		"task_kind": task_kind,
		"outcome": str(mission_receipt.get("outcome", "")),
		"reason_code": str(mission_receipt.get("reason_code", "")),
		"damage_amount": int(mission_receipt.get("allocated_damage_total", 0)),
		"allocated_damage": int(mission_receipt.get("allocated_damage_total", 0)),
		"route_sha256": str(envelope.get("route_sha256", "")),
		"total_distance_mu": int(envelope.get("total_distance_mu", 0)),
		"eta_ticks": int(envelope.get("eta_ticks", 0)),
		"status": "withdrawn",
	}
	var source_receipt_id := str(mission_receipt.get("combat_receipt_id", ""))
	var source_fingerprint := str(mission_receipt.get("receipt_fingerprint", ""))
	var source_sequence := int(envelope.get("source_authority_sequence", 0))
	_publish_combat_event(
		event_kind,
		public_payload,
		source_receipt_id,
		source_receipt_id,
		source_fingerprint,
		source_sequence,
		0
	)
	_publish_combat_event(
		"military_withdrawn",
		public_payload,
		"withdrawal.%s" % source_receipt_id,
		source_receipt_id,
		source_fingerprint,
		source_sequence,
		1
	)
	_v076_military_consequence_fingerprint_by_id[consequence_id] = (
		supplied_fingerprint
	)
	_v076_military_consequence_presentation_count += 1
	var projection_count_before := _v076_asset_consequence_projection_count
	if _v076_military_projection_continuation.get("phase") == "armed":
		# Reserve the EXACT original snapshot position now, before any later
		# transport receipt. Partial data never publishes while scope is active.
		_invalidate_v075_snapshot_caches()
		_v076_projection_sequence += 1
		var reserved_sequence: int = _v076_projection_sequence
		_v076_projection_records[reserved_sequence] = {
			"reserved_capture": true, "session_id": _v076_projection_session,
			"sequence": reserved_sequence, "generation": _v075_snapshot_generation,
			"viewer_id": _local_player_id, "job": null, "sync_fallback": false,
		}
		_v076_projection_order.append(reserved_sequence)
		_v076_military_projection_continuation.merge({
			"phase": "projection_pending", "envelope": envelope.duplicate(true),
			"projection_count_before": projection_count_before,
			"generation": _v075_snapshot_generation,
			"projection_session": _v076_projection_session,
			"reserved_sequence": reserved_sequence,
			"admitted_frame": Engine.get_process_frames(),
		}, true)
		map_projection_capture_ready.emit(reserved_sequence)
		return {
			"accepted": true, "pending": true, "duplicate": false,
			"reason_code": "v076_military_consequence_projection_pending",
			"consequence_id": consequence_id,
		}
	_publish_v076_asset_consequence_projection()
	_v076_bind_asset_consequence_witness(envelope, projection_count_before)
	return {
		"accepted": true,
		"reason_code": "v076_military_consequence_presented",
		"duplicate": false,
		"consequence_id": consequence_id,
	}


func v076_military_roster_snapshot(_include_hidden: bool = true) -> Array:
	var rows: Array = []
	for actor_id in _player_ids:
		var hand_rows: Array
		var dbg: Variant = _dbg_by_player.get(actor_id)
		if Thread.is_main_thread() and dbg is RefCounted and dbg.get_script() == DBG_CORE:
			hand_rows = dbg.call("authoritative_hand_identity_rows_v1", str(actor_id)) as Array
		else:
			hand_rows = (_dbg_projection(actor_id).get("facts", {}) as Dictionary).get("hand", []) as Array
		for card_variant in hand_rows:
			var card := card_variant as Dictionary
			if CardDefinitionsV075.card_domain(str(card.get("card_type", ""))) != "military":
				continue
			rows.append({
				"uid": v076_military_unit_uid_for_card(str(card.get("instance_id", ""))),
				"owner": _player_ids.find(actor_id),
				"actor_id": actor_id,
				"card_instance_id": str(card.get("instance_id", "")),
				"status": (
					"dispatched"
					if _v076_production_military_submission_by_uid.has(
						v076_military_unit_uid_for_card(str(card.get("instance_id", "")))
					)
					else "available"
				),
			})
	rows.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return int(left.get("uid", 0)) < int(right.get("uid", 0))
	)
	return rows


func v076_military_unit_index_by_uid(unit_uid: int) -> int:
	var rows := v076_military_roster_snapshot(true)
	for index in range(rows.size()):
		if int((rows[index] as Dictionary).get("uid", 0)) == unit_uid:
			return index
	return -1


func v076_claim_military_submission(
	unit_uid: int,
	submission_id: String,
	card_instance_id: String,
	request_fingerprint: String
) -> Dictionary:
	if unit_uid <= 0 \
			or submission_id.is_empty() \
			or card_instance_id.is_empty() \
			or request_fingerprint.length() != 64 \
			or v076_military_unit_uid_for_card(card_instance_id) != unit_uid \
			or v076_military_unit_index_by_uid(unit_uid) < 0:
		return {"accepted": false, "reason": "v076_production_military_claim_invalid"}
	var claim := {
		"unit_uid": unit_uid,
		"submission_id": submission_id,
		"card_instance_id": card_instance_id,
		"request_fingerprint": request_fingerprint,
	}
	if _v076_production_military_submission_by_uid.has(unit_uid):
		var prior := (
			_v076_production_military_submission_by_uid.get(unit_uid, {})
			as Dictionary
		)
		if prior != claim:
			return {
				"accepted": false,
				"reason": "v076_production_military_card_already_dispatched",
			}
		var replay := prior.duplicate(true)
		replay["accepted"] = true
		replay["duplicate"] = true
		return replay
	_v076_production_military_submission_by_uid[unit_uid] = claim.duplicate(true)
	_clear_v075_submission_caches()
	var receipt := claim.duplicate(true)
	receipt["accepted"] = true
	receipt["duplicate"] = false
	return receipt


func v076_release_military_submission_claim(
	unit_uid: int,
	submission_id: String,
	_reason: String
) -> Dictionary:
	var prior := (
		_v076_production_military_submission_by_uid.get(unit_uid, {})
		as Dictionary
	)
	if prior.is_empty():
		return {"accepted": true, "duplicate": true, "released": true}
	if str(prior.get("submission_id", "")) != submission_id:
		return {
			"accepted": false,
			"reason": "v076_production_military_claim_collision",
		}
	_v076_production_military_submission_by_uid.erase(unit_uid)
	_clear_v075_submission_caches()
	return {"accepted": true, "duplicate": false, "released": true}


func v076_remove_military_unit(unit_index: int, _reason: String) -> bool:
	var rows := v076_military_roster_snapshot(true)
	if unit_index < 0 or unit_index >= rows.size():
		return false
	var row := rows[unit_index] as Dictionary
	var dbg := _dbg_by_player.get(str(row.get("actor_id", ""))) as RefCounted
	if not is_instance_valid(dbg):
		return false
	var actor_id := str(row.get("actor_id", ""))
	var card_id := str(row.get("card_instance_id", ""))
	var unit_uid := int(row.get("uid", 0))
	var claim := _v076_production_military_submission_by_uid.get(unit_uid, {}) as Dictionary
	# Unclaimed compatibility calls retain their original DBG behavior. Native
	# missions have an active claim and bind withdrawal to that exact mission.
	var request_id := "intent.v076.military.withdraw.%s" % card_id
	if not claim.is_empty():
		if int(claim.get("unit_uid", 0)) != unit_uid \
			or str(claim.get("card_instance_id", "")) != card_id \
			or str(claim.get("request_fingerprint", "")).length() != 64:
			return false
		request_id = MilitaryWithdrawalIdentity.request_id(
			str(claim.get("submission_id", "")), actor_id, card_id
		)
		if request_id.is_empty():
			return false
	var intent := dbg.call(
		"create_intent", request_id, actor_id,
		DBG_CORE.ACTION_PLAY_CARD, {"instance_id": card_id}
	) as Dictionary
	var receipt := dbg.call("apply_intent", intent) as Dictionary
	var removed := bool(receipt.get("success", false))
	if removed:
		_v076_production_military_submission_by_uid.erase(int(row.get("uid", 0)))
		_clear_v075_submission_caches()
	return removed


func v076_dispatch_military_monster_damage(command: Dictionary) -> Dictionary:
	var target_uid := int(command.get("target_monster_uid", 0))
	var target_source_id := ""
	for row_variant in _v075_public_monsters():
		var row := row_variant as Dictionary
		if _v076_monster_uid_for_source(str(row.get("source_instance_id", ""))) == target_uid:
			target_source_id = str(row.get("source_instance_id", ""))
			break
	if target_source_id.is_empty() or not is_instance_valid(_combat_owner):
		return {"handled": false, "reason": "v076_production_monster_target_missing"}
	var source := _public_monster_by_id(target_source_id)
	var intent := V076CombatDamageCore.build_monster_damage_intent(
		"effect.%s" % str(command.get("source_entity_id", "")),
		target_source_id,
		int(source.get("source_generation", 0)),
		int(source.get("damage_revision", 0)),
		int(command.get("damage", 0)),
		str(source.get("region_id", "region.00")),
		str(command.get("source_entity_id", "v076.production.military"))
	)
	var result := _combat_owner.call("apply_monster_damage_intent", intent) as Dictionary
	return {
		"handled": bool(result.get("accepted", false)),
		"reason": str(result.get("reason_code", "")),
		"sink_receipt": {
			"accepted": bool(result.get("accepted", false)),
			"reason_code": str(result.get("reason_code", "")),
			"receipt": (result.get("receipt", {}) as Dictionary).duplicate(true),
		},
	}


static func _v076_without_field(value: Dictionary, field: String) -> Dictionary:
	var result := value.duplicate(true)
	result.erase(field)
	return result


func authorize_v076_private_monster_skill_bundle(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	var validation := _validate_private_monster_skill_parameters(
		actor_id,
		parameters
	)
	if not bool(validation.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": str(validation.get(
				"reason_code", "private_skill_authorization_rejected"
			)),
		}
	var source := validation.get("source", {}) as Dictionary
	var target_request := validation.get("target_request", {}) as Dictionary
	var bundle := {
		"schema_version": 1,
		"contract_id": V076_PRIVATE_SKILL_BUNDLE_CONTRACT,
		"actor_id": actor_id,
		"source_instance_id": str(source.get("source_instance_id", "")),
		"source_generation": int(source.get("source_generation", 0)),
		"skill_definition_id": str(parameters.get("skill_definition_id", "")),
		"parameters": parameters.duplicate(true),
		"target_request_fingerprint": _v076_private_skill_fingerprint(
			target_request
		),
		"authorization_fingerprint": "",
	}
	bundle["authorization_fingerprint"] = _v076_private_skill_fingerprint(
		_v076_private_skill_without_fingerprint(bundle)
	)
	return {
		"accepted": true,
		"reason_code": "v076_private_skill_bundle_authorized",
		"bundle": bundle,
		"authorization_fingerprint": str(bundle.get(
			"authorization_fingerprint", ""
		)),
	}


func validate_v076_private_monster_skill_bundle(bundle: Dictionary) -> Dictionary:
	if not _v076_private_skill_has_exact_fields(
		bundle,
		V076_PRIVATE_SKILL_BUNDLE_FIELDS
	) or int(bundle.get("schema_version", 0)) != 1 \
			or str(bundle.get("contract_id", "")) \
				!= V076_PRIVATE_SKILL_BUNDLE_CONTRACT:
		return {
			"accepted": false,
			"reason_code": "v076_private_skill_bundle_shape_invalid",
		}
	var expected_fingerprint := _v076_private_skill_fingerprint(
		_v076_private_skill_without_fingerprint(bundle)
	)
	if expected_fingerprint.is_empty() \
			or expected_fingerprint != str(bundle.get(
				"authorization_fingerprint", ""
			)):
		return {
			"accepted": false,
			"reason_code": "v076_private_skill_bundle_fingerprint_invalid",
		}
	var actor_id := str(bundle.get("actor_id", ""))
	var parameters := bundle.get("parameters", {}) as Dictionary
	var validation := _validate_private_monster_skill_parameters(
		actor_id,
		parameters
	)
	if not bool(validation.get("accepted", false)):
		return validation
	var source := validation.get("source", {}) as Dictionary
	var target_request := validation.get("target_request", {}) as Dictionary
	if str(source.get("source_instance_id", "")) \
			!= str(bundle.get("source_instance_id", "")) \
			or int(source.get("source_generation", 0)) \
				!= int(bundle.get("source_generation", -1)) \
			or str(parameters.get("skill_definition_id", "")) \
				!= str(bundle.get("skill_definition_id", "")) \
			or _v076_private_skill_fingerprint(target_request) \
				!= str(bundle.get("target_request_fingerprint", "")):
		return {
			"accepted": false,
			"reason_code": "v076_private_skill_bundle_stale",
		}
	return {
		"accepted": true,
		"reason_code": "v076_private_skill_bundle_current",
		"bundle": bundle.duplicate(true),
	}


func consume_v076_private_monster_skill_submission(
	submission_id: String,
	bundle: Dictionary
) -> Dictionary:
	if submission_id.is_empty() \
			or submission_id != submission_id.strip_edges() \
			or submission_id.length() > 160:
		return _reject_action("v076_private_skill_submission_id_invalid")
	var validation := validate_v076_private_monster_skill_bundle(bundle)
	if not bool(validation.get("accepted", false)):
		return _reject_action(str(validation.get(
			"reason_code", "v076_private_skill_bundle_revalidation_failed"
		)))
	return _request_private_monster_skill_with_request_id(
		str(bundle.get("actor_id", "")),
		bundle.get("parameters", {}) as Dictionary,
		"request.skill.v076.%s" % submission_id.sha256_text().substr(0, 32)
	)


func request_private_monster_skill(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	return _request_private_monster_skill_with_request_id(
		actor_id,
		parameters,
		""
	)


func _request_private_monster_skill_with_request_id(
	actor_id: String,
	parameters: Dictionary,
	stable_request_id: String
) -> Dictionary:
	if v076_private_skill_facility_plan_waiting():
		return _reject_action("private_skill_owned_transaction_pending")
	var prepared: Dictionary = _prepare_private_monster_skill_facility_transaction(actor_id, parameters, stable_request_id)
	if not bool(prepared.get("accepted", false)):
		return prepared
	return _finish_private_monster_skill_facility_synchronously(prepared.get("private_context") as Dictionary)


# The original validated entry through Combat/request rejection runs in one
# place. Only this native return can become the owned private producer input.
func _prepare_private_monster_skill_facility_transaction(
	actor_id: String,
	parameters: Dictionary,
	stable_request_id: String
) -> Dictionary:
	var private_request_started_usec := _v076_boundary_profile_start()
	_private_skill_submission_entry_count += 1
	# Parameter validation may reject without any state publication. The entry
	# audit is nevertheless authoritative and must be visible immediately.
	_invalidate_v075_debug_snapshot_cache()
	var validation_started_usec := _v076_boundary_profile_start()
	var validation := _validate_private_monster_skill_parameters(
		actor_id,
		parameters
	)
	_record_v076_boundary_profile("private_skill_parameter_validation", validation_started_usec)
	if not bool(validation.get("accepted", false)):
		_record_v076_boundary_profile("private_skill_request_total", private_request_started_usec)
		return _reject_action(str(validation.get(
			"reason_code", "private_skill_request_invalid"
		)))
	var source := validation.get("source", {}) as Dictionary
	var target_request := validation.get("target_request", {}) as Dictionary
	var source_id := str(source.get("source_instance_id", ""))
	var skill_id := str(parameters.get("skill_definition_id", ""))
	_combat_request_sequence += 1
	var request := {
		"request_id": stable_request_id if not stable_request_id.is_empty() else (
			"request.skill.%s.%06d" % [
				_batch_id(),
				_combat_request_sequence,
			]
		),
		"owner_player_id": actor_id,
		"source_instance_id": source_id,
		"source_generation": int(source.get("source_generation", 0)),
		"skill_definition_id": skill_id,
		"target_request": target_request,
	}
	var checkpoint_started_usec := _v076_boundary_profile_start()
	var before_facility_state := _facility_state.duplicate(true)
	var transaction_checkpoint := _capture_combat_transaction_state()
	var checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.private.%s.%06d" % [
			_batch_id(),
			_combat_request_sequence,
		]
	) as Dictionary
	_record_v076_boundary_profile("private_skill_checkpoint", checkpoint_started_usec)
	var combat_request_started_usec := _v076_boundary_profile_start()
	var result := _combat_owner.call(
		"request_private_skill",
		request,
		_asset_state,
		_public_occupied_facilities()
	) as Dictionary
	_record_v076_boundary_profile("private_skill_combat_request", combat_request_started_usec)
	_combat_private_skill_request_count += 1
	if not bool(result.get("accepted", false)):
		var rollback_started_usec := _v076_boundary_profile_start()
		var rollback := _rollback_combat_transaction(
			checkpoint,
			transaction_checkpoint
		)
		_facility_state = before_facility_state
		_record_v076_boundary_profile("private_skill_rollback", rollback_started_usec)
		if not bool(rollback.get("accepted", false)):
			_record_v076_boundary_profile("private_skill_request_total", private_request_started_usec)
			return _reject_action("private_skill_transaction_rollback_failed")
		_record_private_skill_request_telemetry(
			str(request.get("request_id", "")),
			int(source.get("rank", 0)),
			false
		)
		_record_v076_boundary_profile("private_skill_request_total", private_request_started_usec)
		return _private_skill_failure_application_receipt(result)
	var next_public_state := _facility_state.duplicate(true)
	var context: Dictionary = {
		"actor_id": actor_id, "source_id": source_id, "skill_id": skill_id,
		"source": source, "request": request, "result": result,
		"before_facility_state": before_facility_state, "transaction_checkpoint": transaction_checkpoint,
		"checkpoint": checkpoint, "next_public_state": next_public_state,
		"private_request_started_usec": private_request_started_usec,
	}
	return {"accepted": true, "private_context": context}


func _finish_private_monster_skill_facility_synchronously(context: Dictionary) -> Dictionary:
	var result: Dictionary = context.get("result") as Dictionary
	var facility_started_usec := _v076_boundary_profile_start()
	var damage_result := _apply_facility_damage_intents(
		context.get("next_public_state") as Dictionary,
		result.get("facility_damage_intents", []) as Array
	)
	_record_v076_boundary_profile("private_skill_facility_apply", facility_started_usec)
	return _complete_private_monster_skill_facility_transaction(context, damage_result, int(context.get("private_request_started_usec", 0)))


func _complete_private_monster_skill_facility_transaction(
	context: Dictionary,
	damage_result: Dictionary,
	private_request_started_usec: int
) -> Dictionary:
	var actor_id: String = str(context.get("actor_id", ""))
	var source_id: String = str(context.get("source_id", ""))
	var skill_id: String = str(context.get("skill_id", ""))
	var source: Dictionary = context.get("source", {}) as Dictionary
	var request: Dictionary = context.get("request", {}) as Dictionary
	var result: Dictionary = context.get("result", {}) as Dictionary
	var before_facility_state: Dictionary = context.get("before_facility_state", {}) as Dictionary
	var transaction_checkpoint: Dictionary = context.get("transaction_checkpoint", {}) as Dictionary
	var checkpoint: Dictionary = context.get("checkpoint", {}) as Dictionary
	var next_public_state: Dictionary = context.get("next_public_state", {}) as Dictionary
	if not bool(damage_result.get("accepted", false)):
		var rollback_started_usec := _v076_boundary_profile_start()
		var rollback := _rollback_combat_transaction(
			checkpoint,
			transaction_checkpoint
		)
		_facility_state = before_facility_state
		_record_v076_boundary_profile("private_skill_rollback", rollback_started_usec)
		if not bool(rollback.get("accepted", false)):
			_record_v076_boundary_profile("private_skill_request_total", private_request_started_usec)
			return _reject_action("private_skill_transaction_rollback_failed")
		_record_private_skill_request_telemetry(
			str(request.get("request_id", "")),
			int(source.get("rank", 0)),
			false
		)
		_record_v076_boundary_profile("private_skill_request_total", private_request_started_usec)
		return _reject_action("private_skill_facility_damage_commit_failed")
	var suffix_started_usec := _v076_boundary_profile_start()
	var sync_started_usec := _v076_boundary_profile_start()
	_facility_state = (
		damage_result.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	_asset_state = (
		result.get("asset_state", _asset_state) as Dictionary
	).duplicate(true)
	_sync_asset_balances()
	_sync_facility_slots()
	# A private skill can consume assets or damage a public target before the
	# next AI/legal-action query. Never reuse a submission snapshot across that
	# authority boundary.
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	_record_private_skill_request_telemetry(
		str(request.get("request_id", "")),
		int(source.get("rank", 0)),
		true
	)
	_record_v076_boundary_profile("private_skill_state_sync_and_telemetry", sync_started_usec)
	var skill_publication_started_usec := _v076_boundary_profile_start()
	_publish_private_skill_public_results(
		result.get("public_results", []) as Array,
		result.get("resolution_receipts", []) as Array
	)
	_record_v076_boundary_profile("private_skill_skill_publication", skill_publication_started_usec)
	var facility_publication_started_usec := _v076_boundary_profile_start()
	_emit_facility_damage_events(
		damage_result.get("newly_committed_receipts", []) as Array
	)
	_record_v076_boundary_profile("private_skill_facility_publication", facility_publication_started_usec)
	var local_publication_started_usec := _v076_boundary_profile_start()
	_emit_local_state()
	_record_v076_boundary_profile("private_skill_local_publication", local_publication_started_usec)
	_record_v076_boundary_profile("private_skill_suffix", suffix_started_usec)
	_record_v076_boundary_profile("private_skill_request_total", private_request_started_usec)
	return _private_skill_success_application_receipt(
		actor_id,
		source_id,
		int(source.get("source_generation", 0)),
		skill_id
	)


func _validate_private_monster_skill_parameters(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	if not _combat_initialized or not _player_ids.has(actor_id):
		return {
			"accepted": false,
			"reason_code": "private_skill_actor_or_runtime_invalid",
		}
	var source_id := str(parameters.get("source_instance_id", ""))
	var skill_id := str(parameters.get("skill_definition_id", ""))
	var source := _public_monster_by_id(source_id)
	if source.is_empty() or str(source.get("owner_player_id", "")) != actor_id:
		return {
			"accepted": false,
			"reason_code": "private_skill_source_not_owned",
		}
	if not _positive_int_field(parameters, "source_generation"):
		return {
			"accepted": false,
			"reason_code": "private_skill_source_generation_missing",
		}
	if not _positive_int_field(source, "source_generation") \
			or parameters.get("source_generation") \
				!= source.get("source_generation"):
		return {
			"accepted": false,
			"reason_code": "private_skill_source_generation_stale",
		}
	var skill := _owner_skill_by_id(actor_id, source_id, skill_id)
	if skill.is_empty():
		return {
			"accepted": false,
			"reason_code": "private_skill_definition_not_available",
		}
	var target_request := _private_skill_target_request(
		actor_id,
		source,
		skill,
		parameters
	)
	if target_request.is_empty():
		return {
			"accepted": false,
			"reason_code": "private_skill_has_no_legal_target",
		}
	return {
		"accepted": true,
		"reason_code": "private_skill_parameters_current",
		"source": source.duplicate(true),
		"skill": skill.duplicate(true),
		"target_request": target_request.duplicate(true),
	}


static func _v076_private_skill_without_fingerprint(
	bundle: Dictionary
) -> Dictionary:
	var result := bundle.duplicate(true)
	result.erase("authorization_fingerprint")
	return result


static func _v076_private_skill_fingerprint(value: Dictionary) -> String:
	return JSON.stringify(value).sha256_text()


static func _v076_private_skill_has_exact_fields(
	value: Dictionary,
	expected_fields: Array
) -> bool:
	if value.size() != expected_fields.size():
		return false
	for field_variant in expected_fields:
		if not value.has(str(field_variant)):
			return false
	return true


func _private_skill_success_application_receipt(
	actor_id: String,
	source_id: String,
	source_generation: int,
	skill_id: String
) -> Dictionary:
	return {
		"schema": "V075MonsterPrivateSkillOwnerReceiptV1",
		"accepted": true,
		"reason_code": "private_skill_request_accepted",
		"event_kind": "monster_private_skill_requested",
		"combat_channel": "private_instant_serial",
		"receipt_scope": "owner_private",
		"request_status": "accepted",
		"owner_player_id": actor_id,
		"source_instance_id": source_id,
		"source_generation": source_generation,
		"skill_definition_id": skill_id,
	}


func _private_skill_failure_application_receipt(
	result: Dictionary
) -> Dictionary:
	return {
		"schema": "V075MonsterPrivateSkillOwnerReceiptV1",
		"accepted": false,
		"reason_code": str(result.get(
			"reason_code",
			"private_skill_request_rejected"
		)),
		"event_kind": "monster_private_skill_request_rejected",
		"combat_channel": "private_instant_serial",
		"receipt_scope": "owner_private",
		"request_status": "rejected",
	}


func _record_private_skill_request_telemetry(
	request_id: String,
	source_rank: int,
	accepted: bool
) -> void:
	if request_id.is_empty() or not is_instance_valid(_combat_telemetry_bridge):
		return
	# This receipt is consumed only by telemetry. Its opaque ID is used for
	# exact-once binding and is not copied into the stored event payload.
	_combat_telemetry_bridge.call(
		"consume_public_receipt",
		{
			"combat_receipt_id": "combat.skill.request.audit.%s" % (
				request_id.sha256_text().substr(0, 24)
			),
			"event_kind": "monster_private_skill_requested",
			"ruleset_id": V075_RULESET_ID,
			"batch_id": _batch_id(),
			"source_rank": maxi(1, source_rank),
			"request_result": "accepted" if accepted else "rejected",
			"public_reason_code": (
				"request_accepted" if accepted else "request_rejected"
			),
		},
		_batch_id()
	)
	# Telemetry owns its own mutable exact-once journal. It is nested inside the
	# runtime debug observer, so its accepted write is also a cache boundary.
	_invalidate_v075_debug_snapshot_cache()


func resolve_next_action() -> Dictionary:
	var resolution_total_started_usec := Time.get_ticks_usec()
	var resolution_segment_started_usec := resolution_total_started_usec
	if _phase != "resolving":
		return _reject_action("resolution_not_active")
	if str(_facility_state.get("status", "")) == "resolved":
		# Public authority is already exhausted. Keep Kernel ticks available
		# for pending private missions without resolving the queue again.
		_complete_batch_resolution()
		_record_combat_projection_performance("resolve_exhausted_batch_boundary", Time.get_ticks_usec() - resolution_segment_started_usec)
		_record_combat_projection_performance("resolve_total", Time.get_ticks_usec() - resolution_total_started_usec)
		return {
			"accepted": _phase != "failed",
			"reason_code": "batch_resolution_waiting_private_settlement" if _phase == "resolving" else "batch_resolution_completed",
			"public_batch_already_resolved": true,
		}
	_clear_v075_submission_caches()
	var alignment_reason := _resolution_alignment_reason()
	if not alignment_reason.is_empty():
		_dual_authority_count += 1
		return _fail(alignment_reason, {
			"asset_cursor": int(_asset_state.get("resolution_cursor", -1)),
			"public_cursor": int(_facility_state.get("resolution_cursor", -1)),
		})
	var source_authority_sequence := int(
		_facility_state.get("resolution_cursor", -1)
	)
	var pending_public_action := _pending_facility_action(_facility_state)
	var commodity_resolution_checkpoint: Dictionary = {}
	if _v076_commodity_enabled() or pending_public_action.get("action_domain") == "commodity":
		commodity_resolution_checkpoint = _v076_commodity_capture_owner_checkpoint()
		if commodity_resolution_checkpoint.is_empty():
			return _fail("commodity_resolution_checkpoint_unavailable", {})
	_record_combat_projection_performance("resolve_preflight", Time.get_ticks_usec() - resolution_segment_started_usec)
	resolution_segment_started_usec = Time.get_ticks_usec()
	var public_outcome := PublicActionBatchCore.resolve_next_authority_owned(
		_facility_state
	)
	_record_combat_projection_performance("resolve_public_transition", Time.get_ticks_usec() - resolution_segment_started_usec)
	if not bool(public_outcome.get("accepted", false)):
		return _fail("public_action_resolution_failed", public_outcome)
	resolution_segment_started_usec = Time.get_ticks_usec()
	var next_public_state := (
		public_outcome.get("state", {}) as Dictionary
	).duplicate(false)
	var action_receipt := (
		public_outcome.get("receipt", {}) as Dictionary
	).duplicate(true)
	var action_id := str(action_receipt.get("action_id", ""))
	var actor_id := str(action_receipt.get("actor_id", ""))
	var action_domain := str(action_receipt.get("action_domain", "facility"))
	var source_card_id := _source_card_id_for_action(actor_id, action_id)
	_record_combat_projection_performance("resolve_proposal_decode", Time.get_ticks_usec() - resolution_segment_started_usec)
	resolution_segment_started_usec = Time.get_ticks_usec()
	var resolution_checkpoint := _capture_resolution_checkpoint(
		actor_id,
		action_domain,
		action_id,
		source_card_id
	)
	_record_combat_projection_performance("resolve_checkpoint", Time.get_ticks_usec() - resolution_segment_started_usec)
	if resolution_checkpoint.is_empty():
		return _fail("resolution_checkpoint_unavailable", {
			"action_id": action_id,
			"action_domain": action_domain,
		})
	if not commodity_resolution_checkpoint.is_empty():
		resolution_checkpoint["commodity_checkpoint"] = commodity_resolution_checkpoint
	resolution_segment_started_usec = Time.get_ticks_usec()
	var resolved := true
	var combat_result: Dictionary = {}
	var combat_damage_receipts: Array = []
	if action_domain == "commodity":
		combat_result = _v076_commodity_resolve_install(pending_public_action)
		_record_combat_projection_performance("resolve_domain_commodity", Time.get_ticks_usec() - resolution_segment_started_usec)
		if not bool(combat_result.get("transaction_completed", false)):
			return _fail_after_resolution_rollback("commodity_install_transaction_failed", combat_result, resolution_checkpoint)
		resolved = bool(combat_result.get("effect_committed", false))
	elif action_domain in ["monster", "military"]:
		combat_result = _resolve_combat_public_action(
			action_receipt,
			next_public_state,
			resolution_checkpoint,
			source_authority_sequence
		)
		if action_domain == "monster":
			_record_combat_projection_performance("resolve_domain_monster", Time.get_ticks_usec() - resolution_segment_started_usec)
		else:
			_record_combat_projection_performance("resolve_domain_military", Time.get_ticks_usec() - resolution_segment_started_usec)
		if not bool(combat_result.get("accepted", false)):
			if bool(combat_result.get("transaction_rolled_back", false)):
				return _fail("combat_public_action_failed", combat_result)
			return _fail_after_resolution_rollback(
				"combat_public_action_failed",
				combat_result,
				resolution_checkpoint
			)
		next_public_state = (
			combat_result.get("public_batch_state", next_public_state) as Dictionary
		).duplicate(true)
		resolved = bool(combat_result.get("resolved", false))
		combat_damage_receipts = (
			combat_result.get(
				"facility_damage_newly_committed_receipts",
				[]
			) as Array
		).duplicate(true)
	elif str(action_receipt.get("outcome_id", "")) == "facility_action_fizzled":
		resolved = false
	if action_domain == "facility":
		_record_combat_projection_performance("resolve_domain_facility", Time.get_ticks_usec() - resolution_segment_started_usec)
	_record_combat_projection_performance("resolve_domain_effect", Time.get_ticks_usec() - resolution_segment_started_usec)
	resolution_segment_started_usec = Time.get_ticks_usec()
	var candidate_asset_state := _asset_state.duplicate(true)
	if action_domain in ["monster", "military"]:
		candidate_asset_state = (
			combat_result.get("asset_state", candidate_asset_state) as Dictionary
		).duplicate(true)
	_record_combat_projection_performance("resolve_asset_prepare", Time.get_ticks_usec() - resolution_segment_started_usec)
	resolution_segment_started_usec = Time.get_ticks_usec()
	var asset_outcome: Dictionary
	if resolved:
		asset_outcome = ASSET_BATCH_CORE.settle_next_action(
			candidate_asset_state,
			action_id,
			"success"
		)
	else:
		asset_outcome = ASSET_BATCH_CORE.settle_invalid_target(
			candidate_asset_state,
			action_id,
			str(combat_result.get(
				"reason_code",
				action_receipt.get("reason_code", "target_invalid")
			))
		)
	_record_combat_projection_performance("resolve_asset_settlement", Time.get_ticks_usec() - resolution_segment_started_usec)
	if not bool(asset_outcome.get("accepted", false)):
		return _fail_after_resolution_rollback(
			"asset_resolution_failed",
			asset_outcome,
			resolution_checkpoint
		)
	# Build and privacy-audit the public receipt before committing any global
	# facility/asset/progress state. A red publication boundary must leave the
	# authority snapshot and all exact-once ledgers at the checkpoint.
	resolution_segment_started_usec = Time.get_ticks_usec()
	var public_receipt := _public_action_receipt(
		action_receipt,
		combat_result,
		resolved
	)
	if action_domain == "facility":
		_attach_public_facility_resolution_fields(public_receipt, pending_public_action)
	var public_receipt_leak_count := _private_card_identity_leak_count(
		public_receipt
	)
	_record_combat_projection_performance("resolve_public_receipt_privacy", Time.get_ticks_usec() - resolution_segment_started_usec)
	if public_receipt_leak_count > 0:
		_register_private_card_identity_rejection(
			public_receipt_leak_count
		)
		return _fail_after_resolution_rollback(
			"public_receipt_private_card_identity_leak",
			{
				"accepted": false,
				"reason_code": "public_receipt_private_card_identity_leak",
				"private_card_identity_leak_count": public_receipt_leak_count,
			},
			resolution_checkpoint
		)
	resolution_segment_started_usec = Time.get_ticks_usec()
	var deck_discard_receipt: Dictionary = {}
	if not source_card_id.is_empty() and action_domain != "commodity":
		var dbg := _dbg_by_player.get(actor_id) as RefCounted
		var owner_private_before := (
			_v076_owner_private_card_zone_snapshot(actor_id)
			if actor_id == _local_player_id
			else {}
		)
		var owner_card_projection := _v076_card_lifecycle_projection(
			_card_for_queued_action(actor_id, source_card_id)
		) if actor_id == _local_player_id else {}
		if owner_card_projection.is_empty() and actor_id == _local_player_id:
			owner_card_projection = _v076_card_projection_by_instance(
				owner_private_before,
				source_card_id
		)
		var play_intent := dbg.call(
			"create_intent",
			"intent.play.%s" % action_id,
			actor_id,
			DBG_CORE.ACTION_PLAY_CARD,
			{"instance_id": source_card_id}
		) as Dictionary
		var play_receipt := dbg.call("apply_intent", play_intent) as Dictionary
		if not bool(play_receipt.get("success", false)):
			return _fail_after_resolution_rollback(
				"dbg_card_resolution_failed",
				play_receipt,
				resolution_checkpoint
			)
		if actor_id == _local_player_id:
			var owner_private_after := (
				_v076_owner_private_card_zone_snapshot(actor_id)
			)
			deck_discard_receipt = _v076_build_deck_lifecycle_receipt(
				"CARD_DISCARD",
				play_receipt,
				{
					"card_projection": owner_card_projection.duplicate(true),
					"card_instance_id": source_card_id,
					"card_definition_id": str(owner_card_projection.get(
						"definition_id",
						owner_card_projection.get("card_definition_id", "")
					)),
					"source_zone": str(owner_card_projection.get(
						"authority_zone",
						"pending_public_submission"
					)),
					"target_zone": "discard",
					"source_public_receipt_id": str(public_receipt.get(
						"combat_receipt_id",
						public_receipt.get("receipt_id", "")
					)),
					"public_resolution_receipt_id": str(public_receipt.get(
						"combat_receipt_id",
						public_receipt.get("receipt_id", "")
					)),
					"destination_zone": "discard",
					"before_zone_counts": _v076_card_zone_counts(
						owner_private_before
					),
					"after_zone_counts": _v076_card_zone_counts(
						owner_private_after
					),
				}
			)
	_record_combat_projection_performance("resolve_dbg_commit_and_lifecycle", Time.get_ticks_usec() - resolution_segment_started_usec)
	resolution_segment_started_usec = Time.get_ticks_usec()
	_facility_state = next_public_state
	_asset_state = (
		asset_outcome.get("state", {}) as Dictionary
	).duplicate(true)
	_sync_facility_slots()
	if _v076_commodity_enabled():
		var joined := _v076_commodity_join_dirty_facts()
		if not bool(joined.get("accepted", false)):
			return _fail_after_resolution_rollback("commodity_facility_facts_join_failed", joined, resolution_checkpoint)
	_sync_asset_balances()
	if action_domain == "facility" and str(
		action_receipt.get("outcome_id", "")
	) == "facility_action_resolved":
		_public_progress_points += 1
	_public_history.append(public_receipt.duplicate(true))
	_record_combat_projection_performance("resolve_runtime_commit_sync", Time.get_ticks_usec() - resolution_segment_started_usec)
	resolution_segment_started_usec = Time.get_ticks_usec()
	for event_variant in combat_result.get("staged_events", []) as Array:
		var staged_event := event_variant as Dictionary
		_publish_combat_event(
			str(staged_event.get("event_kind", "")),
			staged_event.get("payload", {}) as Dictionary,
			str(staged_event.get("receipt_id", "")),
			str(staged_event.get("source_receipt_id", "")),
			str(staged_event.get("source_receipt_fingerprint", "")),
			int(staged_event.get("source_authority_sequence", -1)),
			int(staged_event.get("presentation_ordinal", 0))
		)
	resolution_presented.emit(public_receipt.duplicate(true))
	if not deck_discard_receipt.is_empty():
		# Public focus is published first.  The owner-private discard receipt is
		# then queued against that stable public identity, so presentation can fly
		# the focused card to the local discard without exposing rival instances.
		_v076_emit_deck_lifecycle_receipt(deck_discard_receipt)
	_emit_facility_damage_events(combat_damage_receipts)
	_record_combat_projection_performance("resolve_presentation_receipts", Time.get_ticks_usec() - resolution_segment_started_usec)
	resolution_segment_started_usec = Time.get_ticks_usec()
	if str(_facility_state.get("status", "")) == "resolved":
		_complete_batch_resolution()
	else:
		_emit_local_state()
	_record_combat_projection_performance("resolve_publish_or_boundary", Time.get_ticks_usec() - resolution_segment_started_usec)
	_record_combat_projection_performance("resolve_total", Time.get_ticks_usec() - resolution_total_started_usec)
	return public_receipt


func _capture_resolution_checkpoint(
	actor_id: String,
	action_domain: String,
	action_id: String,
	source_card_id: String
) -> Dictionary:
	var resolution_checkpoint_segment_started_usec := Time.get_ticks_usec()
	var checkpoint := {
		# Facility-domain resolution can still fail after touching DBG/assets or
		# privacy gates. Preserve the outer facility exact-once ledgers for every
		# domain so rollback can never erase an earlier combat effect witness.
		"runtime_combat": _capture_combat_transaction_state(),
		"combat_checkpoint": {},
		"dbg_checkpoint": {},
	}
	_record_combat_projection_performance("resolve_checkpoint_runtime_ledger", Time.get_ticks_usec() - resolution_checkpoint_segment_started_usec)
	if action_domain in ["monster", "military"]:
		if (
			not is_instance_valid(_combat_owner)
			or not _combat_owner.has_method("capture_checkpoint")
			or not _combat_owner.has_method("rollback_checkpoint")
		):
			return {}
		resolution_checkpoint_segment_started_usec = Time.get_ticks_usec()
		var combat_checkpoint := _combat_owner.call(
			"capture_checkpoint",
			"checkpoint.resolution.%s.%s" % [_batch_id(), action_id]
		) as Dictionary
		_record_combat_projection_performance("resolve_checkpoint_combat_authority", Time.get_ticks_usec() - resolution_checkpoint_segment_started_usec)
		if combat_checkpoint.is_empty():
			return {}
		checkpoint["combat_checkpoint"] = combat_checkpoint.duplicate(true)
	if not source_card_id.is_empty():
		resolution_checkpoint_segment_started_usec = Time.get_ticks_usec()
		var dbg_checkpoint := _v075_capture_dbg_checkpoint(actor_id)
		_record_combat_projection_performance("resolve_checkpoint_dbg_authority", Time.get_ticks_usec() - resolution_checkpoint_segment_started_usec)
		if dbg_checkpoint.is_empty():
			return {}
		checkpoint["dbg_checkpoint"] = dbg_checkpoint
	return checkpoint


func _rollback_resolution_checkpoint(checkpoint: Dictionary) -> Dictionary:
	var rollback_ok := true
	var rollback_results: Array = []
	var dbg_row := checkpoint.get("dbg_checkpoint", {}) as Dictionary
	if not dbg_row.is_empty():
		var owner := dbg_row.get("owner") as Object
		var method_name := str(dbg_row.get("rollback_method", ""))
		if (
			owner == null
			or not is_instance_valid(owner)
			or method_name.is_empty()
			or not owner.has_method(method_name)
		):
			rollback_ok = false
		else:
			var dbg_result := owner.call(
				method_name,
				dbg_row.get("checkpoint", {}) as Dictionary
			) as Dictionary
			rollback_results.append(dbg_result.duplicate(true))
			rollback_ok = rollback_ok and _rollback_result_accepted(dbg_result)
	if checkpoint.has("commodity_checkpoint"):
		# Ordinary card resolution may have changed DBG through its existing
		# lifecycle. Restore that issued checkpoint first, so the narrow Native
		# install checkpoint is now an exact no-op rather than a non-install write.
		# Compound submission rollback retains its separate joint-before-end order.
		var commodity_restore := _v076_commodity_restore_owner_checkpoint(checkpoint.commodity_checkpoint)
		rollback_results.append(commodity_restore)
		rollback_ok = rollback_ok and bool(commodity_restore.get("accepted", false))
	var combat_checkpoint := checkpoint.get("combat_checkpoint", {}) as Dictionary
	if not combat_checkpoint.is_empty():
		if not is_instance_valid(_combat_owner):
			rollback_ok = false
		else:
			var combat_result := _combat_owner.call(
				"rollback_checkpoint",
				combat_checkpoint
			) as Dictionary
			rollback_results.append(combat_result.duplicate(true))
			rollback_ok = rollback_ok and _rollback_result_accepted(
				combat_result
			)
	var runtime_combat := checkpoint.get("runtime_combat", {}) as Dictionary
	if runtime_combat.is_empty():
		rollback_ok = false
	else:
		_restore_combat_transaction_state(runtime_combat)
	return {
		"accepted": rollback_ok,
		"reason_code": "resolution_checkpoint_restored"
			if rollback_ok
			else "resolution_checkpoint_restore_failed",
		"rollback_results": rollback_results,
	}


func _fail_after_resolution_rollback(
	reason_code: String,
	detail: Dictionary,
	checkpoint: Dictionary
) -> Dictionary:
	var rollback := _rollback_resolution_checkpoint(checkpoint)
	if not bool(rollback.get("accepted", false)):
		return _fail("resolution_rollback_failed", {
			"failure_reason_code": reason_code,
			"failure": detail.duplicate(true),
			"rollback": rollback,
		})
	return _fail(reason_code, detail)


func _canonical_player_projection(viewer_id: String) -> Dictionary:
	var started_usec := Time.get_ticks_usec()
	var result := _combat_timed_canonical_player_projection_body(viewer_id)
	_record_combat_projection_performance("canonical_player_projection", Time.get_ticks_usec() - started_usec)
	return result


func _combat_timed_canonical_player_projection_body(viewer_id: String) -> Dictionary:
	var source_started_usec := Time.get_ticks_usec()
	var track_projection := _track_core.call(
		"player_projection_v1",
		viewer_id
	) as Dictionary
	_record_combat_projection_performance("canonical_track_source", Time.get_ticks_usec() - source_started_usec)
	source_started_usec = Time.get_ticks_usec()
	var dbg_projection := _dbg_projection(viewer_id)
	_record_combat_projection_performance("canonical_dbg_source", Time.get_ticks_usec() - source_started_usec)
	source_started_usec = Time.get_ticks_usec()
	if _v076_tail_capture_active:
		_v076_tail_capture_inputs["asset_state"] = _asset_state.duplicate(true)
		_v076_tail_capture_inputs["facility_state"] = _facility_state.duplicate(true)
		for source in [track_projection, dbg_projection]:
			if source.is_empty():
				_adapter_failure_count += 1
				return {}
		return {
			"ruleset_id": V075_RULESET_ID, "viewer_id": viewer_id,
			"unified_track": track_projection, "personal_dbg": dbg_projection,
			"six_color_assets": {}, "card_batch": {}, "facility_contention": {},
		}
	var asset_batch_projection := ASSET_BATCH_CORE.asset_batch_player_projection(
		_asset_state,
		viewer_id
	)
	_record_combat_projection_performance("canonical_asset_batch_source", Time.get_ticks_usec() - source_started_usec)
	var asset_projection := asset_batch_projection.get("six_color_assets", {}) as Dictionary
	var batch_projection := asset_batch_projection.get("card_batch", {}) as Dictionary
	source_started_usec = Time.get_ticks_usec()
	var facility_projection := PublicActionBatchCore.player_queue_read_model(
		_facility_state,
		viewer_id
	)
	_record_combat_projection_performance("canonical_facility_source", Time.get_ticks_usec() - source_started_usec)
	for source in [
		track_projection,
		dbg_projection,
		asset_projection,
		batch_projection,
		facility_projection,
	]:
		if (source as Dictionary).is_empty():
			_adapter_failure_count += 1
			return {}
	_canonical_player_projection_count += 1
	return {
		"ruleset_id": V075_RULESET_ID,
		"viewer_id": viewer_id,
		"unified_track": track_projection,
		"personal_dbg": dbg_projection,
		"six_color_assets": asset_projection,
		"card_batch": batch_projection,
		"facility_contention": facility_projection,
	}

func local_region_work_totals(viewer: String, match_key: String, batch_key: String, region: String, installations: Array) -> Dictionary:
	if _v076_projection_pending() or _phase != "submission" or viewer.is_empty() or viewer != _local_player_id \
			or match_key != _match_id or batch_key != _batch_id() or not _v076_commodity_core is CommodityInstallBridge.StandardPlacements:
		return {}
	return _v076_commodity_core.visible_work_totals(_v076_commodity_session, viewer, region, installations)


func apply_standard_sale_receipt_batch(receipts: Array) -> Dictionary:
	if not (_v076_commodity_core is CommodityInstallBridge.StandardPlacements) or _v076_commodity_session.is_empty():
		return {"accepted": false, "reason_code": "standard_trade_session_unavailable"}
	var placement_cp: Dictionary = _v076_commodity_core.capture_checkpoint(_v076_commodity_session)
	if not bool(placement_cp.get("accepted", false)):
		return {"accepted": false, "reason_code": "standard_trade_checkpoint_unavailable"}
	var cash_checkpoints: Dictionary = {}
	for actor_id: String in _player_ids:
		var cp_cash := _cash_by_player.get(actor_id) as CashParticipant
		if cp_cash != null:
			cash_checkpoints[actor_id] = cp_cash.capture_checkpoint_v1()
	var applied_count := 0
	var replayed_count := 0
	for receipt_variant in receipts:
		if typeof(receipt_variant) != TYPE_DICTIONARY:
			_rollback_standard_sale_batch(placement_cp.checkpoint, cash_checkpoints)
			return {"accepted": false, "reason_code": "standard_sale_receipt_not_dictionary"}
		var receipt: Dictionary = receipt_variant
		var seller_id := str(receipt.get("seller_id", ""))
		var seller_cash := _cash_by_player.get(seller_id) as CashParticipant
		if seller_cash == null:
			_rollback_standard_sale_batch(placement_cp.checkpoint, cash_checkpoints)
			return {"accepted": false, "reason_code": "standard_sale_seller_cash_missing", "seller_id": seller_id}
		var cash_out: Dictionary = seller_cash.apply_commodity_sale_receipt_v1(receipt)
		if not bool(cash_out.get("accepted", false)):
			_rollback_standard_sale_batch(placement_cp.checkpoint, cash_checkpoints)
			return cash_out
		var gdp_out: Dictionary = _v076_commodity_core.record_settled_sale_receipt(
			_v076_commodity_session,
			receipt,
			int(cash_out.get("credits_before", -1)),
			int(cash_out.get("remainder_cents_before", -1)),
			int(cash_out.get("credits_after", -1)),
			int(cash_out.get("remainder_cents_after", -1))
		)
		if not bool(gdp_out.get("accepted", false)):
			_rollback_standard_sale_batch(placement_cp.checkpoint, cash_checkpoints)
			return gdp_out
		if bool(cash_out.get("replayed", false)) and bool(gdp_out.get("replayed", false)):
			replayed_count += 1
		else:
			applied_count += 1
	if applied_count > 0:
		_invalidate_v075_snapshot_caches()
	return {
		"accepted": true,
		"reason_code": "standard_sale_batch_applied",
		"applied_count": applied_count,
		"replayed_count": replayed_count,
	}


func _rollback_standard_sale_batch(placement_packet: Dictionary, cash_checkpoints: Dictionary) -> void:
	for actor_id: String in cash_checkpoints:
		var cp_cash := _cash_by_player.get(actor_id) as CashParticipant
		if cp_cash != null:
			cp_cash.rollback_v1(cash_checkpoints[actor_id])
	if _v076_commodity_core is CommodityInstallBridge.StandardPlacements:
		_v076_commodity_core.restore_checkpoint(_v076_commodity_session, placement_packet)


func _standard_trade_public_projection() -> Dictionary:
	if not (_v076_commodity_core is CommodityInstallBridge.StandardPlacements) or _v076_commodity_session.is_empty():
		return {}
	return {
		"available": true,
		"public_market_snapshot": _v076_commodity_core.public_market_snapshot(),
		"public_flow_snapshot": _v076_commodity_core.public_actual_flow_snapshot(),
		"route_geometry_by_route_id": _v076_commodity_core.route_geometry_by_route_id(),
		"region_commodity_gdp_cents": _v076_commodity_core.region_commodity_gdp_cents(),
		"world_effective_seconds": float(_v076_commodity_world_tick) * 0.05,
	}


func local_standard_trade_display_snapshot(viewer: String, match_key: String, batch_key: String) -> Dictionary:
	if _v076_projection_pending() or viewer.is_empty() or viewer != _local_player_id \
			or match_key != _match_id or batch_key != _batch_id() \
			or not (_v076_commodity_core is CommodityInstallBridge.StandardPlacements):
		return {}
	var cash := _cash_by_player.get(viewer) as CashParticipant
	var cash_view := cash.commodity_cash_snapshot_v1() if cash != null else {}
	return {
		"accepted": true,
		"viewer_id": viewer,
		"match_id": _match_id,
		"batch_id": _batch_id(),
		"standard_trade_public": _standard_trade_public_projection(),
		"viewer_cash": cash_view,
		"standard_goods_own_sales": _v076_commodity_core.owner_sales_snapshot(viewer),
	}


func local_commodity_display_snapshot() -> Dictionary:
	if _v076_projection_pending() or not _v076_commodity_enabled() \
			or _local_player_id.is_empty() or not _player_ids.has(_local_player_id) \
			or _v076_commodity_session.is_empty() or _match_id.is_empty():
		return {}
	var economy := _v076_commodity_core.call("private_snapshot", _v076_commodity_session, _local_player_id) as Dictionary
	if economy.get("accepted") != true or economy.get("owner_id") != _local_player_id:
		return {}
	economy["session_id"] = _v076_commodity_session
	economy["economic_policy"] = _v076_commodity_policy
	economy["profile_id"] = CommodityCandidateProfile.PROFILE_ID
	economy["facility_status_by_id"] = _v076_commodity_facility_projection(economy, _local_player_id)
	return {
		"schema": "v076.local_commodity_display.v1", "accepted": true,
		"viewer_id": _local_player_id, "session_id": _v076_commodity_session,
		"match_id": _match_id, "phase": _phase, "batch_id": _batch_id(),
		"commodity_economy": economy,
	}


func player_snapshot(viewer_id: String) -> Dictionary:
	if viewer_id == _local_player_id and _v076_projection_pending() \
			and not _v076_last_published_projection.is_empty():
		return _v076_last_published_projection.duplicate(true)
	var started_usec := Time.get_ticks_usec()
	var result := _combat_timed_player_snapshot_body(viewer_id)
	_record_combat_projection_performance("player_snapshot", Time.get_ticks_usec() - started_usec)
	if viewer_id == _local_player_id and not _v076_projection_pending() and not result.is_empty():
		_v076_last_published_projection = result.duplicate(true)
		_v076_last_published_sun = _current_sun_direction
	return result


func _combat_timed_player_snapshot_body(viewer_id: String, capture_map: bool = false) -> Dictionary:
	var snapshot_section_started_usec := 0
	var live_combat_public_history_sha256 := ""
	if _combat_initialized:
		snapshot_section_started_usec = Time.get_ticks_usec()
		var live_combat_history_leak_count := _private_card_identity_leak_count({
			"combat_public_history": _combat_public_history,
		})
		if live_combat_history_leak_count > 0:
			_record_combat_projection_performance("player_snapshot_public_history_scan_hash", Time.get_ticks_usec() - snapshot_section_started_usec)
			_register_private_card_identity_rejection(
				live_combat_history_leak_count
			)
			return {}
		live_combat_public_history_sha256 = (
			PresentationReceiptIdentity.canonical_sha256(
				_combat_public_history
			)
		)
		_record_combat_projection_performance("player_snapshot_public_history_scan_hash", Time.get_ticks_usec() - snapshot_section_started_usec)
	var cached_snapshot := _v075_player_snapshot_cache_by_viewer.get(viewer_id, {}) as Dictionary
	if (
		not capture_map
		and int(cached_snapshot.get("generation", -1)) == _v075_snapshot_generation
		and bool(cached_snapshot.get("combat_initialized", false)) == (
			_combat_initialized
		)
		and str(cached_snapshot.get(
			"combat_public_history_sha256",
			""
		)) == live_combat_public_history_sha256
	):
		var cached := cached_snapshot.get("snapshot", {}) as Dictionary
		if not cached.is_empty():
			snapshot_section_started_usec = Time.get_ticks_usec()
			_refresh_v075_player_snapshot_fields(cached)
			_record_combat_projection_performance("player_snapshot_cache_hit", Time.get_ticks_usec() - snapshot_section_started_usec)
			return cached
	_record_combat_projection_performance("player_snapshot_cache_miss", 0)
	snapshot_section_started_usec = Time.get_ticks_usec()
	var snapshot := super._player_snapshot_before_map(viewer_id) if capture_map else super.player_snapshot(viewer_id)
	_record_combat_projection_performance("player_snapshot_super", Time.get_ticks_usec() - snapshot_section_started_usec)
	if snapshot.is_empty():
		return {}
	snapshot_section_started_usec = Time.get_ticks_usec()
	snapshot["ruleset_id"] = V075_RULESET_ID
	snapshot["sample_mode_id"] = V075_SAMPLE_MODE_ID
	if (
		_v076_chapter_start_contract.is_empty()
		and snapshot.get("phase") in ["submission", "resolving", "maintenance"]
	):
		snapshot["standard_end_progress_state"] = "qualified" if _victory_qualification_latched else "tracking"
	snapshot["save_notice"] = "V0.7.5 sample save/resume disabled"
	snapshot["special_actions"] = []
	snapshot["v076_own_track_purchase_quotes"] = (
		_v076_own_track_purchase_quotes(viewer_id, snapshot)
	)
	var affordability_started_usec := Time.get_ticks_usec()
	if _v076_tail_capture_active:
		snapshot["submission_asset_affordability_by_card"] = {}
	else:
		var same_call_asset_affordability := func() -> Dictionary:
			var dbg_facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
			var fallback := func() -> Dictionary:
				return _v075_submission_asset_affordability_by_card(viewer_id, dbg_facts)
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
				if CardDefinitionsV075.card_domain(str(card.get("card_type", ""))) not in ["facility", "monster"]:
					continue
				var card_id := str(card.get("instance_id", ""))
				var pending := queue.duplicate(true)
				pending.append({
					"action_id": "asset.preview.%s" % card_id,
					"card_instance_id": card_id,
					"card_definition_id": str(card.get("definition_id", "")),
				})
				var preview := _v075_submission_asset_plan_with_available(viewer_id, pending, available, preview_cards)
				result[card_id] = {
					"accepted": bool(preview.get("accepted", false)),
					"reason_code": str(preview.get("reason_code", "submission_asset_preview_failed")),
				}
			return result
		snapshot["submission_asset_affordability_by_card"] = same_call_asset_affordability.call()
	_record_combat_projection_performance("submission_asset_affordability", Time.get_ticks_usec() - affordability_started_usec)
	snapshot["submission_seconds_total"] = (
		float(SUBMISSION_WINDOW_MSEC) / 1000.0
	)
	snapshot["pending_public_card_instance_ids"] = (
		_v075_pending_public_card_ids(viewer_id)
	)
	if _v076_tail_capture_active:
		_v076_tail_capture_inputs.merge({
			"schema": SnapshotTail.SCHEMA, "viewer_id": viewer_id, "phase": _phase,
			"match_id": _match_id, "batch_number": _batch_number,
			"batch_id": _batch_id() if not _match_id.is_empty() else "",
			"facility_revision": _facility_authority_revision(),
			"queued_by_player": _queued_by_player.duplicate(true),
			"player_ids": _player_ids.duplicate(true),
			"ai_public_actions": _v075_ai_public_action_by_actor.duplicate(true),
			"ai_observation_counts": _v075_ai_observation_count_by_actor.duplicate(true),
			"pending_public_card_instance_ids": _v075_pending_public_card_ids(viewer_id),
			"track_handoff_sequence": int((snapshot["unified_track"].get("public_facts", {}) as Dictionary).get("scroll_sequence", 0)),
			"commodity_enabled": _v076_installation_enabled(),
			"commodity_zero_cost": _v076_commodity_zero_cost(),
		}, true)
		snapshot["v076_public_action_arrangement"] = {}
	else:
		var same_call_arrangement := func() -> Dictionary:
			var canonical_value: Variant = snapshot.get("canonical_player_projection")
			if _phase == "submission":
				if Thread.is_main_thread() and get_script() == (V075RuntimeOwner as Script) \
						and _track_core != null and _track_core.get_script() == (SharedSushiTrackCore as Script):
					var sequence := _v075_canonical_track_scroll_sequence(canonical_value, viewer_id)
					if sequence >= 0 and sequence == int(_track_core.call("authority_scroll_sequence_v1")):
						return _v075_public_action_arrangement_projection_with_sequence(viewer_id, sequence)
				return _v075_public_action_arrangement_projection(viewer_id)
			var facility_value: Variant = (
				canonical_value.get("facility_contention")
				if canonical_value is Dictionary else null
			)
			if not (facility_value is Dictionary):
				return _v075_public_action_arrangement_projection(viewer_id)
			var canonical := canonical_value as Dictionary
			var facility := facility_value as Dictionary
			var child := _facility_state.get("facility_substate", {}) as Dictionary
			var narrow_queue_model: bool = facility.get("contract_id") == PublicActionBatchCore.PLAYER_QUEUE_READ_MODEL_ID
			if narrow_queue_model and not bool(PublicActionBatchCore.player_queue_read_model_validation_report(
				facility, _player_ids.size() * PublicActionBatchCore.MAX_ACTIONS_PER_PLAYER
			).get("valid", false)):
				return _v075_public_action_arrangement_projection(viewer_id)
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
				or facility.get("batch_id") != _batch_id()
				or typeof(facility.get("state_revision")) != TYPE_INT
				or facility.get("state_revision") != _facility_state.get("revision")
				or typeof(facility.get("facility_substate_revision")) != TYPE_INT
				or facility.get("facility_substate_revision") != child.get("revision")
				or typeof(facility.get("resolution_cursor")) != TYPE_INT
				or facility.get("resolution_cursor") != (_facility_state.get("resolution_cursor") if narrow_queue_model else child.get("resolution_cursor"))
			):
				return _v075_public_action_arrangement_projection(viewer_id)
			var queue_value: Variant = facility.get("anonymous_global_queue")
			var authority_public_queue: Variant = _facility_state.get("anonymous_global_queue")
			if not (queue_value is Array) or not (authority_public_queue is Array):
				return _v075_public_action_arrangement_projection(viewer_id)
			var outer_cursor_value: Variant = _facility_state.get("resolution_cursor")
			var outer_authority_queue: Variant = _facility_state.get("authority_queue")
			if (
				typeof(outer_cursor_value) != TYPE_INT
				or not (outer_authority_queue is Array)
				or (outer_authority_queue as Array).size() != (queue_value as Array).size()
				or int(outer_cursor_value) < 0
				or int(outer_cursor_value) > (queue_value as Array).size()
			):
				return _v075_public_action_arrangement_projection(viewer_id)
			for entry_variant in queue_value as Array:
				if not (entry_variant is Dictionary):
					return _v075_public_action_arrangement_projection(viewer_id)
			for index in range((queue_value as Array).size()):
				var entry := (queue_value as Array)[index] as Dictionary
				if entry.get("resolution_status") != (
					"resolved" if index < int(outer_cursor_value) else "pending"
				):
					return _v075_public_action_arrangement_projection(viewer_id)
			if var_to_bytes(queue_value) != var_to_bytes(authority_public_queue):
				return _v075_public_action_arrangement_projection(viewer_id)
			if not narrow_queue_model:
				var native_projection := {}
				for field in [
					"schema_version", "state_version", "ruleset_id", "contract_id",
					"viewer_id", "batch_id", "state_revision", "own_local_queue",
					"anonymous_public_queue", "public_facility_slots", "resolution_cursor",
					"complete_hidden_order_disclosed",
				]:
					if not facility.has(field):
						return _v075_public_action_arrangement_projection(viewer_id)
					native_projection[field] = facility[field]
				native_projection["ruleset_id"] = FacilityCore.RULESET_ID
				native_projection["state_revision"] = facility["facility_substate_revision"]
				var seal_value: Variant = facility.get("projection_fingerprint")
				if (
					not (seal_value is String)
					or not FacilityCore._fingerprint_valid(seal_value)
					or FacilityCore._fingerprint(native_projection) != seal_value
				):
					return _v075_public_action_arrangement_projection(viewer_id)
			var same_call_scroll_sequence := _v075_canonical_track_scroll_sequence(canonical, viewer_id)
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
				var local_owner := actor_id == viewer_id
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
						domain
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
				"batch_id": _batch_id() if not _match_id.is_empty() else "",
				"phase": _phase,
				"revision": _facility_authority_revision(),
				"entries": entries,
				"privacy_scope": "viewer_scoped_public_plus_own_submission",
				"hidden_order_disclosed": false,
				"actor_id_disclosed": false,
				"private_queue_disclosed": false,
				"private_direct_action_entry_count": private_direct_action_entry_count,
				"public_card_face_mode": "viewer_face_ai_card_back",
				"pending_public_card_instance_ids": _v075_pending_public_card_ids(viewer_id),
				"ai_public_action_receipts": _v075_ai_public_action_by_actor.values().duplicate(true),
				"ai_observation_count": _v075_ai_observation_count_by_actor.values().duplicate(true),
				"track_phase": _phase,
				"handoff_sequence": same_call_scroll_sequence if same_call_scroll_sequence >= 0 else (int((_track_core.call("player_projection_v1", viewer_id).get("public_facts", {}) as Dictionary).get("scroll_sequence", 0)) if _track_core != null else 0),
			}
		snapshot["v076_public_action_arrangement"] = same_call_arrangement.call()
	_record_combat_projection_performance("player_snapshot_post_super_before_combat", Time.get_ticks_usec() - snapshot_section_started_usec)
	if _combat_initialized:
		var canonical_value: Variant = snapshot.get("canonical_player_projection")
		if not (canonical_value is Dictionary):
			return {}
		snapshot_section_started_usec = Time.get_ticks_usec()
		var private_facts := _combat_player_private_facts(
			viewer_id,
			snapshot.get("legal_actions", []) as Array,
			canonical_value as Dictionary
		)
		_record_combat_projection_performance("player_snapshot_private_facts", Time.get_ticks_usec() - snapshot_section_started_usec)
		if private_facts.is_empty():
			return {}
		snapshot_section_started_usec = Time.get_ticks_usec()
		# Bind combat skills against this snapshot's live public facility generations.
		var public_slots := _v075_public_facility_slots_cache
		if public_slots.is_empty():
			public_slots = _public_facility_slots()
		private_facts["public_facilities"] = _occupied_public_facility_rows(public_slots)
		var authority := _combat_owner.call(
			"projection_authority_for_viewer",
			viewer_id,
			private_facts
		) as Dictionary
		_record_combat_projection_performance("player_snapshot_projection_authority", Time.get_ticks_usec() - snapshot_section_started_usec)
		snapshot_section_started_usec = Time.get_ticks_usec()
		var projection := _combat_projection_adapter.call(
			"project_for_viewer",
			authority,
			viewer_id
		) as Dictionary
		_record_combat_projection_performance("player_snapshot_projection_adapter", Time.get_ticks_usec() - snapshot_section_started_usec)
		snapshot["v075_combat_projection"] = projection
		snapshot["combat_player_projection"] = projection.duplicate(true)
		snapshot_section_started_usec = Time.get_ticks_usec()
		var combat_public_history := _combat_public_history.duplicate(true)
		var history_leak_count := _private_card_identity_leak_count({
			"public_history": snapshot.get("public_history", []),
			"combat_public_history": combat_public_history,
		})
		_record_combat_projection_performance("player_snapshot_copy_history_and_privacy_scan", Time.get_ticks_usec() - snapshot_section_started_usec)
		if history_leak_count > 0:
			_register_private_card_identity_rejection(history_leak_count)
			return {}
		snapshot["combat_public_history"] = combat_public_history
	if capture_map:
		_v076_capture_cache_metadata = {
			"generation": _v075_snapshot_generation,
			"combat_initialized": _combat_initialized,
			"combat_public_history_sha256": live_combat_public_history_sha256,
		}
	else:
		_v075_player_snapshot_cache_by_viewer[viewer_id] = {
			"generation": _v075_snapshot_generation,
			"combat_initialized": _combat_initialized,
			"combat_public_history_sha256": live_combat_public_history_sha256,
			"snapshot": snapshot,
		}
	_refresh_v075_player_snapshot_fields(snapshot)
	return snapshot


func _fill_ai_canonical_card_sources(
	actor_id: String, legal_action_source: Dictionary, own_card_source: Dictionary
) -> void:
	if not _combat_initialized or _phase != "submission" or not _player_ids.has(actor_id) \
			or _v075_submission_legal_actions_cache.has(actor_id) \
			or not _v075_can_share_native_hand_projection(actor_id) \
			or not is_instance_valid(_combat_owner) or _combat_owner.get_script() != V075CombatRuntimeOwner:
		super._fill_ai_canonical_card_sources(actor_id, legal_action_source, own_card_source)
		return
	# Both adapter inputs describe this actor's hand during one synchronous read.
	var started := Time.get_ticks_usec()
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	if facts.is_empty():
		super._fill_ai_canonical_card_sources(actor_id, legal_action_source, own_card_source)
		return
	var options := _v075_build_legal_card_actions(actor_id, facts)
	legal_action_source["authorized_legal_actions"] = _v075_ai_facility_action_rows(options)
	_record_ai_observation_source_performance("ai_canonical_legal_actions", Time.get_ticks_usec() - started)
	started = Time.get_ticks_usec()
	own_card_source["own_cards"] = _v075_ai_facility_card_rows(facts)
	_record_ai_observation_source_performance("ai_canonical_own_cards", Time.get_ticks_usec() - started)


func _ai_legal_actions(actor_id: String) -> Array:
	return _v075_ai_facility_action_rows(legal_card_actions(actor_id))


func _v075_ai_facility_action_rows(options: Array) -> Array:
	var result: Array = []
	for option_variant in options:
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "facility")) in [
			"monster",
			"military",
		]:
			continue
		result.append({
			"card_instance_id": str(option.get("card_instance_id", "")),
			"card_definition_id": str(option.get(
				"card_definition_id",
				""
			)),
			"facility_type": str(option.get("facility_type", "")),
			"industry_id": str(option.get("industry_id", "")),
			"action_mode": str(option.get("facility_action_mode", "")),
			"target_slot_id": str(option.get("target_slot_id", "")),
			"region_id": str(option.get("target_region_id", "")),
		})
	return result


func _ai_own_cards(actor_id: String) -> Array:
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	return _v075_ai_facility_card_rows(facts)


func _v075_ai_facility_card_rows(facts: Dictionary) -> Array:
	var result: Array = []
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		if CardDefinitionsV075.card_domain(str(card.get(
			"card_type",
			""
		))) != "facility":
			continue
		result.append({
			"card_instance_id": str(card.get("instance_id", "")),
			"card_definition_id": str(card.get("definition_id", "")),
			"facility_type": str(card.get("card_type", "")),
			"industry_id": str(card.get("primary_color", "")),
			"rank": int(card.get("level", 1)),
		})
	return result


func _record_ai_observation_source_performance(section: String, elapsed_usec: int) -> void:
	_record_combat_projection_performance(section, elapsed_usec)


func ai_observation(actor_id: String) -> Dictionary:
	var observation_stage_started_usec := Time.get_ticks_usec()
	var observation := super.ai_observation(actor_id)
	_record_combat_projection_performance("ai_observation_inherited", Time.get_ticks_usec() - observation_stage_started_usec)
	if observation.is_empty() or not _combat_initialized:
		return observation
	observation_stage_started_usec = Time.get_ticks_usec()
	var private_facts := _combat_ai_private_facts(actor_id)
	_record_combat_projection_performance("ai_observation_combat_private", Time.get_ticks_usec() - observation_stage_started_usec)
	observation_stage_started_usec = Time.get_ticks_usec()
	var public_facts := _combat_ai_public_facts()
	_record_combat_projection_performance("ai_observation_combat_public", Time.get_ticks_usec() - observation_stage_started_usec)
	observation_stage_started_usec = Time.get_ticks_usec()
	var candidates := _combat_ai_adapter.call(
		"enumerate_candidates",
		private_facts,
		public_facts
	) as Dictionary
	_record_combat_projection_performance("ai_observation_candidates", Time.get_ticks_usec() - observation_stage_started_usec)
	observation["ruleset_id"] = V075_RULESET_ID
	observation["combat_private_facts"] = private_facts
	observation["combat_public_facts"] = public_facts
	observation["combat_candidates"] = (
		candidates.get("candidates", []) as Array
	).duplicate(true)
	observation["monster_mode_capabilities"] = (
		candidates.get("monster_mode_capabilities", []) as Array
	).duplicate()
	observation["military_mission_capabilities"] = (
		candidates.get("military_mission_capabilities", []) as Array
	).duplicate()
	observation["combat_hidden_info_violation_count"] = int(
		candidates.get("hidden_info_violation_count", 0)
	)
	return observation


func presentation_acceptance_observer_snapshot() -> Dictionary:
	var track_debug: Dictionary = {}
	if _track_core != null and _track_core.has_method("debug_snapshot_v074"):
		track_debug = _track_core.call("debug_snapshot_v074") as Dictionary
	return {
		"schema": "V075PresentationAcceptanceRuntimeV1",
		"ruleset_id": V075_RULESET_ID,
		"phase": _phase,
		"local_human_count": 1 if not _player_ids.is_empty() else 0,
		"ai_player_count": maxi(0, _player_ids.size() - 1),
		"final_settlement_count": int(
			(_solar_state.get("victory_gate", {}) as Dictionary).get(
				"final_settlement_count", 0
			)
		) if not _solar_state.is_empty() else 0,
		"duplicate_settlement_count": maxi(0, _final_settlement_presentation_count - 1),
		"invalid_action_count": _invalid_action_count,
		"runtime_error_count": _runtime_error_count,
		"hidden_info_violation_count": _hidden_info_violation_count,
		"dual_authority_count": _dual_authority_count,
		"nonfinite_count": _nonfinite_count,
		"map_genesis_owner_count": 1 if not _map_genesis_receipt.is_empty() else 0,
		"connected_domain_count": V075_CUTOVER_DOMAIN_COUNT if _combat_initialized else 0,
		"unified_track_local_visible_card_capacity": V074_UNIFIED_TRACK_LOCAL_VISIBLE_CAPACITY,
		"track_refill_mode_id": str(track_debug.get("refill_mode_id", "")),
		"track_immediate_authoritative_refill_count": int(track_debug.get("immediate_authoritative_refill_count", 0)),
		"track_supply_rng_draw_delta_on_acquisition": int(track_debug.get("supply_rng_draw_delta_on_acquisition", 0)),
		"track_supply_cursor_delta_on_acquisition": int(track_debug.get("supply_cursor_delta_on_acquisition", 0)),
		"track_supply_instance_sequence_delta_on_acquisition": int(track_debug.get("supply_instance_sequence_delta_on_acquisition", 0)),
	}


func debug_snapshot() -> Dictionary:
	var cached_snapshot := _v075_debug_snapshot_cache.get("snapshot", {}) as Dictionary
	if int(_v075_debug_snapshot_cache.get("generation", -1)) == _v075_snapshot_generation \
		and not cached_snapshot.is_empty():
		_refresh_v075_debug_snapshot_fields(cached_snapshot)
		return cached_snapshot
	var result := super.debug_snapshot()
	var combat_debug := (
		_combat_owner.call("debug_snapshot") as Dictionary
		if _combat_initialized and is_instance_valid(_combat_owner)
		else {}
	)
	var facility_integrity := _facility_effect_integrity_report(
		_processed_facility_damage_intents,
		_facility_effect_commit_witness,
		_facility_damage_bridge_state
	)
	var facility_effect_lifetime_violation_count := (
		_facility_effect_duplicate_commit_count
		+ _facility_effect_identity_collision_count
		+ _facility_effect_orphan_replay_count
	)
	var facility_effect_static_violation_count := int(
		facility_integrity.get("violation_count", 0)
	)
	var facility_effect_violation_count := (
		facility_effect_lifetime_violation_count
		+ facility_effect_static_violation_count
	)
	if not combat_debug.is_empty():
		combat_debug["combat_duplicate_effect_count"] = int(
			combat_debug.get("combat_duplicate_effect_count", 0)
		) + facility_effect_violation_count
		var effect_integrity := (
			combat_debug.get("combat_effect_integrity", {}) as Dictionary
		).duplicate(true)
		effect_integrity["outer_facility_attempt_count"] = (
			_facility_effect_attempt_count
		)
		effect_integrity["outer_facility_commit_witness_count"] = (
			_facility_effect_commit_witness.size()
		)
		effect_integrity["outer_facility_processed_count"] = int(
			facility_integrity.get("processed_count", 0)
		)
		effect_integrity["outer_facility_committed_witness_count"] = int(
			facility_integrity.get("committed_witness_count", 0)
		)
		effect_integrity["outer_facility_fizzled_witness_count"] = int(
			facility_integrity.get("fizzled_witness_count", 0)
		)
		effect_integrity["outer_facility_bridge_commit_count"] = int(
			facility_integrity.get("bridge_commit_count", 0)
		)
		effect_integrity["outer_facility_replay_count"] = (
			_facility_effect_replay_count
		)
		effect_integrity["outer_facility_duplicate_commit_count"] = (
			_facility_effect_duplicate_commit_count
		)
		effect_integrity["outer_facility_identity_collision_count"] = (
			_facility_effect_identity_collision_count
		)
		effect_integrity["outer_facility_orphan_replay_count"] = (
			_facility_effect_orphan_replay_count
		)
		effect_integrity["outer_facility_invalid_bridge_state_count"] = int(
			facility_integrity.get("invalid_bridge_state_count", 0)
		)
		effect_integrity["outer_facility_invalid_processed_entry_count"] = int(
			facility_integrity.get("invalid_processed_entry_count", 0)
		)
		effect_integrity["outer_facility_invalid_witness_count"] = int(
			facility_integrity.get("invalid_witness_count", 0)
		)
		effect_integrity["outer_facility_ledger_divergence_count"] = int(
			facility_integrity.get("ledger_divergence_count", 0)
		)
		effect_integrity["outer_facility_static_violation_count"] = (
			facility_effect_static_violation_count
		)
		effect_integrity["outer_facility_lifetime_violation_count"] = (
			facility_effect_lifetime_violation_count
		)
		effect_integrity["outer_facility_integrity_reason_code"] = str(
			facility_integrity.get("reason_code", "")
		)
		effect_integrity["outer_facility_violation_count"] = (
			facility_effect_violation_count
		)
		effect_integrity["violation_count"] = int(
			effect_integrity.get("violation_count", 0)
		) + facility_effect_violation_count
		effect_integrity["green"] = int(
			effect_integrity.get("violation_count", 0)
		) == 0
		combat_debug["combat_effect_integrity"] = effect_integrity
	result["ruleset_id"] = V075_RULESET_ID
	result["constitution_id"] = V075_CONSTITUTION_ID
	result["current_production_runtime_ruleset"] = V075_RULESET_ID
	result["playtest_pace_multiplier"] = _playtest_pace_multiplier
	result["authoritative_clock_msec"] = _clock_msec
	result["submission_opened_at_msec"] = _opened_at_msec
	result["submission_deadline_msec"] = _submission_deadline_msec
	result["submission_window_id"] = _submission_window_id()
	result["submission_started_clock_msec"] = _opened_at_msec
	result["submission_deadline_clock_msec"] = _submission_deadline_msec
	result["batch_id"] = _batch_id() if not _match_id.is_empty() else ""
	result["submission_seconds_total"] = float(SUBMISSION_WINDOW_MSEC) / 1000.0
	result["submission_seconds_remaining"] = submission_seconds_remaining()
	result["playtest_pace_control_mode_count"] = PLAYTEST_PACE_MULTIPLIERS.size()
	result["playtest_human_decision"] = human_decision_snapshot()
	result["combat"] = combat_debug
	result["facility_effect_integrity"] = facility_integrity
	result["combat_runtime_owner_count"] = int(
		combat_debug.get("combat_runtime_owner_count", 0)
	)
	result["combat_state_writer_count"] = int(
		combat_debug.get("combat_state_writer_count", 0)
	)
	result["combat_dual_authority_count"] = int(
		combat_debug.get("combat_dual_authority_count", 0)
	)
	result["v076_monster_production_adapter_bound"] = is_instance_valid(
		_v076_monster_production_adapter
	)
	result["v076_monster_production_commit_count"] = (
		_v076_monster_production_commit_count
	)
	result["v076_monster_production_duplicate_count"] = (
		_v076_monster_production_duplicate_count
	)
	result["v076_monster_production_collision_count"] = (
		_v076_monster_production_collision_count
	)
	result["v076_deck_lifecycle_receipt_count"] = (
		_v076_deck_lifecycle_receipt_count
	)
	result["v076_deck_lifecycle_receipt_identity_count"] = (
		_v076_deck_lifecycle_receipt_ids.size()
	)
	result["v076_deck_lifecycle_duplicate_count"] = (
		_v076_deck_lifecycle_duplicate_count
	)
	result["v076_deck_lifecycle_collision_count"] = (
		_v076_deck_lifecycle_collision_count
	)
	result["v076_deck_lifecycle_lineage_failure_count"] = (
		_v076_deck_lifecycle_lineage_failure_count
	)
	result["v076_track_presentation_receipt_count"] = (
		_v076_track_presentation_receipt_count
	)
	result["v076_last_track_presentation_receipt_id"] = (
		_v076_last_track_presentation_receipt_id
	)
	result["v075_production_monster_movement_writer_count"] = (
		0 if is_instance_valid(_v076_monster_production_adapter) else 1
	)
	result["v076_production_monster_movement_owner_count"] = (
		1 if is_instance_valid(_v076_monster_production_adapter) else 0
	)
	result["v076_production_monster_asset_quantity_count"] = 0
	result["v076_asset_consequence_projection_count"] = (
		_v076_asset_consequence_projection_count
	)
	result["v076_asset_consequence_projection_failure_count"] = (
		_v076_asset_consequence_projection_failure_count
	)
	result["v076_asset_consequence_duplicate_suppression_count"] = (
		_v076_asset_consequence_duplicate_suppression_count
	)
	result["v076_military_consequence_presentation_count"] = (
		_v076_military_consequence_presentation_count
	)
	result["v076_military_consequence_duplicate_count"] = (
		_v076_military_consequence_duplicate_count
	)
	result["v076_military_consequence_collision_count"] = (
		_v076_military_consequence_collision_count
	)
	result["v076_asset_quantity_owner_count"] = 1
	result["v076_asset_presentation_owner_count"] = 0
	result["combat_public_receipt_count"] = _combat_public_receipt_count
	result["presentation_source_sequence_authority"] = (
		"UPSTREAM_AUTHORITY_RECEIPT_OR_COMBAT_REVISION"
	)
	result["presentation_identity_rejection_count"] = (
		_presentation_identity_rejection_count
	)
	result["presentation_receipt_identity_schema"] = (
		PresentationReceiptIdentity.SCHEMA
	)
	result["presentation_identity_scope_model"] = (
		"MODEL_A_GLOBAL_UNIQUE_RECEIPT_ID_INCLUDES_AUDIENCE_SCOPE"
	)
	result["facility_combat_damage_receipt_count"] = (
		_combat_facility_damage_receipt_count
	)
	result["facility_combat_damage_fizzle_count"] = (
		_combat_facility_damage_fizzle_count
	)
	result["private_skill_submission_entry_count"] = (
		_private_skill_submission_entry_count
	)
	var telemetry_debug := _combat_telemetry_bridge.call(
		"debug_snapshot"
	) as Dictionary
	result["combat_telemetry"] = telemetry_debug
	result["combat_telemetry_gameplay_owner_count"] = int(
		telemetry_debug.get("gameplay_owner_count", -1)
	)
	result["combat_telemetry_rng_owner_count"] = int(
		telemetry_debug.get("rng_owner_count", -1)
	)
	result["combat_telemetry_world_mutation_count"] = int(
		telemetry_debug.get("world_mutation_count", -1)
	)
	result["combat_telemetry_hidden_field_count"] = int(
		telemetry_debug.get("stored_hidden_field_count", -1)
	)
	result["combat_presentation"] = (
		_combat_presentation_consumer.call("debug_snapshot") as Dictionary
		if is_instance_valid(_combat_presentation_consumer)
		else {}
	)
	result["facility_damage_bridge_receipt_count"] = int(
		(_facility_damage_bridge_state.get(
			"receipt_journal",
			{}
		) as Dictionary).size()
	)
	result["facility_damage_bridge_direct_write_count"] = int(
		_facility_damage_bridge_state.get(
			"combat_direct_facility_write_count",
			0
		)
	)
	result["monster_card_purchase_count"] = _combat_monster_purchase_count
	result["military_card_purchase_count"] = _combat_military_purchase_count
	result["first_monster_card_purchase_batch"] = (
		_combat_first_monster_purchase_batch
	)
	result["first_military_card_purchase_batch"] = (
		_combat_first_military_purchase_batch
	)
	result["ai_monster_private_skill_count"] = _combat_ai_private_skill_count
	result["ai_military_region_assault_count"] = _combat_ai_military_region_count
	result["ai_military_monster_assault_count"] = _combat_ai_military_monster_count
	result["ai_combat_invalid_target_count"] = _combat_ai_invalid_target_count
	result["ai_action_slot_limit"] = V075_AUTO_ACTION_LIMIT
	result["ai_public_action_receipt_count"] = _v075_ai_public_action_sequence
	result["ai_public_action_receipts"] = _v075_ai_public_action_by_actor.values().duplicate(true)
	result["ai_observation_count_by_actor"] = _v075_ai_observation_count_by_actor.duplicate(true)
	result["ai_observation_witness_sequence"] = (
		_v075_ai_observation_witness_sequence
	)
	result["ai_observation_witness_by_actor"] = (
		_v075_ai_observation_witness_by_actor.duplicate(true)
	)
	result["v076_last_asset_consequence_witness"] = (
		_v076_last_asset_consequence_witness.duplicate(true)
	)
	result["ai_explicit_pass_count"] = _v075_ai_public_action_by_actor.values().filter(
		func(value: Variant) -> bool:
			return value is Dictionary and str((value as Dictionary).get("status", "")) == "PASS"
	).size()
	result["special_support_placeholder_count"] = 0
	result["military_guard_task_count"] = 0
	result["military_bound_action_count"] = 0
	result["old_monster_controller_production_reachable_count"] = 0
	result["old_military_controller_production_reachable_count"] = 0
	result["cutover_domain_count"] = V075_CUTOVER_DOMAIN_COUNT
	result["connected_domain_count"] = (
		V075_CUTOVER_DOMAIN_COUNT if _combat_initialized else 0
	)
	var acquisition_policy := v075_track_acquisition_policy_snapshot()
	result["track_acquisition_policy"] = acquisition_policy
	result["track_acquisition_policy_id"] = (
		V075_TRACK_ACQUISITION_POLICY_ID
	)
	result["track_acquisition_hook_count"] = int(
		acquisition_policy.get("hook_count", 0)
	)
	result["track_acquisition_no_mutation_violation_count"] = int(
		acquisition_policy.get("no_mutation_violation_count", 0)
	)
	result["submission_transaction_rollback_count"] = (
		_v075_submission_rollback_count
	)
	result["public_card_identity_rejection_count"] = (
		_v075_public_card_identity_rejection_count
	)
	result["new_game_transaction_stage"] = _new_game_transaction_stage
	result["new_game_transaction_in_progress"] = (
		_new_game_transaction_stage != "idle"
	)
	result["pending_initialization_rollback"] = (
		_new_game_transaction_stage in [
			"prepare",
			"owner_initialize",
			"owner_initialized",
			"owner_activated",
			"publication_sealed",
			"publication_finalized",
		]
	)
	result["new_game_publication_count"] = _new_game_publication_count
	result["new_game_abort_count"] = _new_game_abort_count
	result["new_game_cleanup_failure_count"] = (
		_new_game_cleanup_failure_count
	)
	_v075_debug_snapshot_cache = {
		"generation": _v075_snapshot_generation,
		"snapshot": result,
	}
	_refresh_v075_debug_snapshot_fields(result)
	return result


func _invalidate_v075_snapshot_caches() -> void:
	_v075_snapshot_generation += 1
	_v075_player_snapshot_cache_by_viewer = {}
	_invalidate_v075_debug_snapshot_cache()


func _invalidate_v075_debug_snapshot_cache() -> void:
	_v075_debug_snapshot_cache = {}


func _reject_action(reason_code: String) -> Dictionary:
	# Rejections update inherited audit counters without publishing a player
	# projection. Keep the cached debug observer fail-closed at that boundary.
	_invalidate_v075_debug_snapshot_cache()
	return super._reject_action(reason_code)


func _fail(reason_code: String, detail: Dictionary) -> Dictionary:
	# The fault signal is observed through both local and debug snapshots.
	# Invalidate both before emission so a cached active phase cannot hide failed.
	_invalidate_v075_snapshot_caches()
	return super._fail(reason_code, detail)


func _v076_own_track_purchase_quotes(viewer_id: String, snapshot: Dictionary) -> Dictionary:
	if not _player_ids.has(viewer_id) or str(snapshot.get("viewer_id", "")) != viewer_id:
		return {}
	var track := snapshot.get("unified_track", {}) as Dictionary
	if str(track.get("viewer_actor_id", "")) != viewer_id:
		return {}
	var quote := _normal_card_cash_quote_for_viewer(viewer_id)
	if quote.is_empty():
		return {}
	var private_facts: Variant = track.get("viewer_private_facts")
	if not private_facts is Dictionary or not private_facts.get("own_segment_items") is Array:
		return {}
	var quotes_by_source_id := {}
	for item_variant in private_facts["own_segment_items"] as Array:
		var item := item_variant as Dictionary
		var source_id := str(item.get("instance_id", ""))
		if str(item.get("card_kind", "")) != "normal_card" or source_id.is_empty():
			continue
		quotes_by_source_id[source_id] = quote.duplicate(true)
	var cash_owner := _cash_by_player.get(viewer_id) as CashParticipant
	var remainder_cents := cash_owner.remainder_cents_v1() if cash_owner != null else 0
	return {
		"schema_version": "v076.own_track_purchase_quotes.v1",
		"viewer_id": viewer_id,
		"credits_remaining": quote["credits_remaining"],
		"remainder_cents": remainder_cents,
		"quotes_by_source_id": quotes_by_source_id,
	}


func _refresh_v075_player_snapshot_fields(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	snapshot["region_solar"] = _region_solar_projection()
	if _v076_commodity_enabled():
		var viewer := str(snapshot.get("viewer_id", ""))
		if viewer in _player_ids:
			var economic_view := _v076_commodity_core.call("private_snapshot", _v076_commodity_session, viewer) as Dictionary
			if bool(economic_view.get("accepted", false)):
				economic_view["session_id"] = _v076_commodity_session
				economic_view["economic_policy"] = _v076_commodity_policy
				economic_view["profile_id"] = CommodityCandidateProfile.PROFILE_ID
				economic_view["facility_status_by_id"] = _v076_commodity_facility_projection(economic_view, viewer)
				snapshot["commodity_economy"] = economic_view
				snapshot["commodity_install_actions"] = commodity_install_actions(viewer)
				snapshot["commodity_install_disabled_reasons_by_card"] = _v076_commodity_disabled_reasons(viewer, snapshot.commodity_install_actions)
				snapshot["commodity_queued_card_ids"] = _v076_commodity_queued_ids(viewer).keys()
	elif _v076_commodity_core is CommodityInstallBridge.StandardPlacements:
		snapshot["standard_trade_public"] = _standard_trade_public_projection()
		if snapshot.get("viewer_id") == _local_player_id:
			var viewer := _local_player_id
			var placed: Dictionary = _v076_commodity_core.player_projection(viewer, _facility_slots, snapshot.region_solar)
			snapshot["standard_goods_placements"] = placed.placements
			snapshot["standard_goods_results"] = placed.outcomes
			snapshot["standard_goods_own_sales"] = _v076_commodity_core.owner_sales_snapshot(viewer)
			var owned: Array = snapshot.get("personal_dbg", {}).get("facts", {}).get("commodity_inventory", [])
			snapshot["commodity_install_actions"] = commodity_install_actions(viewer) if not owned.is_empty() else []
			snapshot["commodity_queued_card_ids"] = _v076_commodity_queued_ids(viewer).keys()
	snapshot["submission_seconds_total"] = float(SUBMISSION_WINDOW_MSEC) / 1000.0
	snapshot["submission_window_id"] = _submission_window_id()
	snapshot["submission_started_clock_msec"] = _opened_at_msec
	snapshot["submission_deadline_clock_msec"] = _submission_deadline_msec
	snapshot["batch_id"] = _batch_id() if not _match_id.is_empty() else ""
	if snapshot.has("submission_seconds_remaining"):
		snapshot["submission_seconds_remaining"] = submission_seconds_remaining()


func _refresh_v075_debug_snapshot_fields(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	snapshot["authoritative_clock_msec"] = _clock_msec
	snapshot["submission_opened_at_msec"] = _opened_at_msec
	snapshot["submission_deadline_msec"] = _submission_deadline_msec
	snapshot["submission_window_id"] = _submission_window_id()
	snapshot["submission_started_clock_msec"] = _opened_at_msec
	snapshot["submission_deadline_clock_msec"] = _submission_deadline_msec
	snapshot["batch_id"] = _batch_id() if not _match_id.is_empty() else ""
	snapshot["submission_seconds_total"] = float(SUBMISSION_WINDOW_MSEC) / 1000.0
	snapshot["submission_seconds_remaining"] = submission_seconds_remaining()
	snapshot["playtest_pace_multiplier"] = _playtest_pace_multiplier
	snapshot["submission_transaction_rollback_count"] = (
		_v075_submission_rollback_count
	)
	snapshot["ai_observation_witness_sequence"] = (
		_v075_ai_observation_witness_sequence
	)
	snapshot["ai_observation_witness_by_actor"] = (
		_v075_ai_observation_witness_by_actor.duplicate(true)
	)
	snapshot["v076_last_asset_consequence_witness"] = (
		_v076_last_asset_consequence_witness.duplicate(true)
	)
	snapshot["facility_combat_damage_receipt_count"] = (
		_combat_facility_damage_receipt_count
	)
	snapshot["facility_combat_damage_fizzle_count"] = (
		_combat_facility_damage_fizzle_count
	)
	snapshot["facility_damage_bridge_receipt_count"] = int(
		(_facility_damage_bridge_state.get(
			"receipt_journal",
			{}
		) as Dictionary).size()
	)
	snapshot["facility_damage_bridge_direct_write_count"] = int(
		_facility_damage_bridge_state.get(
			"combat_direct_facility_write_count",
			0
		)
	)
	var human_decision := snapshot.get("playtest_human_decision", {}) as Dictionary
	if not human_decision.is_empty():
		human_decision["match_started"] = not _match_id.is_empty()
		human_decision["phase"] = _phase
		human_decision["decision_required"] = (
			not bool(_locked_by_player.get(_local_player_id, false))
			if not _match_id.is_empty() and _phase == "submission"
			else (
				not bool(_maintenance_done.get(_local_player_id, false))
				if not _match_id.is_empty() and _phase == "maintenance"
				else false
			)
		)
		human_decision["terminal"] = _phase in ["settled", "failed"]
		snapshot["playtest_human_decision"] = human_decision


func _submission_window_id() -> String:
	if _match_id.is_empty() or _batch_number <= 0:
		return ""
	return "window.%s.%04d.%d" % [_match_id, _batch_number, _opened_at_msec]


# Primitive development timings. They never enter authority, Save, receipts or UI.
const V076_CONSUME_PROFILE_SLOW_USEC := 250_000
const V076_CONSUME_PROFILE_TRACE_CAPACITY := 256
const V076_LEGACY_AI_PROFILE_STAGES := [
	"ai_legacy_private_skill",
	"ai_legacy_acquire",
	"ai_legacy_observation",
	"ai_legacy_observation_witness",
	"ai_legacy_legal_query",
	"ai_legacy_available",
	"ai_legacy_preference",
	"ai_legacy_lock",
	"ai_legacy_queue_commit",
	"ai_legacy_public_receipt",
]
var _v076_consume_slow_tick_traces: Array[Dictionary] = []
var _v076_consume_ai_actor_traces: Array[Dictionary] = []
var _v076_consume_slow_tick_omitted_count := 0
var _v076_consume_ai_actor_omitted_count := 0


const V076_OBSERVATION_LEAF_PROFILE_STAGES := [
	"ai_observation_inherited",
	"ai_observation_combat_private",
	"ai_observation_combat_public",
	"ai_observation_candidates",
	"ai_observation_base_canonical",
	"ai_observation_base_legal",
	"ai_observation_base_roster",
	"ai_observation_base_history",
	"ai_canonical_adapter_lookup",
	"ai_canonical_map_receipt",
	"ai_canonical_public_facilities",
	"ai_canonical_legal_actions",
	"ai_canonical_own_cards",
	"ai_canonical_adapt",
	"ai_witness_validation",
	"ai_witness_outer_sha256",
	"ai_witness_unexpected_scan",
	"ai_witness_canonical_forbidden_scan",
	"ai_witness_outer_forbidden_scan",
	"ai_witness_fingerprint",
	"ai_witness_store",
	"ai_witness_bind_total",
	"ai_witness_bind_sha256",
	"ai_witness_bind_store",
]

const V076_BOUNDARY_LEAF_PROFILE_STAGES := [
	"maintenance_expiry_total",
	"maintenance_expiry_clock",
	"maintenance_expiry_dbg_intent",
	"maintenance_expiry_dbg_apply",
	"maintenance_expiry_dbg_actor",
	"maintenance_expiry_finish_macro",
	"maintenance_finish_dbg_actor",
	"maintenance_auto_actor",
	"macro_boundary_owner_total",
	"macro_boundary_base_total",
	"macro_boundary_world_close",
	"macro_boundary_qualification",
	"macro_boundary_terminal_settlement",
	"macro_boundary_track_advance",
	"macro_boundary_track_observers",
	"macro_boundary_begin_batch",
	"begin_batch_owner_total",
	"begin_batch_owner_super",
	"begin_batch_base_total",
	"begin_batch_asset_create",
	"begin_batch_facility_preview",
	"begin_batch_stance_actor",
	"begin_batch_base_publication",
	"begin_batch_combat_start",
	"begin_batch_combat_publication",
	"track_stance_authority",
	"track_stance_publication",
	"batch_tail_asset_refresh",
	"batch_tail_asset_sync",
	"batch_tail_asset_observers",
	"batch_tail_track_commit",
	"batch_tail_solar_update",
	"solar_apply_previous_warehouse_read",
	"solar_apply_geometric_rows",
	"solar_apply_region_mapping",
	"solar_apply_facility_refresh",
	"solar_apply_slot_sync",
	"solar_apply_warehouse_compare",
	"solar_apply_authority_intent",
	"solar_apply_body_total",
	"solar_wrapper_validation",
	"solar_wrapper_batch_copy",
	"solar_wrapper_facility_extract",
	"solar_wrapper_facility_replace",
	"solar_wrapper_final_slot_sync",
	"batch_tail_base_publication",
]

func v076_consume_stage_performance_snapshot() -> Dictionary:
	var counters: Dictionary = {}
	for key in V076_LEGACY_AI_PROFILE_STAGES:
		counters[key] = (_combat_projection_performance[key] as Dictionary).duplicate(true)
	for key in V076_OBSERVATION_LEAF_PROFILE_STAGES:
		counters[key] = (_combat_projection_performance[key] as Dictionary).duplicate(true)
	for key in V076_BOUNDARY_LEAF_PROFILE_STAGES:
		counters[key] = (_combat_projection_performance[key] as Dictionary).duplicate(true)
	for key in ["consume_committed_tick_total", "consume_phase_submission", "consume_phase_resolving", "consume_phase_maintenance", "consume_phase_terminal_draining", "ai_legacy_queue_total"]:
		counters[key] = (_combat_projection_performance[key] as Dictionary).duplicate(true)
	for key in ["resolve_total", "resolve_exhausted_batch_boundary", "resolve_preflight", "resolve_public_transition", "resolve_proposal_decode", "resolve_checkpoint", "resolve_checkpoint_runtime_ledger", "resolve_checkpoint_combat_authority", "resolve_checkpoint_dbg_authority", "resolve_domain_effect", "resolve_asset_prepare", "resolve_asset_settlement", "resolve_public_receipt_privacy", "resolve_dbg_commit_and_lifecycle", "resolve_runtime_commit_sync", "resolve_presentation_receipts", "resolve_publish_or_boundary", "resolve_domain_commodity", "resolve_domain_monster", "resolve_domain_military", "resolve_domain_facility", "batch_boundary_combat_maintenance", "batch_boundary_asset_track", "batch_boundary_dbg_actor"]:
		counters[key] = (_combat_projection_performance[key] as Dictionary).duplicate(true)
	return {
		"schema": "V076ConsumeStagePerformanceV1", "writes_authority": false,
		"boundary_leaf_profile_enabled": _v076_boundary_leaf_profile_enabled,
		"timings_may_nest_do_not_sum": true,
		"slow_threshold_usec": V076_CONSUME_PROFILE_SLOW_USEC,
		"trace_capacity": V076_CONSUME_PROFILE_TRACE_CAPACITY,
		"slow_tick_omitted_count": _v076_consume_slow_tick_omitted_count,
		"ai_actor_omitted_count": _v076_consume_ai_actor_omitted_count,
		"primitive_counters": counters,
		"slow_tick_traces": _v076_consume_slow_tick_traces.duplicate(true),
		"ai_actor_traces": _v076_consume_ai_actor_traces.duplicate(true),
	}


var _combat_projection_performance: Dictionary = {
	"private_skill_ai_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_choose_inclusive": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_ai_source_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_ai_owner_request": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_private_facts": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_facts_card_options": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_facts_zone_query": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_facts_zone_transform": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_facts_asset_view": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_public_facts": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_parameter_validation": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_checkpoint": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_combat_request": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_facility_apply": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"facility_damage_integrity_pre": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"facility_damage_public_substate": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"facility_damage_bridge_capture": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"facility_damage_program_guard": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"facility_damage_intent_validation": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"facility_damage_bridge_apply": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"facility_damage_public_replace": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"facility_damage_integrity_post": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_rollback": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_state_sync_and_telemetry": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_skill_publication": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_facility_publication": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_local_publication": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_suffix": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"private_skill_request_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"maintenance_expiry_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"maintenance_expiry_clock": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"maintenance_expiry_dbg_intent": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"maintenance_expiry_dbg_apply": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"maintenance_expiry_dbg_actor": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"maintenance_expiry_finish_macro": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"maintenance_finish_dbg_actor": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"maintenance_auto_actor": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"macro_boundary_owner_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"macro_boundary_base_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"macro_boundary_world_close": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"macro_boundary_qualification": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"macro_boundary_terminal_settlement": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"macro_boundary_track_advance": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"macro_boundary_track_observers": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"macro_boundary_begin_batch": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_owner_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_owner_super": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_base_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_asset_create": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_facility_preview": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_stance_actor": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_base_publication": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_combat_start": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_batch_combat_publication": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"track_stance_authority": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"track_stance_publication": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_tail_asset_refresh": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_tail_asset_sync": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_tail_asset_observers": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_tail_track_commit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_tail_solar_update": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_apply_previous_warehouse_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_apply_geometric_rows": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_apply_region_mapping": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_apply_facility_refresh": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_apply_slot_sync": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_apply_warehouse_compare": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_apply_authority_intent": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_apply_body_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_wrapper_validation": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_wrapper_batch_copy": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_wrapper_facility_extract": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_wrapper_facility_replace": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"solar_wrapper_final_slot_sync": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_tail_base_publication": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"consume_committed_tick_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"consume_phase_submission": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"consume_phase_resolving": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"consume_phase_maintenance": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"consume_phase_terminal_draining": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_queue_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_private_skill": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_acquire": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_observation": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_observation_witness": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_observation_inherited": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_observation_combat_private": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_observation_combat_public": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_observation_candidates": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_observation_base_canonical": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_observation_base_legal": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_observation_base_roster": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_observation_base_history": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_canonical_adapter_lookup": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_canonical_map_receipt": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_canonical_public_facilities": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_canonical_legal_actions": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_canonical_own_cards": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_canonical_adapt": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_validation": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_outer_sha256": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_unexpected_scan": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_canonical_forbidden_scan": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_outer_forbidden_scan": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_fingerprint": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_store": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_bind_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_bind_sha256": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_witness_bind_store": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_legal_query": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_available": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_private_before": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_v075_track_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_super_authority": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_private_after": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_presentation": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_facts": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_policy": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_supply_proof_before": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_full_commit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_supply_proof_after": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_facts_track_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_facts_asset_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_plan_asset_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_plan_full_queue": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_plan_card_lookup": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_plan_reservation": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"diagnostic_owner_hand_and_escrow_projection": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"diagnostic_lock_bound_actions": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_affordable_hand_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_affordable_preview": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_affordable_cache_hit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_inherited_filters": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_combat_reserve": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_reserve_filters": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_scope_asset_hit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_scope_asset_native": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_scope_dbg_hit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_available_scope_dbg_native": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_v074_track_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_v073_track_read": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_source_identity": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_intent": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_port_binding": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_native_prepare": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_native_commit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_acquire_local_publication": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_preference": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_lock": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_queue_commit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"ai_legacy_public_receipt": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_tail_main_capture": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_tail_worker": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_exhausted_batch_boundary": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_preflight": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_public_transition": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_proposal_decode": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_checkpoint": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_checkpoint_runtime_ledger": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_checkpoint_combat_authority": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_checkpoint_dbg_authority": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_domain_effect": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_domain_commodity": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_domain_monster": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_domain_military": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_domain_facility": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_boundary_combat_maintenance": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_boundary_asset_track": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"batch_boundary_dbg_actor": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_asset_prepare": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_asset_settlement": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_public_receipt_privacy": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_dbg_commit_and_lifecycle": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_runtime_commit_sync": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_presentation_receipts": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"resolve_publish_or_boundary": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"local_state_emit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"local_state_emit_excluding_player_snapshot": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_public_history_scan_hash": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_cache_hit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_cache_miss": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_super": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"snapshot_before_map": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"snapshot_map_inputs": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"snapshot_map_adapt": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"snapshot_map_identity": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_post_super_before_combat": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_private_facts": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_projection_authority": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_projection_adapter": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"player_snapshot_copy_history_and_privacy_scan": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"canonical_player_projection": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"canonical_track_source": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"canonical_dbg_source": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"canonical_asset_source": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"canonical_batch_source": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"canonical_asset_batch_source": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"canonical_facility_source": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submission_asset_affordability": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
}


func _v076_boundary_profile_enabled() -> bool:
	return _v076_boundary_leaf_profile_enabled


func _record_v076_batch_boundary_performance(section: String, elapsed_usec: int) -> void:
	_record_combat_projection_performance(section, elapsed_usec)


func _record_combat_projection_performance(section: String, elapsed_usec: int) -> void:
	if _v076_boundary_leaf_profile_enabled and _v076_boundary_hand_spans != null:
		if section in ["diagnostic_owner_hand_and_escrow_projection", "diagnostic_lock_bound_actions"] or section.begins_with("ai_"):
			var trace: Array = _v076_boundary_hand_spans
			if trace.size() < 32768:
				trace.append([section, Time.get_ticks_usec(), elapsed_usec])
	var row := _combat_projection_performance[section] as Dictionary
	row["count"] = int(row["count"]) + 1
	row["total_usec"] = int(row["total_usec"]) + elapsed_usec
	row["last_usec"] = elapsed_usec
	row["max_usec"] = maxi(int(row["max_usec"]), elapsed_usec)


func combat_projection_performance_snapshot() -> Dictionary:
	var result: Dictionary = PrimitiveProfileMerge.collect(
		_combat_projection_performance, _dbg_by_player.values(),
		_ai_map_adapters.values(), V074AIMapAdapter.ADAPT_OPERATION_PERFORMANCE_KEYS, _track_core
	)
	result["manual_macro_boundary"] = manual_macro_boundary_metrics()
	return result

func _measure_v075_submission_asset_affordability_by_card(
	viewer_id: String,
	snapshot_dbg_facts: Variant = null
) -> Dictionary:
	var started_usec := Time.get_ticks_usec()
	var result := _v075_submission_asset_affordability_by_card(
		viewer_id,
		snapshot_dbg_facts
	)
	_record_combat_projection_performance("submission_asset_affordability", Time.get_ticks_usec() - started_usec)
	return result


func _emit_local_state() -> void:
	var snapshot_before_usec := int((_combat_projection_performance["player_snapshot"] as Dictionary)["total_usec"])
	var started_usec := Time.get_ticks_usec()
	_invalidate_v075_snapshot_caches()
	if _v076_projection_scope and not _projection_emit_coalesced:
		if _player_ids.has(_local_player_id):
			_capture_v076_local_projection()
	else:
		super._emit_local_state()
	var elapsed_usec := Time.get_ticks_usec() - started_usec
	var snapshot_elapsed_usec := int((_combat_projection_performance["player_snapshot"] as Dictionary)["total_usec"]) - snapshot_before_usec
	_record_combat_projection_performance("local_state_emit", elapsed_usec)
	_record_combat_projection_performance("local_state_emit_excluding_player_snapshot", maxi(0, elapsed_usec - snapshot_elapsed_usec))



func bind_v076_projection_publication_port(port: Node) -> Dictionary:
	if not is_instance_valid(port) or get_parent() != port \
			or port.get_script() == null \
			or port.get_script().resource_path != "res://scripts/v075_runtime/v075_application_flow.gd" \
			or (is_instance_valid(_v076_projection_port) and _v076_projection_port != port):
		return {"accepted": false, "reason_code": "projection_port_identity_invalid"}
	_v076_projection_port = port
	return {"accepted": true}


func begin_v076_projection_capture(port: Node, session_id: String) -> Dictionary:
	if port != _v076_projection_port or not is_instance_valid(port) \
			or session_id.is_empty() or _v076_projection_pending():
		return {"accepted": false, "reason_code": "projection_capture_boundary_invalid"}
	_v076_projection_scope = true
	_v076_projection_session = session_id
	_v076_projection_capture_failure = ""
	return {"accepted": true}


func end_v076_projection_capture(port: Node) -> Dictionary:
	if port != _v076_projection_port or not _v076_projection_scope:
		return {"accepted": false, "reason_code": "projection_capture_boundary_invalid"}
	if _projection_emit_pending and not _projection_emit_coalesced and not bool((_v076_manual_macro.call("hold_flush") as Dictionary).get("held", false)):
		_projection_emit_pending = false
		_v076_projection_flush_scheduled = false
		_emit_local_state()
	_v076_projection_scope = false
	return {
		"accepted": _v076_projection_capture_failure.is_empty(),
		"reason_code": _v076_projection_capture_failure,
		"pending_projection_count": _v076_projection_order.size(),
	}


func _v076_projection_pending() -> bool:
	return _v076_projection_scope or not _v076_projection_order.is_empty()


func _capture_v076_tail_card_context(snapshot: Dictionary, inputs: Dictionary) -> Dictionary:
	if not Thread.is_main_thread():
		return {}
	var definitions: Dictionary = {}
	var domains: Dictionary = {}
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for zone_name in ["committed_escrow", "hand"]:
		for card_variant in facts.get(zone_name, []) as Array:
			if not (card_variant is Dictionary):
				continue
			var card := card_variant as Dictionary
			var card_type := str(card.get("card_type", ""))
			domains[card_type] = CardDefinitionsV075.card_domain(card_type)
			var definition_id := str(card.get("definition_id", ""))
			definitions[definition_id] = CardDefinitionsV075.definition(definition_id)
	for queue_value in (inputs.get("queued_by_player", {}) as Dictionary).values():
		if not (queue_value is Array):
			continue
		for binding_variant in queue_value as Array:
			if not (binding_variant is Dictionary):
				continue
			var definition_id := str((binding_variant as Dictionary).get("card_definition_id", ""))
			definitions[definition_id] = CardDefinitionsV075.definition(definition_id)
	for entry_variant in (inputs.get("facility_state", {}) as Dictionary).get("authority_queue", []) as Array:
		if not (entry_variant is Dictionary):
			continue
		var action := (entry_variant as Dictionary).get("action", {}) as Dictionary
		var definition_id := str(action.get("source_card_definition_id", ""))
		definitions[definition_id] = CardDefinitionsV075.definition(definition_id)
	return {"definition_by_id": definitions, "domain_by_type": domains}


func _capture_v076_local_projection(reserved_sequence: int = 0) -> bool:
	if reserved_sequence > 0:
		var reserved_value: Variant = _v076_projection_records.get(reserved_sequence)
		if not _v076_projection_scope or not reserved_value is Dictionary \
				or not _v076_projection_order.has(reserved_sequence):
			return false
		var reserved: Dictionary = reserved_value as Dictionary
		if reserved.get("reserved_capture") != true \
				or reserved.get("session_id") != _v076_projection_session \
				or reserved.get("sequence") != reserved_sequence \
				or reserved.get("generation") != _v075_snapshot_generation \
				or reserved.get("viewer_id") != _local_player_id \
				or _v076_military_projection_continuation.get("phase") != "capturing" \
				or _v076_military_projection_continuation.get("reserved_sequence") != reserved_sequence:
			return false
	var started_usec := Time.get_ticks_usec()
	_v076_tail_capture_inputs = {
		"asset_context": ASSET_BATCH_CORE.capture_read_context(),
		"facility_context": PublicActionBatchCore.capture_read_context(),
	}
	_v076_tail_capture_active = true
	var snapshot := _combat_timed_player_snapshot_body(_local_player_id, true)
	_v076_tail_capture_active = false
	_v076_tail_capture_inputs["card_context"] = _capture_v076_tail_card_context(snapshot, _v076_tail_capture_inputs)
	var tail_inputs := FrozenNativeContext.detached_read_only(_v076_tail_capture_inputs)
	_v076_tail_capture_inputs = {}
	if tail_inputs.is_empty():
		_v076_projection_capture_failure = "projection_tail_capture_context_unsupported"
		return false
	_record_combat_projection_performance("player_snapshot", Time.get_ticks_usec() - started_usec)
	if snapshot.is_empty():
		_v076_projection_capture_failure = "projection_capture_snapshot_failed"
		return false
	var inputs := super._captured_player_map_inputs(snapshot, _local_player_id)
	var sequence: int = reserved_sequence
	if sequence <= 0:
		_v076_projection_sequence += 1
		sequence = _v076_projection_sequence
	_v076_projection_records[sequence] = {
		"session_id": _v076_projection_session,
		"sequence": sequence,
		"generation": _v075_snapshot_generation,
		"viewer_id": _local_player_id,
		"snapshot": snapshot.duplicate(true),
		"tail_inputs": tail_inputs,
		"cache_metadata": _v076_capture_cache_metadata.duplicate(true),
		"inputs": inputs.duplicate(true),
		"sun_direction": _current_sun_direction,
		"job": null,
		"input_witness": PackedByteArray(),
		"context_witness": PackedByteArray(),
		"sync_fallback": false,
	}
	if reserved_sequence == 0:
		_v076_projection_order.append(sequence)
	if reserved_sequence == 0 and bool((_v076_manual_macro.call("status") as Dictionary).get("active", false)):
		var bound: Dictionary = _v076_manual_macro.call("projection_capture",
			{"port": _v076_projection_port, "sequence": sequence, "record": _v076_projection_records[sequence]}) as Dictionary
		if not bool(bound.get("accepted", false)):
			_v076_projection_capture_failure = "manual_projection_capture_invalid"
			return false
	_record_combat_projection_performance("projection_tail_main_capture", Time.get_ticks_usec() - started_usec)
	if reserved_sequence == 0:
		map_projection_capture_ready.emit(sequence)
	return true


func prefetch_v076_captured_projection_job(port: Node) -> void:
	if port != _v076_projection_port or not is_instance_valid(port) \
			or _v076_projection_scope or _v076_projection_order.is_empty():
		return
	if _v076_projection_job_start_frame == Engine.get_process_frames() \
			or _v076_projection_job_count() >= V076_MAP_WORKER_MAX_IN_FLIGHT:
		return
	for index in range(mini(V076_MAP_WORKER_MAX_IN_FLIGHT, _v076_projection_order.size())):
		var sequence: int = _v076_projection_order[index]
		if not _v076_projection_records.has(sequence):
			return
		var record: Dictionary = _v076_projection_records[sequence] as Dictionary
		if bool((_v076_manual_macro.call("projection_owned",
				{"port": port, "sequence": sequence, "record": record}) as Dictionary).get("owned", false)):
			continue # Cached native producer is touched only at its publication head.
		if record.get("reserved_capture") == true:
			return # Keep the reserved FIFO head; no worker may read its missing inputs.
		if record.get("job") != null or bool(record.get("sync_fallback", false)):
			continue
		_begin_v076_captured_projection_job(sequence, record)
		return


func _v076_projection_job_count() -> int:
	var count := 0
	for record_variant in _v076_projection_records.values():
		var record: Dictionary = record_variant as Dictionary
		if record.get("job") != null and not bool(record.get("sync_fallback", false)):
			count += 1
	return count


func _begin_v076_captured_projection_job(sequence: int, record: Dictionary) -> bool:
	if bool((_v076_manual_macro.call("projection_owned",
			{"port": _v076_projection_port, "sequence": sequence, "record": record}) as Dictionary).get("owned", false)):
		return false
	if record.get("reserved_capture") == true:
		return false # Filled only by the same authorized continuation, never by a worker.
	if _v076_projection_scope or not _v076_projection_records.has(sequence) \
			or not is_same(record, _v076_projection_records[sequence]) \
			or record.get("job") != null or bool(record.get("sync_fallback", false)) \
			or _v076_projection_job_start_frame == Engine.get_process_frames() \
			or _v076_projection_job_count() >= V076_MAP_WORKER_MAX_IN_FLIGHT:
		return false
	var index: int = _v076_projection_order.find(sequence)
	if index < 0 or index >= V076_MAP_WORKER_MAX_IN_FLIGHT:
		return false
	_v076_projection_job_start_frame = Engine.get_process_frames()
	var job: RefCounted = MapProjectionWorkerJob.new()
	record["job"] = job
	var initial_inputs: Dictionary = record["inputs"] as Dictionary
	var admitted: Dictionary = job.call(
		"begin", record["session_id"], sequence, record["generation"],
		record["viewer_id"], initial_inputs["map_receipt"],
		initial_inputs["public_facilities"], initial_inputs["legal_actions"], record["snapshot"], record["tail_inputs"],
		_player_map_adapters.get(record["viewer_id"]) as RefCounted
	) as Dictionary
	if str(admitted.get("status", "")) == "pending":
		record["input_witness"] = job.call("admitted_input_witness") as PackedByteArray
		record["context_witness"] = job.call("current_context_witness") as PackedByteArray
	else:
		record["sync_fallback"] = true
	return true


func poll_v076_captured_projection(port: Node, sequence: int) -> Dictionary:
	if port != _v076_projection_port or not is_instance_valid(port) \
			or _v076_projection_scope or _v076_projection_order.is_empty() \
			or sequence != _v076_projection_order[0] \
			or not _v076_projection_records.has(sequence):
		return {"status": "failed", "reason_code": "projection_lease_not_current"}
	var record: Dictionary = _v076_projection_records[sequence] as Dictionary
	if record.get("reserved_capture") == true:
		return {"status": "pending"} # Do not pop or publish the incomplete original position.
	if bool((_v076_manual_macro.call("projection_owned",
			{"port": port, "sequence": sequence, "record": record}) as Dictionary).get("owned", false)):
		return _publish_v076_manual_captured_projection(sequence, record)
	var job: RefCounted = record.get("job") as RefCounted
	if job == null and not bool(record.get("sync_fallback", false)):
		_begin_v076_captured_projection_job(sequence, record)
		job = record.get("job") as RefCounted
		if job == null or not bool(record.get("sync_fallback", false)):
			return {"status": "pending"}
	if not bool(record.get("sync_fallback", false)):
		if not bool(job.call("is_completed")):
			return {"status": "pending"}
		if (job.call("admitted_input_witness") as PackedByteArray) != record["input_witness"] \
				or (job.call("current_context_witness") as PackedByteArray) != record["context_witness"]:
			job.call("close_for_shutdown")
			record["sync_fallback"] = true
		else:
			var finished := job.call(
				"finish", record["session_id"], sequence,
				record["generation"], record["viewer_id"]
			) as Dictionary
			if str(finished.get("status", "")) == "ready":
				var finished_adapter: RefCounted = job.call("take_finished_adapter") as RefCounted
				if finished_adapter != null:
					return _publish_v076_captured_projection(
						sequence, record, finished_adapter,
						finished.get("projection", {}) as Dictionary,
						finished.get("read_model_identity", {}) as Dictionary,
						false, finished.get("completed_snapshot", {}) as Dictionary, int(finished.get("worker_tail_usec", -1))
					)
			record["sync_fallback"] = true
	var completed_snapshot: Dictionary = {}
	if not (record.get("tail_inputs", {}) as Dictionary).is_empty():
		var tail := SnapshotTail.complete(record["snapshot"], record["tail_inputs"])
		if tail.is_empty():
			return {"status": "failed", "reason_code": "projection_original_tail_fallback_failed"}
		completed_snapshot = tail["snapshot"]
	var inputs: Dictionary = record["inputs"] as Dictionary
	var adapter: RefCounted = PlayerMapAdapter.new()
	var projection := adapter.call(
		"adapt", record["viewer_id"], inputs["map_receipt"],
		inputs["public_facilities"], inputs["legal_actions"]
	) as Dictionary
	if projection.is_empty():
		return {"status": "failed", "reason_code": "projection_original_fallback_failed"}
	return _publish_v076_captured_projection(
		sequence, record, adapter, projection,
		adapter.call("read_model_identity") as Dictionary, true, completed_snapshot
	)


func _publish_v076_manual_captured_projection(sequence: int, record: Dictionary) -> Dictionary:
	var permitted: Dictionary = _v076_manual_macro.call("projection_prepare",
		{"port": _v076_projection_port, "sequence": sequence, "record": record}) as Dictionary
	if not bool(permitted.get("accepted", false)):
		return {"status": "failed", "reason_code": "manual_projection_head_witness_invalid"}
	var completed_snapshot: Dictionary = {}
	if not (record.get("tail_inputs", {}) as Dictionary).is_empty():
		var tail := SnapshotTail.complete(record["snapshot"], record["tail_inputs"])
		if tail.is_empty():
			return {"status": "failed", "reason_code": "manual_projection_native_tail_failed"}
		completed_snapshot = tail["snapshot"]
	# Only this actual FIFO head touches the original native cached producer.
	# Its own adapt/memo code owns generation; no counter copying or restoration.
	var inputs: Dictionary = record["inputs"] as Dictionary
	var adapter: RefCounted = super._player_map_adapter(str(record["viewer_id"]))
	var projection: Dictionary = adapter.call("adapt", record["viewer_id"],
		inputs["map_receipt"], inputs["public_facilities"], inputs["legal_actions"]) as Dictionary
	var identity: Dictionary = adapter.call("read_model_identity") as Dictionary
	if projection.is_empty() or str(identity.get("adapter_instance_id", "")) != str(adapter.get_instance_id()) \
			or identity.get("viewer_id") != record["viewer_id"]:
		return {"status": "failed", "reason_code": "manual_projection_native_producer_invalid"}
	return _publish_v076_captured_projection(sequence, record, adapter,
		projection, identity, true, completed_snapshot)


func _publish_v076_captured_projection(
	sequence: int, record: Dictionary, adapter: RefCounted,
	projection: Dictionary, identity: Dictionary, used_fallback: bool, completed_snapshot: Dictionary = {}, worker_tail_usec: int = -1
) -> Dictionary:
	if _v076_projection_order.is_empty() or sequence != _v076_projection_order[0] \
			or not _v076_projection_records.has(sequence) \
			or not is_same(record, _v076_projection_records[sequence]):
		return {"status": "failed", "reason_code": "projection_registration_not_actual"}
	if record.get("reserved_capture") == true:
		return {"status": "failed", "reason_code": "projection_reserved_capture_not_complete"}
	if projection.is_empty() or adapter.get_script() != PlayerMapAdapter \
			or identity != (adapter.call("read_model_identity") as Dictionary):
		return {"status": "failed", "reason_code": "projection_actual_producer_invalid"}
	if not used_fallback and (
		str(identity.get("adapter_instance_id", "")) != str(adapter.get_instance_id())
		or str(identity.get("viewer_id", "")) != str(record["viewer_id"])
	):
		return {"status": "failed", "reason_code": "projection_worker_identity_invalid"}
	var snapshot: Dictionary
	if not (record.get("tail_inputs", {}) as Dictionary).is_empty():
		if completed_snapshot.is_empty() or completed_snapshot.get("viewer_id") != record["viewer_id"] \
				or completed_snapshot.get("phase") != (record["snapshot"] as Dictionary).get("phase") \
				or completed_snapshot.get("match_id") != (record["snapshot"] as Dictionary).get("match_id") \
				or completed_snapshot.get("batch_number") != (record["snapshot"] as Dictionary).get("batch_number"):
			return {"status": "failed", "reason_code": "projection_tail_event_identity_invalid"}
		snapshot = completed_snapshot.duplicate(true)
		_canonical_player_projection_count += 1
		if worker_tail_usec >= 0:
			_record_combat_projection_performance("projection_tail_worker", worker_tail_usec)
	else:
		snapshot = (record["snapshot"] as Dictionary).duplicate(true)
	snapshot["map_player_projection"] = projection
	snapshot["map_player_read_model_identity"] = identity
	_player_map_adapters[record["viewer_id"]] = adapter
	_v076_last_published_projection = snapshot.duplicate(true)
	_v076_last_published_sun = record["sun_direction"]
	var cache: Dictionary = (record["cache_metadata"] as Dictionary).duplicate(true)
	cache["snapshot"] = snapshot
	_v075_player_snapshot_cache_by_viewer[record["viewer_id"]] = cache
	_v076_projection_order.pop_front()
	_v076_projection_records.erase(sequence)
	return {
		"status": "ready", "sequence": sequence,
		"snapshot": snapshot.duplicate(true), "used_synchronous_fallback": used_fallback,
	}


func v076_published_planet_payload(port: Node, selected_card_id: String, selected_region_id: String) -> Dictionary:
	if port != _v076_projection_port or _v076_last_published_projection.is_empty():
		return {}
	var snapshot := _v076_last_published_projection.duplicate(true)
	snapshot["sun_direction"] = _v076_last_published_sun
	snapshot["solar_threshold"] = float(_map_genesis_receipt.get("solar_threshold", 0.0))
	return _planet_presentation_adapter.call(
		"build_map_view_payload", _map_genesis_receipt, snapshot,
		selected_card_id, selected_region_id
	) as Dictionary


func close_v076_projection_publication(port: Node) -> void:
	if port != _v076_projection_port:
		return
	_v076_military_projection_continuation = {}
	for record_variant in _v076_projection_records.values():
		var job: RefCounted = (record_variant as Dictionary).get("job") as RefCounted
		if job != null:
			job.call("close_for_shutdown")
	_v076_projection_scope = false
	_v076_projection_records = {}
	_v076_projection_order = []
	_v076_projection_session = ""


func _exit_tree() -> void:
	close_v076_manual_macro_boundary_for_shutdown(_v076_projection_port)
	close_v076_monster_production_result_plan_for_shutdown(_v076_projection_port)
	close_v076_military_facility_damage_plan_for_shutdown()
	# Child exit must join its own jobs even if parent teardown order changes.
	# No parent Owner defines _exit_tree; all existing Flow exit logic remains.
	close_v076_projection_publication(_v076_projection_port)


func v075_track_acquisition_policy_snapshot() -> Dictionary:
	var registry_contract := CardDefinitionsV075.registry_contract()
	return {
		"schema": "V075TrackAcquisitionPolicyDebugV1",
		"ruleset_id": V075_RULESET_ID,
		"policy_id": V075_TRACK_ACQUISITION_POLICY_ID,
		"typed_ai_hook": (
			"V075CombatAIAdapter.choose_track_acquisition"
		),
		"owner_private_input_fields": [
			"own_segment_items",
			"available_unreserved_assets",
		],
		"local_visible_capacity": V075_CARD_CAPACITY,
		"facility_economy_dominant": true,
		"combat_acquisition_period": V075_COMBAT_ACQUISITION_PERIOD,
		"combat_acquisition_max_per_period": (
			V075_COMBAT_ACQUISITION_MAX_PER_PERIOD
		),
		"initial_facility_acquisitions_before_combat": (
			V075_INITIAL_FACILITY_ACQUISITIONS_BEFORE_COMBAT
		),
		"facility_acquisitions_between_combat": (
			V075_FACILITY_ACQUISITIONS_BETWEEN_COMBAT
		),
		"normal_subtype_weights_basis_points": (
			registry_contract.get(
				"normal_subtype_weights_basis_points",
				{}
			) as Dictionary
		).duplicate(true),
		"outer_normal_card_ratio_basis_points": int(
			registry_contract.get(
				"outer_normal_card_ratio_basis_points",
				0
			)
		),
		"outer_commodity_card_ratio_basis_points": int(
			registry_contract.get(
				"outer_commodity_card_ratio_basis_points",
				0
			)
		),
		"track_refill_mode_id": V075_TRACK_REFILL_MODE_ID,
		"track_slow_sushi_motion": V075_TRACK_SLOW_SUSHI_MOTION,
		"track_immediate_refill_on_acquisition": (
			V075_TRACK_IMMEDIATE_REFILL_ON_ACQUISITION
		),
		"hook_count": _v075_acquisition_hook_count,
		"opportunity_count": _v075_counter_total(
			_v075_acquisition_opportunities
		),
		"facility_acquisition_count": _v075_counter_total(
			_v075_acquisition_facility_count
		),
		"monster_acquisition_count": _v075_counter_total(
			_v075_acquisition_monster_count
		),
		"military_acquisition_count": _v075_counter_total(
			_v075_acquisition_military_count
		),
		"combat_acquisition_count": (
			_v075_counter_total(_v075_acquisition_monster_count)
			+ _v075_counter_total(_v075_acquisition_military_count)
		),
		"deferred_combat_opportunity_count": _v075_counter_total(
			_v075_acquisition_deferred_count
		),
		"rejection_count": _v075_acquisition_rejection_count,
		"no_mutation_violation_count": (
			_v075_acquisition_no_mutation_violation_count
		),
		"track_direct_write_count": 0,
		"card_injection_count": 0,
		"asset_injection_count": 0,
		"target_injection_count": 0,
		"immediate_authoritative_refill_count": 0,
		"supply_cursor_delta_on_acquisition": 0,
		"supply_instance_sequence_delta_on_acquisition": 0,
		"supply_rng_draw_delta_on_acquisition": 0,
	}


func _v075_counter_total(counter: Dictionary) -> int:
	var total := 0
	for value_variant in counter.values():
		total += int(value_variant)
	return total


func _reset_runtime() -> void:
	# Flow must finish or explicitly teardown the prior pending boundary.
	assert(_v076_damage_plan_job == null)
	# Production reset is gated by Flow until the prior FIFO is fully drained.
	# Exit teardown closes jobs first; no live Thread can be dropped here.
	assert(not _v076_projection_pending())
	_v076_last_published_projection = {}
	_v076_last_published_sun = Vector3.ZERO
	_v076_projection_capture_failure = ""
	_v076_commodity_policy = "legacy_facility_proxy"
	_v076_commodity_session = ""
	_v076_commodity_core = null
	_v076_commodity_bridge = null
	_v076_commodity_facade = null
	_v076_commodity_facts_revision = 0
	_v076_commodity_world_tick = 0
	_v076_commodity_facts_dirty = false
	_v076_commodity_reservations = {}
	_v076_commodity_gdp_cache = {}
	_v076_chapter_start_contract = {}
	_v076_world_time_enabled = false
	_v076_time_kernel = null
	_v076_last_committed_tick = 0
	var reset_new_game_observers := (
		_new_game_transaction_stage == "idle"
	)
	super._reset_runtime()
	_planet_presentation_adapter = RegionIntegrityPlanetAdapter.new()
	_combat_initialized = false
	_combat_autonomy_completed_batch_id = ""
	_combat_public_receipt_count = 0
	_combat_facility_damage_receipt_count = 0
	_combat_facility_damage_fizzle_count = 0
	_combat_private_skill_request_count = 0
	_private_skill_submission_entry_count = 0
	_combat_monster_purchase_count = 0
	_combat_military_purchase_count = 0
	_combat_first_monster_purchase_batch = -1
	_combat_first_military_purchase_batch = -1
	_combat_ai_private_skill_count = 0
	_combat_ai_military_region_count = 0
	_combat_ai_military_monster_count = 0
	_combat_ai_invalid_target_count = 0
	_processed_facility_damage_intents = {}
	_facility_effect_commit_witness = {}
	_facility_effect_attempt_count = 0
	_facility_effect_replay_count = 0
	_facility_effect_duplicate_commit_count = 0
	_facility_effect_identity_collision_count = 0
	_facility_effect_orphan_replay_count = 0
	_facility_damage_bridge_state = {}
	if reset_new_game_observers:
		_reset_new_game_observers()
	_combat_public_history = []
	_combat_request_sequence = 0
	_presentation_identity_rejection_count = 0
	_v075_acquisition_opportunities = {}
	_v075_acquisition_facility_count = {}
	_v075_acquisition_monster_count = {}
	_v075_acquisition_military_count = {}
	_v075_acquisition_deferred_count = {}
	_v075_acquisition_last_domain = {}
	_v075_acquisition_facility_since_combat = {}
	_v075_acquisition_last_combat_opportunity = {}
	_v075_acquisition_hook_count = 0
	_v075_acquisition_rejection_count = 0
	_v075_acquisition_no_mutation_violation_count = 0
	_v075_submission_rollback_count = 0
	_v075_public_card_identity_rejection_count = 0
	_v075_public_facility_slots_cache = []
	_v075_ai_public_action_by_actor = {}
	_v075_ai_observation_count_by_actor = {}
	_v075_ai_observation_witness_by_actor = {}
	_v075_ai_observation_witness_sequence = 0
	_v075_ai_public_action_sequence = 0
	# A deferred projection flush belongs to the current runtime generation;
	# clear its scheduling guard whenever a new game/reset starts so a timer
	# from the previous generation cannot suppress the first new handoff.
	_v076_projection_flush_scheduled = false
	_v076_macro_projection_flush_tick = 0
	_v076_last_track_advance_msec = -1
	_v076_last_track_advance_sequence = -1
	_v076_track_presentation_receipt_count = 0
	_v076_last_track_presentation_receipt_id = ""
	_v076_production_asset_reservations = {}
	_v076_last_asset_consequence_witness = {}
	_v076_production_military_submission_by_uid = {}
	_v076_military_consequence_fingerprint_by_id = {}
	_v076_asset_consequence_projection_count = 0
	_v076_asset_consequence_projection_failure_count = 0
	_v076_asset_consequence_duplicate_suppression_count = 0
	_v076_military_consequence_presentation_count = 0
	_v076_military_consequence_duplicate_count = 0
	_v076_military_consequence_collision_count = 0
	_v076_monster_production_receipt_fingerprint_by_id = {}
	_v076_monster_production_commit_count = 0
	_v076_monster_production_duplicate_count = 0
	_v076_monster_production_collision_count = 0
	_v076_deck_lifecycle_receipt_count = 0
	_v076_deck_lifecycle_receipt_ids = {}
	_v076_deck_lifecycle_duplicate_count = 0
	_v076_deck_lifecycle_collision_count = 0
	_v076_deck_lifecycle_lineage_failure_count = 0
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()


func _begin_batch() -> void:
	if bool((_v076_manual_macro.call("intercept_begin") as Dictionary).get("suppress", false)):
		return
	# Only the owned, executing original macro call may defer its own next batch.
	# A caller provides no record, target, certificate or alternate action.
	if bool((_v076_batch_maintenance.call("defer_macro_begin") as Dictionary).get("deferred", false)):
		return
	var begin_started_usec := _v076_boundary_profile_start()
	_v076_begin_batch_owner_prepare()
	var base_started_usec := _v076_boundary_profile_start()
	super._begin_batch()
	_record_v076_boundary_profile("begin_batch_owner_super", base_started_usec)
	if not _v076_begin_batch_owner_finish():
		_record_v076_boundary_profile("begin_batch_owner_total", begin_started_usec)
		return
	_record_v076_boundary_profile("begin_batch_owner_total", begin_started_usec)


func _v076_begin_batch_owner_prepare() -> void:
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	_v075_ai_public_action_by_actor = {}
	_v075_ai_observation_count_by_actor = {}
	# Session-level observation witnesses deliberately survive batch rollover.
	_v075_ai_public_action_sequence = 0


func _v076_begin_batch_owner_finish() -> bool:
	if _combat_initialized and _phase != "failed":
		var combat_started_usec := _v076_boundary_profile_start()
		var result := _begin_combat_batch()
		_record_v076_boundary_profile("begin_batch_combat_start", combat_started_usec)
		if not bool(result.get("accepted", false)):
			_fail("combat_batch_start_failed", result)
			return false
		var emit_started_usec := _v076_boundary_profile_start()
		_emit_local_state()
		_record_v076_boundary_profile("begin_batch_combat_publication", emit_started_usec)
	return true


func _clear_v075_submission_caches() -> void:
	_v075_submission_legal_actions_cache = {}
	_v075_submission_card_cache = {}
	_v075_ai_submission_asset_preview_cache = {}


func _v075_track_projection(actor_id: String) -> Dictionary:
	if _phase == "submission" and _v075_track_projection_cache.has(actor_id):
		return (
			_v075_track_projection_cache.get(actor_id, {}) as Dictionary
		).duplicate(true)
	if _track_core == null:
		return {}
	var projection := _track_core.call(
		"player_projection_v1",
		actor_id
	) as Dictionary
	if _phase == "submission" and not projection.is_empty():
		_v075_track_projection_cache[actor_id] = projection.duplicate(true)
	return projection


func _clear_v075_track_projection_cache() -> void:
	_v075_track_projection_cache = {}


func set_track_stance(
	actor_id: String,
	increase_color: String,
	decrease_color: String,
	application_intent_id: String = ""
) -> Dictionary:
	var result := super.set_track_stance(
		actor_id,
		increase_color,
		decrease_color,
		application_intent_id
	)
	if bool(result.get("accepted", false)):
		_clear_v075_track_projection_cache()
	return result


func _v076_batch_has_pending_private_direct_action_assets() -> bool:
	for player_variant in (_asset_state.get("players", {}) as Dictionary).values():
		var player := player_variant as Dictionary
		for reservation_id_variant in (player.get("reservations", {}) as Dictionary).keys():
			if ASSET_BATCH_CORE._is_private_direct_action_reservation_id(str(reservation_id_variant)):
				return true
	return false


func _complete_batch_resolution() -> void:
	# Long-running private military work settles through existing Kernel ticks.
	# Keep the original monster safe boundary inside combat maintenance: its
	# reservation must be settled there, not waited on before that path runs.
	if _phase != "resolving" or str(_facility_state.get("status", "")) != "resolved":
		return
	if _v076_batch_has_pending_private_direct_action_assets():
		# Public resolution is exhausted. Its existing world-clock phase must
		# close so the native private mission can reach withdrawal. Keep Owner
		# resolving and all batch refresh boundaries blocked until settlement.
		if _v076_world_time_enabled and not _v076_clock_phase().is_empty():
			if not _v076_close_phase("resolved"):
				return
		return
	# A previous committed native move must finish on its original route before
	# this batch plans another move. Query only native motion/terminal receipts;
	# the bound-skill safe boundary remains inside _resolve_combat_maintenance.
	if _v076_world_time_enabled and _combat_initialized \
			and _combat_autonomy_completed_batch_id != _batch_id() \
			and is_instance_valid(_v076_monster_production_adapter) \
			and _v076_monster_production_adapter.has_method("monster_terminal_drain_snapshot"):
		var prior_motion_value: Variant = _v076_monster_production_adapter.call("monster_terminal_drain_snapshot")
		if not (prior_motion_value is Dictionary):
			_fail("v076_prior_monster_motion_observation_invalid", {})
			return
		var prior_motion := prior_motion_value as Dictionary
		if typeof(prior_motion.get("valid")) != TYPE_BOOL or not bool(prior_motion["valid"]) \
				or typeof(prior_motion.get("drained")) != TYPE_BOOL:
			_fail("v076_prior_monster_motion_observation_invalid", prior_motion)
			return
		if not bool(prior_motion["drained"]):
			# Resolution is exhausted. Closing its existing clock phase lets the
			# original Kernel commands finish; Owner remains resolving until the
			# normal Flow prefix has consumed every terminal receipt exactly once.
			if not _v076_clock_phase().is_empty() and not _v076_close_phase("resolved"):
				return
			return
	if _v076_batch_completion_armed and can_v076_pend_batch_maintenance_tick():
		var begun: Dictionary = _v076_batch_maintenance.call("begin") as Dictionary
		if not bool(begun.get("fallback_required", false)):
			if not bool(begun.get("accepted", false)) and _phase != "failed":
				_fail("combat_maintenance_failed", begun)
			return # This same Tick is either owned by the helper or failed closed.
	var local_before := (
		_dbg_projection(_local_player_id).get("facts", {}) as Dictionary
	).duplicate(true)
	if _combat_initialized and _combat_autonomy_completed_batch_id != _batch_id():
		var boundary_combat_started_usec := Time.get_ticks_usec()
		var completed := _resolve_combat_maintenance()
		_record_combat_projection_performance("batch_boundary_combat_maintenance", Time.get_ticks_usec() - boundary_combat_started_usec)
		if not bool(completed.get("accepted", false)):
			_fail("combat_maintenance_failed", completed)
			return
		_combat_autonomy_completed_batch_id = _batch_id()
	_v076_finish_batch_resolution_after_combat(local_before)


func _v076_finish_batch_resolution_after_combat(local_before: Dictionary) -> void:
	var tail_context := _v076_complete_batch_tail_begin(local_before)
	if not bool(tail_context.get("accepted", false)):
		return
	super._complete_batch_resolution()
	if _v076_commodity_enabled() and _phase == "maintenance":
		for commodity_owner in _player_ids:
			if not _v076_complete_batch_commodity_actor(commodity_owner):
				break
		_v076_commodity_gdp_cache = {}
	_v076_complete_batch_tail_finish(tail_context)


func _v076_complete_batch_tail_begin(local_before: Dictionary) -> Dictionary:
	if bool((_v076_batch_maintenance.call("status") as Dictionary).get("active", false)):
		var owned_before: Dictionary = _v076_batch_maintenance.call("take_before") as Dictionary
		if not bool(owned_before.get("accepted", false)):
			_fail("batch_maintenance_tail_not_owned", {})
			return {"accepted": false}
		local_before = owned_before.get("local_before", {}) as Dictionary
	var was_coalesced := _projection_emit_coalesced
	if _v076_world_time_enabled:
		_projection_emit_coalesced = true
	return {"accepted": true, "was_coalesced": was_coalesced, "local_before": local_before}


func _v076_complete_batch_commodity_actor(commodity_owner: String) -> bool:
	var released := _v076_commodity_core.call("complete_batch", _v076_commodity_session, _batch_id(), commodity_owner, true, 0) as Dictionary
	if not bool(released.get("accepted", false)):
		_fail("commodity_gdp_batch_boundary_failed", released)
		return false
	return true


func _v076_complete_batch_tail_finish(tail_context: Dictionary) -> void:
	var was_coalesced := bool(tail_context.get("was_coalesced", false))
	var local_before := tail_context.get("local_before", {}) as Dictionary
	if _v076_world_time_enabled and _phase == "maintenance":
		# A pending private mission may have already closed the exhausted
		# resolving world phase. Normal no-mission completion keeps its order.
		if (not _v076_clock_phase().is_empty() and not _v076_close_phase("resolved")) \
				or not _v076_enter_phase("maintenance"):
			_projection_emit_coalesced = was_coalesced
			return
	_projection_emit_coalesced = was_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced:
		_projection_emit_pending = false
		_emit_local_state()
	if _phase == "failed":
		return
	var local_after := (
		_dbg_projection(_local_player_id).get("facts", {}) as Dictionary
	).duplicate(true)
	var dbg := _dbg_by_player.get(_local_player_id) as RefCounted
	if dbg == null or not dbg.has_method("core_authority_snapshot"):
		return
	var request_id := "intent.dbg.complete.%s.%d" % [
		_local_player_id,
		_batch_number,
	]
	var source_receipt: Dictionary
	if Thread.is_main_thread() and dbg.get_script() == DBG_CORE 			and dbg.has_method("authoritative_private_receipt_v1"):
		source_receipt = dbg.call("authoritative_private_receipt_v1", _local_player_id, request_id) as Dictionary
	else:
		# Derived, unknown and off-main-thread callers retain the whole original API.
		var authority := dbg.call("core_authority_snapshot") as Dictionary
		var state := authority.get("state", {}) as Dictionary
		source_receipt = (
			(state.get("receipt_journal", {}) as Dictionary).get(
				request_id,
				{}
			) as Dictionary
		).duplicate(true)
	if not bool(source_receipt.get("success", false)):
		return
	if int(source_receipt.get("reshuffle_count", 0)) > 0:
		_v076_emit_deck_lifecycle_receipt(
			_v076_build_deck_lifecycle_receipt(
				"DECK_SHUFFLE",
				source_receipt,
				{
					"source_zone": "discard",
					"target_zone": "draw_pile",
					"discard_count_before": int(local_before.get(
						"discard_count", 0
					)),
					"draw_pile_count_before": int(local_before.get(
						"draw_pile_count", 0
					)),
					"before_zone_counts": _v076_card_zone_counts(local_before),
					"after_zone_counts": _v076_card_zone_counts(local_after),
				}
			)
		)
	var refill_count := int(source_receipt.get("refill_count", 0))
	if refill_count > 0:
		var before_ids: Dictionary = {}
		for card_variant in local_before.get("hand", []) as Array:
			if card_variant is Dictionary:
				before_ids[str((card_variant as Dictionary).get(
					"instance_id", ""
				))] = true
		var drawn_cards: Array[Dictionary] = []
		for card_variant in local_after.get("hand", []) as Array:
			if not (card_variant is Dictionary):
				continue
			var card := card_variant as Dictionary
			var instance_id := str(card.get("instance_id", ""))
			if not instance_id.is_empty() and not before_ids.has(instance_id):
				drawn_cards.append(_v076_card_lifecycle_projection(card))
		_v076_emit_deck_lifecycle_receipt(
			_v076_build_deck_lifecycle_receipt(
				"CARD_DRAW",
				source_receipt,
				{
					"source_zone": "draw_pile",
					"target_zone": "hand",
					"drawn_card_projections": drawn_cards,
					"drawn_card_count": refill_count,
					"projection_card_count": drawn_cards.size(),
					"before_zone_counts": _v076_card_zone_counts(local_before),
					"after_zone_counts": _v076_card_zone_counts(local_after),
				}
			)
		)


func _v076_build_deck_lifecycle_receipt(
	event_kind: String,
	source_receipt: Dictionary,
	additional: Dictionary = {}
) -> Dictionary:
	var source_receipt_id := str(source_receipt.get(
		"receipt_id",
		source_receipt.get("request_id", "")
	)).strip_edges()
	var source_fingerprint := str(source_receipt.get(
		"receipt_fingerprint",
		""
	)).strip_edges()
	var source_authority_sequence := int(source_receipt.get(
		"result_revision",
		source_receipt.get("revision_after", -1)
	))
	var receipt_kind := {
		"CARD_ACQUIRE": "card_intake_receipt",
		"DECK_SHUFFLE": "deck_shuffle_receipt",
		"CARD_DRAW": "card_draw_receipt",
		"CARD_DISCARD": "card_discard_receipt",
	}.get(event_kind, "") as String
	if (
		source_receipt_id.is_empty()
		or not PresentationReceiptIdentity.valid_sha256(source_fingerprint)
		or source_authority_sequence < 0
		or receipt_kind.is_empty()
	):
		_v076_deck_lifecycle_lineage_failure_count += 1
		return {}
	var presentation_ordinal := 1 if event_kind == "CARD_DRAW" else 0
	var presentation_identity := PresentationReceiptIdentity.canonical_sha256({
		"domain": "v076.owner_private.card_lifecycle.presentation.v1",
		"source_receipt_id": source_receipt_id,
		"source_authority_sequence": source_authority_sequence,
		"event_kind": event_kind,
		"presentation_ordinal": presentation_ordinal,
		"owner_player_id": _local_player_id,
		"match_id": _match_id,
	})
	var presentation_receipt_id := (
		"presentation.card_lifecycle.%s" % presentation_identity
	)
	var receipt := {
		"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1",
		"schema_version": 1,
		"accepted": true,
		"receipt_scope": "owner_private",
		"privacy_class": "CURRENT_PLAYER",
		"current_player_authorized": true,
		"event_kind": event_kind,
		"cue_id": event_kind,
		"receipt_kind": receipt_kind,
		"presentation_receipt_id": presentation_receipt_id,
		"receipt_id": presentation_receipt_id,
		"owner_player_id": _local_player_id,
		"ruleset_id": V075_RULESET_ID,
		"batch_id": _batch_id(),
		"source_receipt_id": source_receipt_id,
		"source_receipt_fingerprint": source_fingerprint,
		"source_authority_sequence": source_authority_sequence,
		"presentation_ordinal": presentation_ordinal,
		"source_authority_receipt_id": str(source_receipt.get(
			"request_id", source_receipt_id
		)),
		"source_authority_receipt_fingerprint": source_fingerprint,
		"source_revision_before": int(source_receipt.get(
			"revision_before", -1
		)),
		"source_revision_after": int(source_receipt.get(
			"revision_after", -1
		)),
		"draw_pile_count": int(source_receipt.get("draw_pile_count", 0)),
		"discard_count": int(source_receipt.get("discard_count", 0)),
		"hand_count": int(source_receipt.get("hand_count", 0)),
		"reshuffle_count": int(source_receipt.get("reshuffle_count", 0)),
		"refill_count": int(source_receipt.get("refill_count", 0)),
		"authority_sequence_delta": 0,
		"presentation_rng_draw_delta": 0,
		"presentation_deck_order_mutation_count": 0,
		"presentation_card_zone_mutation_count": 0,
	}
	for key_variant in additional.keys():
		receipt[key_variant] = additional.get(key_variant)
	receipt["receipt_fingerprint"] = (
		PresentationReceiptIdentity.canonical_sha256(receipt)
	)
	return receipt


func _v076_emit_deck_lifecycle_receipt(receipt: Dictionary) -> void:
	var receipt_id := str(receipt.get("receipt_id", ""))
	var fingerprint := str(receipt.get("receipt_fingerprint", ""))
	if (
		receipt_id.is_empty()
		or not PresentationReceiptIdentity.valid_sha256(fingerprint)
		or str(receipt.get("owner_player_id", "")) != _local_player_id
		or str(receipt.get("receipt_scope", "")) != "owner_private"
	):
		_v076_deck_lifecycle_lineage_failure_count += 1
		return
	if _v076_deck_lifecycle_receipt_ids.has(receipt_id):
		if str(_v076_deck_lifecycle_receipt_ids.get(receipt_id, "")) == fingerprint:
			_v076_deck_lifecycle_duplicate_count += 1
			return
		_v076_deck_lifecycle_collision_count += 1
		push_error("V076 deck lifecycle receipt identity collision")
		return
	_v076_deck_lifecycle_receipt_ids[receipt_id] = fingerprint
	_v076_deck_lifecycle_receipt_count += 1
	deck_lifecycle_presentation_receipt_ready.emit(receipt.duplicate(true))


func _latch_victory_qualification() -> bool:
	# Only this explicit teaching scenario replaces the default economic goal.
	# Standard mode and the first two chapters keep the inherited full-round rule.
	if str(_v076_chapter_start_contract.get("match_victory_policy", "")) == "chapter_goal_only":
		return false
	return super._latch_victory_qualification()


func v076_chapter_military_witness_context() -> Dictionary:
	if str(_v076_chapter_start_contract.get("chapter_id", "")) != "chapter.04.first_military_assault" \
		or str(_v076_chapter_start_contract.get("match_victory_policy", "")) != "chapter_goal_only" \
		or _match_id.is_empty() or _local_player_id.is_empty():
		return {}
	return {"chapter_id": "chapter.04.first_military_assault", "match_id": _match_id, "local_player_id": local_player_id(), "batch_id": _batch_id()}

func v076_chapter_local_dbg_receipt(request_id: String) -> Dictionary:
	# Same local-only targeted lookup. Fifth uses it for a monster draw witness;
	# the separate military witness context stays fourth-chapter only.
	if str(_v076_chapter_start_contract.get("chapter_id", "")) not in ["chapter.04.first_military_assault", "chapter.05.economy_monster_frontier"] \
		or str(_v076_chapter_start_contract.get("match_victory_policy", "")) != "chapter_goal_only" \
		or _match_id.is_empty() or _local_player_id.is_empty() or request_id.is_empty():
		return {}
	var dbg := _dbg_by_player.get(local_player_id()) as RefCounted
	if not is_instance_valid(dbg):
		return {}
	# Targeted read of the current local native journal; never a full state copy.
	var state: Variant = dbg.get("_state")
	if not state is Dictionary or str((state as Dictionary).get("owner_player_id", "")) != local_player_id():
		return {}
	var journal := (state as Dictionary).get("receipt_journal", {}) as Dictionary
	var receipt := journal.get(request_id, {}) as Dictionary
	if receipt.is_empty() or str(receipt.get("request_id", "")) != request_id or not DBG_CORE.validate_receipt(receipt).is_empty():
		return {}
	return receipt.duplicate(true)


func chapter_runtime_setup_snapshot() -> Dictionary:
	return {
		"chapter_id": str(_v076_chapter_start_contract.get("chapter_id", "")),
		"match_victory_policy": str(_v076_chapter_start_contract.get("match_victory_policy", "unchanged_runtime_default")),
		"standard_match_rules_changed": false,
	}
func _commit_victory() -> void:
	if str(_v076_chapter_start_contract.get("match_victory_policy", "")) == "chapter_goal_only":
		return
	if _combat_initialized:
		var pending := _combat_owner.call(
			"set_phase",
			"victory_pending"
		) as Dictionary
		if not bool(pending.get("accepted", false)):
			_fail("combat_victory_pending_rejected", pending)
			return
	super._commit_victory()
	if _combat_initialized and _phase == "settled":
		var settled := _combat_owner.call(
			"set_phase",
			"final_settlement"
		) as Dictionary
		if not bool(settled.get("accepted", false)):
			_fail("combat_final_settlement_rejected", settled)


func _apply_geometric_solar(
	sun_direction: Vector3,
	refresh_facilities: bool
) -> void:
	var solar_wrapper_profile_enabled: bool = refresh_facilities and _v076_boundary_profile_enabled()
	var solar_wrapper_section_started_usec: int = Time.get_ticks_usec() if solar_wrapper_profile_enabled else -1
	# The native getter validates the current batch and detaches the substate.
	# Derived Owners retain the original order of overridable timing calls.
	var native_extract: bool = refresh_facilities and Thread.is_main_thread() and get_script() == (V075RuntimeOwner as Script)
	var detached: Dictionary = PublicActionBatchCore.facility_substate(_facility_state) if native_extract else {}
	var valid_batch: bool = (
		not detached.is_empty() if native_extract
		else refresh_facilities and bool(PublicActionBatchCore.validation_report(_facility_state).get("valid", false))
	)
	var check_section: String = "solar_wrapper_facility_extract" if native_extract else "solar_wrapper_validation"
	_record_v076_boundary_profile(check_section, solar_wrapper_section_started_usec)
	if valid_batch:
		solar_wrapper_section_started_usec = Time.get_ticks_usec() if solar_wrapper_profile_enabled else -1
		var batch_state := _facility_state.duplicate(true)
		_record_v076_boundary_profile("solar_wrapper_batch_copy", solar_wrapper_section_started_usec)
		if native_extract:
			_facility_state = detached
		else:
			solar_wrapper_section_started_usec = Time.get_ticks_usec() if solar_wrapper_profile_enabled else -1
			_facility_state = PublicActionBatchCore.facility_substate(batch_state)
			_record_v076_boundary_profile("solar_wrapper_facility_extract", solar_wrapper_section_started_usec)
		super._apply_geometric_solar(sun_direction, refresh_facilities)
		if _phase == "failed":
			return
		solar_wrapper_section_started_usec = Time.get_ticks_usec() if solar_wrapper_profile_enabled else -1
		var replaced := PublicActionBatchCore.replace_facility_substate(
			batch_state,
			_facility_state
		)
		_record_v076_boundary_profile("solar_wrapper_facility_replace", solar_wrapper_section_started_usec)
		if replaced.is_empty():
			_fail("warehouse_solar_public_batch_replace_failed", {})
			return
		solar_wrapper_section_started_usec = Time.get_ticks_usec() if solar_wrapper_profile_enabled else -1
		_facility_state = replaced
		_sync_facility_slots()
		_record_v076_boundary_profile("solar_wrapper_final_slot_sync", solar_wrapper_section_started_usec)
		return
	super._apply_geometric_solar(sun_direction, refresh_facilities)


func _facility_resolve_next(state: Dictionary) -> Dictionary:
	var pending_action := _pending_facility_action(state)
	var outcome := PublicActionBatchCore.resolve_next(state)
	if (
		str(pending_action.get("action_domain", "facility")) == "facility"
		and str(pending_action.get("facility_type", "")) == "warehouse"
		and bool(outcome.get("accepted", false))
	):
		var receipt := outcome.get("receipt", {}) as Dictionary
		_warehouse_card_play_count += 1
		if str(receipt.get("outcome_id", "")) == "facility_action_fizzled":
			_warehouse_contention_fizzle_count += 1
		else:
			var mode := str(receipt.get("facility_action_mode", ""))
			if _warehouse_action_mode_counts.has(mode):
				_warehouse_action_mode_counts[mode] = int(
					_warehouse_action_mode_counts.get(mode, 0)
				) + 1
	return outcome


func _facility_player_projection(
	state: Dictionary,
	viewer_id: String
) -> Dictionary:
	return PublicActionBatchCore.player_projection(state, viewer_id)


func _facility_ai_observation(
	state: Dictionary,
	viewer_id: String
) -> Dictionary:
	return PublicActionBatchCore.ai_observation(state, viewer_id)


func _facility_validation_report(state: Dictionary) -> Dictionary:
	return PublicActionBatchCore.validation_report(state)


# Viewer-scoped, presentation-only projection for the public action table.
# During submission the authoritative local queues are still private.  We
# therefore publish only anonymous pending entries, with the current viewer's
# own card face/target summary attached to their own rows.  Once the batch is
# locked, the frozen anonymous queue and its resolution cursor come from the
# existing PublicActionBatchCore owner.  No actor id, seat, private instance id,
# hidden order, or target binding crosses this boundary.
func _v075_pending_public_card_ids(viewer_id: String) -> Array[String]:
	var result: Array[String] = []
	for binding_variant in _queued_by_player.get(viewer_id, []) as Array:
		if not (binding_variant is Dictionary):
			continue
		var card_id := str((binding_variant as Dictionary).get(
			"card_instance_id",
			""
		))
		if not card_id.is_empty() and not result.has(card_id):
			result.append(card_id)
	return result


static func _v075_canonical_track_scroll_sequence(canonical: Variant, viewer_id: String) -> int:
	if not canonical is Dictionary:
		return -1
	var track_value: Variant = (canonical as Dictionary).get("unified_track")
	if not track_value is Dictionary:
		return -1
	var track := track_value as Dictionary
	var facts: Variant = track.get("public_facts")
	if not facts is Dictionary:
		return -1
	var sequence: Variant = (facts as Dictionary).get("scroll_sequence")
	var revision: Variant = track.get("source_revision")
	var fingerprint: Variant = track.get("projection_fingerprint")
	if (
		typeof(track.get("viewer_actor_id")) != TYPE_STRING
		or track.get("viewer_actor_id") != viewer_id
		or track.get("interface_id") != TRACK_CORE.PLAYER_INTERFACE_ID
		or typeof(revision) != TYPE_INT
		or int(revision) <= 0
		or typeof(fingerprint) != TYPE_STRING
		or not FacilityCore._fingerprint_valid(fingerprint)
		or typeof(sequence) != TYPE_INT
		or int(sequence) < 0
	):
		return -1
	return int(sequence)


func _v075_public_action_arrangement_projection(viewer_id: String) -> Dictionary:
	return _v075_public_action_arrangement_projection_with_sequence(viewer_id, -1)


func _v075_public_action_arrangement_projection_with_sequence(viewer_id: String, track_sequence: int) -> Dictionary:
	var entries: Array = []
	if _phase == "submission":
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
				var local_owner := actor_id == viewer_id
				var domain := str(binding.get("action_domain", "facility"))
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
						domain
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
	else:
		var public_state := _facility_state
		var public_projection := PublicActionBatchCore.public_projection(
			public_state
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
			var local_owner := actor_id == viewer_id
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
					domain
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
		"batch_id": _batch_id() if not _match_id.is_empty() else "",
		"phase": _phase,
		"revision": _facility_authority_revision(),
		"entries": entries,
		"privacy_scope": "viewer_scoped_public_plus_own_submission",
		"hidden_order_disclosed": false,
		"actor_id_disclosed": false,
		"private_queue_disclosed": false,
		"private_direct_action_entry_count": private_direct_action_entry_count,
		"public_card_face_mode": "viewer_face_ai_card_back",
		"pending_public_card_instance_ids": _v075_pending_public_card_ids(viewer_id),
		"ai_public_action_receipts": _v075_ai_public_action_by_actor.values().duplicate(true),
		"ai_observation_count": _v075_ai_observation_count_by_actor.values().duplicate(true),
		"track_phase": _phase,
		"handoff_sequence": track_sequence if track_sequence >= 0 else (int((_track_core.call("player_projection_v1", viewer_id).get("public_facts", {}) as Dictionary).get("scroll_sequence", 0)) if _track_core != null else 0),
	}


func _v075_private_direct_action_entry_count(entries: Array) -> int:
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


func _v075_arrangement_entry_base(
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


func _v075_arrangement_domain_label(domain: String) -> String:
	return {
		"facility": "设施行动",
		"monster": "怪兽行动",
		"military": "军队行动",
	}.get(domain, "公开行动") as String


func _v075_arrangement_card_label(
	definition_id: String,
	domain: String
) -> String:
	var definition := CardDefinitionsV075.definition(definition_id)
	if definition.is_empty():
		return _v075_arrangement_domain_label(domain)
	var card_type := str(definition.get("card_type", ""))
	var color := str(definition.get("primary_color", ""))
	var rank := int(definition.get("level", 1))
	return "%s · %s · L%d" % [card_type, color, rank]


func _v075_arrangement_target_detail(binding: Dictionary) -> String:
	var region := str(binding.get("target_region_id", ""))
	if not region.is_empty():
		return "目标：%s" % region
	var monster := str(binding.get(
		"target_monster_source_instance_id",
		binding.get("target_source_instance_id", "")
	))
	return "目标：已预绑定怪兽" if not monster.is_empty() else "已预绑定目标"


func _v075_arrangement_domain_accent(domain: String) -> String:
	return {
		"facility": "#55d6bc",
		"monster": "#e48c78",
		"military": "#7bb8ff",
	}.get(domain, "#74d9c6") as String


func _facility_lock_batch(
	batch_id: String,
	player_ids: Array,
	hidden_order: Array,
	player_local_queues: Dictionary,
	facility_slots: Array
) -> Dictionary:
	return PublicActionBatchCore.lock_batch(
		batch_id,
		player_ids,
		hidden_order,
		player_local_queues,
		facility_slots
	)


func _sync_facility_slots() -> void:
	if _v076_commodity_enabled():
		_v076_commodity_facts_dirty = true
	var source_state := _facility_state.get(
		"facility_substate",
		_facility_state
	) as Dictionary
	var slots := source_state.get("facility_slots", {}) as Dictionary
	var ids: Array[String] = []
	for id_variant in slots.keys():
		ids.append(str(id_variant))
	ids.sort()
	_facility_slots = []
	_v075_public_facility_slots_cache = []
	for slot_id in ids:
		var slot := slots.get(slot_id, {}) as Dictionary
		_facility_slots.append(slot)
		_v075_public_facility_slots_cache.append(
			_v075_public_facility_row(slot)
		)


func _sync_asset_balances() -> void:
	var players := _asset_state.get("players", {}) as Dictionary
	for actor_id in _player_ids:
		var player := players.get(actor_id, {}) as Dictionary
		var assets_value: Variant = player.get("assets", {})
		if assets_value is Dictionary and _v075_complete_asset_projection(
			assets_value as Dictionary
		):
			_asset_balances[actor_id] = (
				assets_value as Dictionary
			).duplicate(true)


func _public_facility_slots() -> Array:
	if _facility_state.is_empty():
		return []
	# The first batch is created by the parent before its first publication.
	# Materialize its derived public rows once; later commits synchronize them.
	if _v075_public_facility_slots_cache.is_empty():
		_sync_facility_slots()
	return _v075_public_facility_slots_cache.duplicate(true)


func _v075_public_facility_row(slot: Dictionary) -> Dictionary:
	return {
		"slot_id": slot.get("slot_id"),
		"region_id": slot.get("region_id"),
		"region_revision": slot.get("region_revision"),
		"facility_type": slot.get("facility_type"),
		"industry_id": slot.get("industry_id"),
		"slot_generation": slot.get("slot_generation"),
		"occupancy": slot.get("occupancy"),
		"facility_id": slot.get("facility_id"),
		"facility_generation": slot.get("facility_generation"),
		"owner_id": slot.get("owner_id"),
		"owner_player_id": slot.get("owner_id"),
		"rank": slot.get("rank"),
		"damage_revision": slot.get("damage_revision"),
		"damage_points": slot.get("damage_points"),
		"capacity": slot.get("capacity"),
		"base_ingress_throughput": slot.get("base_ingress_throughput"),
		"base_egress_throughput": slot.get("base_egress_throughput"),
		"ingress_throughput": slot.get("ingress_throughput"),
		"egress_throughput": slot.get("egress_throughput"),
		"solar_efficiency_state": slot.get("solar_efficiency_state"),
		"commercial_art_key": slot.get("commercial_art_key"),
		"warehouse_stock_runtime_phase": slot.get(
			"warehouse_stock_runtime_phase"
		),
	}


func _facility_authority_revision() -> int:
	var source_state := _facility_state.get(
		"facility_substate",
		_facility_state
	) as Dictionary
	var revision: Variant = source_state.get("revision", 0)
	return int(revision) if typeof(revision) == TYPE_INT and int(revision) >= 0 else 0


func _public_occupied_facilities() -> Array:
	# The native filter detaches every admitted row. The full public getter
	# still handles first materialization, empty state and derived readers.
	if get_script() == V075RuntimeOwner and not _facility_state.is_empty() and not _v075_public_facility_slots_cache.is_empty():
		return _occupied_public_facility_rows(_v075_public_facility_slots_cache)
	return _occupied_public_facility_rows(_public_facility_slots())


func _occupied_public_facility_rows(rows: Array) -> Array:
	var result: Array = []
	for row_variant in rows:
		var row := row_variant as Dictionary
		if not _facility_is_publicly_occupied(row):
			continue
		result.append(row.duplicate(true))
	return result


func _facility_is_publicly_occupied(facility: Dictionary) -> bool:
	var generation: Variant = facility.get("facility_generation")
	return (
		str(facility.get("occupancy", "occupied")) == "occupied"
		and not str(facility.get("facility_id", "")).is_empty()
		and not _facility_owner_id(facility).is_empty()
		and generation is int
		and int(generation) > 0
		and str(facility.get("facility_type", "")) in [
			"factory",
			"market",
			"warehouse",
		]
	)


func _facility_cards_for_lock(actor_id: String, queue: Array) -> Dictionary:
	if queue.size() < 2 or not _v075_can_share_native_hand_projection(actor_id):
		return {}
	for binding: Variant in queue:
		if not binding is Dictionary or binding.get("action_domain", "facility") != "facility":
			return {}
	# Facility bindings only read card facts until all actions are built.
	# The caller owns this map for one actor and one lock.
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	return _v075_submission_preview_cards_by_instance(facts)


func _build_bound_actions(
	actor_id: String,
	binding: Dictionary,
	local_index: int
) -> Dictionary:
	var domain := str(binding.get("action_domain", "facility"))
	if domain == "commodity":
		return _v076_build_commodity_bound_actions(actor_id, binding, local_index)
	if domain not in ["monster", "military"]:
		return super._build_bound_actions(actor_id, binding, local_index)
	var card_action_validation := _validate_card_action_binding(
		actor_id,
		binding.get("card_action_binding", {}) as Dictionary
	)
	if not bool(card_action_validation.get("accepted", false)):
		return {}
	var authoritative_card_binding := (
		card_action_validation.get("binding", {}) as Dictionary
	).duplicate(true)
	if str(authoritative_card_binding.get(
		"card_instance_id",
		""
	)) != str(binding.get("card_instance_id", "")):
		return {}
	var card := _card_for_queued_action(
		actor_id,
		str(binding.get("card_instance_id", ""))
	)
	if card.is_empty():
		return {}
	if str(authoritative_card_binding.get(
		"card_definition_id",
		""
	)) != str(card.get("definition_id", "")):
		return {}
	var action_id := str(binding.get("action_id", ""))
	var primary_color := str(card.get("primary_color", ""))
	if primary_color not in COLORS:
		return {}
	var cost := _zero_colors()
	cost["any"] = 0
	cost[primary_color] = int(card.get("primary_asset_cost", 0))
	var target_ids: Array[String] = []
	for field_name in [
		"target_region_id",
		"target_source_instance_id",
		"target_monster_source_instance_id",
	]:
		var target_id := str(binding.get(field_name, ""))
		if not target_id.is_empty() and target_id not in target_ids:
			target_ids.append(target_id)
	if target_ids.is_empty():
		return {}
	var asset_binding := ASSET_BATCH_CORE.build_target_binding(
		"binding.%s" % action_id,
		target_ids,
		maxi(1, _batch_number)
	)
	var asset_action := ASSET_BATCH_CORE.build_prebound_action(
		action_id,
		"normal_card",
		str(card.get("instance_id", "")),
		local_index,
		str(card.get("definition_id", "")),
		asset_binding,
		"%s.%s" % [
			domain,
			str(binding.get(
				"monster_card_mode" if domain == "monster" else "task_kind",
				""
			)).to_lower(),
		],
		cost,
		_zero_colors()
	)
	if asset_action.is_empty():
		return {}
	var combat_binding: Dictionary
	if domain == "monster":
		var prebound_action: Dictionary
		if _combat_owner.has_method("validate_monster_prebound_action"):
			prebound_action = (
				binding.get("prebound_monster_action", {}) as Dictionary
			).duplicate(true)
			var validation := _combat_owner.call(
				"validate_monster_prebound_action",
				prebound_action
			) as Dictionary
			if not bool(validation.get("valid", false)):
				return {}
			if (
				str(prebound_action.get("card_instance_id", ""))
					!= str(card.get("instance_id", ""))
				or str(prebound_action.get("card_definition_id", ""))
					!= str(card.get("definition_id", ""))
				or str(prebound_action.get("owner_player_id", "")) != actor_id
				or str(prebound_action.get("monster_card_mode", ""))
					!= str(binding.get("monster_card_mode", ""))
				or str(prebound_action.get("deployment_region_id", ""))
					!= str(binding.get("target_region_id", ""))
				or str(prebound_action.get("target_source_instance_id", ""))
					!= str(binding.get("target_source_instance_id", ""))
				or int(prebound_action.get("target_source_generation", 0))
					!= int(binding.get("target_source_generation", 0))
				or int(prebound_action.get("expected_hp_revision", -2))
					!= int(binding.get("expected_hp_revision", -1))
				or int(prebound_action.get("expected_region_revision", -2))
					!= int(binding.get("expected_region_revision", -1))
			):
				return {}
			var mode := str(binding.get("monster_card_mode", ""))
			if mode in [
				CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
				CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
			] and int(binding.get("expected_region_revision", -1)) != (
				_facility_authority_revision()
			):
				return {}
		else:
			var legacy_prebound := _combat_owner.call(
				"prebind_monster_card_action",
				{
					"request_id": "request.%s" % action_id,
					"card_instance_id": str(card.get("instance_id", "")),
					"card_definition_id": str(card.get("definition_id", "")),
					"owner_player_id": actor_id,
					"monster_card_mode": str(binding.get("monster_card_mode", "")),
					"target_region_id": str(binding.get("target_region_id", "")),
					"target_source_instance_id": str(
						binding.get("target_source_instance_id", "")
					),
				}
			) as Dictionary
			if not bool(legacy_prebound.get("accepted", false)):
				return {}
			prebound_action = (
				legacy_prebound.get("action", {}) as Dictionary
			).duplicate(true)
			if prebound_action.is_empty():
				return {}
		combat_binding = {
			"prebound_action": prebound_action,
			"candidate_fingerprint": str(
				binding.get("candidate_fingerprint", "")
			),
		}
	else:
		var mission_id := "mission.%s" % action_id
		var formal_binding := {
			"request_id": "request.%s" % mission_id,
			"mission_id": mission_id,
			"owner_player_id": actor_id,
			"card_instance_id": str(card.get("instance_id", "")),
			"card_definition_id": str(card.get("definition_id", "")),
			"action_slot_id": action_id,
			"asset_reservation_id": "reservation.%s" % action_id,
			"committed_escrow_revision": maxi(1, _batch_number),
			"target_region_revision": _facility_authority_revision(),
			"task_kind": str(binding.get("task_kind", "")),
			"target_region_id": str(binding.get("target_region_id", "")),
			"target_monster_source_instance_id": str(
				binding.get("target_monster_source_instance_id", "")
			),
		}
		var current_envelope: Dictionary = {}
		var lock: Dictionary
		if (
			_combat_owner.has_method("preview_military_lock")
			and _combat_owner.has_method("commit_military_lock")
		):
			var preview := _combat_owner.call(
				"preview_military_lock",
				formal_binding,
				_public_occupied_facilities()
			) as Dictionary
			if not bool(preview.get("accepted", false)):
				return {}
			var expected_envelope := (
				binding.get("military_target_envelope", {}) as Dictionary
			).duplicate(true)
			current_envelope = (
				preview.get("target_envelope", {}) as Dictionary
			).duplicate(true)
			if expected_envelope.is_empty() or current_envelope != expected_envelope:
				return {}
			lock = _combat_owner.call(
				"commit_military_lock",
				preview.get("locked_mission", {}) as Dictionary
			) as Dictionary
		else:
			lock = _combat_owner.call(
				"build_military_lock",
				formal_binding,
				_public_occupied_facilities()
			) as Dictionary
		if not bool(lock.get("accepted", false)):
			return {}
		combat_binding = {
			"mission_id": mission_id,
			"locked_mission": (
				lock.get("locked_mission", {}) as Dictionary
			).duplicate(true),
			"candidate_fingerprint": str(
				binding.get("candidate_fingerprint", "")
			),
		}
		if not current_envelope.is_empty():
			combat_binding["military_target_envelope"] = current_envelope
	var public_action := {
		"action_id": action_id,
		"actor_id": actor_id,
		"local_action_index": local_index,
		"action_domain": domain,
		"source_card_instance_id": str(card.get("instance_id", "")),
		"source_card_definition_id": str(card.get("definition_id", "")),
		"card_action_binding": authoritative_card_binding,
		"combat_binding": combat_binding,
	}
	return {
		"asset_action": asset_action,
		"facility_action": public_action,
	}


func _track_start_config() -> Dictionary:
	var config := {
		"balance_profile_id": TRACK_CORE.BALANCE_PROFILE_ID,
		"balance_profile_fingerprint": TRACK_CORE.BALANCE_PROFILE_FINGERPRINT,
		"normal_card_ratio_basis_points": 6000,
		"commodity_card_ratio_basis_points": 4000,
		"local_visible_slot_count": V075_CARD_CAPACITY,
		"match_instance_id": _match_id,
		"card_definition_registry_id": CardDefinitionsV075.REGISTRY_ID,
		# Selection comes from the existing Alpha01 content manifest, whose
		# `card_catalog` is the current CardRuntimeCatalogV06Resource.  The track
		# owns deterministic order only; it does not create card definitions.
		"commodity_definition_ids": _alpha01_commodity_track_definition_ids(),
	}
	if _new_game_transaction_stage == "prepare":
		var declared_pool := _new_game_transaction.get("commodity_track_pool", {}) as Dictionary
		if not declared_pool.is_empty():
			config["commodity_definition_pool_id"] = declared_pool["commodity_definition_pool_id"]
	return config


func _alpha01_commodity_track_definition_ids() -> Array:
	# Same transaction source feeds both Track genesis and economy definitions.
	# Finishing/aborting the transaction clears it; a later standard start cannot
	# inherit a previous lesson's selection and still uses the original 12 SKUs.
	if _new_game_transaction_stage == "prepare":
		var declared_pool := _new_game_transaction.get("commodity_track_pool", {}) as Dictionary
		if not declared_pool.is_empty():
			return (declared_pool["commodity_definition_ids"] as Array).duplicate(true)
	var runtime_selection := ALPHA01_CONTENT_MANIFEST.runtime_selection_snapshot()
	var acquisition := runtime_selection.get("acquisition", {}) as Dictionary
	return (
		acquisition.get("commodity_track_rank_1_ids", []) as Array
	).duplicate(true)









func _runtime_ruleset_id() -> String:
	return V075_RULESET_ID


func _runtime_sample_mode_id() -> String:
	return V075_SAMPLE_MODE_ID


func _runtime_match_id(seed_value: int, sequence: int) -> String:
	return "match.v075.sample.%d.%d" % [absi(seed_value), sequence]


func _runtime_new_game_reason() -> String:
	return "v075_new_game_started"


func _runtime_new_game_failure_reason() -> String:
	return "v075_new_game_initialization_failed"


func _runtime_new_game_metadata() -> Dictionary:
	var result := super._runtime_new_game_metadata()
	result["combat_balance_profile_id"] = (
		CardDefinitionsV075.BALANCE_PROFILE_ID
	)
	result["combat_balance_profile_fingerprint"] = (
		CardDefinitionsV075.BALANCE_PROFILE_FINGERPRINT
	)
	return result


func _runtime_legal_target_authority_id() -> String:
	return "v075.production.dynamic_map_combat_legal_target_authority"


func _runtime_track_authorization_authority_id() -> String:
	return "v075.player_segment_authority"


func _runtime_victory_condition_id() -> String:
	return "v075.public_facility_network_threshold"


func _special_actions_for_viewer(_viewer_id: String) -> Array:
	return []


func _begin_combat_batch() -> Dictionary:
	_combat_autonomy_completed_batch_id = ""
	return _combat_owner.call(
		"begin_batch",
		_batch_id(),
		maxi(0, _batch_number - 1),
		_asset_state,
		_public_occupied_facilities()
	) as Dictionary


func _v076_monster_card_batch_preview_qualified(card: Dictionary) -> bool:
	if not Thread.is_main_thread():
		return false
	var native: Script = V075RuntimeOwner as Script
	if get_script() != native or native.resource_path != "res://scripts/v075_runtime/v075_runtime_owner.gd":
		return false
	var normalized: String = native.source_code.replace(
		'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := "%s"' % _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST,
		'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := ""')
	if normalized.sha256_text().to_upper() != _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST or not is_instance_valid(_combat_owner):
		return false
	var combat: Script = _combat_owner.get_script() as Script
	if combat != load("res://scripts/v075/runtime/v075_combat_runtime_owner.gd") or combat.source_code.sha256_text().to_upper() != "B150DD4F3BBADC2395B114E78B52C24D2BAE2147A8F14CB74B8D11E2DC5B56A0":
		return false
	for field: String in ["definition_id", "instance_id", "primary_color"]:
		if typeof(card.get(field, "")) != TYPE_STRING:
			return false
	for field: String in ["level", "primary_asset_cost"]:
		if typeof(card.get(field, 0)) != TYPE_INT:
			return false
	return true


func _monster_card_options(actor_id: String, card: Dictionary) -> Array:
	# Keep the entire legacy enumeration/callback order for OFF or derived Owners.
	# Only these exact native, fresh-qualified pure reads collect requests first.
	if OS.get_environment("V076_MONSTER_SINGLE_CARD_PREBIND_BATCH") == "1" and _v076_monster_card_batch_preview_qualified(card):
		return _monster_card_options_same_call(actor_id, card)
	var result: Array = []
	var definition_id := str(card.get("definition_id", ""))
	var card_action_binding := _authoritative_card_action_binding(
		actor_id,
		str(card.get("instance_id", ""))
	)
	if card_action_binding.is_empty():
		return result
	var binding_key := str(card_action_binding.get(
		"binding_fingerprint",
		""
	)).substr(0, 12)
	var regions := _runtime_region_ids()
	regions.sort()
	var own_sources: Array = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if str(source.get("owner_player_id", "")) == actor_id and str(
			source.get("status", "")
		) not in ["destroyed", "withdrawn"]:
			own_sources.append(source)
	own_sources.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("source_instance_id", "")) < str(
			right.get("source_instance_id", "")
		)
	)
	var expected_region_revision := _facility_authority_revision()
	for mode in CapabilityCatalog.monster_card_modes():
		var candidates: Array = []
		if mode == CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW:
			for region_id in regions:
				candidates.append({
					"target_region_id": region_id,
					"target_source_instance_id": "",
				})
		elif mode == CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING:
			for source_variant in own_sources:
				var source := source_variant as Dictionary
				for region_id in regions:
					candidates.append({
						"target_region_id": region_id,
						"target_source_instance_id": str(
							source.get("source_instance_id", "")
						),
					})
		else:
			for source_variant in own_sources:
				var source := source_variant as Dictionary
				candidates.append({
					"target_region_id": str(source.get("region_id", "")),
					"target_source_instance_id": str(
						source.get("source_instance_id", "")
					),
				})
		for candidate_variant in candidates:
			var candidate := candidate_variant as Dictionary
			var target_key := "%s|%s|%s" % [
				mode,
				str(candidate.get("target_source_instance_id", "")),
				str(candidate.get("target_region_id", "")),
			]
			var request := {
				"request_id": "candidate.%s.%s.%s.%s" % [
					_batch_id().sha256_text().substr(0, 10),
					str(card.get("instance_id", "")).sha256_text().substr(0, 10),
					mode.to_lower(),
					target_key.sha256_text().substr(0, 12),
				],
				"card_instance_id": str(card.get("instance_id", "")),
				"card_definition_id": definition_id,
				"owner_player_id": actor_id,
				"monster_card_mode": mode,
				"target_region_id": str(candidate.get("target_region_id", "")),
				"target_source_instance_id": str(
					candidate.get("target_source_instance_id", "")
				),
				"expected_region_revision": (
					expected_region_revision
					if mode in [
						CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
						CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
					]
					else -1
				),
			}
			var prebound := _combat_owner.call(
				"preview_monster_card_action",
				request
			) as Dictionary
			if not bool(prebound.get("accepted", false)):
				continue
			var action := (
				prebound.get("action", {}) as Dictionary
			).duplicate(true)
			if action.is_empty():
				continue
			var target_identity := "%s|%d|%s|%s" % [
				str(action.get("target_source_instance_id", "")),
				int(action.get("target_source_generation", 0)),
				str(action.get("deployment_region_id", "")),
				str(action.get("action_fingerprint", "")),
			]
			var target_slot_id := "combat.monster.%s.%s" % [
				mode.to_lower(),
				target_identity.sha256_text().substr(0, 12),
			]
			var option := {
				"option_id": "option.%s.%s.%s" % [
					str(card.get("instance_id", "")).sha256_text().substr(0, 10),
					binding_key,
					target_slot_id.sha256_text().substr(0, 10),
				],
				"actor_id": actor_id,
				"card_instance_id": str(card.get("instance_id", "")),
				"card_definition_id": definition_id,
				"card_generation": int(card_action_binding.get("zone_revision", 0)),
				"card_rank": int(card.get("level", 0)),
				"primary_color": str(card.get("primary_color", "")),
				"asset_cost": int(card.get("primary_asset_cost", 0)),
				"action_domain": "monster",
				"monster_card_mode": mode,
				"target_slot_id": target_slot_id,
				"target_region_id": str(action.get("deployment_region_id", "")),
				"target_source_instance_id": str(action.get("target_source_instance_id", "")),
				"target_source_generation": int(action.get("target_source_generation", 0)),
				"expected_hp_revision": int(action.get("expected_hp_revision", -1)),
				"expected_world_revision": int(action.get("bound_state_revision", 0)),
				"prebound_monster_action": action,
				"mode_prebound": true,
				"card_action_binding": card_action_binding.duplicate(true),
			}
			if mode in [
				CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
				CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
			]:
				option["expected_region_revision"] = int(action.get(
					"expected_region_revision",
					-1
				))
			result.append(option)
	return result


func _monster_card_options_original(actor_id: String, card: Dictionary) -> Array:
	var result: Array = []
	var definition_id := str(card.get("definition_id", ""))
	var card_action_binding := _authoritative_card_action_binding(
		actor_id,
		str(card.get("instance_id", ""))
	)
	if card_action_binding.is_empty():
		return result
	var binding_key := str(card_action_binding.get(
		"binding_fingerprint",
		""
	)).substr(0, 12)
	var regions := _runtime_region_ids()
	regions.sort()
	var own_sources: Array = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if str(source.get("owner_player_id", "")) == actor_id and str(
			source.get("status", "")
		) not in ["destroyed", "withdrawn"]:
			own_sources.append(source)
	own_sources.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("source_instance_id", "")) < str(
			right.get("source_instance_id", "")
		)
	)
	var expected_region_revision := _facility_authority_revision()
	for mode in CapabilityCatalog.monster_card_modes():
		var candidates: Array = []
		if mode == CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW:
			for region_id in regions:
				candidates.append({
					"target_region_id": region_id,
					"target_source_instance_id": "",
				})
		elif mode == CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING:
			for source_variant in own_sources:
				var source := source_variant as Dictionary
				for region_id in regions:
					candidates.append({
						"target_region_id": region_id,
						"target_source_instance_id": str(
							source.get("source_instance_id", "")
						),
					})
		else:
			for source_variant in own_sources:
				var source := source_variant as Dictionary
				candidates.append({
					"target_region_id": str(source.get("region_id", "")),
					"target_source_instance_id": str(
						source.get("source_instance_id", "")
					),
				})
		for candidate_variant in candidates:
			var candidate := candidate_variant as Dictionary
			var target_key := "%s|%s|%s" % [
				mode,
				str(candidate.get("target_source_instance_id", "")),
				str(candidate.get("target_region_id", "")),
			]
			var request := {
				"request_id": "candidate.%s.%s.%s.%s" % [
					_batch_id().sha256_text().substr(0, 10),
					str(card.get("instance_id", "")).sha256_text().substr(0, 10),
					mode.to_lower(),
					target_key.sha256_text().substr(0, 12),
				],
				"card_instance_id": str(card.get("instance_id", "")),
				"card_definition_id": definition_id,
				"owner_player_id": actor_id,
				"monster_card_mode": mode,
				"target_region_id": str(candidate.get("target_region_id", "")),
				"target_source_instance_id": str(
					candidate.get("target_source_instance_id", "")
				),
				"expected_region_revision": (
					expected_region_revision
					if mode in [
						CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
						CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
					]
					else -1
				),
			}
			var prebound := _combat_owner.call(
				"preview_monster_card_action",
				request
			) as Dictionary
			if not bool(prebound.get("accepted", false)):
				continue
			var action := (
				prebound.get("action", {}) as Dictionary
			).duplicate(true)
			if action.is_empty():
				continue
			var target_identity := "%s|%d|%s|%s" % [
				str(action.get("target_source_instance_id", "")),
				int(action.get("target_source_generation", 0)),
				str(action.get("deployment_region_id", "")),
				str(action.get("action_fingerprint", "")),
			]
			var target_slot_id := "combat.monster.%s.%s" % [
				mode.to_lower(),
				target_identity.sha256_text().substr(0, 12),
			]
			var option := {
				"option_id": "option.%s.%s.%s" % [
					str(card.get("instance_id", "")).sha256_text().substr(0, 10),
					binding_key,
					target_slot_id.sha256_text().substr(0, 10),
				],
				"actor_id": actor_id,
				"card_instance_id": str(card.get("instance_id", "")),
				"card_definition_id": definition_id,
				"card_generation": int(card_action_binding.get("zone_revision", 0)),
				"card_rank": int(card.get("level", 0)),
				"primary_color": str(card.get("primary_color", "")),
				"asset_cost": int(card.get("primary_asset_cost", 0)),
				"action_domain": "monster",
				"monster_card_mode": mode,
				"target_slot_id": target_slot_id,
				"target_region_id": str(action.get("deployment_region_id", "")),
				"target_source_instance_id": str(action.get("target_source_instance_id", "")),
				"target_source_generation": int(action.get("target_source_generation", 0)),
				"expected_hp_revision": int(action.get("expected_hp_revision", -1)),
				"expected_world_revision": int(action.get("bound_state_revision", 0)),
				"prebound_monster_action": action,
				"mode_prebound": true,
				"card_action_binding": card_action_binding.duplicate(true),
			}
			if mode in [
				CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
				CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
			]:
				option["expected_region_revision"] = int(action.get(
					"expected_region_revision",
					-1
				))
			result.append(option)
	return result


func _monster_card_options_same_call(actor_id: String, card: Dictionary) -> Array:
	var result: Array = []
	var definition_id := str(card.get("definition_id", ""))
	var card_action_binding := _authoritative_card_action_binding(
		actor_id,
		str(card.get("instance_id", ""))
	)
	if card_action_binding.is_empty():
		return result
	var binding_key := str(card_action_binding.get(
		"binding_fingerprint",
		""
	)).substr(0, 12)
	var regions := _runtime_region_ids()
	regions.sort()
	var own_sources: Array = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if str(source.get("owner_player_id", "")) == actor_id and str(
			source.get("status", "")
		) not in ["destroyed", "withdrawn"]:
			own_sources.append(source)
	own_sources.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("source_instance_id", "")) < str(
			right.get("source_instance_id", "")
		)
	)
	var preview_requests: Array[Dictionary] = []
	var expected_region_revision := _facility_authority_revision()
	for mode in CapabilityCatalog.monster_card_modes():
		var candidates: Array = []
		if mode == CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW:
			for region_id in regions:
				candidates.append({
					"target_region_id": region_id,
					"target_source_instance_id": "",
				})
		elif mode == CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING:
			for source_variant in own_sources:
				var source := source_variant as Dictionary
				for region_id in regions:
					candidates.append({
						"target_region_id": region_id,
						"target_source_instance_id": str(
							source.get("source_instance_id", "")
						),
					})
		else:
			for source_variant in own_sources:
				var source := source_variant as Dictionary
				candidates.append({
					"target_region_id": str(source.get("region_id", "")),
					"target_source_instance_id": str(
						source.get("source_instance_id", "")
					),
				})
		for candidate_variant in candidates:
			var candidate := candidate_variant as Dictionary
			var target_key := "%s|%s|%s" % [
				mode,
				str(candidate.get("target_source_instance_id", "")),
				str(candidate.get("target_region_id", "")),
			]
			var request := {
				"request_id": "candidate.%s.%s.%s.%s" % [
					_batch_id().sha256_text().substr(0, 10),
					str(card.get("instance_id", "")).sha256_text().substr(0, 10),
					mode.to_lower(),
					target_key.sha256_text().substr(0, 12),
				],
				"card_instance_id": str(card.get("instance_id", "")),
				"card_definition_id": definition_id,
				"owner_player_id": actor_id,
				"monster_card_mode": mode,
				"target_region_id": str(candidate.get("target_region_id", "")),
				"target_source_instance_id": str(
					candidate.get("target_source_instance_id", "")
				),
				"expected_region_revision": (
					expected_region_revision
					if mode in [
						CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
						CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
					]
					else -1
				),
			}
			preview_requests.append(request)
	var batch_variant: Variant = _combat_owner.call("preview_monster_card_actions_same_call", preview_requests)
	if not (batch_variant is Array) or (batch_variant as Array).size() != preview_requests.size():
		return _monster_card_options_original(actor_id, card)
	var previews: Array[Dictionary] = []
	for preview: Variant in batch_variant:
		if not (preview is Dictionary):
			return _monster_card_options_original(actor_id, card)
		previews.append(preview as Dictionary)
	# Native batch preserves array shape; any unexpected shape uses every original
	# single read. Legal false results remain in place and are never filtered.
	if previews.size() != preview_requests.size():
		return _monster_card_options_original(actor_id, card)
	for index: int in range(preview_requests.size()):
		var mode: String = str(preview_requests[index].get("monster_card_mode", ""))
		var prebound: Dictionary = previews[index]
		if not bool(prebound.get("accepted", false)):
			continue
		var action := (
			prebound.get("action", {}) as Dictionary
		).duplicate(true)
		if action.is_empty():
			continue
		var target_identity := "%s|%d|%s|%s" % [
			str(action.get("target_source_instance_id", "")),
			int(action.get("target_source_generation", 0)),
			str(action.get("deployment_region_id", "")),
			str(action.get("action_fingerprint", "")),
		]
		var target_slot_id := "combat.monster.%s.%s" % [
			mode.to_lower(),
			target_identity.sha256_text().substr(0, 12),
		]
		var option := {
			"option_id": "option.%s.%s.%s" % [
				str(card.get("instance_id", "")).sha256_text().substr(0, 10),
				binding_key,
				target_slot_id.sha256_text().substr(0, 10),
			],
			"actor_id": actor_id,
			"card_instance_id": str(card.get("instance_id", "")),
			"card_definition_id": definition_id,
			"card_generation": int(card_action_binding.get("zone_revision", 0)),
			"card_rank": int(card.get("level", 0)),
			"primary_color": str(card.get("primary_color", "")),
			"asset_cost": int(card.get("primary_asset_cost", 0)),
			"action_domain": "monster",
			"monster_card_mode": mode,
			"target_slot_id": target_slot_id,
			"target_region_id": str(action.get("deployment_region_id", "")),
			"target_source_instance_id": str(action.get("target_source_instance_id", "")),
			"target_source_generation": int(action.get("target_source_generation", 0)),
			"expected_hp_revision": int(action.get("expected_hp_revision", -1)),
			"expected_world_revision": int(action.get("bound_state_revision", 0)),
			"prebound_monster_action": action,
			"mode_prebound": true,
			"card_action_binding": card_action_binding.duplicate(true),
		}
		if mode in [
			CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
			CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
		]:
			option["expected_region_revision"] = int(action.get(
				"expected_region_revision",
				-1
			))
		result.append(option)
	return result


func _military_card_options(actor_id: String, card: Dictionary) -> Array:
	var result: Array = []
	if _v076_world_time_enabled and _v076_production_military_submission_by_uid.has(v076_military_unit_uid_for_card(str(card.get("instance_id", "")))):
		return result
	var card_action_binding := _authoritative_card_action_binding(
		actor_id,
		str(card.get("instance_id", ""))
	)
	if card_action_binding.is_empty():
		return result
	var regions := {}
	for facility_variant in _public_occupied_facilities():
		var facility := facility_variant as Dictionary
		if _facility_owner_id(facility) == actor_id or str(
			facility.get("status", "active")
		) == "destroyed":
			continue
		regions[str(facility.get("region_id", ""))] = true
	var region_ids: Array[String] = []
	for region_id_variant in regions.keys():
		if not str(region_id_variant).is_empty():
			region_ids.append(str(region_id_variant))
	region_ids.sort()
	for region_id in region_ids:
		var region_option := _military_option(
			actor_id,
			card,
			card_action_binding,
			"assault_region",
			region_id,
			""
		)
		if not region_option.is_empty():
			result.append(region_option)
	var monster_ids: Array[String] = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) != actor_id
			and str(source.get("status", "")) not in ["destroyed", "withdrawn"]
		):
			monster_ids.append(str(source.get("source_instance_id", "")))
	monster_ids.sort()
	for source_id in monster_ids:
		var monster_option := _military_option(
			actor_id,
			card,
			card_action_binding,
			"assault_monster",
			"",
			source_id
		)
		if not monster_option.is_empty():
			result.append(monster_option)
	return result


func _authoritative_card_action_binding(
	actor_id: String,
	card_instance_id: String
) -> Dictionary:
	if (
		not _dbg_by_player.has(actor_id)
		or actor_id.is_empty()
		or card_instance_id.is_empty()
	):
		return {}
	var dbg := _dbg_by_player.get(actor_id) as RefCounted
	if (
		not is_instance_valid(dbg)
		or not dbg.has_method("authoritative_card_action_binding_v1")
	):
		return {}
	return dbg.call(
		"authoritative_card_action_binding_v1",
		actor_id,
		card_instance_id,
		CARD_ACTION_LIFECYCLE_ID
	) as Dictionary


func _validate_card_action_binding(
	actor_id: String,
	candidate_binding: Dictionary
) -> Dictionary:
	if not _dbg_by_player.has(actor_id):
		return {
			"accepted": false,
			"reason_code": "card_binding_authority_missing",
		}
	var dbg := _dbg_by_player.get(actor_id) as RefCounted
	if (
		not is_instance_valid(dbg)
		or not dbg.has_method("validate_card_action_binding_v1")
	):
		return {
			"accepted": false,
			"reason_code": "card_binding_authority_method_missing",
		}
	return dbg.call(
		"validate_card_action_binding_v1",
		actor_id,
		candidate_binding,
		CARD_ACTION_LIFECYCLE_ID
	) as Dictionary


func _positive_int_field(source: Dictionary, field_name: String) -> bool:
	return (
		source.has(field_name)
		and typeof(source.get(field_name)) == TYPE_INT
		and int(source.get(field_name)) > 0
	)


func _public_facilities_for_mission_preview(task_kind: String, target_region_id: String) -> Array:
	var facilities := _public_occupied_facilities()
	if task_kind != "assault_region" or get_script() != V075RuntimeOwner or _combat_owner.get_script() != V075CombatRuntimeOwner:
		return facilities
	# The native region mission validates only targets in the requested region.
	# Keep their original public rows and order, including duplicate or destroyed entries.
	return facilities.filter(func(row: Dictionary) -> bool:
		return str(row.get("region_id", "")) == target_region_id
	)


func _military_option(
	actor_id: String,
	card: Dictionary,
	card_action_binding: Dictionary,
	task_kind: String,
	target_region_id: String,
	target_monster_id: String
) -> Dictionary:
	if (
		card_action_binding.is_empty()
		or str(card.get("instance_id", "")).is_empty()
		or str(card.get("definition_id", "")).is_empty()
		or (task_kind == "assault_region" and (
			target_region_id.is_empty()
			or not target_monster_id.is_empty()
		))
		or (task_kind == "assault_monster" and (
			target_monster_id.is_empty()
			or not target_region_id.is_empty()
		))
		or not CapabilityCatalog.is_military_mission_kind(task_kind)
	):
		return {}
	var target_id := target_region_id if task_kind == "assault_region" else target_monster_id
	var target_slot_id := "combat.military.%s.%s" % [
		task_kind,
		target_id.sha256_text().substr(0, 12),
	]
	var option_id := "option.%s.%s.%s" % [
			str(card.get("instance_id", "")).sha256_text().substr(0, 10),
			str(card_action_binding.get(
				"binding_fingerprint",
				""
			)).substr(0, 12),
			target_slot_id.sha256_text().substr(0, 10),
		]
	var preview_id := "%s.%s.%s" % [
		_batch_id().sha256_text().substr(0, 10),
		option_id.sha256_text().substr(0, 12),
		task_kind,
	]
	var expected_region_revision := _facility_authority_revision()
	var preview := _combat_owner.call(
		"preview_military_lock",
		{
			"request_id": "request.preview.%s" % preview_id,
			"mission_id": "mission.preview.%s" % preview_id,
			"owner_player_id": actor_id,
			"card_instance_id": str(card.get("instance_id", "")),
			"card_definition_id": str(card.get("definition_id", "")),
			"action_slot_id": "action.preview.%s" % preview_id,
			"asset_reservation_id": "reservation.preview.%s" % preview_id,
			"committed_escrow_revision": maxi(
				1,
				int(card_action_binding.get("zone_revision", 0))
			),
			"target_region_revision": expected_region_revision,
			"task_kind": task_kind,
			"target_region_id": target_region_id,
			"target_monster_source_instance_id": target_monster_id,
		},
		_public_facilities_for_mission_preview(task_kind, target_region_id)
	) as Dictionary
	if not bool(preview.get("accepted", false)):
		return {}
	var envelope := (
		preview.get("target_envelope", {}) as Dictionary
	).duplicate(true)
	if envelope.is_empty():
		return {}
	var combat_debug := _combat_owner.call("public_revision" if _combat_owner.get_script() == V075CombatRuntimeOwner else "debug_snapshot") as Dictionary
	var option := {
		"option_id": option_id,
		"actor_id": actor_id,
		"owner_player_id": actor_id,
		"card_instance_id": str(card.get("instance_id", "")),
		"card_definition_id": str(card.get("definition_id", "")),
		"card_generation": int(card_action_binding.get("zone_revision", 0)),
		"card_action_binding": card_action_binding.duplicate(true),
		"primary_color": str(card.get("primary_color", "")),
		"asset_cost": int(card.get("primary_asset_cost", 0)),
		"action_domain": "military",
		"task_kind": task_kind,
		"target_slot_id": target_slot_id,
		"target_region_id": target_region_id,
		"target_monster_source_instance_id": target_monster_id,
		"expected_world_revision": int(combat_debug.get("revision", 0)),
		"military_target_envelope": envelope,
		"mode_prebound": true,
	}
	if task_kind == "assault_monster":
		option["target_source_generation"] = int(
			envelope.get("target_source_generation", 0)
		)
	else:
		option["expected_region_revision"] = int(
			envelope.get("expected_region_revision", -1)
		)
	return option


func _combat_option_by_identity(
	actor_id: String,
	card_instance_id: String,
	target_slot_id: String,
	target_binding: Dictionary
) -> Dictionary:
	for option_variant in legal_card_actions(actor_id):
		var option := option_variant as Dictionary
		if (
			str(option.get("card_instance_id", "")) == card_instance_id
			and str(option.get("target_slot_id", "")) == target_slot_id
		):
			if (
				target_binding.is_empty()
				or not target_binding.has("candidate_fingerprint")
				or str(target_binding.get("candidate_fingerprint", "")).is_empty()
			):
				return {}
			var canonical: Dictionary = {}
			var domain := str(option.get("action_domain", ""))
			if bool(CombatCandidate.validation_report(option).get(
				"valid",
				false
			)):
				canonical = option.duplicate(true)
			elif domain == "monster":
				canonical = CombatCandidate.monster_candidate(option, 0)
			elif domain == "military":
				canonical = CombatCandidate.military_candidate(option, 0)
			if (
				canonical.is_empty()
				or canonical.get("candidate_fingerprint")
					!= target_binding.get("candidate_fingerprint")
				or canonical.get("target_binding")
					!= target_binding.get("target_binding")
				or target_binding.get("card_action_binding", {})
					!= canonical.get("card_action_binding", {})
			):
				return {}
			return canonical
	return {}


func _resolve_combat_public_action(
	action_receipt: Dictionary,
	next_public_state: Dictionary,
	existing_checkpoint: Dictionary = {},
	source_authority_sequence: int = -1
) -> Dictionary:
	var action_domain := str(action_receipt.get("action_domain", ""))
	var action_binding := (
		action_receipt.get("action_binding", {}) as Dictionary
	)
	var actor_id := str(action_receipt.get("actor_id", ""))
	var card_action_validation := _validate_card_action_binding(
		actor_id,
		action_binding.get("card_action_binding", {}) as Dictionary
	)
	if not bool(card_action_validation.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": str(card_action_validation.get(
				"reason_code",
				"card_action_binding_invalid_before_resolution"
			)),
		}
	var authoritative_card_binding := (
		card_action_validation.get("binding", {}) as Dictionary
	)
	if (
		str(authoritative_card_binding.get("card_instance_id", ""))
			!= str(action_binding.get("source_card_instance_id", ""))
		or str(authoritative_card_binding.get("card_definition_id", ""))
			!= str(action_binding.get("source_card_definition_id", ""))
	):
		return {
			"accepted": false,
			"reason_code": "card_action_binding_identity_mismatch_before_resolution",
		}
	var combat_binding := (
		action_binding.get("combat_binding", {}) as Dictionary
	)
	var atomic_receipt_id := str(action_receipt.get("receipt_id", ""))
	var transaction_checkpoint := _combat_public_action_checkpoint(
		existing_checkpoint,
		atomic_receipt_id
	)
	if transaction_checkpoint.is_empty():
		return {
			"accepted": false,
			"reason_code": "combat_public_action_checkpoint_unavailable",
		}
	var begun := _combat_owner.call(
		"begin_public_receipt",
		atomic_receipt_id
	) as Dictionary
	if not bool(begun.get("accepted", false)):
		return _rollback_failed_combat_public_action(
			begun,
			transaction_checkpoint
		)
	var resolved_action: Dictionary
	var event_kind := ""
	var main_payload: Dictionary = {}
	var action_resolved := false
	if action_domain == "monster":
		resolved_action = _combat_owner.call(
			"resolve_monster_card_action",
			combat_binding.get("prebound_action", {}) as Dictionary
		) as Dictionary
		if not bool(resolved_action.get("accepted", false)):
			return _rollback_failed_combat_public_action(
				resolved_action,
				transaction_checkpoint
			)
		main_payload = (
			resolved_action.get("receipt", {}) as Dictionary
		).duplicate(true)
		action_resolved = str(main_payload.get("outcome_id", "")) == (
			"monster_card_resolved"
		)
		event_kind = {
			"DEPLOY_NEW": "monster_deployed",
			"REFRESH_EXISTING": "monster_refreshed",
			"UPGRADE_EXISTING": "monster_upgraded",
			"REPLACE_EXISTING": "monster_replaced",
		}.get(
			str(main_payload.get("monster_card_mode", "")),
			"monster_deployed"
		)
	else:
		resolved_action = _combat_owner.call(
			"resolve_military_action",
			str(combat_binding.get("mission_id", "")),
			_public_facilities_from_batch_state(next_public_state)
		) as Dictionary
		if not bool(resolved_action.get("accepted", false)):
			return _rollback_failed_combat_public_action(
				resolved_action,
				transaction_checkpoint
			)
		main_payload = (
			resolved_action.get("receipt", {}) as Dictionary
		).duplicate(true)
		action_resolved = str(main_payload.get("outcome", "")) == "resolved"
		var task_kind := str(main_payload.get("task_kind", ""))
		event_kind = "military_region_assault" if task_kind == (
			"assault_region"
		) else "military_monster_assault"
	var damage_result := _apply_facility_damage_intents(
		next_public_state,
		resolved_action.get("facility_damage_intents", []) as Array
	)
	if not bool(damage_result.get("accepted", false)):
		return _rollback_failed_combat_public_action(
			damage_result,
			transaction_checkpoint
		)
	next_public_state = (
		damage_result.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	var safe_boundary := _combat_owner.call(
		"complete_public_receipt",
		atomic_receipt_id,
		_asset_state,
		_public_facilities_from_batch_state(next_public_state)
	) as Dictionary
	if not bool(safe_boundary.get("accepted", false)):
		return _rollback_failed_combat_public_action(
			safe_boundary,
			transaction_checkpoint
		)
	var boundary_damage := _apply_facility_damage_intents(
		next_public_state,
		safe_boundary.get("facility_damage_intents", []) as Array
	)
	if not bool(boundary_damage.get("accepted", false)):
		return _rollback_failed_combat_public_action(
			boundary_damage,
			transaction_checkpoint
		)
	next_public_state = (
		boundary_damage.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	var public_payload_rejections_before := (
		_v075_public_card_identity_rejection_count
	)
	var public_main_payload := _public_combat_payload(main_payload)
	if _v075_public_card_identity_rejection_count != (
		public_payload_rejections_before
	):
		return _rollback_failed_combat_public_action(
			{
				"accepted": false,
				"reason_code": "public_combat_payload_private_card_identity_leak",
			},
			transaction_checkpoint
		)
	var staged_events: Array = [{
		"event_kind": event_kind,
		"payload": public_main_payload.duplicate(true),
		"receipt_id": atomic_receipt_id,
		"source_receipt_id": atomic_receipt_id,
		"source_receipt_fingerprint": str(
			action_receipt.get("receipt_fingerprint", "")
		),
		"source_authority_sequence": source_authority_sequence,
		"presentation_ordinal": 0,
	}]
	if action_domain == "military":
		staged_events.append({
			"event_kind": "military_withdrawn",
			"payload": public_main_payload.duplicate(true),
			"receipt_id": "withdrawal.%s" % atomic_receipt_id,
			"source_receipt_id": atomic_receipt_id,
			"source_receipt_fingerprint": str(
				action_receipt.get("receipt_fingerprint", "")
			),
			"source_authority_sequence": source_authority_sequence,
			"presentation_ordinal": 1,
		})
	var boundary_public_results := (
		safe_boundary.get("public_results", []) as Array
	)
	var boundary_source_receipts := (
		safe_boundary.get("resolution_receipts", []) as Array
	)
	for public_index in range(boundary_public_results.size()):
		var public_result := boundary_public_results[public_index] as Dictionary
		var source_receipt := (
			boundary_source_receipts[public_index] as Dictionary
			if public_index < boundary_source_receipts.size()
			else {}
		)
		public_payload_rejections_before = (
			_v075_public_card_identity_rejection_count
		)
		var public_result_payload := _public_combat_payload(public_result)
		if _v075_public_card_identity_rejection_count != (
			public_payload_rejections_before
		):
			return _rollback_failed_combat_public_action(
				{
					"accepted": false,
					"reason_code": (
						"public_combat_payload_private_card_identity_leak"
					),
				},
				transaction_checkpoint
			)
		staged_events.append({
			"event_kind": "monster_private_skill_resolved",
			"payload": public_result_payload,
			"receipt_id": str(public_result.get(
				"public_result_id",
				""
			)),
			"source_receipt_id": str(source_receipt.get("receipt_id", "")),
			"source_receipt_fingerprint": str(
				source_receipt.get("receipt_fingerprint", "")
			),
			"source_authority_sequence": int(
				source_receipt.get("state_revision", -1)
			),
			"presentation_ordinal": 0,
		})
	var receipts := damage_result.get("receipts", []) as Array
	receipts.append_array(
		boundary_damage.get("receipts", []) as Array
	)
	var newly_committed_receipts := (
		damage_result.get("newly_committed_receipts", []) as Array
	).duplicate(true)
	newly_committed_receipts.append_array(
		boundary_damage.get("newly_committed_receipts", []) as Array
	)
	return {
		"accepted": true,
		"reason_code": str(main_payload.get("reason_code", "")),
		"resolved": action_resolved,
		"event_kind": event_kind,
		"staged_events": staged_events,
		"combat_receipt": public_main_payload,
		"public_batch_state": next_public_state,
		"asset_state": (
			safe_boundary.get("asset_state", _asset_state) as Dictionary
		).duplicate(true),
		"facility_damage_receipts": receipts,
		"facility_damage_newly_committed_receipts": (
			newly_committed_receipts
		),
	}


func _combat_public_action_checkpoint(
	existing_checkpoint: Dictionary,
	atomic_receipt_id: String
) -> Dictionary:
	var existing_combat := existing_checkpoint.get(
		"combat_checkpoint",
		{}
	) as Dictionary
	var existing_runtime := existing_checkpoint.get(
		"runtime_combat",
		{}
	) as Dictionary
	if not existing_combat.is_empty() and not existing_runtime.is_empty():
		return {
			"combat_checkpoint": existing_combat,
			"runtime_combat": existing_runtime,
		}
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("capture_checkpoint")
		or not _combat_owner.has_method("rollback_checkpoint")
	):
		return {}
	var combat_checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.%s" % atomic_receipt_id
	) as Dictionary
	if combat_checkpoint.is_empty():
		return {}
	return {
		"combat_checkpoint": combat_checkpoint,
		"runtime_combat": _capture_combat_transaction_state(),
	}


func _rollback_failed_combat_public_action(
	failure: Dictionary,
	transaction_checkpoint: Dictionary
) -> Dictionary:
	var rollback := _rollback_combat_transaction(
		transaction_checkpoint.get("combat_checkpoint", {}) as Dictionary,
		transaction_checkpoint.get("runtime_combat", {}) as Dictionary
	)
	var result := failure.duplicate(true)
	result["transaction_rolled_back"] = bool(rollback.get("accepted", false))
	if not bool(rollback.get("accepted", false)):
		result["reason_code"] = "combat_transaction_rollback_failed"
		result["rollback_failure"] = rollback
	return result


func _resolve_combat_maintenance() -> Dictionary:
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("capture_checkpoint")
		or not _combat_owner.has_method("rollback_checkpoint")
	):
		return {
			"accepted": false,
			"reason_code": "combat_maintenance_checkpoint_unavailable",
		}
	var checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.maintenance.%s" % _batch_id()
	) as Dictionary
	if checkpoint.is_empty():
		return {
			"accepted": false,
			"reason_code": "combat_maintenance_checkpoint_unavailable",
		}
	var transaction_checkpoint := _capture_combat_transaction_state()
	var phased := _combat_owner.call(
		"set_phase",
		"maintenance_before_autonomy"
	) as Dictionary
	if not bool(phased.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			phased,
			checkpoint,
			transaction_checkpoint
		)
	var next_public_state := _facility_state.duplicate(true)
	var next_asset_state := _asset_state.duplicate(true)
	var safe_boundary := _combat_owner.call(
		"resolve_private_skill_safe_boundary",
		next_asset_state,
		_public_facilities_from_batch_state(next_public_state)
	) as Dictionary
	if not bool(safe_boundary.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			safe_boundary,
			checkpoint,
			transaction_checkpoint
		)
	next_asset_state = (
		safe_boundary.get("asset_state", next_asset_state) as Dictionary
	).duplicate(true)
	var skill_damage := _apply_facility_damage_intents(
		next_public_state,
		safe_boundary.get("facility_damage_intents", []) as Array
	)
	if not bool(skill_damage.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			skill_damage,
			checkpoint,
			transaction_checkpoint
		)
	next_public_state = (
		skill_damage.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	var facilities := _public_facilities_from_batch_state(next_public_state)
	var planned := _combat_owner.call("plan_autonomy", facilities) as Dictionary
	if not bool(planned.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			planned,
			checkpoint,
			transaction_checkpoint
		)
	var v076_monster_prepared: Dictionary = {}
	if is_instance_valid(_v076_monster_production_adapter):
		v076_monster_prepared = _v076_monster_production_adapter.call(
			"prepare_monster_autonomy_cutover",
			planned.get("plan", {}) as Dictionary
		) as Dictionary
		if not bool(v076_monster_prepared.get("accepted", false)):
			return _fail_after_maintenance_rollback(
				v076_monster_prepared,
				checkpoint,
				transaction_checkpoint
			)
		# The old V075 movement/trample receipt is removed from the only
		# production settlement plan before resolve_autonomy can reach its
		# historical writer. Target detection and basic attacks remain V075.
		_combat_owner.set(
			"_last_autonomy_plan",
			(v076_monster_prepared.get(
				"settlement_plan", {}
			) as Dictionary).duplicate(true)
		)
	var autonomy := _combat_owner.call("resolve_autonomy", facilities) as Dictionary
	if not bool(autonomy.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			autonomy,
			checkpoint,
			transaction_checkpoint
		)
	var autonomy_damage := _apply_facility_damage_intents(
		next_public_state,
		autonomy.get("facility_damage_intents", []) as Array
	)
	if not bool(autonomy_damage.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			autonomy_damage,
			checkpoint,
			transaction_checkpoint
		)
	next_public_state = (
		autonomy_damage.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	var v076_monster_submission := {
		"accepted": true,
		"reason": "",
		"submitted_count": 0,
	}
	if is_instance_valid(_v076_monster_production_adapter):
		v076_monster_submission = _v076_monster_production_adapter.call(
			"submit_prepared_monster_autonomy",
			v076_monster_prepared
		) as Dictionary
		if not bool(v076_monster_submission.get("accepted", false)):
			return _fail_after_maintenance_rollback(
				v076_monster_submission,
				checkpoint,
				transaction_checkpoint
			)
	_facility_state = next_public_state
	_asset_state = next_asset_state
	_sync_facility_slots()
	_sync_asset_balances()
	_publish_private_skill_public_results(
		safe_boundary.get("public_results", []) as Array,
		safe_boundary.get("resolution_receipts", []) as Array
	)
	var autonomy_authority_sequence := int(
		(_combat_owner.call("public_revision" if _combat_owner.get_script() == V075CombatRuntimeOwner else "debug_snapshot") as Dictionary).get("revision", -1)
	)
	for movement_variant in autonomy.get("movement_receipts", []) as Array:
		var movement := movement_variant as Dictionary
		_publish_combat_event(
			"monster_moved",
			movement,
			str(movement.get("movement_id", "")),
			str(movement.get("movement_id", "")),
			str(movement.get("movement_receipt_fingerprint", "")),
			autonomy_authority_sequence
		)
	for trample_variant in autonomy.get(
		"trample_region_receipts",
		[]
	) as Array:
		var trample := trample_variant as Dictionary
		_publish_combat_event(
			"monster_trample_resolved",
			trample,
			str(trample.get("trample_region_receipt_id", "")),
			str(trample.get("trample_region_receipt_id", "")),
			PresentationReceiptIdentity.source_fingerprint(
				str(trample.get("trample_region_receipt_id", "")),
				trample
			),
			autonomy_authority_sequence
		)
	for attack_variant in autonomy.get("basic_attack_receipts", []) as Array:
		var attack := attack_variant as Dictionary
		_publish_combat_event(
			"monster_basic_attack",
			attack,
			str(attack.get("combat_receipt_id", "")),
			str(attack.get("combat_receipt_id", "")),
			PresentationReceiptIdentity.source_fingerprint(
				str(attack.get("combat_receipt_id", "")),
				attack
			),
			autonomy_authority_sequence
		)
	var facility_receipts := (
		skill_damage.get("newly_committed_receipts", []) as Array
	).duplicate(true)
	facility_receipts.append_array(
		autonomy_damage.get("newly_committed_receipts", []) as Array
	)
	_emit_facility_damage_events(facility_receipts)
	return {
		"accepted": true,
		"reason_code": "v075_combat_maintenance_resolved",
		"autonomy": autonomy,
		"v076_monster_cutover_active": is_instance_valid(
			_v076_monster_production_adapter
		),
		"v076_monster_root_submission_count": int(
			v076_monster_submission.get("submitted_count", 0)
		),
	}


func _fail_after_maintenance_rollback(
	failure: Dictionary,
	checkpoint: Dictionary,
	transaction_checkpoint: Dictionary
) -> Dictionary:
	var rollback := _rollback_combat_authority_transaction(
		checkpoint,
		transaction_checkpoint
	)
	if not bool(rollback.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": "combat_maintenance_rollback_failed",
			"failure": failure.duplicate(true),
			"rollback": rollback,
		}
	return failure


func _rollback_combat_authority_transaction(
	checkpoint: Dictionary,
	transaction_checkpoint: Dictionary
) -> Dictionary:
	if not is_instance_valid(_combat_owner):
		return {
			"accepted": false,
			"reason_code": "combat_owner_missing_during_rollback",
		}
	var result := _combat_owner.call(
		"rollback_checkpoint",
		checkpoint
	) as Dictionary
	_restore_combat_transaction_state(transaction_checkpoint)
	return {
		"accepted": _rollback_result_accepted(result),
		"reason_code": "combat_transaction_restored"
			if _rollback_result_accepted(result)
			else "combat_transaction_restore_failed",
		"combat_rollback": result.duplicate(true),
	}


# This digest qualifies the native program for one omitted, unused read only.
# Recompute it after every Owner source change; an unqualified source falls back.
const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := "E11B24D109A6E7D8E7097CF7A393EB2EB412762CDC0F8D2EF0E1A0DFFB137FD0"
const _V076_UNUSED_REFRESH_WAREHOUSE := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")


func _v076_can_omit_unused_facility_refresh() -> bool:
	if not Thread.is_main_thread():
		return false
	var native: Script = V075RuntimeOwner as Script
	if get_script() != native or native.resource_path != "res://scripts/v075_runtime/v075_runtime_owner.gd":
		return false
	var normalized: String = native.source_code.replace(
		'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := "%s"' % _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST,
		'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := ""'
	)
	if normalized.sha256_text().to_upper() != _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST:
		return false
	# Reflect the actual imports of the discarded getter, rather than trusting
	# a read-context value as evidence of compiled program identity.
	var public_program: Script = PublicActionBatchCore as Script
	var facility_variant: Variant = public_program.get_script_constant_map().get(&"FacilityCore")
	if not (facility_variant is Script):
		return false
	var facility_program: Script = facility_variant as Script
	var constants: Dictionary = facility_program.get_script_constant_map()
	var warehouse_variant: Variant = constants.get(&"WarehouseRuntime")
	var types_variant: Variant = constants.get(&"FacilityTypes")
	var frozen_variant: Variant = public_program.get_script_constant_map().get(&"FrozenContext")
	if not (warehouse_variant is Script) or not (types_variant is Script) or not (frozen_variant is Script):
		return false
	if warehouse_variant != _V076_UNUSED_REFRESH_WAREHOUSE:
		return false
	var frozen_program: Script = frozen_variant as Script
	if constants.get(&"FrozenContext") != frozen_program or FrozenNativeContext != frozen_program \
			or (warehouse_variant as Script).get_script_constant_map().get(&"FrozenContext") != frozen_program:
		return false
	var programs: Array[Script] = [public_program, facility_program, warehouse_variant as Script, types_variant as Script, frozen_program]
	var paths: Array[String] = [
		"res://scripts/v075/runtime/v075_public_action_batch_core.gd",
		"res://scripts/v074/facility/v074_facility_runtime_core.gd",
		"res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd",
		"res://scripts/v074/facility/v074_facility_type_registry.gd",
		"res://scripts/presentation/v076_frozen_native_read_context.gd",
	]
	var digests: Array[String] = [
		"BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
		"30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
		"8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
		"4801EB041311ECF8B5D7616E58CCA49E7B1D98B14380D2F49FF1F966871250FF",
		"06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5",
	]
	for index in range(programs.size()):
		var program: Script = programs[index]
		if program != load(paths[index]) or program.resource_path != paths[index] \
				or program.source_code.sha256_text().to_upper() != digests[index]:
			return false
		# Native field lists are small String-only policy arrays. An unsupported
		# mutable constant must keep the original getter, including its behavior.
		for value: Variant in program.get_script_constant_map().values():
			if value is Array:
				for member: Variant in value as Array:
					if not (member is String):
						return false
	# The preceding full getter/slot reports warm occupied warehouse policy.
	# This bounded shape guard avoids omitting a cold or unsupported dependency;
	# it does not scan facility history or replace any rule validation.
	var catalog: Dictionary = _V076_UNUSED_REFRESH_WAREHOUSE._catalog_cache
	if catalog.is_empty() or not (catalog.get("commercial_art_key", "model.facility.warehouse.base") is String) \
			or not (catalog.get("warehouse_stock_runtime_phase", "existing_external_owner_or_deferred") is String):
		return false
	var multipliers_variant: Variant = catalog.get("solar_multipliers", {})
	if not (multipliers_variant is Dictionary):
		return false
	var multipliers: Dictionary = multipliers_variant as Dictionary
	for state: String in ["sunlit", "dark"]:
		var multiplier: Variant = multipliers.get(state, 2.0 if state == "sunlit" else 1.0)
		if typeof(multiplier) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(multiplier)):
			return false
	return true

func _apply_facility_damage_intents(
	public_batch_state: Dictionary,
	intents: Array
) -> Dictionary:
	# This boundary owns facility-effect ledgers, replay counters, and damage
	# receipts.  They can change without a player-state publication, so a prior
	# debug observer snapshot must not survive the attempt.
	_invalidate_v075_debug_snapshot_cache()
	var facility_pre_started_usec := _v076_boundary_profile_start()
	var existing_integrity := _facility_effect_integrity_report(
		_processed_facility_damage_intents,
		_facility_effect_commit_witness,
		_facility_damage_bridge_state
	)
	_record_v076_boundary_profile("facility_damage_integrity_pre", facility_pre_started_usec)
	if not bool(existing_integrity.get("green", false)):
		var existing_reason := str(existing_integrity.get(
			"reason_code",
			"facility_damage_effect_integrity_invalid"
		))
		_register_facility_effect_integrity_violation(existing_reason)
		return {
			"accepted": false,
			"reason_code": existing_reason,
			"effect_integrity": existing_integrity,
		}
	if intents.is_empty():
		return {
			"accepted": true,
			"reason_code": "facility_damage_intents_empty",
			"public_batch_state": public_batch_state.duplicate(false),
			"receipts": [],
			"newly_committed_receipts": [],
		}
	var facility_substate_started_usec := _v076_boundary_profile_start()
	var facility_state := PublicActionBatchCore.facility_substate(
		public_batch_state
	)
	_record_v076_boundary_profile("facility_damage_public_substate", facility_substate_started_usec)
	if facility_state.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_substate_missing",
		}
	var facility_bridge_capture_started_usec := _v076_boundary_profile_start()
	var processed_next := _processed_facility_damage_intents.duplicate(true)
	var witness_next := _facility_effect_commit_witness.duplicate(true)
	var bridge_state_next := _facility_damage_bridge_state.duplicate(true)
	var safe_bridge_state := _build_facility_damage_bridge_state(
		facility_state
	)
	_record_v076_boundary_profile("facility_damage_bridge_capture", facility_bridge_capture_started_usec)
	if safe_bridge_state.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_bridge_safe_boundary_failed",
		}
	if bridge_state_next.is_empty():
		bridge_state_next = safe_bridge_state
	elif (
		bridge_state_next.get("facility_slots", [])
		!= safe_bridge_state.get("facility_slots", [])
	):
		# The bridge owns its internal resolved-batch identity. Rebase only when
		# the authoritative slots changed outside the bridge; rebuilding the same
		# slots would otherwise mutate internal metadata on an exact replay.
		bridge_state_next = FacilityDamageBridge.rebase_state(
			bridge_state_next,
			safe_bridge_state.get("facility_state", {}) as Dictionary
		)
		if bridge_state_next.is_empty():
			return {
				"accepted": false,
				"reason_code": "facility_damage_bridge_rebase_failed",
			}
	var receipts: Array = []
	var newly_committed_receipts: Array = []
	var committed_receipt_count := 0
	var fizzle_receipt_count := 0
	# The initial nonempty gate and all pre/post/slot/receipt validation remain.
	# Exact identity is outside the virtual helper so a derived override cannot opt in.
	var facility_program_guard_started_usec := _v076_boundary_profile_start()
	var omit_unused_refresh: bool = get_script() == (V075RuntimeOwner as Script) and _v076_can_omit_unused_facility_refresh()
	_record_v076_boundary_profile("facility_damage_program_guard", facility_program_guard_started_usec)
	for intent_variant in intents:
		var intent := intent_variant as Dictionary
		_facility_effect_attempt_count += 1
		var facility_intent_validation_started_usec := _v076_boundary_profile_start()
		var intent_report: Dictionary = FacilityDamageIntent.validation_report(
			intent
		)
		_record_v076_boundary_profile("facility_damage_intent_validation", facility_intent_validation_started_usec)
		if not bool(intent_report.get("valid", false)):
			return {
				"accepted": false,
				"reason_code": "facility_damage_intent_invalid",
				"detail": intent_report,
			}
		var receipt_key := "%s|%s" % [
			str(intent.get("combat_receipt_id", "")),
			str(intent.get("target_facility_id", "")),
		]
		var fingerprint := str(intent.get("intent_fingerprint", ""))
		var prior_witness := witness_next.get(receipt_key, {}) as Dictionary
		var bridge_journal := (
			bridge_state_next.get("receipt_journal", {}) as Dictionary
		)
		var bridge_has_commit := bridge_journal.has(fingerprint)
		if processed_next.has(receipt_key):
			var prior := processed_next.get(receipt_key, {}) as Dictionary
			var replay_integrity := _facility_effect_entry_report(
				receipt_key,
				prior,
				prior_witness,
				bridge_journal
			)
			if not bool(replay_integrity.get("green", false)):
				var replay_reason := str(replay_integrity.get(
					"reason_code",
					"facility_damage_effect_integrity_invalid"
				))
				_register_facility_effect_integrity_violation(replay_reason)
				return {
					"accepted": false,
					"reason_code": replay_reason,
					"effect_integrity": replay_integrity,
				}
			if str(replay_integrity.get("input_fingerprint", "")) != fingerprint:
				_facility_effect_identity_collision_count += 1
				return {
					"accepted": false,
					"reason_code": "facility_damage_receipt_collision",
				}
			_facility_effect_replay_count += 1
			receipts.append(
				(prior.get("receipt", {}) as Dictionary).duplicate(true)
			)
			continue
		if not prior_witness.is_empty():
			_facility_effect_duplicate_commit_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_native_ledger_divergence",
			}
		if bridge_has_commit:
			_facility_effect_orphan_replay_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_outer_witness_missing_for_bridge_replay",
			}
		var facility_bridge_apply_started_usec := _v076_boundary_profile_start()
		var applied := FacilityDamageBridge.apply_intent(
			bridge_state_next,
			intent
		)
		_record_v076_boundary_profile("facility_damage_bridge_apply", facility_bridge_apply_started_usec)
		if not bool(applied.get("accepted", false)):
			var fizzle_reason := str(applied.get("reason_code", ""))
			var fizzle_receipt := (
				applied.get("receipt", {}) as Dictionary
			).duplicate(true)
			if (
				fizzle_reason not in [
					"facility_combat_damage_target_missing",
					"facility_combat_damage_target_not_occupied",
					"facility_combat_damage_generation_stale",
				]
				or not bool(
					FacilityDamageBridge.receipt_validation_report(
						fizzle_receipt
					).get("valid", false)
				)
			):
				return applied
			# A previously valid target can disappear earlier in the same atomic
			# combat boundary. Commit one zero-damage Fizzle Receipt and never
			# retarget; replay returns this receipt without a second effect.
			processed_next[receipt_key] = {
				"fingerprint": fingerprint,
				"receipt": fizzle_receipt.duplicate(true),
			}
			witness_next[receipt_key] = {
				"schema": FACILITY_EFFECT_WITNESS_SCHEMA,
				"input_fingerprint": fingerprint,
				"outcome_class": "fizzled",
				"receipt_fingerprint": str(fizzle_receipt.get(
					"receipt_fingerprint",
					""
				)),
			}
			receipts.append(fizzle_receipt.duplicate(true))
			newly_committed_receipts.append(fizzle_receipt.duplicate(true))
			fizzle_receipt_count += 1
			continue
		if bool(applied.get("duplicate", false)):
			_facility_effect_orphan_replay_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_unclassified_bridge_replay",
			}
		bridge_state_next = (
			applied.get("state", {}) as Dictionary
		).duplicate(true)
		var bridged_slots := applied.get(
			"facility_slots",
			[]
		) as Array
		var facility_public_replace_started_usec := _v076_boundary_profile_start()
		var local_batch := FrozenNativeContext.detached_read_only(public_batch_state)
		var bridged_batch := PublicActionBatchCore.replace_facility_slots_readonly_transaction(
			local_batch if not local_batch.is_empty() else public_batch_state,
			bridged_slots
		)
		_record_v076_boundary_profile("facility_damage_public_replace", facility_public_replace_started_usec)
		if bridged_batch.is_empty():
			return {
				"accepted": false,
				"reason_code": "facility_damage_public_batch_slot_replace_failed",
			}
		public_batch_state = bridged_batch
		# This refreshed local is never read again. Preserve the original read
		# for every unknown/derived/changed program; native validation is retained
		# at the initial gate, slot transaction, bridge and final effect reports.
		if not omit_unused_refresh:
			facility_state = PublicActionBatchCore.facility_substate(
				public_batch_state
			)
		var receipt := (
			applied.get("receipt", {}) as Dictionary
		).duplicate(true)
		processed_next[receipt_key] = {
			"fingerprint": fingerprint,
			"receipt": receipt.duplicate(true),
		}
		witness_next[receipt_key] = {
			"schema": FACILITY_EFFECT_WITNESS_SCHEMA,
			"input_fingerprint": fingerprint,
			"outcome_class": "committed",
			"receipt_fingerprint": str(receipt.get(
				"receipt_fingerprint",
				""
			)),
		}
		receipts.append(receipt.duplicate(true))
		newly_committed_receipts.append(receipt.duplicate(true))
		committed_receipt_count += 1
	var replaced := public_batch_state
	if replaced.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_public_batch_replace_failed",
		}
	var facility_post_started_usec := _v076_boundary_profile_start()
	var next_integrity := _facility_effect_integrity_report(
		processed_next,
		witness_next,
		bridge_state_next
	)
	_record_v076_boundary_profile("facility_damage_integrity_post", facility_post_started_usec)
	if not bool(next_integrity.get("green", false)):
		var next_reason := str(next_integrity.get(
			"reason_code",
			"facility_damage_effect_postcondition_invalid"
		))
		_register_facility_effect_integrity_violation(next_reason)
		return {
			"accepted": false,
			"reason_code": next_reason,
			"effect_integrity": next_integrity,
		}
	_processed_facility_damage_intents = processed_next
	_facility_effect_commit_witness = witness_next
	_facility_damage_bridge_state = bridge_state_next
	_combat_facility_damage_receipt_count += committed_receipt_count
	_combat_facility_damage_fizzle_count += fizzle_receipt_count
	return {
		"accepted": true,
		"reason_code": "facility_damage_intents_committed",
		"public_batch_state": replaced,
		"receipts": receipts,
		"newly_committed_receipts": newly_committed_receipts,
	}


# Default-OFF pending planning lane. Existing synchronous consume remains intact.
func begin_v076_military_facility_damage_plan(intents: Array, lease: Dictionary) -> Dictionary:
	var admission_started: int = Time.get_ticks_usec()
	if not Thread.is_main_thread():
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "facility_plan_main_thread_required"}
	if OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING") != "1":
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "facility_plan_experiment_disabled"}
	if _v076_damage_plan_job != null:
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "facility_plan_already_pending"}
	for value: Variant in intents:
		if not (value is Dictionary):
			return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "v076_military_facility_damage_intent_not_dictionary"}
		if str((value as Dictionary).get("damage_kind", "")) != "military_region_assault":
			return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "v076_military_facility_damage_kind_invalid"}
	var capture_started: int = Time.get_ticks_usec()
	var frozen_lease: Dictionary = FrozenNativeContext.detached_read_only(lease)
	var context: Dictionary = PublicActionBatchCore.capture_read_context()
	var context_capture_usec: int = Time.get_ticks_usec() - capture_started
	if frozen_lease.is_empty() or context.is_empty():
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "facility_plan_input_requires_original_path"}
	var freeze_started: int = Time.get_ticks_usec()
	var input: Dictionary = FrozenNativeContext.detached_read_only({
		"public_batch_state": _facility_state,
		"intents": intents,
		"processed": _processed_facility_damage_intents,
		"witnesses": _facility_effect_commit_witness,
		"bridge_state": _facility_damage_bridge_state,
		"public_context": context,
	})
	var input_freeze_usec: int = Time.get_ticks_usec() - freeze_started
	if input.is_empty():
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "facility_plan_input_requires_original_path"}
	var job: RefCounted = FacilityDamagePlanWorkerJob.new()
	var job_started: int = Time.get_ticks_usec()
	var begun: Dictionary = job.call("begin", input, frozen_lease) as Dictionary
	var worker_admission_usec: int = Time.get_ticks_usec() - job_started
	if not bool(begun.get("accepted", false)):
		job.call("close_for_shutdown")
		return begun
	_invalidate_v075_debug_snapshot_cache()
	_v076_damage_plan_serial += 1
	_v076_damage_plan_token = "facility.plan.%d.%d" % [get_instance_id(), _v076_damage_plan_serial]
	_v076_damage_plan_job = job
	_v076_damage_plan_lease = frozen_lease
	_v076_damage_plan_authority_witness = var_to_bytes(_v076_facility_damage_plan_authority_values())
	return {"accepted": true, "pending": true, "fallback_required": false, "plan_token": _v076_damage_plan_token, "input_bytes": begun.get("input_bytes", 0), "context_capture_usec": context_capture_usec, "input_freeze_usec": input_freeze_usec, "worker_admission_usec": worker_admission_usec, "admission_total_usec": Time.get_ticks_usec() - admission_started}


func poll_v076_military_facility_damage_plan(plan_token: String, lease: Dictionary) -> Dictionary:
	var poll_started: int = Time.get_ticks_usec()
	if not Thread.is_main_thread() or _v076_damage_plan_job == null or plan_token != _v076_damage_plan_token:
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "facility_plan_owner_token_invalid"}
	if not bool(_v076_damage_plan_job.call("is_completed")):
		return {"accepted": true, "pending": true, "fallback_required": false, "plan_token": plan_token, "poll_total_usec": Time.get_ticks_usec() - poll_started}
	var current_lease: Dictionary = FrozenNativeContext.detached_read_only(lease)
	var authority_fresh: bool = not current_lease.is_empty() and var_to_bytes(current_lease) == var_to_bytes(_v076_damage_plan_lease) and var_to_bytes(_v076_facility_damage_plan_authority_values()) == _v076_damage_plan_authority_witness
	var current_context: Dictionary = PublicActionBatchCore.capture_read_context()
	var freshness_check_usec: int = Time.get_ticks_usec() - poll_started
	var job: RefCounted = _v076_damage_plan_job
	var join_started: int = Time.get_ticks_usec()
	var completed: Dictionary = job.call("finish", current_lease, current_context) as Dictionary
	var join_and_proof_usec: int = Time.get_ticks_usec() - join_started
	if not authority_fresh:
		_clear_v076_facility_damage_plan_record()
		return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": "facility_plan_owner_authority_or_lease_changed"}
	if not bool(completed.get("accepted", false)):
		_clear_v076_facility_damage_plan_record()
		return completed
	var plan: Dictionary = job.call("take_finished_plan") as Dictionary
	_clear_v076_facility_damage_plan_record()
	if plan.is_empty():
		return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": "facility_plan_owned_output_missing"}
	# Only this joined private producer supplies the plan. Never accept a DTO or
	# a caller-provided trusted flag as authority. All native validations ran in it.
	var apply_started: int = Time.get_ticks_usec()
	# A debug read during the pending wait may have rebuilt the old counters.
	# Match the original boundary's invalidation for success AND early failure.
	_invalidate_v075_debug_snapshot_cache()
	var counter_deltas: Dictionary = plan.get("counter_deltas", {}) as Dictionary
	_facility_effect_attempt_count += int(counter_deltas.get("_facility_effect_attempt_count", 0))
	_facility_effect_replay_count += int(counter_deltas.get("_facility_effect_replay_count", 0))
	_facility_effect_duplicate_commit_count += int(counter_deltas.get("_facility_effect_duplicate_commit_count", 0))
	_facility_effect_identity_collision_count += int(counter_deltas.get("_facility_effect_identity_collision_count", 0))
	_facility_effect_orphan_replay_count += int(counter_deltas.get("_facility_effect_orphan_replay_count", 0))
	_combat_facility_damage_receipt_count += int(counter_deltas.get("_combat_facility_damage_receipt_count", 0))
	_combat_facility_damage_fizzle_count += int(counter_deltas.get("_combat_facility_damage_fizzle_count", 0))
	var applied: Dictionary = plan.get("result", {}) as Dictionary
	if not bool(applied.get("accepted", false)):
		return {"accepted": false, "pending": false, "fallback_required": false, "result": {
			"accepted": false,
			"reason_code": str(applied.get("reason_code", "v076_military_facility_damage_commit_rejected")),
			"detail": applied.duplicate(true),
		}}
	var updates: Dictionary = plan.get("updates", {}) as Dictionary
	if not updates.is_empty():
		_processed_facility_damage_intents = (updates.get("processed", {}) as Dictionary).duplicate(true)
		_facility_effect_commit_witness = (updates.get("witnesses", {}) as Dictionary).duplicate(true)
		_facility_damage_bridge_state = (updates.get("bridge_state", {}) as Dictionary).duplicate(true)
	_facility_state = (applied.get("public_batch_state", _facility_state) as Dictionary).duplicate(true)
	_sync_facility_slots()
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	var newly_committed: Array = (applied.get("newly_committed_receipts", []) as Array).duplicate(true)
	_emit_facility_damage_events(newly_committed)
	var receipts: Array = (applied.get("receipts", []) as Array).duplicate(true)
	var result: Dictionary = {
		"accepted": true,
		"reason_code": "v076_military_facility_damage_intents_consumed",
		"duplicate": not receipts.is_empty() and newly_committed.is_empty(),
		"receipt_count": receipts.size(),
		"newly_committed_receipt_count": newly_committed.size(),
		"receipts": receipts,
		"newly_committed_receipts": newly_committed,
	}
	return {"accepted": true, "pending": false, "fallback_required": false, "result": result, "worker_usec": completed.get("worker_usec", 0), "freshness_check_usec": freshness_check_usec, "join_and_proof_usec": join_and_proof_usec, "main_apply_usec": Time.get_ticks_usec() - apply_started, "poll_total_usec": Time.get_ticks_usec() - poll_started}


func cancel_v076_military_facility_damage_plan(plan_token: String, lease: Dictionary) -> bool:
	if not Thread.is_main_thread() or _v076_damage_plan_job == null or plan_token != _v076_damage_plan_token or var_to_bytes(lease) != var_to_bytes(_v076_damage_plan_lease):
		return false
	# Keep the job until a completed poll joins it; do not drop a live Thread.
	return bool(_v076_damage_plan_job.call("cancel"))


func close_v076_military_facility_damage_plan_for_shutdown() -> void:
	if not Thread.is_main_thread():
		return
	if _v076_damage_plan_job != null:
		_v076_damage_plan_job.call("close_for_shutdown")
	_clear_v076_facility_damage_plan_record()


func _clear_v076_facility_damage_plan_record() -> void:
	_v076_damage_plan_job = null
	_v076_damage_plan_lease = {}
	_v076_damage_plan_token = ""
	_v076_damage_plan_authority_witness = PackedByteArray()


func _v076_facility_damage_plan_authority_values() -> Dictionary:
	return {
		"owner_instance_id": get_instance_id(), "match_id": _match_id,
		"batch_number": _batch_number, "clock_msec": _clock_msec,
		"last_committed_tick": _v076_last_committed_tick,
		"facility_state": _facility_state, "processed": _processed_facility_damage_intents,
		"witnesses": _facility_effect_commit_witness, "bridge_state": _facility_damage_bridge_state,
		"attempt_count": _facility_effect_attempt_count, "replay_count": _facility_effect_replay_count,
		"duplicate_commit_count": _facility_effect_duplicate_commit_count,
		"identity_collision_count": _facility_effect_identity_collision_count,
		"orphan_replay_count": _facility_effect_orphan_replay_count,
		"damage_receipt_count": _combat_facility_damage_receipt_count,
		"fizzle_count": _combat_facility_damage_fizzle_count,
	}


func consume_v076_military_facility_damage_intents(intents: Array) -> Dictionary:
	# V076 is a consumer of the existing V075 facility-damage authority.  Keep
	# all HP/revision mutation, fizzle classification, and exact-once journals
	# inside this unique runtime Owner instead of duplicating them in Stage 4.
	for intent_variant in intents:
		if not (intent_variant is Dictionary):
			return {
				"accepted": false,
				"reason_code": "v076_military_facility_damage_intent_not_dictionary",
			}
		var intent := intent_variant as Dictionary
		if str(intent.get("damage_kind", "")) != "military_region_assault":
			return {
				"accepted": false,
				"reason_code": "v076_military_facility_damage_kind_invalid",
			}
	var applied := _apply_facility_damage_intents(
		_facility_state.duplicate(true),
		intents
	)
	if not bool(applied.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": str(applied.get(
				"reason_code",
				"v076_military_facility_damage_commit_rejected"
			)),
			"detail": applied.duplicate(true),
		}
	_facility_state = (
		applied.get("public_batch_state", _facility_state) as Dictionary
	).duplicate(true)
	_sync_facility_slots()
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	var newly_committed := (
		applied.get("newly_committed_receipts", []) as Array
	).duplicate(true)
	_emit_facility_damage_events(newly_committed)
	var receipts := (applied.get("receipts", []) as Array).duplicate(true)
	return {
		"accepted": true,
		"reason_code": "v076_military_facility_damage_intents_consumed",
		"duplicate": not receipts.is_empty() and newly_committed.is_empty(),
		"receipt_count": receipts.size(),
		"newly_committed_receipt_count": newly_committed.size(),
		"receipts": receipts,
		"newly_committed_receipts": newly_committed,
	}


func _facility_effect_integrity_report(
	processed: Dictionary,
	witnesses: Dictionary,
	bridge_state: Dictionary
) -> Dictionary:
	var invalid_bridge_state_count := 0
	var invalid_processed_entry_count := 0
	var invalid_witness_count := 0
	var ledger_divergence_count := 0
	var committed_witness_count := 0
	var fizzled_witness_count := 0
	var first_reason := ""
	var bridge_journal: Dictionary = {}
	if not bridge_state.is_empty():
		var bridge_report := FacilityDamageBridge.validation_report(bridge_state)
		if not bool(bridge_report.get("valid", false)):
			invalid_bridge_state_count += 1
			first_reason = "facility_damage_bridge_state_integrity_invalid"
		else:
			bridge_journal = (
				bridge_state.get("receipt_journal", {}) as Dictionary
			)
	elif not processed.is_empty() or not witnesses.is_empty():
		ledger_divergence_count += 1
		first_reason = "facility_damage_bridge_ledger_divergence"

	var seen_fingerprints := {}
	var committed_fingerprints := {}
	for key_variant in processed.keys():
		var receipt_key := str(key_variant)
		var entry := _facility_effect_entry_report(
			receipt_key,
			processed.get(key_variant),
			witnesses.get(receipt_key),
			bridge_journal
		)
		if not bool(entry.get("green", false)):
			var category := str(entry.get("category", "ledger"))
			if category == "processed":
				invalid_processed_entry_count += 1
			elif category == "witness":
				invalid_witness_count += 1
			else:
				ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = str(entry.get(
					"reason_code",
					"facility_damage_effect_integrity_invalid"
				))
			continue
		var fingerprint := str(entry.get("input_fingerprint", ""))
		if seen_fingerprints.has(fingerprint):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_duplicate_fingerprint_binding"
			continue
		seen_fingerprints[fingerprint] = true
		var outcome_class := str(entry.get("outcome_class", ""))
		if outcome_class == "committed":
			committed_witness_count += 1
			committed_fingerprints[fingerprint] = true
		else:
			fizzled_witness_count += 1

	for key_variant in witnesses.keys():
		if not processed.has(str(key_variant)):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_native_ledger_divergence"

	for fingerprint_variant in bridge_journal.keys():
		if not committed_fingerprints.has(str(fingerprint_variant)):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_bridge_ledger_divergence"

	var violation_count := (
		invalid_bridge_state_count
		+ invalid_processed_entry_count
		+ invalid_witness_count
		+ ledger_divergence_count
	)
	return {
		"schema": "V075FacilityEffectIntegrityReportV1",
		"green": violation_count == 0,
		"reason_code": (
			"facility_damage_effect_integrity_green"
			if violation_count == 0
			else first_reason
		),
		"processed_count": processed.size(),
		"witness_count": witnesses.size(),
		"committed_witness_count": committed_witness_count,
		"fizzled_witness_count": fizzled_witness_count,
		"bridge_commit_count": bridge_journal.size(),
		"invalid_bridge_state_count": invalid_bridge_state_count,
		"invalid_processed_entry_count": invalid_processed_entry_count,
		"invalid_witness_count": invalid_witness_count,
		"ledger_divergence_count": ledger_divergence_count,
		"violation_count": violation_count,
	}


func _facility_effect_entry_report(
	receipt_key: String,
	processed_variant: Variant,
	witness_variant: Variant,
	bridge_journal: Dictionary
) -> Dictionary:
	if not (processed_variant is Dictionary):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_entry_invalid"
		)
	var processed := processed_variant as Dictionary
	if not _facility_dictionary_has_exact_fields(
		processed,
		FACILITY_EFFECT_PROCESSED_FIELDS
	):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_entry_shape_invalid"
		)
	var fingerprint_variant: Variant = processed.get("fingerprint")
	if not _facility_fingerprint_valid(fingerprint_variant):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_fingerprint_invalid"
		)
	var fingerprint := str(fingerprint_variant)
	var receipt_variant: Variant = processed.get("receipt")
	if not (receipt_variant is Dictionary):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_invalid"
		)
	var receipt := receipt_variant as Dictionary
	if not bool(
		FacilityDamageBridge.receipt_validation_report(receipt).get(
			"valid",
			false
		)
	):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_invalid"
		)
	if str(receipt.get("intent_fingerprint", "")) != fingerprint:
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_fingerprint_divergence"
		)
	var expected_key := "%s|%s" % [
		str(receipt.get("combat_receipt_id", "")),
		str(receipt.get("target_facility_id", "")),
	]
	if receipt_key.is_empty() or receipt_key != expected_key:
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_key_divergence"
		)

	if not (witness_variant is Dictionary):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_missing_for_native_replay"
		)
	var witness := witness_variant as Dictionary
	if not _facility_dictionary_has_exact_fields(
		witness,
		FACILITY_EFFECT_WITNESS_FIELDS
	):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_shape_invalid"
		)
	if str(witness.get("schema", "")) != FACILITY_EFFECT_WITNESS_SCHEMA:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_schema_invalid"
		)
	if str(witness.get("input_fingerprint", "")) != fingerprint:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_replay_witness_collision"
		)
	var outcome_class := str(witness.get("outcome_class", ""))
	if outcome_class not in FACILITY_EFFECT_OUTCOMES:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_outcome_invalid"
		)
	var receipt_fingerprint_variant: Variant = witness.get(
		"receipt_fingerprint"
	)
	if not _facility_fingerprint_valid(receipt_fingerprint_variant):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_receipt_fingerprint_invalid"
		)
	var receipt_fingerprint := str(receipt_fingerprint_variant)
	if str(receipt.get("receipt_fingerprint", "")) != receipt_fingerprint:
		return _facility_effect_entry_failure(
			"ledger",
			"facility_damage_processed_witness_receipt_divergence"
		)

	var bridge_has_commit := bridge_journal.has(fingerprint)
	if outcome_class == "committed":
		if not bool(receipt.get("accepted", false)) or not bridge_has_commit:
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_ledger_divergence"
			)
		var bridge_receipt_variant: Variant = bridge_journal.get(fingerprint)
		if not (bridge_receipt_variant is Dictionary):
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_receipt_invalid"
			)
		var bridge_receipt := bridge_receipt_variant as Dictionary
		if (
			not bool(FacilityDamageBridge.receipt_validation_report(
				bridge_receipt
			).get("valid", false))
			or bridge_receipt != receipt
		):
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_receipt_collision"
			)
	elif bool(receipt.get("accepted", true)) or bridge_has_commit:
		return _facility_effect_entry_failure(
			"ledger",
			"facility_damage_bridge_ledger_divergence"
		)

	return {
		"green": true,
		"reason_code": "facility_damage_effect_entry_green",
		"category": "",
		"input_fingerprint": fingerprint,
		"outcome_class": outcome_class,
	}


func _facility_effect_entry_failure(
	category: String,
	reason_code: String
) -> Dictionary:
	return {
		"green": false,
		"reason_code": reason_code,
		"category": category,
		"input_fingerprint": "",
		"outcome_class": "",
	}


func _facility_dictionary_has_exact_fields(
	value: Dictionary,
	fields: Array
) -> bool:
	if value.size() != fields.size():
		return false
	for field_variant in fields:
		if not value.has(str(field_variant)):
			return false
	return true


func _facility_fingerprint_valid(value: Variant) -> bool:
	if not (value is String):
		return false
	var fingerprint := str(value)
	return (
		fingerprint.length() == 64
		and fingerprint == fingerprint.to_lower()
		and fingerprint.is_valid_hex_number(false)
	)


func _register_facility_effect_integrity_violation(
	reason_code: String
) -> void:
	if reason_code in [
		"facility_damage_native_ledger_divergence",
		"facility_damage_duplicate_fingerprint_binding",
	]:
		_facility_effect_duplicate_commit_count += 1
	elif "collision" in reason_code or "fingerprint" in reason_code:
		_facility_effect_identity_collision_count += 1
	else:
		_facility_effect_orphan_replay_count += 1


func _build_facility_damage_bridge_state(
	facility_state: Dictionary
) -> Dictionary:
	var players := (
		facility_state.get("player_ids", []) as Array
	).duplicate()
	var hidden_order := (
		facility_state.get(
			"frozen_hidden_lead_order_at_batch_lock",
			[]
		) as Array
	).duplicate()
	if players.is_empty() or hidden_order.is_empty():
		return {}
	var empty_queues := {}
	for player_id_variant in players:
		empty_queues[str(player_id_variant)] = []
	var bridge_token := str(
		facility_state.get("batch_id", "")
	).sha256_text().left(24)
	var safe_state := FacilityCore.lock_batch(
		"batch.v075.combat.bridge.%s" % bridge_token,
		players,
		hidden_order,
		empty_queues,
		_facility_slots_from_state(facility_state),
		bool(facility_state.get(
			"production_runtime_connected",
			false
		))
	)
	if safe_state.is_empty() or str(
		safe_state.get("status", "")
	) != "resolved":
		return {}
	return FacilityDamageBridge.create_state(safe_state)


func _facility_slots_from_state(facility_state: Dictionary) -> Array:
	var slots := facility_state.get("facility_slots", {}) as Dictionary
	var slot_ids: Array[String] = []
	for slot_id_variant in slots.keys():
		slot_ids.append(str(slot_id_variant))
	slot_ids.sort()
	var result: Array = []
	for slot_id in slot_ids:
		result.append(
			(slots.get(slot_id, {}) as Dictionary).duplicate(true)
		)
	return result

func _public_facilities_from_batch_state(state: Dictionary) -> Array:
	var facility_state := state.get("facility_substate", {}) as Dictionary
	if facility_state.is_empty():
		return []
	var slots := facility_state.get("facility_slots", {}) as Dictionary
	var slot_ids: Array[String] = []
	for slot_id_variant in slots.keys():
		slot_ids.append(str(slot_id_variant))
	slot_ids.sort()
	var rows: Array = []
	for slot_id in slot_ids:
		var row := _v075_public_facility_row(
			slots.get(slot_id, {}) as Dictionary
		)
		if _facility_is_publicly_occupied(row):
			rows.append(row)
	return rows


func _public_action_receipt(
	action_receipt: Dictionary,
	combat_result: Dictionary,
	resolved: bool
) -> Dictionary:
	var domain := str(action_receipt.get("action_domain", "facility"))
	var outcome_id := str(action_receipt.get("outcome_id", ""))
	var reason_code := str(action_receipt.get("reason_code", ""))
	if domain == "commodity":
		return {
			"accepted": true,
			"combat_receipt_id": str(action_receipt.get("receipt_id", "")),
			"anonymous_action_id": str(action_receipt.get("anonymous_action_id", "")),
			"action_domain": "commodity",
			"outcome_id": "commodity_action_resolved" if resolved else "commodity_action_fizzled",
			"reason_code": "commodity_install_committed" if resolved else "commodity_install_bound_target_changed",
			"effect_committed": resolved,
			"asset_reservation_released": not resolved,
			"normal_card_destination": "commodity_inventory_consumed" if resolved else "commodity_inventory_released",
			"action_slot_refunded": false,
			"player_message": "商品配置已生效" if resolved else "原设施条件已变化，商品已返回库存，本次行动不补回",
		}
	if domain in ["monster", "military"]:
		outcome_id = (
			"%s_action_resolved" % domain
			if resolved
			else "%s_action_fizzled" % domain
		)
		reason_code = str(combat_result.get("reason_code", reason_code))
	return {
		"accepted": true,
		"combat_receipt_id": str(action_receipt.get("receipt_id", "")),
		"anonymous_action_id": str(action_receipt.get(
			"anonymous_action_id",
			""
		)),
		"action_domain": domain,
		"event_kind": str(combat_result.get("event_kind", "")),
		"outcome_id": outcome_id,
		"reason_code": reason_code,
		"facility_created": bool(action_receipt.get("facility_created", false)),
		"facility_upgraded": bool(action_receipt.get("facility_upgraded", false)),
		"facility_repaired": bool(action_receipt.get("facility_repaired", false)),
		"asset_reservation_released": not resolved,
		"normal_card_destination": "discard",
		"action_slot_refunded": false,
		"combat_public_result": (
			combat_result.get("combat_receipt", {}) as Dictionary
		).duplicate(true),
	}


func _attach_public_facility_resolution_fields(
	receipt: Dictionary,
	action: Dictionary
) -> void:
	# These are public aftermath facts, not private card/actor bindings.  Keep
	# the source instance and owner out of the projection while giving the
	# resolution theater enough information to name the facility, target region,
	# action mode, and visible effect.
	var binding := action.get("card_action_binding", {}) as Dictionary
	var nested_action := action.get("facility_action", {}) as Dictionary
	for field_name in [
		"facility_type",
		"industry_id",
		"facility_action_mode",
		"target_region_id",
		"target_slot_id",
	]:
		var value := str(action.get(field_name, ""))
		if value.is_empty():
			value = str(binding.get(field_name, ""))
		if value.is_empty():
			value = str(nested_action.get(field_name, ""))
		if value.is_empty() and field_name == "target_region_id":
			value = str(action.get("region_id", binding.get(
				"region_id",
				nested_action.get("region_id", "")
			)))
		if value.is_empty() and field_name == "target_slot_id":
			value = str(action.get("slot_id", binding.get(
				"slot_id",
				nested_action.get("slot_id", "")
			)))
		if not value.is_empty():
			receipt[field_name] = value
	if str(receipt.get("outcome_id", "")) == "facility_action_fizzled":
		receipt["public_effect_label"] = "设施行动未生效"
		return
	var mode := str(receipt.get("facility_action_mode", ""))
	receipt["public_effect_label"] = {
		"BUILD_NEW": "设施建成",
		"UPGRADE_OWN": "设施升级",
		"REPAIR_OWN": "设施修复",
	}.get(mode, "设施效果已展示")


func _publish_combat_event(
	event_kind: String,
	payload: Dictionary,
	observer_correlation_id: String,
	source_receipt_id: String,
	source_receipt_fingerprint: String,
	source_authority_sequence: int,
	presentation_ordinal: int = 0
) -> void:
	# Public, presentation, and telemetry observers advance synchronously below
	# without necessarily emitting a player snapshot.  Clear any prior debug
	# aggregate before validation and again after all observers have consumed it.
	_invalidate_v075_debug_snapshot_cache()
	if (
		event_kind.is_empty()
		or observer_correlation_id.is_empty()
		or source_receipt_id.is_empty()
		or not PresentationReceiptIdentity.valid_sha256(
			source_receipt_fingerprint
		)
		or source_authority_sequence < 0
		or presentation_ordinal < 0
	):
		_presentation_identity_rejection_count += 1
		return
	var rejection_count_before := _v075_public_card_identity_rejection_count
	var receipt := _public_combat_payload(payload)
	if _v075_public_card_identity_rejection_count != rejection_count_before:
		return
	if _private_card_identity_leak_count(receipt) > 0:
		# `_public_combat_payload` normally rejects before this point. Keep the
		# emission boundary fail-closed if the sanitizer contract ever regresses.
		_register_private_card_identity_rejection(
			_private_card_identity_leak_count(receipt)
		)
		return
	receipt["combat_receipt_id"] = observer_correlation_id
	receipt["event_kind"] = event_kind
	receipt["ruleset_id"] = V075_RULESET_ID
	receipt["batch_id"] = _batch_id()
	var presentation_receipt := PresentationReceiptIdentity.build_public(
		source_receipt_id,
		source_receipt_fingerprint,
		source_authority_sequence,
		event_kind,
		presentation_ordinal,
		V075_RULESET_ID,
		_match_id,
		receipt,
		observer_correlation_id
	)
	var presentation_validation := PresentationReceiptIdentity.validate(
		presentation_receipt
	)
	if not bool(presentation_validation.get("valid", false)):
		_presentation_identity_rejection_count += 1
		return
	_combat_public_receipt_count += 1
	_combat_public_history.append(receipt.duplicate(true))
	resolution_presented.emit(receipt.duplicate(true))
	combat_presentation_receipt_ready.emit(
		presentation_receipt.duplicate(true)
	)
	_invalidate_v075_debug_snapshot_cache()


func _publish_private_skill_public_results(
	public_results: Array,
	source_receipts: Array
) -> void:
	for source_index in range(public_results.size()):
		var public_result := public_results[source_index] as Dictionary
		var source_receipt := (
			source_receipts[source_index] as Dictionary
			if source_index < source_receipts.size()
			else {}
		)
		_publish_combat_event(
			"monster_private_skill_resolved",
			public_result,
			str(public_result.get("public_result_id", "")),
			str(source_receipt.get("receipt_id", "")),
			str(source_receipt.get("receipt_fingerprint", "")),
			int(source_receipt.get("state_revision", -1))
		)


func consume_combat_presentation_cue(cue: Dictionary) -> Dictionary:
	return _combat_telemetry_bridge.call(
		"consume_public_cue",
		cue,
		_batch_id()
	) as Dictionary


func combat_presentation_consumer() -> Node:
	return _combat_presentation_consumer


func _connect_combat_observers() -> void:
	if not is_instance_valid(_combat_presentation_consumer):
		_combat_presentation_consumer = CombatPresentationConsumer.new()
		_combat_presentation_consumer.name = "V075CombatPresentationConsumer"
		add_child(_combat_presentation_consumer)
	var telemetry_receipt := Callable(
		_combat_telemetry_bridge,
		"consume_public_receipt"
	)
	if not resolution_presented.is_connected(telemetry_receipt):
		resolution_presented.connect(telemetry_receipt)
	var presentation_receipt := Callable(
		_combat_presentation_consumer,
		"consume_receipt"
	)
	if not combat_presentation_receipt_ready.is_connected(
		presentation_receipt
	):
		combat_presentation_receipt_ready.connect(presentation_receipt)
	var telemetry_cue := Callable(
		_combat_telemetry_bridge,
		"consume_public_cue"
	)
	if not _combat_presentation_consumer.is_connected(
		"presentation_cue_ready",
		telemetry_cue
	):
		_combat_presentation_consumer.connect(
			"presentation_cue_ready",
			telemetry_cue
		)


func _emit_facility_damage_events(receipts: Array) -> void:
	for receipt_variant in receipts:
		var receipt := receipt_variant as Dictionary
		var payload := receipt.duplicate(true)
		payload["facility_type"] = str(
			receipt.get(
				"facility_type",
				receipt.get("target_facility_type", "")
			)
		)
		payload["damage_amount"] = int(receipt.get("applied_damage", 0))
		payload["damage_before"] = int(
			receipt.get("damage_points_before", 0)
		)
		payload["damage_after"] = int(
			receipt.get("damage_points_after", 0)
		)
		payload["facility_damage_state"] = "damaged"
		if not bool(receipt.get("accepted", false)):
			payload["facility_damage_state"] = "fizzled"
			_publish_combat_event(
				"facility_combat_damage_fizzled",
				payload,
				"facility.fizzle.%s.%s" % [
					str(receipt.get("combat_receipt_id", "")),
					str(receipt.get("target_facility_id", "")),
				],
				str(receipt.get("receipt_id", "")),
				str(receipt.get("receipt_fingerprint", "")),
				int(receipt.get("bridge_revision_after", -1))
			)
			continue
		if bool(receipt.get("facility_destroyed", false)):
			payload["facility_damage_state"] = "destroyed"
			payload["destroyed"] = true
		_publish_combat_event(
			"facility_combat_damaged",
			payload,
			"facility.%s.%s" % [
				str(receipt.get("combat_receipt_id", "")),
				str(receipt.get("target_facility_id", "")),
			],
			str(receipt.get("receipt_id", "")),
			str(receipt.get("receipt_fingerprint", "")),
			int(receipt.get("bridge_revision_after", -1))
		)


func _capture_combat_transaction_state() -> Dictionary:
	return {
		"facility_damage_bridge_state": (
			_facility_damage_bridge_state.duplicate(true)
		),
		"processed_facility_damage_intents": (
			_processed_facility_damage_intents.duplicate(true)
		),
		"facility_effect_commit_witness": (
			_facility_effect_commit_witness.duplicate(true)
		),
		"combat_facility_damage_receipt_count": (
			_combat_facility_damage_receipt_count
		),
		"combat_facility_damage_fizzle_count": (
			_combat_facility_damage_fizzle_count
		),
		"combat_public_receipt_count": _combat_public_receipt_count,
		"combat_public_history": _combat_public_history.duplicate(true),
		"presentation_identity_rejection_count": (
			_presentation_identity_rejection_count
		),
		"v076_monster_production_receipt_fingerprint_by_id": (
			_v076_monster_production_receipt_fingerprint_by_id.duplicate(true)
		),
		"v076_monster_production_commit_count": (
			_v076_monster_production_commit_count
		),
		"v076_monster_production_duplicate_count": (
			_v076_monster_production_duplicate_count
		),
		"v076_monster_production_collision_count": (
			_v076_monster_production_collision_count
		),
	}


func _restore_combat_transaction_state(checkpoint: Dictionary) -> void:
	_facility_damage_bridge_state = (
		checkpoint.get("facility_damage_bridge_state", {}) as Dictionary
	).duplicate(true)
	_processed_facility_damage_intents = (
		checkpoint.get(
			"processed_facility_damage_intents",
			{}
		) as Dictionary
	).duplicate(true)
	_facility_effect_commit_witness = (
		checkpoint.get("facility_effect_commit_witness", {}) as Dictionary
	).duplicate(true)
	_combat_facility_damage_receipt_count = int(
		checkpoint.get("combat_facility_damage_receipt_count", 0)
	)
	_combat_facility_damage_fizzle_count = int(
		checkpoint.get("combat_facility_damage_fizzle_count", 0)
	)
	_combat_public_receipt_count = int(
		checkpoint.get("combat_public_receipt_count", 0)
	)
	_combat_public_history = (
		checkpoint.get("combat_public_history", []) as Array
	).duplicate(true)
	_presentation_identity_rejection_count = int(
		checkpoint.get("presentation_identity_rejection_count", 0)
	)
	_v076_monster_production_receipt_fingerprint_by_id = (
		checkpoint.get(
			"v076_monster_production_receipt_fingerprint_by_id",
			{}
		) as Dictionary
	).duplicate(true)
	_v076_monster_production_commit_count = int(checkpoint.get(
		"v076_monster_production_commit_count",
		0
	))
	_v076_monster_production_duplicate_count = int(checkpoint.get(
		"v076_monster_production_duplicate_count",
		0
	))
	_v076_monster_production_collision_count = int(checkpoint.get(
		"v076_monster_production_collision_count",
		0
	))
	# Transaction checkpoints are also used by exact-once/fail-closed probes.
	# Restoring authority must invalidate any aggregate built from the displaced
	# ledgers, counters, public history, presentation, or telemetry state.
	_invalidate_v075_debug_snapshot_cache()


func _rollback_combat_transaction(
	combat_checkpoint: Dictionary,
	runtime_checkpoint: Dictionary
) -> Dictionary:
	var combat_result := {}
	if (
		is_instance_valid(_combat_owner)
		and _combat_owner.has_method("rollback_checkpoint")
		and not combat_checkpoint.is_empty()
	):
		combat_result = _combat_owner.call(
			"rollback_checkpoint",
			combat_checkpoint
		) as Dictionary
	_restore_combat_transaction_state(runtime_checkpoint)
	var accepted := _rollback_result_accepted(combat_result)
	return {
		"accepted": accepted,
		"reason_code": (
			"combat_transaction_rolled_back"
			if accepted
			else "combat_owner_rollback_failed"
		),
		"combat_result": combat_result.duplicate(true),
	}


func _public_combat_payload(source: Dictionary) -> Dictionary:
	var result := {}
	var public_target := source.get("public_target", {}) as Dictionary
	var public_result := source.get("public_result", {}) as Dictionary
	for field_name in PUBLIC_COMBAT_FIELDS:
		if source.has(field_name):
			result[field_name] = _pure_copy(source.get(field_name))
		elif public_target.has(field_name):
			result[field_name] = _pure_copy(public_target.get(field_name))
		elif public_result.has(field_name):
			result[field_name] = _pure_copy(public_result.get(field_name))
	# A resolved skill exposes its actual public target, never a queued or
	# future private target. Preserve that identity in the existing public
	# dialect so the battle stage can identify both visible combatants.
	var target_kind := str(public_target.get("target_kind", ""))
	var resolved_target_id := str(public_target.get("target_id", ""))
	if not resolved_target_id.is_empty():
		if target_kind == "monster" and not result.has("target_monster_source_instance_id"):
			result["target_monster_source_instance_id"] = resolved_target_id
		elif target_kind == "facility" and not result.has("target_facility_id"):
			result["target_facility_id"] = resolved_target_id
	# The validated military receipt publishes its allocated intent damage
	# under a legacy name. Preserve that authoritative amount in the existing
	# public display dialect; do not infer HP or expose its private ledger.
	var allocated_damage: Variant = source.get("allocated_damage_total", null)
	if str(source.get("task_kind", "")) in ["assault_region", "assault_monster"] \
			and not result.has("damage_amount") and allocated_damage is int \
			and int(allocated_damage) >= 0:
		result["damage_amount"] = int(allocated_damage)
	var leak_count := _private_card_identity_leak_count(result)
	if leak_count > 0:
		_register_private_card_identity_rejection(leak_count)
		return {}
	return result


func _private_card_identity_leak_count(value: Variant) -> int:
	if (
		not is_instance_valid(_combat_projection_adapter)
		or not _combat_projection_adapter.has_method(
			"private_card_identity_leak_count"
		)
	):
		return 1
	return int(_combat_projection_adapter.call(
		"private_card_identity_leak_count",
		value
	))


func _register_private_card_identity_rejection(count: int) -> void:
	var positive_count := maxi(1, count)
	# Privacy rejection is deliberately fail-closed and returns no projection,
	# but its two audit counters must never remain hidden behind an old cache.
	_invalidate_v075_debug_snapshot_cache()
	_v075_public_card_identity_rejection_count += positive_count
	_hidden_info_violation_count += positive_count


func _combat_player_private_facts(
	viewer_id: String,
	published_legal_actions: Array,
	canonical_snapshot: Dictionary
) -> Dictionary:
	# This canonical DTO was just built for this viewer in the same call.
	# It has not crossed a frame, tick, cache boundary or consumer mutation.
	if (
		not _player_ids.has(viewer_id)
		or str(canonical_snapshot.get("viewer_id", "")) != viewer_id
		or str(canonical_snapshot.get("ruleset_id", "")) != V075_RULESET_ID
	):
		return {}
	var dbg_value: Variant = canonical_snapshot.get("personal_dbg")
	if not (dbg_value is Dictionary):
		return {}
	var dbg_projection := dbg_value as Dictionary
	if (
		str(dbg_projection.get("schema_id", "")) != DBG_CORE.PLAYER_PROJECTION_SCHEMA_ID
		or str(dbg_projection.get("visibility_scope", "")) != "viewer_private"
		or not DBG_CORE.projection_is_private_safe(dbg_projection)
	):
		return {}
	var facts_value: Variant = dbg_projection.get("facts")
	if not (facts_value is Dictionary):
		return {}
	var hand_value: Variant = (facts_value as Dictionary).get("hand")
	if not (hand_value is Array):
		return {}
	var military_selected := false
	for card_variant in hand_value as Array:
		if (
			not (card_variant is Dictionary)
			or typeof((card_variant as Dictionary).get("card_type")) != TYPE_STRING
		):
			return {}
		if CardDefinitionsV075.card_domain(
			str((card_variant as Dictionary).get("card_type", ""))
		) == "military":
			military_selected = true
			break
	var has_region := false
	var has_monster := false
	var military_options: Array[Dictionary] = []
	for option_variant in published_legal_actions:
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "")) != "military":
			continue
		var private_option := _military_private_option(option, viewer_id)
		if private_option.is_empty():
			continue
		military_options.append(private_option)
		if str(option.get("task_kind", "")) == "assault_region":
			has_region = true
		elif str(option.get("task_kind", "")) == "assault_monster":
			has_monster = true
	return {
		"military_card_selected": military_selected,
		"can_assault_region": has_region,
		"can_assault_monster": has_monster,
		"military_options": military_options,
	}


func _combat_ai_private_facts(actor_id: String, include_card_options: bool = true) -> Dictionary:
	var private_facts_started_usec := _v076_boundary_profile_start()
	var monster_options_by_card: Dictionary = {}
	var military_options_by_card: Dictionary = {}
	var military_options: Array[Dictionary] = []
	var options_started_usec := _v076_boundary_profile_start()
	for option_variant in (legal_card_actions(actor_id) if include_card_options else []):
		var option := option_variant as Dictionary
		var card_id := str(option.get("card_instance_id", ""))
		var domain := str(option.get("action_domain", ""))
		if domain == "monster":
			var default_row := {
				"card_instance_id": card_id,
				"card_definition_id": str(option.get("card_definition_id", "")),
				"card_rank": int(option.get("card_rank", 0)),
				"options": [],
			}
			var row := monster_options_by_card.get(
				card_id,
				default_row
			) as Dictionary
			var option_rows := row.get("options", []) as Array
			option_rows.append(option.duplicate(true))
			row["options"] = option_rows
			monster_options_by_card[card_id] = row
		elif domain == "military":
			var private_option := _military_private_option(option, actor_id)
			if private_option.is_empty():
				continue
			military_options.append(private_option)
			var default_row := {
				"card_instance_id": card_id,
				"card_definition_id": str(option.get("card_definition_id", "")),
				"options": [],
			}
			var row := military_options_by_card.get(
				card_id,
				default_row
			) as Dictionary
			var option_rows := row.get("options", []) as Array
			option_rows.append(private_option.duplicate(true))
			row["options"] = option_rows
			military_options_by_card[card_id] = row
	_record_v076_boundary_profile("private_skill_facts_card_options", options_started_usec)
	var owned: Array = []
	var zone_started_usec := _v076_boundary_profile_start()
	var zone := _v075_owner_skill_zone(
		actor_id,
		_public_occupied_facilities()
	)
	_record_v076_boundary_profile("private_skill_facts_zone_query", zone_started_usec)
	var zone_transform_started_usec := _v076_boundary_profile_start()
	for source_variant in zone:
		var source := (source_variant as Dictionary).duplicate(true)
		var skills: Array = []
		var source_skills: Variant = source.get("skills", [])
		if source_skills is Array:
			for skill_variant in source_skills as Array:
				var skill := (skill_variant as Dictionary).duplicate(true)
				var contract := skill.get("target_contract", {}) as Dictionary
				skill["target_contract"] = _ai_target_contract(
					str(contract.get("target_kind", ""))
				)
				skills.append(skill)
		source["private_skills"] = skills
		source.erase("skills")
		owned.append(source)
	_record_v076_boundary_profile("private_skill_facts_zone_transform", zone_transform_started_usec)
	var asset_view_started_usec := _v076_boundary_profile_start()
	var asset_view := ASSET_BATCH_CORE.monster_skill_available_asset_view(
		_asset_state,
		actor_id
	)
	_record_v076_boundary_profile("private_skill_facts_asset_view", asset_view_started_usec)
	var private_facts := {
		"viewer_player_id": actor_id,
		"monster_mode_capabilities": CapabilityCatalog.monster_card_modes(),
		"military_mission_capabilities": CapabilityCatalog.military_mission_kinds(),
		"monster_card_options": monster_options_by_card.values(),
		"military_card_options": military_options_by_card.values(),
		"military_options": military_options,
		"owned_monsters": owned,
		"available_unreserved_assets": (
			asset_view.get("own_available_assets", {}) as Dictionary
		).duplicate(true),
	}
	_record_v076_boundary_profile("private_skill_private_facts", private_facts_started_usec)
	return private_facts


func _combat_ai_public_facts() -> Dictionary:
	var public_facts_started_usec := _v076_boundary_profile_start()
	var public_facts := {
		"phase": str(_combat_owner.call("ai_phase" if _combat_owner.get_script() == V075CombatRuntimeOwner else "debug_snapshot").get("phase", "batch_active")),
		"facilities": _public_occupied_facilities(),
		"monsters": _v075_public_monsters(),
		"regions": _runtime_region_ids(),
	}
	_record_v076_boundary_profile("private_skill_public_facts", public_facts_started_usec)
	return public_facts


func _military_private_option(
	option: Dictionary,
	owner_player_id: String
) -> Dictionary:
	var canonical: Dictionary = {}
	if bool(CombatCandidate.validation_report(option).get("valid", false)):
		canonical = option.duplicate(true)
	else:
		canonical = CombatCandidate.military_candidate(option, 0)
	if canonical.is_empty():
		return {}
	option = canonical
	var task_kind := str(option.get("task_kind", ""))
	var target_monster_id := str(option.get(
		"target_monster_source_instance_id",
		""
	))
	var target_generation := int(option.get("target_source_generation", 0))
	var primary_color := str(option.get("primary_color", ""))
	var primary_cost := int(option.get("primary_asset_cost", -1))
	if primary_cost < 0:
		return {}
	var asset_cost_by_color := (
		option.get("asset_cost", {}) as Dictionary
	).duplicate(true)
	var projected := {
		"option_id": str(option.get("option_id", "")),
		"candidate_id": str(option.get("candidate_id", "")),
		"candidate_fingerprint": str(option.get("candidate_fingerprint", "")),
		"owner_player_id": owner_player_id,
		"card_instance_id": str(option.get("card_instance_id", "")),
		"card_definition_id": str(option.get("card_definition_id", "")),
		"card_generation": int(option.get("card_generation", 0)),
		"card_action_binding": (
			option.get("card_action_binding", {}) as Dictionary
		).duplicate(true),
		"target_slot_id": str(option.get("target_slot_id", "")),
		"task_kind": task_kind,
		"target_region_id": str(option.get("target_region_id", "")),
		"target_monster_source_instance_id": target_monster_id,
		"asset_cost_by_color": asset_cost_by_color,
		"primary_color": primary_color,
		"asset_cost": primary_cost,
		"primary_asset_cost": primary_cost,
		"expected_world_revision": int(option.get("expected_world_revision", 0)),
		"military_target_envelope": (
			option.get("military_target_envelope", {}) as Dictionary
		).duplicate(true),
		"target_binding": (
			option.get("target_binding", {}) as Dictionary
		).duplicate(true),
		"enabled": true,
		"disabled_reason": "none",
		"action_domain": "military",
	}
	if task_kind == "assault_monster":
		projected["target_source_generation"] = target_generation
	else:
		projected["expected_region_revision"] = int(
			option.get("expected_region_revision", -1)
		)
	return projected


func _v075_ai_seat_label(actor_id: String) -> String:
	var seat_index := _player_ids.find(actor_id)
	return "AI玩家 %d" % maxi(1, seat_index)


func _v075_observation_forbidden_field_count(
	value: Variant,
	forbidden_fields: Array
) -> int:
	var count := 0
	if value is Dictionary:
		for key_variant in (value as Dictionary).keys():
			var key := str(key_variant)
			if forbidden_fields.has(key):
				count += 1
			count += _v075_observation_forbidden_field_count(
				(value as Dictionary).get(key_variant),
				forbidden_fields
			)
	elif value is Array:
		for item in value as Array:
			count += _v075_observation_forbidden_field_count(
				item,
				forbidden_fields
			)
	return count


func _v075_observation_unexpected_field_count(observation: Dictionary) -> int:
	var count := 0
	for key_variant in observation.keys():
		if not V076_AI_OBSERVATION_ALLOWED_FIELDS.has(str(key_variant)):
			count += 1
	return count


func _v075_record_ai_observation_witness(
	actor_id: String,
	observation: Dictionary
) -> Dictionary:
	if actor_id == _local_player_id or actor_id.is_empty():
		return {}
	var observation_stage_started_usec := Time.get_ticks_usec()
	var canonical := observation.get("canonical_observation", {}) as Dictionary
	observation_stage_started_usec = Time.get_ticks_usec()
	var validation := V074AIMapAdapter.validation_report(canonical)
	_record_combat_projection_performance("ai_witness_validation", Time.get_ticks_usec() - observation_stage_started_usec)
	if not bool(validation.get("valid", false)):
		return {}
	_v075_ai_observation_witness_sequence += 1
	var sequence := _v075_ai_observation_witness_sequence
	var row := {
		"schema": "V076AIObservationAuthorityWitnessV1",
		"witness_id": "ai.observation.%s.%04d" % [_match_id, sequence],
		"sequence": sequence,
		"batch_id": _batch_id(),
		"actor_id": actor_id,
		"viewer_id": str(canonical.get("viewer_id", "")),
		"observation_id": str(canonical.get("observation_id", "")),
		"adapter_id": str(canonical.get("adapter_id", "")),
		"visibility_scope_id": str(canonical.get("visibility_scope_id", "")),
		"authorization_revision": int(canonical.get(
			"authorization_revision", -1
		)),
		"source_revision": int(canonical.get("source_revision", -1)),
		"component_source_revisions": (
			canonical.get("source_revisions", {}) as Dictionary
		).duplicate(true),
		"source_fingerprint_by_domain": (
			canonical.get(
				"source_projection_fingerprints", {}
			) as Dictionary
		).duplicate(true),
		"allowed_field_manifest": (
			V076_AI_OBSERVATION_ALLOWED_FIELDS.duplicate()
		),
		"canonical_allowed_field_manifest": (
			V074AIMapAdapter.OBSERVATION_FIELDS.duplicate()
		),
		"canonical_observation_fingerprint": str(canonical.get(
			"observation_fingerprint", ""
		)),
		"outer_observation_sha256": (
			_v076_profiled_ai_witness_sha256(observation, "ai_witness_outer_sha256")
		),
		"canonical_validation_reason": str(validation.get(
			"reason_code", "valid"
		)),
		"unexpected_top_level_field_count": (
			_v076_profiled_ai_witness_unexpected_count(observation)
		),
		"forbidden_source_field_count": (
			_v076_profiled_ai_witness_forbidden_count(
				canonical,
				V074AIMapAdapter.FORBIDDEN_INFORMATION_KEYS,
				"ai_witness_canonical_forbidden_scan"
			)
		),
		"private_leak_field_count": (
			_v076_profiled_ai_witness_forbidden_count(
				observation,
				V076_AI_OBSERVATION_EXTRA_FORBIDDEN_FIELDS,
				"ai_witness_outer_forbidden_scan"
			)
		),
		"combat_hidden_info_violation_count": int(observation.get(
			"combat_hidden_info_violation_count", 0
		)),
		"public_action_receipt_ids": [],
		"latest_public_action_receipt_id": "",
		"witness_fingerprint": "",
	}
	observation_stage_started_usec = Time.get_ticks_usec()
	row["witness_fingerprint"] = V076StateCodec.fingerprint(
		_v076_without_field(row, "witness_fingerprint")
	)
	_record_combat_projection_performance("ai_witness_fingerprint", Time.get_ticks_usec() - observation_stage_started_usec)
	observation_stage_started_usec = Time.get_ticks_usec()
	_v075_ai_observation_witness_by_actor[actor_id] = row.duplicate(true)
	_invalidate_v075_debug_snapshot_cache()
	_record_combat_projection_performance("ai_witness_store", Time.get_ticks_usec() - observation_stage_started_usec)
	return row


func _v076_profiled_ai_witness_sha256(value: Variant, section: String) -> String:
	var started_usec := Time.get_ticks_usec()
	var result := PresentationReceiptIdentity.canonical_sha256(value)
	_record_combat_projection_performance(section, Time.get_ticks_usec() - started_usec)
	return result


func _v076_profiled_ai_witness_unexpected_count(observation: Dictionary) -> int:
	var started_usec := Time.get_ticks_usec()
	var result := _v075_observation_unexpected_field_count(observation)
	_record_combat_projection_performance("ai_witness_unexpected_scan", Time.get_ticks_usec() - started_usec)
	return result


func _v076_profiled_ai_witness_forbidden_count(value: Variant, fields: Array, section: String) -> int:
	var started_usec := Time.get_ticks_usec()
	var result := _v075_observation_forbidden_field_count(value, fields)
	_record_combat_projection_performance(section, Time.get_ticks_usec() - started_usec)
	return result

func _v075_bind_ai_public_action_witness(
	actor_id: String,
	public_action_receipt: Dictionary
) -> void:
	var started_usec := Time.get_ticks_usec()
	_v076_profiled_bind_ai_public_action_witness(actor_id, public_action_receipt)
	_record_combat_projection_performance("ai_witness_bind_total", Time.get_ticks_usec() - started_usec)


func _v076_profiled_bind_ai_public_action_witness(
	actor_id: String,
	public_action_receipt: Dictionary
) -> void:
	var observation_stage_started_usec := Time.get_ticks_usec()
	var witness := _v075_ai_observation_witness_by_actor.get(
		actor_id, {}
	) as Dictionary
	if witness.is_empty() or public_action_receipt.is_empty():
		return
	var receipt_id := str(public_action_receipt.get("receipt_id", ""))
	if receipt_id.is_empty():
		return
	var receipt_ids := witness.get("public_action_receipt_ids", []) as Array
	if not receipt_ids.has(receipt_id):
		receipt_ids.append(receipt_id)
	witness["public_action_receipt_ids"] = receipt_ids
	witness["latest_public_action_receipt_id"] = receipt_id
	observation_stage_started_usec = Time.get_ticks_usec()
	witness["witness_fingerprint"] = (
		PresentationReceiptIdentity.canonical_sha256(
			_v076_without_field(witness, "witness_fingerprint")
		)
	)
	_record_combat_projection_performance("ai_witness_bind_sha256", Time.get_ticks_usec() - observation_stage_started_usec)
	observation_stage_started_usec = Time.get_ticks_usec()
	_v075_ai_observation_witness_by_actor[actor_id] = witness.duplicate(true)
	_invalidate_v075_debug_snapshot_cache()
	_record_combat_projection_performance("ai_witness_bind_store", Time.get_ticks_usec() - observation_stage_started_usec)


func _v075_record_ai_public_action(
	actor_id: String,
	action_kind: String,
	reason_code: String = "",
	action_domain: String = "facility",
	card_queued: bool = false
) -> Dictionary:
	if actor_id == _local_player_id or actor_id.is_empty():
		return {}
	_v075_ai_public_action_sequence += 1
	var sequence := _v075_ai_public_action_sequence
	var public_card := card_queued and (action_domain == "facility" or (action_domain == "monster" and PublicDbgMonster.queued(_queued_by_player.get(actor_id, []))))
	var row := {
		"schema": "V076AIPublicActionReceiptV1",
		"batch_id": _batch_id(),
		"receipt_id": "ai.public.%s.%02d" % [_batch_id(), sequence],
		"sequence": sequence,
		"actor_label": _v075_ai_seat_label(actor_id),
		"source_anchor": "ai_seat_%02d" % maxi(1, _player_ids.find(actor_id)),
		"action_kind": "PUBLIC_CARD_QUEUED" if public_card else action_kind,
		"action_domain": action_domain,
		"status": "QUEUED" if card_queued else "PASS",
		"reason_code": reason_code,
		"public_card": public_card,
		"card_face_mode": "back" if public_card else "none",
		"public_label": "一张匿名牌" if public_card else "明确跳过",
		"target_public": "按公开结算顺序" if card_queued else "当前没有合法公开牌",
		"direct_action_public_effect": action_domain in ["monster", "military"],
	}
	_v075_ai_public_action_by_actor[actor_id] = row.duplicate(true)
	_v075_bind_ai_public_action_witness(actor_id, row)
	return row


func _v075_observed_option_matches(
	option: Dictionary,
	observed_actions: Array
) -> bool:
	var option_card_id := str(option.get("card_instance_id", ""))
	var option_slot_id := str(option.get("target_slot_id", ""))
	var option_region_id := str(option.get(
		"target_region_id",
		option.get("region_id", "")
	))
	for observed_variant in observed_actions:
		if not (observed_variant is Dictionary):
			continue
		var observed := observed_variant as Dictionary
		if str(observed.get("card_instance_id", "")) != option_card_id:
			continue
		var observed_slot_id := str(observed.get("target_slot_id", ""))
		var observed_region_id := str(observed.get(
			"target_region_id",
			observed.get("region_id", "")
		))
		if not observed_slot_id.is_empty() and observed_slot_id == option_slot_id:
			return true
		if not observed_region_id.is_empty() and observed_region_id == option_region_id:
			return true
	return false


func _auto_queue_and_lock(actor_id: String) -> Dictionary:
	if _v076_commodity_enabled() and (actor_id != _local_player_id or _automate_local_human):
		return _v076_commodity_auto_queue_and_lock(actor_id)
	var ai_started_usec := Time.get_ticks_usec()
	var ai_tick_before := _v076_last_committed_tick
	var ai_batch_before := _batch_number
	var ai_phase_before := _phase
	var stage_totals_before: Dictionary = {}
	for stage in V076_LEGACY_AI_PROFILE_STAGES:
		stage_totals_before[stage] = int((_combat_projection_performance[stage] as Dictionary)["total_usec"])
	var result := _v076_profiled_legacy_auto_queue_and_lock(actor_id)
	var ai_elapsed_usec := Time.get_ticks_usec() - ai_started_usec
	_record_combat_projection_performance("ai_legacy_queue_total", ai_elapsed_usec)
	var stage_elapsed: Dictionary = {}
	for stage in V076_LEGACY_AI_PROFILE_STAGES:
		stage_elapsed[stage] = int((_combat_projection_performance[stage] as Dictionary)["total_usec"]) - int(stage_totals_before[stage])
	_v076_consume_ai_actor_traces.append({
		"match_sha256": _match_id.sha256_text(), "actor_seat": _player_ids.find(actor_id),
		"actor_is_local": actor_id == _local_player_id,
		"tick": ai_tick_before, "batch_before": ai_batch_before, "batch_after": _batch_number,
		"phase_before": ai_phase_before, "phase_after": _phase,
		"accepted": bool(result.get("accepted", false)), "elapsed_usec": ai_elapsed_usec,
		"stage_elapsed_usec": stage_elapsed,
	})
	if _v076_consume_ai_actor_traces.size() > V076_CONSUME_PROFILE_TRACE_CAPACITY:
		_v076_consume_ai_actor_traces.pop_front()
		_v076_consume_ai_actor_omitted_count += 1
	return result


func _v076_commit_auto_card_action(actor_id: String, preferred: Dictionary) -> Dictionary:
	var domain := str(preferred.get("action_domain", "facility"))
	if domain == "military" and _v076_world_time_enabled:
		if not is_instance_valid(_v076_projection_port) \
			or _v076_projection_port != get_parent() \
			or not _v076_projection_port.has_method("submit_v076_ai_military_direct_action"):
			return _reject_action("v076_ai_military_private_port_missing")
		return _v076_projection_port.call("submit_v076_ai_military_direct_action", self, actor_id, preferred) as Dictionary
	# The historical non-V076 component and every other selected card keep the
	# original public-queue binding. Selection, five-iteration budget and lock
	# remain with their existing AI caller; this helper owns no decision policy.
	var combat_binding := preferred if domain in ["monster", "military"] else {}
	return queue_card_action(actor_id, str(preferred.get("card_instance_id", "")), str(preferred.get("target_slot_id", "")), combat_binding)


func _v076_profiled_legacy_auto_queue_and_lock(actor_id: String) -> Dictionary:
	var ai_stage_started_usec := Time.get_ticks_usec()
	if bool(_locked_by_player.get(actor_id, false)):
		return {
			"accepted": true,
			"reason_code": "submission_already_locked",
			"actor_id": actor_id,
		}
	if actor_id == _local_player_id and not _automate_local_human:
		if _clock_msec >= _submission_deadline_msec:
			var reconciled := _v075_release_unaffordable_deadline_actions(actor_id)
			if not bool(reconciled.get("accepted", false)):
				return reconciled
			_clock_msec = maxi(
				_opened_at_msec,
				_submission_deadline_msec - 1
			)
		return lock_player_submission(actor_id)
	ai_stage_started_usec = Time.get_ticks_usec()
	_auto_request_private_skill(actor_id)
	_record_combat_projection_performance("ai_legacy_private_skill", Time.get_ticks_usec() - ai_stage_started_usec)
	var queue := _queued_by_player.get(actor_id, []) as Array
	if queue.is_empty():
		ai_stage_started_usec = Time.get_ticks_usec()
		var acquisition := _auto_acquire_track_item(actor_id)
		_record_combat_projection_performance("ai_legacy_acquire", Time.get_ticks_usec() - ai_stage_started_usec)
		if not bool(acquisition.get("accepted", false)):
			_v075_record_ai_public_action(
				actor_id,
				"PASS_NO_ACQUISITION",
				str(acquisition.get("reason_code", "acquisition_rejected"))
			)
			return acquisition
		ai_stage_started_usec = Time.get_ticks_usec()
		var observation := ai_observation(actor_id)
		_record_combat_projection_performance("ai_legacy_observation", Time.get_ticks_usec() - ai_stage_started_usec)
		if observation.is_empty():
			_v075_record_ai_public_action(
				actor_id,
				"PASS_OBSERVATION_FAILED",
				"canonical_ai_observation_failed"
			)
			return {
				"accepted": false,
				"reason_code": "canonical_ai_observation_failed",
				"actor_id": actor_id,
			}
		_v075_ai_observation_count_by_actor[actor_id] = int(
			_v075_ai_observation_count_by_actor.get(actor_id, 0)
		) + 1
		ai_stage_started_usec = Time.get_ticks_usec()
		_v075_record_ai_observation_witness(actor_id, observation)
		_record_combat_projection_performance("ai_legacy_observation_witness", Time.get_ticks_usec() - ai_stage_started_usec)
		var observed_actions := observation.get("legal_actions", []) as Array
		ai_stage_started_usec = Time.get_ticks_usec()
		var queried := _auto_legal_actions(actor_id)
		_record_combat_projection_performance("ai_legacy_legal_query", Time.get_ticks_usec() - ai_stage_started_usec)
		var legal: Array = []
		for option_variant in queried:
			if not (option_variant is Dictionary):
				continue
			var option := option_variant as Dictionary
			var domain := str(option.get("action_domain", "facility"))
			if domain in ["monster", "military"]:
				legal.append(option.duplicate(true))
			elif _v075_observed_option_matches(option, observed_actions):
				legal.append(option.duplicate(true))
		for _action_index in range(V075_AUTO_ACTION_LIMIT):
			queue = _queued_by_player.get(actor_id, []) as Array
			ai_stage_started_usec = Time.get_ticks_usec()
			var available := _auto_available_actions(actor_id, queue, legal)
			_record_combat_projection_performance("ai_legacy_available", Time.get_ticks_usec() - ai_stage_started_usec)
			if available.is_empty():
				break
			ai_stage_started_usec = Time.get_ticks_usec()
			var preferred := _preferred_v075_ai_action(available, actor_id)
			_record_combat_projection_performance("ai_legacy_preference", Time.get_ticks_usec() - ai_stage_started_usec)
			if preferred.is_empty():
				break
			var action_domain := str(preferred.get("action_domain", "facility"))
			ai_stage_started_usec = Time.get_ticks_usec()
			var queue_receipt := _v076_commit_auto_card_action(actor_id, preferred)
			_record_combat_projection_performance("ai_legacy_queue_commit", Time.get_ticks_usec() - ai_stage_started_usec)
			if not bool(queue_receipt.get("accepted", false)):
				_combat_ai_invalid_target_count += 1
				_v075_record_ai_public_action(
					actor_id,
					"PASS_COMMIT_REJECTED",
					str(queue_receipt.get("reason_code", "commit_rejected")),
					action_domain
				)
				return queue_receipt
			ai_stage_started_usec = Time.get_ticks_usec()
			_v075_record_ai_public_action(
				actor_id,
				"PUBLIC_CARD_QUEUED" if action_domain == "facility" else "PRIVATE_DIRECT_ACTION_QUEUED",
				str(queue_receipt.get("reason_code", "queued")),
				action_domain,
				true
			)
			_record_combat_projection_performance("ai_legacy_public_receipt", Time.get_ticks_usec() - ai_stage_started_usec)
			if str(preferred.get("action_domain", "")) == "military":
				if str(preferred.get("task_kind", "")) == "assault_region":
					_combat_ai_military_region_count += 1
				else:
					_combat_ai_military_monster_count += 1
	ai_stage_started_usec = Time.get_ticks_usec()
	var locked := lock_player_submission(actor_id)
	_record_combat_projection_performance("ai_legacy_lock", Time.get_ticks_usec() - ai_stage_started_usec)
	if bool(locked.get("accepted", false)) and (
		_queued_by_player.get(actor_id, []) as Array
	).is_empty():
		_v075_record_ai_public_action(
			actor_id,
			"PASS_NO_LEGAL_CARD",
			"no_legal_public_card"
		)
		_emit_local_state()
	return locked


func _auto_available_actions(
	actor_id: String,
	queue: Array,
	legal: Array
) -> Array:
	_v075_ai_submission_asset_preview_cache = {}
	if _phase != "submission" or not _v075_has_native_hand_source(actor_id):
		return _v075_filter_available_actions(actor_id, queue, legal)
	# Only these synchronous advisory lookups may share this actor's original
	# projection. Replacing either the owner or the scan cache invalidates it.
	var scan_cache := _v075_ai_submission_asset_preview_cache
	var deck_owner: Variant = _dbg_by_player.get(actor_id)
	var hand: Array[Dictionary] = []
	var previous_reader := _v075_filter_hand_reader
	var asset_state_ref := _asset_state
	var asset_revision := int(_asset_state.get("revision", -1))
	var asset_view_cache: Array[Dictionary] = []
	var previous_asset_reader := _v075_filter_asset_reader
	_v075_filter_hand_reader = func(viewer: String) -> Variant:
		if viewer != actor_id or not is_same(scan_cache, _v075_ai_submission_asset_preview_cache) \
				or not is_same(deck_owner, _dbg_by_player.get(viewer)):
			return null
		# The regular launcher also opens a scoped filter. Reuse only this
		# call's own hand read while that same actor's filter is on the stack.
		if _v076_ai_available_read_scope_enabled and not _v076_ai_available_scope_matches(viewer):
			return null
		if hand.is_empty():
			var projection := _dbg_projection(viewer)
			# This native filter checks the hand before pricing its queued cards.
			# Preserve both zone orders from the same synchronous deck read.
			if _v076_ai_available_scope_matches(viewer) and not _v076_ai_available_read_record.has("dbg_projection"):
				_v076_ai_available_store_deck_projection(projection)
			hand.append(projection.get("facts", {}) as Dictionary)
		return hand[0]
	_v075_filter_asset_reader = func(viewer: String) -> Variant:
		if viewer != actor_id or not is_same(scan_cache, _v075_ai_submission_asset_preview_cache) \
				or not is_same(asset_state_ref, _asset_state) \
				or int(_asset_state.get("revision", -1)) != asset_revision:
			return null
		if _v076_ai_available_read_scope_enabled and not _v076_ai_available_scope_matches(viewer):
			return null
		if asset_view_cache.is_empty():
			asset_view_cache.append(_v076_ai_available_asset_view(viewer))
		return asset_view_cache[0]
	var result := _v075_filter_available_actions(actor_id, queue, legal)
	_v075_filter_hand_reader = previous_reader
	_v075_filter_asset_reader = previous_asset_reader
	return result


func _v075_filter_available_actions(actor_id: String, queue: Array, legal: Array) -> Array:
	var v076_leaf_started_ai_available_inherited_filters := Time.get_ticks_usec()
	var previous_read_scope := _v076_ai_available_open_read_scope(actor_id)
	var inherited := super._auto_available_actions(actor_id, queue, legal)
	_v076_ai_available_close_read_scope(previous_read_scope)
	_record_combat_projection_performance("ai_available_inherited_filters", Time.get_ticks_usec() - v076_leaf_started_ai_available_inherited_filters)
	var v076_leaf_started_ai_available_combat_reserve := Time.get_ticks_usec()
	var reserve := _v075_combat_asset_reserve_by_color(
		actor_id,
		queue,
		legal
	)
	_record_combat_projection_performance("ai_available_combat_reserve", Time.get_ticks_usec() - v076_leaf_started_ai_available_combat_reserve)
	var v076_leaf_started_filters := Time.get_ticks_usec()
	# The inherited filter creates a detached deep copy for every option.
	# Only the native owner can transfer it directly; an override may retain
	# an option it receives while evaluating the combat reserve.
	var native_owner: bool = get_script() == (V075RuntimeOwner as Script)
	var result: Array = []
	for option_variant in inherited:
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "")) == "military" \
			and _v076_production_military_submission_by_uid.has(v076_military_unit_uid_for_card(str(option.get("card_instance_id", "")))):
			continue # Native claim replaces public escrow's source de-duplication.
		if str(option.get("action_domain", "facility")) in [
			"monster",
			"military",
		] or _v075_action_preserves_combat_asset_reserve(
			actor_id,
			option,
			queue,
			reserve
		):
			result.append(option if native_owner else option.duplicate(true))
	_record_combat_projection_performance("ai_available_reserve_filters", Time.get_ticks_usec() - v076_leaf_started_filters)
	_v075_ai_submission_asset_preview_cache = {}
	return result


func _v075_combat_asset_reserve_by_color(
	actor_id: String,
	queue: Array,
	legal: Array
) -> Dictionary:
	var reserve := {}
	for color_id in COLORS:
		reserve[color_id] = 0
	var players := _asset_state.get("players", {}) as Dictionary
	var available := (
		players.get(actor_id, {}) as Dictionary
	).get("assets", {}) as Dictionary
	var queued_card_ids := {}
	for binding_variant in queue:
		queued_card_ids[str((binding_variant as Dictionary).get(
			"card_instance_id",
			""
		))] = true
	# Keep one affordable combat opportunity alive per player/batch. Reserving
	# one card per color can starve the facility economy and is not the intended
	# first-sample policy.
	var selected_card_id := ""
	var selected_color := ""
	var selected_cost := 0
	var selected_domain := ""
	var seen_card_ids: Dictionary = {}
	for option_variant in legal:
		var option := option_variant as Dictionary
		var domain := str(option.get("action_domain", ""))
		if domain not in ["monster", "military"]:
			continue
		if domain == "military" and _v076_production_military_submission_by_uid.has(v076_military_unit_uid_for_card(str(option.get("card_instance_id", "")))):
			continue
		if (
			domain == "monster"
			and _v075_should_hold_monster_refresh(actor_id, option)
		):
			continue
		var card_id := str(option.get("card_instance_id", ""))
		if (
			card_id.is_empty()
			or queued_card_ids.has(card_id)
			or seen_card_ids.has(card_id)
		):
			continue
		seen_card_ids[card_id] = true
		var card := _card_in_hand(actor_id, card_id)
		if card.is_empty():
			continue
		var color_id := str(card.get("primary_color", ""))
		var cost := maxi(0, int(card.get("primary_asset_cost", 0)))
		if (
			color_id not in COLORS
			or cost == 0
			or cost > int(available.get(color_id, 0))
		):
			continue
		var better := selected_card_id.is_empty()
		if not better and cost < selected_cost:
			better = true
		if not better and cost == selected_cost:
			if domain == "monster" and selected_domain != "monster":
				better = true
			elif domain == selected_domain and card_id < selected_card_id:
				better = true
		if better:
			selected_card_id = card_id
			selected_color = color_id
			selected_cost = cost
			selected_domain = domain
	if not selected_card_id.is_empty():
		reserve[selected_color] = selected_cost
	return reserve


func _v075_action_preserves_combat_asset_reserve(
	actor_id: String,
	option: Dictionary,
	queue: Array,
	reserve: Dictionary
) -> bool:
	var players := _asset_state.get("players", {}) as Dictionary
	var player := players.get(actor_id, {}) as Dictionary
	var available := player.get("assets", {}) as Dictionary
	var committed := {}
	for color_id in COLORS:
		committed[color_id] = 0
	for binding_variant in queue:
		var binding := binding_variant as Dictionary
		var queued_card := _card_in_hand(
			actor_id,
			str(binding.get("card_instance_id", ""))
		)
		var queued_color := str(queued_card.get("primary_color", ""))
		if queued_color in COLORS:
			committed[queued_color] = int(committed.get(
				queued_color,
				0
			)) + int(queued_card.get("primary_asset_cost", 0))
	var candidate := _card_in_hand(
		actor_id,
		str(option.get("card_instance_id", ""))
	)
	var candidate_color := str(candidate.get("primary_color", ""))
	if candidate_color not in COLORS:
		return false
	committed[candidate_color] = int(committed.get(
		candidate_color,
		0
	)) + int(candidate.get("primary_asset_cost", 0))
	for color_id in COLORS:
		if (
			int(committed.get(color_id, 0))
			+ int(reserve.get(color_id, 0))
			> int(available.get(color_id, 0))
		):
			return false
	return true


func _auto_request_private_skill(actor_id: String, allow_pending_facility: bool = false) -> Dictionary:
	var auto_private_started_usec := _v076_boundary_profile_start()
	if not _combat_initialized:
		_record_v076_boundary_profile("private_skill_ai_total", auto_private_started_usec)
		return {}
	var choose_started_usec := _v076_boundary_profile_start()
	var chosen := _combat_ai_adapter.call(
		"choose_private_skill",
		_combat_ai_private_facts(actor_id, false),
		_combat_ai_public_facts()
	) as Dictionary
	_record_v076_boundary_profile("private_skill_choose_inclusive", choose_started_usec)
	if not bool(chosen.get("accepted", false)):
		_record_v076_boundary_profile("private_skill_ai_total", auto_private_started_usec)
		return {}
	var action := chosen.get("action", {}) as Dictionary
	if str(action.get("action_kind", "")) != "monster_private_skill":
		_record_v076_boundary_profile("private_skill_ai_total", auto_private_started_usec)
		return {}
	var source_started_usec := _v076_boundary_profile_start()
	var source := _public_monster_by_id(str(action.get(
		"source_instance_id",
		""
	)))
	var source_generation := int(source.get("source_generation", 0))
	_record_v076_boundary_profile("private_skill_ai_source_read", source_started_usec)
	if (
		source.is_empty()
		or str(source.get("owner_player_id", "")) != actor_id
		or source_generation < 1
	):
		_combat_ai_invalid_target_count += 1
		_record_v076_boundary_profile("private_skill_ai_total", auto_private_started_usec)
		return {}
	var request_parameters := action.duplicate(true)
	request_parameters["source_generation"] = source_generation
	var owner_request_started_usec := _v076_boundary_profile_start()
	var result: Dictionary
	if allow_pending_facility and OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_SKILL_FACILITY_PENDING") == "1":
		result = _v076_monster_result_plan.call("request_private", {"actor_id": actor_id, "parameters": request_parameters,
			"port": _v076_projection_port, "tick": _v076_last_committed_tick}) as Dictionary
	else:
		result = request_private_monster_skill(actor_id, request_parameters)
	_record_v076_boundary_profile("private_skill_ai_owner_request", owner_request_started_usec)
	if not bool(result.get("pending", false)):
		_v076_complete_auto_private_skill(result)
	_record_v076_boundary_profile("private_skill_ai_total", auto_private_started_usec)
	return result


func _v076_complete_auto_private_skill(result: Dictionary) -> void:
	if bool(result.get("accepted", false)):
		_combat_ai_private_skill_count += 1
	else:
		_combat_ai_invalid_target_count += 1


func _auto_maintenance(actor_id: String) -> void:
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	var pairs := facts.get("eligible_merge_pairs", []) as Array
	var advancing_monster_pair: Array = []
	var monster_pair: Array = []
	var warehouse_pair: Array = []
	var active_rank_by_family := {}
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
		):
			active_rank_by_family[str(source.get(
				"monster_family_id",
				""
			))] = int(source.get("rank", 0))
	for pair_variant in pairs:
		var pair := pair_variant as Array
		if pair.size() != 2:
			continue
		var left := _dbg_card_by_id(facts, str(pair[0]))
		var right := _dbg_card_by_id(facts, str(pair[1]))
		var left_domain := CardDefinitionsV075.card_domain(
			str(left.get("card_type", ""))
		)
		var right_domain := CardDefinitionsV075.card_domain(
			str(right.get("card_type", ""))
		)
		if left_domain == "monster" and right_domain == "monster":
			if monster_pair.is_empty():
				monster_pair = pair.duplicate()
			var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
				str(left.get("card_type", ""))
			)
			if (
				active_rank_by_family.has(family_id)
				and int(left.get("level", 0)) + 1
				> int(active_rank_by_family.get(family_id, 0))
			):
				advancing_monster_pair = pair.duplicate()
				break
		elif (
			warehouse_pair.is_empty()
			and str(left.get("card_type", "")) == "warehouse"
			and str(right.get("card_type", "")) == "warehouse"
		):
			warehouse_pair = pair.duplicate()
	var selected_pair := advancing_monster_pair
	if selected_pair.is_empty():
		selected_pair = monster_pair
	if selected_pair.is_empty():
		selected_pair = warehouse_pair
	if selected_pair.is_empty() and not pairs.is_empty():
		selected_pair = (pairs[0] as Array).duplicate()
	if selected_pair.size() == 2:
		var merged := merge_normal_pair(
			actor_id,
			str(selected_pair[0]),
			str(selected_pair[1])
		)
		if not bool(merged.get("success", merged.get("accepted", false))):
			_fail("v075_auto_maintenance_merge_failed", merged)
			return
	finish_maintenance(actor_id)


func _process_submission() -> void:
	if _v076_ai_pending_lane_active:
		_v076_process_submission_one_step()
		return
	var was_coalesced := _projection_emit_coalesced
	_projection_emit_coalesced = true
	super._process_submission()
	_projection_emit_coalesced = was_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced:
		if not _v076_projection_flush_scheduled:
			_v076_projection_flush_scheduled = true
			get_tree().create_timer(0.05).timeout.connect(
				_flush_v076_coalesced_projection
			)


func _process_maintenance() -> void:
	if _v076_world_time_enabled and bool(_v076_clock_phase().get("expired", false)):
		_v076_expire_maintenance()
		return
	var was_coalesced := _projection_emit_coalesced
	_projection_emit_coalesced = true
	super._process_maintenance()
	_projection_emit_coalesced = was_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced:
		if not _v076_projection_flush_scheduled:
			_v076_projection_flush_scheduled = true
			get_tree().create_timer(0.05).timeout.connect(
				_flush_v076_coalesced_projection
			)


func _flush_v076_coalesced_projection() -> void:
	if bool((_v076_manual_macro.call("hold_flush") as Dictionary).get("held", false)):
		return
	# The staged private Combat request is not yet a completed facility/asset
	# transaction. Keep any old timer behind the same exact pending Tick.
	if v076_private_skill_facility_plan_waiting():
		# This Timer already fired. Let the original AI completion re-arm it;
		# retain the pending state and publish nothing during the owned wait.
		_v076_projection_flush_scheduled = false
		return
	# A pre-existing Timer must not insert a partial-batch snapshot between
	# the explicit original seat publications. Its original flush is deferred.
	if bool((_v076_batch_maintenance.call("hold_macro_flush") as Dictionary).get("held", false)):
		return
	if _v076_macro_projection_flush_tick > 0:
		# A Timer that had not fired before the macro finished needs the same
		# ACK/fault fence. A later distinct Tick proves the macro ACK happened;
		# do not hold unrelated later pending lanes or alter their flush order.
		if not is_instance_valid(_v076_projection_port) \
				or int(_v076_projection_port.get("_v076_ai_pending_tick")) == _v076_macro_projection_flush_tick \
				or not str(_v076_projection_port.get("_v076_ai_pending_fault")).is_empty() \
				or not str(_v076_projection_port.get("_v076_projection_barrier_fault")).is_empty():
			return
		_v076_macro_projection_flush_tick = 0
	_v076_projection_flush_scheduled = false
	if _projection_emit_coalesced or not _projection_emit_pending:
		return
	_projection_emit_pending = false
	_emit_local_state()


func _v076_resume_macro_projection_flush() -> void:
	# Deferred from the private macro factory after its last original emission.
	# Failed ACK/capture retains unpublished output for failstop diagnostics.
	if not is_instance_valid(_v076_projection_port) \
			or int(_v076_projection_port.get("_v076_ai_pending_tick")) > 0 \
			or not str(_v076_projection_port.get("_v076_ai_pending_fault")).is_empty() \
			or not str(_v076_projection_port.get("_v076_projection_barrier_fault")).is_empty():
		return
	_flush_v076_coalesced_projection()


func _on_authoritative_track_advanced(receipt: Dictionary) -> void:
	_v076_last_track_advance_msec = Time.get_ticks_msec()
	_v076_last_track_advance_sequence = int(
		(_track_core.call("authoritative_scroll_sequence_v1")
		if _track_core != null and _track_core.has_method(
			"authoritative_scroll_sequence_v1"
		) else -1)
	)
	# Forward the immutable authority receipt on a presentation-only signal.  No
	# derived ETA, RNG value, or second track mutation is introduced here; the
	# Screen will map this exact lineage to the single Animation Director.
	_v076_track_presentation_receipt_count += 1
	_v076_last_track_presentation_receipt_id = str(receipt.get(
		"receipt_id",
		receipt.get("request_id", "")
	))
	# The authority receipt remains unchanged.  Its presentation-only duplicate
	# carries the committed Core sequence so a consumer never guesses identity
	# from a projection cache which may refresh on the following frame.
	var presentation_receipt := receipt.duplicate(true)
	var presentation_public_facts := (
		presentation_receipt.get("public_facts", {}) as Dictionary
	).duplicate(true)
	presentation_public_facts["authoritative_scroll_sequence"] = (
		_v076_last_track_advance_sequence
	)
	presentation_receipt["presentation_source_batch_id"] = _batch_id()
	presentation_receipt["public_facts"] = presentation_public_facts
	track_presentation_receipt_ready.emit(presentation_receipt)


func v076_track_advance_timing_snapshot() -> Dictionary:
	return {
		"sequence": _v076_last_track_advance_sequence,
		"committed_msec": _v076_last_track_advance_msec,
		"authority_owned": true,
		"presentation_receipt_count": _v076_track_presentation_receipt_count,
		"last_presentation_receipt_id": (
			_v076_last_track_presentation_receipt_id
		),
	}


func _preferred_v075_ai_action(
	legal: Array,
	actor_id: String = ""
) -> Dictionary:
	if legal.is_empty():
		return {}
	var stable_actor_id := actor_id
	if stable_actor_id.is_empty() and not legal.is_empty():
		stable_actor_id = str(
			(legal[0] as Dictionary).get("actor_id", "")
		)
	var military_modes := CapabilityCatalog.military_mission_kinds()
	military_modes.reverse()
	var stable_number := int(
		stable_actor_id.sha256_text().substr(0, 8).hex_to_int()
	)
	if (stable_number + _batch_number) % 2 == 0:
		military_modes = CapabilityCatalog.military_mission_kinds()
	var held_refresh_option_ids: Dictionary = {}
	var held_refresh_merge_family_ids: Dictionary = {}
	var held_replace_option_ids: Dictionary = {}
	for option_variant in legal:
		var option := option_variant as Dictionary
		if _v075_should_hold_monster_refresh(actor_id, option):
			held_refresh_option_ids[str(option.get("option_id", ""))] = true
			var definition := CardDefinitionsV075.definition(
				str(option.get("card_definition_id", ""))
			)
			var merge_family_id := str(definition.get(
				"merge_family_id",
				""
			))
			if not merge_family_id.is_empty():
				held_refresh_merge_family_ids[merge_family_id] = true
		if _v075_should_hold_replace_for_active_pair(actor_id, option):
			held_replace_option_ids[str(option.get("option_id", ""))] = true
	var domain_modes: Array[Dictionary] = [
		{
			"domain": "monster",
			"mode": CapabilityCatalog.MONSTER_MODE_UPGRADE_EXISTING,
		},
		{
			"domain": "monster",
			"mode": CapabilityCatalog.MONSTER_MODE_REFRESH_EXISTING,
		},
		{
			"domain": "monster",
			"mode": CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
		},
		{
			"domain": "monster",
			"mode": CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
		},
	]
	for military_mode in military_modes:
		domain_modes.append({
			"domain": "military",
			"mode": military_mode,
		})
	for domain_mode in domain_modes:
		var domain := str(domain_mode.get("domain", ""))
		var selected_mode := str(domain_mode.get("mode", ""))
		var matching: Array = []
		for option_variant in legal:
			var option := option_variant as Dictionary
			if str(option.get("action_domain", "")) != domain:
				continue
			var mode := str(option.get(
				"monster_card_mode" if domain == "monster" else "task_kind",
				""
			))
			if mode == selected_mode:
				if (
					domain == "monster"
					and selected_mode == CapabilityCatalog.MONSTER_MODE_REFRESH_EXISTING
					and held_refresh_option_ids.has(str(option.get(
						"option_id",
						""
					)))
				):
					continue
				if (
					domain == "monster"
					and selected_mode == CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING
					and held_replace_option_ids.has(str(option.get(
						"option_id",
						""
					)))
				):
					continue
				matching.append(option.duplicate(true))
		if not matching.is_empty():
			if domain == "monster" and selected_mode == CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW:
				return _preferred_monster_deployment_option(matching)
			if domain == "monster" and selected_mode == CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING:
				return _preferred_monster_replacement_option(
					matching,
					actor_id
				)
			return (matching[0] as Dictionary).duplicate(true)
	if held_refresh_option_ids.is_empty() and held_replace_option_ids.is_empty():
		return _preferred_v074_ai_action(legal)
	var fallback_legal: Array = []
	for option_variant in legal:
		var option := option_variant as Dictionary
		var option_id := str(option.get("option_id", ""))
		if (
			not held_refresh_option_ids.has(option_id)
			and not held_replace_option_ids.has(option_id)
		):
			fallback_legal.append(option.duplicate(true))
	if not fallback_legal.is_empty():
		return _preferred_v074_ai_action(fallback_legal)
	# Keep one visible card from the active rank-one family in hand while its
	# duplicate travels through the normal discard/reshuffle/draw lifecycle.
	# This uses only the owner's current hand and the public active source; it
	# never inspects or reorders the hidden draw pile.
	if not held_refresh_merge_family_ids.is_empty():
		return {}
	return {}


func _v075_should_hold_monster_refresh(
	actor_id: String,
	option: Dictionary
) -> bool:
	if (
		str(option.get("action_domain", "")) != "monster"
		or str(option.get("monster_card_mode", "")) != "REFRESH_EXISTING"
	):
		return false
	var card_definition := CardDefinitionsV075.definition(
		str(option.get("card_definition_id", ""))
	)
	if int(card_definition.get("level", 0)) != 1:
		return false
	if not _v075_actor_prefers_monster_upgrade(actor_id):
		return false
	var source_id := str(option.get("target_source_instance_id", ""))
	var source := _public_monster_by_id(source_id)
	if (
		source.is_empty()
		or str(source.get("owner_player_id", "")) != actor_id
		or str(source.get("status", "")) != "active"
		or int(source.get("rank", 0)) != 1
	):
		return false
	var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
		str(card_definition.get("card_type", ""))
	)
	if family_id != str(source.get("monster_family_id", "")):
		return false
	return true


func _v075_should_hold_replace_for_active_pair(
	actor_id: String,
	option: Dictionary
) -> bool:
	if (
		str(option.get("action_domain", "")) != "monster"
		or str(option.get("monster_card_mode", "")) != "REPLACE_EXISTING"
		or not _v075_actor_prefers_monster_upgrade(actor_id)
	):
		return false
	var active_family_id := ""
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
			and int(source.get("rank", 0)) == 1
		):
			active_family_id = str(source.get("monster_family_id", ""))
			break
	if active_family_id.is_empty():
		return false
	var active_merge_family_id := "unit.monster.%s" % active_family_id
	var active_family_card_count := 0
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	for zone_name in ["hand", "discard"]:
		for card_variant in facts.get(zone_name, []) as Array:
			if str((card_variant as Dictionary).get(
				"merge_family_id",
				""
			)) == active_merge_family_id:
				active_family_card_count += 1
	return active_family_card_count >= 2


func _v075_actor_prefers_monster_upgrade(actor_id: String) -> bool:
	if actor_id.is_empty():
		return false
	# Stable cohorts let production AI exercise refresh/replace as well as the
	# longer duplicate-merge-upgrade plan without consulting hidden deck order.
	var stable_number := int(
		actor_id.sha256_text().substr(0, 8).hex_to_int()
	)
	if (
		stable_number % V075_MONSTER_UPGRADE_COHORT_MODULUS
		!= V075_MONSTER_UPGRADE_COHORT_BUCKET
	):
		return false
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
			and int(source.get("rank", 0)) == 1
		):
			return true
	return false


func _preferred_monster_replacement_option(
	options: Array,
	actor_id: String
) -> Dictionary:
	var family_counts := {}
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	for zone_name in ["hand", "discard"]:
		for card_variant in facts.get(zone_name, []) as Array:
			var card := card_variant as Dictionary
			var card_type := str(card.get("card_type", ""))
			if CardDefinitionsV075.card_domain(card_type) != "monster":
				continue
			var family_id := (
				CardDefinitionsV075.monster_family_id_from_card_type(card_type)
			)
			family_counts[family_id] = int(family_counts.get(
				family_id,
				0
			)) + 1
	var best: Dictionary = {}
	var best_count := -1
	var best_key := ""
	for option_variant in options:
		var option := option_variant as Dictionary
		var definition := CardDefinitionsV075.definition(
			str(option.get("card_definition_id", ""))
		)
		var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
			str(definition.get("card_type", ""))
		)
		var count := int(family_counts.get(family_id, 0))
		var stable_key := str(option.get("option_id", ""))
		if (
			best.is_empty()
			or count > best_count
			or (count == best_count and stable_key < best_key)
		):
			best = option.duplicate(true)
			best_count = count
			best_key = stable_key
	return best


func _preferred_monster_deployment_option(options: Array) -> Dictionary:
	var topology := MonsterAutonomyCore.topology_snapshot_from_map_receipt(
		_map_genesis_receipt
	)
	if not bool(topology.get("accepted", false)):
		return (options[0] as Dictionary).duplicate(true)
	var facilities := _public_occupied_facilities()
	var best := {}
	var best_score := -2147483648
	var best_key := ""
	for option_variant in options:
		var option := option_variant as Dictionary
		var score := _monster_deployment_route_score(
			option,
			topology,
			facilities
		)
		var stable_key := "%s|%s|%s" % [
			str(option.get("card_instance_id", "")),
			str(option.get("target_region_id", "")),
			str(option.get("option_id", "")),
		]
		if (
			best.is_empty()
			or score > best_score
			or (score == best_score and stable_key < best_key)
		):
			best = option.duplicate(true)
			best_score = score
			best_key = stable_key
	return best


func _monster_deployment_route_score(
	option: Dictionary,
	topology: Dictionary,
	public_facilities: Array
) -> int:
	var card_definition := CardDefinitionsV075.definition(
		str(option.get("card_definition_id", ""))
	)
	var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
		str(card_definition.get("card_type", ""))
	)
	var source_definition := CombatCatalog.monster_source_definition(family_id)
	if source_definition.is_empty():
		return 0
	var preferred_color := str(
		source_definition.get("preferred_industry_color", "")
	)
	var actor_id := str(option.get("actor_id", ""))
	var start_region_id := str(option.get("target_region_id", ""))
	var nearest_path: Array = []
	for facility_variant in public_facilities:
		var facility := facility_variant as Dictionary
		if (
			_facility_owner_id(facility) == actor_id
			or str(facility.get("industry_id", "")) != preferred_color
			or str(facility.get("status", "active")) == "destroyed"
		):
			continue
		var path := MonsterAutonomyCore.shortest_path(
			topology,
			start_region_id,
			str(facility.get("region_id", ""))
		)
		if path.is_empty():
			continue
		if nearest_path.is_empty() or path.size() < nearest_path.size():
			nearest_path = path
	if nearest_path.is_empty():
		return 0
	var hops := nearest_path.size() - 1
	var base_range := int(
		source_definition.get("base_detection_range_hops", 0)
	)
	var score := 0
	if hops >= 2 and hops <= base_range:
		score = 100000 + hops * 1000
	elif hops == 1:
		score = 80000
	elif hops > base_range:
		score = 50000 - hops * 100
	else:
		score = 10000
	if str(source_definition.get("movement_profile", "")) == "ground_trample":
		score += 10000
	if nearest_path.size() > 1:
		var first_edge_distance := MonsterAutonomyCore.path_distance_milli_arc(
			topology,
			[nearest_path[0], nearest_path[1]]
		)
		var rank := clampi(int(card_definition.get("level", 1)), 1, 4)
		var budgets := source_definition.get(
			"movement_budget_milli_arc_by_rank",
			[]
		) as Array
		if budgets.size() >= rank and first_edge_distance > 0:
			score += (
				5000
				if first_edge_distance <= int(budgets[rank - 1])
				else -5000
			)
	return score


func _private_skill_target_request(
	actor_id: String,
	source: Dictionary,
	skill: Dictionary,
	parameters: Dictionary
) -> Dictionary:
	var contract := skill.get("target_contract", {}) as Dictionary
	if contract.is_empty() and skill.get("target_contract", "") is String:
		contract = {
			"target_kind": {
				"self": "self_source",
				"enemy_facility": "enemy_public_facility",
				"enemy_monster": "enemy_public_monster",
				"region": "enemy_facilities_in_public_region",
			}.get(str(skill.get("target_contract", "")), "")
		}
	var target_kind := str(contract.get("target_kind", ""))
	var binding_variant: Variant = parameters.get("target_binding", null)
	if not (binding_variant is Dictionary):
		return {}
	var binding := binding_variant as Dictionary
	var binding_kind := str(binding.get("target_kind", ""))
	var binding_id := str(binding.get("target_id", ""))
	if binding.is_empty() or binding_id.is_empty():
		return {}
	if target_kind == "self_source":
		var self_generation := int(binding.get(
			"target_source_generation",
			0
		))
		if (
			binding_kind != "monster"
			or binding_id != str(source.get("source_instance_id", ""))
			or not _positive_int_field(binding, "target_source_generation")
			or not _positive_int_field(source, "source_generation")
			or binding.get("target_source_generation")
				!= source.get("source_generation")
			or binding.has("target_facility_id")
			or binding.has("target_facility_generation")
			or binding.has("target_region_id")
			or (
				binding.has("target_monster_source_instance_id")
				and str(binding.get(
					"target_monster_source_instance_id",
					""
				)) != binding_id
			)
		):
			return {}
		return {
			"target_kind": "self_source",
			"target_id": binding_id,
			"target_source_generation": self_generation,
		}
	if target_kind == "enemy_public_facility":
		var facility_generation := int(binding.get(
			"target_facility_generation",
			0
		))
		if (
			binding_kind != "facility"
			or str(binding.get("target_facility_id", "")) != binding_id
			or not _positive_int_field(
				binding,
				"target_facility_generation"
			)
			or binding.has("target_region_id")
			or binding.has("target_monster_source_instance_id")
			or binding.has("target_source_generation")
		):
			return {}
		var facility := _public_facility_by_id(binding_id)
		if (
			facility.is_empty()
			or not _positive_int_field(facility, "facility_generation")
			or facility.get("facility_generation")
				!= binding.get("target_facility_generation")
			or _facility_owner_id(facility) == actor_id
			or str(facility.get("status", "active")) == "destroyed"
		):
			return {}
		return {
			"target_kind": target_kind,
			"target_id": binding_id,
			"target_facility_id": binding_id,
			"target_facility_generation": facility_generation,
		}
	if target_kind in [
		"enemy_facilities_in_public_region",
		"enemy_facilities_in_current_region",
	]:
		if (
			binding_kind != "region"
			or str(binding.get("target_region_id", "")) != binding_id
			or binding.has("target_facility_id")
			or binding.has("target_facility_generation")
			or binding.has("target_monster_source_instance_id")
			or binding.has("target_source_generation")
			or (
				target_kind == "enemy_facilities_in_current_region"
				and binding_id != str(source.get("region_id", ""))
			)
			or not _enemy_facility_region_current(actor_id, binding_id)
		):
			return {}
		return {
			"target_kind": target_kind,
			"target_id": binding_id,
			"target_region_id": binding_id,
		}
	if target_kind == "enemy_public_monster":
		var monster_generation := int(binding.get(
			"target_source_generation",
			0
		))
		if (
			binding_kind != "monster"
			or not _positive_int_field(binding, "target_source_generation")
			or binding.has("target_facility_id")
			or binding.has("target_facility_generation")
			or binding.has("target_region_id")
			or (
				binding.has("target_monster_source_instance_id")
				and str(binding.get(
					"target_monster_source_instance_id",
					""
				)) != binding_id
			)
		):
			return {}
		var monster := _public_monster_by_id(binding_id)
		if (
			monster.is_empty()
			or str(monster.get("owner_player_id", "")) == actor_id
			or str(monster.get("status", "")) != "active"
			or not _positive_int_field(monster, "source_generation")
			or monster.get("source_generation")
				!= binding.get("target_source_generation")
		):
			return {}
		return {
			"target_kind": target_kind,
			"target_id": binding_id,
			"target_source_generation": monster_generation,
		}
	return {}


func _v075_public_monsters() -> Array:
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("public_monsters")
	):
		return []
	var value: Variant = _combat_owner.call("public_monsters")
	if value is Array:
		return (value as Array).duplicate(true)
	return []


func _v075_owner_skill_zone(
	owner_id: String,
	public_facilities: Array = []
) -> Array:
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("owner_private_skill_zone")
	):
		return []
	var value: Variant
	if (
		not public_facilities.is_empty()
		and _combat_owner.has_method(
			"owner_private_skill_zone_for_public_facts"
		)
	):
		value = _combat_owner.call(
			"owner_private_skill_zone_for_public_facts",
			owner_id,
			public_facilities
		)
	else:
		value = _combat_owner.call("owner_private_skill_zone", owner_id)
	if value is Array:
		return (value as Array).duplicate(true)
	return []


func _owner_skill_by_id(
	owner_id: String,
	source_id: String,
	skill_id: String
) -> Dictionary:
	for source_variant in _v075_owner_skill_zone(owner_id):
		var source := source_variant as Dictionary
		if str(source.get("source_instance_id", "")) != source_id:
			continue
		for skill_variant in source.get("skills", []) as Array:
			var skill := skill_variant as Dictionary
			if str(skill.get("skill_definition_id", "")) == skill_id:
				return skill.duplicate(true)
	return {}


func _public_monster_by_id(source_id: String) -> Dictionary:
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if str(source.get("source_instance_id", "")) == source_id:
			return source.duplicate(true)
	return {}


func _public_facility_by_id(facility_id: String) -> Dictionary:
	for facility_variant in _public_occupied_facilities():
		var facility := facility_variant as Dictionary
		if str(facility.get("facility_id", "")) == facility_id:
			return facility.duplicate(true)
	return {}


func _enemy_facility_region_current(
	actor_id: String,
	region_id: String
) -> bool:
	if region_id.is_empty():
		return false
	for facility_variant in _public_occupied_facilities():
		var facility := facility_variant as Dictionary
		if (
			_facility_owner_id(facility) != actor_id
			and str(facility.get("status", "active")) != "destroyed"
			and str(facility.get("region_id", "")) == region_id
		):
			return true
	return false


func _facility_owner_id(facility: Dictionary) -> String:
	return str(facility.get(
		"owner_player_id",
		facility.get("owner_id", facility.get("owner_public_id", ""))
	))


func _ai_target_contract(target_kind: String) -> String:
	return {
		"self_source": "self",
		"enemy_public_facility": "enemy_facility",
		"enemy_public_monster": "enemy_monster",
		"enemy_facilities_in_public_region": "region",
		"enemy_facilities_in_current_region": "region",
	}.get(target_kind, "none")


func _pure_copy(value: Variant) -> Variant:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	if value is Array:
		return (value as Array).duplicate(true)
	return value


func _v076_commodity_enabled() -> bool:
	return _v076_commodity_policy == CommodityCandidateProfile.PROFILE_ID \
		and is_instance_valid(_v076_commodity_core) and is_instance_valid(_v076_commodity_bridge)


func _v076_installation_enabled() -> bool:
	return is_instance_valid(_v076_commodity_bridge) and is_instance_valid(_v076_commodity_core)


func _standard_goods_site(facility_id: String) -> Dictionary:
	for slot: Dictionary in _facility_slots:
		if slot.get("facility_id") == facility_id and slot.get("occupancy") == "occupied" and slot.get("facility_type") in ["factory","market"]:
			return CommoditySourceAdapter.installation_binding(slot)
	return {}


func _v076_commodity_setup_reason(setup: Dictionary, chapter: Dictionary) -> String:
	if setup.is_empty():
		return ""
	if chapter.is_empty() and setup.has("standard_candidate_id"):
		return StandardCommodityCandidate.standard_setup_reason(setup)
	if not CommodityWire.closed(setup, ["economic_policy", "profile_id"]) \
			or typeof(setup.get("economic_policy")) != TYPE_STRING \
			or typeof(setup.get("profile_id")) != TYPE_STRING \
			or setup.get("economic_policy") != CommodityCandidateProfile.PROFILE_ID \
			or setup.get("profile_id") != CommodityCandidateProfile.PROFILE_ID:
		return "commodity_economic_setup_invalid"
	if chapter.is_empty():
		return "commodity_candidate_requires_explicit_chapter"
	if typeof(chapter.get("chapter_id")) != TYPE_STRING or chapter.get("chapter_id") not in [ChapterRuntimeSetup.Catalog.FIRST_CHAPTER_ID, ChapterRuntimeSetup.Catalog.SECOND_CHAPTER_ID]:
		return "commodity_candidate_chapter_not_enabled"
	return ""


static func _v076_commodity_catalog_rank_one(value: Variant) -> int:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or value != 1:
		return 0
	return 1


func _v076_commodity_prepare_session(token: String, restore_trade_id: String = "") -> Dictionary:
	if _v076_commodity_requested_setup.is_empty():
		if not _v076_chapter_start_contract.is_empty():
			return {"accepted": true, "reason_code": "legacy_economy_preserved"}
		var placement := CommodityInstallBridge.StandardPlacements.new()
		# A transaction capability belongs to this process. Goods need a persistent
		# match identity so their existing shipment and receipt IDs survive loading.
		var trade_id := ("standard.goods." + token).sha256_text() if restore_trade_id.is_empty() else restore_trade_id
		if trade_id.length() != 64 or not trade_id.is_valid_hex_number(false):
			return {"accepted": false, "reason_code": "invalid_standard_trade_identity"}
		var session := "standard.placement." + trade_id
		var ready := placement.begin(session, _match_id, _player_ids, _standard_goods_site, _map_genesis_receipt, _seed)
		if not ready.accepted:
			return ready
		return _bind_commodity_participants(session, placement)
	var definitions: Array = []
	for definition_id in _alpha01_commodity_track_definition_ids():
		var row: Dictionary = DBG_CORE.CARD_RUNTIME_CATALOG_V06.card_snapshot(str(definition_id))
		var machine: Dictionary = row.get("machine", {}) as Dictionary
		# Catalog JSON metadata can contain the exact scalar 1.0. Normalize only
		# the declared rank-one source before entering strict authority DTOs.
		var native_rank: int = _v076_commodity_catalog_rank_one(machine.get("rank"))
		if native_rank != 1:
			return {"accepted": false, "reason_code": "commodity_native_catalog_rank_invalid"}
		definitions.append({"commodity_id": machine.get("card_id"), "primary_color": machine.get("industry_id"), "level": native_rank})
	var profile := CommodityCandidateProfile.build_runtime_config(definitions)
	if not bool(profile.get("accepted", false)):
		return profile
	var session := "commodity.session." + token
	var core := CommodityEconomyCore.new()
	var begun := core.begin_session(session, _match_id, _player_ids, profile.config, 0)
	if not bool(begun.get("accepted", false)):
		return begun
	var attached := _bind_commodity_participants(session, core)
	if not attached.accepted:
		return attached
	_v076_commodity_policy = CommodityCandidateProfile.PROFILE_ID
	_v076_commodity_facts_dirty = true
	return _v076_commodity_join_dirty_facts()


func _bind_commodity_participants(session: String, core: RefCounted) -> Dictionary:
	for actor_id in _player_ids:
		var native: Variant = _dbg_by_player.get(actor_id)
		if not (native is Object) or not is_instance_valid(native) or not native.has_method("commodity_install_bind_session"):
			return {"accepted": false, "reason_code": "commodity_native_install_port_missing"}
		var binding: Dictionary = native.call("commodity_install_bind_session", session)
		if not bool(binding.get("accepted", false)):
			return binding
	var facade := CommodityNativeFacade.new()
	var configured := facade.configure(session, _player_ids, _dbg_by_player)
	if not bool(configured.get("accepted", false)):
		return configured
	var bridge := CommodityInstallBridge.new()
	var bridged := bridge.bind_session(core, facade, session, _player_ids)
	if not bool(bridged.get("accepted", false)):
		return bridged
	_v076_commodity_session = session
	_v076_commodity_core = core
	_v076_commodity_bridge = bridge
	_v076_commodity_facade = facade
	return bridged


func _v076_commodity_advance_committed_world(tick: int, clock: Dictionary) -> Dictionary:
	var world: Variant = clock.get("world_tick")
	if typeof(world) != TYPE_INT or int(world) < _v076_commodity_world_tick:
		return {"accepted": false, "reason_code": "commodity_world_tick_missing_or_reversed"}
	var joined := _v076_commodity_join_dirty_facts()
	if not bool(joined.get("accepted", false)):
		return joined
	var advanced: Dictionary = _v076_commodity_core.call("advance_world", _v076_commodity_session, tick, int(world), _v076_commodity_facts_revision)
	if bool(advanced.get("accepted", false)):
		_v076_commodity_world_tick = int(world)
		_v076_commodity_gdp_cache = {}
	return advanced


func _v076_commodity_join_dirty_facts() -> Dictionary:
	if not _v076_commodity_enabled() or not _v076_commodity_facts_dirty:
		return {"accepted": true, "reason_code": "commodity_facility_facts_unchanged"}
	var facilities: Array = []
	var by_id: Dictionary = {}
	var warehouse_buffers: Array = []
	for slot_variant in _facility_slots:
		var slot: Dictionary = slot_variant
		if slot.get("occupancy") == "occupied" and slot.get("facility_type") == "warehouse":
			# These values come from the authoritative, decorated V074 slot, not
			# a UI/catalog guess. Per-minute -> 20Hz fixed-point units is an
			# explicit chapter-candidate adapter; standard mode never enters here.
			for field in ["capacity", "ingress_throughput", "egress_throughput"]:
				if typeof(slot.get(field)) != TYPE_INT or int(slot[field]) < 0:
					return {"accepted": false, "reason_code": "commodity_warehouse_native_profile_invalid"}
			if int(slot.capacity) <= 0:
				return {"accepted": false, "reason_code": "commodity_warehouse_native_capacity_invalid"}
			var warehouse_profile := {
				"capacity_quanta": int(slot.capacity) * CommodityCandidateProfile.QUANTITY_SCALE,
				"ingress_rate_numerator": int(slot.ingress_throughput) * CommodityCandidateProfile.QUANTITY_SCALE,
				"egress_rate_numerator": int(slot.egress_throughput) * CommodityCandidateProfile.QUANTITY_SCALE,
				"rate_denominator": 60 * CommodityCandidateProfile.TICKS_PER_SECOND,
				"source_ref": CommodityCandidateProfile.SOURCE_REF + ":warehouse_native_slot_per_minute_v1",
			}
			var warehouse_adapted := CommoditySourceAdapter.warehouse_buffer_fact(slot, warehouse_profile)
			if not bool(warehouse_adapted.get("accepted", false)):
				return warehouse_adapted
			warehouse_buffers.append(warehouse_adapted.warehouse_buffer)
			continue
		if slot.get("occupancy") != "occupied" or slot.get("facility_type") not in ["factory", "market"]:
			continue
		# Explicit full-throughput candidate profile; no old GDP/solar fees copied.
		var profile := CommodityCandidateProfile.facility_profile(int(slot.get("rank", 0)), CommodityCandidateProfile.THROUGHPUT_SCALE, CommodityCandidateProfile.THROUGHPUT_SCALE)
		var adapted := CommoditySourceAdapter.occupied_facility_fact(slot, profile)
		if not bool(adapted.get("accepted", false)):
			return adapted
		facilities.append(adapted.facility)
		by_id[adapted.facility.facility_id] = adapted.facility
	var active: Dictionary = _v076_commodity_core.call("active_installations_for_authority", _v076_commodity_session)
	if not bool(active.get("accepted", false)):
		return active
	var routes: Array = []
	var seen: Dictionary = {}
	for production in active.installations:
		if production.mode != "production" or not by_id.has(production.facility_id):
			continue
		for demand in active.installations:
			if demand.mode != "demand" or production.product_id != demand.product_id or not by_id.has(demand.facility_id):
				continue
			var factory: Dictionary = by_id[production.facility_id]
			var market: Dictionary = by_id[demand.facility_id]
			if factory.region_id != market.region_id:
				continue
			var route_id := "commodity.route." + CommodityWire.fingerprint([factory.facility_id, market.facility_id, production.product_id])
			if seen.has(route_id):
				continue
			seen[route_id] = true
			routes.append({"route_id": route_id, "source_facility_id": factory.facility_id, "demand_facility_id": market.facility_id, "product_id": production.product_id, "capacity_quanta_per_tick": CommodityCandidateProfile.SAME_REGION_ROUTE_CAPACITY_QUANTA_PER_TICK, "source_ref": CommodityCandidateProfile.SOURCE_REF})
	# A warehouse can sell physical stock even when its original factory no
	# longer produces. Demand remains the actual installed product/market.
	for warehouse in warehouse_buffers:
		for demand in active.installations:
			if demand.mode != "demand" or not by_id.has(demand.facility_id):
				continue
			var market: Dictionary = by_id[demand.facility_id]
			if market.region_id != warehouse.region_id or market.industry_id != warehouse.industry_id:
				continue
			var route_id := "commodity.route." + CommodityWire.fingerprint([warehouse.facility_id, market.facility_id, demand.product_id])
			if seen.has(route_id):
				continue
			seen[route_id] = true
			routes.append({"route_id": route_id, "source_facility_id": warehouse.facility_id, "demand_facility_id": market.facility_id, "product_id": demand.product_id, "capacity_quanta_per_tick": CommodityCandidateProfile.SAME_REGION_ROUTE_CAPACITY_QUANTA_PER_TICK, "source_ref": CommodityCandidateProfile.SOURCE_REF})
	var next_revision := _v076_commodity_facts_revision + 1
	var result: Dictionary = _v076_commodity_core.call("replace_facts", _v076_commodity_session, next_revision, _v076_commodity_world_tick, facilities, routes, warehouse_buffers)
	if bool(result.get("accepted", false)):
		_v076_commodity_facts_revision = next_revision
		_v076_commodity_facts_dirty = false
	return result


func _v076_commodity_facility_projection(economic_view: Dictionary, actor_id: String) -> Dictionary:
	if not _v076_commodity_enabled() or not _player_ids.has(actor_id) \
			or not bool(economic_view.get("accepted", false)) or economic_view.get("owner_id") != actor_id:
		return {}
	var result: Dictionary = {}
	for value in economic_view.get("warehouse_buffers", []) as Array:
		if not value is Dictionary:
			continue
		var warehouse := value as Dictionary
		if warehouse.get("owner_id") != actor_id or warehouse.get("facility_type") != "warehouse":
			continue
		var id := str(warehouse.get("facility_id", ""))
		if id.is_empty() or typeof(warehouse.get("capacity_quanta")) != TYPE_INT \
				or typeof(warehouse.get("ingress_rate_numerator")) != TYPE_INT \
				or typeof(warehouse.get("egress_rate_numerator")) != TYPE_INT \
				or typeof(warehouse.get("rate_denominator")) != TYPE_INT or int(warehouse.rate_denominator) <= 0:
			continue
		result[id] = {
			"owner_id": actor_id, "facility_id": id, "facility_generation": warehouse.get("facility_generation"),
			"facility_type": "warehouse", "primary_color": warehouse.get("industry_id"),
			"region_id": warehouse.get("region_id"), "rank": warehouse.get("rank"),
			"capacity_quanta": warehouse.capacity_quanta,
			"quantity_scale": CommodityCandidateProfile.QUANTITY_SCALE,
			"ticks_per_minute": 60 * CommodityCandidateProfile.TICKS_PER_SECOND,
			"ingress_rate_numerator": warehouse.ingress_rate_numerator,
			"egress_rate_numerator": warehouse.egress_rate_numerator,
			"rate_denominator": warehouse.rate_denominator,
			"stock_available_quanta": 0, "stock_received_quanta": 0,
			"stock_sold_quanta": 0, "stock_destroyed_quanta": 0,
		}
	for value in economic_view.get("stocks", []) as Array:
		if not value is Dictionary:
			continue
		var stock := value as Dictionary
		var id := str(stock.get("facility_id", ""))
		if stock.get("owner_id") != actor_id or not result.has(id):
			continue
		var summary: Dictionary = result[id]
		if stock.get("facility_generation") != summary.facility_generation:
			continue
		for field in ["available_quanta", "received_quanta", "sold_quanta", "destroyed_quanta"]:
			if typeof(stock.get(field)) == TYPE_INT and int(stock[field]) >= 0:
				summary["stock_" + field] = int(summary["stock_" + field]) + int(stock[field])
	return result


func _v075_region_integrity_projection() -> Dictionary:
	var journal: Variant = _facility_damage_bridge_state.get("receipt_journal", {})
	return RegionIntegrityProjection.project(
		_facility_slots,
		journal,
		_runtime_region_ids(),
		true
	)


func _v075_solar_projection_before_integrity() -> Array:
	return super._region_solar_projection()


func _region_solar_projection() -> Array:
	var enriched := RegionIntegrityStandardPolicy.enrich_region_solar_rows(
		_v075_solar_projection_before_integrity(),
		_v075_region_integrity_projection()
	)
	if not bool(enriched.get("accepted", false)):
		return []
	return (enriched.get("rows", []) as Array).duplicate(true)


func _v075_standard_completed_gdp_milli(actor_id: String) -> Dictionary:
	var projected := RegionIntegrityStandardPolicy.completed_standard_gdp_milli(
		actor_id,
		_player_ids,
		_facility_slots,
		_region_solar_projection(),
		_zero_colors()
	)
	if not bool(projected.get("accepted", false)):
		return {}
	return (projected.get("gdp_milli", {}) as Dictionary).duplicate(true)


func _completed_gdp_milli(actor_id: String) -> Dictionary:
	if not _v076_commodity_enabled():
		return _v075_standard_completed_gdp_milli(actor_id)
	if not _player_ids.has(actor_id):
		return {}
	if _v076_commodity_gdp_cache.has(actor_id):
		return (_v076_commodity_gdp_cache[actor_id] as Dictionary).duplicate(true)
	var actual: Dictionary = _v076_commodity_core.call("completed_gdp_for_owner", _v076_commodity_session, actor_id)
	if not bool(actual.get("accepted", false)) or not (actual.get("gdp_milli") is Dictionary):
		return {}
	_v076_commodity_gdp_cache[actor_id] = actual.gdp_milli.duplicate(true)
	return actual.gdp_milli.duplicate(true)


func _v076_commodity_queued_ids(actor_id: String) -> Dictionary:
	var ids: Dictionary = {}
	for row in _queued_by_player.get(actor_id, []) as Array:
		if str(row.get("action_domain", "")) == "commodity":
			ids[str(row.get("card_instance_id", ""))] = true
	return ids


func commodity_install_actions(actor_id: String) -> Array:
	if not _v076_installation_enabled() or not _player_ids.has(actor_id) or _phase != "submission" \
			or bool(_locked_by_player.get(actor_id, false)) or (_queued_by_player.get(actor_id, []) as Array).size() >= MAX_ACTIONS_PER_PLAYER:
		return []
	var native: Dictionary = _v076_commodity_facade.call("commodity_install_authority_view", _v076_commodity_session, actor_id)
	if not bool(native.get("accepted", false)):
		return []
	var queued := _v076_commodity_queued_ids(actor_id)
	var result: Array = []
	for card in native.cards:
		if card.locked or card.available_from_batch_id > native.batch_id or queued.has(card.instance_id):
			continue
		for slot in _facility_slots:
			if slot.get("occupancy") != "occupied" or slot.get("owner_id") != actor_id \
					or slot.get("industry_id") != card.primary_color or slot.get("facility_type") not in ["factory", "market"]:
				continue
			var mode := "production" if slot.facility_type == "factory" else "demand"
			result.append({"action_domain": "commodity", "source_kind": "commodity_card", "card_instance_id": card.instance_id, "commodity_id": card.commodity_id, "level": card.level, "primary_color": card.primary_color, "target_slot_id": slot.slot_id, "target_facility_id": slot.facility_id, "target_region_id": slot.region_id, "facility_type": slot.facility_type, "commodity_mode": mode, "asset_cost": _v076_commodity_zero_cost(), "action_slot_cost": 1, "available_from_batch_id": card.available_from_batch_id})
	return result


func queue_commodity_install(actor_id: String, card_instance_id: String, target_slot_id: String, mode: String) -> Dictionary:
	var selected: Dictionary = {}
	for option in commodity_install_actions(actor_id):
		if option.card_instance_id == card_instance_id and option.target_slot_id == target_slot_id and option.commodity_mode == mode:
			selected = option
			break
	if selected.is_empty():
		return _reject_action(_v076_commodity_disabled_reason(actor_id, card_instance_id, mode))
	var native: Dictionary = _v076_commodity_facade.call("commodity_install_authority_view", _v076_commodity_session, actor_id)
	if not bool(native.get("accepted", false)):
		return _reject_action("commodity_native_view_unavailable")
	var card: Dictionary = {}
	for row in native.get("cards", []) as Array:
		if row.instance_id == card_instance_id:
			card = row.duplicate(true)
	var facility: Dictionary = {}
	for slot in _facility_slots:
		if slot.get("slot_id") == target_slot_id:
			facility = CommoditySourceAdapter.installation_binding(slot)
	if card.is_empty() or facility.is_empty():
		return _reject_action("commodity_install_source_or_target_changed")
	var action_id := _next_submission_action_id(actor_id)
	var binding := {"actor_id": actor_id, "action_id": action_id, "card_instance_id": card_instance_id, "card_definition_id": card.commodity_id, "target_slot_id": target_slot_id, "target_region_id": selected.target_region_id, "action_domain": "commodity", "target_bound": true, "commodity_install_binding": {"owner_id": actor_id, "card": card, "facility": facility, "mode": mode}}
	var queue := _queued_by_player.get(actor_id, []) as Array
	queue.append(binding)
	_queued_by_player[actor_id] = queue
	_clear_v075_submission_caches()
	var receipt := {"accepted": true, "reason_code": "commodity_install_queued", "action_id": action_id, "player_message": "商品安装已加入本轮行动（零资产费，占1个行动）"}
	action_queued.emit(receipt)
	_emit_local_state()
	return receipt


func _v076_remove_queued_commodity_action(actor_id: String, action_id: String) -> Dictionary:
	var queue := _queued_by_player.get(actor_id, []) as Array
	for index in range(queue.size()):
		if str(queue[index].get("action_id", "")) != action_id or str(queue[index].get("action_domain", "")) != "commodity":
			continue
		if _phase != "submission" or bool(_locked_by_player.get(actor_id, false)):
			return _reject_action("queue_binding_locked")
		queue.remove_at(index)
		_queued_by_player[actor_id] = queue
		_clear_v075_submission_caches()
		_emit_local_state()
		return {"accepted": true, "reason_code": "queued_action_removed", "player_message": "配置已撤回，商品仍在库存"}
	return {}


func _v076_commodity_zero_cost() -> Dictionary:
	var cost := _zero_colors()
	cost["any"] = 0
	return cost


func _v076_build_commodity_bound_actions(actor_id: String, binding: Dictionary, local_index: int) -> Dictionary:
	if not _v076_installation_enabled():
		return {}
	var action_id := str(binding.get("action_id", ""))
	var reservation_id := str(_v076_commodity_reservations.get(action_id, ""))
	var commodity_binding := binding.get("commodity_install_binding", {}) as Dictionary
	if reservation_id.is_empty() or commodity_binding.get("owner_id") != actor_id:
		return {}
	var cost := _v076_commodity_zero_cost()
	var target := ASSET_BATCH_CORE.build_target_binding("binding.%s" % action_id, [commodity_binding.facility.facility_id], maxi(1, _batch_number))
	var asset_action := ASSET_BATCH_CORE.build_prebound_action(action_id, "commodity_card", commodity_binding.card.instance_id, local_index, commodity_binding.card.commodity_id, target, "commodity." + str(commodity_binding.mode), cost, _zero_colors())
	var public_action := PublicActionBatchCore.build_commodity_install_action(action_id, actor_id, local_index, commodity_binding, reservation_id, cost)
	if asset_action.is_empty() or public_action.is_empty():
		return {}
	return {"asset_action": asset_action, "facility_action": public_action}


func _v076_commodity_prepare_lock(actor_id: String) -> Dictionary:
	if not _v076_installation_enabled() or bool(_locked_by_player.get(actor_id, false)):
		return {"accepted": true, "reason_code": "commodity_lock_not_required", "enabled": false}
	if not _player_ids.has(actor_id) or _phase != "submission":
		return _reject_action("submission_window_not_open")
	if _v076_commodity_core is CommodityInstallBridge.StandardPlacements and _v076_commodity_queued_ids(actor_id).is_empty():
		return {"accepted":true,"enabled":false}
	var synced: Dictionary = _v076_commodity_bridge.call("sync_native_owner", actor_id)
	if not bool(synced.get("accepted", false)):
		return synced
	var operations: Array = []
	var actions: Array = []
	for action in _queued_by_player.get(actor_id, []) as Array:
		if action.get("action_domain") != "commodity":
			continue
		var plan: Dictionary = _v076_commodity_bridge.call("plan_reserve", str(action.action_id), action.commodity_install_binding)
		if not bool(plan.get("accepted", false)):
			return plan
		operations.append(plan.operation)
		actions.append(action)
	var scope := ""
	var native: Object = _dbg_by_player[actor_id]
	if not operations.is_empty():
		if not native.has_method("commodity_install_begin_compound") or not native.has_method("commodity_install_end_compound"):
			return _reject_action("commodity_native_compound_port_missing")
		var source: Dictionary = _v076_commodity_facade.call("commodity_install_authority_view", _v076_commodity_session, actor_id)
		scope = "commodity.lock." + CommodityWire.fingerprint([_v076_commodity_session, _batch_id(), actor_id])
		var opened: Dictionary = native.call("commodity_install_begin_compound", _v076_commodity_session, scope, operations, "intent.dbg.lock.%s.%s" % [_batch_id(), actor_id], int(source.get("batch_id", 0)))
		if not bool(opened.get("accepted", false)):
			return opened
	var checkpoint := _v076_commodity_capture_owner_checkpoint()
	if checkpoint.is_empty():
		if not scope.is_empty():
			native.call("commodity_install_end_compound", _v076_commodity_session, scope, false)
		return _reject_action("commodity_submission_checkpoint_unavailable")
	var context := {"accepted": true, "reason_code": "commodity_submission_prepared", "enabled": true, "scope_id": scope, "checkpoint": checkpoint}
	for action in actions:
		var reserved: Dictionary = _v076_commodity_bridge.call("reserve_bound_install", str(action.action_id), action.commodity_install_binding)
		if not bool(reserved.get("accepted", false)):
			var undone := _v076_commodity_finish_lock(actor_id, context, false)
			return reserved if bool(undone.get("accepted", false)) else undone
		_v076_commodity_reservations[action.action_id] = reserved.reservation_id
	if _v076_commodity_core is CommodityInstallBridge.StandardPlacements:
		return context
	var frozen: Dictionary = _v076_commodity_core.call("lock_gdp", _v076_commodity_session, _batch_id(), actor_id)
	if not bool(frozen.get("accepted", false)):
		var undone := _v076_commodity_finish_lock(actor_id, context, false)
		return frozen if bool(undone.get("accepted", false)) else undone
	_v076_commodity_gdp_cache[actor_id] = frozen.frozen_gdp_milli.duplicate(true)
	return context


func _v076_commodity_finish_lock(actor_id: String, context: Dictionary, committed: bool) -> Dictionary:
	if not bool(context.get("enabled", false)):
		return {"accepted": true, "reason_code": "commodity_lock_not_required"}
	var scope := str(context.get("scope_id", ""))
	if not committed:
		var restored := _v076_commodity_restore_owner_checkpoint(context.checkpoint)
		if not bool(restored.get("accepted", false)):
			return restored
	if not scope.is_empty():
		var closed: Dictionary = (_dbg_by_player[actor_id] as Object).call("commodity_install_end_compound", _v076_commodity_session, scope, committed)
		if not bool(closed.get("accepted", false)):
			return closed
	return {"accepted": true, "reason_code": "commodity_submission_committed" if committed else "commodity_submission_restored"}


func _v076_commodity_capture_owner_checkpoint() -> Dictionary:
	var captured: Dictionary = _v076_commodity_bridge.call("capture_checkpoint")
	if not bool(captured.get("accepted", false)):
		return {}
	return {"bridge": captured.checkpoint, "reservations": _v076_commodity_reservations.duplicate(true), "facts_revision": _v076_commodity_facts_revision, "world_tick": _v076_commodity_world_tick, "facts_dirty": _v076_commodity_facts_dirty, "asset_state": _asset_state.duplicate(true), "facility_state": _facility_state.duplicate(true), "queued_by_player": _queued_by_player.duplicate(true), "locked_by_player": _locked_by_player.duplicate(true), "phase": _phase, "public_progress_points": _public_progress_points, "public_history": _public_history.duplicate(true)}


func _v076_commodity_restore_owner_checkpoint(checkpoint: Dictionary) -> Dictionary:
	var restored: Dictionary = _v076_commodity_bridge.call("restore_checkpoint", checkpoint.get("bridge", {}))
	if not bool(restored.get("accepted", false)):
		return restored
	_v076_commodity_reservations = checkpoint.reservations.duplicate(true)
	_v076_commodity_facts_revision = int(checkpoint.facts_revision)
	_v076_commodity_world_tick = int(checkpoint.world_tick)
	_asset_state = checkpoint.asset_state.duplicate(true)
	_facility_state = checkpoint.facility_state.duplicate(true)
	_queued_by_player = checkpoint.queued_by_player.duplicate(true)
	_locked_by_player = checkpoint.locked_by_player.duplicate(true)
	_phase = str(checkpoint.phase)
	_public_progress_points = int(checkpoint.public_progress_points)
	_public_history = checkpoint.public_history.duplicate(true)
	_sync_facility_slots()
	_sync_asset_balances()
	_v076_commodity_facts_dirty = bool(checkpoint.facts_dirty)
	_v076_commodity_gdp_cache = {}
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	return {"accepted": true, "reason_code": "commodity_owner_joint_checkpoint_restored"}


func _v076_commodity_resolve_install(pending: Dictionary) -> Dictionary:
	var action: Dictionary = pending.get("action", pending)
	var reservation_id := str(action.get("commodity_reservation_id", _v076_commodity_reservations.get(str(action.get("action_id", "")), "")))
	var committed: Dictionary = _v076_commodity_bridge.call("commit_install", reservation_id)
	var effect := bool(committed.get("accepted", false))
	var target_released := not effect and str(committed.get("reason_code", "")) == "bound_install_target_changed_card_released" \
		and not (committed.get("native_receipt", {}) as Dictionary).is_empty()
	if not effect and not target_released:
		return {"accepted": false, "reason_code": str(committed.get("reason_code", "commodity_install_failed")), "transaction_completed": false}
	_v076_commodity_facts_dirty = true
	_v076_commodity_reservations.erase(str(action.get("action_id", "")))
	return {"accepted": true, "reason_code": "commodity_install_committed" if effect else "commodity_install_bound_target_changed", "effect_committed": effect, "transaction_completed": true}


func _v076_commodity_disabled_reason(actor_id: String, card_id: String, mode: String, authorized_native: Dictionary = {}) -> String:
	if not _v076_installation_enabled():
		return "commodity_economy_not_enabled"
	if not _player_ids.has(actor_id):
		return "commodity_actor_not_registered"
	if mode not in ["production", "demand"]:
		return "commodity_install_mode_invalid"
	if _phase != "submission":
		return "commodity_install_submission_only"
	if bool(_locked_by_player.get(actor_id, false)):
		return "actor_submission_locked"
	if (_queued_by_player.get(actor_id, []) as Array).size() >= MAX_ACTIONS_PER_PLAYER:
		return "local_queue_full"
	if _v076_commodity_queued_ids(actor_id).has(card_id):
		return "commodity_card_already_queued"
	var native: Dictionary = authorized_native
	if native.is_empty():
		native = _v076_commodity_facade.call("commodity_install_authority_view", _v076_commodity_session, actor_id)
	if not bool(native.get("accepted", false)) or native.get("owner_player_id") != actor_id:
		return "commodity_native_view_unavailable"
	for card in native.get("cards", []) as Array:
		if card.instance_id == card_id:
			if card.locked or card.available_from_batch_id > int(native.get("batch_id", 0)):
				return "commodity_not_available_this_batch"
			return "owned_same_color_factory_required" if mode == "production" else "owned_same_color_market_required"
	return "commodity_not_owned"


func _v076_commodity_disabled_reasons(actor_id: String, options: Array) -> Dictionary:
	# Only this viewer's Native inventory is read; no rival demand/stock is exposed.
	var native: Dictionary = _v076_commodity_facade.call("commodity_install_authority_view", _v076_commodity_session, actor_id)
	var result: Dictionary = {}
	var available: Dictionary = {}
	for option in options:
		available[str(option.card_instance_id) + ":" + str(option.commodity_mode)] = true
	for card in native.get("cards", []) as Array:
		var reasons: Dictionary = {}
		for mode in ["production", "demand"]:
			reasons[mode] = "" if available.has(str(card.instance_id) + ":" + mode) else _v076_commodity_disabled_reason(actor_id, str(card.instance_id), mode, native)
		result[card.instance_id] = reasons
	return result


func merge_commodity_pair(actor_id: String, left_id: String, right_id: String) -> Dictionary:
	if not _player_ids.has(actor_id) or _phase not in ["submission", "maintenance"]:
		return _reject_action("commodity_merge_phase_invalid")
	if (_phase == "submission" and bool(_locked_by_player.get(actor_id, false))) \
			or (_phase == "maintenance" and bool(_maintenance_done.get(actor_id, false))):
		return _reject_action("commodity_merge_actor_locked")
	var queued := _v076_commodity_queued_ids(actor_id)
	if queued.has(left_id) or queued.has(right_id):
		return _reject_action("commodity_merge_source_already_queued")
	var dbg: Object = _dbg_by_player[actor_id]
	var intent: Dictionary = dbg.call("create_intent", "intent.commodity.merge.%s.%s.%s" % [_batch_id(), left_id, right_id], actor_id, DBG_CORE.ACTION_MERGE_COMMODITIES, {"left_instance_id": left_id, "right_instance_id": right_id})
	var result: Dictionary = dbg.call("apply_intent", intent)
	if not bool(result.get("success", false)):
		return _reject_action(str(result.get("reason_code", "commodity_merge_rejected")))
	_clear_v075_submission_caches()
	_emit_local_state()
	return {"accepted": true, "reason_code": "commodity_merge_committed", "player_message": "商品手动合成完成"}


func _v076_commodity_auto_queue_and_lock(actor_id: String) -> Dictionary:
	if bool(_locked_by_player.get(actor_id, false)):
		return {"accepted": true, "reason_code": "submission_already_locked"}
	var native: Dictionary = _v076_commodity_facade.call("commodity_install_authority_view", _v076_commodity_session, actor_id)
	if bool(native.get("accepted", false)) and (native.cards as Array).size() < 5:
		var facts := _v075_track_acquisition_facts(actor_id)
		var item := _v076_commodity_ai_track_choice(actor_id, facts.get("own_segment_items", []) as Array)
		if not item.is_empty():
			var acquired := acquire_track_item(actor_id, str(item.get("instance_id", "")))
			if not bool(acquired.get("accepted", false)):
				return acquired
	for unused_index in range(MAX_ACTIONS_PER_PLAYER):
		var queue := _queued_by_player.get(actor_id, []) as Array
		if queue.size() >= MAX_ACTIONS_PER_PLAYER:
			break
		var installs := commodity_install_actions(actor_id)
		var install := _v076_commodity_ai_install_choice(actor_id, installs)
		if not install.is_empty():
			var queued := queue_commodity_install(actor_id, install.card_instance_id, install.target_slot_id, install.commodity_mode)
			if not bool(queued.get("accepted", false)):
				return queued
			_v075_record_ai_public_action(actor_id, "PUBLIC_CARD_QUEUED", "commodity_install_queued", "commodity", true)
			continue
		var legal := _auto_legal_actions(actor_id)
		var available := _auto_available_actions(actor_id, queue, legal)
		var preferred := _v076_commodity_ai_facility_choice(actor_id, available)
		if preferred.is_empty():
			preferred = _preferred_v075_ai_action(available, actor_id)
		if preferred.is_empty():
			break
		var domain := str(preferred.get("action_domain", "facility"))
		var queued := _v076_commit_auto_card_action(actor_id, preferred)
		if not bool(queued.get("accepted", false)):
			return queued
	return lock_player_submission(actor_id)


func _v076_commodity_ai_own_installations(actor_id: String) -> Array:
	var result: Array = []
	var view: Dictionary = _v076_commodity_core.call("private_snapshot", _v076_commodity_session, actor_id)
	for installed in view.get("installations", []) as Array:
		if installed.get("status") == "active":
			result.append({"facility_id": installed.facility_id, "product_id": installed.product_id, "mode": installed.mode})
	# A same-batch second card may complete a pair, but a queued install is not
	# displayed as committed and is never used as native production evidence.
	for action in _queued_by_player.get(actor_id, []) as Array:
		if action.get("action_domain", "") != "commodity":
			continue
		var binding: Dictionary = action.commodity_install_binding
		result.append({"facility_id": binding.facility.facility_id, "product_id": binding.card.commodity_id, "mode": binding.mode})
	return result


func _v076_commodity_ai_install_choice(actor_id: String, options: Array) -> Dictionary:
	var configured := _v076_commodity_ai_own_installations(actor_id)
	var best: Dictionary = {}
	var best_score := -1
	for option in options:
		var repeated := false
		var complementary := false
		for installed in configured:
			if installed.product_id != option.commodity_id:
				continue
			if installed.facility_id == option.target_facility_id and installed.mode == option.commodity_mode:
				repeated = true
			if installed.mode == option.commodity_mode:
				continue
			for slot in _facility_slots:
				if slot.get("facility_id") == installed.facility_id and slot.get("region_id") == option.target_region_id:
					complementary = true
		if repeated:
			continue
		var score := 100 if complementary else (20 if option.commodity_mode == "production" else 10)
		if score > best_score:
			best_score = score
			best = option
	return best.duplicate(true)


func _v076_commodity_ai_track_choice(actor_id: String, own_items: Array) -> Dictionary:
	var configured := _v076_commodity_ai_own_installations(actor_id)
	var best: Dictionary = {}
	var best_score := -1
	for item in own_items:
		if item.get("card_kind") != "commodity_card" or not bool(item.get("claimable", false)):
			continue
		var catalog: Dictionary = DBG_CORE.CARD_RUNTIME_CATALOG_V06.card_snapshot(str(item.get("card_definition_id", "")))
		var machine: Dictionary = catalog.get("machine", {})
		var product_id := str(machine.get("card_id", ""))
		var color := str(machine.get("industry_id", ""))
		var score := 0
		for slot in _facility_slots:
			if slot.get("occupancy") == "occupied" and slot.get("owner_id") == actor_id and slot.get("industry_id") == color:
				score = maxi(score, 10)
		for installed in configured:
			if installed.product_id == product_id:
				score = maxi(score, 100)
		if score > best_score:
			best_score = score
			best = item
	return best.duplicate(true)


func _v076_commodity_ai_facility_choice(actor_id: String, available: Array) -> Dictionary:
	var native: Dictionary = _v076_commodity_facade.call("commodity_install_authority_view", _v076_commodity_session, actor_id)
	var wanted: Dictionary = {}
	for card in native.get("cards", []) as Array:
		wanted[str(card.primary_color)] = true
	var configured_facilities: Array = []
	for slot in _facility_slots:
		if slot.get("occupancy") == "occupied" and slot.get("owner_id") == actor_id and slot.get("facility_type") in ["factory", "market"]:
			configured_facilities.append(slot)
	for queued in _queued_by_player.get(actor_id, []) as Array:
		if queued.get("action_domain", "facility") != "facility":
			continue
		var card := _card_for_queued_action(actor_id, str(queued.get("card_instance_id", "")))
		configured_facilities.append({"industry_id": card.get("primary_color"), "facility_type": card.get("card_type"), "region_id": queued.get("target_region_id")})
	var best: Dictionary = {}
	var best_score := -1
	for option in available:
		if option.get("action_domain", "facility") != "facility" or not wanted.has(str(option.get("industry_id", ""))) \
				or option.get("facility_type") not in ["factory", "market"]:
			continue
		var duplicate := false
		var complementary := false
		for facility in configured_facilities:
			if facility.get("industry_id") != option.industry_id or facility.get("region_id") != option.target_region_id:
				continue
			if facility.get("facility_type") == option.facility_type:
				duplicate = true
			else:
				complementary = true
		if duplicate:
			continue
		var score := 100 if complementary else (20 if option.facility_type == "factory" else 10)
		if score > best_score:
			best_score = score
			best = option
	return best.duplicate(true)

var _v076_claim_scoped_withdrawal_metrics_v1: Dictionary = {
	"availability_calls": 0, "availability_supported": 0, "availability_fallback": 0,
	"remove_calls": 0, "remove_supported": 0, "remove_fallback": 0, "removal_successes": 0,
}

# Opt-in, source-native withdrawal read scope. No cached verdict or row survives
# this invocation. Only the claimed actor's original fresh DBG readiness read
# authorizes the card; all other raw hands are inspected solely to force the
# complete compatibility path for an alias or unsupported identity container.
func _v076_claim_scoped_withdrawal_row_v1(
	adapter: Node, unit_uid: int, submission_id: String
) -> Dictionary:
	var unsupported := {"supported": false}
	if OS.get_environment("V076_MILITARY_CLAIM_SCOPED_WITHDRAWAL") != "1" \
		or not Thread.is_main_thread() or not is_inside_tree() \
		or get_script() != load("res://scripts/v075_runtime/v075_runtime_owner.gd") \
		or not _v076_world_time_enabled or _match_id.is_empty() \
		or unit_uid <= 0 or submission_id.is_empty() \
		or not is_instance_valid(adapter) \
		or adapter != _v076_monster_production_adapter \
		or adapter.get_script() != load("res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd"):
		return unsupported
	var flow: Node = get_parent()
	if not is_instance_valid(flow) \
		or flow.get_script() != load("res://scripts/v075_runtime/v075_application_flow.gd") \
		or flow.get("_runtime_owner") != self \
		or flow.get("_v076_production_adapter") != adapter \
		or not bool(flow.get("_v076_production_ready")) \
		or adapter.get_parent() != flow or adapter.get("_runtime_owner") != self:
		return unsupported
	var main_ancestor: Node = flow
	while main_ancestor != null and main_ancestor.scene_file_path != "res://scenes/main.tscn":
		main_ancestor = main_ancestor.get_parent()
	if main_ancestor == null:
		return unsupported
	var kernel: Node = flow.get("_v076_kernel") as Node
	var input_owner: Node = flow.get("_v076_private_direct_action_owner") as Node
	if not is_instance_valid(kernel) or not is_instance_valid(input_owner) \
		or kernel != _v076_time_kernel or adapter.get("_kernel") != kernel \
		or kernel.get_parent() != flow or input_owner.get_parent() != flow \
		or kernel.get_script() != load("res://scripts/v076/simulation/v076_deterministic_kernel.gd") \
		or input_owner.get_script() != load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") \
		or not bool(input_owner.get("_configured")) or input_owner.get("_kernel") != kernel \
		or input_owner.get("_source_authorization_port") != adapter \
		or input_owner.get("_card_catalog_owner") != adapter \
		or input_owner.get("_asset_quantity_owner") != adapter \
		or input_owner.get("_military_unit_state_owner") != adapter \
		or input_owner.get("_facility_damage_intent_owner") != self \
		or input_owner.get("_monster_damage_command_pipeline") != adapter:
		return unsupported
	# Use the existing exact pending-consumer authorization; no user-provided
	# lease or reference can turn this read optimization into a new write lane.
	var lease_variant: Variant = flow.get("_v076_private_submission_lease")
	if not bool(input_owner.get("_private_damage_call_active")) or not (lease_variant is Dictionary) \
		or (lease_variant as Dictionary).get("submission_id") != submission_id \
		or not bool(input_owner.call("_private_damage_authorized", flow, lease_variant as Dictionary, int(flow.get("_v076_ai_pending_nonce")))):
		return unsupported
	var clock_variant: Variant = kernel.call("world_phase_snapshot")
	if not (clock_variant is Dictionary) or not bool((clock_variant as Dictionary).get("valid", false)) \
		or (clock_variant as Dictionary).get("match_id") != _match_id:
		return unsupported
	# Use the existing detached native domain getter, never a caller-provided
	# DTO or live _domain_states reference. No mutable authority alias escapes.
	var domain_variant: Variant = kernel.call("domain_state", "future.private_direct_action_input")
	if not (domain_variant is Dictionary):
		return unsupported
	var ledger_variant: Variant = (domain_variant as Dictionary).get("submission_ledger")
	if not (ledger_variant is Dictionary):
		return unsupported
	var entry_variant: Variant = (ledger_variant as Dictionary).get(submission_id)
	if not (entry_variant is Dictionary):
		return unsupported
	var entry: Dictionary = entry_variant as Dictionary
	if entry.get("submission_id") != submission_id or entry.get("action_kind") != "MILITARY" \
		or entry.get("phase") != "WITHDRAWAL_READY" \
		or typeof(entry.get("military_unit_uid")) != TYPE_INT or entry.get("military_unit_uid") != unit_uid \
		or not (entry.get("root_payload") is Dictionary) \
		or typeof(entry.get("actor_id")) != TYPE_STRING or typeof(entry.get("request_fingerprint")) != TYPE_STRING:
		return unsupported
	var actor_id: String = entry.get("actor_id")
	var root: Dictionary = entry.get("root_payload") as Dictionary
	if not _player_ids.has(actor_id) or root.get("submission_id") != submission_id \
		or root.get("actor_id") != actor_id or root.get("request_fingerprint") != entry.get("request_fingerprint") \
		or not (root.get("action_payload") is Dictionary):
		return unsupported
	var action: Dictionary = root.get("action_payload") as Dictionary
	if typeof(action.get("card_instance_id")) != TYPE_STRING \
		or typeof(action.get("military_unit_uid")) != TYPE_INT or action.get("military_unit_uid") != unit_uid:
		return unsupported
	var card_id: String = action.get("card_instance_id")
	if card_id.is_empty() or v076_military_unit_uid_for_card(card_id) != unit_uid:
		return unsupported
	var claim_variant: Variant = _v076_production_military_submission_by_uid.get(unit_uid)
	var requests_variant: Variant = input_owner.get("_submission_fingerprint_by_id")
	var intake_variant: Variant = input_owner.get("_intake_settlement_fingerprint_by_id")
	if not (claim_variant is Dictionary) or not (requests_variant is Dictionary) or not (intake_variant is Dictionary):
		return unsupported
	var claim: Dictionary = claim_variant as Dictionary
	if claim.size() != 4 or claim.get("unit_uid") != unit_uid \
		or claim.get("submission_id") != submission_id or claim.get("card_instance_id") != card_id \
		or typeof(claim.get("request_fingerprint")) != TYPE_STRING \
		or (claim.get("request_fingerprint") as String).length() != 64 \
		or claim.get("request_fingerprint") != entry.get("request_fingerprint") \
		or (requests_variant as Dictionary).get(submission_id) != entry.get("request_fingerprint") \
		or not (intake_variant as Dictionary).has(submission_id):
		return unsupported
	# Conservative alias eligibility: UID is a String hash, not a unique ID.
	# Any doubtful foreign representation uses the unchanged full roster path.
	for other_actor: String in _player_ids:
		if other_actor == actor_id:
			continue
		var other_dbg: RefCounted = _dbg_by_player.get(other_actor) as RefCounted
		if not is_instance_valid(other_dbg) or other_dbg.get_script() != DBG_CORE:
			return unsupported
		var other_state_variant: Variant = other_dbg.get("_state")
		if not (other_state_variant is Dictionary):
			return unsupported
		var other_state: Dictionary = other_state_variant as Dictionary
		var other_hand_variant: Variant = other_state.get("hand")
		if other_state.get("owner_player_id") != other_actor or not (other_hand_variant is Array):
			return unsupported
		var other_hand: Array = other_hand_variant as Array
		if other_hand.size() > DBG_CORE.HAND_LIMIT or other_hand.is_typed():
			return unsupported
		for other_card_variant: Variant in other_hand:
			if not (other_card_variant is Dictionary):
				return unsupported
			var other_card: Dictionary = other_card_variant as Dictionary
			if other_card.is_typed() or typeof(other_card.get("instance_id")) != TYPE_STRING \
				or typeof(other_card.get("card_type")) != TYPE_STRING:
				return unsupported
			var other_card_id: String = other_card.get("instance_id")
			if other_card_id.is_empty() or v076_military_unit_uid_for_card(other_card_id) == unit_uid:
				return unsupported
	var dbg: RefCounted = _dbg_by_player.get(actor_id) as RefCounted
	if not is_instance_valid(dbg) or dbg.get_script() != DBG_CORE:
		return unsupported
	# This method performs the original complete, fresh is_ready()/viewer gate.
	var hand: Array = dbg.call("authoritative_hand_identity_rows_v1", actor_id) as Array
	var found: Dictionary = {}
	for card_variant: Variant in hand:
		var card: Dictionary = card_variant as Dictionary
		if v076_military_unit_uid_for_card(str(card.get("instance_id", ""))) != unit_uid:
			continue
		if not found.is_empty():
			return unsupported
		found = card
	if found.is_empty() or found.get("instance_id") != card_id \
		or CardDefinitionsV075.card_domain(str(found.get("card_type", ""))) != "military":
		return {"supported": true, "available": false}
	return {"supported": true, "available": true, "actor_id": actor_id, "card_instance_id": card_id, "unit_uid": unit_uid}


func v076_claimed_withdrawal_card_available_v1(
	adapter: Node, unit_uid: int, submission_id: String
) -> Dictionary:
	var row := _v076_claim_scoped_withdrawal_row_v1(adapter, unit_uid, submission_id)
	_v076_claim_scoped_withdrawal_metrics_v1["availability_calls"] = int(_v076_claim_scoped_withdrawal_metrics_v1["availability_calls"]) + 1
	var metric_key := "availability_supported" if bool(row.get("supported", false)) else "availability_fallback"
	_v076_claim_scoped_withdrawal_metrics_v1[metric_key] = int(_v076_claim_scoped_withdrawal_metrics_v1[metric_key]) + 1
	return {"supported": bool(row.get("supported", false)), "available": bool(row.get("available", false))}


func v076_remove_claimed_withdrawal_card_v1(
	adapter: Node, unit_uid: int, submission_id: String, _reason: String
) -> Dictionary:
	# Repeat all eligibility and actor authority gates after asset consumption.
	# An unsupported result lets the caller freshly re-read the original index.
	var row := _v076_claim_scoped_withdrawal_row_v1(adapter, unit_uid, submission_id)
	_v076_claim_scoped_withdrawal_metrics_v1["remove_calls"] = int(_v076_claim_scoped_withdrawal_metrics_v1["remove_calls"]) + 1
	var metric_key := "remove_supported" if bool(row.get("supported", false)) else "remove_fallback"
	_v076_claim_scoped_withdrawal_metrics_v1[metric_key] = int(_v076_claim_scoped_withdrawal_metrics_v1[metric_key]) + 1
	if not bool(row.get("supported", false)):
		return {"supported": false, "removed": false}
	if not bool(row.get("available", false)):
		return {"supported": true, "removed": false}
	var actor_id := str(row.get("actor_id", ""))
	var card_id := str(row.get("card_instance_id", ""))
	var dbg: RefCounted = _dbg_by_player.get(actor_id) as RefCounted
	var request_id := MilitaryWithdrawalIdentity.request_id(submission_id, actor_id, card_id)
	if request_id.is_empty():
		return {"supported": true, "removed": false}
	# Identical original DBG command/receipt transaction, rollback, postcondition,
	# journal identity, discard transition and success-only claim release.
	var intent := dbg.call(
		"create_intent", request_id, actor_id,
		DBG_CORE.ACTION_PLAY_CARD, {"instance_id": card_id}
	) as Dictionary
	var receipt := dbg.call("apply_intent", intent) as Dictionary
	var removed := bool(receipt.get("success", false))
	if removed:
		_v076_claim_scoped_withdrawal_metrics_v1["removal_successes"] = int(_v076_claim_scoped_withdrawal_metrics_v1["removal_successes"]) + 1
		_v076_production_military_submission_by_uid.erase(unit_uid)
		_clear_v075_submission_caches()
	return {"supported": true, "removed": removed}


func v076_claim_scoped_withdrawal_metrics_snapshot_v1() -> Dictionary:
	# Only fixed primitive diagnostics, never a validity token or authority.
	# These counters never enter DBG, Kernel, receipt, Save or public payloads.
	return _v076_claim_scoped_withdrawal_metrics_v1.duplicate()
