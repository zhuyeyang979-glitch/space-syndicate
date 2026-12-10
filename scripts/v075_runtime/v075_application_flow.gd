extends Node
class_name V075ApplicationFlow

const PlayerMapReadOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")

const ChapterRuntimeSetup := preload("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd")
const StandardCommodityCandidate := preload("res://scripts/v076/economy/v076_standard_commodity_candidate_contract.gd")

signal projection_changed(snapshot: Dictionary)
signal combat_presentation_cue_ready(cue: Dictionary)
signal receipt_ready(receipt: Dictionary)
signal owner_private_receipt_ready(receipt: Dictionary)
signal deck_lifecycle_presentation_receipt_ready(receipt: Dictionary)
signal track_presentation_receipt_ready(receipt: Dictionary)
signal final_settlement_presented(settlement: Dictionary)
signal runtime_fault_presented(receipt: Dictionary)
signal public_resolution_ready(receipt: Dictionary)
signal playtest_observation_ready(receipt: Dictionary)
signal pacing_state_changed(state: Dictionary)

const RULESET_ID := "v0.7.5"
const SAMPLE_MODE_ID := "NEW_V075_GAME"
const DEFAULT_SEED := 900626424
const CUTOVER_DOMAIN_COUNT := 29
const PRIVATE_SKILL_INTENT_KIND := "combat.monster_private_skill.request"
const PROJECTION_FAULT_INPUT_REASON := "projection_publication_failed_requires_review"
const V076_PRODUCTION_MILITARY_INTENT_KIND := "combat.military_mission.select"
const V076_PRODUCTION_MILITARY_RECEIPT_SCHEMA := (
	"V076OwnerPrivateMilitaryApplicationReceiptV1"
)
const PLAYTEST_PACE_MULTIPLIERS := [0, 1, 2, 4]
# Human Candidate 5 runs every production action window at wall-clock 1x.
# The other multipliers remain callable by explicit test/CI intents only; no
# production Control exposes them to human input.
const DEFAULT_PLAYTEST_PACE_MULTIPLIER := 1
const FAST_FORWARD_PLAYTEST_PACE_MULTIPLIER := 4
# A synchronous committed tick cannot be interrupted. Yield between complete
# tick-boundary inputs once this render's soft wall-clock budget is exhausted.
const V076_RENDER_ADVANCE_BUDGET_USEC := 8_000
const ProfileCatalog := preload(
	"res://scripts/v076/military/v076_military_unit_profile_catalog_v1.gd"
)
const PresentationReceiptIdentity := preload(
	"res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd"
)

@onready var _ruleset_owner: Node = %V075RulesetRuntimeOwner
@onready var _runtime_owner: Node = %V075RuntimeOwner
@onready var _combat_owner: Node = %V075CombatRuntimeOwner
@onready var _combat_telemetry: Node = %V075CombatTelemetryService
@onready var _v076_kernel: Node = get_node_or_null("V076DeterministicKernel")
@onready var _v076_eta_owner: Node = get_node_or_null(
	"V076MilitaryPhysicalEtaOwnerV1"
)
@onready var _v076_production_adapter: Node = get_node_or_null(
	"V076V075ProductionAdapterV1"
)
@onready var _v076_private_direct_action_owner: Node = get_node_or_null(
	"V076PrivateDirectActionInputOwnerV1"
)

var _intent_sequence := 0
var _session_sequence := 0
var _last_receipt: Dictionary = {}
var _last_new_game_receipt: Dictionary = {}
var _composition_ready := false
var _private_skill_issue_count := 0
var _private_skill_submit_count := 0
var _private_skill_owner_receipt_count := 0
var _new_game_transaction_in_progress := false
var _new_game_transaction_stage := "idle"
var _last_new_game_transaction_stage := "idle"
var _new_game_reentry_rejection_count := 0
var _new_game_publication_count := 0
var _new_game_rollback_count := 0
var _last_published_session_id := ""
var _v076_production_required := false
var _v076_production_ready := false
var _v076_production_seed := 0
var _v076_production_configuration_failure_count := 0
var _v076_private_military_receipt_count := 0
# Display routing only: authored after native authorization and successful
# command intake. Never exported as player state or used to settle gameplay.
var _v076_military_actor_by_submission: Dictionary = {}
var _v076_monster_production_ready := false
var _v076_failed_genesis_hold_reason := ""
var _v076_failed_genesis_recovery: Dictionary = {}
var _v076_new_game_ruleset_checkpoint: Dictionary = {}
var _v076_monster_production_drain_failure_count := 0
var _playtest_pace_multiplier := DEFAULT_PLAYTEST_PACE_MULTIPLIER
var _effective_playtest_pace_multiplier := DEFAULT_PLAYTEST_PACE_MULTIPLIER
var _playtest_pace_change_count := 0
var _fast_forward_active := false
var _fast_forward_request_count := 0
var _fast_forward_decision_stop_count := 0
var _last_human_decision_signature := ""
# Already pace-scaled, not-yet-submitted elapsed input belongs to this Flow.
# It is never scaled again or discarded merely because a render yields.

var _v076_manual_macro_enabled: bool = OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") == "1"
var _v076_manual_macro_active := false
var _v076_manual_macro_authority_pending := false
var _v076_manual_macro_pacing_at_capture := false
var _v076_manual_macro_official_ack := false
var _v076_manual_macro_intent: Dictionary = {}
var _v076_manual_macro_fault := ""

var _v076_pending_elapsed_us := 0
var _v076_decision_held_elapsed_us := 0
# Subset of pending input released from held debt. Only this subset is re-held
# at a later decision; fresh normal-pace input remains eligible for submission.
var _v076_gated_pending_elapsed_us := 0
var _v076_render_budget_yield_count := 0
var _v076_retained_elapsed_clear_reason := "initial"
var _track_presentation_receipt_forward_count := 0
var _last_track_presentation_receipt_id := ""

# One FIFO for ALL outward events produced in one synchronous committed tick.
# UI-only window controls stay local; no next tick/gameplay intent is admitted.
var _v076_projection_fifo: Array[Dictionary] = []
var _v076_bounded_ui_port: Node
var _v076_bounded_ui_next_sequence: int = 0
var _v076_bounded_ui_sequence: int = 0
var _v076_bounded_ui_emission_open: bool = false
var _v076_bounded_ui_completed: int = 0
var _v076_bounded_ui_fallback: int = 0
# REVIEW candidate defaults OFF. Pending resumes do not advance time or drain the next Tick.
var _v076_ai_tick_pending_enabled: bool = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING") == "1"
var _v076_ai_tick_pending_requested := false
var _v076_batch_maintenance_pending_enabled: bool = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING") == "1"
var _v076_batch_maintenance_requested: bool = false
var _v076_batch_runtime_active: bool = false
# Private damage planning is an independent opt-in. It initially requires the
# existing Map capture/worker publication path; it never enables the AI cursor.
var _v076_private_damage_pending_enabled: bool = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING") == "1"
var _v076_monster_receipt_drain_pending_enabled: bool = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_RECEIPT_DRAIN_PENDING") == "1"
var _v076_monster_receipt_drain_started := false
var _v076_private_tick_pending_requested := false
var _v076_private_tick_active := false
var _v076_private_phase_cursor := "idle"
var _v076_private_ordered_ids: Array = []
var _v076_private_ordered_index := 0
var _v076_private_submission_lease: Dictionary = {}
var _v076_private_waiting_for_plan := false
var _v076_private_runtime_started := false
var _v076_private_runtime_ai_lane := false

var _v076_ai_pending_tick := 0
var _v076_ai_pending_nonce := 0
var _v076_ai_pending_owner_capture := false
var _v076_ai_pending_fault := ""
var _v076_ai_pending_wall_started_usec := 0
var _v076_ai_pending_cpu_usec := 0
var _v076_ai_pending_max_step_usec := 0
var _v076_ai_pending_step_count := 0
var _v076_ai_last_pending_tick_performance: Dictionary = {}
var _v076_ai_buffered_inputs: Array[Dictionary] = []
var _v076_projection_pacing_dispatch_intent: Dictionary = {}
const V076_AI_BUFFERED_INPUT_CAPACITY := 64
var _v076_projection_capture_active := false
var _v076_projection_capture_requested := false
var _v076_projection_barrier_fault := ""
# Opt-in development candidate; desktop play keeps the proven synchronous path.
var _v076_map_worker_candidate_enabled: bool = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER") == "1"
var _v076_last_published_snapshot: Dictionary = {}
var _v076_projection_barrier_elapsed_us := 0
var _v076_projection_consumer: Node
var _v076_projection_delivered_count := 0


const StandardArchive := preload("res://scripts/v076/save/v076_standard_run_archive.gd")
const StandardReplay := preload("res://scripts/v076/save/v076_standard_run_replay.gd")
var _standard_journal := StandardReplay.new()
var _standard_replay_intent: Dictionary = {}
var _standard_restore_queued := false
signal standard_restore_finished(outcome: Dictionary)

func supports_standard_archive() -> bool:
	return get_script().resource_path == "res://scripts/v075_runtime/v075_application_flow.gd"

func standard_slot_exists() -> bool:
	return FileAccess.file_exists(StandardArchive.SLOT)

func standard_restore_progress() -> Dictionary:
	if not _standard_restore_queued:
		return {}
	var target: int = _standard_journal.restore_target_tick
	if target < 0:
		return {"stage": "preparing"}
	var tick: int = _v076_kernel.call("current_tick")
	if tick >= target:
		return {"stage": "finishing"}
	return {"stage": "replaying", "percent": clampi(floori(100.0 * tick / target), 0, 99)}


func _restore_standard_slot() -> void:
	var saved := StandardArchive.load_run()
	if saved.accepted:
		saved = await _standard_journal.restore(self, saved.record)
	_standard_restore_queued = false
	standard_restore_finished.emit(saved)

func _submit_standard_replay_intent(intent: Dictionary) -> Dictionary:
	_standard_replay_intent = intent
	var result := submit_intent(intent)
	_standard_replay_intent = {}
	return result

func _ready() -> void:
	_v076_production_required = (
		_v076_kernel != null
		or _v076_eta_owner != null
		or _v076_production_adapter != null
		or _v076_private_direct_action_owner != null
	)
	var telemetry_binding := _runtime_owner.call(
		"bind_combat_telemetry_service",
		_combat_telemetry
	) as Dictionary
	var combat_binding := _runtime_owner.call(
		"bind_combat_owner",
		_combat_owner
	) as Dictionary
	if (
		not bool(telemetry_binding.get("accepted", false))
		or not bool(combat_binding.get("accepted", false))
	):
		push_error("V075 runtime composition binding failed")
		return
	if _v076_production_required:
		if _v076_production_adapter == null \
				or not _v076_production_adapter.has_method("bind_runtime_owner"):
			_v076_production_configuration_failure_count += 1
			push_error("V076 production adapter binding surface missing")
			return
		var adapter_binding := _v076_production_adapter.call(
			"bind_runtime_owner",
			_runtime_owner
		) as Dictionary
		if not bool(adapter_binding.get("accepted", false)):
			_v076_production_configuration_failure_count += 1
			push_error("V076 production adapter binding failed")
			return
		var monster_binding := _runtime_owner.call(
			"bind_v076_monster_production_adapter",
			_v076_production_adapter
		) as Dictionary
		if not bool(monster_binding.get("accepted", false)):
			_v076_production_configuration_failure_count += 1
			push_error("V076 Monster production adapter binding failed")
			return
		var terminal_drain_binding := _runtime_owner.call(
			"bind_terminal_drain_port",
			self
		) as Dictionary
		if not bool(terminal_drain_binding.get("accepted", false)):
			_v076_production_configuration_failure_count += 1
			push_error("V076 terminal drain observation binding failed")
			return
	var projection_port_binding := _runtime_owner.call(
		"bind_v076_projection_publication_port", self
	) as Dictionary
	if not bool(projection_port_binding.get("accepted", false)):
		push_error("V076 projection publication port binding failed")
		return
	_runtime_owner.connect("map_projection_capture_ready", _on_v076_projection_capture_ready)
	_v076_projection_consumer = _runtime_owner.call("combat_presentation_consumer") as Node
	if not is_instance_valid(_v076_projection_consumer) or not _v076_projection_consumer.has_signal("presentation_cue_ready"):
		push_error("V076 actual combat cue producer missing")
		return
	_v076_projection_consumer.connect("presentation_cue_ready", _on_v076_combat_presentation_cue_ready)
	_runtime_owner.state_changed.connect(_on_runtime_state_changed)
	_runtime_owner.final_settlement_committed.connect(
		_on_final_settlement_committed
	)
	_runtime_owner.runtime_fault.connect(_on_runtime_fault)
	_runtime_owner.resolution_presented.connect(
		_on_public_resolution_presented
	)
	_runtime_owner.playtest_observation_ready.connect(
		_on_playtest_observation_ready
	)
	if _runtime_owner.has_signal(
		"deck_lifecycle_presentation_receipt_ready"
	):
		_runtime_owner.connect(
			"deck_lifecycle_presentation_receipt_ready",
			_on_deck_lifecycle_presentation_receipt_ready
		)
	if _runtime_owner.has_signal("track_presentation_receipt_ready"):
		_runtime_owner.connect(
			"track_presentation_receipt_ready",
			_on_track_presentation_receipt_ready
		)
	var pacing_binding := _runtime_owner.call(
		"set_playtest_pace_multiplier",
		_effective_playtest_pace_multiplier
	) as Dictionary
	if not bool(pacing_binding.get("accepted", false)):
		push_error("V075 runtime pacing binding failed")
		return
	_composition_ready = true


func submit_intent(intent: Dictionary) -> Dictionary:
	if _standard_restore_queued and not is_same(intent, _standard_replay_intent):
		return {"accepted": false, "reason_code": "standard_restore_in_progress"}
	var incoming_id := str(intent.get("intent_id", "")).strip_edges()
	var incoming_kind := str(intent.get("intent_kind", ""))
	var private_skill := incoming_kind.strip_edges() == PRIVATE_SKILL_INTENT_KIND
	var manual_macro_failed := not _v076_manual_macro_fault.is_empty()
	var projection_only_failed := not _v076_projection_barrier_fault.is_empty() \
		and _v076_ai_pending_fault.is_empty() and not manual_macro_failed
	var repeats_retained_macro := (manual_macro_failed or projection_only_failed) \
		and incoming_id == str(_v076_manual_macro_intent.get("intent_id", "")).strip_edges()
	# A publication fault must not replace a terminal receipt still in the FIFO.
	var repeats_frozen_intent := projection_only_failed and not incoming_id.is_empty() \
		and (repeats_retained_macro or _v076_has_queued_receipt_for_intent(incoming_id, false))
	var incoming_parameters_variant: Variant = intent.get("parameters", {})
	var incoming_parameters: Dictionary = (
		incoming_parameters_variant as Dictionary
		if incoming_parameters_variant is Dictionary
		else {}
	)
	if (
		incoming_id.is_empty()
		or incoming_kind.strip_edges().is_empty()
		or not incoming_parameters_variant is Dictionary
	):
		if (manual_macro_failed or projection_only_failed) and private_skill:
			incoming_kind = PRIVATE_SKILL_INTENT_KIND
		if repeats_frozen_intent or (
			incoming_kind == PRIVATE_SKILL_INTENT_KIND and not incoming_id.is_empty()
			and (repeats_retained_macro or _v076_has_pending_private_skill_intent(incoming_id))
		):
			return _reject(incoming_id, incoming_kind, "typed_intent_identity_invalid")
		return _publish_intent_rejection(
			str(intent.get("intent_id", "")),
			incoming_kind,
			incoming_parameters,
			"typed_intent_identity_invalid",
			projection_only_failed or (manual_macro_failed and private_skill)
		)
	if not _v076_ai_pending_fault.is_empty() and incoming_kind not in ["ui.pending_input.cancel", "ui.pacing.set"]:
		var reason := "pending_tick_failed_requires_review"
		if private_skill:
			if _v076_has_pending_private_skill_intent(incoming_id):
				return _reject(incoming_id, PRIVATE_SKILL_INTENT_KIND, reason)
			return _publish_intent_rejection(
				incoming_id, PRIVATE_SKILL_INTENT_KIND, incoming_parameters, reason, true
			)
		return _publish_receipt(_reject(str(intent.get("intent_id", "")), incoming_kind, reason))
	if incoming_kind == "ui.pending_input.cancel":
		return _cancel_v076_buffered_input(str((intent.get("parameters", {}) as Dictionary).get("intent_id", "")), "mode_cancel")
	if manual_macro_failed or projection_only_failed:
		var reason := "manual_macro_failed_requires_review" if manual_macro_failed else PROJECTION_FAULT_INPUT_REASON
		if repeats_frozen_intent:
			return _reject(incoming_id, incoming_kind.strip_edges(), reason)
		if private_skill:
			if repeats_retained_macro or _v076_has_pending_private_skill_intent(incoming_id):
				return _reject(incoming_id, PRIVATE_SKILL_INTENT_KIND, reason)
			return _publish_intent_rejection(
				incoming_id, PRIVATE_SKILL_INTENT_KIND, incoming_parameters, reason, true
			)
		return _publish_receipt(
			_reject(str(intent.get("intent_id", "")), incoming_kind, reason), projection_only_failed
		)
	if _v076_manual_macro_active:
		if incoming_kind in ["persistence.save", "persistence.continue", "new_game.start"]:
			return _publish_receipt(_reject(str(intent.get("intent_id", "")), incoming_kind, "manual_macro_publication_pending"))
		if str(intent.get("intent_id", "")).strip_edges() == str(_v076_manual_macro_intent.get("intent_id", "")).strip_edges():
			if intent == _v076_manual_macro_intent:
				return _publish_v076_buffered_transport_ack(intent)
			return _publish_receipt(_reject(str(intent.get("intent_id", "")), incoming_kind, "buffered_intent_identity_collision"))
		return _buffer_v076_pending_tick_input(intent)

	if _v076_ai_pending_tick > 0 and incoming_kind in ["persistence.save", "persistence.continue"]:
		return _publish_receipt(_reject(str(intent.get("intent_id", "")), incoming_kind, "tick_consumer_pending"))
	if _v076_ai_pending_tick > 0 and incoming_kind == "new_game.start":
		_cancel_all_v076_buffered_inputs("restart_requested")
	if incoming_kind == "ui.pacing.set" and _v076_military_projection_pacing_hold() \
		and not is_same(intent, _v076_projection_pacing_dispatch_intent):
		return _buffer_v076_pending_tick_input(intent) # Capture this event before applying later pacing.
	if _v076_ai_pending_tick > 0 and str(intent.get("intent_kind", "")) != "ui.pacing.set":
		return _buffer_v076_pending_tick_input(intent)
	var intent_id := incoming_id
	var intent_kind := str(intent.get("intent_kind", "")).strip_edges()
	var parameters := intent.get("parameters", {}) as Dictionary
	if intent_id.is_empty() or intent_kind.is_empty():
		return _publish_intent_rejection(
			intent_id,
			intent_kind,
			parameters,
			"typed_intent_identity_invalid"
		)
	if _v076_projection_barrier_active() and intent_kind != "ui.pacing.set":
		var rejection := _reject(intent_id, intent_kind, "projection_publication_pending")
		rejection["player_message"] = "正在呈现已结算的行动，请稍候再操作"
		# This input rejection changes no authority and cannot extend the FIFO.
		if intent_kind == PRIVATE_SKILL_INTENT_KIND:
			if _v076_has_pending_private_skill_intent(intent_id):
				# A replay cannot replace the original queued input or result.
				return rejection
			return _publish_intent_rejection(
				intent_id, intent_kind, parameters, "projection_publication_pending", true
			)
		return _publish_receipt(rejection)
	if not _v076_failed_genesis_hold_reason.is_empty() or (_new_game_transaction_in_progress and intent_kind != "new_game.start"):
		return _publish_intent_rejection(intent_id, intent_kind, parameters, "v076_failed_genesis_requires_review" if not _v076_failed_genesis_hold_reason.is_empty() else "v075_new_game_transaction_in_progress")
	if not _composition_ready:
		return _publish_intent_rejection(
			intent_id,
			intent_kind,
			parameters,
			"v075_runtime_composition_not_ready"
		)
	var actor_id := str(_runtime_owner.call("local_player_id"))
	var result: Dictionary
	var intent_cursor_before_apply := _intent_sequence
	var record_standard := supports_standard_archive()
	var action_tick := int(_v076_kernel.call("current_tick")) if record_standard and _v076_kernel != null else 0
	match intent_kind:
		"map.preview":
			result = _preview_map(parameters)
		"new_game.start":
			result = _start_new_game(parameters)
		"track.acquire":
			result = _runtime_owner.call(
				"acquire_track_item",
				actor_id,
				str(parameters.get("source_instance_id", ""))
			) as Dictionary
		"track.set_stance":
			result = _runtime_owner.call(
				"set_track_stance",
				actor_id,
				str(parameters.get("increase_color", "")),
				str(parameters.get("decrease_color", "")),
				intent_id
			) as Dictionary
		"card.queue":
			result = _runtime_owner.call(
				"queue_card_action",
				actor_id,
				str(parameters.get("card_instance_id", "")),
				str(parameters.get("target_slot_id", "")),
				parameters.get("target_binding", {}) as Dictionary
			) as Dictionary
		"commodity.queue":
			# UI submits identifiers only. RuntimeOwner authors and revalidates the
			# Native/Facility binding; commodity still uses one ordinary batch slot.
			result = _runtime_owner.call(
				"queue_commodity_install",
				actor_id,
				str(parameters.get("card_instance_id", "")),
				str(parameters.get("target_slot_id", "")),
				str(parameters.get("commodity_mode", ""))
			) as Dictionary
		"merge.commodity":
			result = _runtime_owner.call(
				"merge_commodity_pair",
				actor_id,
				str(parameters.get("left_instance_id", "")),
				str(parameters.get("right_instance_id", ""))
			) as Dictionary
		"queue.reorder":
			result = _runtime_owner.call(
				"reorder_queued_action",
				actor_id,
				int(parameters.get("from_index", -1)),
				int(parameters.get("to_index", -1))
			) as Dictionary
		"queue.remove":
			result = _runtime_owner.call(
				"remove_queued_action",
				actor_id,
				str(parameters.get("action_id", ""))
			) as Dictionary
		"submission.lock":
			result = _runtime_owner.call(
				"lock_player_submission",
				actor_id
			) as Dictionary
		"merge.normal":
			result = _runtime_owner.call(
				"merge_normal_pair",
				actor_id,
				str(parameters.get("left_instance_id", "")),
				str(parameters.get("right_instance_id", ""))
			) as Dictionary
		"maintenance.finish":
			if _v076_manual_macro_enabled:
				var pending_manual := _try_begin_v076_manual_macro(intent, actor_id)
				if not pending_manual.is_empty():
					return pending_manual
			result = _runtime_owner.call(
				"finish_maintenance",
				actor_id
			) as Dictionary
		"ui.pacing.set":
			result = _set_playtest_pacing(
				int(parameters.get("multiplier", -1))
			)
		"ui.pacing.fast_forward_next_decision":
			result = _start_fast_forward_to_next_decision(parameters)
		"sample.accelerate":
			result = _runtime_owner.call(
				"run_accelerated_until_settled",
				int(parameters.get("max_steps", 2000))
			) as Dictionary
		PRIVATE_SKILL_INTENT_KIND:
			_private_skill_submit_count += 1
			result = _runtime_owner.call(
				"request_private_monster_skill",
				actor_id,
				parameters
			) as Dictionary
		"combat.military_mission.select":
			result = _submit_v076_production_military_action(
				intent_id,
				actor_id,
				parameters
			)
		"persistence.save":
			result = _standard_journal.capture(self, parameters.get("view", {})) if record_standard else _ruleset_owner.call("request_save", intent_id)
		"persistence.continue":
			if record_standard and runtime_phase() == "idle" and standard_slot_exists():
				_standard_restore_queued = true
				_restore_standard_slot.call_deferred()
				result = {"accepted": true, "reason_code": "standard_restore_requested"}
			else:
				result = _ruleset_owner.call("request_load", intent_id)
		_:
			result = _reject(
				intent_id,
				intent_kind,
				"typed_intent_kind_unsupported"
			)
	if record_standard:
		_standard_journal.observe(self, intent, action_tick, result, intent_cursor_before_apply)
	if intent_kind == PRIVATE_SKILL_INTENT_KIND:
		return _publish_owner_private_receipt(
			_bind_owner_private_skill_receipt(
				intent_id,
				intent_kind,
				actor_id,
				parameters,
				result
			)
		)
	if intent_kind == V076_PRODUCTION_MILITARY_INTENT_KIND:
		var military_ack_started_usec: int = Time.get_ticks_usec() if _v076_boundary_leaf_profile_enabled else 0
		var military_receipt := _publish_owner_private_military_receipt(
			intent_id,
			actor_id,
			result
		)
		if _v076_boundary_leaf_profile_enabled:
			_record_combat_frame_performance("military_submit_ack", Time.get_ticks_usec() - military_ack_started_usec)
		return military_receipt
	return _publish_receipt(_bind_receipt(intent_id, intent_kind, result))


func _submit_v076_production_military_action(
	intent_id: String,
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	if not _v076_production_required or not _v076_production_ready:
		return _reject_action_result(
			"v076_production_military_direct_action_not_ready"
		)
	var military_authorize_started_usec: int = Time.get_ticks_usec() if _v076_boundary_leaf_profile_enabled else 0
	var bundle_result := _runtime_owner.call(
		"authorize_v076_production_military_bundle",
		actor_id,
		parameters
	) as Dictionary
	if _v076_boundary_leaf_profile_enabled:
		_record_combat_frame_performance("military_submit_authorize", Time.get_ticks_usec() - military_authorize_started_usec)
	if not bool(bundle_result.get("accepted", false)):
		return _reject_action_result(str(bundle_result.get(
			"reason_code",
			"v076_production_military_authorization_rejected"
		)))
	var bundle := bundle_result.get("bundle", {}) as Dictionary
	var submission_id := "v076.production.military.%s" % intent_id
	var military_request_started_usec: int = Time.get_ticks_usec() if _v076_boundary_leaf_profile_enabled else 0
	var request_result := _runtime_owner.call(
		"build_v076_production_military_request",
		actor_id,
		submission_id,
		parameters,
		bundle
	) as Dictionary
	if _v076_boundary_leaf_profile_enabled:
		_record_combat_frame_performance("military_submit_request", Time.get_ticks_usec() - military_request_started_usec)
	if not bool(request_result.get("accepted", false)):
		return _reject_action_result(str(request_result.get(
			"reason",
			"v076_production_military_request_rejected"
		)))
	var military_input_started_usec: int = Time.get_ticks_usec() if _v076_boundary_leaf_profile_enabled else 0
	var submitted := _v076_private_direct_action_owner.call(
		"submit_private_military_direct_action",
		bundle,
		request_result.get("request", {}) as Dictionary
	) as Dictionary
	if _v076_boundary_leaf_profile_enabled:
		_record_combat_frame_performance("military_submit_input", Time.get_ticks_usec() - military_input_started_usec)
	if not bool(submitted.get("accepted", false)):
		return _reject_action_result(str(submitted.get(
			"reason",
			"v076_production_military_submission_rejected"
		)))
	var result := submitted.duplicate(true)
	_v076_military_actor_by_submission[submission_id] = actor_id
	result["reason_code"] = "v076_production_military_direct_action_submitted"
	result["submission_id"] = submission_id
	return result


func submit_v076_ai_military_direct_action(source_owner: Node, actor_id: String, parameters: Dictionary) -> Dictionary:
	if not Thread.is_main_thread() or not _composition_ready \
		or not is_instance_valid(source_owner) or source_owner != _runtime_owner \
		or source_owner.get_parent() != self or source_owner.get_script() != PlayerMapReadOwner \
		or source_owner.get("_v076_projection_port") != self \
		or not bool(source_owner.get("_v076_world_time_enabled")) \
		or str(source_owner.get("_phase")) != "submission" \
		or not bool(source_owner.get("_ai_submission_started")) \
		or (actor_id == str(source_owner.call("local_player_id")) and not bool(source_owner.get("_automate_local_human"))):
		return _reject_action_result("v076_ai_military_private_consumer_invalid")
	# Preserve Flow issuance order; later public source/effect IDs contain only
	# this opaque hash. Private actor/card identities remain hash inputs only.
	_intent_sequence += 1
	var opaque_id := JSON.stringify({
		"schema": "V076AIMilitaryPrivateInputIdentityV1",
		"match_id": str(source_owner.get("_match_id")),
		"tick": int(source_owner.get("_v076_last_committed_tick")),
		"batch": int(source_owner.get("_batch_number")),
		"actor_id": actor_id,
		"source_instance_id": str(parameters.get("card_instance_id", "")),
		"intent_sequence": _intent_sequence,
	}).sha256_text()
	return _submit_v076_production_military_action("ai.military.%s" % opaque_id, actor_id, parameters)


func _v076_military_submission_actor(submission_id: String) -> String:
	# Unknown IDs fail closed; settlement must never borrow the human actor.
	return str(_v076_military_actor_by_submission.get(submission_id, ""))


func _reject_action_result(reason_code: String) -> Dictionary:
	return {"accepted": false, "reason_code": reason_code}


func issue_intent(intent_kind: String, parameters: Dictionary = {}) -> Dictionary:
	if _standard_restore_queued:
		return {} # The menu is loading; fresh input cannot consume simulation identities.
	_intent_sequence += 1
	if not _standard_journal.genesis.is_empty() and _v076_kernel != null:
		_standard_journal.observe_issue(_v076_kernel.call("current_tick"), _intent_sequence)
	if intent_kind == PRIVATE_SKILL_INTENT_KIND:
		_private_skill_issue_count += 1
	return {
		"schema": "V075ApplicationIntentV1",
		"intent_id": "intent.v075.sample.%06d" % _intent_sequence,
		"intent_kind": intent_kind,
		"ruleset_id": RULESET_ID,
		"parameters": parameters.duplicate(true),
	}


func pacing_snapshot() -> Dictionary:
	var human_decision := _human_decision_snapshot()
	return {
		"schema": "V076PlaytestPaceStateV1",
		"multiplier": _playtest_pace_multiplier,
		"effective_multiplier": _effective_playtest_pace_multiplier,
		"fast_forward_active": _fast_forward_active,
		"fast_forward_available": (
			_composition_ready
			and bool(human_decision.get("match_started", false))
			and not bool(human_decision.get("decision_required", false))
			and not bool(human_decision.get("terminal", false))
		),
		"human_decision_required": bool(
			human_decision.get("decision_required", false)
		),
		"human_decision_reason_code": str(
			human_decision.get("reason_code", "no_human_decision")
		),
		"mode_count": PLAYTEST_PACE_MULTIPLIERS.size(),
		"logical_kernel_tick_hz": 20,
		"changes_authority_tick_order": false,
		"changes_rng_order": false,
		"changes_rule_duration_ticks": false,
		"injects_authority_state": false,
		"simulation_clock_owner_count_delta": 0,
	}


func _set_playtest_pacing(multiplier: int) -> Dictionary:
	if multiplier not in PLAYTEST_PACE_MULTIPLIERS:
		return _reject_action_result("playtest_pace_multiplier_invalid")
	_fast_forward_active = false
	var runtime_result := _runtime_owner.call(
		"set_playtest_pace_multiplier",
		multiplier
	) as Dictionary
	if not bool(runtime_result.get("accepted", false)):
		return _reject_action_result(str(runtime_result.get(
			"reason_code",
			"runtime_playtest_pace_rejected"
		)))
	_playtest_pace_multiplier = multiplier
	_effective_playtest_pace_multiplier = multiplier
	_playtest_pace_change_count += 1
	# Pause/resume changes only the existing pace owner; no Kernel input or
	# partial snapshot is published while the presentation FIFO is pending.
	var state := pacing_snapshot()
	pacing_state_changed.emit(state.duplicate(true))
	return {
		"accepted": true,
		"reason_code": "playtest_pace_applied",
		"pacing": state,
	}


func _start_fast_forward_to_next_decision(
	parameters: Dictionary
) -> Dictionary:
	for field_name in [
		"human_confirmation_open",
		"purchase_confirmation_open",
		"target_selection_open",
		"coach_open",
		"combat_intervention_open",
	]:
		if (
			not bool(parameters.get("ui_gate_attested", false))
			or bool(parameters.get(field_name, true))
		):
			return _reject_action_result(
				"fast_forward_human_surface_open"
			)
	var human_decision := _human_decision_snapshot()
	if not bool(human_decision.get("match_started", false)):
		return _reject_action_result("fast_forward_match_not_started")
	if bool(human_decision.get("terminal", false)):
		return _reject_action_result("fast_forward_match_terminal")
	if bool(human_decision.get("decision_required", false)):
		return _reject_action_result("fast_forward_human_decision_required")
	if _fast_forward_active:
		return {
			"accepted": true,
			"reason_code": "fast_forward_already_active",
			"pacing": pacing_snapshot(),
		}
	var runtime_result := _runtime_owner.call(
		"set_playtest_pace_multiplier",
		FAST_FORWARD_PLAYTEST_PACE_MULTIPLIER
	) as Dictionary
	if not bool(runtime_result.get("accepted", false)):
		return _reject_action_result(str(runtime_result.get(
			"reason_code",
			"runtime_fast_forward_rejected"
		)))
	_fast_forward_active = true
	_effective_playtest_pace_multiplier = FAST_FORWARD_PLAYTEST_PACE_MULTIPLIER
	_fast_forward_request_count += 1
	var state := pacing_snapshot()
	pacing_state_changed.emit(state.duplicate(true))
	return {
		"accepted": true,
		"reason_code": "fast_forward_to_next_decision_started",
		"pacing": state,
	}


func _human_decision_snapshot() -> Dictionary:
	if (
		_runtime_owner == null
		or not is_instance_valid(_runtime_owner)
		or not _runtime_owner.has_method("human_decision_snapshot")
	):
		return {
			"match_started": false,
			"decision_required": false,
			"terminal": false,
			"reason_code": "human_decision_source_unavailable",
		}
	return _runtime_owner.call("human_decision_snapshot") as Dictionary


func _human_decision_signature(snapshot: Dictionary) -> String:
	return "%s|%s|%s|%s" % [
		str(snapshot.get("match_started", false)),
		str(snapshot.get("phase", "idle")),
		str(snapshot.get("decision_required", false)),
		str(snapshot.get("terminal", false)),
	]


func _publish_pacing_state_if_decision_changed(completed_publication_wait: bool = false) -> void:
	var decision := _human_decision_snapshot()
	var signature := _human_decision_signature(decision)
	if signature == _last_human_decision_signature:
		return
	_last_human_decision_signature = signature
	if _fast_forward_active and bool(decision.get("decision_required", false)):
		_stop_fast_forward_for_human_decision()
		return
	if completed_publication_wait and _normal_submission_decision(decision):
		# Unspent time from the preceding phase must not spend a newly opened
		# player's decision window. Fresh 1x time still advances it normally.
		_hold_v076_pending_for_human_decision()
	if _v076_manual_macro_capturing_pacing():
		_v076_projection_fifo.append({"kind": "pacing", "payload": pacing_snapshot()})
	else:
		pacing_state_changed.emit(pacing_snapshot())


func _stop_fast_forward_for_human_decision() -> void:
	if not _fast_forward_active:
		return
	_fast_forward_active = false
	_effective_playtest_pace_multiplier = _playtest_pace_multiplier
	var restored := _runtime_owner.call(
		"set_playtest_pace_multiplier",
		_playtest_pace_multiplier
	) as Dictionary
	if not bool(restored.get("accepted", false)):
		push_error("V075 runtime pacing restore failed")
		return
	# Tentative UX policy: accelerated input already earned before this human
	# decision is held, not thrown away. Fresh normal-pace input may advance the
	# decision; this held input returns after the decision is no longer required.
	_hold_v076_pending_for_human_decision()
	_fast_forward_decision_stop_count += 1
	if _v076_projection_fifo.is_empty():
		pacing_state_changed.emit(pacing_snapshot())
	else:
		# The stop/rehold itself is synchronous. Its display follows the already
		# captured events so a newer decision does not leap an older projection.
		_v076_projection_fifo.append({"kind": "pacing", "payload": pacing_snapshot()})


func _ensure_v076_production_configuration(seed_value: int) -> Dictionary:
	if not _v076_production_required:
		return {"accepted": true, "reason_code": "v076_production_not_present"}
	if _v076_production_ready:
		if seed_value != _v076_production_seed:
			return _reject_action_result(
				"v076_production_kernel_seed_reconfiguration_forbidden"
			)
		return {"accepted": true, "reason_code": "v076_production_ready"}
	if (
		_v076_kernel == null
		or _v076_eta_owner == null
		or _v076_private_direct_action_owner == null
		or _v076_production_adapter == null
	):
		_v076_production_configuration_failure_count += 1
		return _reject_action_result("v076_production_dependency_missing")
	var kernel_config := _v076_kernel.call("configure", seed_value) as Dictionary
	if not bool(kernel_config.get("accepted", false)):
		_v076_production_configuration_failure_count += 1
		return _reject_action_result(str(kernel_config.get(
			"reason",
			"v076_production_kernel_configuration_rejected"
		)))
	var profile_authority := ProfileCatalog.new()
	var eta_config := _v076_eta_owner.call(
		"configure",
		profile_authority
	) as Dictionary
	if not bool(eta_config.get("accepted", false)):
		_v076_production_configuration_failure_count += 1
		return _reject_action_result(str(eta_config.get(
			"reason",
			"v076_production_eta_configuration_rejected"
		)))
	var direct_config := _v076_private_direct_action_owner.call(
		"configure_dependencies",
		_v076_kernel,
		_v076_production_adapter,
		_v076_production_adapter,
		_v076_production_adapter,
		_v076_production_adapter,
		profile_authority,
		_v076_eta_owner,
		_runtime_owner,
		_v076_production_adapter
	) as Dictionary
	if not bool(direct_config.get("accepted", false)):
		_v076_production_configuration_failure_count += 1
		return _reject_action_result(str(direct_config.get(
			"reason",
			"v076_production_direct_action_configuration_rejected"
		)))
	_clear_v076_retained_elapsed("production_configured")
	_v076_military_actor_by_submission.clear()
	_v076_production_seed = seed_value
	_v076_production_ready = true
	return {
		"accepted": true,
		"reason_code": "v076_production_configuration_ready",
		"seed": seed_value,
		"kernel_owner": "V076DeterministicKernel",
		"direct_action_owner": "V076PrivateDirectActionInputOwnerV1",
	}


func terminal_drain_snapshot() -> Dictionary:
	if (
		not _v076_production_ready
		or not is_instance_valid(_v076_kernel)
		or not is_instance_valid(_v076_private_direct_action_owner)
	):
		return {
			"valid": false,
			"reason_code": "terminal_drain_dependencies_not_ready",
		}
	# OFF preserves the original diagnostic query; ON reads the same native
	# clock/domain fields without constructing unused complete debug witnesses.
	var kernel_debug := _v076_kernel.call(
		"authority_clock_identity_snapshot"
		if OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_TERMINAL_CLOCK_IDENTITY") == "1"
		else "debug_snapshot"
	) as Dictionary
	var direct_debug := _v076_private_direct_action_owner.call(
		"debug_snapshot"
	) as Dictionary
	var direct_drain := _v076_private_direct_action_owner.call(
		"terminal_drain_snapshot"
	) as Dictionary
	var direct_domain_id := str(direct_debug.get("domain_id", ""))
	var kernel_pending := _v076_kernel.call(
		"pending_command_observation", direct_domain_id
	) as Dictionary
	var monster_drain := _v076_production_adapter.call("monster_terminal_drain_snapshot") as Dictionary
	var monster_shape_valid: bool = typeof(monster_drain.get("valid")) == TYPE_BOOL and monster_drain.get("valid") == true and typeof(monster_drain.get("drained")) == TYPE_BOOL and typeof(monster_drain.get("domain_id")) == TYPE_STRING and monster_drain.get("domain_id") == "monster.l1.move" and typeof(monster_drain.get("current_tick")) == TYPE_INT
	for key in ["pending_command_count", "moving_count", "unconsumed_terminal_receipt_count"]:
		monster_shape_valid = monster_shape_valid and typeof(monster_drain.get(key)) == TYPE_INT and int(monster_drain.get(key, -1)) >= 0
	if monster_shape_valid:
		monster_shape_valid = monster_drain["drained"] == (monster_drain["pending_command_count"] == 0 and monster_drain["moving_count"] == 0 and monster_drain["unconsumed_terminal_receipt_count"] == 0)
	if not monster_shape_valid:
		return {"valid": false, "reason_code": "terminal_monster_observation_invalid"}
	var pending_direct_command_count := int(
		kernel_pending.get("pending_command_count", -1)
	)
	var unresolved_action_ids := direct_drain.get(
		"unresolved_action_ids",
		[]
	) as Array
	var valid := (
		int(kernel_debug.get("domain_count", 0)) > 0
		and bool(direct_debug.get("configured", false))
		and bool(direct_drain.get("valid", false))
		and bool(kernel_pending.get("valid", false))
		and str(kernel_pending.get("domain_id", "")) == direct_domain_id
		and int(kernel_pending.get("current_tick", -1)) == int(kernel_debug.get("current_tick", -2))
		and pending_direct_command_count >= 0
		and monster_shape_valid
		and int(monster_drain.get("current_tick", -1)) == int(kernel_debug.get("current_tick", -2))
		and not direct_domain_id.is_empty()
	)
	return {
		"schema": "V076CompleteMajorRoundTerminalDrainSnapshotV1",
		"valid": valid,
		"drained": (
			valid
			and pending_direct_command_count == 0
			and bool(monster_drain.get("drained", false))
			and unresolved_action_ids.is_empty()
		),
		"current_tick": int(kernel_debug.get("current_tick", -1)),
		"pending_command_count": pending_direct_command_count + int(monster_drain.get("pending_command_count", 0)),
		"direct_pending_command_count": pending_direct_command_count,
		"monster_drain": monster_drain.duplicate(true),
		"unresolved_action_count": unresolved_action_ids.size(),
		"unresolved_action_ids": unresolved_action_ids.duplicate(),
		"public_batch_complete": str(_runtime_owner.call("phase")) in [
			"terminal_draining",
			"settled",
		],
		"writes_gameplay_authority": false,
	}


var _v076_projection_observer_timing_depth := 0

var _v076_boundary_leaf_profile_enabled: bool = OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE") == "1"

var _combat_frame_performance: Dictionary = {
	# Primitive diagnostic timing only; excluded from authority witnesses.
	"military_submit_authorize": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"military_submit_request": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"military_submit_input": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"military_submit_ack": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_observers": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_fifo_prefetch": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_fifo_poll": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_fifo_poll_ready_worker": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_fifo_poll_ready_fallback": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_fifo_poll_pending": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_fifo_poll_invalid": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_snapshot_copy": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"projection_fifo_tail": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"pacing_observer_refresh": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"composition_debug_snapshot": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"composition_debug_snapshot_during_projection": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"composition_runtime_debug_source_during_projection": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"kernel_qualification": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"kernel_advance": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"kernel_excluding_tick_callback": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"tick_callback": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"runtime_consume": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"tick_monster_receipt_drain": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"tick_private_settle_ready": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"tick_private_withdrawal_query": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"tick_private_withdrawal_settle": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"tick_owner_private_ack_emit": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"tick_kernel_ack": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
}


func _record_combat_frame_performance(section: String, elapsed_usec: int) -> void:
	var row := _combat_frame_performance[section] as Dictionary
	row["count"] = int(row["count"]) + 1
	row["total_usec"] = int(row["total_usec"]) + elapsed_usec
	row["last_usec"] = elapsed_usec
	row["max_usec"] = maxi(int(row["max_usec"]), elapsed_usec)


func combat_frame_performance_snapshot() -> Dictionary:
	# Constant-size read-only timing; authority witnesses deliberately exclude it.
	return _combat_frame_performance.duplicate(true)


func retained_elapsed_snapshot() -> Dictionary:
	# Constant-size diagnostics; these fields are not authority state.
	return {
		"pending_elapsed_us": _v076_pending_elapsed_us,
		"decision_held_elapsed_us": _v076_decision_held_elapsed_us,
		"gated_pending_elapsed_us": _v076_gated_pending_elapsed_us,
		"render_advance_budget_usec": V076_RENDER_ADVANCE_BUDGET_USEC,
		"render_budget_yield_count": _v076_render_budget_yield_count,
		"last_clear_reason": _v076_retained_elapsed_clear_reason,
	}


func _clear_v076_retained_elapsed(reason: String) -> void:
	_v076_pending_elapsed_us = 0
	_v076_decision_held_elapsed_us = 0
	_v076_gated_pending_elapsed_us = 0
	_v076_render_budget_yield_count = 0
	_v076_retained_elapsed_clear_reason = reason


func _normal_submission_decision(decision: Dictionary) -> bool:
	return _effective_playtest_pace_multiplier == 1 and decision.get("phase") == "submission" and bool(decision.get("decision_required", false))


func _retain_v076_pending_tick_elapsed(delta: float) -> void:
	if _effective_playtest_pace_multiplier == 0:
		return
	var elapsed_us := maxi(0, int(round(delta * float(_effective_playtest_pace_multiplier) * 1_000_000.0)))
	# Official input waits for this consumer to acknowledge its tick. Hold
	# only time earned during that wait while a local submission is open.
	if _normal_submission_decision(_human_decision_snapshot()):
		_v076_decision_held_elapsed_us += elapsed_us
	else:
		_v076_pending_elapsed_us += elapsed_us


func _hold_v076_pending_for_human_decision() -> void:
	if _v076_manual_macro_capturing_pacing():
		_v076_decision_held_elapsed_us += _v076_projection_barrier_elapsed_us
		_v076_projection_barrier_elapsed_us = 0
	_v076_decision_held_elapsed_us += _v076_pending_elapsed_us
	_v076_pending_elapsed_us = 0
	_v076_gated_pending_elapsed_us = 0


func _rehold_v076_released_decision_elapsed() -> void:
	_v076_decision_held_elapsed_us += _v076_gated_pending_elapsed_us
	_v076_pending_elapsed_us -= _v076_gated_pending_elapsed_us
	_v076_gated_pending_elapsed_us = 0



func _v076_manual_macro_capturing_pacing() -> bool:
	return _v076_manual_macro_active and _v076_manual_macro_authority_pending \
		and _v076_projection_capture_active and _v076_manual_macro_pacing_at_capture

func _try_begin_v076_manual_macro(intent: Dictionary, actor_id: String) -> Dictionary:
	_v076_manual_macro_intent = intent.duplicate(true)
	var admitted: Dictionary = _runtime_owner.call("begin_v076_manual_macro_boundary",
		self, str(intent.get("intent_id", "")).strip_edges(), actor_id) as Dictionary
	if bool(admitted.get("legacy_fallback", false)):
		_v076_manual_macro_intent = {}
		return {}
	if not bool(admitted.get("admitted", false)):
		_v076_manual_macro_intent = {}
		return _publish_receipt(_reject(str(intent.get("intent_id", "")),
			"maintenance.finish", str(admitted.get("reason_code", "manual_admission_failed"))))
	_v076_manual_macro_pacing_at_capture = not _v076_bounded_ui_port_valid()
	_v076_manual_macro_active = true
	_v076_manual_macro_authority_pending = true
	_v076_projection_capture_active = true
	return _publish_v076_buffered_transport_ack(intent)

func _process_v076_manual_macro(delta: float) -> void:
	if not _v076_manual_macro_fault.is_empty() or not _v076_projection_barrier_fault.is_empty():
		return
	if _effective_playtest_pace_multiplier > 0 and str(_runtime_owner.call("phase")) not in ["settled", "failed"]:
		_v076_projection_barrier_elapsed_us += maxi(0, int(round(delta * float(_effective_playtest_pace_multiplier) * 1_000_000.0)))
	if _v076_manual_macro_authority_pending:
		var resumed: Dictionary = _runtime_owner.call("resume_v076_manual_macro_boundary", self) as Dictionary
		match str(resumed.get("status", "")):
			"pending":
				return
			"complete":
				var taken: Dictionary = _runtime_owner.call("take_v076_manual_macro_boundary_receipt", self) as Dictionary
				if not bool(taken.get("available", false)) or not taken.get("result") is Dictionary:
					_fail_v076_manual_macro("manual_original_receipt_missing")
					return
				_v076_manual_macro_official_ack = true
				_publish_receipt(_bind_receipt(str(_v076_manual_macro_intent["intent_id"]).strip_edges(),
					"maintenance.finish", taken["result"] as Dictionary))
				_v076_manual_macro_official_ack = false
				var ended: Dictionary = _runtime_owner.call("end_v076_projection_capture", self) as Dictionary
				if not bool(ended.get("accepted", false)):
					_fail_v076_manual_macro(str(ended.get("reason_code", "manual_capture_end_failed")))
					return
				_v076_projection_capture_active = false
				_v076_manual_macro_authority_pending = false
				return
			_:
				_fail_v076_manual_macro(str(resumed.get("reason_code", "manual_resume_failed")))
				return
	_drain_one_v076_projection_event()
	if not _v076_projection_capture_active and _v076_projection_fifo.is_empty() and _v076_projection_barrier_fault.is_empty():
		var released: Dictionary = _runtime_owner.call("release_v076_manual_macro_boundary_after_fifo", self) as Dictionary
		if not bool(released.get("accepted", false)):
			_fail_v076_manual_macro(str(released.get("reason_code", "manual_fifo_release_failed")))
			return
		_v076_manual_macro_active = false
		_v076_manual_macro_pacing_at_capture = false
		_v076_manual_macro_intent = {}

func _fail_v076_manual_macro(reason: String) -> void:
	if not _v076_manual_macro_fault.is_empty():
		return
	_v076_manual_macro_fault = reason if not reason.is_empty() else "manual_macro_failed"
	_cancel_all_v076_buffered_inputs("manual_macro_fault")
	_fail_v076_projection_barrier(_v076_manual_macro_fault)


func _process(delta: float) -> void:
	if _v076_manual_macro_active:
		_process_v076_manual_macro(delta)
		return
	if not _v076_ai_pending_fault.is_empty():
		return # Failed authority is retained for diagnosis; never resume or publish it.
	if _v076_ai_pending_tick > 0:
		# Existing animation Nodes keep rendering; no projection/FIFO event may
		# publish partial consumer state and no authority input may be accepted.
		_retain_v076_pending_tick_elapsed(delta)
		# Several cheap cursor steps may share this render's existing soft budget.
		# The unchanged indivisible authority transaction may exceed the budget;
		# never claim that this budget can interrupt it or accept another Tick.
		var pending_frame_started_usec := Time.get_ticks_usec()
		while _v076_ai_pending_tick > 0 and _v076_ai_pending_fault.is_empty():
			var resumed := _v076_kernel.call("resume_pending_tick_consumer", Callable(self, "_on_v076_tick_committed"), _v076_ai_pending_tick, _v076_ai_pending_nonce) as Dictionary
			if not bool(resumed.get("accepted", false)):
				_fail_v076_pending_submission(str(resumed.get("reason", "pending_tick_resume_failed")))
				return
			_v076_ai_pending_nonce = int(resumed.get("pending_nonce", _v076_ai_pending_nonce))
			if (_v076_private_tick_active and (_v076_private_waiting_for_plan or (_v076_private_runtime_ai_lane and bool(_runtime_owner.call("v076_private_skill_facility_plan_waiting"))))) or (_v076_batch_runtime_active and bool(_runtime_owner.call("v076_batch_maintenance_waiting_for_plan"))):
				break # Poll a waiting pure job once per render, never spin the nonce.
			if Time.get_ticks_usec() - pending_frame_started_usec >= V076_RENDER_ADVANCE_BUDGET_USEC:
				break
		return
	# Presentation must drain even after authority becomes terminal. Elapsed
	# input is pace-scaled ONCE and retained without advancing another tick.
	if _v076_projection_barrier_active():
		if _v076_projection_barrier_fault.is_empty():
			if _effective_playtest_pace_multiplier > 0 and str(_runtime_owner.call("phase")) not in ["settled", "failed"]:
				_v076_projection_barrier_elapsed_us += maxi(0, int(round(delta * float(_effective_playtest_pace_multiplier) * 1_000_000.0)))
			_drain_one_v076_projection_event()
		return
	if str(_runtime_owner.call("phase")) in ["settled", "failed"]:
		_clear_v076_retained_elapsed("terminal_phase")
		return
	if not _v076_production_ready or not _v076_monster_production_ready:
		return
	if not _v076_ai_buffered_inputs.is_empty():
		var buffered: Dictionary = _v076_ai_buffered_inputs.pop_front()
		# Revalidate through the unchanged official intake after ACK+publication,
		# before the next Tick. A transport enqueue is never an accepted action.
		submit_intent(buffered)
		return
	var frame_started_usec := Time.get_ticks_usec()
	if (
		_fast_forward_active
		and bool(_human_decision_snapshot().get("decision_required", false))
	):
		_stop_fast_forward_for_human_decision()
	elif (
		_v076_gated_pending_elapsed_us > 0
		and bool(_human_decision_snapshot().get("decision_required", false))
	):
		_rehold_v076_released_decision_elapsed()
	# Pause does not submit pending or held input, or create new elapsed debt.
	if _effective_playtest_pace_multiplier == 0:
		return
	if (
		_v076_decision_held_elapsed_us > 0
		and not bool(_human_decision_snapshot().get("decision_required", false))
	):
		_v076_pending_elapsed_us += _v076_decision_held_elapsed_us
		_v076_gated_pending_elapsed_us += _v076_decision_held_elapsed_us
		_v076_decision_held_elapsed_us = 0
	_v076_pending_elapsed_us += maxi(
		0,
		int(round(
			delta * float(_effective_playtest_pace_multiplier) * 1_000_000.0
		))
	)
	while _v076_pending_elapsed_us > 0:
		if str(_runtime_owner.call("phase")) in ["settled", "failed"]:
			_clear_v076_retained_elapsed("terminal_phase")
			return
		var budget := int(_v076_kernel.call("next_tick_elapsed_input_us"))
		if budget <= 0:
			push_error("V076 production kernel input budget unavailable")
			return
		var chunk := mini(_v076_pending_elapsed_us, budget)
		# advance_elapsed_us synchronously publishes/acks a committed tick. Its
		# callback may hold the remaining input at an FF-to-decision boundary.
		# Remove the in-flight chunk BEFORE calling; it must never be held/replayed,
		# including when a consumer rejects after the kernel already committed it.
		_v076_pending_elapsed_us -= chunk
		_v076_gated_pending_elapsed_us = maxi(
			0, _v076_gated_pending_elapsed_us - chunk
		)
		var callback_before_usec := int((_combat_frame_performance["tick_callback"] as Dictionary)["total_usec"])
		var advance_started_usec := Time.get_ticks_usec()
		# Opt in ONLY this production render source. Existing synchronous
		# advance_ticks/accelerated component APIs keep their original protocol.
		var qualification_started_usec := Time.get_ticks_usec()
		_v076_projection_capture_requested = _v076_map_worker_candidate_enabled
		_v076_ai_tick_pending_requested = _v076_ai_tick_pending_enabled and bool(_runtime_owner.call("can_v076_pend_submission_tick"))
		_v076_private_tick_pending_requested = _v076_private_damage_pending_enabled and _v076_map_worker_candidate_enabled
		_v076_batch_maintenance_requested = _v076_batch_maintenance_pending_enabled and bool(_runtime_owner.call("can_v076_pend_batch_maintenance_tick"))
		_record_combat_frame_performance("kernel_qualification", Time.get_ticks_usec() - qualification_started_usec)
		var advanced: Dictionary
		if _v076_ai_tick_pending_requested or _v076_private_tick_pending_requested or _v076_batch_maintenance_requested:
			advanced = _v076_kernel.call("advance_elapsed_us_with_pending_consumer", chunk, Callable(self, "_on_v076_tick_committed")) as Dictionary
		else:
			advanced = _v076_kernel.call("advance_elapsed_us", chunk) as Dictionary
		_v076_ai_tick_pending_requested = false
		_v076_private_tick_pending_requested = false
		_v076_batch_maintenance_requested = false
		_v076_projection_capture_requested = false
		var advance_elapsed_usec := Time.get_ticks_usec() - advance_started_usec
		var callback_elapsed_usec := int((_combat_frame_performance["tick_callback"] as Dictionary)["total_usec"]) - callback_before_usec
		_record_combat_frame_performance("kernel_advance", advance_elapsed_usec)
		_record_combat_frame_performance("kernel_excluding_tick_callback", maxi(0, advance_elapsed_usec - callback_elapsed_usec))
		if not bool(advanced.get("accepted", false)):
			_clear_v076_retained_elapsed("kernel_advance_failed")
			push_error("V076 production kernel advance failed")
			return
		if str(_runtime_owner.call("phase")) in ["settled", "failed"]:
			_clear_v076_retained_elapsed("terminal_phase")
			return
		if (
			_fast_forward_active
			and bool(_human_decision_snapshot().get("decision_required", false))
		):
			_stop_fast_forward_for_human_decision()
		elif (
			_v076_gated_pending_elapsed_us > 0
			and bool(_human_decision_snapshot().get("decision_required", false))
		):
			_rehold_v076_released_decision_elapsed()
		# Preserve the original FF stop/rehold boundary above BEFORE rendering
		# yields. Already-earned accelerated debt stays held at human decisions.
		if _v076_projection_barrier_active():
			return
		if Time.get_ticks_usec() - frame_started_usec >= V076_RENDER_ADVANCE_BUDGET_USEC:
			if _v076_pending_elapsed_us > 0:
				_v076_render_budget_yield_count += 1
			return

func _on_v076_tick_committed(tick: int) -> void:
	var callback_started_usec := Time.get_ticks_usec()
	if _v076_ai_tick_pending_requested or _v076_private_tick_pending_requested or _v076_batch_maintenance_requested or _v076_ai_pending_tick > 0:
		_on_v076_pending_submission_tick(tick)
		_record_combat_frame_performance("tick_callback", Time.get_ticks_usec() - callback_started_usec)
		return
	if _v076_projection_barrier_active():
		_v076_kernel.call("halt_failed_tick_consumer", "previous_projection_not_published")
		return
	if not _v076_projection_capture_requested:
		_consume_v076_committed_tick_body(tick)
		_record_combat_frame_performance("tick_callback", Time.get_ticks_usec() - callback_started_usec)
		return
	var capture := _runtime_owner.call(
		"begin_v076_projection_capture", self,
		"flow.%s.session.%s" % [str(get_instance_id()), str(_session_sequence)]
	) as Dictionary
	if not bool(capture.get("accepted", false)):
		_v076_kernel.call("halt_failed_tick_consumer", "projection_capture_begin_failed")
		return
	_v076_projection_capture_active = true
	_consume_v076_committed_tick_body(tick)
	# Original synchronous authority consume and ACK have already completed.
	# Only complete, detached presentation is delayed. Never defer Kernel ACK.
	var ended := _runtime_owner.call("end_v076_projection_capture", self) as Dictionary
	_v076_projection_capture_active = false
	if not bool(ended.get("accepted", false)):
		_fail_v076_projection_barrier(str(ended.get("reason_code", "projection_capture_end_failed")))
	_record_combat_frame_performance("tick_callback", Time.get_ticks_usec() - callback_started_usec)


func _on_v076_pending_submission_tick(tick: int) -> void:
	var resumed := _v076_ai_pending_tick > 0
	if not resumed:
		if _v076_projection_barrier_active():
			_v076_kernel.call("halt_failed_tick_consumer", "previous_projection_not_published")
			return
		_v076_ai_pending_tick = tick
		_v076_batch_runtime_active = _v076_batch_maintenance_requested
		_v076_private_tick_active = _v076_private_tick_pending_requested
		if _v076_private_tick_active:
			_v076_private_phase_cursor = "prefix"
			_v076_monster_receipt_drain_started = false
			_v076_private_ordered_ids = []
			_v076_private_ordered_index = 0
			_v076_private_submission_lease = {}
			_v076_private_waiting_for_plan = false
			_v076_private_runtime_started = false
			_v076_private_runtime_ai_lane = _v076_ai_tick_pending_requested
		_v076_ai_pending_wall_started_usec = Time.get_ticks_usec()
		_v076_ai_pending_cpu_usec = 0
		_v076_ai_pending_max_step_usec = 0
		_v076_ai_pending_step_count = 0
		_v076_projection_capture_active = true # Receipt FIFO also works with Worker OFF.
		_v076_ai_pending_owner_capture = _v076_map_worker_candidate_enabled
		if _v076_ai_pending_owner_capture:
			var capture := _runtime_owner.call("begin_v076_projection_capture", self, "flow.%s.session.%s" % [str(get_instance_id()), str(_session_sequence)]) as Dictionary
			if not bool(capture.get("accepted", false)):
				_v076_kernel.call("halt_failed_tick_consumer", "projection_capture_begin_failed")
				_v076_ai_pending_owner_capture = false
				_fail_v076_pending_submission("projection_capture_begin_failed")
				return
	elif tick != _v076_ai_pending_tick:
		_v076_kernel.call("halt_failed_tick_consumer", "pending_tick_identity_changed")
		_fail_v076_pending_submission("pending_tick_identity_changed")
		return
	var step_started_usec := Time.get_ticks_usec()
	var consumed: Dictionary
	if _v076_private_tick_active:
		var current := _v076_kernel.call("pending_tick_consumer_snapshot", Callable(self, "_on_v076_tick_committed")) as Dictionary
		_v076_ai_pending_nonce = int(current.get("pending_nonce", -1))
		consumed = _consume_v076_private_pending_tick_body(tick)
	else:
		consumed = _consume_v076_committed_tick_body(tick, true, resumed)
	var step_elapsed_usec := Time.get_ticks_usec() - step_started_usec
	_v076_ai_pending_cpu_usec += step_elapsed_usec
	_v076_ai_pending_max_step_usec = maxi(_v076_ai_pending_max_step_usec, step_elapsed_usec)
	_v076_ai_pending_step_count += 1
	if not bool(consumed.get("accepted", false)):
		_fail_v076_pending_submission(str(consumed.get("reason_code", "pending_tick_consume_failed")))
		return
	if bool(consumed.get("consumer_pending", false)):
		return
	_v076_ai_last_pending_tick_performance = {"tick": tick, "cpu_usec": _v076_ai_pending_cpu_usec,
		"wall_usec": Time.get_ticks_usec() - _v076_ai_pending_wall_started_usec,
		"max_step_usec": _v076_ai_pending_max_step_usec, "step_count": _v076_ai_pending_step_count}
	# ACK (or fail-closed halt) has happened in this exact callback. Only now
	# finish the original coalesced Owner projection and publish complete FIFO.
	if _v076_ai_pending_owner_capture:
		var capture_end_started_usec := Time.get_ticks_usec()
		var ended := _runtime_owner.call("end_v076_projection_capture", self) as Dictionary
		_v076_ai_last_pending_tick_performance["capture_end_usec"] = Time.get_ticks_usec() - capture_end_started_usec
		_v076_ai_last_pending_tick_performance["capture_end_observed"] = 1
		if not bool(ended.get("accepted", false)):
			_fail_v076_pending_submission(str(ended.get("reason_code", "projection_capture_end_failed")))
			return
	_v076_projection_capture_active = false
	_v076_ai_pending_tick = 0
	_v076_ai_pending_nonce = 0
	_v076_ai_pending_owner_capture = false
	_v076_batch_runtime_active = false
	_clear_v076_private_tick_cursor()


func _fail_v076_pending_submission(reason: String) -> void:
	if not _v076_ai_pending_fault.is_empty():
		return
	_v076_ai_pending_fault = reason if not reason.is_empty() else "pending_tick_failed"
	if _v076_private_tick_active and is_instance_valid(_v076_private_direct_action_owner):
		_v076_private_direct_action_owner.call("cancel_pending_completed_submission", self)
	# Cancel only unaccepted transport. Keep the partial Owner/Kernel state and
	# unpublished output FIFO; checkpoint/replay/restart require a fresh scene.
	_cancel_all_v076_buffered_inputs("consumer_fault")
	_fail_v076_projection_barrier(_v076_ai_pending_fault)


func _v076_military_projection_pacing_hold() -> bool:
	if OS.get_environment("V076_MILITARY_PROJECTION_CONTINUATION") != "1" \
			or _v076_ai_pending_tick <= 0 or not _v076_private_tick_active \
			or not is_instance_valid(_runtime_owner) or _runtime_owner.get_script() != PlayerMapReadOwner \
			or not _runtime_owner.has_method("v076_military_projection_continuation_pending_v1"):
		return false
	if bool(_runtime_owner.call("v076_military_projection_continuation_pending_v1")) \
			or not _v076_projection_pacing_dispatch_intent.is_empty():
		return true
	# A newer request must not overtake pacing already buffered for A.
	for buffered: Dictionary in _v076_ai_buffered_inputs:
		if str(buffered.get("intent_kind", "")) == "ui.pacing.set":
			return true
	return false


func _dispatch_one_v076_projection_buffered_pacing() -> bool:
	if OS.get_environment("V076_MILITARY_PROJECTION_CONTINUATION") != "1" \
			or not is_instance_valid(_runtime_owner) or _runtime_owner.get_script() != PlayerMapReadOwner \
			or not _runtime_owner.has_method("v076_military_projection_continuation_pending_v1") \
			or bool(_runtime_owner.call("v076_military_projection_continuation_pending_v1")) \
			or not _v076_projection_pacing_dispatch_intent.is_empty():
		return false
	# Reuse the original 64-entry transport queue. Pacing remains the sole
	# request allowed to bypass buffered gameplay. Execute at most ONE request
	# per render, preserving FIFO among old and newly arrived pacing requests.
	for index in range(_v076_ai_buffered_inputs.size()):
		var buffered: Dictionary = _v076_ai_buffered_inputs[index]
		if str(buffered.get("intent_kind", "")) != "ui.pacing.set":
			continue
		_v076_ai_buffered_inputs.remove_at(index)
		# Exact internally dequeued Dictionary identity, never a caller flag.
		_v076_projection_pacing_dispatch_intent = buffered
		submit_intent(buffered) # Original typed/parameter validation and receipt.
		_v076_projection_pacing_dispatch_intent = {}
		return true
	return false


func _buffer_v076_pending_tick_input(intent: Dictionary) -> Dictionary:
	var intent_id := str(intent.get("intent_id", ""))
	var intent_kind := str(intent.get("intent_kind", ""))
	if intent_id.is_empty() or intent_kind.is_empty():
		return _publish_receipt(_reject(intent_id, intent_kind, "typed_intent_identity_invalid"))
	var private_skill := intent_kind.strip_edges() == PRIVATE_SKILL_INTENT_KIND
	for existing in _v076_ai_buffered_inputs:
		if str(existing.get("intent_id", "")) == intent_id:
			if existing == intent:
				return _publish_v076_buffered_transport_ack(intent)
			var collision := _reject(intent_id, intent_kind, "buffered_intent_identity_collision")
			if private_skill or str(existing.get("intent_kind", "")).strip_edges() == PRIVATE_SKILL_INTENT_KIND:
				# Preserve the original skill's waiting state and buffered context.
				return collision
			return _publish_receipt(collision)
	if _v076_ai_buffered_inputs.size() >= V076_AI_BUFFERED_INPUT_CAPACITY:
		var overflow := _reject(intent_id, intent_kind, "pending_tick_input_capacity")
		if private_skill:
			var canonical_id := intent_id.strip_edges()
			if _v076_has_pending_private_skill_intent(canonical_id):
				return overflow
			return _publish_intent_rejection(
				canonical_id, PRIVATE_SKILL_INTENT_KIND, intent.get("parameters", {}) as Dictionary,
				"pending_tick_input_capacity", true
			)
		return _publish_receipt(overflow)
	_v076_ai_buffered_inputs.append(intent.duplicate(true))
	# No accepted field: Screen handles this transport DTO before any authority receipt.
	return _publish_v076_buffered_transport_ack(intent)


func _publish_v076_buffered_transport_ack(intent: Dictionary) -> Dictionary:
	var transport := {"schema": "V076BufferedApplicationInputV1", "buffered": true,
		"pending": true, "authority_committed": false, "intent_id": str(intent.get("intent_id", "")),
		"intent_kind": str(intent.get("intent_kind", ""))}
	# Only a scalar local transport notification may bypass the authority FIFO.
	receipt_ready.emit(transport.duplicate(true))
	return transport


func _cancel_v076_buffered_input(intent_id: String, reason: String) -> Dictionary:
	for index in range(_v076_ai_buffered_inputs.size()):
		var buffered := _v076_ai_buffered_inputs[index]
		if str(buffered.get("intent_id", "")) != intent_id:
			continue
		_v076_ai_buffered_inputs.remove_at(index)
		var cancelled := {"schema": "V076BufferedInputCancellationV1", "cancelled": true,
			"authority_committed": false, "intent_id": intent_id,
			"intent_kind": str(buffered.get("intent_kind", "")), "reason_code": reason}
		receipt_ready.emit(cancelled.duplicate(true))
		return cancelled
	return {"schema": "V076BufferedInputCancellationV1", "cancelled": false,
		"authority_committed": false, "intent_id": intent_id, "reason_code": "buffered_input_not_found"}


func _cancel_all_v076_buffered_inputs(reason: String) -> void:
	while not _v076_ai_buffered_inputs.is_empty():
		_cancel_v076_buffered_input(str(_v076_ai_buffered_inputs[0].get("intent_id", "")), reason)


func pending_submission_tick_snapshot() -> Dictionary:
	return {"consumer_pending": _v076_ai_pending_tick > 0, "current_tick": _v076_ai_pending_tick,
		"pending_nonce": _v076_ai_pending_nonce, "buffered_input_count": _v076_ai_buffered_inputs.size(),
		"fault_reason": _v076_ai_pending_fault, "can_resume": _v076_ai_pending_fault.is_empty() and _v076_ai_pending_tick > 0,
		"candidate_enabled": _v076_ai_tick_pending_enabled, "synchronous_default": not _v076_ai_tick_pending_enabled and not (_v076_private_damage_pending_enabled and _v076_map_worker_candidate_enabled),
		"private_damage_requested": _v076_private_damage_pending_enabled,
		"private_damage_effective": _v076_private_damage_pending_enabled and _v076_map_worker_candidate_enabled,
		"private_damage_requires_map_worker": true, "private_phase_cursor": _v076_private_phase_cursor,
		"monster_receipt_drain_requested": _v076_monster_receipt_drain_pending_enabled,
		"monster_receipt_drain_effective": _v076_monster_receipt_drain_pending_enabled and _v076_private_damage_pending_enabled and _v076_map_worker_candidate_enabled,
		"monster_receipt_drain_started": _v076_monster_receipt_drain_started,
		"private_ordered_index": _v076_private_ordered_index, "private_ordered_count": _v076_private_ordered_ids.size(),
		"private_waiting_for_plan": _v076_private_waiting_for_plan, "private_runtime_started": _v076_private_runtime_started,
		"private_runtime_ai_lane": _v076_private_runtime_ai_lane,
		"last_completed_tick_performance": _v076_ai_last_pending_tick_performance.duplicate(true)}


func _consume_v076_private_pending_tick_body(tick: int) -> Dictionary:
	_v076_private_waiting_for_plan = false
	if _v076_private_phase_cursor == "prefix":
		# Drain committed authority receipts before this exact tick advances Runtime.
		var service_started_usec := Time.get_ticks_usec()
		var monster_drain: Dictionary
		if _v076_monster_receipt_drain_pending_enabled:
			if not _v076_monster_receipt_drain_started:
				_v076_monster_receipt_drain_started = true
				monster_drain = _v076_production_adapter.call(
					"begin_monster_production_receipt_drain", self, tick
				) as Dictionary
			else:
				monster_drain = _v076_production_adapter.call(
					"resume_monster_production_receipt_drain", self, tick
				) as Dictionary
		else:
			monster_drain = _v076_production_adapter.call(
				"drain_monster_production_receipts"
			) as Dictionary
		if bool(monster_drain.get("fallback_required", false)):
			# Adapter only grants fallback before a cursor/receipt was admitted.
			monster_drain = _v076_production_adapter.call(
				"drain_monster_production_receipts"
			) as Dictionary
		_record_combat_frame_performance("tick_monster_receipt_drain", Time.get_ticks_usec() - service_started_usec)
		if not bool(monster_drain.get("accepted", false)):
			_v076_monster_production_drain_failure_count += 1
			_v076_kernel.call("halt_failed_tick_consumer", "monster_receipt_drain_failed")
			push_error(
				"V076 Monster production receipt settlement failed: %s" % str(
					monster_drain.get("reason", "unknown")
				)
			)
			return {"accepted": false, "consumer_pending": false}
		if bool(monster_drain.get("pending", false)):
			# Keep this exact Kernel tick unacknowledged; the existing waiting gate
			# permits only one drain slice per render, including terminal phases.
			_v076_private_waiting_for_plan = true
			return _pend_v076_private_tick(tick)
		service_started_usec = Time.get_ticks_usec()
		var intake := _v076_private_direct_action_owner.call(
			"settle_ready_private_actions"
		) as Dictionary
		_record_combat_frame_performance("tick_private_settle_ready", Time.get_ticks_usec() - service_started_usec)
		if not bool(intake.get("accepted", false)):
			_v076_kernel.call("halt_failed_tick_consumer", "private_intake_settlement_failed")
			push_error("V076 private intake settlement failed")
			return {"accepted": false, "consumer_pending": false}
		for receipt_variant in intake.get("receipts", []) as Array:
			var intake_ack_publish_started_usec := Time.get_ticks_usec()
			_publish_owner_private_military_receipt(
				str((receipt_variant as Dictionary).get("submission_id", "")),
				_v076_military_submission_actor(str((receipt_variant as Dictionary).get("submission_id", ""))),
				receipt_variant as Dictionary
			)
			_record_combat_frame_performance("tick_owner_private_ack_emit", Time.get_ticks_usec() - intake_ack_publish_started_usec)
		service_started_usec = Time.get_ticks_usec()
		var withdrawal_ready_ids: Array = _v076_private_direct_action_owner.call(
			"withdrawal_ready_submission_ids"
		) as Array
		_record_combat_frame_performance("tick_private_withdrawal_query", Time.get_ticks_usec() - service_started_usec)
		_v076_private_ordered_ids = withdrawal_ready_ids.duplicate(true)
		_v076_private_phase_cursor = "withdrawal"
	if _v076_private_phase_cursor == "withdrawal" and _dispatch_one_v076_projection_buffered_pacing():
		_v076_private_waiting_for_plan = true
		return _pend_v076_private_tick(tick)
	while _v076_private_phase_cursor == "withdrawal" and _v076_private_ordered_index < _v076_private_ordered_ids.size():
		var submission_id := str(_v076_private_ordered_ids[_v076_private_ordered_index])
		if _v076_private_submission_lease.is_empty():
			_v076_private_submission_lease = {"flow_instance_id": get_instance_id(),
				"session_sequence": _session_sequence, "kernel_instance_id": _v076_kernel.get_instance_id(),
				"kernel_tick": tick, "match_id": str(_runtime_owner.get("_match_id")),
				"batch_number": int(_runtime_owner.get("_batch_number")),
				"owner_clock_msec": int(_runtime_owner.get("_clock_msec")), "submission_id": submission_id}
		var withdrawal_started_usec := Time.get_ticks_usec()
		var settled := _v076_private_direct_action_owner.call("settle_completed_submission_pending",
			submission_id, self, _v076_private_submission_lease, _v076_ai_pending_nonce) as Dictionary
		_record_combat_frame_performance("tick_private_withdrawal_settle", Time.get_ticks_usec() - withdrawal_started_usec)
		if not bool(settled.get("accepted", false)):
			return _reject_v076_private_pending_tick(str(settled.get("reason", "private_military_completion_failed")))
		if bool(settled.get("pending", false)):
			_v076_private_waiting_for_plan = true
			return _pend_v076_private_tick(tick)
		var withdrawal_ack_publish_started_usec := Time.get_ticks_usec()
		_publish_owner_private_military_receipt(submission_id, _v076_military_submission_actor(submission_id), settled)
		_record_combat_frame_performance("tick_owner_private_ack_emit", Time.get_ticks_usec() - withdrawal_ack_publish_started_usec)
		_v076_private_ordered_index += 1
		_v076_private_submission_lease = {}
		if _dispatch_one_v076_projection_buffered_pacing():
			_v076_private_waiting_for_plan = true
			return _pend_v076_private_tick(tick)
	if _v076_private_phase_cursor == "withdrawal":
		_v076_private_phase_cursor = "runtime_begin"
	var consume_started_usec := Time.get_ticks_usec()
	var consumed: Dictionary
	if _v076_private_phase_cursor == "runtime_resume":
		if not _v076_private_runtime_started or not (_v076_private_runtime_ai_lane or _v076_batch_runtime_active):
			return _reject_v076_private_pending_tick("private_runtime_resume_without_begin")
		consumed = _runtime_owner.call("resume_v076_committed_tick_pending", self, tick) as Dictionary
	elif _v076_private_phase_cursor == "runtime_begin" and not _v076_private_runtime_started:
		_v076_private_runtime_started = true
		if _v076_batch_runtime_active:
			consumed = _runtime_owner.call("consume_v076_committed_tick_batch_pending", self, tick) as Dictionary
		elif _v076_private_runtime_ai_lane:
			consumed = _runtime_owner.call("consume_v076_committed_tick_pending", self, tick) as Dictionary
		else:
			consumed = _runtime_owner.call("consume_v076_committed_tick", tick) as Dictionary
	else:
		return _reject_v076_private_pending_tick("private_runtime_phase_invalid")
	_record_combat_frame_performance("runtime_consume", Time.get_ticks_usec() - consume_started_usec)
	if not bool(consumed.get("accepted", false)):
		return _reject_v076_private_pending_tick(str(consumed.get("reason_code", "runtime_tick_failed")))
	if bool(consumed.get("consumer_pending", false)):
		if not (_v076_private_runtime_ai_lane or _v076_batch_runtime_active):
			return _reject_v076_private_pending_tick("private_sync_runtime_returned_pending")
		_v076_private_phase_cursor = "runtime_resume"
		return _pend_v076_private_tick(tick)
	var kernel_ack_started_usec := Time.get_ticks_usec()
	var acknowledged := _v076_kernel.call("acknowledge_committed_tick", Callable(self, "_on_v076_tick_committed"), tick) as Dictionary
	_record_combat_frame_performance("tick_kernel_ack", Time.get_ticks_usec() - kernel_ack_started_usec)
	if not bool(acknowledged.get("accepted", false)):
		return _reject_v076_private_pending_tick("runtime_tick_ack_failed")
	_v076_private_phase_cursor = "complete"
	return {"accepted": true, "consumer_pending": false}


func _pend_v076_private_tick(tick: int) -> Dictionary:
	var pending := _v076_kernel.call("pend_committed_tick_consumer", Callable(self, "_on_v076_tick_committed"), tick) as Dictionary
	if not bool(pending.get("accepted", false)):
		return _reject_v076_private_pending_tick("private_tick_pending_failed")
	_v076_ai_pending_nonce = int(pending["pending_nonce"])
	return pending


func _reject_v076_private_pending_tick(reason: String) -> Dictionary:
	_v076_kernel.call("halt_failed_tick_consumer", reason)
	return {"accepted": false, "consumer_pending": false, "reason_code": reason}


func _clear_v076_private_tick_cursor() -> void:
	_v076_private_tick_active = false
	_v076_private_phase_cursor = "idle"
	_v076_monster_receipt_drain_started = false
	_v076_private_ordered_ids = []
	_v076_private_ordered_index = 0
	_v076_private_submission_lease = {}
	_v076_private_waiting_for_plan = false
	_v076_private_runtime_started = false
	_v076_private_runtime_ai_lane = false


func _consume_v076_committed_tick_body(tick: int, pending_lane: bool = false, resumed: bool = false) -> Dictionary:
	if not resumed:
		# Drain committed authority receipts before this exact tick advances Runtime.
		var service_started_usec := Time.get_ticks_usec()
		var monster_drain := _v076_production_adapter.call(
			"drain_monster_production_receipts"
		) as Dictionary
		_record_combat_frame_performance("tick_monster_receipt_drain", Time.get_ticks_usec() - service_started_usec)
		if not bool(monster_drain.get("accepted", false)):
			_v076_monster_production_drain_failure_count += 1
			_v076_kernel.call("halt_failed_tick_consumer", "monster_receipt_drain_failed")
			push_error(
				"V076 Monster production receipt settlement failed: %s" % str(
					monster_drain.get("reason", "unknown")
				)
			)
			return {"accepted": false, "consumer_pending": false}
		service_started_usec = Time.get_ticks_usec()
		var intake := _v076_private_direct_action_owner.call(
			"settle_ready_private_actions"
		) as Dictionary
		_record_combat_frame_performance("tick_private_settle_ready", Time.get_ticks_usec() - service_started_usec)
		if not bool(intake.get("accepted", false)):
			_v076_kernel.call("halt_failed_tick_consumer", "private_intake_settlement_failed")
			push_error("V076 private intake settlement failed")
			return {"accepted": false, "consumer_pending": false}
		for receipt_variant in intake.get("receipts", []) as Array:
			var intake_ack_publish_started_usec := Time.get_ticks_usec()
			_publish_owner_private_military_receipt(
				str((receipt_variant as Dictionary).get("submission_id", "")),
				_v076_military_submission_actor(str((receipt_variant as Dictionary).get("submission_id", ""))),
				receipt_variant as Dictionary
			)
			_record_combat_frame_performance("tick_owner_private_ack_emit", Time.get_ticks_usec() - intake_ack_publish_started_usec)
		service_started_usec = Time.get_ticks_usec()
		var withdrawal_ready_ids: Array = _v076_private_direct_action_owner.call(
			"withdrawal_ready_submission_ids"
		) as Array
		_record_combat_frame_performance("tick_private_withdrawal_query", Time.get_ticks_usec() - service_started_usec)
		for submission_id in withdrawal_ready_ids:
			var withdrawal_started_usec := Time.get_ticks_usec()
			var settled := _v076_private_direct_action_owner.call(
				"settle_completed_submission",
				str(submission_id)
			) as Dictionary
			_record_combat_frame_performance("tick_private_withdrawal_settle", Time.get_ticks_usec() - withdrawal_started_usec)
			if not bool(settled.get("accepted", false)):
				_v076_kernel.call("halt_failed_tick_consumer", "private_military_completion_failed")
				push_error("V076 private military completion settlement failed")
				return {"accepted": false, "consumer_pending": false}
			var withdrawal_ack_publish_started_usec := Time.get_ticks_usec()
			_publish_owner_private_military_receipt(
				str(submission_id),
				_v076_military_submission_actor(str(submission_id)),
				settled
			)
			_record_combat_frame_performance("tick_owner_private_ack_emit", Time.get_ticks_usec() - withdrawal_ack_publish_started_usec)
	var consume_started_usec := Time.get_ticks_usec()
	var consumed: Dictionary
	if resumed:
		consumed = _runtime_owner.call("resume_v076_committed_tick_pending", self, tick) as Dictionary
	elif _v076_batch_runtime_active:
		consumed = _runtime_owner.call("consume_v076_committed_tick_batch_pending", self, tick) as Dictionary
	elif pending_lane:
		consumed = _runtime_owner.call("consume_v076_committed_tick_pending", self, tick) as Dictionary
	else:
		consumed = _runtime_owner.call("consume_v076_committed_tick", tick) as Dictionary
	_record_combat_frame_performance("runtime_consume", Time.get_ticks_usec() - consume_started_usec)
	if not bool(consumed.get("accepted", false)):
		_v076_kernel.call("halt_failed_tick_consumer", str(consumed.get("reason_code", "runtime_tick_failed")))
		push_error("V076 committed Runtime tick rejected: %s" % str(consumed.get("reason_code", "unknown")))
		return {"accepted": false, "consumer_pending": false}
	if bool(consumed.get("consumer_pending", false)):
		var pending := _v076_kernel.call("pend_committed_tick_consumer", Callable(self, "_on_v076_tick_committed"), tick) as Dictionary
		if not bool(pending.get("accepted", false)):
			_v076_kernel.call("halt_failed_tick_consumer", "runtime_tick_pending_failed")
			return {"accepted": false, "consumer_pending": false}
		_v076_ai_pending_nonce = int(pending["pending_nonce"])
		return pending
	var kernel_ack_started_usec := Time.get_ticks_usec()
	var acknowledged := _v076_kernel.call("acknowledge_committed_tick", Callable(self, "_on_v076_tick_committed"), tick) as Dictionary
	_record_combat_frame_performance("tick_kernel_ack", Time.get_ticks_usec() - kernel_ack_started_usec)
	if not bool(acknowledged.get("accepted", false)):
		_v076_kernel.call("halt_failed_tick_consumer", "runtime_tick_ack_failed")

	return {"accepted": bool(acknowledged.get("accepted", false)), "consumer_pending": false}


func submission_seconds_for_window(match_id: String, batch_number: int) -> float:
	# Only the clock for the already published player window is observable.
	if _v076_last_published_snapshot.get("phase") != "submission" \
		or _v076_last_published_snapshot.get("match_id") != match_id \
		or _v076_last_published_snapshot.get("batch_number") != batch_number:
		return 0.0
	return float(_runtime_owner.call("submission_seconds_for_window", match_id, batch_number))


func runtime_phase() -> String:
	## A read-only terminal/idle phase for application navigation, even when
	## no local player projection exists yet.
	if _v076_projection_barrier_active():
		var published_phase := str(_v076_last_published_snapshot.get("phase", "presenting"))
		# Application restart must not destroy an outstanding job/FIFO even
		# after the terminal snapshot, but before its final receipt, is shown.
		return "presenting" if published_phase in ["settled", "failed"] else published_phase
	return str(_runtime_owner.call("phase"))


func chapter_completed_local_military_witness(submission_id: String) -> Dictionary:
	if not _v076_production_ready or not is_instance_valid(_v076_private_direct_action_owner) \
		or not is_instance_valid(_v076_kernel) or not _v076_private_direct_action_owner.has_method("completed_local_military_chapter_witness"):
		return {}
	var witness: Variant = _v076_private_direct_action_owner.call("completed_local_military_chapter_witness", submission_id)
	if not witness is Dictionary or (witness as Dictionary).is_empty():
		return {}
	var result := witness as Dictionary
	if str(result.get("local_player_id", "")) != str(_runtime_owner.call("local_player_id")) \
		or str(result.get("actor_id", "")) != str(_runtime_owner.call("local_player_id")) \
		or result.get("native_input_owner_instance_id") != _v076_private_direct_action_owner.get_instance_id() \
		or result.get("native_kernel_instance_id") != _v076_kernel.get_instance_id():
		return {}
	return result.duplicate(true)


func local_snapshot() -> Dictionary:
	if _v076_projection_barrier_active():
		return _v076_last_published_snapshot.duplicate(true)
	var actor_id := str(_runtime_owner.call("local_player_id"))
	return (
		_runtime_owner.call("player_snapshot", actor_id) as Dictionary
		if not actor_id.is_empty()
		else {}
	)

func local_region_work_totals(viewer: String, match_key: String, batch_key: String, region: String, installations: Array) -> Dictionary:
	# A retained projection stays coherent until its publication finishes.
	if _v076_projection_barrier_active() or not is_instance_valid(_runtime_owner) or not _runtime_owner.has_method("local_region_work_totals"):
		return {}
	return _runtime_owner.call("local_region_work_totals", viewer, match_key, batch_key, region, installations)


func local_standard_trade_display_snapshot(viewer: String, match_key: String, batch_key: String) -> Dictionary:
	if _v076_projection_barrier_active() or not is_instance_valid(_runtime_owner) or not _runtime_owner.has_method("local_standard_trade_display_snapshot"):
		return {}
	return _runtime_owner.call("local_standard_trade_display_snapshot", viewer, match_key, batch_key)


func local_commodity_display_snapshot() -> Dictionary:
	# The barrier may retain an older complete display while authority advances.
	# Read only that published commodity slice; never construct a full snapshot.
	var result: Dictionary = {}
	if _v076_projection_barrier_active():
		var published := _v076_last_published_snapshot
		var retained: Variant = published.get("commodity_economy")
		if not retained is Dictionary:
			return {}
		result = {
			"schema": "v076.local_commodity_display.v1",
			"accepted": true,
			"viewer_id": published.get("viewer_id"),
			"session_id": (retained as Dictionary).get("session_id"),
			"match_id": published.get("match_id"),
			"phase": published.get("phase"),
			"batch_id": published.get("batch_id"),
			"commodity_economy": retained,
		}
	else:
		if not is_instance_valid(_runtime_owner) \
				or not _runtime_owner.has_method("local_commodity_display_snapshot"):
			return {}
		var current: Variant = _runtime_owner.call("local_commodity_display_snapshot")
		if not current is Dictionary:
			return {}
		result = current as Dictionary
		if result.get("viewer_id") != _runtime_owner.call("local_player_id") \
				or result.get("phase") != _runtime_owner.call("phase"):
			return {}
	if typeof(result.get("accepted")) != TYPE_BOOL or result.get("accepted") != true \
			or result.get("schema") != "v076.local_commodity_display.v1":
		return {}
	for field in ["viewer_id", "session_id", "match_id", "phase", "batch_id"]:
		if typeof(result.get(field)) != TYPE_STRING or str(result.get(field)).is_empty():
			return {}
	var economy: Variant = result.get("commodity_economy")
	if not economy is Dictionary:
		return {}
	var private_view := economy as Dictionary
	if typeof(private_view.get("accepted")) != TYPE_BOOL \
			or private_view.get("accepted") != true \
			or private_view.get("owner_id") != result["viewer_id"] \
			or private_view.get("session_id") != result["session_id"]:
		return {}
	# Return the fixed DTO contract even if a future Owner adds unrelated fields.
	return {
		"schema": result["schema"], "accepted": true,
		"viewer_id": result["viewer_id"], "session_id": result["session_id"],
		"match_id": result["match_id"], "phase": result["phase"],
		"batch_id": result["batch_id"], "commodity_economy": private_view.duplicate(true),
	}


## Unique production aggregation point for presentation mutation evidence.
## Every private owner returns a hash-only witness.  Missing owners, missing
## APIs, or malformed hashes fail closed instead of falling back to an empty
## local Projection.
func presentation_authority_guard_snapshot() -> Dictionary:
	var component_ids := [
		"V075RulesetRuntimeOwner",
		"V075RuntimeOwner",
		"V075CombatRuntimeOwner",
		"V076DeterministicKernel",
		"V076PrivateDirectActionInputOwnerV1",
		"V076MilitaryPhysicalEtaOwnerV1",
		"V076V075ProductionAdapterV1",
	]
	var component_hashes: Dictionary = {}
	var missing_components: Array[String] = []

	var ruleset_debug: Dictionary = {}
	if _ruleset_owner != null and _ruleset_owner.has_method("debug_snapshot"):
		ruleset_debug = _ruleset_owner.call("debug_snapshot") as Dictionary
	if ruleset_debug.is_empty():
		missing_components.append("V075RulesetRuntimeOwner")
	else:
		component_hashes["V075RulesetRuntimeOwner"] = (
			PresentationReceiptIdentity.canonical_sha256(ruleset_debug)
		)

	var runtime_guard: Dictionary = {}
	if (
		_runtime_owner != null
		and _runtime_owner.has_method("presentation_authority_guard_snapshot")
	):
		runtime_guard = _runtime_owner.call(
			"presentation_authority_guard_snapshot"
		) as Dictionary
	_register_guard_component(
		component_hashes,
		missing_components,
		"V075RuntimeOwner",
		runtime_guard
	)

	var combat_guard: Dictionary = {}
	if (
		_combat_owner != null
		and _combat_owner.has_method("presentation_authority_guard_snapshot")
	):
		combat_guard = _combat_owner.call(
			"presentation_authority_guard_snapshot"
		) as Dictionary
	_register_guard_component(
		component_hashes,
		missing_components,
		"V075CombatRuntimeOwner",
		combat_guard
	)

	var kernel_guard: Dictionary = {}
	if (
		_v076_kernel != null
		and _v076_kernel.has_method("presentation_authority_guard_snapshot")
	):
		kernel_guard = _v076_kernel.call(
			"presentation_authority_guard_snapshot"
		) as Dictionary
	_register_guard_component(
		component_hashes,
		missing_components,
		"V076DeterministicKernel",
		kernel_guard
	)

	var direct_guard: Dictionary = {}
	if (
		_v076_private_direct_action_owner != null
		and _v076_private_direct_action_owner.has_method(
			"presentation_authority_guard_snapshot"
		)
	):
		direct_guard = _v076_private_direct_action_owner.call(
			"presentation_authority_guard_snapshot"
		) as Dictionary
	_register_guard_component(
		component_hashes,
		missing_components,
		"V076PrivateDirectActionInputOwnerV1",
		direct_guard
	)

	for component_row in [
		{
			"id": "V076MilitaryPhysicalEtaOwnerV1",
			"node": _v076_eta_owner,
		},
		{
			"id": "V076V075ProductionAdapterV1",
			"node": _v076_production_adapter,
		},
	]:
		var component_id := str(component_row.get("id", ""))
		var component: Variant = component_row.get("node")
		var debug: Dictionary = {}
		if component != null and component.has_method("debug_snapshot"):
			debug = component.call("debug_snapshot") as Dictionary
		if debug.is_empty():
			missing_components.append(component_id)
		else:
			component_hashes[component_id] = (
				PresentationReceiptIdentity.canonical_sha256(debug)
			)

	var flow_state := {
		"intent_sequence": _intent_sequence,
		"session_sequence": _session_sequence,
		"composition_ready": _composition_ready,
		"new_game_transaction_in_progress": _new_game_transaction_in_progress,
		"new_game_transaction_stage": _new_game_transaction_stage,
		"last_new_game_transaction_stage": _last_new_game_transaction_stage,
		"new_game_publication_count": _new_game_publication_count,
		"new_game_rollback_count": _new_game_rollback_count,
		"last_published_session_id": _last_published_session_id,
		"private_military_actor_route_sha256": PresentationReceiptIdentity.canonical_sha256(_v076_military_actor_by_submission),
		"pacing": pacing_snapshot(),
	}
	var boundary := {
		"schema": "V076PresentationAuthorityGuardV1",
		"component_ids": component_ids,
		"component_hashes": component_hashes,
		"flow_state": flow_state,
	}
	var snapshot_sha256 := PresentationReceiptIdentity.canonical_sha256(
		boundary
	)
	return {
		"schema": "V076PresentationAuthorityGuardV1",
		"valid": (
			missing_components.is_empty()
			and component_hashes.size() == component_ids.size()
			and _all_guard_hashes_valid(component_hashes)
			and snapshot_sha256.length() == 64
		),
		"component_ids": component_ids,
		"component_hashes": component_hashes,
		"component_count": component_hashes.size(),
		"missing_components": missing_components,
		"missing_component_count": missing_components.size(),
		"kernel_current_tick": int(kernel_guard.get("current_tick", -1)),
		"kernel_next_authority_sequence": int(kernel_guard.get(
			"next_authority_sequence", -1
		)),
		"kernel_rng_state_sha256": str(kernel_guard.get(
			"rng_state_sha256", ""
		)),
		"runtime_card_zone_state_sha256": str(runtime_guard.get(
			"card_zone_state_sha256", ""
		)),
		"runtime_track_state_sha256": str(runtime_guard.get(
			"track_state_sha256", ""
		)),
		"runtime_facility_state_sha256": str(runtime_guard.get(
			"facility_state_sha256", ""
		)),
		"runtime_settlement_state_sha256": str(runtime_guard.get(
			"settlement_state_sha256", ""
		)),
		"snapshot_sha256": snapshot_sha256,
		"contains_private_values": false,
		"writes_authority": false,
	}


func _register_guard_component(
	component_hashes: Dictionary,
	missing_components: Array[String],
	component_id: String,
	guard: Dictionary
) -> void:
	var state_sha256 := str(guard.get("state_sha256", ""))
	if not bool(guard.get("valid", false)) or state_sha256.length() != 64:
		missing_components.append(component_id)
		return
	component_hashes[component_id] = state_sha256


func _all_guard_hashes_valid(component_hashes: Dictionary) -> bool:
	for hash_variant in component_hashes.values():
		if str(hash_variant).length() != 64:
			return false
	return true


func planet_map_view_payload(
	selected_card_instance_id := "",
	selected_region_id := ""
) -> Dictionary:
	if _v076_projection_barrier_active():
		return _runtime_owner.call(
			"v076_published_planet_payload", self,
			selected_card_instance_id, selected_region_id
		) as Dictionary
	return _runtime_owner.call(
		"planet_map_view_payload",
		_runtime_owner.call("local_player_id"),
		selected_card_instance_id,
		selected_region_id
	) as Dictionary


func read_local_target_rail_model(identity: Dictionary, selected_card_instance_id: String) -> Dictionary:
	if _runtime_owner == null or not is_instance_valid(_runtime_owner) or _runtime_owner.get_script() != PlayerMapReadOwner:
		return {}
	if str(identity.get("viewer_id", "")) != str(_runtime_owner.call("local_player_id")):
		return {}
	return _runtime_owner.call("read_player_map_target_rail_model", identity, selected_card_instance_id) as Dictionary


func region_popup(region_id: String) -> Dictionary:
	return _runtime_owner.call("region_popup", region_id) as Dictionary


func resolve_map_target(
	card_instance_id: String,
	region_id: String,
	facility_type: String,
	industry_id: String,
	action_mode: String
) -> Dictionary:
	if _v076_projection_barrier_active():
		return {"accepted": false, "reason_code": "projection_publication_pending", "player_message": "正在呈现已结算的行动，请稍候再选择目标"}
	return _runtime_owner.call(
		"resolve_map_target",
		card_instance_id,
		region_id,
		facility_type,
		industry_id,
		action_mode
	) as Dictionary


func identity_snapshot() -> Dictionary:
	return _ruleset_owner.call("identity_snapshot") as Dictionary


func capability_snapshot() -> Dictionary:
	return _ruleset_owner.call("capability_snapshot") as Dictionary


func combat_presentation_consumer() -> Node:
	return _runtime_owner.call("combat_presentation_consumer") as Node


func presentation_acceptance_observer_snapshot() -> Dictionary:
	# Explicit contract for the inherited non-terminal Screen audit. Ordinary
	# debug callers and the strict settled audit retain the complete live source.
	var started_usec := Time.get_ticks_usec()
	var runtime: Dictionary = _runtime_owner.call(
		"presentation_acceptance_observer_snapshot"
	) as Dictionary
	if _v076_projection_observer_timing_depth > 0:
		_record_combat_frame_performance("composition_runtime_debug_source_during_projection", Time.get_ticks_usec() - started_usec)
	var integer_fields := [
		"local_human_count", "ai_player_count", "final_settlement_count",
		"duplicate_settlement_count", "invalid_action_count", "runtime_error_count",
		"hidden_info_violation_count", "dual_authority_count", "nonfinite_count",
		"map_genesis_owner_count", "connected_domain_count",
		"unified_track_local_visible_card_capacity",
		"track_immediate_authoritative_refill_count",
		"track_supply_rng_draw_delta_on_acquisition",
		"track_supply_cursor_delta_on_acquisition",
		"track_supply_instance_sequence_delta_on_acquisition",
	]
	if (
		runtime.size() != integer_fields.size() + 4
		or runtime.get("schema") != "V075PresentationAcceptanceRuntimeV1"
		or runtime.get("ruleset_id") != RULESET_ID
		or typeof(runtime.get("phase")) != TYPE_STRING
		or typeof(runtime.get("track_refill_mode_id")) != TYPE_STRING
		or str(runtime.get("phase", "")) == "settled"
	):
		return debug_snapshot()
	for field_name in integer_fields:
		if typeof(runtime.get(field_name)) != TYPE_INT:
			# The inherited audit defaults missing counters to zero. Never pass
			# an incomplete observer DTO to it; retain its full diagnostic source.
			return debug_snapshot()
	return {
		"schema": "V075PresentationAcceptanceObserverV1",
		"ruleset_id": RULESET_ID,
		"runtime": runtime,
	}


func debug_snapshot() -> Dictionary:
	var started_usec := Time.get_ticks_usec()
	var in_projection := _v076_projection_observer_timing_depth > 0
	var result := _v076_timed_composition_debug_snapshot_body()
	var elapsed_usec := Time.get_ticks_usec() - started_usec
	_record_combat_frame_performance("composition_debug_snapshot", elapsed_usec)
	if in_projection:
		_record_combat_frame_performance("composition_debug_snapshot_during_projection", elapsed_usec)
	return result


func _v076_timed_composition_debug_snapshot_body() -> Dictionary:
	var runtime_debug_started_usec := Time.get_ticks_usec()
	var runtime_debug := _runtime_owner.call("debug_snapshot") as Dictionary
	if _v076_projection_observer_timing_depth > 0:
		_record_combat_frame_performance("composition_runtime_debug_source_during_projection", Time.get_ticks_usec() - runtime_debug_started_usec)
	var telemetry_debug := _combat_telemetry.call(
		"debug_snapshot"
	) as Dictionary
	return {
		"schema": "V075RuntimeCompositionDebugV1",
		"ruleset_id": RULESET_ID,
		"sample_mode_id": SAMPLE_MODE_ID,
		"current_production_runtime_ruleset": RULESET_ID,
		"composition_ready": _composition_ready,
		"ruleset_owner_count": 1,
		"gameplay_owner_count": 1,
		"combat_runtime_owner_count": int(
			runtime_debug.get("combat_runtime_owner_count", 0)
		),
		"combat_state_writer_count": int(
			runtime_debug.get("combat_state_writer_count", 0)
		),
		"combat_telemetry_service_count": 1,
		"combat_telemetry_gameplay_owner_count": int(
			telemetry_debug.get("gameplay_owner_count", -1)
		),
		"v06_production_rule_owner_count": 0,
		"old_monster_controller_production_reachable_count": 0,
		"old_military_controller_production_reachable_count": 0,
		"combat_dual_write_count": 0,
		"combat_legacy_fallback_count": 0,
		"mixed_ruleset_state_count": 0,
		"v076_production_required": _v076_production_required,
		"v076_production_ready": _v076_production_ready,
		"v076_kernel_owner_count": 1 if _v076_kernel != null else 0,
		"v076_private_direct_action_owner_count": (
			1 if _v076_private_direct_action_owner != null else 0
		),
		"v076_production_adapter_count": (
			1 if _v076_production_adapter != null else 0
		),
		"v076_military_eta_owner_count": 1 if _v076_eta_owner != null else 0,
		"v076_production_configuration_failure_count": (
			_v076_production_configuration_failure_count
		),
		"v076_private_military_receipt_count": (
			_v076_private_military_receipt_count
		),
		"v076_monster_production_ready": _v076_monster_production_ready,
		"v076_monster_production_drain_failure_count": (
			_v076_monster_production_drain_failure_count
		),
		"v076_public_batch_entry_count": 0,
		"v076_shared_sushi_track_resolution_count": 0,
		"track_presentation_receipt_forward_count": (
			_track_presentation_receipt_forward_count
		),
		"last_track_presentation_receipt_id": _last_track_presentation_receipt_id,
		"playtest_pacing": pacing_snapshot(),
		"playtest_pace_change_count": _playtest_pace_change_count,
		"fast_forward_request_count": _fast_forward_request_count,
		"fast_forward_decision_stop_count": _fast_forward_decision_stop_count,
		"save_adapter_connected": false,
		"save_resume_enabled": false,
		"cutover_domain_count": CUTOVER_DOMAIN_COUNT,
		"connected_domain_count": int(
			runtime_debug.get("connected_domain_count", 0)
		),
		"ruleset": _ruleset_owner.call("debug_snapshot"),
		"runtime": runtime_debug,
		"combat_telemetry": telemetry_debug,
		"last_receipt": _last_receipt.duplicate(true),
		"last_new_game_receipt": _last_new_game_receipt.duplicate(true),
		"private_skill_issue_count": _private_skill_issue_count,
		"private_skill_submit_count": _private_skill_submit_count,
		"private_skill_owner_receipt_count": (
			_private_skill_owner_receipt_count
		),
		"session_sequence": _session_sequence,
		"new_game_transaction_in_progress": (
			_new_game_transaction_in_progress
		),
		"new_game_transaction_stage": _new_game_transaction_stage,
		"last_new_game_transaction_stage": (
			_last_new_game_transaction_stage
		),
		"pending_initialization_rollback": (
			_new_game_transaction_stage in [
				"prepare",
				"owner_initialize",
				"ruleset_session_commit",
				"owner_activate",
				"pre_publication",
				"finalize_runtime_publication",
				"finalize_ruleset_publication",
				"rollback",
			]
		),
		"new_game_reentry_rejection_count": (
			_new_game_reentry_rejection_count
		),
		"new_game_publication_count": _new_game_publication_count,
		"last_published_session_id": _last_published_session_id,
		"new_game_rollback_count": _new_game_rollback_count,
		"failed_genesis_hold_reason": _v076_failed_genesis_hold_reason,
		"failed_genesis_recovery": _v076_failed_genesis_recovery.duplicate(true),
	}


func _preview_map(parameters: Dictionary) -> Dictionary:
	var normalized := _ruleset_owner.call(
		"normalize_map_request",
		_map_request_from_parameters(parameters)
	) as Dictionary
	if not bool(normalized.get("accepted", false)):
		return normalized
	var map_request := normalized.get("request", {}) as Dictionary
	var preview := _runtime_owner.call("preview_map", map_request) as Dictionary
	if not bool(preview.get("accepted", false)):
		return preview
	return {
		"accepted": true,
		"reason_code": "v075_map_preview_generated",
		"ruleset_id": RULESET_ID,
		"map_request": map_request.duplicate(true),
		"map_genesis_receipt": (
			preview.get("map_genesis_receipt", {}) as Dictionary
		).duplicate(true),
	}


func _start_new_game(parameters: Dictionary) -> Dictionary:
	if _v076_manual_macro_active or not _v076_manual_macro_fault.is_empty():
		return {"accepted": false, "reason_code": "manual_macro_publication_pending"}
	if not _v076_failed_genesis_hold_reason.is_empty():
		return {"accepted": false, "reason_code": "v076_failed_genesis_requires_review"}
	if _new_game_transaction_in_progress:
		_new_game_reentry_rejection_count += 1
		return {
			"accepted": false,
			"reason_code": "v075_new_game_transaction_in_progress",
			"ruleset_id": RULESET_ID,
		}
	var runtime_idle := _runtime_owner.call(
		"validate_new_game_initialization_idle"
	) as Dictionary
	if not bool(runtime_idle.get("accepted", false)):
		return runtime_idle
	_new_game_transaction_in_progress = true
	_new_game_transaction_stage = "prepare"
	var result := _execute_new_game_transaction(parameters)
	_last_new_game_receipt = result.duplicate(true)
	_last_new_game_transaction_stage = (
		"complete"
		if bool(result.get("accepted", false))
		else _new_game_transaction_stage
	)
	_new_game_transaction_in_progress = false
	_new_game_transaction_stage = "idle"
	return result


func _new_game_publication_stage_authorized(required_stage: String) -> bool:
	return (
		_new_game_transaction_in_progress
		and required_stage == _new_game_transaction_stage
		and required_stage in [
			"publish_runtime_signals",
			"publish_ruleset_signal",
			"complete_runtime_publication",
		]
	)

func _commodity_setup_for_validated_chapter(chapter_contract: Dictionary) -> Dictionary:
	# Called only after ChapterRuntimeSetup validated the exact sealed contract.
	# This chapter-only resolver never consumes UI economics overrides.
	if str(chapter_contract.get("chapter_id", "")) not in [
		"chapter.01.first_starter_facility",
		"chapter.02.normal_paid_facility",
	]:
		return {}
	return {
		"economic_policy": "commodity_chain_candidate_v1",
		"profile_id": "commodity_chain_candidate_v1",
	}


func _execute_new_game_transaction(parameters: Dictionary) -> Dictionary:
	# Resolve only a sealed Catalog contract, never UI-provided role modifiers.
	var chapter_contract_value: Variant = parameters.get("chapter_start_contract", {})
	var chapter_game_parameters := parameters.duplicate(true)
	chapter_game_parameters.erase("chapter_start_contract")
	var candidate_chapter: Dictionary = chapter_contract_value as Dictionary if chapter_contract_value is Dictionary else {}
	var standard_mode := StandardCommodityCandidate.validate_request(parameters, candidate_chapter)
	if standard_mode.get("valid") != true:
		_new_game_transaction_stage = "standard_economic_mode_validation_failed"
		return {"accepted": false, "reason_code": str(standard_mode.get("reason_code", "standard_commodity_mode_invalid"))}
	chapter_game_parameters.erase(StandardCommodityCandidate.REQUEST_FIELD)
	var chapter_validation := ChapterRuntimeSetup.validate_request(chapter_contract_value, chapter_game_parameters)
	if not bool(chapter_validation.get("valid", false)):
		_new_game_transaction_stage = "chapter_validation_failed"
		return {"accepted": false, "reason_code": str(chapter_validation.get("reason_code", "chapter_setup_invalid"))}
	var chapter_contract: Dictionary = chapter_contract_value as Dictionary if chapter_contract_value is Dictionary else {}
	# This explicit, reversible chapter policy is separate from the sealed
	# Catalog game_parameters and progress identity. Only an explicit standard candidate opts in.
	var commodity_setup := _commodity_setup_for_validated_chapter(chapter_contract)
	if chapter_contract.is_empty():
		commodity_setup = (standard_mode.get("commodity_setup", {}) as Dictionary).duplicate(true)
	_v076_new_game_ruleset_checkpoint = _ruleset_owner.call("identity_snapshot") as Dictionary
	var player_count := int(parameters.get("player_count", 4))
	var seed_value := int(parameters.get("seed", DEFAULT_SEED))
	var v076_configuration := _ensure_v076_production_configuration(seed_value)
	if not bool(v076_configuration.get("accepted", false)):
		_new_game_transaction_stage = "v076_configuration_failed"
		return v076_configuration
	var publication_stage_authority := Callable(
		self,
		"_new_game_publication_stage_authorized"
	)
	var normalized := _ruleset_owner.call(
		"normalize_map_request",
		_map_request_from_parameters(parameters)
	) as Dictionary
	if not bool(normalized.get("accepted", false)):
		_new_game_transaction_stage = "validation_failed"
		return normalized
	var map_request := normalized.get("request", {}) as Dictionary
	var previous_session_sequence := _session_sequence
	var next_session_sequence := previous_session_sequence + 1
	var session_id := "session.v075.sample.%06d" % next_session_sequence
	var ruleset_prepared := _ruleset_owner.call(
		"prepare_new_game_activation",
		session_id,
		player_count,
		1,
		map_request,
		publication_stage_authority
	) as Dictionary
	if not bool(ruleset_prepared.get("accepted", false)):
		_new_game_transaction_stage = "ruleset_prepare_failed"
		return ruleset_prepared
	var ruleset_transaction_id := str(ruleset_prepared.get(
		"transaction_id",
		""
	))
	_new_game_transaction_stage = "owner_initialize"
	var prepare_args := [player_count, seed_value, false, false, map_request, false,
		publication_stage_authority, chapter_contract, commodity_setup]
	if _standard_journal.restoring:
		prepare_args.append(_standard_journal.restore_trade_id)
	var runtime_prepared := _runtime_owner.callv("prepare_new_game", prepare_args) as Dictionary
	if not bool(runtime_prepared.get("accepted", false)):
		var cancelled := _ruleset_owner.call(
			"rollback_new_game_activation",
			ruleset_transaction_id
		) as Dictionary
		_new_game_transaction_stage = "owner_initialize_failed"
		if not bool(cancelled.get("accepted", false)):
			return _application_transaction_rollback_failure(
				runtime_prepared,
				cancelled,
				{}
			)
		return _public_failure_projection(runtime_prepared)
	var runtime_transaction_id := str(runtime_prepared.get(
		"transaction_id",
		""
	))
	_new_game_transaction_stage = "ruleset_session_commit"
	var ruleset_committed := _ruleset_owner.call(
		"commit_prepared_new_game",
		ruleset_transaction_id
	) as Dictionary
	if not bool(ruleset_committed.get("accepted", false)):
		return _rollback_prepared_new_game(
			runtime_transaction_id,
			ruleset_transaction_id,
			previous_session_sequence,
			ruleset_committed
		)
	_session_sequence = next_session_sequence
	_new_game_transaction_stage = "owner_activate"
	var runtime_activated := _runtime_owner.call(
		"activate_prepared_new_game",
		runtime_transaction_id
	) as Dictionary
	if not bool(runtime_activated.get("accepted", false)):
		return _rollback_prepared_new_game(
			runtime_transaction_id,
			ruleset_transaction_id,
			previous_session_sequence,
			runtime_activated
		)
	if _v076_production_required:
		var monster_production := _v076_production_adapter.call(
			"configure_monster_production",
			_v076_kernel,
			seed_value,
			int(map_request.get("region_count", 0)),
			str(map_request.get("geography_complexity", ""))
		) as Dictionary
		if not bool(monster_production.get("accepted", false)):
			_v076_production_configuration_failure_count += 1
			return _rollback_prepared_new_game(
				runtime_transaction_id,
				ruleset_transaction_id,
				previous_session_sequence,
				{
					"accepted": false,
					"reason_code": str(monster_production.get(
						"reason",
						"v076_monster_production_configuration_failed"
					)),
				}
			)
		var world_time_binding := _runtime_owner.call("enable_v076_world_time", _v076_kernel) as Dictionary
		if not bool(world_time_binding.get("accepted", false)):
			return _rollback_prepared_new_game(runtime_transaction_id, ruleset_transaction_id, previous_session_sequence, world_time_binding)
		if not _v076_kernel.is_connected("tick_committed", _on_v076_tick_committed):
			_v076_kernel.connect("tick_committed", _on_v076_tick_committed)
		var consumer_binding := _v076_kernel.call("require_tick_consumer_ack", Callable(self, "_on_v076_tick_committed")) as Dictionary
		if not bool(consumer_binding.get("accepted", false)):
			return _rollback_prepared_new_game(runtime_transaction_id, ruleset_transaction_id, previous_session_sequence, consumer_binding)
		_v076_monster_production_ready = true
	_new_game_transaction_stage = "pre_publication"
	var runtime_sealed := _runtime_owner.call(
		"seal_prepared_new_game_publication",
		runtime_transaction_id
	) as Dictionary
	if not bool(runtime_sealed.get("accepted", false)):
		return _rollback_prepared_new_game(
			runtime_transaction_id,
			ruleset_transaction_id,
			previous_session_sequence,
			runtime_sealed
		)
	var ruleset_sealed := _ruleset_owner.call(
		"seal_committed_new_game_publication",
		ruleset_transaction_id
	) as Dictionary
	if not bool(ruleset_sealed.get("accepted", false)):
		return _rollback_prepared_new_game(
			runtime_transaction_id,
			ruleset_transaction_id,
			previous_session_sequence,
			ruleset_sealed
		)
	_new_game_transaction_stage = "finalize_runtime_publication"
	var started := _runtime_owner.call(
		"finalize_prepared_new_game_publication",
		runtime_transaction_id
	) as Dictionary
	if not bool(started.get("accepted", false)):
		return _rollback_prepared_new_game(
			runtime_transaction_id,
			ruleset_transaction_id,
			previous_session_sequence,
			started
		)
	_new_game_transaction_stage = "finalize_ruleset_publication"
	var activation := _ruleset_owner.call(
		"finalize_committed_new_game",
		ruleset_transaction_id
	) as Dictionary
	if not bool(activation.get("accepted", false)):
		return _rollback_prepared_new_game(
			runtime_transaction_id,
			ruleset_transaction_id,
			previous_session_sequence,
			activation
		)
	_clear_v076_retained_elapsed("new_session_committed")
	_v076_military_actor_by_submission.clear()
	_new_game_transaction_stage = "publish_runtime_signals"
	_runtime_owner.call(
		"emit_finalized_new_game_signals",
		runtime_transaction_id
	)
	_new_game_transaction_stage = "publish_ruleset_signal"
	_ruleset_owner.call(
		"emit_finalized_new_game",
		ruleset_transaction_id
	)
	_new_game_transaction_stage = "complete_runtime_publication"
	_runtime_owner.call(
		"complete_finalized_new_game_publication",
		runtime_transaction_id
	)
	_new_game_publication_count += 1
	_last_published_session_id = session_id
	_new_game_transaction_stage = "complete"
	return {
		"accepted": true,
		"reason_code": "v075_new_game_application_flow_committed",
		"ruleset_id": RULESET_ID,
		"sample_mode_id": SAMPLE_MODE_ID,
		"player_count": player_count,
		"local_human_count": 1,
		"ai_player_count": player_count - 1,
		"session_id": session_id,
		"match_id": str(started.get("match_id", "")),
		"seed": seed_value,
		"map_seed": int(map_request.get("map_seed", 0)),
		"region_count": int(map_request.get("region_count", 0)),
		"geography_complexity": str(
			map_request.get("geography_complexity", "")
		),
		"land_ocean_profile": str(
			map_request.get("land_ocean_profile", "")
		),
		"map_fingerprint": str(started.get("map_fingerprint", "")),
		"combat_balance_profile_id": str(
			started.get("combat_balance_profile_id", "")
		),
		"combat_balance_profile_fingerprint": str(
			started.get("combat_balance_profile_fingerprint", "")
		),
		"runtime_signal_publication_count": int(started.get(
			"runtime_signal_publication_count",
			0
		)),
		"ruleset_signal_publication_count": int(activation.get(
			"ruleset_signal_publication_count",
			0
		)),
		"pending_initialization_rollback": false,
	}


func _rollback_prepared_new_game(
	runtime_transaction_id: String,
	ruleset_transaction_id: String,
	previous_session_sequence: int,
	primary_failure: Dictionary
) -> Dictionary:
	_new_game_transaction_stage = "rollback"
	if _v076_production_required:
		_v076_production_ready = false
		_v076_monster_production_ready = false
		_v076_failed_genesis_hold_reason = "rollback_not_verified"
		if is_instance_valid(_v076_kernel) and _v076_kernel.is_connected("tick_committed", _on_v076_tick_committed):
			_v076_kernel.disconnect("tick_committed", _on_v076_tick_committed)
		var zero_work := _v076_failed_genesis_zero_work()
		var ruleset_before := _ruleset_owner.call("debug_snapshot") as Dictionary
		var ruleset_identity := ruleset_before.get("identity", {}) as Dictionary
		var ruleset_reversible: bool = ruleset_before.get("activation_publication_finalized") == false and ruleset_before.get("activation_publication_in_progress") == false and str(ruleset_before.get("activation_transaction_stage", "")) in ["prepared", "committed", "publication_sealed"] and ruleset_identity.has("published_activation_count") and ruleset_identity["published_activation_count"] == _v076_new_game_ruleset_checkpoint.get("published_activation_count", -1)
		var runtime_before := _runtime_owner.call("debug_snapshot") as Dictionary
		var runtime_reversible: bool = runtime_before.get("new_game_publication_count") == 0 and str(runtime_before.get("new_game_transaction_stage", "")) in ["owner_initialized", "owner_activated", "publication_sealed", "publication_finalized"]
		if not bool(zero_work.get("accepted", false)) or not ruleset_reversible or not runtime_reversible or _new_game_publication_count != 0 or not _last_published_session_id.is_empty():
			_v076_failed_genesis_hold_reason = str(zero_work.get("reason_code", "")) if not bool(zero_work.get("accepted", false)) else "v076_failed_genesis_publication_not_reversible"
			return _application_transaction_rollback_failure(primary_failure, {"accepted": false, "reason_code": "rollback_not_attempted_preserve_authority"}, {"accepted": false, "reason_code": _v076_failed_genesis_hold_reason})
	_session_sequence = previous_session_sequence
	var ruleset_rollback := _ruleset_owner.call(
		"rollback_new_game_activation",
		ruleset_transaction_id
	) as Dictionary
	if not bool(ruleset_rollback.get("accepted", false)):
		return _application_transaction_rollback_failure(primary_failure, ruleset_rollback, {"accepted": false, "reason_code": "runtime_abort_not_attempted_after_ruleset_failure"})
	var runtime_rollback := _runtime_owner.call(
		"abort_prepared_new_game",
		runtime_transaction_id,
		primary_failure
	) as Dictionary
	_new_game_rollback_count += 1
	var rollback_reason_variant: Variant = runtime_rollback.get("reason_code")
	var rollback_reason_is_string := (
		typeof(rollback_reason_variant) == TYPE_STRING
	)
	var runtime_rollback_failed := (
		runtime_rollback.is_empty()
		or not rollback_reason_is_string
		or (
			str(rollback_reason_variant)
			in [
				"prepared_new_game_abort_transaction_invalid",
				"initialization_failed_and_cleanup_failed",
			]
		)
		or runtime_rollback.has("cleanup_failure")
	)
	if (
		not bool(ruleset_rollback.get("accepted", false))
		or runtime_rollback_failed
	):
		return _application_transaction_rollback_failure(
			primary_failure,
			ruleset_rollback,
			runtime_rollback
		)
	if _v076_production_required:
		var recovered := _recover_v076_failed_genesis()
		if not bool(recovered.get("accepted", false)):
			return _application_transaction_rollback_failure(primary_failure, ruleset_rollback, recovered)
	_clear_v076_retained_elapsed("new_session_rollback")
	return _public_failure_projection(runtime_rollback)


func _v076_failed_genesis_zero_work() -> Dictionary:
	var names := ["V076DeterministicKernel", "V076MilitaryPhysicalEtaOwnerV1", "V076V075ProductionAdapterV1", "V076PrivateDirectActionInputOwnerV1"]
	var old_nodes := [_v076_kernel, _v076_eta_owner, _v076_production_adapter, _v076_private_direct_action_owner]
	for i in range(names.size()):
		if not is_instance_valid(old_nodes[i]) or (old_nodes[i] as Node).get_parent() != self or get_node_or_null(names[i]) != old_nodes[i]:
			return {"accepted": false, "reason_code": "v076_failed_genesis_topology_invalid"}
	var clock := _v076_kernel.call("debug_snapshot") as Dictionary
	for key in ["current_tick", "elapsed_remainder_us", "pending_command_count", "accepted_command_count", "root_command_count", "derived_command_count", "derived_outbox_count", "executed_command_count"]:
		if typeof(clock.get(key)) != TYPE_INT or int(clock[key]) != 0:
			return {"accepted": false, "reason_code": "v076_failed_genesis_has_accepted_work"}
	if int(clock.get("next_authority_sequence", -1)) != 1:
		return {"accepted": false, "reason_code": "v076_failed_genesis_sequence_not_pristine"}
	if str(clock.get("tick_consumer_failure", "")) != "":
		return {"accepted": false, "reason_code": "v076_failed_genesis_consumer_failed"}
	var captured := _v076_kernel.call("capture_snapshot") as Dictionary
	if not bool(captured.get("accepted", false)):
		return {"accepted": false, "reason_code": "v076_failed_genesis_capture_not_safe"}
	var timing := (captured.get("snapshot", {}) as Dictionary).get("world_time", {}) as Dictionary
	if not timing.is_empty():
		if typeof(timing.get("world_tick")) != TYPE_INT or typeof(timing.get("frozen_tick_total")) != TYPE_INT or not (timing.get("phase") is Dictionary) or not (timing.get("completed_phases") is Dictionary) or not (timing.get("input_history") is Array):
			return {"accepted": false, "reason_code": "v076_failed_genesis_timing_shape_invalid"}
		if int(timing["world_tick"]) != 0 or int(timing["frozen_tick_total"]) != 0 or not (timing["phase"] as Dictionary).is_empty() or not (timing["completed_phases"] as Dictionary).is_empty() or not (timing["input_history"] as Array).is_empty():
			return {"accepted": false, "reason_code": "v076_failed_genesis_has_timing_inputs"}
	var input_state := _v076_private_direct_action_owner.call("debug_snapshot") as Dictionary
	for key in ["submission_count", "settlement_count", "damage_settlement_count", "intake_settlement_count"]:
		if typeof(input_state.get(key)) != TYPE_INT or int(input_state[key]) != 0:
			return {"accepted": false, "reason_code": "v076_failed_genesis_has_input_work"}
	if not (input_state.get("intake_settlement_order") is Array) or not (input_state["intake_settlement_order"] as Array).is_empty():
		return {"accepted": false, "reason_code": "v076_failed_genesis_has_intake_order"}
	var adapter_state := _v076_production_adapter.call("debug_snapshot") as Dictionary
	for key in ["monster_plan_prepare_count", "monster_root_submission_count", "monster_terminal_receipt_attempt_count", "monster_terminal_receipt_commit_count"]:
		if typeof(adapter_state.get(key)) != TYPE_INT or int(adapter_state[key]) != 0:
			return {"accepted": false, "reason_code": "v076_failed_genesis_has_adapter_work"}
	return {"accepted": true, "reason_code": "v076_failed_genesis_zero_work", "clock": clock, "input": input_state, "adapter": adapter_state}


func _recover_v076_failed_genesis() -> Dictionary:
	# Only unpublished, zero-work initialization may be replaced. Never a live run.
	if not _new_game_transaction_in_progress or _new_game_transaction_stage != "rollback" or _new_game_publication_count != 0 or not _last_published_session_id.is_empty():
		return {"accepted": false, "reason_code": "v076_failed_genesis_not_unpublished"}
	var idle := _runtime_owner.call("validate_new_game_initialization_idle") as Dictionary
	if not bool(idle.get("accepted", false)):
		return {"accepted": false, "reason_code": "v076_failed_genesis_runtime_not_idle"}
	var ruleset := _ruleset_owner.call("identity_snapshot") as Dictionary
	if str(ruleset.get("activation_transaction_stage", "")) != "idle" or ruleset.get("pending_initialization_rollback") != false:
		return {"accepted": false, "reason_code": "v076_failed_genesis_ruleset_not_idle"}
	for key in ["activation_count", "last_session_id", "published_activation_count"]:
		if not ruleset.has(key) or not _v076_new_game_ruleset_checkpoint.has(key) or ruleset[key] != _v076_new_game_ruleset_checkpoint[key]:
			return {"accepted": false, "reason_code": "v076_failed_genesis_ruleset_checkpoint_mismatch"}
	var zero_work := _v076_failed_genesis_zero_work()
	if not bool(zero_work.get("accepted", false)):
		return zero_work
	var clock := zero_work["clock"] as Dictionary
	var input_state := zero_work["input"] as Dictionary
	var adapter_state := zero_work["adapter"] as Dictionary
	var names := ["V076DeterministicKernel", "V076MilitaryPhysicalEtaOwnerV1", "V076V075ProductionAdapterV1", "V076PrivateDirectActionInputOwnerV1"]
	var old_nodes := [_v076_kernel, _v076_eta_owner, _v076_production_adapter, _v076_private_direct_action_owner]
	# Load the existing authored composition at runtime to avoid a preload cycle.
	var packed := load("res://scenes/runtime/V075RuntimeComposition.tscn") as PackedScene
	if packed == null:
		return {"accepted": false, "reason_code": "v076_failed_genesis_scene_missing"}
	var template := packed.instantiate()
	var replacements: Array[Node] = []
	var indices: Array[int] = []
	var old_ids: Array[int] = []
	for i in range(names.size()):
		var fresh := template.get_node_or_null(names[i])
		var old := old_nodes[i] as Node
		if fresh == null or fresh.get_script() != old.get_script() or not old.unique_name_in_owner or old.owner != self:
			template.free()
			return {"accepted": false, "reason_code": "v076_failed_genesis_scene_binding_mismatch"}
		replacements.append(fresh)
		indices.append(old.get_index())
		old_ids.append(old.get_instance_id())
	for fresh in replacements:
		fresh.owner = null
		template.remove_child(fresh)
	for i in range(old_nodes.size() - 1, -1, -1):
		var old := old_nodes[i] as Node
		remove_child(old)
		old.free()
	var new_ids: Array[int] = []
	for i in range(replacements.size()):
		var fresh := replacements[i]
		add_child(fresh)
		move_child(fresh, indices[i])
		fresh.owner = self
		fresh.unique_name_in_owner = true
		new_ids.append(fresh.get_instance_id())
	template.free()
	_clear_v076_retained_elapsed("kernel_replaced")
	_v076_kernel = replacements[0]
	_v076_eta_owner = replacements[1]
	_v076_production_adapter = replacements[2]
	_v076_private_direct_action_owner = replacements[3]
	var adapter_binding := _v076_production_adapter.call("bind_runtime_owner", _runtime_owner) as Dictionary
	var runtime_binding := _runtime_owner.call("bind_v076_monster_production_adapter", _v076_production_adapter) as Dictionary
	_v076_failed_genesis_recovery = {"replacement_count": 4, "old_instance_ids": old_ids, "new_instance_ids": new_ids, "accepted_business_work_discarded": false, "old_kernel_debug": clock.duplicate(true), "old_input_debug": input_state.duplicate(true), "old_adapter_debug": adapter_state.duplicate(true)}
	if not bool(adapter_binding.get("accepted", false)) or not bool(runtime_binding.get("accepted", false)):
		return {"accepted": false, "reason_code": "v076_failed_genesis_rebinding_failed"}
	_v076_production_seed = 0
	_v076_failed_genesis_hold_reason = ""
	return {"accepted": true, "reason_code": "v076_failed_genesis_recovered"}


func _application_transaction_rollback_failure(
	primary_failure: Dictionary,
	ruleset_rollback: Dictionary,
	runtime_rollback: Dictionary
) -> Dictionary:
	return {
		"schema": "V075ApplicationNewGameTransactionFailureV1",
		"accepted": false,
		"reason_code": "v075_new_game_transaction_rollback_failed",
		"primary_failure": _public_failure_projection(primary_failure),
		"ruleset_rollback": _public_failure_projection(ruleset_rollback),
		"runtime_rollback": _public_failure_projection(runtime_rollback),
	}


func _public_failure_field_has_safe_type(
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


func _public_failure_projection(source: Dictionary) -> Dictionary:
	var projection: Dictionary = {}
	for field_name in [
		"schema",
		"accepted",
		"reason_code",
		"ruleset_id",
		"failed_stage",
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
		if (
			source.has(field_name)
			and _public_failure_field_has_safe_type(
				field_name,
				source.get(field_name)
			)
		):
			projection[field_name] = source.get(field_name)
	for nested_field_name in [
		"primary_initialization_failure",
		"cleanup_failure",
		"detail",
		"cleanup",
	]:
		if (
			source.has(nested_field_name)
			and source.get(nested_field_name) is Dictionary
		):
			projection[nested_field_name] = _public_failure_projection(
				source.get(nested_field_name) as Dictionary
			)
	return projection


func _map_request_from_parameters(parameters: Dictionary) -> Dictionary:
	return {
		"map_seed": int(parameters.get(
			"map_seed",
			parameters.get("seed", DEFAULT_SEED)
		)),
		"region_count": int(parameters.get("region_count", 16)),
		"geography_complexity": str(
			parameters.get("geography_complexity", "STANDARD")
		),
		"land_ocean_profile": str(
			parameters.get("land_ocean_profile", "BALANCED")
		),
	}


func _bind_receipt(
	intent_id: String,
	intent_kind: String,
	result: Dictionary
) -> Dictionary:
	var receipt := result.duplicate(true)
	if not receipt.has("accepted") and receipt.has("success"):
		receipt["accepted"] = bool(receipt.get("success", false))
	receipt["schema"] = "V075ApplicationReceiptV1"
	receipt["intent_id"] = intent_id
	receipt["intent_kind"] = intent_kind
	receipt["ruleset_id"] = RULESET_ID
	return receipt


func _publish_receipt(receipt: Dictionary, immediate := false) -> Dictionary:
	_last_receipt = receipt.duplicate(true)
	_emit_or_queue_v076_receipt(receipt.duplicate(true), immediate)
	return receipt


func _publish_intent_rejection(
	intent_id: String,
	intent_kind: String,
	parameters: Dictionary,
	reason_code: String,
	immediate := false
) -> Dictionary:
	var rejection := _reject(intent_id, intent_kind, reason_code)
	if intent_kind == PRIVATE_SKILL_INTENT_KIND:
		return _publish_owner_private_receipt(
			_bind_owner_private_skill_receipt(
				intent_id,
				intent_kind,
				"",
				parameters,
				rejection
			),
			immediate
		)
	return _publish_receipt(rejection, immediate)


func _bind_owner_private_skill_receipt(
	intent_id: String,
	intent_kind: String,
	actor_id: String,
	parameters: Dictionary,
	result: Dictionary
) -> Dictionary:
	var accepted := bool(result.get("accepted", false))
	return {
		"schema": "V075OwnerPrivateApplicationReceiptV1",
		"accepted": accepted,
		"reason_code": str(result.get(
			"reason_code",
			"private_skill_request_rejected"
		)),
		"event_kind": (
			"monster_private_skill_requested"
			if accepted
			else "monster_private_skill_request_rejected"
		),
		"combat_channel": "private_instant_serial",
		"receipt_scope": "owner_private",
		"request_status": "accepted" if accepted else "rejected",
		"owner_player_id": actor_id,
		"source_instance_id": str(parameters.get(
			"source_instance_id",
			""
		)),
		"skill_definition_id": str(parameters.get(
			"skill_definition_id",
			""
		)),
		"intent_id": intent_id,
		"intent_kind": intent_kind,
		"ruleset_id": RULESET_ID,
	}


func _publish_owner_private_receipt(receipt: Dictionary, immediate := false) -> Dictionary:
	_private_skill_owner_receipt_count += 1
	_last_receipt = {
		"schema": "V075ApplicationReceiptRedactionV1",
		"accepted": bool(receipt.get("accepted", false)),
		"receipt_scope": "owner_private_redacted",
		"ruleset_id": RULESET_ID,
	}
	if (
		immediate or not _v076_bounded_ui_port_valid()
		or not _queue_v076_projection_event("private_receipt", receipt)
	):
		owner_private_receipt_ready.emit(receipt.duplicate(true))
	return receipt


func _publish_owner_private_military_receipt(
	receipt_id: String,
	actor_id: String,
	result: Dictionary
) -> Dictionary:
	if actor_id.is_empty() or actor_id != str(_runtime_owner.call("local_player_id")):
		# Non-local/unknown ACKs never enter the human FIFO, status, LastReceipt
		# or owner-private signal. No source/actor identity is returned.
		return {"schema": "V075ApplicationReceiptRedactionV1", "accepted": bool(result.get("accepted", false)), "receipt_scope": "owner_private_redacted", "ruleset_id": RULESET_ID}
	## Military acknowledgements share the established owner-private signal but
	## expose no card, target, route, asset, damage, or mission-lock payload on
	## the generic/public receipt projection.
	_v076_private_military_receipt_count += 1
	var accepted := bool(result.get("accepted", false))
	var reason_code := str(result.get("reason_code", ""))
	if reason_code.is_empty():
		reason_code = str(result.get("reason", ""))
	if reason_code.is_empty():
		if not accepted:
			reason_code = "v076_production_military_action_rejected"
		elif typeof(result.get("withdrawn")) == TYPE_BOOL and bool(result.get("withdrawn")):
			reason_code = "military_withdrawal_completed"
		else:
			# Only this authored intake acknowledgement is a known dispatch.
			# Never flatten arbitrary sink reasons, targets or damage into the DTO.
			var sink_value: Variant = result.get("sink_receipt")
			if sink_value is Dictionary:
				var sink := sink_value as Dictionary
				if (
					typeof(sink.get("accepted")) == TYPE_BOOL
					and bool(sink.get("accepted"))
					and str(sink.get("reason_code", "")) == "military_dispatch_ordered"
				):
					reason_code = "military_dispatch_ordered"
	var private_receipt := {
		"schema": V076_PRODUCTION_MILITARY_RECEIPT_SCHEMA,
		"accepted": accepted,
		"reason_code": reason_code,
		"event_kind": (
			"military_direct_action_acknowledged"
			if accepted
			else "military_direct_action_rejected"
		),
		"receipt_scope": "owner_private",
		"request_status": "accepted" if accepted else "rejected",
		"owner_player_id": actor_id,
		"receipt_id": receipt_id,
		"ruleset_id": RULESET_ID,
	}
	_last_receipt = {
		"schema": "V075ApplicationReceiptRedactionV1",
		"accepted": accepted,
		"receipt_scope": "owner_private_redacted",
		"ruleset_id": RULESET_ID,
	}
	if not _queue_v076_projection_event("private_receipt", private_receipt):
		owner_private_receipt_ready.emit(private_receipt.duplicate(true))
	return private_receipt


func _reject(
	intent_id: String,
	intent_kind: String,
	reason_code: String
) -> Dictionary:
	return {
		"schema": "V075ApplicationReceiptV1",
		"accepted": false,
		"reason_code": reason_code,
		"intent_id": intent_id,
		"intent_kind": intent_kind,
		"ruleset_id": RULESET_ID,
	}


func _on_runtime_state_changed(snapshot: Dictionary) -> void:
	# The shell builds its initial lobby once before the first render. Keep the
	# pre-match idle bootstrap synchronous: an empty published snapshot would
	# otherwise report "presenting" and permanently cache New Game as disabled.
	# There is no committed gameplay event, captured job or older FIFO to skip.
	if _v076_bounded_ui_port_valid() and not _v076_projection_capture_active and _v076_projection_fifo.is_empty() and is_instance_valid(_runtime_owner) and _runtime_owner.get_script() == PlayerMapReadOwner and str(_runtime_owner.call("phase")) == "idle" and not bool(snapshot.get("match_started", false)):
		_publish_v076_complete_snapshot(snapshot)
		return
	if _v076_projection_capture_active or not _v076_projection_fifo.is_empty() or _v076_bounded_ui_port_valid():
		_v076_projection_fifo.append({"kind": "snapshot", "payload": snapshot.duplicate(true)})
		if _v076_manual_macro_capturing_pacing():
			_publish_pacing_state_if_decision_changed()
		return
	_publish_v076_complete_snapshot(snapshot)


func _publish_v076_complete_snapshot(snapshot: Dictionary) -> void:
	var snapshot_copy_started_usec: int = Time.get_ticks_usec() if _v076_boundary_leaf_profile_enabled else 0
	_v076_last_published_snapshot = snapshot.duplicate(true)
	if _v076_boundary_leaf_profile_enabled:
		_record_combat_frame_performance("projection_snapshot_copy", Time.get_ticks_usec() - snapshot_copy_started_usec)
	var projection_started_usec := Time.get_ticks_usec()
	_v076_projection_observer_timing_depth += 1
	projection_changed.emit(snapshot)
	_v076_projection_observer_timing_depth -= 1
	_record_combat_frame_performance("projection_observers", Time.get_ticks_usec() - projection_started_usec)
	if not _v076_projection_barrier_active():
		var pacing_started_usec := Time.get_ticks_usec()
		_publish_pacing_state_if_decision_changed()
		_record_combat_frame_performance("pacing_observer_refresh", Time.get_ticks_usec() - pacing_started_usec)


func _on_final_settlement_committed(settlement: Dictionary) -> void:
	if _queue_v076_projection_event("final", settlement):
		return
	_clear_v076_retained_elapsed("final_settlement")
	_v076_military_actor_by_submission.clear()
	final_settlement_presented.emit(settlement.duplicate(true))


func _on_runtime_fault(receipt: Dictionary) -> void:
	if _queue_v076_projection_event("fault", receipt):
		return
	_clear_v076_retained_elapsed("runtime_fault")
	runtime_fault_presented.emit(receipt.duplicate(true))


func _on_public_resolution_presented(receipt: Dictionary) -> void:
	if _queue_v076_projection_event("resolution", receipt):
		return
	public_resolution_ready.emit(receipt.duplicate(true))


func _on_playtest_observation_ready(receipt: Dictionary) -> void:
	if _queue_v076_projection_event("observation", receipt):
		return
	playtest_observation_ready.emit(receipt.duplicate(true))


func _on_deck_lifecycle_presentation_receipt_ready(
	receipt: Dictionary
) -> void:
	# This is an owner-private presentation bridge.  It forwards the immutable
	# authority receipt and never submits a gameplay intent.
	if not _queue_v076_projection_event("deck", receipt):
		deck_lifecycle_presentation_receipt_ready.emit(receipt.duplicate(true))


func _on_track_presentation_receipt_ready(receipt: Dictionary) -> void:
	# The RuntimeOwner remains the sole authority.  This flow signal is only an
	# immutable transport bridge to the already-bound GameScreen Director.
	_track_presentation_receipt_forward_count += 1
	_last_track_presentation_receipt_id = str(receipt.get(
		"receipt_id",
		receipt.get("request_id", "")
	))
	if not _queue_v076_projection_event("track", receipt):
		track_presentation_receipt_ready.emit(receipt.duplicate(true))



func _v076_projection_barrier_active() -> bool:
	return _v076_manual_macro_active or _v076_projection_capture_active or not _v076_projection_fifo.is_empty() or not _v076_projection_barrier_fault.is_empty()


func _v076_has_pending_private_skill_intent(intent_id: String) -> bool:
	for buffered in _v076_ai_buffered_inputs:
		if str(buffered.get("intent_id", "")).strip_edges() == intent_id:
			return true
	return _v076_has_queued_receipt_for_intent(intent_id, true)


func _v076_has_queued_receipt_for_intent(intent_id: String, private_only: bool) -> bool:
	for event in _v076_projection_fifo:
		var kind := str(event.get("kind", ""))
		if kind == "private_receipt" or (kind == "receipt" and not private_only):
			var receipt: Variant = event.get("payload")
			if not receipt is Dictionary:
				continue
			var id_field := "intent_id"
			if not private_only and kind == "private_receipt" \
					and receipt.get("schema") == V076_PRODUCTION_MILITARY_RECEIPT_SCHEMA:
				id_field = "receipt_id"
			if str(receipt.get(id_field, "")).strip_edges() == intent_id:
				return true
	return false


func _on_v076_projection_capture_ready(sequence: int) -> void:
	# Source is the actual bound Owner signal; no caller-provided partial DTO.
	if not _v076_projection_capture_active:
		_fail_v076_projection_barrier("projection_capture_outside_tick")
		return
	_v076_projection_fifo.append({"kind": "captured_projection", "sequence": sequence})
	if _v076_manual_macro_capturing_pacing():
		_publish_pacing_state_if_decision_changed()


func _queue_v076_projection_event(kind: String, payload: Dictionary) -> bool:
	# Root-shell Pause runs before its one-shot lobby model is constructed.
	# Its idle receipt must preserve the original immediate transport path too;
	# delaying only this receipt would still report an empty "presenting" phase.
	if not _v076_projection_capture_active and _v076_projection_fifo.is_empty() and _v076_bounded_ui_port_valid() and is_instance_valid(_runtime_owner) and _runtime_owner.get_script() == PlayerMapReadOwner and str(_runtime_owner.call("phase")) == "idle":
		return false
	if not _v076_projection_capture_active and not _v076_bounded_ui_port_valid():
		return false
	_v076_projection_fifo.append({"kind": kind, "payload": payload.duplicate(true)})
	return true


func _on_v076_combat_presentation_cue_ready(cue: Dictionary) -> void:
	if not _queue_v076_projection_event("combat_cue", cue):
		combat_presentation_cue_ready.emit(cue.duplicate(true))


func _drain_one_v076_projection_event() -> void:
	if _v076_projection_fifo.is_empty():
		return
	var entry: Dictionary = _v076_projection_fifo[0]
	if int(entry.get("bounded_ui_sequence", 0)) > 0:
		if _poll_v076_bounded_ui_head(entry):
			_finish_v076_projection_event()
		return
	# Calculation may overlap for two independently captured events; publication
	# still uses this exact FIFO head, with one fresh admission per render.
	var projection_prefetch_started_usec: int = Time.get_ticks_usec() if _v076_boundary_leaf_profile_enabled else 0
	_runtime_owner.call("prefetch_v076_captured_projection_job", self)
	if _v076_boundary_leaf_profile_enabled:
		_record_combat_frame_performance("projection_fifo_prefetch", Time.get_ticks_usec() - projection_prefetch_started_usec)
	var kind := str(entry.get("kind", ""))
	if kind == "captured_projection":
		var projection_poll_started_usec: int = Time.get_ticks_usec() if _v076_boundary_leaf_profile_enabled else 0
		var completed := _runtime_owner.call(
			"poll_v076_captured_projection", self, int(entry["sequence"])
		) as Dictionary
		if _v076_boundary_leaf_profile_enabled:
			_record_combat_frame_performance("projection_fifo_poll", Time.get_ticks_usec() - projection_poll_started_usec)
			# Numeric diagnostics only; the original result checks remain below.
			match str(completed.get("status", "")):
				"ready":
					_record_combat_frame_performance("projection_fifo_poll_ready_fallback" if bool(completed.get("used_synchronous_fallback", false)) else "projection_fifo_poll_ready_worker", 0)
				"pending":
					_record_combat_frame_performance("projection_fifo_poll_pending", 0)
				_:
					_record_combat_frame_performance("projection_fifo_poll_invalid", 0)
		if str(completed.get("status", "")) == "pending":
			return
		if str(completed.get("status", "")) != "ready":
			_fail_v076_projection_barrier(str(completed.get("reason_code", "projection_completion_failed")))
			return
		_begin_v076_bounded_ui_head(entry)
		_publish_v076_complete_snapshot(completed.get("snapshot", {}) as Dictionary)
	else:
		_begin_v076_bounded_ui_head(entry)
		var payload: Dictionary = entry.get("payload", {}) as Dictionary
		match kind:
			"receipt":
				receipt_ready.emit(payload.duplicate(true))
			"snapshot":
				_publish_v076_complete_snapshot(payload)
			"combat_cue":
				combat_presentation_cue_ready.emit(payload.duplicate(true))
			"private_receipt":
				owner_private_receipt_ready.emit(payload.duplicate(true))
			"resolution":
				public_resolution_ready.emit(payload.duplicate(true))
			"deck":
				deck_lifecycle_presentation_receipt_ready.emit(payload.duplicate(true))
			"track":
				track_presentation_receipt_ready.emit(payload.duplicate(true))
			"pacing":
				pacing_state_changed.emit(payload.duplicate(true))
			"observation":
				playtest_observation_ready.emit(payload.duplicate(true))
			"final":
				_clear_v076_retained_elapsed("final_settlement")
				_v076_military_actor_by_submission.clear()
				final_settlement_presented.emit(payload.duplicate(true))
			"fault":
				_clear_v076_retained_elapsed("runtime_fault")
				runtime_fault_presented.emit(payload.duplicate(true))
			_:
				_fail_v076_projection_barrier("projection_fifo_kind_invalid")
				return
	_v076_bounded_ui_emission_open = false
	if int(entry.get("bounded_ui_sequence", 0)) > 0 and not _poll_v076_bounded_ui_head(entry):
		return
	_finish_v076_projection_event()


func _finish_v076_projection_event() -> void:
	# Publish at most ONE complete event per render; original observers remain
	# intact. Keep the head present during callbacks so input stays blocked.
	var projection_fifo_tail_started_usec: int = Time.get_ticks_usec() if _v076_boundary_leaf_profile_enabled else 0
	_v076_projection_fifo.pop_front()
	_v076_projection_delivered_count += 1
	if _v076_projection_fifo.is_empty():
		var completed_publication_wait := _v076_projection_barrier_elapsed_us > 0
		if str(_runtime_owner.call("phase")) in ["settled", "failed"]:
			_v076_projection_barrier_elapsed_us = 0
			_clear_v076_retained_elapsed("terminal_phase")
		else:
			_v076_pending_elapsed_us += _v076_projection_barrier_elapsed_us
			_v076_projection_barrier_elapsed_us = 0
		if not (_v076_manual_macro_active and _v076_manual_macro_pacing_at_capture):
			_publish_pacing_state_if_decision_changed(completed_publication_wait)
	if _v076_boundary_leaf_profile_enabled:
		_record_combat_frame_performance("projection_fifo_tail", Time.get_ticks_usec() - projection_fifo_tail_started_usec)


func _fail_v076_projection_barrier(reason: String) -> void:
	if not _v076_projection_barrier_fault.is_empty():
		return
	_v076_bounded_ui_emission_open = false
	_v076_projection_barrier_fault = reason if not reason.is_empty() else "projection_publication_failed"
	# Latch before notifying input observers. Leave committed presentation in the FIFO.
	_cancel_all_v076_buffered_inputs(PROJECTION_FAULT_INPUT_REASON)
	runtime_fault_presented.emit({
		"accepted": false, "reason_code": _v076_projection_barrier_fault,
		"player_message": "行动画面暂时无法完成，请重新启动试玩",
	})


func projection_publication_snapshot() -> Dictionary:
	return {
		"pending": _v076_projection_barrier_active(),
		"experimental_worker_enabled": _v076_map_worker_candidate_enabled,
		"capture_active": _v076_projection_capture_active,
		"pending_event_count": _v076_projection_fifo.size(),
		"delivered_event_count": _v076_projection_delivered_count,
		"barrier_retained_elapsed_us": _v076_projection_barrier_elapsed_us,
		"fault_reason": _v076_projection_barrier_fault,
		"writes_authority": false,
	}


func _exit_tree() -> void:
	if is_instance_valid(_runtime_owner):
		_runtime_owner.call("close_v076_manual_macro_boundary_for_shutdown", self)
	_v076_manual_macro_active = false
	_v076_manual_macro_authority_pending = false
	_v076_manual_macro_pacing_at_capture = false
	_v076_manual_macro_intent = {}
	_v076_projection_pacing_dispatch_intent = {}
	_v076_bounded_ui_emission_open = false
	_v076_bounded_ui_sequence = 0
	_v076_bounded_ui_port = null
	# Teardown discards only transport inputs, never serializes/rolls back
	# partially committed authority. Mid-Tick restart remains blocked by FIFO.
	_cancel_all_v076_buffered_inputs("flow_exit")
	if _v076_monster_receipt_drain_pending_enabled and is_instance_valid(_v076_production_adapter):
		_v076_production_adapter.call("close_monster_production_receipt_drain", self)
	if _v076_private_damage_pending_enabled and is_instance_valid(_v076_private_direct_action_owner):
		_v076_private_direct_action_owner.call("close_pending_completed_submission_for_shutdown", self)
	_clear_v076_private_tick_cursor()
	# Teardown is the sole permitted blocking join; never drop a live Thread.
	if is_instance_valid(_runtime_owner):
		_runtime_owner.call("close_v076_batch_maintenance_for_shutdown", self)
		_runtime_owner.call("close_v076_projection_publication", self)
	_v076_projection_fifo = []
	_v076_projection_capture_active = false
	_v076_projection_barrier_elapsed_us = 0
	_v076_ai_pending_tick = 0
	_v076_ai_pending_nonce = 0
	_v076_ai_pending_owner_capture = false
	_v076_batch_runtime_active = false
	_v076_batch_maintenance_requested = false
	_v076_ai_pending_fault = ""
	_clear_v076_retained_elapsed("flow_exit")
	if is_instance_valid(_runtime_owner):
		_runtime_owner.call("set_playtest_pace_multiplier", 1)


func _emit_or_queue_v076_receipt(receipt: Dictionary, immediate: bool) -> void:
	# Transport/rejected input feedback changes no authority and cannot extend
	# the publication FIFO. OFF retains the original immediate receipt path.
	var publication_feedback: bool = not bool(receipt.get("accepted", false)) and str(receipt.get("reason_code", "")) == "projection_publication_pending"
	var manual_feedback: bool = _v076_manual_macro_active and not _v076_manual_macro_official_ack and not bool(receipt.get("accepted", false))
	if immediate or publication_feedback or manual_feedback \
			or (not _v076_bounded_ui_port_valid() and not _v076_manual_macro_active) \
			or not _queue_v076_projection_event("receipt", receipt):
		receipt_ready.emit(receipt)


func bind_bounded_ui_render_port(screen: Node) -> bool:
	if not (OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER") == "1" or OS.get_environment("V076_SCREEN_PROJECTION_STEPS") == "1") or get_script() != load("res://scripts/v075_runtime/v075_application_flow.gd") or not is_instance_valid(screen) or screen.get_script() != load("res://scripts/ui/v075/v075_sample_game_screen.gd") or screen.get("_v075_flow") != self or _v076_bounded_ui_sequence != 0:
		return false
	if OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER") != "1" and not bool(screen.call("screen_projection_steps_contract_ready")):
		return false
	var ancestor: Node = self
	while is_instance_valid(ancestor) and ancestor.scene_file_path != "res://scenes/main.tscn":
		ancestor = ancestor.get_parent()
	if not is_instance_valid(ancestor) or not ancestor.is_ancestor_of(screen):
		return false
	if is_instance_valid(_v076_bounded_ui_port) and _v076_bounded_ui_port != screen:
		return false
	_v076_bounded_ui_port = screen
	return true


# Independent prototype stays disabled until the complete input contract is tested.
func _v076_ui_render_protocol_enabled() -> bool:
	if OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER") == "1":
		return true
	if OS.get_environment("V076_SCREEN_PROJECTION_STEPS") != "1":
		return false
	return is_instance_valid(_v076_bounded_ui_port) and bool(_v076_bounded_ui_port.call("screen_projection_steps_contract_ready"))


func _v076_bounded_ui_port_valid() -> bool:
	return _v076_ui_render_protocol_enabled() and get_script() == load("res://scripts/v075_runtime/v075_application_flow.gd") and is_instance_valid(_v076_bounded_ui_port) and _v076_bounded_ui_port.is_inside_tree() and _v076_bounded_ui_port.get_script() == load("res://scripts/ui/v075/v075_sample_game_screen.gd") and _v076_bounded_ui_port.get("_v075_flow") == self


func claim_bounded_ui_publication_scope(screen: Node) -> int:
	return _v076_bounded_ui_sequence if _v076_bounded_ui_emission_open and _v076_bounded_ui_port_valid() and screen == _v076_bounded_ui_port else 0


func current_bounded_ui_publication_sequence(screen: Node) -> int:
	return _v076_bounded_ui_sequence if _v076_bounded_ui_port_valid() and screen == _v076_bounded_ui_port else 0


func _begin_v076_bounded_ui_head(entry: Dictionary) -> void:
	if not _v076_bounded_ui_port_valid():
		_v076_bounded_ui_fallback += int(OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER") == "1")
		return
	_v076_bounded_ui_next_sequence += 1
	_v076_bounded_ui_sequence = _v076_bounded_ui_next_sequence
	_v076_bounded_ui_emission_open = true
	if not bool(_v076_bounded_ui_port.call("begin_bounded_projection_publication", self)):
		_v076_bounded_ui_emission_open = false
		_v076_bounded_ui_sequence = 0
		_v076_bounded_ui_fallback += 1
		return
	entry["bounded_ui_sequence"] = _v076_bounded_ui_sequence


func _poll_v076_bounded_ui_head(entry: Dictionary) -> bool:
	if not _v076_bounded_ui_port_valid() or int(entry.get("bounded_ui_sequence", 0)) != _v076_bounded_ui_sequence:
		_fail_v076_projection_barrier("bounded_ui_port_lost")
		return false
	var result: Dictionary = _v076_bounded_ui_port.call("poll_bounded_projection_publication", self) as Dictionary
	if str(result.get("status", "")) == "pending":
		return false
	if str(result.get("status", "")) != "ready" or not bool(_v076_bounded_ui_port.call("finish_bounded_projection_publication", self)):
		_fail_v076_projection_barrier(str(result.get("reason_code", "bounded_ui_completion_failed")))
		return false
	_v076_bounded_ui_sequence = 0
	_v076_bounded_ui_completed += 1
	return true


func bounded_ui_publication_snapshot() -> Dictionary:
	return {"enabled": OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER") == "1", "pending": _v076_bounded_ui_sequence > 0, "issued_event_sequence": _v076_bounded_ui_sequence, "completed_event_count": _v076_bounded_ui_completed, "fallback_event_count": _v076_bounded_ui_fallback, "queued_event_count": _v076_projection_fifo.size(), "fault_reason": _v076_projection_barrier_fault, "writes_authority": false}
