@tool
extends Node
class_name V076PrivateDirectActionInputOwnerV1

const AuthorityCommand := preload(
	"res://scripts/v076/simulation/v076_authority_command_v1.gd"
)
const StateCodec := preload(
	"res://scripts/v076/simulation/v076_authority_state_codec.gd"
)
const DeterministicKernel := preload(
	"res://scripts/v076/simulation/v076_deterministic_kernel.gd"
)
const GeodesicMetric := preload(
	"res://scripts/v076/monster/v076_integer_geodesic_metric_v1.gd"
)
const MilitaryCrosswalk := preload(
	"res://scripts/v076/military/v076_military_card_crosswalk_v1.gd"
)
const ProfileCatalog := preload(
	"res://scripts/v076/military/v076_military_unit_profile_catalog_v1.gd"
)
const MissionCore := preload(
	"res://scripts/v075/military/v075_military_mission_core.gd"
)
const DomainReducer := preload(
	"res://scripts/v076/direct_action/v076_private_direct_action_reducer_v1.gd"
)

const ChapterMilitaryWitness := preload(
	"res://scripts/v076/chapter/v076_military_chapter_witness.gd"
)

const MilitaryWithdrawalIdentity := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")

const SCHEMA_VERSION := 1
const DOMAIN_ID := "future.private_direct_action_input"
const OWNER_ID := "component.v076.private_direct_action_input"
const COMMAND_TYPE := DomainReducer.COMMAND_TYPE_INTAKE
const DOMAIN_PRIORITY := 40
const ACTION_KIND_MILITARY := DomainReducer.ACTION_KIND_MILITARY
const ACTION_KIND_MONSTER_SKILL := DomainReducer.ACTION_KIND_MONSTER_SKILL
const MISSION_ASSAULT_REGION := "ASSAULT_REGION"
const MISSION_ASSAULT_MONSTER := "ASSAULT_MONSTER"
const ALLOWED_MISSIONS := [MISSION_ASSAULT_REGION, MISSION_ASSAULT_MONSTER]
const FORBIDDEN_MISSIONS := ["GUARD", "PROTECT"]
const REQUEST_FIELDS := [
	"schema_version",
	"submission_id",
	"actor_id",
	"mission_kind",
	"military_unit_uid",
	"catalog_card_id",
	"card_instance_id",
	"action_slot_id",
	"asset_reservation_plan",
	"source_face_id",
	"target_face_id",
	"target_region_id",
	"target_monster_source_instance_id",
	"target_region_revision",
	"public_targets",
	"source_effect_id",
	"producer_sequence",
]
const MONSTER_SKILL_REQUEST_FIELDS := [
	"schema_version",
	"submission_id",
	"actor_id",
	"producer_sequence",
]

@export var deterministic_kernel_path := NodePath("../V076DeterministicKernel")
@export var source_authorization_port_path := NodePath(
	"../GameRuntimeCoordinator/CardSemanticSourceAuthorizationPort"
)
@export var card_catalog_owner_path := NodePath(
	"../GameRuntimeCoordinator/CardRuntimeCatalogService"
)
@export var asset_quantity_owner_path := NodePath(
	"../GameRuntimeCoordinator/PlayerManaRuntimeController"
)
@export var military_unit_state_owner_path := NodePath(
	"../GameRuntimeCoordinator/MilitaryRuntimeController"
)
@export var military_physical_eta_owner_path := NodePath(
	"../V076MilitaryPhysicalEtaOwnerV1"
)
@export var facility_damage_intent_owner_path := NodePath("../V075RuntimeOwner")
@export var monster_damage_command_pipeline_path := NodePath(
	"../GameRuntimeCoordinator/RuntimeCommandPipeline"
)

var _kernel: Variant
var _source_authorization_port: Variant
var _card_catalog_owner: Variant
var _asset_quantity_owner: Variant
var _military_unit_state_owner: Variant
var _profile_authority: Variant
var _military_eta_owner: Variant
var _military_crosswalk: Variant
var _facility_damage_intent_owner: Variant
var _monster_damage_command_pipeline: Variant
var _private_monster_skill_owner: Variant
var _configured := false
var _submission_fingerprint_by_id: Dictionary = {}
var _submitted_result_by_id: Dictionary = {}
var _settlement_fingerprint_by_id: Dictionary = {}
var _damage_settlement_by_id: Dictionary = {}
var _intake_settlement_fingerprint_by_id: Dictionary = {}
var _intake_settlement_result_by_id: Dictionary = {}
var _intake_settlement_order: Array[String] = []
# Bounded derived tutorial observations, not Kernel/gameplay authority.
const MAX_LOCAL_CHAPTER_MILITARY_WITNESSES := 8
var _chapter_military_witnesses: Dictionary = {}
var _chapter_military_capture_diagnostics: Dictionary = {}
var _chapter_military_witness_order: Array[String] = []
var _chapter_military_witness_match_id := ""

# Experimental pure damage planning owns no parallel authority. Only the bound
# active Flow consumer can enter; the original settlement suffix stays atomic.
var _private_damage_context: Dictionary = {}
var _private_damage_port_weak: WeakRef
var _private_damage_call_active := false
var _private_damage_original_entry_once := false
var _private_damage_finishing := false
var _private_damage_result_used := false
var _private_damage_facility_result: Dictionary = {}
# Last one plan only; scalar diagnostics never export Nodes, receipts or state.
var _private_damage_plan_performance: Dictionary = {}
var _private_damage_plan_performance_sequence := 0
# Fixed cumulative elapsed-call diagnostics; never part of authority DTOs.
var _private_completion_stage_performance: Dictionary = {
	# Opt-in submit scalars only; never authority DTOs or growing event histories.
	"submit_request_validation": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_reauthorization": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_binding_fingerprint": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_catalog_profile": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_roster": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_checks": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_target_point": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_route": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_eta": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_claim_assets": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_mission": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_command": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_kernel": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"submit_store": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"begin_getmission": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"consume_damage": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"settlement_identity": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"unit_lookup": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"asset_consume": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"unit_remove": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"consequence_envelope": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"consequence_consume": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"chapter_witness": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"pending_authorize": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"pending_witness": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
}

var _v076_submit_stage_profile_enabled: bool = OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE") == "1"
var _rejection_count := 0
var _collision_count := 0


func configure_dependencies(
	kernel: Variant,
	source_authorization_port: Variant,
	card_catalog_owner: Variant,
	asset_quantity_owner: Variant,
	military_unit_state_owner: Variant,
	profile_authority: Variant,
	military_eta_owner: Variant,
	facility_damage_intent_owner: Variant,
	monster_damage_command_pipeline: Variant
) -> Dictionary:
	if _configured:
		return _reject("private_direct_action_owner_already_configured")
	if (
		kernel == null
		or source_authorization_port == null
		or card_catalog_owner == null
		or asset_quantity_owner == null
		or military_unit_state_owner == null
		or profile_authority == null
		or military_eta_owner == null
		or facility_damage_intent_owner == null
		or monster_damage_command_pipeline == null
	):
		return _reject("private_direct_action_dependency_missing")
	if not profile_authority.has_method("profile_by_id") \
			or not profile_authority.has_method("record_validation_report") \
			or not military_eta_owner.has_method("calculate_eta") \
			or not military_eta_owner.has_method("debug_snapshot"):
		return _reject("private_direct_action_military_eta_dependency_invalid")
	if not facility_damage_intent_owner.has_method(
		"consume_v076_military_facility_damage_intents"
	) or not facility_damage_intent_owner.has_method(
		"validate_v076_private_monster_skill_bundle"
	) or not facility_damage_intent_owner.has_method(
		"consume_v076_private_monster_skill_submission"
	) or not facility_damage_intent_owner.has_method(
		"consume_v076_military_consequence"
	) or not monster_damage_command_pipeline.has_method(
		"dispatch_military_monster_damage"
	):
		return _reject("private_direct_action_damage_sink_dependency_invalid")
	var eta_debug: Dictionary = military_eta_owner.debug_snapshot()
	if not bool(eta_debug.get("configured", false)) \
			or str(eta_debug.get("owner_id", "")) \
			!= "component.v076.military_physical_eta" \
			or str(eta_debug.get("speed_owner", "")) \
			!= ProfileCatalog.PROFILE_AUTHORITY_ID:
		return _reject("private_direct_action_military_eta_owner_invalid")
	var registration: Dictionary = kernel.register_domain(
		DOMAIN_ID,
		DomainReducer.initial_state(),
		DomainReducer
	)
	if not bool(registration.get("accepted", false)):
		return _reject(str(registration.get(
			"reason", "private_direct_action_domain_registration_failed"
		)))
	_kernel = kernel
	_source_authorization_port = source_authorization_port
	_card_catalog_owner = card_catalog_owner
	_asset_quantity_owner = asset_quantity_owner
	_military_unit_state_owner = military_unit_state_owner
	_profile_authority = profile_authority
	_military_eta_owner = military_eta_owner
	_military_crosswalk = MilitaryCrosswalk.new()
	_facility_damage_intent_owner = facility_damage_intent_owner
	_private_monster_skill_owner = facility_damage_intent_owner
	_monster_damage_command_pipeline = monster_damage_command_pipeline
	_configured = true
	return {
		"accepted": true,
		"reason": "",
		"owner_id": OWNER_ID,
		"domain_id": DOMAIN_ID,
	}


func configure_from_scene_paths() -> Dictionary:
	var profile_authority := ProfileCatalog.new()
	var eta_owner: Variant = get_node_or_null(military_physical_eta_owner_path)
	if eta_owner != null \
			and eta_owner.has_method("debug_snapshot") \
			and not bool(eta_owner.debug_snapshot().get("configured", false)):
		var eta_config: Dictionary = eta_owner.configure(profile_authority)
		if not bool(eta_config.get("accepted", false)):
			return _reject(str(eta_config.get(
				"reason", "private_direct_action_military_eta_configuration_failed"
			)))
	return configure_dependencies(
		get_node_or_null(deterministic_kernel_path),
		get_node_or_null(source_authorization_port_path),
		get_node_or_null(card_catalog_owner_path),
		get_node_or_null(asset_quantity_owner_path),
		get_node_or_null(military_unit_state_owner_path),
		profile_authority,
		eta_owner,
		get_node_or_null(facility_damage_intent_owner_path),
		get_node_or_null(monster_damage_command_pipeline_path)
	)


func submit_private_military_direct_action(
	authorized_bundle: Dictionary,
	request: Dictionary
) -> Dictionary:
	if not _configured:
		return _reject("private_direct_action_owner_not_configured")
	var submit_stage_started_usec: int = Time.get_ticks_usec() if _v076_submit_stage_profile_enabled else 0
	var submit_checks_started_usec: int = submit_stage_started_usec
	var request_report: Dictionary = request_validation_report(request)
	if not bool(request_report.get("valid", false)):
		return _reject(str(request_report.get(
			"reason", "private_direct_action_request_invalid"
		)))
	submit_stage_started_usec = _v076_record_submit_stage("submit_request_validation", submit_stage_started_usec)
	var revalidated: Dictionary = _source_authorization_port.validate_authorized_bundle(
		authorized_bundle
	)
	if not bool(revalidated.get("accepted", false)):
		return _reject("private_direct_action_own_hand_revalidation_failed")
	submit_stage_started_usec = _v076_record_submit_stage("submit_reauthorization", submit_stage_started_usec)
	var binding_reason: String = _authorization_binding_reason(revalidated, request)
	if not binding_reason.is_empty():
		return _reject(binding_reason)
	var submission_id: String = str(request.get("submission_id", ""))
	var request_fingerprint: String = StateCodec.fingerprint({
		"action_kind": ACTION_KIND_MILITARY,
		"authorized_bundle_fingerprint": str(revalidated.get(
			"bundle_fingerprint", ""
		)),
		"request": request.duplicate(true),
	})
	if request_fingerprint.is_empty():
		return _reject("private_direct_action_request_fingerprint_empty")
	if _submission_fingerprint_by_id.has(submission_id):
		if str(_submission_fingerprint_by_id[submission_id]) != request_fingerprint:
			_collision_count += 1
			return _reject("private_direct_action_submission_collision")
		var replay: Dictionary = (_submitted_result_by_id.get(submission_id, {}) \
			as Dictionary).duplicate(true)
		replay["duplicate"] = true
		return replay

	submit_stage_started_usec = _v076_record_submit_stage("submit_binding_fingerprint", submit_stage_started_usec)
	var catalog_card_id: String = str(request.get("catalog_card_id", ""))
	var catalog_definition: Dictionary = _card_catalog_owner.exact_definition(catalog_card_id)
	if (
		catalog_definition.is_empty()
		or str(catalog_definition.get("kind", "")) != "military_force"
	):
		return _reject("private_direct_action_catalog_definition_not_military")
	var card_rank: int = int(_card_catalog_owner.rank(catalog_card_id))
	if card_rank < 1 or card_rank > 4:
		return _reject("private_direct_action_catalog_authority_invalid")
	var authorized_card_id := str((revalidated.get(
		"instance_decision_state", {}
	) as Dictionary).get("card_id", ""))
	var crosswalk_record: Dictionary = _military_crosswalk.record_for_card_id(
		authorized_card_id
	)
	if crosswalk_record.is_empty() \
			or str(crosswalk_record.get("mapping_status", "")) != "EXACT_MAPPED" \
			or str(crosswalk_record.get("source_card_id", "")) != authorized_card_id:
		return _reject("private_direct_action_crosswalk_binding_invalid")
	var profile_id := str(crosswalk_record.get("unit_profile_id", ""))
	var profile: Dictionary = _profile_authority.profile_by_id(profile_id)
	if profile.is_empty() \
			or not bool(_profile_authority.record_validation_report(
				profile
			).get("valid", false)) \
			or int(profile.get("rank", 0)) != card_rank:
		return _reject("private_direct_action_profile_binding_invalid")
	var mission_kind := str(request.get("mission_kind", ""))
	var target_kind := "REGION" \
		if mission_kind == MISSION_ASSAULT_REGION else "MONSTER"
	if mission_kind not in (crosswalk_record.get("allowed_missions", []) as Array) \
			or target_kind not in (crosswalk_record.get(
				"allowed_target_kinds", []
			) as Array) \
			or mission_kind not in (profile.get("allowed_missions", []) as Array) \
			or target_kind not in (profile.get("allowed_target_kinds", []) as Array):
		return _reject("private_direct_action_profile_mission_binding_invalid")
	submit_stage_started_usec = _v076_record_submit_stage("submit_catalog_profile", submit_stage_started_usec)
	var actor_index: int = int((
		(revalidated.get("instance_decision_state", {}) as Dictionary).get(
			"viewer_ref", {}
		) as Dictionary
	).get("actor_index", -1))
	var military_unit_uid: int = int(request.get("military_unit_uid", 0))
	var unit_binding: Dictionary = _v076_submit_unit_roster_binding(military_unit_uid)
	var unit_index: int = int(unit_binding.get("unit_index", -1))
	var roster: Array = unit_binding.get("roster", []) as Array
	if (
		unit_index < 0
		or unit_index >= roster.size()
		or int((roster[unit_index] as Dictionary).get("owner", -1)) != actor_index
	):
		return _reject("private_direct_action_military_owner_binding_invalid")

	submit_stage_started_usec = _v076_record_submit_stage("submit_roster", submit_stage_started_usec)
	_v076_record_submit_stage("submit_checks", submit_checks_started_usec)
	var target_face_id: int = int(request.get("target_face_id", -1))
	var target_point_result: Dictionary = GeodesicMetric.canonical_target_point(target_face_id)
	if not bool(target_point_result.get("accepted", false)):
		return _reject(str(target_point_result.get(
			"reason", "private_direct_action_target_point_invalid"
		)))
	submit_stage_started_usec = _v076_record_submit_stage("submit_target_point", submit_stage_started_usec)
	var route_result: Dictionary = GeodesicMetric.build_route(
		int(request.get("source_face_id", -1)),
		target_face_id,
		target_point_result.get("target_point", {}) as Dictionary
	)
	if not bool(route_result.get("accepted", false)):
		return _reject(str(route_result.get(
			"reason", "private_direct_action_route_invalid"
		)))
	var route: Dictionary = route_result.get("route", {}) as Dictionary
	var total_distance_mu: int = int(route.get("total_distance_mu", 0))
	submit_stage_started_usec = _v076_record_submit_stage("submit_route", submit_stage_started_usec)
	var eta_result: Dictionary = _military_eta_owner.calculate_eta({
		"schema_version": 1,
		"profile_id": profile_id,
		"expected_profile_fingerprint_sha256": str(profile.get(
			"canonical_fingerprint", ""
		)),
		"route": route.duplicate(true),
		"route_sha256": str(route_result.get("route_sha256", "")),
	})
	if not bool(eta_result.get("accepted", false)):
		return _reject(str(eta_result.get(
			"reason", "private_direct_action_military_eta_rejected"
		)))
	submit_stage_started_usec = _v076_record_submit_stage("submit_eta", submit_stage_started_usec)
	var eta_ticks := int(eta_result.get("eta_ticks", -1))
	var dispatch_delay_ticks := maxi(1, eta_ticks)
	var submission_tick := int(_kernel.command_tick(DOMAIN_ID))
	var source_claimed := false
	if _military_unit_state_owner.has_method("claim_submission"):
		var source_claim := _military_unit_state_owner.call(
			"claim_submission",
			military_unit_uid,
			submission_id,
			str(request.get("card_instance_id", "")),
			request_fingerprint
		) as Dictionary
		if not bool(source_claim.get("accepted", false)):
			return _reject(str(source_claim.get(
				"reason",
				"private_direct_action_source_claim_rejected"
			)))
		source_claimed = true

	var asset_plan: Dictionary = request.get("asset_reservation_plan", {}) as Dictionary
	var asset_commit: Dictionary = _asset_quantity_owner.commit_reservation(asset_plan)
	if not bool(asset_commit.get("committed", false)) \
		or not bool(asset_commit.get("authorized", false)):
		_release_unit_submission_claim(
			military_unit_uid,
			submission_id,
			"private_direct_action_asset_reservation_rejected",
			source_claimed
		)
		return _reject(str(asset_commit.get(
			"reason",
			"private_direct_action_asset_reservation_rejected"
		)))
	var asset_reservation_id: String = str(asset_commit.get("transaction_id", ""))
	submit_stage_started_usec = _v076_record_submit_stage("submit_claim_assets", submit_stage_started_usec)
	var mission_request: Dictionary = _build_mission_request(
		request,
		str((revalidated.get("instance_decision_state", {}) as Dictionary).get(
			"instance_id", ""
		)),
		asset_reservation_id
	)
	var region_profile := profile.get("assault_region_profile", {}) as Dictionary
	var monster_profile := profile.get("assault_monster_profile", {}) as Dictionary
	var region_damage_budget := int(region_profile.get("damage_budget", 0))
	var monster_damage := int(monster_profile.get("damage", 0))
	if region_damage_budget < 1 or monster_damage < 1:
		_asset_quantity_owner.release_reservation(
			asset_reservation_id,
			"private_direct_action_profile_combat_invalid"
		)
		_release_unit_submission_claim(
			military_unit_uid,
			submission_id,
			"private_direct_action_profile_combat_invalid",
			source_claimed
		)
		return _reject("private_direct_action_profile_combat_invalid")
	var card_authority: Dictionary = MissionCore.build_card_authority(
		str((revalidated.get("instance_decision_state", {}) as Dictionary).get(
			"card_id", ""
		)),
		card_rank,
		region_damage_budget,
		monster_damage,
		str(request.get("source_effect_id", "")),
		int(asset_commit.get("revision", asset_plan.get("expected_revision", 0)))
	)
	var mission_lock: Dictionary = _build_mission_lock(
		str(request.get("mission_kind", "")),
		mission_request,
		card_authority,
		int(request.get("target_region_revision", -1)),
		request.get("public_targets", []) as Array
	)
	if not bool(MissionCore.mission_lock_validation_report(
		mission_lock
	).get("valid", false)):
		_asset_quantity_owner.release_reservation(
			asset_reservation_id,
			"private_direct_action_lock_rejected"
		)
		_release_unit_submission_claim(
			military_unit_uid,
			submission_id,
			"private_direct_action_lock_rejected",
			source_claimed
		)
		return _reject("private_direct_action_mission_lock_rejected")

	submit_stage_started_usec = _v076_record_submit_stage("submit_mission", submit_stage_started_usec)
	var action_payload: Dictionary = {
		"authorization_bundle_fingerprint": str(revalidated.get(
			"bundle_fingerprint", ""
		)),
		"authorized_envelope_fingerprint": str((revalidated.get(
			"authorized_envelope_ref", {}
		) as Dictionary).get("envelope_fingerprint", "")),
		"card_id": str((revalidated.get(
			"instance_decision_state", {}
		) as Dictionary).get("card_id", "")),
		"card_instance_id": str(request.get("card_instance_id", "")),
		"mission_kind": str(request.get("mission_kind", "")),
		"military_unit_uid": military_unit_uid,
		"catalog_card_id": catalog_card_id,
		"mission_lock": mission_lock,
		"current_public_targets": (
			request.get("public_targets", []) as Array
		).duplicate(true),
		"route": route.duplicate(true),
		"route_sha256": str(route_result.get("route_sha256", "")),
		"eta_receipt": (eta_result.get("receipt", {}) as Dictionary).duplicate(true),
		"asset_reservation_id": asset_reservation_id,
	}
	var payload: Dictionary = {
		"schema_version": DomainReducer.ROOT_PAYLOAD_SCHEMA_VERSION,
		"submission_id": submission_id,
		"action_kind": ACTION_KIND_MILITARY,
		"actor_id": str(request.get("actor_id", "")),
		"submission_tick": submission_tick,
		"dispatch_delay_ticks": dispatch_delay_ticks,
		"request_fingerprint": request_fingerprint,
		"action_payload": action_payload,
		"payload_fingerprint": "",
	}
	payload["payload_fingerprint"] = StateCodec.fingerprint(
		_payload_without_fingerprint(payload)
	)
	var command_id: String = "v076.private-direct-action.%s.intake" % submission_id
	var built: Dictionary = AuthorityCommand.build(
		command_id,
		DOMAIN_ID,
		COMMAND_TYPE,
		str(request.get("actor_id", "")),
		submission_tick + 1,
		DOMAIN_PRIORITY,
		int(request.get("producer_sequence", 0)),
		payload
	)
	if not bool(built.get("accepted", false)):
		_asset_quantity_owner.release_reservation(
			asset_reservation_id,
			"private_direct_action_command_build_rejected"
		)
		_release_unit_submission_claim(
			military_unit_uid,
			submission_id,
			"private_direct_action_command_build_rejected",
			source_claimed
		)
		return _reject(str(built.get(
			"reason", "private_direct_action_command_build_rejected"
		)))
	submit_stage_started_usec = _v076_record_submit_stage("submit_command", submit_stage_started_usec)
	var submitted: Dictionary = _kernel.submit_command(built.get("command", {}) as Dictionary)
	if not bool(submitted.get("accepted", false)):
		_asset_quantity_owner.release_reservation(
			asset_reservation_id,
			"private_direct_action_kernel_submission_rejected"
		)
		_release_unit_submission_claim(
			military_unit_uid,
			submission_id,
			"private_direct_action_kernel_submission_rejected",
			source_claimed
		)
		return _reject(str(submitted.get(
			"reason", "private_direct_action_kernel_submission_rejected"
		)))
	submit_stage_started_usec = _v076_record_submit_stage("submit_kernel", submit_stage_started_usec)
	var result: Dictionary = {
		"accepted": true,
		"reason": "",
		"duplicate": bool(submitted.get("duplicate", false)),
		"submission_id": submission_id,
		"command_id": command_id,
		"command_sha256": str(submitted.get("command_sha256", "")),
		"scheduled_tick": submission_tick + 1,
		"arrival_tick": submission_tick + dispatch_delay_ticks,
		"eta_ticks": eta_ticks,
		"dispatch_delay_ticks": dispatch_delay_ticks,
		"eta_receipt": (eta_result.get("receipt", {}) as Dictionary).duplicate(true),
		"eta_receipt_fingerprint": str(eta_result.get(
			"receipt_fingerprint", ""
		)),
		"profile_id": profile_id,
		"route_sha256": str(route_result.get("route_sha256", "")),
		"total_distance_mu": total_distance_mu,
		"asset_reservation_id": asset_reservation_id,
		"mission_kind": str(request.get("mission_kind", "")),
		"action_kind": ACTION_KIND_MILITARY,
	}
	_submission_fingerprint_by_id[submission_id] = request_fingerprint
	_submitted_result_by_id[submission_id] = result.duplicate(true)
	_v076_record_submit_stage("submit_store", submit_stage_started_usec)
	return result


func _v076_submit_unit_roster_binding(unit_uid: int) -> Dictionary:
	# One submit-local native read; no retained roster or cross-submit cache.
	var unit_index: int = -1
	var roster: Array
	var native_adapter: bool = _military_unit_state_owner is Node \
		and _military_unit_state_owner.get_script() == load("res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd")
	var native_runtime: Variant = _military_unit_state_owner.get("_runtime_owner") if native_adapter else null
	if Thread.is_main_thread() and is_instance_valid(native_runtime) and native_runtime is Node \
			and native_runtime.get_script() == load("res://scripts/v075_runtime/v075_runtime_owner.gd"):
		roster = _military_unit_state_owner.roster_snapshot(true)
		# Match the native Owner's first-UID lookup, including collisions.
		for index in range(roster.size()):
			if int((roster[index] as Dictionary).get("uid", 0)) == unit_uid:
				unit_index = index
				break
	else:
		# Generic/derived ports keep both their authority API and call order.
		unit_index = int(_military_unit_state_owner.unit_index_by_uid(unit_uid))
		roster = _military_unit_state_owner.roster_snapshot(true)
	return {"unit_index": unit_index, "roster": roster}


func submit_private_monster_skill_direct_action(
	authorized_bundle: Dictionary,
	request: Dictionary
) -> Dictionary:
	if not _configured:
		return _reject("private_direct_action_owner_not_configured")
	var request_report := monster_skill_request_validation_report(request)
	if not bool(request_report.get("valid", false)):
		return _reject(str(request_report.get(
			"reason", "private_monster_skill_request_invalid"
		)))
	var revalidated: Dictionary = _private_monster_skill_owner.call(
		"validate_v076_private_monster_skill_bundle",
		authorized_bundle
	) as Dictionary
	if not bool(revalidated.get("accepted", false)):
		return _reject(str(revalidated.get(
			"reason_code", "private_monster_skill_revalidation_failed"
		)))
	var bundle := revalidated.get("bundle", {}) as Dictionary
	if str(bundle.get("actor_id", "")) != str(request.get("actor_id", "")):
		return _reject("private_monster_skill_actor_binding_mismatch")
	var submission_id := str(request.get("submission_id", ""))
	var request_fingerprint := StateCodec.fingerprint({
		"action_kind": ACTION_KIND_MONSTER_SKILL,
		"authorization_fingerprint": str(bundle.get(
			"authorization_fingerprint", ""
		)),
		"request": request.duplicate(true),
	})
	if request_fingerprint.is_empty():
		return _reject("private_monster_skill_request_fingerprint_empty")
	if _submission_fingerprint_by_id.has(submission_id):
		if str(_submission_fingerprint_by_id[submission_id]) \
				!= request_fingerprint:
			_collision_count += 1
			return _reject("private_direct_action_submission_collision")
		var replay := (_submitted_result_by_id.get(submission_id, {}) \
			as Dictionary).duplicate(true)
		replay["duplicate"] = true
		return replay
	var submission_tick := int(_kernel.command_tick(DOMAIN_ID))
	var action_payload := {
		"authorized_bundle": bundle.duplicate(true),
		"authorization_fingerprint": str(bundle.get(
			"authorization_fingerprint", ""
		)),
	}
	var payload := {
		"schema_version": DomainReducer.ROOT_PAYLOAD_SCHEMA_VERSION,
		"submission_id": submission_id,
		"action_kind": ACTION_KIND_MONSTER_SKILL,
		"actor_id": str(request.get("actor_id", "")),
		"submission_tick": submission_tick,
		"dispatch_delay_ticks": 1,
		"request_fingerprint": request_fingerprint,
		"action_payload": action_payload,
		"payload_fingerprint": "",
	}
	payload["payload_fingerprint"] = StateCodec.fingerprint(
		_payload_without_fingerprint(payload)
	)
	var command_id := "v076.private-direct-action.%s.intake" % submission_id
	var built := AuthorityCommand.build(
		command_id,
		DOMAIN_ID,
		COMMAND_TYPE,
		str(request.get("actor_id", "")),
		submission_tick + 1,
		DOMAIN_PRIORITY,
		int(request.get("producer_sequence", 0)),
		payload
	)
	if not bool(built.get("accepted", false)):
		return _reject(str(built.get(
			"reason", "private_monster_skill_command_build_rejected"
		)))
	var submitted: Dictionary = _kernel.submit_command(
		built.get("command", {}) as Dictionary
	)
	if not bool(submitted.get("accepted", false)):
		return _reject(str(submitted.get(
			"reason", "private_monster_skill_kernel_submission_rejected"
		)))
	var result := {
		"accepted": true,
		"reason": "",
		"duplicate": bool(submitted.get("duplicate", false)),
		"submission_id": submission_id,
		"action_kind": ACTION_KIND_MONSTER_SKILL,
		"command_id": command_id,
		"command_sha256": str(submitted.get("command_sha256", "")),
		"scheduled_tick": submission_tick + 1,
	}
	_submission_fingerprint_by_id[submission_id] = request_fingerprint
	_submitted_result_by_id[submission_id] = result.duplicate(true)
	return result


func settle_ready_private_actions() -> Dictionary:
	if not _configured:
		return _reject("private_direct_action_owner_not_configured")
	var state: Dictionary = _kernel.domain_state(DOMAIN_ID)
	var ledger := state.get("submission_ledger", {}) as Dictionary
	var order := state.get("submission_order", []) as Array
	var settled_receipts: Array = []
	for submission_variant in order:
		var submission_id := str(submission_variant)
		if _intake_settlement_fingerprint_by_id.has(submission_id):
			continue
		var entry := ledger.get(submission_id, {}) as Dictionary
		if entry.is_empty():
			return _reject("private_direct_action_intake_ledger_gap")
		var action_kind := str(entry.get("action_kind", ""))
		var sink_receipt: Dictionary
		if action_kind == ACTION_KIND_MILITARY:
			sink_receipt = {
				"accepted": true,
				"reason_code": "military_dispatch_ordered",
				"receipt_scope": "owner_private",
			}
		elif action_kind == ACTION_KIND_MONSTER_SKILL:
			if str(entry.get("phase", "")) \
					!= DomainReducer.PHASE_PRIVATE_SKILL_SETTLEMENT_READY:
				return _reject("private_monster_skill_settlement_not_ready")
			var root_payload := entry.get("root_payload", {}) as Dictionary
			var action_payload := root_payload.get(
				"action_payload", {}
			) as Dictionary
			sink_receipt = _private_monster_skill_owner.call(
				"consume_v076_private_monster_skill_submission",
				submission_id,
				action_payload.get("authorized_bundle", {}) as Dictionary
			) as Dictionary
			if not bool(sink_receipt.get("accepted", false)):
				return _reject(str(sink_receipt.get(
					"reason_code", "private_monster_skill_sink_rejected"
				)))
		else:
			return _reject("private_direct_action_action_kind_invalid")
		var settlement_fingerprint := StateCodec.fingerprint({
			"submission_id": submission_id,
			"action_kind": action_kind,
			"root_authority_sequence": int(entry.get(
				"root_authority_sequence", 0
			)),
			"root_payload_fingerprint": str(entry.get(
				"root_payload_fingerprint", ""
			)),
			"sink_receipt": sink_receipt.duplicate(true),
		})
		if settlement_fingerprint.is_empty():
			return _reject("private_direct_action_intake_settlement_identity_empty")
		var settlement_result := {
			"accepted": true,
			"duplicate": false,
			"submission_id": submission_id,
			"action_kind": action_kind,
			"root_authority_sequence": int(entry.get(
				"root_authority_sequence", 0
			)),
			"settlement_fingerprint": settlement_fingerprint,
			"sink_receipt": sink_receipt.duplicate(true),
		}
		_intake_settlement_fingerprint_by_id[submission_id] = (
			settlement_fingerprint
		)
		_intake_settlement_result_by_id[submission_id] = (
			settlement_result.duplicate(true)
		)
		_intake_settlement_order.append(submission_id)
		settled_receipts.append(settlement_result)
	return {
		"accepted": true,
		"reason": "",
		"settled_count": settled_receipts.size(),
		"settlement_order": _intake_settlement_order.duplicate(),
		"receipts": settled_receipts,
	}


func settle_completed_submission(submission_id: String) -> Dictionary:
	var _completion_stage_started_usec: int = Time.get_ticks_usec()
	if not _private_damage_context.is_empty():
		if not _private_damage_original_entry_once:
			V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "begin_getmission", Time.get_ticks_usec() - _completion_stage_started_usec)
			return _reject("private_direct_action_completion_pending")
		_private_damage_original_entry_once = false
	if not _configured or not _submission_fingerprint_by_id.has(submission_id):
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "begin_getmission", Time.get_ticks_usec() - _completion_stage_started_usec)
		return _reject("private_direct_action_submission_unknown")
	var state: Dictionary = _kernel.domain_state(DOMAIN_ID)
	var ledger: Dictionary = state.get("submission_ledger", {}) as Dictionary
	if not ledger.has(submission_id):
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "begin_getmission", Time.get_ticks_usec() - _completion_stage_started_usec)
		return _reject("private_direct_action_mission_not_arrived")
	var entry: Dictionary = ledger[submission_id] as Dictionary
	if str(entry.get("action_kind", "")) != ACTION_KIND_MILITARY:
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "begin_getmission", Time.get_ticks_usec() - _completion_stage_started_usec)
		return _reject("private_direct_action_completed_settlement_not_military")
	if not _intake_settlement_fingerprint_by_id.has(submission_id):
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "begin_getmission", Time.get_ticks_usec() - _completion_stage_started_usec)
		return _reject("private_direct_action_intake_not_settled")
	if str(entry.get("phase", "")) != DomainReducer.PHASE_WITHDRAWAL_READY:
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "begin_getmission", Time.get_ticks_usec() - _completion_stage_started_usec)
		return _reject("private_direct_action_mission_withdrawal_not_ready")
	var mission_receipt: Dictionary = entry.get("mission_receipt", {}) as Dictionary
	if not bool(MissionCore.receipt_validation_report(
		mission_receipt
	).get("valid", false)):
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "begin_getmission", Time.get_ticks_usec() - _completion_stage_started_usec)
		return _reject("private_direct_action_mission_receipt_invalid")
	var damage_input_fingerprint := StateCodec.fingerprint({
		"submission_id": submission_id,
		"mission_receipt_fingerprint": str(mission_receipt.get(
			"receipt_fingerprint", ""
		)),
		"facility_damage_intents": (
			mission_receipt.get("facility_damage_intents", []) as Array
		).duplicate(true),
		"monster_damage_intents": (
			mission_receipt.get("monster_damage_intents", []) as Array
		).duplicate(true),
	})
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "begin_getmission", Time.get_ticks_usec() - _completion_stage_started_usec)
	_completion_stage_started_usec = Time.get_ticks_usec()
	var damage_settlement: Dictionary
	if _damage_settlement_by_id.has(submission_id):
		damage_settlement = (
			_damage_settlement_by_id.get(submission_id, {}) as Dictionary
		).duplicate(true)
		if str(damage_settlement.get("input_fingerprint", "")) \
				!= damage_input_fingerprint:
			_collision_count += 1
			V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "consume_damage", Time.get_ticks_usec() - _completion_stage_started_usec)
			return _reject("private_direct_action_damage_settlement_collision")
	else:
		damage_settlement = _consume_mission_damage_intents(
			entry,
			mission_receipt,
			damage_input_fingerprint
		)
		if not bool(damage_settlement.get("accepted", false)):
			V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "consume_damage", Time.get_ticks_usec() - _completion_stage_started_usec)
			return _reject(str(damage_settlement.get(
				"reason",
				"private_direct_action_damage_settlement_rejected"
			)))
		_damage_settlement_by_id[submission_id] = damage_settlement.duplicate(true)
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "consume_damage", Time.get_ticks_usec() - _completion_stage_started_usec)
	_completion_stage_started_usec = Time.get_ticks_usec()
	var settlement_fingerprint: String = StateCodec.fingerprint({
		"submission_id": submission_id,
		"receipt_fingerprint": str(mission_receipt.get(
			"receipt_fingerprint", ""
		)),
		"withdrawal_transition_fingerprint": str(entry.get(
			"last_transition_fingerprint", ""
		)),
		"damage_settlement_fingerprint": str(damage_settlement.get(
			"settlement_fingerprint", ""
		)),
	})
	if _settlement_fingerprint_by_id.has(submission_id):
		if str(_settlement_fingerprint_by_id[submission_id]) \
				!= settlement_fingerprint:
			_collision_count += 1
			V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "settlement_identity", Time.get_ticks_usec() - _completion_stage_started_usec)
			return _reject("private_direct_action_settlement_collision")
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "settlement_identity", Time.get_ticks_usec() - _completion_stage_started_usec)
		return {
			"accepted": true,
			"reason": "",
			"duplicate": true,
			"submission_id": submission_id,
			"withdrawn": true,
			"receipt_fingerprint": str(mission_receipt.get(
				"receipt_fingerprint", ""
			)),
			"damage_settlement": damage_settlement.duplicate(true),
		}
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "settlement_identity", Time.get_ticks_usec() - _completion_stage_started_usec)
	_completion_stage_started_usec = Time.get_ticks_usec()
	var suffix_stage_started_usec: int = Time.get_ticks_usec() if _private_damage_finishing else 0
	var unit_index: int = -1
	var claim_scoped_supported: bool = false
	var claim_scoped_available: bool = false
	var claimed_unit_uid: int = int(entry.get("military_unit_uid", 0))
	if OS.get_environment("V076_MILITARY_CLAIM_SCOPED_WITHDRAWAL") == "1" \
		and Thread.is_main_thread() \
		and get_script() == load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") \
		and _military_unit_state_owner is Node \
		and (_military_unit_state_owner as Node).get_script() == load("res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd") \
		and _military_unit_state_owner.has_method("claimed_withdrawal_card_available_v1") \
		and _military_unit_state_owner.has_method("remove_claimed_withdrawal_card_v1"):
		var scoped_available_variant: Variant = _military_unit_state_owner.call(
			"claimed_withdrawal_card_available_v1", claimed_unit_uid, submission_id
		)
		if scoped_available_variant is Dictionary:
			var scoped_available: Dictionary = scoped_available_variant as Dictionary
			if scoped_available.size() == 2 \
				and typeof(scoped_available.get("supported")) == TYPE_BOOL \
				and typeof(scoped_available.get("available")) == TYPE_BOOL:
				claim_scoped_supported = bool(scoped_available.get("supported"))
				claim_scoped_available = bool(scoped_available.get("available"))
	if not claim_scoped_supported:
		unit_index = int(_military_unit_state_owner.unit_index_by_uid(claimed_unit_uid))
	if _private_damage_finishing:
		_private_damage_plan_performance["suffix_unit_lookup_usec"] = Time.get_ticks_usec() - suffix_stage_started_usec
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "unit_lookup", Time.get_ticks_usec() - _completion_stage_started_usec)
	if (claim_scoped_supported and not claim_scoped_available) \
		or (not claim_scoped_supported and unit_index < 0):
		return _reject("private_direct_action_military_unit_missing_at_withdrawal")
	if _private_damage_finishing:
		suffix_stage_started_usec = Time.get_ticks_usec()
	_completion_stage_started_usec = Time.get_ticks_usec()
	var asset_receipt: Dictionary = _asset_quantity_owner.consume_reservation(
		str(entry.get("asset_reservation_id", "")),
		{
			"resolved": true,
			"mission_outcome": str(mission_receipt.get("outcome", "")),
			"mission_receipt_fingerprint": str(mission_receipt.get(
				"receipt_fingerprint", ""
			)),
		}
	)
	if _private_damage_finishing:
		_private_damage_plan_performance["suffix_asset_consume_usec"] = Time.get_ticks_usec() - suffix_stage_started_usec
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "asset_consume", Time.get_ticks_usec() - _completion_stage_started_usec)
	if str(asset_receipt.get("outcome", "")) != "consumed":
		return _reject(str(asset_receipt.get(
			"reason",
			"private_direct_action_asset_settlement_rejected"
		)))
	if _private_damage_finishing:
		suffix_stage_started_usec = Time.get_ticks_usec()
	_completion_stage_started_usec = Time.get_ticks_usec()
	var withdrawal_removed: bool = false
	if claim_scoped_supported:
		var scoped_remove_variant: Variant = _military_unit_state_owner.call(
			"remove_claimed_withdrawal_card_v1", claimed_unit_uid, submission_id,
			"完成一次军事任务后撤离。"
		)
		var remove_still_supported: bool = false
		if scoped_remove_variant is Dictionary:
			var scoped_remove: Dictionary = scoped_remove_variant as Dictionary
			if scoped_remove.size() == 2 \
				and typeof(scoped_remove.get("supported")) == TYPE_BOOL \
				and typeof(scoped_remove.get("removed")) == TYPE_BOOL:
				remove_still_supported = bool(scoped_remove.get("supported"))
				withdrawal_removed = bool(scoped_remove.get("removed"))
		if not remove_still_supported:
			# Fresh original index: never reuse an old index after eligibility changed.
			unit_index = int(_military_unit_state_owner.unit_index_by_uid(claimed_unit_uid))
			withdrawal_removed = unit_index >= 0 and _military_unit_state_owner.remove_unit(
				unit_index, "完成一次军事任务后撤离。"
			)
	else:
		withdrawal_removed = _military_unit_state_owner.remove_unit(
			unit_index, "完成一次军事任务后撤离。"
		)
	if not withdrawal_removed:
		if _private_damage_finishing:
			_private_damage_plan_performance["suffix_unit_remove_usec"] = Time.get_ticks_usec() - suffix_stage_started_usec
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "unit_remove", Time.get_ticks_usec() - _completion_stage_started_usec)
		return _reject("private_direct_action_military_withdrawal_rejected")
	if _private_damage_finishing:
		_private_damage_plan_performance["suffix_unit_remove_usec"] = Time.get_ticks_usec() - suffix_stage_started_usec
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "unit_remove", Time.get_ticks_usec() - _completion_stage_started_usec)
	_completion_stage_started_usec = Time.get_ticks_usec()
	var consequence_envelope := _military_consequence_envelope(
		entry,
		mission_receipt
	)
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "consequence_envelope", Time.get_ticks_usec() - _completion_stage_started_usec)
	if consequence_envelope.is_empty():
		return _reject("private_direct_action_consequence_envelope_invalid")
	if _private_damage_finishing:
		suffix_stage_started_usec = Time.get_ticks_usec()
	_completion_stage_started_usec = Time.get_ticks_usec()
	var consequence_result: Dictionary
	if _private_damage_finishing \
			and OS.get_environment("V076_MILITARY_PROJECTION_CONTINUATION") == "1" \
			and _facility_damage_intent_owner is Node \
			and _facility_damage_intent_owner.get_script() == load("res://scripts/v075_runtime/v075_runtime_owner.gd") \
			and _facility_damage_intent_owner.has_method("consume_v076_military_consequence_projection_pending") \
			and _facility_damage_intent_owner.has_method("resume_v076_military_consequence_projection_pending"):
		consequence_result = _facility_damage_intent_owner.call(
			"consume_v076_military_consequence_projection_pending",
			consequence_envelope, _private_damage_port_weak.get_ref(),
			_private_damage_context["flow_lease"], self
		) as Dictionary
	else:
		consequence_result = _facility_damage_intent_owner.call(
			"consume_v076_military_consequence", consequence_envelope
		) as Dictionary
	if _private_damage_finishing:
		_private_damage_plan_performance["suffix_consequence_consume_usec"] = Time.get_ticks_usec() - suffix_stage_started_usec
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "consequence_consume", Time.get_ticks_usec() - _completion_stage_started_usec)
	if not bool(consequence_result.get("accepted", false)):
		return _reject(str(consequence_result.get(
			"reason_code",
			"private_direct_action_consequence_consumer_rejected"
		)))
	if bool(consequence_result.get("pending", false)):
		# Only this internally authorized pending suffix can reach this branch.
		# Retain the exact original settlement inputs; never restart damage,
		# reservation consumption or military card removal on projection resume.
		if not _private_damage_finishing or _private_damage_context.is_empty():
			return _reject("private_direct_action_projection_pending_without_commit")
		_private_damage_context["projection_suffix"] = {
			"entry": entry.duplicate(true), "mission_receipt": mission_receipt.duplicate(true),
			"asset_receipt": asset_receipt.duplicate(true),
			"damage_settlement": damage_settlement.duplicate(true),
			"settlement_fingerprint": settlement_fingerprint,
		}
		return {"accepted": true, "pending": true, "submission_id": submission_id}
	return _complete_v076_military_projection_suffix(
		submission_id, entry, mission_receipt, asset_receipt, damage_settlement,
		settlement_fingerprint, consequence_result
	)


func _complete_v076_military_projection_suffix(
	submission_id: String, entry: Dictionary, mission_receipt: Dictionary,
	asset_receipt: Dictionary, damage_settlement: Dictionary,
	settlement_fingerprint: String, consequence_result: Dictionary
) -> Dictionary:
	var suffix_stage_started_usec: int = 0
	var _completion_stage_started_usec: int = 0
	_settlement_fingerprint_by_id[submission_id] = settlement_fingerprint
	# Native mutation order above is untouched. Observe only after actual
	# damage, consumed assets, successful removal and consequence acceptance.
	if _private_damage_finishing:
		suffix_stage_started_usec = Time.get_ticks_usec()
	_completion_stage_started_usec = Time.get_ticks_usec()
	_capture_completed_local_chapter_military_witness(
		entry, asset_receipt, damage_settlement, settlement_fingerprint
	)
	if _private_damage_finishing:
		_private_damage_plan_performance["suffix_chapter_witness_usec"] = Time.get_ticks_usec() - suffix_stage_started_usec
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "chapter_witness", Time.get_ticks_usec() - _completion_stage_started_usec)
	return {
		"accepted": true,
		"reason": "",
		"duplicate": false,
		"submission_id": submission_id,
		"withdrawn": true,
		"receipt_fingerprint": str(mission_receipt.get(
			"receipt_fingerprint", ""
		)),
		"asset_outcome": str(asset_receipt.get("outcome", "")),
		"consequence_presented": not bool(consequence_result.get(
			"duplicate", false
		)),
		"damage_settlement": damage_settlement.duplicate(true),
	}



func settle_completed_submission_pending(
	submission_id: String, flow_port: Object, flow_lease: Dictionary, pending_nonce: int
) -> Dictionary:
	var _completion_authorize_started_usec: int = Time.get_ticks_usec()
	if not _private_damage_authorized(flow_port, flow_lease, pending_nonce):
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "pending_authorize", Time.get_ticks_usec() - _completion_authorize_started_usec)
		return _reject("private_direct_action_pending_consumer_invalid")
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "pending_authorize", Time.get_ticks_usec() - _completion_authorize_started_usec)
	if _private_damage_call_active:
		return _reject("private_direct_action_pending_nested")
	_private_damage_call_active = true
	var result := _step_completed_submission_pending(submission_id, flow_port, flow_lease)
	_private_damage_call_active = false
	return result


func _private_damage_authorized(flow_port: Object, lease: Dictionary, pending_nonce: int) -> bool:
	if not Thread.is_main_thread() or not _configured or not is_instance_valid(flow_port) \
			or flow_port != get_parent() or not is_instance_valid(_kernel) \
			or not bool(flow_port.get("_v076_private_damage_pending_enabled")) \
			or not bool(flow_port.get("_v076_map_worker_candidate_enabled")) \
			or not bool(flow_port.get("_v076_private_tick_active")) \
			or str(flow_port.get("_v076_private_phase_cursor")) != "withdrawal" \
			or flow_port.get("_v076_kernel") != _kernel \
			or flow_port.get("_runtime_owner") != _facility_damage_intent_owner:
		return false
	var consumer := Callable(flow_port, "_on_v076_tick_committed")
	var current: Dictionary = _kernel.call("pending_tick_consumer_snapshot", consumer) as Dictionary
	if not bool(current.get("accepted", false)) or not str(current.get("reason", "")).is_empty() \
			or not bool(_kernel.get("_tick_consumer_active")) \
			or not bool(_kernel.get("_tick_consumer_pending_mode")) \
			or not bool(_kernel.get("_tick_consumer_ack_required")) \
			or bool(_kernel.get("_tick_consumer_acknowledged")) \
			or bool(current.get("consumer_pending", false)) \
			or int(current.get("current_tick", -1)) != int(lease.get("kernel_tick", -2)) \
			or int(current.get("current_tick", -1)) != int(flow_port.get("_v076_ai_pending_tick")) \
			or int(current.get("pending_nonce", -1)) != pending_nonce \
			or int(flow_port.get("_v076_ai_pending_nonce")) != pending_nonce:
		return false
	return int(lease.get("flow_instance_id", -1)) == flow_port.get_instance_id() \
		and int(lease.get("session_sequence", -1)) == int(flow_port.get("_session_sequence")) \
		and int(lease.get("kernel_instance_id", -1)) == _kernel.get_instance_id() \
		and str(lease.get("match_id", "")) == str(_facility_damage_intent_owner.get("_match_id")) \
		and int(lease.get("batch_number", -1)) == int(_facility_damage_intent_owner.get("_batch_number")) \
		and int(lease.get("owner_clock_msec", -1)) == int(_facility_damage_intent_owner.get("_clock_msec"))


func _pending_completion_witness(submission_id: String) -> Dictionary:
	if not _configured or not _submission_fingerprint_by_id.has(submission_id):
		return _reject("private_direct_action_submission_unknown")
	var state: Dictionary = _kernel.domain_state(DOMAIN_ID)
	var ledger: Dictionary = state.get("submission_ledger", {}) as Dictionary
	if not ledger.has(submission_id):
		return _reject("private_direct_action_mission_not_arrived")
	var entry: Dictionary = ledger[submission_id] as Dictionary
	if str(entry.get("action_kind", "")) != ACTION_KIND_MILITARY:
		return _reject("private_direct_action_completed_settlement_not_military")
	if not _intake_settlement_fingerprint_by_id.has(submission_id):
		return _reject("private_direct_action_intake_not_settled")
	if str(entry.get("phase", "")) != DomainReducer.PHASE_WITHDRAWAL_READY:
		return _reject("private_direct_action_mission_withdrawal_not_ready")
	var mission_receipt: Dictionary = entry.get("mission_receipt", {}) as Dictionary
	if not bool(MissionCore.receipt_validation_report(mission_receipt).get("valid", false)):
		return _reject("private_direct_action_mission_receipt_invalid")
	var facility_intents: Array = (mission_receipt.get("facility_damage_intents", []) as Array).duplicate(true)
	var monster_intents: Array = (mission_receipt.get("monster_damage_intents", []) as Array).duplicate(true)
	var input_fingerprint := StateCodec.fingerprint({
		"submission_id": submission_id,
		"mission_receipt_fingerprint": str(mission_receipt.get("receipt_fingerprint", "")),
		"facility_damage_intents": facility_intents.duplicate(true),
		"monster_damage_intents": monster_intents.duplicate(true),
	})
	return {"accepted": true, "submission_id": submission_id,
		"entry_fingerprint": StateCodec.fingerprint(entry),
		"mission_receipt_fingerprint": str(mission_receipt.get("receipt_fingerprint", "")),
		"input_fingerprint": input_fingerprint, "facility_intents": facility_intents,
		"facility_intents_fingerprint": StateCodec.fingerprint(facility_intents),
		"synchronous_required": facility_intents.is_empty() or not monster_intents.is_empty()
			or _damage_settlement_by_id.has(submission_id) or _settlement_fingerprint_by_id.has(submission_id)}


func _step_completed_submission_pending(
	submission_id: String, flow_port: Object, flow_lease: Dictionary
) -> Dictionary:
	if str(flow_lease.get("submission_id", "")) != submission_id:
		return _reject("private_direct_action_pending_submission_lease_invalid")
	if _private_damage_context.has("projection_suffix"):
		if _private_damage_port_weak == null or _private_damage_port_weak.get_ref() != flow_port \
				or str(_private_damage_context.get("submission_id", "")) != submission_id \
				or _private_damage_context.get("flow_lease") != flow_lease:
			return _reject("private_direct_action_projection_suffix_lease_changed")
		var projection_started_usec := Time.get_ticks_usec()
		var consequence_result: Dictionary = _facility_damage_intent_owner.call(
			"resume_v076_military_consequence_projection_pending",
			flow_port, flow_lease, self
		) as Dictionary
		V076PrivateDirectActionInputOwnerV1._record_completion_stage(
			_private_completion_stage_performance, "consequence_consume",
			Time.get_ticks_usec() - projection_started_usec
		)
		if not bool(consequence_result.get("accepted", false)):
			# Keep the partially committed state and cursor for fail-closed shutdown.
			# No synchronous fallback/re-entry is legal after native effects commit.
			return _reject(str(consequence_result.get("reason_code", "private_direct_action_projection_suffix_failed")))
		if bool(consequence_result.get("pending", false)):
			return {"accepted": true, "pending": true, "submission_id": submission_id}
		var suffix: Dictionary = _private_damage_context["projection_suffix"]
		var result := _complete_v076_military_projection_suffix(
			submission_id, suffix["entry"], suffix["mission_receipt"],
			suffix["asset_receipt"], suffix["damage_settlement"],
			suffix["settlement_fingerprint"], consequence_result
		)
		_clear_private_damage_context()
		return result
	if _private_damage_context.has("ready_suffix"):
		return _resume_v076_military_ready_suffix(submission_id, flow_port, flow_lease)

	var witness_started_usec := Time.get_ticks_usec()
	var witness := _pending_completion_witness(submission_id)
	var witness_elapsed_usec := Time.get_ticks_usec() - witness_started_usec
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "pending_witness", witness_elapsed_usec)
	if not _private_damage_context.is_empty() and not _private_damage_plan_performance.is_empty():
		_private_damage_plan_performance["witness_total_usec"] = int(_private_damage_plan_performance["witness_total_usec"]) + witness_elapsed_usec
		_private_damage_plan_performance["witness_max_usec"] = maxi(int(_private_damage_plan_performance["witness_max_usec"]), witness_elapsed_usec)
	if not bool(witness.get("accepted", false)):
		return witness
	if _private_damage_context.is_empty():
		if bool(witness.get("synchronous_required", false)) \
				or not _facility_damage_intent_owner.has_method("begin_v076_military_facility_damage_plan") \
				or not _facility_damage_intent_owner.has_method("poll_v076_military_facility_damage_plan"):
			return settle_completed_submission(submission_id)
		var plan_lease := flow_lease.duplicate(true)
		plan_lease["mission_receipt_fingerprint"] = str(witness["mission_receipt_fingerprint"])
		plan_lease["damage_input_fingerprint"] = str(witness["input_fingerprint"])
		var begin_started_usec := Time.get_ticks_usec()
		var started: Dictionary = _facility_damage_intent_owner.call(
			"begin_v076_military_facility_damage_plan", witness["facility_intents"], plan_lease
		) as Dictionary
		_private_damage_plan_performance_sequence += 1
		_private_damage_plan_performance = {
			"schema": "V076PrivateDamagePlanPerformanceV1", "has_sample": 1,
			"plan_sequence": _private_damage_plan_performance_sequence,
			"begin_accepted": int(bool(started.get("accepted", false))),
			"begin_fallback_required": int(bool(started.get("fallback_required", false))),
			"context_capture_usec": int(started.get("context_capture_usec", 0)),
			"input_freeze_usec": int(started.get("input_freeze_usec", 0)),
			"worker_admission_usec": int(started.get("worker_admission_usec", 0)),
			"admission_total_usec": int(started.get("admission_total_usec", 0)),
			"begin_call_elapsed_usec": Time.get_ticks_usec() - begin_started_usec,
			"input_bytes": int(started.get("input_bytes", 0)),
			"witness_total_usec": witness_elapsed_usec, "witness_max_usec": witness_elapsed_usec,
			"poll_count": 0, "pending_poll_count": 0, "final_poll_observed": 0,
			"final_poll_accepted": 0, "final_poll_fallback_required": 0,
			"worker_usec": 0, "freshness_check_usec": 0, "join_and_proof_usec": 0,
			"main_apply_usec": 0, "poll_total_usec": 0, "final_poll_call_elapsed_usec": 0,
			"poll_call_total_usec": 0, "poll_call_max_usec": 0,
			"original_settle_suffix_usec": 0, "original_settle_suffix_accepted": 0,
			"suffix_unit_lookup_usec": 0, "suffix_asset_consume_usec": 0,
			"suffix_unit_remove_usec": 0, "suffix_consequence_consume_usec": 0,
			"suffix_chapter_witness_usec": 0, "ready_main_total_usec": 0,
			"ready_suffix_hold_count": 0, "ready_suffix_resume_count": 0,
			"ready_suffix_hold_frame": -1, "ready_suffix_resume_frame": -1,
			"ready_suffix_same_frame_count": 0, "ready_poll_main_usec": 0,
		}
		if bool(started.get("fallback_required", false)):
			return settle_completed_submission(submission_id)
		if not bool(started.get("accepted", false)) or not bool(started.get("pending", false)) \
				or str(started.get("plan_token", "")).is_empty():
			return _reject(str(started.get("reason_code", "private_direct_action_damage_plan_begin_failed")))
		_private_damage_context = {"submission_id": submission_id,
			"flow_lease": flow_lease.duplicate(true), "plan_lease": plan_lease,
			"plan_token": str(started["plan_token"]), "entry_fingerprint": str(witness["entry_fingerprint"]),
			"input_fingerprint": str(witness["input_fingerprint"]),
			"facility_intents_fingerprint": str(witness["facility_intents_fingerprint"])}
		_private_damage_port_weak = weakref(flow_port)
		return {"accepted": true, "pending": true, "submission_id": submission_id}
	if _private_damage_port_weak == null or _private_damage_port_weak.get_ref() != flow_port \
			or str(_private_damage_context.get("submission_id", "")) != submission_id \
			or (_private_damage_context.get("flow_lease", {}) as Dictionary) != flow_lease \
			or str(_private_damage_context.get("entry_fingerprint", "")) != str(witness["entry_fingerprint"]) \
			or str(_private_damage_context.get("input_fingerprint", "")) != str(witness["input_fingerprint"]):
		return _reject("private_direct_action_damage_plan_stale")
	var poll_started_usec := Time.get_ticks_usec()
	var polled: Dictionary = _facility_damage_intent_owner.call(
		"poll_v076_military_facility_damage_plan", str(_private_damage_context["plan_token"]),
		_private_damage_context["plan_lease"]
	) as Dictionary
	var poll_elapsed_usec := Time.get_ticks_usec() - poll_started_usec
	_private_damage_plan_performance["poll_count"] = int(_private_damage_plan_performance["poll_count"]) + 1
	_private_damage_plan_performance["poll_call_total_usec"] = int(_private_damage_plan_performance["poll_call_total_usec"]) + poll_elapsed_usec
	_private_damage_plan_performance["poll_call_max_usec"] = maxi(int(_private_damage_plan_performance["poll_call_max_usec"]), poll_elapsed_usec)
	if bool(polled.get("pending", false)):
		_private_damage_plan_performance["pending_poll_count"] = int(_private_damage_plan_performance["pending_poll_count"]) + 1
	else:
		_private_damage_plan_performance["final_poll_observed"] = 1
		_private_damage_plan_performance["final_poll_accepted"] = int(bool(polled.get("accepted", false)))
		_private_damage_plan_performance["final_poll_fallback_required"] = int(bool(polled.get("fallback_required", false)))
		_private_damage_plan_performance["worker_usec"] = int(polled.get("worker_usec", 0))
		_private_damage_plan_performance["freshness_check_usec"] = int(polled.get("freshness_check_usec", 0))
		_private_damage_plan_performance["join_and_proof_usec"] = int(polled.get("join_and_proof_usec", 0))
		_private_damage_plan_performance["main_apply_usec"] = int(polled.get("main_apply_usec", 0))
		_private_damage_plan_performance["poll_total_usec"] = int(polled.get("poll_total_usec", 0))
		_private_damage_plan_performance["final_poll_call_elapsed_usec"] = poll_elapsed_usec
	if bool(polled.get("fallback_required", false)):
		_clear_private_damage_context()
		return settle_completed_submission(submission_id)
	if not bool(polled.get("accepted", false)):
		var rejected_result: Dictionary = polled.get("result", {}) as Dictionary
		return _reject(str(polled.get("reason_code", rejected_result.get("reason_code", "private_direct_action_damage_plan_rejected"))))
	if bool(polled.get("pending", false)):
		return {"accepted": true, "pending": true, "submission_id": submission_id}
	var ready: Dictionary = polled.get("result", {}) as Dictionary
	if not bool(ready.get("accepted", false)):
		return _reject("private_direct_action_damage_plan_result_invalid")
	_private_damage_facility_result = ready.duplicate(true)
	_private_damage_result_used = false
	if _v076_military_ready_suffix_native_route(flow_port, flow_lease):
		# This result is output of the joined/applied native plan, not a caller DTO.
		# Keep the SAME Kernel withdrawal lease; no fee, withdrawal or ACK yet.
		var ready_bytes := var_to_bytes(_private_damage_facility_result)
		_private_damage_context["ready_suffix"] = {
			"phase": "held", "native_effects_committed": true,
			"admitted_frame": Engine.get_process_frames(),
			"owner_generation": int(_facility_damage_intent_owner.get("_v075_snapshot_generation")),
			"projection_session": str(_facility_damage_intent_owner.get("_v076_projection_session")),
			"owner_instance_id": _facility_damage_intent_owner.get_instance_id(),
			"owner_script_id": _facility_damage_intent_owner.get_script().get_instance_id(),
			"flow_script_id": flow_port.get_script().get_instance_id(),
			"input_script_id": get_script().get_instance_id(),
			"plan_token": str(_private_damage_context["plan_token"]),
			"plan_lease_bytes": var_to_bytes(_private_damage_context["plan_lease"]),
			"entry_fingerprint": str(witness["entry_fingerprint"]),
			"mission_receipt_fingerprint": str(witness["mission_receipt_fingerprint"]),
			"input_fingerprint": str(witness["input_fingerprint"]),
			"facility_intents_fingerprint": str(witness["facility_intents_fingerprint"]),
			"ready_bytes": ready_bytes, "ready_fingerprint": _v076_military_ready_byte_fingerprint(ready_bytes),
		}
		_private_damage_plan_performance["ready_suffix_hold_count"] = 1
		_private_damage_plan_performance["ready_suffix_hold_frame"] = Engine.get_process_frames()
		var ready_main_prefix_usec := Time.get_ticks_usec() - poll_started_usec
		var ready_suffix: Dictionary = _private_damage_context["ready_suffix"] as Dictionary
		ready_suffix["ready_main_prefix_usec"] = ready_main_prefix_usec
		_private_damage_plan_performance["ready_poll_main_usec"] = ready_main_prefix_usec
		_private_damage_plan_performance["ready_main_total_usec"] = ready_main_prefix_usec
		return {"accepted": true, "pending": true, "submission_id": submission_id}
	return _finish_v076_military_ready_original_suffix(submission_id, poll_started_usec)


func _v076_military_ready_suffix_native_route(flow_port: Object, flow_lease: Dictionary) -> bool:
	if not Thread.is_main_thread() or OS.get_environment("V076_MILITARY_PROJECTION_CONTINUATION") != "1" \
			or not _private_damage_call_active or _private_damage_finishing \
			or _private_damage_result_used or _private_damage_original_entry_once \
			or not is_instance_valid(flow_port) \
			or flow_port != get_parent() or not (_facility_damage_intent_owner is Node) \
			or not is_instance_valid(_facility_damage_intent_owner) \
			or get_script() != load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") \
			or flow_port.get_script() != load("res://scripts/v075_runtime/v075_application_flow.gd") \
			or _facility_damage_intent_owner.get_script() != load("res://scripts/v075_runtime/v075_runtime_owner.gd") \
			or flow_port.get("_v076_private_direct_action_owner") != self \
			or flow_port.get("_runtime_owner") != _facility_damage_intent_owner \
			or _facility_damage_intent_owner.get_parent() != flow_port \
			or _facility_damage_intent_owner.get("_v076_projection_port") != flow_port \
			or not bool(_facility_damage_intent_owner.get("_v076_projection_scope")) \
			or str(_facility_damage_intent_owner.get("_v076_projection_session")).is_empty() \
			or not bool(flow_port.get("_v076_projection_capture_active")) \
			or flow_port.get("_v076_private_submission_lease") != flow_lease:
		return false
	return _private_damage_authorized(flow_port, flow_lease, int(flow_port.get("_v076_ai_pending_nonce")))


func v076_military_ready_suffix_pending_v1() -> bool:
	# Owned transport state only. Do not query/alter Kernel authorization here:
	# between renders its existing consumer is pending, and pacing must stay held.
	if not Thread.is_main_thread() or not _private_damage_context.has("ready_suffix") \
			or _private_damage_port_weak == null or _private_damage_port_weak.get_ref() != get_parent():
		return false
	if not (_private_damage_context["ready_suffix"] is Dictionary):
		return false
	var held: Dictionary = _private_damage_context["ready_suffix"] as Dictionary
	return held.get("phase") in ["held", "entering_suffix"] \
		and held.get("native_effects_committed") == true \
		and not str(_private_damage_context.get("submission_id", "")).is_empty() \
		and bool(_private_damage_facility_result.get("accepted", false))


func _resume_v076_military_ready_suffix(
	submission_id: String, flow_port: Object, flow_lease: Dictionary
) -> Dictionary:
	var ready_resume_started_usec := Time.get_ticks_usec()
	if not _v076_military_ready_suffix_native_route(flow_port, flow_lease) \
			or _private_damage_port_weak == null or _private_damage_port_weak.get_ref() != flow_port \
			or str(_private_damage_context.get("submission_id", "")) != submission_id \
			or _private_damage_context.get("flow_lease") != flow_lease \
			or not (_private_damage_context.get("ready_suffix") is Dictionary):
		return _reject("private_direct_action_ready_suffix_lease_changed")
	var held: Dictionary = _private_damage_context["ready_suffix"] as Dictionary
	if held.get("phase") != "held" or held.get("native_effects_committed") != true \
			or held.get("owner_instance_id") != _facility_damage_intent_owner.get_instance_id() \
			or held.get("owner_script_id") != _facility_damage_intent_owner.get_script().get_instance_id() \
			or held.get("flow_script_id") != flow_port.get_script().get_instance_id() \
			or held.get("input_script_id") != get_script().get_instance_id() \
			or held.get("plan_token") != _private_damage_context.get("plan_token") \
			or held.get("plan_lease_bytes") != var_to_bytes(_private_damage_context.get("plan_lease")) \
			or held.get("owner_generation") != _facility_damage_intent_owner.get("_v075_snapshot_generation") \
			or held.get("projection_session") != _facility_damage_intent_owner.get("_v076_projection_session"):
		return _reject("private_direct_action_ready_suffix_generation_changed")
	if Engine.get_process_frames() <= int(held.get("admitted_frame", -1)):
		_private_damage_plan_performance["ready_suffix_same_frame_count"] = int(_private_damage_plan_performance["ready_suffix_same_frame_count"]) + 1
		return {"accepted": true, "pending": true, "submission_id": submission_id}
	var ready_bytes := var_to_bytes(_private_damage_facility_result)
	if not bool(_private_damage_facility_result.get("accepted", false)) \
			or ready_bytes != held.get("ready_bytes") \
			or _v076_military_ready_byte_fingerprint(ready_bytes) != held.get("ready_fingerprint") \
			or str(held.get("ready_fingerprint", "")).length() != 64:
		return _reject("private_direct_action_ready_suffix_result_changed")
	var witness_started_usec := Time.get_ticks_usec()
	var witness := _pending_completion_witness(submission_id)
	var witness_elapsed_usec := Time.get_ticks_usec() - witness_started_usec
	V076PrivateDirectActionInputOwnerV1._record_completion_stage(_private_completion_stage_performance, "pending_witness", witness_elapsed_usec)
	_private_damage_plan_performance["witness_total_usec"] = int(_private_damage_plan_performance["witness_total_usec"]) + witness_elapsed_usec
	_private_damage_plan_performance["witness_max_usec"] = maxi(int(_private_damage_plan_performance["witness_max_usec"]), witness_elapsed_usec)
	if not bool(witness.get("accepted", false)) or bool(witness.get("synchronous_required", false)) \
			or held.get("entry_fingerprint") != witness.get("entry_fingerprint") \
			or held.get("mission_receipt_fingerprint") != witness.get("mission_receipt_fingerprint") \
			or held.get("input_fingerprint") != witness.get("input_fingerprint") \
			or held.get("facility_intents_fingerprint") != witness.get("facility_intents_fingerprint") \
			or _private_damage_context.get("entry_fingerprint") != witness.get("entry_fingerprint") \
			or _private_damage_context.get("input_fingerprint") != witness.get("input_fingerprint") \
			or _private_damage_context.get("facility_intents_fingerprint") != witness.get("facility_intents_fingerprint"):
		return _reject("private_direct_action_ready_suffix_witness_changed")
	# This branch never polls/joins/applies the plan a second time. Mark entering
	# before granting the original one-shot entry; pacing remains held until clear.
	held["phase"] = "entering_suffix"
	_private_damage_plan_performance["ready_suffix_resume_count"] = 1
	_private_damage_plan_performance["ready_suffix_resume_frame"] = Engine.get_process_frames()
	return _finish_v076_military_ready_original_suffix(
		submission_id, ready_resume_started_usec, int(held["ready_main_prefix_usec"])
	)


func _finish_v076_military_ready_original_suffix(
	submission_id: String, ready_main_started_usec: int, ready_main_prefix_usec: int = 0
) -> Dictionary:
	# This method is callable in Godot even though private by convention. Never
	# grant one-shot entry without the ORIGINAL current Kernel nonce authority.
	if not Thread.is_main_thread() or not _private_damage_call_active \
			or _private_damage_port_weak == null \
			or not is_instance_valid(_facility_damage_intent_owner) \
			or str(_private_damage_context.get("submission_id", "")) != submission_id \
			or _private_damage_finishing or _private_damage_result_used or _private_damage_original_entry_once \
			or not bool(_private_damage_facility_result.get("accepted", false)):
		return _reject("private_direct_action_ready_suffix_original_entry_invalid")
	var flow_port: Object = _private_damage_port_weak.get_ref()
	var flow_lease_value: Variant = _private_damage_context.get("flow_lease")
	if not is_instance_valid(flow_port) or flow_port != get_parent() \
			or not (flow_lease_value is Dictionary):
		return _reject("private_direct_action_ready_suffix_original_lease_invalid")
	var flow_lease: Dictionary = flow_lease_value as Dictionary
	if str(flow_lease.get("submission_id", "")) != submission_id \
			or not _private_damage_authorized(flow_port, flow_lease, int(flow_port.get("_v076_ai_pending_nonce"))):
		return _reject("private_direct_action_ready_suffix_original_authorization_invalid")
	if _private_damage_context.has("ready_suffix"):
		if not (_private_damage_context["ready_suffix"] is Dictionary):
			return _reject("private_direct_action_ready_suffix_original_context_invalid")
		var held: Dictionary = _private_damage_context["ready_suffix"] as Dictionary
		if held.get("phase") != "entering_suffix" or held.get("native_effects_committed") != true \
				or flow_port.get("_v076_private_submission_lease") != flow_lease \
				or Engine.get_process_frames() <= int(held.get("admitted_frame", -1)) \
				or held.get("owner_instance_id") != _facility_damage_intent_owner.get_instance_id() \
				or held.get("owner_script_id") != _facility_damage_intent_owner.get_script().get_instance_id() \
				or held.get("flow_script_id") != flow_port.get_script().get_instance_id() \
				or held.get("input_script_id") != get_script().get_instance_id() \
				or held.get("owner_generation") != _facility_damage_intent_owner.get("_v075_snapshot_generation") \
				or held.get("projection_session") != _facility_damage_intent_owner.get("_v076_projection_session") \
				or held.get("plan_token") != _private_damage_context.get("plan_token") \
				or held.get("plan_lease_bytes") != var_to_bytes(_private_damage_context.get("plan_lease")):
			return _reject("private_direct_action_ready_suffix_original_hold_invalid")
	_private_damage_finishing = true
	_private_damage_original_entry_once = true
	# Original validation and suffix execute once, consuming the owned result.
	var suffix_started_usec := Time.get_ticks_usec()
	var settled := settle_completed_submission(submission_id)
	_private_damage_plan_performance["original_settle_suffix_usec"] = Time.get_ticks_usec() - suffix_started_usec
	_private_damage_plan_performance["original_settle_suffix_accepted"] = int(bool(settled.get("accepted", false)))
	# Sum actual CPU calls; a render wait must never masquerade as apply/suffix CPU.
	_private_damage_plan_performance["ready_main_total_usec"] = ready_main_prefix_usec + Time.get_ticks_usec() - ready_main_started_usec
	if bool(settled.get("accepted", false)) and not _private_damage_result_used:
		settled = _reject("private_direct_action_pending_damage_result_not_consumed")
	if bool(settled.get("pending", false)):
		return settled # Preserve this exact native suffix; resume projection only.
	_clear_private_damage_context()
	return settled


func _v076_military_ready_byte_fingerprint(ready_bytes: PackedByteArray) -> String:
	# Hash raw bytes once; only encode the 32-byte digest, never the full receipt.
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK or context.update(ready_bytes) != OK:
		return ""
	return context.finish().hex_encode()


func private_completion_stage_performance_snapshot() -> Dictionary:
	return _private_completion_stage_performance.duplicate(true)


static func _record_completion_stage(performance: Dictionary, section: String, elapsed_usec: int) -> void:
	# Strict numbers only. A corrupted/readonly diagnostic row cannot reject play.
	var value: Variant = performance.get(section)
	if not value is Dictionary:
		return
	var row: Dictionary = value as Dictionary
	if row.is_read_only() or row.size() != 4:
		return
	for field: String in ["count", "total_usec", "last_usec", "max_usec"]:
		if typeof(row.get(field)) != TYPE_INT:
			return
	row["count"] = int(row["count"]) + 1
	row["total_usec"] = int(row["total_usec"]) + elapsed_usec
	row["last_usec"] = elapsed_usec
	row["max_usec"] = maxi(int(row["max_usec"]), elapsed_usec)


func _v076_record_submit_stage(section: String, started_usec: int) -> int:
	if not _v076_submit_stage_profile_enabled:
		return 0
	_record_completion_stage(_private_completion_stage_performance, section, Time.get_ticks_usec() - started_usec)
	return Time.get_ticks_usec()


func private_damage_plan_performance_snapshot() -> Dictionary:
	if _private_damage_plan_performance.is_empty():
		return {"schema": "V076PrivateDamagePlanPerformanceV1", "has_sample": 0}
	return _private_damage_plan_performance.duplicate()


func _clear_private_damage_context() -> void:
	_private_damage_context = {}
	_private_damage_port_weak = null
	_private_damage_original_entry_once = false
	_private_damage_finishing = false
	_private_damage_result_used = false
	_private_damage_facility_result = {}


func cancel_pending_completed_submission(flow_port: Object) -> bool:
	if not Thread.is_main_thread() or not is_instance_valid(flow_port) or flow_port != get_parent():
		return false
	if _private_damage_context.is_empty():
		return true
	if _private_damage_context.has("projection_suffix") or _private_damage_context.has("ready_suffix"):
		return false # Native effects committed; cancellation may not restart them.
	if _private_damage_port_weak == null or _private_damage_port_weak.get_ref() != flow_port:
		return false
	return bool(_facility_damage_intent_owner.call("cancel_v076_military_facility_damage_plan",
		str(_private_damage_context["plan_token"]), _private_damage_context["plan_lease"]))


func close_pending_completed_submission_for_shutdown(flow_port: Object) -> void:
	if not Thread.is_main_thread() or not is_instance_valid(flow_port) or flow_port != get_parent():
		return
	if is_instance_valid(_facility_damage_intent_owner) \
		and _facility_damage_intent_owner.has_method("close_v076_military_projection_continuation_for_shutdown"):
		_facility_damage_intent_owner.call("close_v076_military_projection_continuation_for_shutdown", flow_port)
	if is_instance_valid(_facility_damage_intent_owner) \
			and _facility_damage_intent_owner.has_method("close_v076_military_facility_damage_plan_for_shutdown"):
		_facility_damage_intent_owner.call("close_v076_military_facility_damage_plan_for_shutdown")
	_clear_private_damage_context()


func _chapter_military_context() -> Dictionary:
	if not _configured or not is_instance_valid(_facility_damage_intent_owner) \
		or not _facility_damage_intent_owner.has_method("v076_chapter_military_witness_context"):
		return {}
	var context: Variant = _facility_damage_intent_owner.call("v076_chapter_military_witness_context")
	if not context is Dictionary:
		return {}
	var result := context as Dictionary
	if str(result.get("chapter_id", "")) != ChapterMilitaryWitness.FOURTH_CHAPTER_ID \
		or str(result.get("match_id", "")).is_empty() or str(result.get("local_player_id", "")).is_empty():
		return {}
	return result


func _capture_completed_local_chapter_military_witness(entry: Dictionary, asset_receipt: Dictionary, damage_settlement: Dictionary, native_settlement_fingerprint: String) -> void:
	var context := _chapter_military_context()
	if context.is_empty() or str(entry.get("actor_id", "")) != str(context.get("local_player_id", "")) \
		or not is_instance_valid(_kernel) \
		or not _facility_damage_intent_owner.has_method("v076_chapter_local_dbg_receipt"):
		return
	var match_id := str(context.get("match_id", ""))
	if _chapter_military_witness_match_id != match_id:
		_chapter_military_witness_match_id = match_id
		_chapter_military_witnesses.clear()
		_chapter_military_witness_order.clear()
		_chapter_military_capture_diagnostics.clear()
	var action_payload := ((entry.get("root_payload", {}) as Dictionary).get("action_payload", {}) as Dictionary)
	var lock := action_payload.get("mission_lock", {}) as Dictionary
	var card_id := str(lock.get("card_instance_id", ""))
	var submission_id := str(entry.get("submission_id", ""))
	var withdrawal_id := MilitaryWithdrawalIdentity.request_id(
		submission_id, str(entry.get("actor_id", "")), card_id
	)
	var withdrawal: Variant = _facility_damage_intent_owner.call(
		"v076_chapter_local_dbg_receipt", withdrawal_id
	)
	if not withdrawal is Dictionary:
		return
	var diagnostic: Dictionary = {}
	var witness := ChapterMilitaryWitness.build_completed(
		context, entry, asset_receipt, damage_settlement, withdrawal as Dictionary,
		native_settlement_fingerprint, get_instance_id(), _kernel.get_instance_id(), diagnostic
	)
	# A bounded local-only derived diagnosis owns no damage, assets or retry.
	if _chapter_military_capture_diagnostics.size() >= MAX_LOCAL_CHAPTER_MILITARY_WITNESSES and not _chapter_military_capture_diagnostics.has(submission_id):
		_chapter_military_capture_diagnostics.erase(_chapter_military_capture_diagnostics.keys()[0])
	_chapter_military_capture_diagnostics[submission_id] = {"match_id": match_id, "local_player_id": str(context.get("local_player_id", "")), "submission_id": submission_id, "valid": bool(diagnostic.get("valid", false)), "reason_code": str(diagnostic.get("reason_code", ""))}
	if witness.is_empty():
		return
	if _chapter_military_witnesses.has(submission_id):
		# Never replace a retained identity; this derived cache owns no retry,
		# resource, damage or gameplay settlement behavior.
		return
	if _chapter_military_witness_order.size() >= MAX_LOCAL_CHAPTER_MILITARY_WITNESSES:
		var oldest: String = _chapter_military_witness_order.pop_front()
		_chapter_military_witnesses.erase(oldest)
	_chapter_military_witnesses[submission_id] = witness.duplicate(true)
	_chapter_military_witness_order.append(submission_id)


func completed_local_military_chapter_capture_diagnostic(submission_id: String) -> Dictionary:
	var context := _chapter_military_context()
	var row := _chapter_military_capture_diagnostics.get(submission_id, {}) as Dictionary
	if context.is_empty() or row.is_empty() or row.get("match_id") != context.get("match_id") or row.get("local_player_id") != context.get("local_player_id"):
		return {}
	return row.duplicate(true)

func completed_local_military_chapter_witness(submission_id: String) -> Dictionary:
	# No caller-provided actor/match. Resolve the actual current Owner context
	# and filter before a detached local witness can leave this component.
	var context := _chapter_military_context()
	if context.is_empty() or not _chapter_military_witnesses.has(submission_id):
		return {}
	var witness := _chapter_military_witnesses.get(submission_id, {}) as Dictionary
	if str(witness.get("match_id", "")) != str(context.get("match_id", "")) \
		or str(witness.get("local_player_id", "")) != str(context.get("local_player_id", "")) \
		or str(witness.get("actor_id", "")) != str(context.get("local_player_id", "")) \
		or witness.get("native_input_owner_instance_id") != get_instance_id() \
		or not is_instance_valid(_kernel) or witness.get("native_kernel_instance_id") != _kernel.get_instance_id() \
		or not _settlement_fingerprint_by_id.has(submission_id) \
		or str(_settlement_fingerprint_by_id.get(submission_id, "")) != str(witness.get("native_settlement_fingerprint", "")):
		return {}
	return witness.duplicate(true)

func _military_consequence_envelope(
	entry: Dictionary,
	mission_receipt: Dictionary
) -> Dictionary:
	var consequence_id := str(mission_receipt.get("combat_receipt_id", ""))
	var source_fingerprint := str(mission_receipt.get("receipt_fingerprint", ""))
	if consequence_id.is_empty() or source_fingerprint.length() != 64:
		return {}
	var envelope := {
		"schema_version": 1,
		"contract_id": "V076MilitaryProductionConsequenceEnvelopeV1",
		"consequence_id": consequence_id,
		"source_authority_sequence": int(entry.get(
			"root_authority_sequence", 0
		)),
		"execution_tick": int(entry.get("execution_tick", -1)),
		"route_sha256": str(entry.get("route_sha256", "")),
		"total_distance_mu": int(entry.get("total_distance_mu", -1)),
		"eta_ticks": int(entry.get("eta_ticks", -1)),
		"mission_receipt": mission_receipt.duplicate(true),
		"consequence_fingerprint": "",
	}
	envelope["consequence_fingerprint"] = StateCodec.fingerprint(
		_payload_without_fingerprint(envelope, "consequence_fingerprint")
	)
	return envelope


func withdrawal_ready_submission_ids() -> Array[String]:
	## Read-only bridge for the Application Flow. The Kernel remains the sole
	## tick/sequence authority; this Owner only exposes which already-executed
	## military submissions are ready for their one completion/withdrawal step.
	if not _configured:
		return []
	var state: Dictionary = _kernel.domain_state(DOMAIN_ID)
	var ledger := state.get("submission_ledger", {}) as Dictionary
	var order := state.get("submission_order", []) as Array
	var ready_ids: Array[String] = []
	for submission_variant in order:
		var submission_id := str(submission_variant)
		if _settlement_fingerprint_by_id.has(submission_id):
			continue
		var entry := ledger.get(submission_id, {}) as Dictionary
		if str(entry.get("action_kind", "")) == ACTION_KIND_MILITARY \
				and str(entry.get("phase", "")) \
				== DomainReducer.PHASE_WITHDRAWAL_READY:
			ready_ids.append(submission_id)
	return ready_ids


func _consume_mission_damage_intents(
	entry: Dictionary,
	mission_receipt: Dictionary,
	input_fingerprint: String
) -> Dictionary:
	var facility_intents := (
		mission_receipt.get("facility_damage_intents", []) as Array
	).duplicate(true)
	var monster_intents := (
		mission_receipt.get("monster_damage_intents", []) as Array
	).duplicate(true)
	if not facility_intents.is_empty() and not monster_intents.is_empty():
		return _damage_reject("private_direct_action_mixed_damage_intents")
	if monster_intents.size() > 1:
		return _damage_reject("private_direct_action_monster_damage_intent_count_invalid")
	var facility_receipts: Array = []
	var monster_receipts: Array = []
	if not facility_intents.is_empty():
		var facility_result: Dictionary
		if _private_damage_finishing:
			if _private_damage_result_used or _private_damage_context.is_empty() \
					or str(_private_damage_context.get("submission_id", "")) != str(entry.get("submission_id", "")) \
					or str(_private_damage_context.get("input_fingerprint", "")) != input_fingerprint \
					or str(_private_damage_context.get("facility_intents_fingerprint", "")) != StateCodec.fingerprint(facility_intents):
				return _damage_reject("private_direct_action_pending_damage_result_mismatch")
			_private_damage_result_used = true
			facility_result = _private_damage_facility_result.duplicate(true)
		else:
			facility_result = _facility_damage_intent_owner.call(
				"consume_v076_military_facility_damage_intents",
				facility_intents
			) as Dictionary
		if not bool(facility_result.get("accepted", false)):
			return _damage_reject(str(facility_result.get(
				"reason_code",
				"private_direct_action_facility_damage_sink_rejected"
			)))
		facility_receipts = (
			facility_result.get("receipts", []) as Array
		).duplicate(true)
		if facility_receipts.size() != facility_intents.size():
			return _damage_reject(
				"private_direct_action_facility_damage_receipt_count_mismatch"
			)
	for intent_index in range(monster_intents.size()):
		var intent := monster_intents[intent_index] as Dictionary
		var target_uid := _runtime_monster_uid_for_intent(entry, intent)
		if target_uid <= 0:
			return _damage_reject(
				"private_direct_action_monster_runtime_target_binding_missing"
			)
		var command := {
			"command_id": "v076.military-monster-damage.%s.%d" % [
				str(entry.get("submission_id", "")),
				intent_index,
			],
			"source": "V076 private military Direct Action",
			"source_kind": "v076_private_direct_action",
			"source_entity_id": str(intent.get("combat_receipt_id", "")),
			"unit_uid": int(entry.get("military_unit_uid", 0)),
			"target_monster_uid": target_uid,
			"damage": int(intent.get("damage_amount", 0)),
			"occurred_at_world_us": maxi(
				1,
				int(entry.get("execution_tick", 0))
					* DeterministicKernel.TICK_DURATION_US
			),
			"authority_tick": int(entry.get("execution_tick", -1)),
			"source_intent_fingerprint": str(intent.get(
				"intent_fingerprint", ""
			)),
		}
		var dispatched: Dictionary = _monster_damage_command_pipeline.call(
			"dispatch_military_monster_damage",
			command
		) as Dictionary
		if not bool(dispatched.get("handled", false)):
			return _damage_reject(str(dispatched.get(
				"reason",
				"private_direct_action_monster_damage_sink_rejected"
			)))
		var sink_receipt := dispatched.get("sink_receipt", {}) as Dictionary
		if not bool(sink_receipt.get("accepted", false)):
			return _damage_reject(
				"private_direct_action_monster_damage_receipt_invalid"
			)
		monster_receipts.append(sink_receipt.duplicate(true))
	var result := {
		"accepted": true,
		"reason": "",
		"input_fingerprint": input_fingerprint,
		"facility_intent_count": facility_intents.size(),
		"facility_receipts": facility_receipts,
		"monster_intent_count": monster_intents.size(),
		"monster_receipts": monster_receipts,
		"direct_reducer_mutation_count": 0,
		"settlement_fingerprint": "",
	}
	result["settlement_fingerprint"] = StateCodec.fingerprint(
		_payload_without_fingerprint(result, "settlement_fingerprint")
	)
	return result


func _runtime_monster_uid_for_intent(
	entry: Dictionary,
	intent: Dictionary
) -> int:
	var root_payload := entry.get("root_payload", {}) as Dictionary
	var action_payload := root_payload.get("action_payload", {}) as Dictionary
	var target_id := str(intent.get("target_monster_source_instance_id", ""))
	var expected_generation := int(intent.get("expected_source_generation", 0))
	var expected_revision := int(intent.get("observed_source_revision", -1))
	var matched_uid := 0
	for target_variant in action_payload.get("current_public_targets", []) as Array:
		if not (target_variant is Dictionary):
			continue
		var target := target_variant as Dictionary
		if str(target.get("source_instance_id", "")) != target_id \
				or int(target.get("source_generation", 0)) != expected_generation \
				or int(target.get("source_revision", -1)) != expected_revision:
			continue
		var candidate_uid := int(target.get("runtime_monster_uid", 0))
		if candidate_uid <= 0 or (matched_uid > 0 and matched_uid != candidate_uid):
			return 0
		matched_uid = candidate_uid
	return matched_uid


func _release_unit_submission_claim(
	unit_uid: int,
	submission_id: String,
	reason: String,
	claim_was_created: bool
) -> void:
	if not claim_was_created \
			or not _military_unit_state_owner.has_method(
				"release_submission_claim"
			):
		return
	_military_unit_state_owner.call(
		"release_submission_claim",
		unit_uid,
		submission_id,
		reason
	)


static func _damage_reject(reason: String) -> Dictionary:
	return {"accepted": false, "reason": reason}


func terminal_drain_snapshot() -> Dictionary:
	var unresolved_action_ids: Array[String] = []
	for submission_variant in _submitted_result_by_id.keys():
		var submission_id := str(submission_variant)
		var submitted := _submitted_result_by_id.get(
			submission_id,
			{}
		) as Dictionary
		var action_kind := str(submitted.get("action_kind", ""))
		var resolved := (
			_settlement_fingerprint_by_id.has(submission_id)
			if action_kind == ACTION_KIND_MILITARY
			else _intake_settlement_fingerprint_by_id.has(submission_id)
		)
		if not resolved:
			unresolved_action_ids.append(submission_id)
	unresolved_action_ids.sort()
	return {
		"schema": "V076PrivateDirectActionTerminalDrainSnapshotV1",
		"valid": _configured,
		"drained": unresolved_action_ids.is_empty(),
		"unresolved_action_count": unresolved_action_ids.size(),
		"unresolved_action_ids": unresolved_action_ids,
		"reads_exact_once_submission_ledger": true,
		"writes_gameplay_authority": false,
	}


func debug_snapshot() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"owner_id": OWNER_ID,
		"domain_id": DOMAIN_ID,
		"configured": _configured,
		"authorized_input_envelope_owner": true,
		"own_hand_membership_revalidation_owner": true,
		"monster_source_membership_revalidation_owner": false,
		"exact_once_submission_ledger_owner": true,
		"source_collision_rejection_owner": true,
		"root_command_submission_owner": true,
		"owns_tick": false,
		"owns_authority_sequence": false,
		"owns_rng": false,
		"owns_military_unit_state": false,
		"owns_asset_quantity": false,
		"owns_map_topology": false,
		"owns_presentation": false,
		"military_consequence_owner": "V075RuntimeOwner",
		"owns_card_catalog": false,
		"owns_military_profile": false,
		"owns_physical_eta": false,
		"owns_facility_damage": false,
		"owns_monster_damage": false,
		"owns_monster_skill_state": false,
		"owns_monster_skill_catalog": false,
		"owns_monster_skill_safe_boundary": false,
		"military_profile_owner": ProfileCatalog.PROFILE_AUTHORITY_ID,
		"military_eta_owner": "V076MilitaryPhysicalEtaOwnerV1",
		"facility_damage_owner": "V075RuntimeOwner",
		"monster_damage_owner": "MonsterRuntimeController",
		"monster_skill_owner": "V075RuntimeOwner",
		"action_kinds": [ACTION_KIND_MILITARY, ACTION_KIND_MONSTER_SKILL],
		"allowed_missions": ALLOWED_MISSIONS.duplicate(),
		"forbidden_missions": FORBIDDEN_MISSIONS.duplicate(),
		"movement_mode": "PHYSICAL_GEODESIC_ETA_NO_TELEPORT",
		"completion_mode": "EXECUTE_ONE_MISSION_THEN_WITHDRAW",
		"lifecycle_phases": [
			DomainReducer.PHASE_DISPATCHED,
			DomainReducer.PHASE_PRIVATE_SKILL_SETTLEMENT_READY,
			DomainReducer.PHASE_ARRIVED,
			DomainReducer.PHASE_EXECUTED_ONCE,
			DomainReducer.PHASE_WITHDRAWAL_READY,
		],
		"submission_count": _submission_fingerprint_by_id.size(),
		"settlement_count": _settlement_fingerprint_by_id.size(),
		"damage_settlement_count": _damage_settlement_by_id.size(),
		"intake_settlement_count": _intake_settlement_fingerprint_by_id.size(),
		"intake_settlement_order": _intake_settlement_order.duplicate(),
		"collision_count": _collision_count,
		"rejection_count": _rejection_count,
		"public_batch_entry_count": 0,
		"shared_sushi_track_resolution_count": 0,
	}


## Presentation may observe that these ledgers did not change, but may never
## read their owner-private contents.  Hash the complete owner state in place
## and expose only the witness.
func presentation_authority_guard_snapshot() -> Dictionary:
	var owner_state := {
		"configured": _configured,
		"submission_fingerprint_by_id": (
			_submission_fingerprint_by_id.duplicate(true)
		),
		"submitted_result_by_id": _submitted_result_by_id.duplicate(true),
		"settlement_fingerprint_by_id": (
			_settlement_fingerprint_by_id.duplicate(true)
		),
		"damage_settlement_by_id": _damage_settlement_by_id.duplicate(true),
		"intake_settlement_fingerprint_by_id": (
			_intake_settlement_fingerprint_by_id.duplicate(true)
		),
		"intake_settlement_result_by_id": (
			_intake_settlement_result_by_id.duplicate(true)
		),
		"intake_settlement_order": _intake_settlement_order.duplicate(),
		"rejection_count": _rejection_count,
		"collision_count": _collision_count,
	}
	var state_sha256 := StateCodec.fingerprint(owner_state)
	return {
		"schema": "V076PrivateDirectActionPresentationAuthorityGuardV1",
		"component_id": "V076PrivateDirectActionInputOwnerV1",
		"valid": state_sha256.length() == 64,
		"configured": _configured,
		"state_sha256": state_sha256,
		"contains_private_values": false,
		"writes_authority": false,
	}


static func request_validation_report(request: Dictionary) -> Dictionary:
	if not _has_exact_fields(request, REQUEST_FIELDS):
		return {"valid": false, "reason": "private_direct_action_request_shape_invalid"}
	var validation: Dictionary = StateCodec.validate(request)
	if not bool(validation.get("valid", false)):
		return {"valid": false, "reason": str(validation.get(
			"reason", "private_direct_action_request_not_closed"
		))}
	if int(request.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"valid": false, "reason": "private_direct_action_request_schema_invalid"}
	for field in [
		"submission_id", "actor_id", "catalog_card_id", "card_instance_id",
		"action_slot_id", "source_effect_id",
	]:
		if not _stable_id(request.get(field)):
			return {"valid": false, "reason": "private_direct_action_%s_invalid" % field}
	var mission_kind: String = str(request.get("mission_kind", ""))
	if mission_kind not in ALLOWED_MISSIONS or mission_kind in FORBIDDEN_MISSIONS:
		return {"valid": false, "reason": "private_direct_action_mission_forbidden"}
	for field in ["military_unit_uid"]:
		if typeof(request.get(field)) != TYPE_INT or int(request.get(field, 0)) <= 0:
			return {"valid": false, "reason": "private_direct_action_%s_invalid" % field}
	for field in [
		"source_face_id", "target_face_id", "target_region_revision",
		"producer_sequence",
	]:
		if typeof(request.get(field)) != TYPE_INT or int(request.get(field, -1)) < 0:
			return {"valid": false, "reason": "private_direct_action_%s_invalid" % field}
	if not (request.get("asset_reservation_plan") is Dictionary) \
		or not (request.get("public_targets") is Array):
		return {"valid": false, "reason": "private_direct_action_nested_contract_invalid"}
	var region_id: String = str(request.get("target_region_id", ""))
	var monster_id: String = str(request.get("target_monster_source_instance_id", ""))
	if mission_kind == MISSION_ASSAULT_REGION:
		if not _stable_id(region_id) or not monster_id.is_empty():
			return {"valid": false, "reason": "private_direct_action_region_target_invalid"}
	elif not region_id.is_empty() or not _stable_id(monster_id):
		return {"valid": false, "reason": "private_direct_action_monster_target_invalid"}
	return {"valid": true, "reason": ""}


static func monster_skill_request_validation_report(
	request: Dictionary
) -> Dictionary:
	if not _has_exact_fields(request, MONSTER_SKILL_REQUEST_FIELDS):
		return {
			"valid": false,
			"reason": "private_monster_skill_request_shape_invalid",
		}
	var validation := StateCodec.validate(request)
	if not bool(validation.get("valid", false)):
		return {
			"valid": false,
			"reason": str(validation.get(
				"reason", "private_monster_skill_request_not_closed"
			)),
		}
	if int(request.get("schema_version", 0)) != SCHEMA_VERSION:
		return {
			"valid": false,
			"reason": "private_monster_skill_request_schema_invalid",
		}
	for field in ["submission_id", "actor_id"]:
		if not _stable_id(request.get(field)):
			return {
				"valid": false,
				"reason": "private_monster_skill_%s_invalid" % field,
			}
	if typeof(request.get("producer_sequence")) != TYPE_INT \
			or int(request.get("producer_sequence", -1)) < 0:
		return {
			"valid": false,
			"reason": "private_monster_skill_producer_sequence_invalid",
		}
	return {"valid": true, "reason": ""}


func _authorization_binding_reason(bundle: Dictionary, request: Dictionary) -> String:
	var state: Dictionary = bundle.get("instance_decision_state", {}) as Dictionary
	var viewer: Dictionary = state.get("viewer_ref", {}) as Dictionary
	if str(state.get("source_kind", "")) != "own_hand" \
		or str(state.get("visibility_scope_id", "")) != "actor_private":
		return "private_direct_action_source_not_actor_private_own_hand"
	if str(viewer.get("actor_ref_id", "")) != str(request.get("actor_id", "")):
		return "private_direct_action_actor_binding_mismatch"
	if str(state.get("instance_id", "")) != str(request.get("card_instance_id", "")):
		return "private_direct_action_card_instance_binding_mismatch"
	if bool(state.get("queued", true)) or bool(state.get("locked", true)) \
		or int(state.get("cooldown_remaining_microseconds", -1)) != 0:
		return "private_direct_action_card_instance_unavailable"
	return ""


func _build_mission_request(
	request: Dictionary,
	card_instance_id: String,
	asset_reservation_id: String
) -> Dictionary:
	if str(request.get("mission_kind", "")) == MISSION_ASSAULT_REGION:
		return MissionCore.build_region_request(
			str(request.get("submission_id", "")),
			"mission.%s" % str(request.get("submission_id", "")),
			str(request.get("actor_id", "")),
			card_instance_id,
			str(request.get("action_slot_id", "")),
			asset_reservation_id,
			str(request.get("target_region_id", ""))
		)
	return MissionCore.build_monster_request(
		str(request.get("submission_id", "")),
		"mission.%s" % str(request.get("submission_id", "")),
		str(request.get("actor_id", "")),
		card_instance_id,
		str(request.get("action_slot_id", "")),
		asset_reservation_id,
		str(request.get("target_monster_source_instance_id", ""))
	)


func _build_mission_lock(
	mission_kind: String,
	mission_request: Dictionary,
	card_authority: Dictionary,
	target_region_revision: int,
	public_targets: Array
) -> Dictionary:
	if mission_kind == MISSION_ASSAULT_REGION:
		return MissionCore.lock_region_assault(
			mission_request,
			card_authority,
			target_region_revision,
			public_targets
		)
	return MissionCore.lock_monster_assault(
		mission_request,
		card_authority,
		public_targets
	)


static func _payload_without_fingerprint(
	payload: Dictionary,
	fingerprint_field: String = "payload_fingerprint"
) -> Dictionary:
	var value: Dictionary = payload.duplicate(true)
	value.erase(fingerprint_field)
	return value


static func _has_exact_fields(value: Dictionary, expected: Array) -> bool:
	if value.size() != expected.size():
		return false
	for field in expected:
		if not value.has(field):
			return false
	return true


static func _stable_id(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING \
		and not str(value).is_empty() \
		and str(value) == str(value).strip_edges() \
		and str(value).length() <= 160


func _reject(reason: String) -> Dictionary:
	_rejection_count += 1
	return {"accepted": false, "reason": reason, "duplicate": false}
