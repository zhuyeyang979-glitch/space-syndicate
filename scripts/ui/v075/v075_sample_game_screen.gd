extends "res://scripts/ui/v074/v074_sample_game_screen.gd"
class_name V075SampleGameScreen

const _V076_PARALLEL_REGION_OWN_SOURCE_DIGEST := "2ca834b4211f18da31e1bcc3ff63244fce1303b2538bbe79cdcf2fa03f3cd422"

const StandardRoutePublicSnapshot := preload("res://scripts/viewmodels/optional_route_public_snapshot.gd")
const TabletopCardArtwork := preload("res://scripts/ui/v076/v076_tabletop_card_artwork.gd")
const CASH_HUD_ICON_PATH := "res://assets/third_party/commercial/ui/kenney_board_game_icons/icons/cash.png"

var _shown_standard_goods: Array = []
var _region_public_roster_visuals: Dictionary = {}
var _last_standard_trade_flow_signature: String = ""
var _seen_cargo_transit_ids: Dictionary = {}
var _cargo_reduced_motion := false
var _cash_pulse_tween: Tween
var _shown_region_commodity_gdp_cents: int = -1
var _shown_standard_trade_price_revision: int = -1
var _install_quote_revision: int = -1
var _planet_first_layout: Node
var _local_avatar_dock_panel: PanelContainer = null
var _local_avatar_dock_badge: Label = null
var _local_avatar_dock_emblem: Control = null
var _local_avatar_seat_index := 0
var _vertical_supply_layout: Node
var _planet_focus_zoom: Node

signal table_view_layout_settled
signal standard_postgame_requested(action: String)
signal combat_projection_applied(projection: Dictionary)
signal combat_receipt_processed(receipt_id: String, result: Dictionary)

const V075_RULESET_ID := "v0.7.5"
const RegionIntegrityPlanetAdapter := preload(
	"res://scripts/v075/region/v075_region_integrity_planet_presentation_adapter_v1.gd"
)
const ReadableCardDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const CurrentCardPlayerText := preload("res://scripts/ui/v076/v076_current_card_player_text.gd")
const PUBLIC_FEED_ENGLISH: Translation = preload("res://localization/menu_en.po")
const PlayerActionFeedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")
const CandidateCommodityPlayerText := preload("res://scripts/ui/v076/v076_candidate_commodity_player_text.gd")
const GoodsSource := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const StandardCommodityProfile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const STANDARD_ECONOMIC_LEGACY := "legacy"
const STANDARD_ECONOMIC_SETUP_META := &"space_syndicate_pending_standard_economic_mode"
const STANDARD_ECONOMIC_PLAYER_REASONS := {
	"standard_commodity_mode_invalid": "候选模式无效，请重新选择经济模式。",
	"standard_commodity_candidate_cannot_mix_chapter": "候选标准局不能与教学设置混用，请返回菜单重新选择。",
	"standard_commodity_candidate_setup_invalid": "候选配置无效，请重新开始新局配置。",
}
var _standard_economic_setup_mode := STANDARD_ECONOMIC_LEGACY
@onready var _standard_economic_mode_option: OptionButton = %StandardEconomicModeOption
@onready var _standard_economic_mode_hint: Label = %StandardEconomicModeHint
const MonsterTargetCommitment := preload("res://scripts/ui/v076/v076_monster_target_commitment.gd")
const MonsterConfirmEdge := preload("res://scripts/ui/v076/v076_monster_confirm_edge_observer.gd")
const BASE_V074_RULESET_ID := "v0.7.4"
const DEFAULT_VIEWER_ID := "player.local"
const DEFAULT_PRIVATE_SKILL_INTENT_KIND := (
	"combat.monster_private_skill.request"
)
const DEFAULT_MILITARY_INTENT_KIND := "combat.military_mission.select"
const PRIVATE_SKILL_EXECUTION_MODE := "private_instant_serial"
const PRIVATE_SKILL_WAITING := "技能请求已提交，等待结果"
const MILITARY_EXECUTION_MODE := "private_direct_action"
const MILITARY_TARGET_TASKS := ["assault_region", "assault_monster"]
const CapabilityCatalog := preload(
	"res://scripts/v075/combat/v075_combat_capability_catalog.gd"
)
const MONSTER_CARD_MODES := CapabilityCatalog.MONSTER_CARD_MODES
const MONSTER_CARD_MODE_LABELS := {
	"DEPLOY_NEW": "部署新怪兽",
	"REFRESH_EXISTING": "同族回血",
	"UPGRADE_EXISTING": "同族升级",
	"REPLACE_EXISTING": "异族替换",
}
const MONSTER_CARD_MODE_HINTS := {
	"DEPLOY_NEW": "容量以内且没有同族活动来源时，在预绑定地区部署",
	"REFRESH_EXISTING": "同族等级不高于当前来源，按牌面等级恢复生命",
	"UPGRADE_EXISTING": "同族牌等级更高，升至牌面等级并恢复新最大生命",
	"REPLACE_EXISTING": "容量已满且族群不同，撤回旧来源并部署新来源",
}

const ProjectionAdapter := preload(
	"res://scripts/v075/player/v075_combat_projection_adapter.gd"
)
const CombatCandidate := preload(
	"res://scripts/v075/ai/v075_ai_combat_action_candidate_v1.gd"
)
const V075CardDefinitionRegistry := preload(
	"res://scripts/v075/cards/v075_card_definition_registry.gd"
)
const V075InteractiveCardFaceScene := preload(
	"res://scenes/ui/v075/V075InteractiveCardFace.tscn"
)
const CENTRAL_PUBLIC_ACTION_SCENE := preload(
	"res://scenes/ui/v075/V075PublicActionArrangement.tscn"
)
const PresentationReceiptIdentity := preload(
	"res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd"
)
const CombatTelemetryContract := preload(
	"res://scripts/v075/telemetry/v075_combat_telemetry_contract.gd"
)
const DECK_LIFECYCLE_RECEIPT_SCHEMA := (
	"V076OwnerPrivateCardLifecyclePresentationReceiptV1"
)
const PlanetMapEventEffectScene := preload(
	"res://scenes/ui/map/PlanetMapEventEffect.tscn"
)
const DEFAULT_PRESENTATION_SETTINGS := {
	"master_volume": 1.0,
	"music_volume": 0.75,
	"sfx_volume": 0.85,
	"window_mode": "windowed",
	"resolution": "1600x960",
	"language": "en",
	"reduced_motion": false,
	"screen_shake": true,
	"tooltip_delay_ms": 420,
}
const COMMODITY_INSTALL_MODES := ["production", "demand"]
const UPKEEP_ACTION_HINT := "维护阶段：可合成卡牌或点击「完成维护」。"
const BOUND_TARGET_READY_TEXT := "目标已选 · 请在固定行动区确认或取消"
const BOUND_TARGET_UPDATING_TEXT := "已记录目标，正在同步已结算行动"
const FACILITY_ACTION_VERBS := {"BUILD_NEW": "建造", "UPGRADE_OWN": "升级", "REPAIR_OWN": "修复"}
const HAND_DRAG_HELP := "拖牌时，在「拖到这里出牌」处松手。"
const FINAL_SETTLEMENT_DRAIN_LABEL := "正在展示终局"
const FINAL_SETTLEMENT_DRAIN_POLL_SECONDS := 0.05
const FINAL_SETTLEMENT_DRAIN_TIMEOUT_MSEC := 180000
const CARD_RUNTIME_CATALOG_V06 := preload(
	"res://resources/cards/runtime/card_runtime_catalog_v06.tres"
)
const CARD_ILLUSTRATION_CATALOG := preload(
	"res://resources/presentation/alpha01_card_illustration_catalog.tres"
)
const V075_FACILITY_ART_PATHS := [
	"res://assets/third_party/commercial/materials/ambientcg/"
	+ "MetalPlates013/MetalPlates013_1K-JPG_Color.jpg",
	"res://assets/third_party/commercial/materials/ambientcg/"
	+ "PaintedMetal007/PaintedMetal007_1K-JPG_Color.jpg",
	"res://assets/third_party/commercial/materials/ambientcg/"
	+ "SheetMetal003/SheetMetal003_1K-JPG_Color.jpg",
	"res://assets/presentation/current_codex/model.facility.factory.base.png",
	"res://assets/presentation/current_codex/model.facility.market.base.png",
	"res://assets/presentation/current_codex/model.facility.warehouse.base.png",
]
const COMBAT_LAYOUT_MAX_WIDTH := 668.0
const COMBAT_LAYOUT_NARROW_MAX_WIDTH := 720.0
const COMBAT_LAYOUT_REGULAR_MIN_WIDTH := 1480.0
const COMBAT_LAYOUT_HORIZONTAL_GUTTER := 12.0
const COMBAT_LAYOUT_MIN_HEIGHT := 132.0
const COMBAT_LAYOUT_MAX_HEIGHT := 500.0
const SINGLE_TABLE_MIN_PLANET_HEIGHT := 220.0
const SHORT_VIEWPORT_COMMAND_ROW_MIN_HEIGHT := 39.0
const SINGLE_TABLE_COMPACT_SIDEBAR_WIDTH := 292.0
const SINGLE_TABLE_REGULAR_SIDEBAR_WIDTH := 328.0
const ACTION_FEEDBACK_SAMPLE_LIMIT := 128
const GEOMETRY_INTERSECTION_EPSILON := 0.5
const PresentationConsumer := preload(
	"res://scripts/v075/presentation/v075_combat_presentation_consumer.gd"
)
const PRESENTATION_SOURCE_UNBOUND := "unbound"
const PRESENTATION_SOURCE_RUNTIME_SHARED := "runtime_shared"
const PRESENTATION_SOURCE_ISOLATED_PREVIEW := "isolated_preview"
const PRESENTATION_SOURCE_RUNTIME_MISSING := "runtime_shared_missing"
const FACILITY_ANIMATION_CUE_BY_MODE := {
	"BUILD_NEW": {
		"cue_id": "FACILITY_BUILD",
		"receipt_kind": "facility_commit_receipt",
	},
	"UPGRADE_OWN": {
		"cue_id": "FACILITY_UPGRADE",
		"receipt_kind": "facility_upgrade_receipt",
	},
	"REPAIR_OWN": {
		"cue_id": "FACILITY_REPAIR",
		"receipt_kind": "facility_repair_receipt",
	},
}
const CARD_TABLE_PRESENTATION_CUE_IDS := [
	"CARD_SELECT",
	"CARD_PLAY_PUBLIC",
	"CARD_RESOLUTION_FOCUS",
	"FINAL_SETTLEMENT",
]
const CARD_TABLE_PRESENTATION_CONTRACTS := {
	"CARD_SELECT": {
		"receipt_kind": "card_selection_receipt",
		"production_schema": "V076AuthorizedPresentationInputEnvelopeV1",
		"production_consumer": "AUTHORIZED_PRESENTATION_INPUT",
	},
	"CARD_PLAY_PUBLIC": {
		"receipt_kind": "public_card_play_receipt",
		"production_schema": "V076PublicCardPlayPresentationEnvelopeV1",
		"production_consumer": "AUTHORIZED_PUBLIC_PROJECTION",
	},
	"CARD_RESOLUTION_FOCUS": {
		"receipt_kind": "public_resolution_receipt",
		"production_schema": "V076PublicCardResolutionPresentationEnvelopeV1",
		"production_consumer": "AUTHORIZED_PUBLIC_PROJECTION",
	},
	"FINAL_SETTLEMENT": {
		"receipt_kind": "final_settlement_receipt",
		"production_schema": "V076FinalSettlementPresentationEnvelopeV1",
		"production_consumer": "AUTHORIZED_SETTLEMENT_PROJECTION",
	},
}
const CARD_TABLE_AUTHORIZED_INPUT_CONSUMER := (
	"AUTHORIZED_PRESENTATION_INPUT"
)
const CARD_TABLE_PUBLIC_PROJECTION_CONSUMER := (
	"AUTHORIZED_PUBLIC_PROJECTION"
)
const CARD_TABLE_SETTLEMENT_PROJECTION_CONSUMER := (
	"AUTHORIZED_SETTLEMENT_PROJECTION"
)
const CARD_TABLE_FIXTURE_CONSUMER := "PRESENTATION_FIXTURE"

const COMBAT_PROJECTION_KEYS := [
	"v075_combat_projection",
	"combat_player_projection",
	"combat_projection",
	"player_combat_projection",
]
const COMBAT_AUTHORITY_KEYS := [
	"v075_combat_authority_snapshot",
	"combat_authority_snapshot",
	"combat_authority",
]
const COMBAT_EVENT_KINDS := [
	"monster_card_purchased",
	"monster_deployed",
	"monster_refreshed",
	"monster_upgraded",
	"monster_replaced",
	"monster_target_selected",
	"monster_moved",
	"monster_trample_resolved",
	"monster_basic_attack",
	"monster_private_skill_requested",
	"monster_private_skill_resolved",
	"monster_skill_fizzled",
	"monster_skill_cooldown_started",
	"monster_skill_ready",
	"military_card_purchased",
	"military_region_assault",
	"military_monster_assault",
	"military_withdrawn",
	"facility_combat_damaged",
]
const COMBAT_ANIMATION_CUE_BINDINGS := {
	"monster_deployed": {
		"cue_id": "MONSTER_ENTER",
		"receipt_kind": "monster_spawn_receipt",
	},
	"monster_refreshed": {
		"cue_id": "MONSTER_HEAL",
		"receipt_kind": "monster_heal_receipt",
	},
	"monster_upgraded": {
		"cue_id": "MONSTER_UPGRADE",
		"receipt_kind": "monster_upgrade_receipt",
	},
	"monster_replaced": {
		"cue_id": "MONSTER_ENTER",
		"receipt_kind": "monster_spawn_receipt",
	},
	"monster_moved": {
		"cue_id": "MONSTER_MOVE",
		"receipt_kind": "monster_move_receipt",
	},
	"monster_trample_resolved": {
		"cue_id": "MONSTER_TRAMPLE",
		"receipt_kind": "monster_trample_receipt",
	},
	"monster_basic_attack": {
		"cue_id": "MONSTER_MELEE",
		"receipt_kind": "monster_melee_receipt",
	},
	"monster_private_skill_resolved": {
		"cue_id": "MONSTER_PROJECTILE",
		"receipt_kind": "monster_projectile_receipt",
	},
	"monster_damaged": {
		"cue_id": "MONSTER_HIT",
		"receipt_kind": "monster_hit_receipt",
	},
	"armor_absorbed": {
		"cue_id": "MONSTER_HIT",
		"receipt_kind": "monster_hit_receipt",
	},
	"monster_downed": {
		"cue_id": "COMBAT_KO",
		"receipt_kind": "combat_ko_receipt",
	},
	"monster_destroyed": {
		"cue_id": "COMBAT_KO",
		"receipt_kind": "combat_ko_receipt",
	},
	"military_region_assault": {
		"cue_id": "MILITARY_ASSAULT_REGION",
		"receipt_kind": "military_assault_region_receipt",
	},
	"military_monster_assault": {
		"cue_id": "MILITARY_ASSAULT_MONSTER",
		"receipt_kind": "military_assault_monster_receipt",
	},
	"military_withdrawn": {
		"cue_id": "MILITARY_WITHDRAW",
		"receipt_kind": "military_withdraw_receipt",
	},
}
const TERMINAL_PHASES := [
	"victory_pending",
	"victory_resolved",
	"final_settlement",
	"terminal",
]
const COMBAT_MAP_CUE_HISTORY_LIMIT := 12
const COMBAT_MAP_COLOR_VALUES := {
	"life": Color("#76d89b"),
	"energy": Color("#f3cd68"),
	"industry": Color("#f08a74"),
	"technology": Color("#7fb6ff"),
	"commerce": Color("#d993ef"),
	"shipping": Color("#67d8d5"),
}
const COMBAT_MAP_DEFAULT_COLOR := Color("#74d9c6")

@onready var _combat_overlay: PanelContainer = (
	%V075CombatOverlay
)
@onready var _combat_stack_host: HBoxContainer = %V075CombatStackHost
@onready var _combat_surface_host: Control = (
	%SurfaceHost
)
@onready var _combat_surface: Control = (
	%CombatSurface
)
@onready var _owned_monster_selector := _combat_surface.get_node("%SkillDock").get_node("%OwnedMonsterSelector") as OptionButton
@onready var _combat_title: Label = (
	%Title
)
@onready var _combat_status: Label = (
	%Status
)
@onready var _combat_collapse_button: Button = (
	%CollapseButton
)
@onready var _right_sidebar: VBoxContainer = %V075RightSidebar
@onready var _public_end_progress_label := get_node_or_null("%PublicEndProgressLabel") as Label
@onready var _public_action_feed_panel: PanelContainer = %PublicActionFeedPanel
@onready var _current_action_banner: Label = %CurrentActionBanner
@onready var _public_action_feed: RichTextLabel = %PublicActionFeed
@onready var _public_feed_scroll: ScrollContainer = %PublicActionFeedScroll
@onready var _central_public_action_arrangement: Control = get_node_or_null(
	"RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport/CentralPublicActionArrangement"
) as Control
@onready var _track_heading: Label = _track_meta.get_node("../TrackTitle")
@onready var _track_heading_caption := _track_heading.text
@onready var _commercial_menu_overlay := get_node_or_null("%MenuModalOverlay") as Control
@onready var _current_action_panel: PanelContainer = %CurrentActionPanel
@onready var _v076_current_action_panel_authored_minimum_y: float = (
	_current_action_panel.custom_minimum_size.y
)
@onready var _current_action_title: Label = %CurrentActionTitle
@onready var _current_action_details: Label = %CurrentActionDetails
@onready var _current_action_details_scroll: ScrollContainer = _current_action_details.get_parent() as ScrollContainer
@onready var _current_action_details_scroll_help: String = _current_action_details_scroll.tooltip_text
@onready var _current_action_reason: Label = %CurrentActionReason
@onready var _current_action_confirm_button: Button = (
	%CurrentActionConfirmButton
)
@onready var _current_action_cancel_button: Button = (
	%CurrentActionCancelButton
)
@onready var _pause_button: Button = %PauseButton
@onready var _general_hand_tab_button: Button = %GeneralHandTabButton
@onready var _commodity_hand_tab_button: Button = %CommodityHandTabButton
@onready var _commodity_hand_preview_panel: PanelContainer = %CommodityHandPreviewPanel
@onready var _commodity_hand_preview_label: Label = %CommodityHandPreviewLabel
@onready var _commodity_hand_preview_rail: HBoxContainer = %CommodityHandPreviewRail
@onready var _commodity_hand_empty_hint: Label = %CommodityHandEmptyHint
var _fullscreen_clock_caption := ""
var _last_fullscreen_turn_state: Array = []
@onready var _bottom_countdown_bar: Control = %BottomCountdownOverlay
@onready var _header_utility_spacer: Control = (
	$RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderUtilityRow/HeaderUtilitySpacer
)
@onready var _deck_lifecycle_presentation: Control = (
	%V076DeckLifecyclePresentation
)
@onready var _presentation_animation_director: Node = (
	%V076PresentationAnimationDirector
)
@onready var _commercial_audio_presentation_host: Node = (
	%CommercialAudioPresentationHost
)

var _v075_flow: Node
var _submission_clock_reader: Callable
# Independent default-OFF render continuation; actual Flow owns its sequence.
var _v076_screen_steps_input: Dictionary = {}
var _v076_screen_steps_cursor: int = -1
var _v076_screen_steps_frame: int = -1
var _v076_screen_steps_input_hold: bool = false
var _v076_screen_steps_cpu_usec: int = 0
var _v076_screen_steps_parent_usec: int = 0
var _v076_screen_steps_count: int = 0
var _v076_screen_steps_total_usec: int = 0
var _v076_screen_steps_max_usec: int = 0
var _v076_screen_steps_completed: int = 0
var _v076_screen_steps_fallback: int = 0
var _v076_screen_steps_planet_substeps: bool = false
var _v076_screen_steps_planet_prepare_usec: int = 0
var _v076_screen_steps_planet_apply_usec: int = 0
var _v076_screen_steps_planet_fallback: int = 0

var _v076_bounded_projection_sequence: int = 0
var _v076_bounded_projection_completed: int = 0
var _v076_bounded_projection_fault: String = ""
var _v075_capabilities: Dictionary = {}
var _v075_identity: Dictionary = {}
var _v075_snapshot: Dictionary = {}
var _opening_play: Dictionary = {}
var _reported_goods_results: Dictionary = {}
var _opening_status_text := ""
var _combat_projection: Dictionary = {}
var _projection_adapter: RefCounted = ProjectionAdapter.new()
var _presentation_consumer: Node
var _presentation_consumer_owner: Node
# Runtime cues use the bound Flow's ordered publication route. Keep the actual
# previous source separately because bind_application_flow replaces _v075_flow
# before releasing presentation bindings from the preceding Flow instance.
var _presentation_cue_source: Node
var _presentation_cue_signal_name: String = ""
var _presentation_source_mode := PRESENTATION_SOURCE_UNBOUND
var _presentation_signal_connected := false
var _presentation_source_bind_count := 0
var _presentation_local_preview_creation_count := 0
var _presentation_suppressed_duplicate_consume_count := 0
var _viewer_player_id := DEFAULT_VIEWER_ID
var _preferred_source_instance_id := ""
var _chosen_owned_monster: Dictionary = {}
var _pending_skill_monster_label := ""
var _combat_session_key := ""
var _combat_terminal_phase := ""
var _combat_collapsed := true
var _combat_layout_mode := "COMPACT"
var _combat_layout_snapshot: Dictionary = {}
var _combat_surface_preferred_height := -1.0
var _combat_layout_remeasure_scheduled := false
var _combat_host_layout_settle_scheduled := false
var _fallback_intent_sequence := 0
var _combat_projection_count := 0
var _combat_receipt_count := 0
var _combat_receipt_applied_count := 0
var _combat_receipt_duplicate_count := 0
var _combat_receipt_rejected_count := 0
var _combat_private_intent_count := 0
var _combat_military_intent_count := 0
var _last_combat_intent_kind := ""
var _monster_mode_popup_card_id := ""
var _combat_map_cues: Array[Dictionary] = []
var _trample_map_sync_pending := false
var _combat_animation_active_receipts: Dictionary = {}
var _combat_animation_last_envelope: Dictionary = {}
var _combat_animation_envelope_count := 0
var _combat_animation_envelope_rejection_count := 0
var _combat_animation_director_queue_count := 0
var _combat_animation_director_rejection_count := 0
var _combat_animation_director_finish_count := 0
var _combat_animation_director_finish_missing_count := 0
var _combat_animation_surface_applied_count := 0
var _combat_animation_surface_rejection_count := 0
var _combat_animation_terminal_rejection_count := 0
var _combat_animation_privacy_rejection_count := 0
var _combat_animation_anchor_projection_count := 0
var _combat_animation_anchor_missing_count := 0
var _combat_animation_sanitized_field_count := 0
var _combat_animation_finish_evidence_count := 0
var _combat_animation_last_rejection_reason := "none"
var _resolution_visual_receipt_ids: Dictionary = {}
var _resolution_visual_sequence := 0
var _resolution_screen_effect_layer: Control
var _resolution_target_overlap_cue: Label
var _resolution_screen_links: Dictionary = {}
var _pending_deck_acquisition_contexts: Dictionary = {}
var _pending_deck_discard_receipts: Dictionary = {}
var _deferred_deck_lifecycle_receipts: Array[Dictionary] = []
var _deck_lifecycle_receipt_fingerprints: Dictionary = {}
var _deck_lifecycle_motion_parent_by_id: Dictionary = {}
var _deck_lifecycle_serial_active_receipt_id := ""
var _deck_lifecycle_duplicate_count := 0
var _deck_lifecycle_collision_count := 0
var _deck_lifecycle_rejection_count := 0
var _deck_lifecycle_last_rejection_reason := "none"
var _deck_lifecycle_started_receipt_count := 0
var _deck_lifecycle_finished_receipt_count := 0
var _deck_lifecycle_director_queue_count := 0
var _deck_lifecycle_director_finish_count := 0
var _deck_acquisition_private_receipt_match_count := 0
var _deck_acquisition_private_receipt_missing_count := 0
var _deck_acquisition_pending_cancel_count := 0
var _deck_discard_receipt_flush_count := 0
var _resolution_link_started_count := 0
var _resolution_link_endpoint_sample_count := 0
var _resolution_link_endpoint_parity_count := 0
var _resolution_link_max_endpoint_error_px := 0.0
var _resolution_facility_animation_request_count := 0
var _resolution_fizzle_success_model_request_count := 0
var _facility_animation_active_receipts: Dictionary = {}
var _facility_animation_last_envelope: Dictionary = {}
var _facility_animation_envelope_count := 0
var _facility_animation_director_queue_count := 0
var _facility_animation_director_rejection_count := 0
var _facility_animation_director_finish_count := 0
var _facility_animation_director_finish_missing_count := 0
var _facility_animation_map_extended_request_count := 0
var _facility_animation_map_legacy_fallback_count := 0
var _facility_animation_map_rejection_count := 0
var _facility_animation_map_finish_signal_count := 0
var _facility_animation_expiry_fallback_finish_count := 0
var _facility_animation_anchor_projection_count := 0
var _facility_animation_anchor_missing_count := 0
var _facility_animation_last_rejection_reason := "none"
var _track_animation_active_receipts: Dictionary = {}
var _track_animation_receipt_by_scroll_sequence: Dictionary = {}
var _track_animation_last_envelope: Dictionary = {}
var _track_animation_last_finish_evidence: Dictionary = {}
var _standard_supply_advance: Dictionary = {}
var _standard_supply_meta_style: Dictionary = {}
var _open_supply_inspection: WeakRef
var _track_animation_authority_receipt_count := 0
var _track_animation_envelope_count := 0
var _track_animation_director_queue_count := 0
var _track_animation_director_rejection_count := 0
var _track_animation_director_finish_count := 0
var _track_animation_director_finish_missing_count := 0
var _track_animation_settle_signal_count := 0
var _track_animation_coalesced_finish_count := 0
var _track_animation_anchor_projection_count := 0
var _track_animation_anchor_missing_count := 0
var _track_animation_last_rejection_reason := "none"
var _combat_map_projection_apply_count := 0
var _combat_map_cue_apply_count := 0
var _combat_map_marker_count := 0
var _combat_map_trail_count := 0
var _combat_map_effect_count := 0
var _combat_map_callout_count := 0
var _combat_map_last_sync_signature := ""
var _selected_track_item: Dictionary = {}
var _selected_commodity_item: Dictionary = {}
var _hand_layout_refresh_pending := false
var _pending_confirm_binding: Dictionary = {}
var _current_action_mode := "idle"
var _current_action_source_surface := ""
var _track_purchase_hover_source_id := ""
var _current_action_started_msec := 0
var _local_public_feedback: Array[Dictionary] = []
var _latest_owned_card_queue_feedback: Dictionary = {}
var _latest_track_purchase_feedback: Dictionary = {}
var _action_feedback_samples_msec: Array[int] = []
var _public_action_feed_visible_count := 0
var _blank_public_action_count := 0
var _action_feed_duplicate_entry_count := 0
var _central_public_arrangement_refresh_count := 0
var _central_public_arrangement_hover_count := 0
var _central_public_arrangement_private_projection_violation_count := 0
var _central_card_drop_count := 0
var _central_card_drop_submission_count := 0
var _central_card_drop_rejection_count := 0
var _manual_drag_start_count := 0
var _manual_drag_drop_count := 0
var _manual_drag_rejection_count := 0
var _track_card_activation_count := 0
var _hand_card_activation_count := 0
var _manual_drag_card_id := ""
var _manual_drag_payload: Dictionary = {}
var _manual_drag_start_position := Vector2.ZERO
var _manual_drag_active := false
var _manual_drag_last_drop_card_id := ""
var _manual_drag_last_drop_msec := -1
var _local_feedback_sequence := 0
var _chapter_table := false
var _chapter_supply_hint := ""
var _pacing_multiplier := 1
var _pacing_state: Dictionary = {}
var _fast_forward_button: Button = null
var _fast_forward_request_pending := false
var _single_viewport_layout_snapshot: Dictionary = {}
var _v076_dock_minimum_settle_scheduled := false
var _v076_dock_minimum_settle_in_progress := false
var _v076_dock_minimum_settle_reschedule_required := false
var _v076_dock_minimum_settle_completed_count := 0
var _v076_dock_minimum_settle_last_signature := ""
var _action_submission_pending := false
var _private_pending := false
var _private_pending_id := ""
var _military_pending_id := ""
# Local UI leases; authority still owns acceptance and cancellation.
var _v076_buffered_action_context_by_intent: Dictionary = {}
# Unconfirmed facility choice; never an authority command.
var _v076_facility_target_context: Dictionary = {}
var _keyboard_target_focus: Dictionary = {}
var _v076_facility_target_generation := 0
var _v076_facility_target_resume_scheduled := false
var _starter_target_card_id := ""
var _starter_target_region := ""
# Presentation-only controls; release recomputes current rules.
var _v076_publication_controls_pending := false
var _track_acquisition_phase_rejection := ""
var _v076_publication_control_tooltips: Dictionary = {}
var _active_hand_category := "general"
var _withdraw_accept_button_id := 0
var _keyboard_withdraw_return: Dictionary = {}
var _table_loading_visible := false
var _pending_public_card_instance_ids: Dictionary = {}
var _commodity_hand_visible_count := 0
var _standard_market_prices: MenuButton
var _empty_goods_link: Button
var _goods_tab_next_before_link := NodePath()
var _commodity_hand_preview_content_revision := 0
var _commodity_hand_projection_latency_msec := 0
var _card_zone_multi_projection_count := 0
var _accepted_card_hand_residual_count := 0
var _public_card_face_coverage_count := 0
var _public_card_face_total_count := 0
var _public_arrangement_numeric_placeholder_count := 0
var _public_arrangement_collapsed_count := 0
var _public_arrangement_expanded_count := 0
var _card_move_animation_count := 0
var _card_transition_source_rect_capture_count := 0
var _card_transition_source_rect_missing_count := 0
var _selected_card_transition_source_rect := Rect2()
var _coach_pacing_gate_active := false
var _coach_pacing_saved_multiplier := 1
var _coach_pacing_restore_multiplier := 1
var _coach_pacing_saved := false
var _coach_pacing_request_pending := false
var _coach_pacing_request_target := -1
var _coach_pacing_gate_apply_count := 0
var _coach_pacing_gate_restore_count := 0
var _coach_restore_fence_passed := false
var _coach_close_fence_generation := 0
var _coach_close_fence_active := false
var _coach_close_fence_release_scheduled := false
var _coach_close_fence_skipped_refresh_count := 0
var _v076_handoff_fast_path_reentry := false
var _v076_acceptance_refresh_suppressed := false
var _v076_acceptance_state_dirty := false
var _v076_acceptance_refresh_active := false
var _combat_ui_acceptance_call_count := 0
var _combat_ui_acceptance_total_usec := 0
var _combat_ui_acceptance_last_usec := 0
var _combat_ui_acceptance_max_usec := 0
var _v076_acceptance_debug_scope_active := false
var _v076_acceptance_debug_scope_snapshot: Dictionary = {}
var _v076_deferred_full_snapshot: Dictionary = {}
var _v076_full_snapshot_scheduled := false
var _presentation_settings_snapshot: Dictionary = (
	DEFAULT_PRESENTATION_SETTINGS.duplicate(true)
)
var _applied_text_language := ""
var _presentation_settings_apply_count := 0
var _presentation_settings_rejection_count := 0
var _presentation_settings_last_reason := "session_defaults"
var _presentation_settings_consumer_status: Dictionary = {}
var _commercial_audio_director_bind_count := 0
var _card_table_presentation_seen_receipts: Dictionary = {}
var _card_table_presentation_active_receipts: Dictionary = {}
var _card_table_presentation_surface_receipt_by_token: Dictionary = {}
var _card_table_public_play_lineage_by_token: Dictionary = {}
var _card_table_presentation_cue_counts: Dictionary = {}
var _card_table_presentation_input_sequence := 0
var _card_table_presentation_queued_count := 0
var _card_table_presentation_finished_count := 0
var _card_table_presentation_duplicate_count := 0
var _card_table_presentation_collision_count := 0
var _card_table_presentation_rejection_count := 0
var _card_table_presentation_finish_missing_count := 0
var _card_table_presentation_surface_started_count := 0
var _card_table_presentation_surface_finished_count := 0
var _card_table_presentation_surface_rejection_count := 0
var _card_table_presentation_last_rejection_reason := "none"
var _card_table_presentation_last_envelope: Dictionary = {}
var _card_table_presentation_last_surface_start: Dictionary = {}
var _card_table_presentation_last_surface_finish: Dictionary = {}
var _card_table_presentation_evidence_by_cue: Dictionary = {}
var _card_table_presentation_evidence_by_receipt: Dictionary = {}
var _final_settlement_presentation_generation := 0
var _final_settlement_presentation_tween: Tween
var _final_settlement_active_receipt_id := ""
var _final_settlement_active_consumer_class := ""
var _commercial_showcase_fixture_active_receipts: Dictionary = {}
var _pending_final_settlement: Dictionary = {}
var _pending_final_settlement_fingerprint := ""
var _final_settlement_projection_fingerprints: Dictionary = {}
var _pending_final_settlement_generation := 0
var _pending_final_settlement_check_scheduled := false
var _pending_final_settlement_deadline_msec := 0
var _pending_final_settlement_progress_signature := ""
var _pending_final_settlement_present_count := 0
var _pending_final_settlement_cancel_count := 0
var _pending_final_settlement_timeout_count := 0
var _pending_final_settlement_last_theater_debug: Dictionary = {}


func _exit_tree() -> void:
	_v076_screen_steps_cancel()
	_v076_bounded_projection_sequence = 0
	_cancel_pending_final_settlement("TREE_EXIT")


func _ensure_central_public_action_arrangement() -> void:
	if is_instance_valid(_central_public_action_arrangement):
		return
	var stage := get_node_or_null(
		"RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport"
	) as Control
	if stage == null:
		push_error("V075 central public action stage is missing.")
		return
	var arrangement := CENTRAL_PUBLIC_ACTION_SCENE.instantiate() as Control
	if arrangement == null:
		push_error("V075 central public action scene could not be instantiated.")
		return
	arrangement.name = "CentralPublicActionArrangement"
	stage.add_child(arrangement)
	arrangement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arrangement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrangement.z_index = 35
	_central_public_action_arrangement = arrangement


func _ready() -> void:
	(_planet_board as SpaceSyndicatePlanetBoard).enable_goods_flow_menu()
	_configure_public_feed_keyboard()
	_preview_planet_adapter = RegionIntegrityPlanetAdapter.new()
	set_process_input(true)
	(_virtual_target_rail as V074VirtualizedTargetRail).search_shortcut_allowed = _table_keyboard_shortcuts_allowed
	_ensure_central_public_action_arrangement()
	if is_instance_valid(_commercial_menu_overlay):
		_virtual_target_rail.set_process_unhandled_key_input(not _commercial_menu_is_visible())
		_commercial_menu_overlay.visibility_changed.connect(_on_commercial_menu_visibility_changed)
	if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("configure_parallel_public_resource_guard"):
		_central_public_action_arrangement.call("configure_parallel_public_resource_guard", Callable(self, "_parallel_public_resolution_resources_clear"))
	if OS.get_environment("V076_PARALLEL_PUBLIC_LANES_EXPERIMENT") == "1" and is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("configure_parallel_public_scoped_resource_guard"):
		_central_public_action_arrangement.call("configure_parallel_public_scoped_resource_guard", Callable(self, "_parallel_public_resolution_scoped_resources_clear"), _parallel_public_region_scope_program)
	_configure_commodity_preview_dock()
	($RootMargin/Shell/TrackPanel as Control).minimum_size_changed.connect(_on_short_viewport_track_minimum_changed)
	_owned_monster_selector.item_selected.connect(_on_owned_monster_selected)
	if is_instance_valid(_combat_surface):
		_combat_surface.connect(
			"private_target_selection_requested",
			Callable(self, "_on_private_target_selection_requested")
		)
		_combat_surface.connect(
			"military_mission_selected",
			Callable(self, "_on_military_mission_selected")
		)
		if _combat_surface.has_signal("responsive_minimum_resolved"):
			_combat_surface.connect(
				"responsive_minimum_resolved",
				Callable(self, "_on_combat_surface_minimum_resolved")
			)
		if _combat_surface.has_signal("combat_flank_occupancy_changed"):
			var flank_cb := Callable(self, "_on_combat_flank_occupancy_changed")
			if not _combat_surface.is_connected("combat_flank_occupancy_changed", flank_cb):
				_combat_surface.connect("combat_flank_occupancy_changed", flank_cb)
		if _combat_surface.has_signal(
			"combat_observatory_animation_finished"
		):
			var observatory_finished := Callable(
				self,
				"_on_combat_observatory_animation_finished"
			)
			if not _combat_surface.is_connected(
				"combat_observatory_animation_finished",
				observatory_finished
			):
				_combat_surface.connect(
					"combat_observatory_animation_finished",
					observatory_finished
				)
	if is_instance_valid(_central_public_action_arrangement):
		if _central_public_action_arrangement.has_signal("public_entry_hovered"):
			_central_public_action_arrangement.connect(
				"public_entry_hovered",
				Callable(self, "_on_central_public_entry_hovered")
			)
		if _central_public_action_arrangement.has_signal("card_drop_requested"):
			_central_public_action_arrangement.connect(
				"card_drop_requested",
				Callable(self, "_on_central_card_drop_requested")
			)
		if _central_public_action_arrangement.has_signal("previous_resolution_folded"):
			_central_public_action_arrangement.connect("previous_resolution_folded", _on_previous_resolution_folded)
		if _central_public_action_arrangement.has_signal("resolution_focus_ready"):
			_central_public_action_arrangement.connect(
				"resolution_focus_ready",
				Callable(self, "_on_resolution_focus_ready")
			)
		if _central_public_action_arrangement.has_signal(
			"card_transition_started"
		):
			_central_public_action_arrangement.connect(
				"card_transition_started",
				Callable(self, "_on_public_card_transition_started")
			)
		if _central_public_action_arrangement.has_signal(
			"card_transition_finished"
		):
			_central_public_action_arrangement.connect(
				"card_transition_finished",
				Callable(self, "_on_public_card_transition_finished")
			)
		if _central_public_action_arrangement.has_signal(
			"resolution_presentation_started"
		):
			_central_public_action_arrangement.connect(
				"resolution_presentation_started",
				Callable(self, "_on_resolution_presentation_started")
			)
		if _central_public_action_arrangement.has_signal(
			"resolution_presentation_finished"
		):
			_central_public_action_arrangement.connect(
				"resolution_presentation_finished",
				Callable(self, "_on_resolution_presentation_finished")
			)
	if (
		is_instance_valid(_deck_lifecycle_presentation)
		and _deck_lifecycle_presentation.has_signal("animation_finished")
	):
		_deck_lifecycle_presentation.connect(
			"animation_finished",
			Callable(self, "_on_deck_lifecycle_animation_finished")
		)
	if (
		is_instance_valid(_deck_lifecycle_presentation)
		and is_instance_valid(_presentation_animation_director)
	):
		_deck_lifecycle_presentation.connect(
			"animation_started",
			Callable(_presentation_animation_director, "release_deck_sound")
		)
	_combat_collapse_button.pressed.connect(_toggle_combat_surface)
	_current_action_confirm_button.pressed.connect(_confirm_current_action)
	_current_action_confirm_button.gui_input.connect(_on_facility_confirm_gui_input)
	_current_action_cancel_button.pressed.connect(_on_current_action_cancel_pressed)
	_general_hand_tab_button.pressed.connect(_set_hand_category.bind("general"))
	_commodity_hand_tab_button.pressed.connect(
		_set_hand_category.bind("commodity")
	)
	_pause_button.pressed.connect(_toggle_player_pause)
	get_viewport().size_changed.connect(_on_combat_viewport_size_changed)
	get_viewport().size_changed.connect(_layout_bottom_countdown)
	_header_utility_spacer.item_rect_changed.connect(_layout_bottom_countdown)
	super._ready()
	_connect_planet_board_tabletop_signals()
	_ensure_local_commander_avatar_dock()
	get_viewport().gui_focus_changed.connect(_on_withdraw_focus_changed)
	for overlay: Control in [_start_overlay, _region_popup, _settlement_overlay, _questionnaire.get_node("%QuestionnaireRoot")]:
		overlay.visibility_changed.connect(_sync_hand_keyboard_access)
	_settlement_overlay.visibility_changed.connect(_refresh_playtest_context)
	# Keyboard queue navigation stays visible inside its own scroll viewport.
	var queue_scroll := _queue_rail.get_parent() as ScrollContainer
	queue_scroll.follow_focus = true
	_queue_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Region details are a local inspector. Its full-screen layout/dimmer must
	# not intercept hand tabs or other controls outside the actual panel.
	# Keep Center/Panel and its target/close controls on their original filters.
	_region_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_region_popup.get_node("Dim") as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_region_popup.get_node("Center") as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_install_region_popup_choices_scroll()
	# The commercial menu is the single New Game entry after the first run.
	# The inherited header control would reopen setup on an active table.
	_new_game_button.disabled = true
	_new_game_button.visible = false
	var track_finished := Callable(self, "_on_track_handoff_animation_finished")
	if not track_handoff_animation_finished.is_connected(track_finished):
		track_handoff_animation_finished.connect(track_finished)
	_bind_facility_presentation_finished_source()
	%RegionPopupClose.pressed.connect(
		Callable(self, "_on_region_popup_closed_for_action")
	)
	playtest_feedback_submitted.connect(_update_current_action_panel.unbind(1))
	playtest_feedback_skipped.connect(_update_current_action_panel)
	_merge_button.gui_input.connect(_on_merge_opener_gui_input)
	_dock_target_rail_in_production_flow()
	_polish_modal_dialog_chrome()
	_set_v075_chrome()
	_configure_standard_economic_mode_setup()
	_combat_title.text = tr("战斗行动")
	_set_combat_projection_status({})
	_set_combat_surface_visibility()
	_update_current_action_panel()
	_apply_single_viewport_layout()
	_apply_pacing_state({"multiplier": 1, "effective_multiplier": 1})
	call_deferred("_layout_bottom_countdown")
	call_deferred("_sync_bottom_countdown")
	if is_instance_valid(_coach_marks):
		_coach_marks.connect(
			"coach_mark_shown",
			Callable(self, "_on_coach_pacing_gate_shown")
		)
		_coach_marks.connect(
			"coach_mark_skipped",
			Callable(self, "_on_coach_pacing_gate_skipped")
		)
		if _coach_marks.has_signal("coach_activity_changed"):
			_coach_marks.connect(
				"coach_activity_changed",
				Callable(self, "_on_coach_activity_changed")
			)
	call_deferred("_initialize_planet_first_layout")
	call_deferred("_resolve_combat_layout")
	call_deferred("_ensure_resolution_screen_effect_layer")
	call_deferred("_bind_facility_presentation_finished_source")
	call_deferred("_bind_commercial_audio_presentation_host")
	call_deferred(
		"apply_presentation_settings",
		_presentation_settings_snapshot.duplicate(true)
	)


func _initialize_planet_first_layout() -> void:
	_planet_first_layout = get_node_or_null("PlanetFirstLayout")
	_vertical_supply_layout = get_node_or_null("VerticalSupplyLayout")
	_planet_focus_zoom = get_node_or_null("PlanetFocusZoom")
	if not is_instance_valid(_planet_first_layout) or not is_instance_valid(_vertical_supply_layout) or not is_instance_valid(_planet_focus_zoom):
		return
	_vertical_supply_layout.call("bind_screen", self)
	_planet_focus_zoom.call("bind_screen", self)
	_planet_focus_zoom.call("bind_layout", _planet_first_layout)
	if not _planet_first_layout.is_connected("candidate_changed", _on_planet_first_candidate_changed):
		_planet_first_layout.connect("candidate_changed", _on_planet_first_candidate_changed)
	if not _planet_first_layout.is_connected("layout_applied", _on_planet_first_layout_applied):
		_planet_first_layout.connect("layout_applied", _on_planet_first_layout_applied)
	_planet_first_layout.call("bind_screen", self)
	var toggle := get_node_or_null("%PlanetFirstLayoutButton") as Button
	if toggle != null and not toggle.pressed.is_connected(_toggle_planet_first_layout):
		toggle.pressed.connect(_toggle_planet_first_layout)
	_on_planet_first_candidate_changed(bool(_planet_first_layout.call("candidate_enabled")))


func standard_resume_view() -> Dictionary:
	var view: Dictionary = _coach_marks.call("save_guide_position")
	view["planet"] = _planet_first_candidate_enabled()
	return view

func _refresh_standard_save_notice() -> void:
	var can_save := not _chapter_table and _standard_economic_setup_mode != StandardCommodityProfile.PROFILE_ID \
		and is_instance_valid(_v075_flow) and _v075_flow.has_method("supports_standard_archive") and bool(_v075_flow.call("supports_standard_archive"))
	_coach_marks.set("standard_save_available", can_save)
	if can_save:
		%PersistenceNotice.text = tr("行动阶段可从暂停菜单保存本局。")
	elif _standard_economic_setup_mode == StandardCommodityProfile.PROFILE_ID:
		%PersistenceNotice.text = tr("候选仅支持新局；暂不支持中途保存/读取。")
	else:
		%PersistenceNotice.text = tr("本局仅支持新游戏；暂不支持中途保存")

func _planet_first_candidate_enabled() -> bool:
	return is_instance_valid(_planet_first_layout) and bool(_planet_first_layout.call("candidate_enabled"))


func _toggle_planet_first_layout() -> void:
	if is_instance_valid(_planet_first_layout):
		_planet_first_layout.call("set_candidate_enabled", not _planet_first_candidate_enabled())


func _on_planet_first_candidate_changed(enabled: bool) -> void:
	ReadableCardDetail.close_for(self)
	if is_instance_valid(_marker_panel):
		_marker_panel.call("set_planet_footer", enabled)
	_apply_planet_first_card_readability(enabled)
	if not enabled and is_instance_valid(_planet_focus_zoom):
		_planet_focus_zoom.call("set_candidate_enabled", false)
	if is_instance_valid(_vertical_supply_layout):
		if enabled:
			_vertical_supply_layout.call("activate", _planet_first_layout.call("supply_host"))
			_planet_first_layout.call("refresh_supply_tab_order")
		else:
			_vertical_supply_layout.call("deactivate")
	if enabled and is_instance_valid(_planet_focus_zoom):
		_planet_focus_zoom.call("set_candidate_enabled", true)
	_refresh_planet_view_header(enabled)
	if enabled:
		_apply_single_viewport_layout()
		_resolve_combat_layout()
	else:
		# Label wrapping and container minimums settle after the rail is
		# horizontal again. Do not lock their former narrow height into the
		# legacy panel minimum in the same pointer callback.
		_apply_commodity_preview_geometry(get_viewport_rect().size)
		call_deferred("_settle_planet_first_original_layout")


func _refresh_planet_view_header(enabled: bool) -> void:
	var toggle := get_node_or_null("%PlanetFirstLayoutButton") as Button
	if toggle != null:
		toggle.text = tr("桌面视图", &"planet_view") if enabled else tr("星球视图", &"planet_view")
		toggle.tooltip_text = tr("返回桌面视图，恢复横向供给轨。", &"planet_view") if enabled else tr("放大星球，使用浮窗查看桌面信息。", &"planet_view")


func _settle_planet_first_original_layout() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or _planet_first_candidate_enabled():
		return
	_apply_single_viewport_layout()
	_resolve_combat_layout()
	_sync_public_arrangement_source_anchors()
	table_view_layout_settled.emit()


func _on_planet_first_layout_applied(snapshot: Dictionary) -> void:
	if _planet_first_candidate_enabled():
		_single_viewport_layout_snapshot = snapshot.duplicate(true)
		_sync_public_arrangement_source_anchors()
		call_deferred("_fit_hand_cards_to_single_row")


func apply_presentation_settings(snapshot: Dictionary) -> Dictionary:
	## Consume the single MenuLifecycle session snapshot. This method changes
	## presentation only and deliberately offers no production path to Instant
	## Test Mode, gameplay, RNG, Tick, card zones, facilities, or map authority.
	if bool(snapshot.get("instant_test_mode", false)):
		_presentation_settings_rejection_count += 1
		_presentation_settings_last_reason = (
			"instant_test_mode_production_unreachable"
		)
		return {
			"accepted": false,
			"reason_code": _presentation_settings_last_reason,
			"snapshot": _presentation_settings_snapshot.duplicate(true),
		}
	var normalized := _normalized_presentation_settings(snapshot)
	var reduced_motion := bool(normalized.get("reduced_motion", false))
	var screen_shake := bool(normalized.get("screen_shake", true))
	var consumers := {
		"director": false,
		"deck": false,
		"combat": false,
		"facility_map": false,
		"track": false,
		"public_resolution": false,
		"audio": false,
	}
	if (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method(
			"apply_presentation_policy"
		)
	):
		var director_result := _presentation_animation_director.call(
			"apply_presentation_policy",
			normalized.duplicate(true),
			false
		) as Dictionary
		consumers["director"] = bool(director_result.get("accepted", false))
	if (
		is_instance_valid(_deck_lifecycle_presentation)
		and _deck_lifecycle_presentation.has_method("set_motion_policy")
	):
		_deck_lifecycle_presentation.call(
			"set_motion_policy",
			reduced_motion,
			false
		)
		consumers["deck"] = true
	if (
		is_instance_valid(_combat_surface)
		and _combat_surface.has_method("set_presentation_motion_policy")
	):
		_combat_surface.call(
			"set_presentation_motion_policy",
			reduced_motion,
			screen_shake
		)
		consumers["combat"] = true
	var map_view := _presentation_planet_map_view()
	if (
		map_view != null
		and map_view.has_method("set_presentation_motion_policy")
	):
		map_view.call(
			"set_presentation_motion_policy",
			reduced_motion,
			screen_shake,
			false
		)
		consumers["facility_map"] = true
	if has_method("set_track_presentation_policy"):
		call("set_track_presentation_policy", reduced_motion, false)
		consumers["track"] = true
	if (
		is_instance_valid(_central_public_action_arrangement)
		and _central_public_action_arrangement.has_method("set_public_resolution_reduced_motion")
	):
		_central_public_action_arrangement.call("set_public_resolution_reduced_motion", reduced_motion)
	_cargo_reduced_motion = reduced_motion
	if is_instance_valid(_planet_board) and _planet_board.has_method("set_cargo_transit_reduced_motion"):
		_planet_board.call("set_cargo_transit_reduced_motion", reduced_motion)
		consumers["public_resolution"] = true
	if is_instance_valid(_planet_board) and _planet_board.has_method("set_combat_impact_reduced_motion"):
		_planet_board.call("set_combat_impact_reduced_motion", reduced_motion)
	if (
		is_instance_valid(_commercial_audio_presentation_host)
		and _commercial_audio_presentation_host.has_method(
			"apply_presentation_settings"
		)
	):
		var audio_result_variant: Variant = (
			_commercial_audio_presentation_host.call(
				"apply_presentation_settings",
				normalized.duplicate(true)
			)
		)
		consumers["audio"] = (
			bool((audio_result_variant as Dictionary).get("accepted", false))
			if audio_result_variant is Dictionary
			else bool(audio_result_variant)
		)
	var language: String = normalized["language"]
	_presentation_settings_snapshot = normalized.duplicate(true)
	if is_node_ready() and language != _applied_text_language:
		_refresh_screen_text_for_language(language)
	_presentation_settings_consumer_status = consumers.duplicate(true)
	_presentation_settings_apply_count += 1
	_presentation_settings_last_reason = "presentation_settings_applied"
	return {
		"accepted": true,
		"reason_code": _presentation_settings_last_reason,
		"snapshot": _presentation_settings_snapshot.duplicate(true),
		"consumers": consumers.duplicate(true),
		"consumer_count": _true_value_count(consumers),
	}


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		if is_instance_valid(_planet_board) and _planet_board.has_method("end_card_drag"):
			_planet_board.call("end_card_drag")
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		var locale_lang := "zh-Hans" if TranslationServer.get_locale().begins_with("zh") else "en"
		if locale_lang != _applied_text_language:
			_refresh_screen_text_for_language(locale_lang)
		_refresh_scenario_preset_styles()


var _region_popup_choices_scroll: ScrollContainer


func _install_region_popup_choices_scroll() -> void:
	if not is_instance_valid(_region_popup_choices) or is_instance_valid(_region_popup_choices_scroll):
		return
	var parent := _region_popup_choices.get_parent()
	if parent == null:
		return
	var idx := _region_popup_choices.get_index()
	var orig_owner := _region_popup_choices.owner
	var scroll := ScrollContainer.new()
	scroll.name = "RegionPopupChoicesScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(scroll)
	parent.move_child(scroll, idx)
	parent.remove_child(_region_popup_choices)
	scroll.add_child(_region_popup_choices)
	_region_popup_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if orig_owner != null:
		_region_popup_choices.owner = orig_owner
	_region_popup_choices_scroll = scroll
	_region_popup_choices.minimum_size_changed.connect(_fit_region_popup_choices_scroll, CONNECT_DEFERRED)
	if is_instance_valid(_region_popup):
		_region_popup.visibility_changed.connect(_fit_region_popup_choices_scroll, CONNECT_DEFERRED)
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_fit_region_popup_choices_scroll):
		get_viewport().size_changed.connect(_fit_region_popup_choices_scroll)
	_fit_region_popup_choices_scroll()


func _fit_region_popup_choices_scroll() -> void:
	if not is_instance_valid(_region_popup_choices_scroll) or not is_instance_valid(_region_popup_choices):
		return
	var has_choices := _region_popup_choices.get_child_count() > 0
	_region_popup_choices_scroll.visible = has_choices
	if not has_choices:
		_region_popup_choices_scroll.custom_minimum_size = Vector2.ZERO
		return
	var vp_h := get_viewport_rect().size.y
	if vp_h <= 0.0:
		vp_h = 800.0
	var max_scroll_h := clampf(vp_h - 320.0, 140.0, 440.0)
	var content_h := _region_popup_choices.get_combined_minimum_size().y
	_region_popup_choices_scroll.custom_minimum_size = Vector2(0.0, minf(content_h + 6.0, max_scroll_h))


func _refresh_screen_text_for_language(language: String) -> void:
	_applied_text_language = language
	_refresh_public_feed_accessibility()
	_refresh_standard_supply_copy()
	_refresh_history()
	_refresh_existing_card_language()
	_refresh_opening_feedback()
	_refresh_stance_copy()
	if is_instance_valid(_ruleset_label):
		_ruleset_label.text = tr("教学章节") if _chapter_table else tr("标准局")
	if is_instance_valid(_combat_title):
		_combat_title.text = tr("战斗行动")
	if is_instance_valid(_combat_status) and _combat_status.text == _last_combat_projection_status_copy:
		_set_combat_projection_status(_combat_projection)
	_refresh_public_end_progress(_v075_snapshot)
	_refresh_commodity_warehouse_preview_text()
	_refresh_planet_view_header(_planet_first_candidate_enabled())
	_apply_pacing_state(_pacing_state)
	if is_instance_valid(_deck_lifecycle_presentation) and _deck_lifecycle_presentation.has_method("_refresh_labels"):
		_deck_lifecycle_presentation.call("_refresh_labels")
	if not _snapshot.is_empty():
		_refresh_phase()
		if _standard_supply_meta_style.is_empty() and is_instance_valid(_track_meta):
			var track_pub := ((_snapshot.get("unified_track", {}) as Dictionary).get("public_facts", {}) as Dictionary)
			_track_meta_base_text = (
				tr("补给 %d/%d · 空位 %d · 60%% 普通 / 40%% 商品 · 第 %d 次轮换 · %s → %s", &"supply_rotation")
				% [
					_track_real_card_count,
					V074_TRACK_VISIBLE_CAPACITY,
					_track_vacancy_slot_count,
					int(track_pub.get("scroll_sequence", 0)),
					_track_player_cue(_track_direction_source_player_id, "当前可领区"),
					_track_player_cue(_track_direction_target_player_id, "下位玩家"),
				]
			)
			_track_meta.text = "%s · %s" % [
				_track_meta_base_text,
				tr(TRACK_PRESENTATION_MARKERS[_track_motion_marker_index], &"supply_rotation"),
			]
	var dock_title_lbl := get_node_or_null("RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader/DockTitle") as Label
	if bool(_v075_snapshot.get("match_started", false)):
		var hand_facts := ((_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary)
		var hand_count := int(hand_facts.get("hand_count", (hand_facts.get("hand", []) as Array).size()))
		var commodity_count := int(hand_facts.get("commodity_inventory_count", (hand_facts.get("commodity_inventory", []) as Array).size()))
		if is_instance_valid(dock_title_lbl):
			if _active_hand_category == "commodity":
				var inv_title := tr("商品库存 %d/5 · 配置占普通行动槽", &"owned_goods") if _goods_installation_enabled() else tr("商品库存 %d/5 · 独立库存", &"owned_goods")
				dock_title_lbl.text = inv_title % commodity_count
			else:
				dock_title_lbl.text = tr("你的手牌 · %d", &"player_table") % hand_count
		if is_instance_valid(_general_hand_tab_button):
			_general_hand_tab_button.text = tr("手牌 %d/5", &"deck_zones") % hand_count
		if is_instance_valid(_commodity_hand_tab_button):
			_commodity_hand_tab_button.text = tr("商品 %d/5", &"deck_zones") % commodity_count
	elif is_instance_valid(dock_title_lbl):
		dock_title_lbl.text = tr("你的手牌", &"player_table")
	if is_instance_valid(_preview_label) and not _preview_receipt.is_empty():
		var req := _preview_receipt.get("request", {}) as Dictionary
		_preview_label.text = tr("%d 个区域 · %s · %s") % [
			int(_preview_receipt.get("region_count", 0)),
			_metadata_option_label(str(req.get("geography_complexity", ""))),
			_metadata_option_label(str(req.get("land_ocean_profile", ""))),
		]
	_refresh_standard_save_notice()
	for opt_btn: OptionButton in [_complexity_option, _profile_option]:
		if is_instance_valid(opt_btn):
			for idx in range(opt_btn.item_count):
				var meta := str(opt_btn.get_item_metadata(idx))
				if not meta.is_empty():
					opt_btn.set_item_text(idx, _metadata_option_label(meta))
	_update_current_action_panel()
	if not _selected_card_id.is_empty() and not _selected_card_definition_id.is_empty() and is_instance_valid(_action_status):
		_action_status.text = tr("已选 %s · 请选择地区目标") % tr(_card_type_label(_selected_card_definition_id))
	if is_instance_valid(_region_popup) and _region_popup.visible:
		if _current_action_mode == "commodity_info" and not _selected_commodity_item.is_empty():
			_render_commodity_action_popup()
		elif _current_action_mode == "commodity_merge":
			_region_popup_title.text = tr("免费商品合成 · 选择组合")
			_region_popup_body.text = tr("合成条件与结果沿用现有商品规则。确认前可检查两张商品；不收费、不占普通行动槽。")
			_sync_commodity_merge_choices("", _merge_input_blocked(_v076_facility_publication_busy()))
		elif _current_action_mode == "normal_merge":
			_region_popup_title.text = tr("普通手牌合成 · 选择组合")
			_region_popup_body.text = tr("选择要消耗的两张手牌。预览后可在当前行动区确认或取消。")
			var choose_btn := _region_popup_choices.get_node_or_null("NormalMergePairRow/NormalMergeChooseButton") as Button
			if is_instance_valid(choose_btn):
				choose_btn.text = tr("预览所选组合")
			_sync_normal_merge_menu(_normal_merge_pairs())
		elif not _monster_mode_popup_card_id.is_empty() and not _monster_mode_popup_payload.is_empty():
			_render_monster_card_mode_popup(_monster_mode_popup_payload, false)
		elif _is_military_target_popup_open() and not _selected_card_id.is_empty():
			_sync_military_target_popup(_hand_card_by_id(_selected_card_id))
		else:
			_refresh_facility_choice_copy()
	if is_instance_valid(_planet_first_layout):
		_planet_first_layout.call("refresh_panel_language")


func presentation_settings_snapshot() -> Dictionary:
	return _presentation_settings_snapshot.duplicate(true)


func enqueue_commercial_showcase_presentation_fixture(
	receipt: Dictionary,
	projection: Dictionary
) -> Dictionary:
	## Fixture-only Screen consumer for Showcase cues outside the four card-table
	## contracts.  It delegates to the unique production Director and cannot
	## author gameplay, claim Green, or bypass the dedicated card-table bridge.
	var cue_id := str(receipt.get("cue_id", "")).strip_edges()
	var receipt_id := str(receipt.get("receipt_id", "")).strip_edges()
	if (
		cue_id.is_empty()
		or cue_id in CARD_TABLE_PRESENTATION_CUE_IDS
		or receipt_id.is_empty()
		or str(receipt.get("schema", ""))
			!= "V076CommercialPresentationFixtureReceiptV1"
		or int(receipt.get("schema_version", -1)) != 1
		or not bool(receipt.get("accepted", false))
		or str(receipt.get("fixture_class", "")) != CARD_TABLE_FIXTURE_CONSUMER
		or not bool(receipt.get("fixture_sealed", false))
		or bool(receipt.get("natural_gameplay", true))
		or bool(receipt.get("gameplay_green", true))
		or bool(receipt.get("production_green", true))
		or bool(receipt.get("human_green", true))
		or str(projection.get("fixture_class", "")) != CARD_TABLE_FIXTURE_CONSUMER
		or bool(projection.get("natural_gameplay", true))
		or bool(projection.get("production_green", true))
		or bool(projection.get("human_green", true))
	):
		return {
			"accepted": false,
			"reason_code": "commercial_showcase_fixture_contract_invalid",
		}
	if (
		not is_instance_valid(_presentation_animation_director)
		or not _presentation_animation_director.has_method("enqueue_receipt")
	):
		return {
			"accepted": false,
			"reason_code": "commercial_showcase_fixture_director_missing",
		}
	var queued := _presentation_animation_director.call(
		"enqueue_receipt",
		receipt.duplicate(true),
		projection.duplicate(true)
	) as Dictionary
	if queued.is_empty():
		var reason := _combat_animation_director_rejection_reason()
		return {
			"accepted": false,
			"duplicate": reason == "animation_receipt_duplicate_suppressed",
			"reason_code": reason,
			"receipt_id": receipt_id,
			"cue_id": cue_id,
		}
	_commercial_showcase_fixture_active_receipts[receipt_id] = cue_id
	return {
		"accepted": true,
		"reason_code": "commercial_showcase_fixture_queued",
		"receipt_id": receipt_id,
		"cue_id": cue_id,
		"queued_cue": queued.duplicate(true),
	}


func finish_commercial_showcase_presentation_fixture(receipt_id: String) -> bool:
	var normalized := receipt_id.strip_edges()
	if (
		normalized.is_empty()
		or not _commercial_showcase_fixture_active_receipts.has(normalized)
		or not is_instance_valid(_presentation_animation_director)
		or not _presentation_animation_director.has_method("finish_receipt")
	):
		return false
	if not bool(_presentation_animation_director.call("finish_receipt", normalized)):
		return false
	_commercial_showcase_fixture_active_receipts.erase(normalized)
	return true


func enqueue_card_table_presentation(
	receipt: Dictionary,
	projection: Dictionary,
	consumer_class: String
) -> Dictionary:
	## The one Screen -> Director boundary for the production card-table cues.
	## It owns presentation-only exact-once bookkeeping, never Tick, RNG, card
	## zones, settlement authority, or any other gameplay state.
	var cue_id := str(receipt.get("cue_id", "")).strip_edges()
	var normalized_consumer := consumer_class.strip_edges().to_upper()
	if cue_id not in CARD_TABLE_PRESENTATION_CUE_IDS:
		return _reject_card_table_presentation(
			cue_id,
			"card_table_presentation_cue_not_allowed"
		)
	if not _card_table_consumer_allowed(cue_id, normalized_consumer):
		return _reject_card_table_presentation(
			cue_id,
			"card_table_presentation_consumer_not_allowed"
		)
	var contract := CARD_TABLE_PRESENTATION_CONTRACTS.get(
		cue_id,
		{}
	) as Dictionary
	var expected_schema := (
		"V076PresentationFixtureEnvelopeV1"
		if normalized_consumer == CARD_TABLE_FIXTURE_CONSUMER
		else str(contract.get("production_schema", ""))
	)
	if (
		str(receipt.get("schema", "")) != expected_schema
		or int(receipt.get("schema_version", -1)) != 1
		or str(receipt.get("receipt_kind", ""))
			!= str(contract.get("receipt_kind", ""))
	):
		return _reject_card_table_presentation(
			cue_id,
			"card_table_presentation_envelope_contract_invalid"
		)
	if (
		normalized_consumer == CARD_TABLE_FIXTURE_CONSUMER
		and (
			str(receipt.get("fixture_class", ""))
				!= CARD_TABLE_FIXTURE_CONSUMER
			or bool(receipt.get("production_green", true))
			or bool(receipt.get("human_green", true))
		)
	):
		return _reject_card_table_presentation(
			cue_id,
			"card_table_presentation_fixture_contract_invalid"
		)
	if not bool(receipt.get("accepted", false)):
		return _reject_card_table_presentation(
			cue_id,
			"card_table_presentation_receipt_not_accepted"
		)
	var receipt_id := str(receipt.get(
		"receipt_id",
		receipt.get("id", "")
	)).strip_edges()
	if receipt_id.is_empty():
		return _reject_card_table_presentation(
			cue_id,
			"card_table_presentation_receipt_identity_missing"
		)
	var fingerprint_source := receipt.duplicate(true)
	fingerprint_source.erase("receipt_fingerprint")
	var fingerprint := PresentationReceiptIdentity.canonical_sha256(
		fingerprint_source
	)
	if not PresentationReceiptIdentity.valid_sha256(fingerprint):
		return _reject_card_table_presentation(
			cue_id,
			"card_table_presentation_fingerprint_invalid"
		)
	if _card_table_presentation_seen_receipts.has(receipt_id):
		var prior := str(_card_table_presentation_seen_receipts.get(
			receipt_id,
			""
		))
		# Let the unique Director observe the same replay/collision as the Screen
		# ledger.  This preserves one exact-once diagnostic truth across both
		# layers without starting the surface twice.
		if (
			is_instance_valid(_presentation_animation_director)
			and _presentation_animation_director.has_method("enqueue_receipt")
		):
			_presentation_animation_director.call(
				"enqueue_receipt",
				receipt.duplicate(true),
				projection.duplicate(true)
			)
		if prior == fingerprint:
			_card_table_presentation_duplicate_count += 1
			_bump_card_table_cue_count(cue_id, "duplicate_count")
			_card_table_presentation_last_rejection_reason = (
				"card_table_presentation_duplicate_suppressed"
			)
			return {
				"accepted": false,
				"duplicate": true,
				"reason_code": _card_table_presentation_last_rejection_reason,
				"receipt_id": receipt_id,
				"cue_id": cue_id,
			}
		_card_table_presentation_collision_count += 1
		_bump_card_table_cue_count(cue_id, "collision_count")
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_identity_collision"
		)
		return {
			"accepted": false,
			"collision": true,
			"reason_code": _card_table_presentation_last_rejection_reason,
			"receipt_id": receipt_id,
			"cue_id": cue_id,
		}
	if (
		not is_instance_valid(_presentation_animation_director)
		or not _presentation_animation_director.has_method("enqueue_receipt")
	):
		return _reject_card_table_presentation(
			cue_id,
			"card_table_presentation_director_missing"
		)
	# Publish the lawful envelope by receipt before the Director emits its
	# synchronous cue_queued signal.  Headed observers can therefore bind the
	# exact event-time envelope instead of sampling the later per-cue tail row.
	_card_table_presentation_evidence_by_receipt[receipt_id] = {
		"receipt_id": receipt_id,
		"cue_id": cue_id,
		"consumer_class": normalized_consumer,
		"status": "PENDING_DIRECTOR_QUEUE",
		"envelope": receipt.duplicate(true),
		"queued_cue": {},
		"start_evidence": {},
		"finish_evidence": {},
		"abort_reason": "",
	}
	var queued := _presentation_animation_director.call(
		"enqueue_receipt",
		receipt.duplicate(true),
		projection.duplicate(true)
	) as Dictionary
	if queued.is_empty():
		_card_table_presentation_evidence_by_receipt.erase(receipt_id)
		return _reject_card_table_presentation(
			cue_id,
			_combat_animation_director_rejection_reason()
		)
	_card_table_presentation_seen_receipts[receipt_id] = fingerprint
	_card_table_presentation_active_receipts[receipt_id] = {
		"cue_id": cue_id,
		"consumer_class": normalized_consumer,
		"receipt_fingerprint": fingerprint,
		"queued_cue": queued.duplicate(true),
		"surface_started": false,
	}
	var receipt_evidence := (
		_card_table_presentation_evidence_by_receipt.get(
			receipt_id,
			{}
		) as Dictionary
	).duplicate(true)
	receipt_evidence["status"] = "QUEUED"
	receipt_evidence["queued_cue"] = queued.duplicate(true)
	_card_table_presentation_evidence_by_receipt[receipt_id] = receipt_evidence
	_card_table_presentation_evidence_by_cue[cue_id] = (
		receipt_evidence.duplicate(true)
	)
	_card_table_presentation_queued_count += 1
	_bump_card_table_cue_count(cue_id, "source_count")
	_bump_card_table_cue_count(cue_id, "envelope_count")
	_bump_card_table_cue_count(cue_id, "queued_count")
	_bump_card_table_classified_count(
		cue_id,
		normalized_consumer,
		"source_count"
	)
	_bump_card_table_classified_count(
		cue_id,
		normalized_consumer,
		"queued_count"
	)
	_card_table_presentation_last_envelope = receipt.duplicate(true)
	_card_table_presentation_last_envelope["bridge_consumer_class"] = (
		normalized_consumer
	)
	_card_table_presentation_last_rejection_reason = "none"
	return {
		"accepted": true,
		"reason_code": "card_table_presentation_queued",
		"receipt_id": receipt_id,
		"cue_id": cue_id,
		"consumer_class": normalized_consumer,
		"queued_cue": queued.duplicate(true),
	}


func begin_card_table_presentation_surface(
	receipt_id: String,
	evidence: Dictionary,
	consumer_class: String
) -> bool:
	var active := _card_table_presentation_active_receipts.get(
		receipt_id,
		{}
	) as Dictionary
	if active.is_empty():
		_card_table_presentation_surface_rejection_count += 1
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_surface_receipt_missing"
		)
		return false
	if str(active.get("consumer_class", "")) != (
		consumer_class.strip_edges().to_upper()
	):
		_card_table_presentation_surface_rejection_count += 1
		_bump_card_table_cue_count(
			str(active.get("cue_id", "")),
			"surface_rejection_count"
		)
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_surface_consumer_mismatch"
		)
		return false
	if bool(active.get("surface_started", false)):
		_card_table_presentation_surface_rejection_count += 1
		_bump_card_table_cue_count(
			str(active.get("cue_id", "")),
			"surface_rejection_count"
		)
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_surface_started_twice"
		)
		return false
	if not _card_table_surface_evidence_valid(evidence, "START"):
		_card_table_presentation_surface_rejection_count += 1
		_bump_card_table_cue_count(
			str(active.get("cue_id", "")),
			"surface_rejection_count"
		)
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_surface_start_evidence_invalid"
		)
		return false
	var cue_id := str(active.get("cue_id", ""))
	var normalized_evidence := evidence.duplicate(true)
	normalized_evidence["bridge_receipt_id"] = receipt_id
	normalized_evidence["cue_id"] = cue_id
	normalized_evidence["consumer_class"] = str(active.get(
		"consumer_class",
		""
	))
	active["surface_started"] = true
	active["surface_start_evidence"] = normalized_evidence.duplicate(true)
	_card_table_presentation_active_receipts[receipt_id] = active
	_card_table_presentation_surface_started_count += 1
	_bump_card_table_cue_count(cue_id, "surface_started_count")
	_bump_card_table_classified_count(
		cue_id,
		str(active.get("consumer_class", "")),
		"surface_started_count"
	)
	_card_table_presentation_last_surface_start = normalized_evidence
	var receipt_evidence := (
		_card_table_presentation_evidence_by_receipt.get(
			receipt_id,
			{}
		) as Dictionary
	).duplicate(true)
	if not receipt_evidence.is_empty():
		receipt_evidence["status"] = "STARTED"
		receipt_evidence["start_evidence"] = normalized_evidence.duplicate(true)
		_card_table_presentation_evidence_by_receipt[receipt_id] = (
			receipt_evidence
		)
	var cue_evidence := _card_table_presentation_evidence_by_cue.get(
		cue_id,
		{}
	) as Dictionary
	if str(cue_evidence.get("receipt_id", "")) == receipt_id:
		var updated_cue_evidence := cue_evidence.duplicate(true)
		updated_cue_evidence["status"] = "STARTED"
		updated_cue_evidence["start_evidence"] = normalized_evidence.duplicate(true)
		_card_table_presentation_evidence_by_cue[cue_id] = updated_cue_evidence
	_card_table_presentation_last_rejection_reason = "none"
	return true


func finish_card_table_presentation(
	receipt_id: String,
	evidence: Dictionary,
	consumer_class: String
) -> bool:
	var active := _card_table_presentation_active_receipts.get(
		receipt_id,
		{}
	) as Dictionary
	if active.is_empty():
		_card_table_presentation_finish_missing_count += 1
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_finish_receipt_missing"
		)
		return false
	if str(active.get("consumer_class", "")) != (
		consumer_class.strip_edges().to_upper()
	):
		_card_table_presentation_rejection_count += 1
		_bump_card_table_cue_count(
			str(active.get("cue_id", "")),
			"rejection_count"
		)
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_finish_consumer_mismatch"
		)
		return false
	if not bool(active.get("surface_started", false)):
		_card_table_presentation_surface_rejection_count += 1
		_bump_card_table_cue_count(
			str(active.get("cue_id", "")),
			"surface_rejection_count"
		)
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_finish_before_surface_start"
		)
		return false
	if not _card_table_surface_evidence_valid(evidence, "FINISH"):
		_card_table_presentation_surface_rejection_count += 1
		_bump_card_table_cue_count(
			str(active.get("cue_id", "")),
			"surface_rejection_count"
		)
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_surface_finish_evidence_invalid"
		)
		return false
	var cue_id := str(active.get("cue_id", ""))
	var normalized_evidence := evidence.duplicate(true)
	normalized_evidence["bridge_receipt_id"] = receipt_id
	normalized_evidence["cue_id"] = cue_id
	normalized_evidence["consumer_class"] = str(active.get(
		"consumer_class",
		""
	))
	var receipt_evidence_before_finish := (
		_card_table_presentation_evidence_by_receipt.get(
			receipt_id,
			{}
		) as Dictionary
	).duplicate(true)
	var pending_finish_evidence := receipt_evidence_before_finish.duplicate(true)
	if not pending_finish_evidence.is_empty():
		# finish_receipt emits synchronously only on success.  Publish the final
		# surface evidence first so that exact receipt observers see the terminal
		# row in that signal; restore the prior row if the Director rejects it.
		pending_finish_evidence["status"] = "FINISHED"
		pending_finish_evidence["finish_evidence"] = (
			normalized_evidence.duplicate(true)
		)
		_card_table_presentation_evidence_by_receipt[receipt_id] = (
			pending_finish_evidence
		)
	var director_finished := (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method("finish_receipt")
		and bool(_presentation_animation_director.call(
			"finish_receipt",
			receipt_id
		))
	)
	if not director_finished:
		if not receipt_evidence_before_finish.is_empty():
			_card_table_presentation_evidence_by_receipt[receipt_id] = (
				receipt_evidence_before_finish
			)
		_card_table_presentation_finish_missing_count += 1
		_bump_card_table_cue_count(
			str(active.get("cue_id", "")),
			"finish_missing_count"
		)
		_card_table_presentation_last_rejection_reason = (
			"card_table_presentation_director_finish_missing"
		)
		return false
	_card_table_presentation_active_receipts.erase(receipt_id)
	_card_table_presentation_finished_count += 1
	_card_table_presentation_surface_finished_count += 1
	_bump_card_table_cue_count(cue_id, "finished_count")
	_bump_card_table_cue_count(cue_id, "surface_finished_count")
	_bump_card_table_classified_count(
		cue_id,
		str(active.get("consumer_class", "")),
		"finished_count"
	)
	_bump_card_table_classified_count(
		cue_id,
		str(active.get("consumer_class", "")),
		"surface_finished_count"
	)
	_card_table_presentation_last_surface_finish = normalized_evidence
	var receipt_evidence := (
		_card_table_presentation_evidence_by_receipt.get(
			receipt_id,
			{}
		) as Dictionary
	).duplicate(true)
	if not receipt_evidence.is_empty():
		receipt_evidence["status"] = "FINISHED"
		receipt_evidence["finish_evidence"] = normalized_evidence.duplicate(true)
		_card_table_presentation_evidence_by_receipt[receipt_id] = (
			receipt_evidence
		)
	var cue_evidence := _card_table_presentation_evidence_by_cue.get(
		cue_id,
		{}
	) as Dictionary
	if str(cue_evidence.get("receipt_id", "")) == receipt_id:
		var updated_cue_evidence := cue_evidence.duplicate(true)
		updated_cue_evidence["status"] = "FINISHED"
		updated_cue_evidence["finish_evidence"] = normalized_evidence.duplicate(true)
		_card_table_presentation_evidence_by_cue[cue_id] = updated_cue_evidence
	_card_table_presentation_last_rejection_reason = "none"
	return true


func _abort_card_table_presentation(
	receipt_id: String,
	reason_code: String
) -> void:
	var active := _card_table_presentation_active_receipts.get(
		receipt_id,
		{}
	) as Dictionary
	if active.is_empty():
		return
	var cue_id := str(active.get("cue_id", ""))
	var receipt_evidence := (
		_card_table_presentation_evidence_by_receipt.get(
			receipt_id,
			{}
		) as Dictionary
	).duplicate(true)
	if not receipt_evidence.is_empty():
		receipt_evidence["status"] = "ABORTED"
		receipt_evidence["abort_reason"] = reason_code
		_card_table_presentation_evidence_by_receipt[receipt_id] = (
			receipt_evidence
		)
	var director_finished := (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method("finish_receipt")
		and bool(_presentation_animation_director.call(
			"finish_receipt",
			receipt_id
		))
	)
	_card_table_presentation_active_receipts.erase(receipt_id)
	_card_table_presentation_surface_rejection_count += 1
	_bump_card_table_cue_count(cue_id, "surface_rejection_count")
	if director_finished:
		_card_table_presentation_finished_count += 1
		_bump_card_table_cue_count(cue_id, "finished_count")
	else:
		_card_table_presentation_finish_missing_count += 1
	var cue_evidence := _card_table_presentation_evidence_by_cue.get(
		cue_id,
		{}
	) as Dictionary
	if str(cue_evidence.get("receipt_id", "")) == receipt_id:
		var updated_cue_evidence := cue_evidence.duplicate(true)
		updated_cue_evidence["status"] = "ABORTED"
		updated_cue_evidence["abort_reason"] = reason_code
		_card_table_presentation_evidence_by_cue[cue_id] = updated_cue_evidence
	_card_table_presentation_last_rejection_reason = reason_code


func card_table_presentation_debug_snapshot() -> Dictionary:
	_ensure_card_table_cue_count_rows()
	return {
		"schema": "V076CardTablePresentationBridgeDebugV1",
		"allowed_cue_ids": CARD_TABLE_PRESENTATION_CUE_IDS.duplicate(),
		"active_receipt_count": (
			_card_table_presentation_active_receipts.size()
		),
		"seen_receipt_count": _card_table_presentation_seen_receipts.size(),
		"queued_count": _card_table_presentation_queued_count,
		"finished_count": _card_table_presentation_finished_count,
		"duplicate_count": _card_table_presentation_duplicate_count,
		"collision_count": _card_table_presentation_collision_count,
		"rejection_count": _card_table_presentation_rejection_count,
		"finish_missing_count": _card_table_presentation_finish_missing_count,
		"surface_started_count": (
			_card_table_presentation_surface_started_count
		),
		"surface_finished_count": (
			_card_table_presentation_surface_finished_count
		),
		"surface_rejection_count": (
			_card_table_presentation_surface_rejection_count
		),
		"last_rejection_reason": (
			_card_table_presentation_last_rejection_reason
		),
		"last_envelope": _card_table_presentation_last_envelope.duplicate(true),
		"last_surface_start": (
			_card_table_presentation_last_surface_start.duplicate(true)
		),
		"last_surface_finish": (
			_card_table_presentation_last_surface_finish.duplicate(true)
		),
		"cue_evidence": _card_table_presentation_evidence_by_cue.duplicate(true),
		"cue_evidence_by_receipt": (
			_card_table_presentation_evidence_by_receipt.duplicate(true)
		),
		"cue_counts": _card_table_presentation_cue_counts.duplicate(true),
		"pending_final_settlement_count": int(
			not _pending_final_settlement.is_empty()
		),
		"pending_final_settlement_present_count": (
			_pending_final_settlement_present_count
		),
		"pending_final_settlement_cancel_count": (
			_pending_final_settlement_cancel_count
		),
		"pending_final_settlement_timeout_count": (
			_pending_final_settlement_timeout_count
		),
		"pending_final_settlement_progress_signature": (
			_pending_final_settlement_progress_signature
		),
		"pending_final_settlement_theater": (
			_pending_final_settlement_last_theater_debug.duplicate(true)
		),
		"animation_gameplay_mutation_count": 0,
		"animation_rng_draw_delta": 0,
		"animation_authority_sequence_delta": 0,
		"animation_card_zone_mutation_count": 0,
		"exact_once": (
			_card_table_presentation_collision_count == 0
			and _card_table_presentation_rejection_count == 0
			and _card_table_presentation_finish_missing_count == 0
			and _card_table_presentation_surface_rejection_count == 0
			and _card_table_presentation_active_receipts.is_empty()
			and _card_table_presentation_queued_count
				== _card_table_presentation_finished_count
			and _card_table_presentation_surface_started_count
				== _card_table_presentation_surface_finished_count
		),
	}


func _card_table_consumer_allowed(
	cue_id: String,
	consumer_class: String
) -> bool:
	if consumer_class == CARD_TABLE_FIXTURE_CONSUMER:
		return true
	if cue_id == "CARD_SELECT":
		return consumer_class == CARD_TABLE_AUTHORIZED_INPUT_CONSUMER
	if cue_id in ["CARD_PLAY_PUBLIC", "CARD_RESOLUTION_FOCUS"]:
		return consumer_class == CARD_TABLE_PUBLIC_PROJECTION_CONSUMER
	return consumer_class == CARD_TABLE_SETTLEMENT_PROJECTION_CONSUMER


func _card_table_surface_evidence_valid(
	evidence: Dictionary,
	stage: String
) -> bool:
	for field_name in [
		"gameplay_mutation_count",
		"rng_draw_delta",
		"authority_sequence_delta",
	]:
		if (
			not evidence.has(field_name)
			or typeof(evidence.get(field_name)) != TYPE_INT
			or int(evidence.get(field_name)) != 0
		):
			return false
	if (
		not evidence.has("presentation_only")
		or typeof(evidence.get("presentation_only")) != TYPE_BOOL
		or not bool(evidence.get("presentation_only"))
	):
		return false
	var normalized_stage := stage.strip_edges().to_upper()
	var required_rect_fields := (
		["source_rect", "target_rect"]
		if normalized_stage == "START"
		else ["end_rect"]
	)
	for field_name in required_rect_fields:
		if (
			not evidence.has(field_name)
			or not (evidence.get(field_name) is Rect2)
			or not (evidence.get(field_name) as Rect2).has_area()
		):
			return false
	return true


func _reject_card_table_presentation(
	cue_id: String,
	reason_code: String
) -> Dictionary:
	_card_table_presentation_rejection_count += 1
	_card_table_presentation_last_rejection_reason = reason_code
	if cue_id in CARD_TABLE_PRESENTATION_CUE_IDS:
		_bump_card_table_cue_count(cue_id, "rejection_count")
	return {
		"accepted": false,
		"reason_code": reason_code,
		"cue_id": cue_id,
	}


func _bump_card_table_cue_count(cue_id: String, field_name: String) -> void:
	if cue_id not in CARD_TABLE_PRESENTATION_CUE_IDS:
		return
	var row := (
		_card_table_presentation_cue_counts.get(
			cue_id,
			_empty_card_table_cue_count_row()
		) as Dictionary
	).duplicate(true)
	row[field_name] = int(row.get(field_name, 0)) + 1
	_card_table_presentation_cue_counts[cue_id] = row


func _empty_card_table_cue_count_row() -> Dictionary:
	return {
		"source_count": 0,
		"envelope_count": 0,
		"queued_count": 0,
		"surface_started_count": 0,
		"surface_finished_count": 0,
		"finished_count": 0,
		"duplicate_count": 0,
		"collision_count": 0,
		"rejection_count": 0,
		"finish_missing_count": 0,
		"surface_rejection_count": 0,
		"production_source_count": 0,
		"production_queued_count": 0,
		"production_surface_started_count": 0,
		"production_surface_finished_count": 0,
		"production_finished_count": 0,
		"fixture_source_count": 0,
		"fixture_queued_count": 0,
		"fixture_surface_started_count": 0,
		"fixture_surface_finished_count": 0,
		"fixture_finished_count": 0,
	}


func _bump_card_table_classified_count(
	cue_id: String,
	consumer_class: String,
	event_name: String
) -> void:
	var prefix := (
		"fixture"
		if consumer_class == CARD_TABLE_FIXTURE_CONSUMER
		else "production"
	)
	_bump_card_table_cue_count(cue_id, "%s_%s" % [prefix, event_name])


func _ensure_card_table_cue_count_rows() -> void:
	for cue_id in CARD_TABLE_PRESENTATION_CUE_IDS:
		if not _card_table_presentation_cue_counts.has(cue_id):
			_card_table_presentation_cue_counts[cue_id] = (
				_empty_card_table_cue_count_row()
			)


func _reset_card_table_presentation_bridge() -> void:
	_card_table_presentation_seen_receipts = {}
	_card_table_presentation_active_receipts = {}
	_card_table_presentation_surface_receipt_by_token = {}
	_card_table_public_play_lineage_by_token = {}
	_card_table_presentation_cue_counts = {}
	_ensure_card_table_cue_count_rows()
	_card_table_presentation_input_sequence = 0
	_card_table_presentation_queued_count = 0
	_card_table_presentation_finished_count = 0
	_card_table_presentation_duplicate_count = 0
	_card_table_presentation_collision_count = 0
	_card_table_presentation_rejection_count = 0
	_card_table_presentation_finish_missing_count = 0
	_card_table_presentation_surface_started_count = 0
	_card_table_presentation_surface_finished_count = 0
	_card_table_presentation_surface_rejection_count = 0
	_card_table_presentation_last_rejection_reason = "none"
	_card_table_presentation_last_envelope = {}
	_card_table_presentation_last_surface_start = {}
	_card_table_presentation_last_surface_finish = {}
	_card_table_presentation_evidence_by_cue = {}
	_card_table_presentation_evidence_by_receipt = {}
	_commercial_showcase_fixture_active_receipts = {}
	_final_settlement_presentation_generation += 1
	_final_settlement_presentation_tween = null
	_final_settlement_active_receipt_id = ""
	_final_settlement_active_consumer_class = ""
	_pending_final_settlement_generation += 1
	_pending_final_settlement = {}
	_pending_final_settlement_fingerprint = ""
	_final_settlement_projection_fingerprints = {}
	_pending_final_settlement_check_scheduled = false
	_pending_final_settlement_deadline_msec = 0
	_pending_final_settlement_progress_signature = ""
	_pending_final_settlement_present_count = 0
	_pending_final_settlement_cancel_count = 0
	_pending_final_settlement_timeout_count = 0
	_pending_final_settlement_last_theater_debug = {}


func _prepare_card_table_surfaces_for_new_game() -> void:
	(_planet_board as SpaceSyndicatePlanetBoard).reset_goods_flow_menu()
	_last_standard_trade_flow_signature = ""
	_shown_region_commodity_gdp_cents = -1
	_shown_standard_trade_price_revision = -1
	_chosen_owned_monster.clear()
	_latest_owned_card_queue_feedback.clear()
	_latest_track_purchase_feedback.clear()
	_reset_private_pending()
	_reset_military_pending()
	_clear_v076_facility_target_context()
	_cancel_pending_final_settlement("NEW_GAME")
	if (
		is_instance_valid(_central_public_action_arrangement)
		and _central_public_action_arrangement.has_method("reset_for_new_game")
	):
		_central_public_action_arrangement.call(
			"reset_for_new_game",
			"new_game"
		)
	for child_variant in _hand_rail.get_children():
		var child := child_variant as Control
		if (
			child != null
			and child.has_method("cancel_authorized_selection_presentation")
		):
			child.call(
				"cancel_authorized_selection_presentation",
				"INTERRUPTED_BY_NEW_GAME"
			)
	_cancel_final_settlement_presentation("NEW_GAME")


func record_presentation_input_response(
	sample_kind: String,
	elapsed_ms: float
) -> bool:
	if (
		not is_instance_valid(_presentation_animation_director)
		or not _presentation_animation_director.has_method(
			"record_input_response"
		)
	):
		return false
	return bool(_presentation_animation_director.call(
		"record_input_response",
		sample_kind,
		elapsed_ms
	))


func set_presentation_loading_active(active: bool) -> void:
	if _table_loading_visible != active:
		_table_loading_visible = active
		_sync_hand_keyboard_access()
	if (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method("set_loading_active")
	):
		_presentation_animation_director.call("set_loading_active", active)


func _bind_commercial_audio_presentation_host() -> void:
	if (
		not is_instance_valid(_commercial_audio_presentation_host)
		or not is_instance_valid(_presentation_animation_director)
		or not _commercial_audio_presentation_host.has_method(
			"bind_animation_director"
		)
	):
		return
	var result: Variant = _commercial_audio_presentation_host.call(
		"bind_animation_director",
		_presentation_animation_director
	)
	if result is Dictionary:
		_commercial_audio_director_bind_count += int(bool(
			(result as Dictionary).get("accepted", false)
		))
	else:
		_commercial_audio_director_bind_count += int(bool(result))


func _presentation_planet_map_view() -> Control:
	if (
		not is_instance_valid(_planet_board)
		or not _planet_board.has_method("get_embedded_map_view")
	):
		return null
	return _planet_board.call("get_embedded_map_view") as Control


func _normalized_presentation_settings(snapshot: Dictionary) -> Dictionary:
	var normalized := DEFAULT_PRESENTATION_SETTINGS.duplicate(true)
	for key_variant in DEFAULT_PRESENTATION_SETTINGS.keys():
		var key := str(key_variant)
		if snapshot.has(key):
			normalized[key] = snapshot.get(key)
	normalized["master_volume"] = clampf(
		float(normalized.get("master_volume", 1.0)), 0.0, 1.0
	)
	normalized["music_volume"] = clampf(
		float(normalized.get("music_volume", 0.75)), 0.0, 1.0
	)
	normalized["sfx_volume"] = clampf(
		float(normalized.get("sfx_volume", 0.85)), 0.0, 1.0
	)
	normalized["reduced_motion"] = bool(normalized.get(
		"reduced_motion", false
	))
	normalized["screen_shake"] = bool(normalized.get("screen_shake", true))
	normalized["tooltip_delay_ms"] = clampi(
		int(normalized.get("tooltip_delay_ms", 420)), 0, 1200
	)
	return normalized


func _true_value_count(source: Dictionary) -> int:
	var count := 0
	for value in source.values():
		count += int(bool(value))
	return count


func show_new_game_setup() -> void:
	## Re-enter the already-owned embedded New Game surface from the commercial
	## shell.  This changes no authority state and does not create a second setup
	## owner.
	_start_overlay.visible = true
	_refresh_playtest_context()
	call_deferred("_focus_seed_input_for_new_game_setup")


func _configure_standard_economic_mode_setup() -> void:
	# Selection is presentation-only until the original New Game confirmation.
	# A finished match's existing fresh-Main route carries only this UI enum.
	_standard_economic_mode_option.clear()
	_standard_economic_mode_option.add_item("标准局 · 基础经济")
	_standard_economic_mode_option.set_item_metadata(0, STANDARD_ECONOMIC_LEGACY)
	_standard_economic_mode_option.add_item("标准局 · 真实商品经济（候选）")
	_standard_economic_mode_option.set_item_metadata(1, StandardCommodityProfile.PROFILE_ID)
	var selected := STANDARD_ECONOMIC_LEGACY
	var root_window := get_tree().root
	if root_window.has_meta(STANDARD_ECONOMIC_SETUP_META):
		var pending: Variant = root_window.get_meta(STANDARD_ECONOMIC_SETUP_META)
		root_window.remove_meta(STANDARD_ECONOMIC_SETUP_META)
		if pending is String and pending in [STANDARD_ECONOMIC_LEGACY, StandardCommodityProfile.PROFILE_ID]:
			selected = pending
	_standard_economic_mode_option.item_selected.connect(_on_standard_economic_mode_selected)
	set_standard_economic_mode(selected)


func set_standard_economic_mode(mode: String) -> bool:
	if mode not in [STANDARD_ECONOMIC_LEGACY, StandardCommodityProfile.PROFILE_ID]:
		_show_toast("standard_commodity_mode_invalid", false)
		return false
	_standard_economic_setup_mode = mode
	if not is_instance_valid(_standard_economic_mode_option):
		return true
	var candidate := mode == StandardCommodityProfile.PROFILE_ID
	_standard_economic_mode_option.select(1 if candidate else 0)
	_standard_economic_mode_hint.text = (
		"仅支持新局｜全场设施行动达到本局目标后结算；按设施→资产→座位判胜。"
		if candidate else "基础经济：设施收益受昼夜与区域完整度影响。"
	)
	_standard_economic_mode_hint.tooltip_text = (
		"真实商品经济（候选）使用实际生产、需求、仓储和物流。全场设施行动达到本局目标后结算；胜者按设施数、资产总量、座位顺序比较，GDP不直接判胜。当前仅支持新局，不支持中途保存/读取。"
		if candidate else "使用当前标准经济与终局规则；教学章节进度单独保存。"
	)
	_refresh_standard_save_notice()
	return true


func _on_standard_economic_mode_selected(index: int) -> void:
	var mode: Variant = _standard_economic_mode_option.get_item_metadata(index)
	if not mode is String:
		set_standard_economic_mode(_standard_economic_setup_mode)
		_show_toast("standard_commodity_mode_invalid", false)
		return
	if not set_standard_economic_mode(mode):
		set_standard_economic_mode(_standard_economic_setup_mode)


func _request_new_game(player_count: int) -> void:
	# Preserve the active V074 map/seat draft and original click-through guard.
	# Map preview never receives this field, and legacy remains field-absent.
	_last_planet_payload_signature = ""
	var parameters := _map_parameters(player_count)
	if _standard_economic_setup_mode == StandardCommodityProfile.PROFILE_ID:
		parameters["standard_economic_mode"] = StandardCommodityProfile.PROFILE_ID
	_emit_intent("new_game.start", parameters)
	_map_input_guard_until_msec = Time.get_ticks_msec() + NEW_GAME_MAP_INPUT_GUARD_MSEC


func _focus_seed_input_for_new_game_setup() -> void:
	## The commercial menu button owns GUI focus until its overlay closes.  Move
	## that presentation-only focus to the existing Seed owner on the next idle
	## edge so physical and MCP key events share the same visible input target.
	if (
		not _start_overlay.visible
		or not _seed_input.visible
		or not _seed_input.editable
	):
		return
	_seed_input.grab_focus()
	_seed_input.select_all()


func _configure_commodity_preview_dock() -> void:
	"""Keep the independent commodity projection beside the hand, not above it.

	The V073 inherited dock was a vertical stack.  A fixed-height V075 dock also
	contains the hand, queue and command row, so a vertical commodity sibling is
	necessarily clipped on a real table.  Reparenting this existing projection
	consumer into DockBody preserves the commodity owner while giving both hand
	owners a stable horizontal surface.
	"""
	if not is_instance_valid(_commodity_hand_preview_panel):
		return
	var dock_body := get_node_or_null(
		"RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody"
	) as HBoxContainer
	if dock_body == null:
		return
	if _commodity_hand_preview_panel.get_parent() != dock_body:
		_commodity_hand_preview_panel.reparent(dock_body, false)
		# Keep the hand first, the independent commodity preview second, and the
		# existing action queue last.  No owner or authority data moves here.
		dock_body.move_child(_commodity_hand_preview_panel, 1)
	_commodity_hand_preview_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_commodity_hand_preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_commodity_hand_preview_panel.custom_minimum_size.y = 0.0
	_commodity_hand_preview_panel.mouse_filter = Control.MOUSE_FILTER_PASS


var _v076_ui_process_cpu_profile_enabled: bool = OS.get_environment("V076_MAP_MOTION_CPU_PROFILE") == "1"

func _process(delta: float) -> void:
	var process_started_usec := Time.get_ticks_usec() if _v076_ui_process_cpu_profile_enabled else 0
	var process_section_started_usec := process_started_usec
	_runtime_frame_count += 1
	if _v076_screen_steps_input_hold and _v076_screen_steps_input.is_empty() and not _v076_facility_publication_busy():
		_v076_screen_steps_input_hold = false
		# Recompute from the final current DTO, never restore entry-time bits.
		_refresh_phase()
		_refresh_hand()
		_refresh_queue()
		_update_current_action_panel()
	if not _keyboard_withdraw_return.is_empty():
		if not _withdraw_table_open() or _v075_snapshot.get("match_id") != _keyboard_withdraw_return.match_id \
				or _v075_snapshot.get("batch_number") != _keyboard_withdraw_return.batch \
				or _v075_snapshot.get("viewer_id") != _keyboard_withdraw_return.viewer:
			_keyboard_withdraw_return.clear()
		elif not _keyboard_withdraw_return.buffered and not _v076_screen_steps_blocks_input() and not _v076_facility_publication_busy():
			_finish_keyboard_withdraw_return()
	# This getter reads only the Flow publication counters; no player snapshot.
	if _v076_facility_publication_busy() != _v076_publication_controls_pending:
		_refresh_phase()
		if _current_action_mode == "normal_merge":
			_revalidate_current_action()
		elif _current_action_mode in ["purchase", "commodity_merge"]:
			_update_current_action_panel()
	_poll_v076_facility_target_context()
	if not _keyboard_target_focus.is_empty():
		_update_keyboard_target_focus()
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_screen_publication_target_gate", Time.get_ticks_usec() - process_section_started_usec)
		process_section_started_usec = Time.get_ticks_usec()
	_sync_bottom_countdown(delta)
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_screen_countdown", Time.get_ticks_usec() - process_section_started_usec)
		process_section_started_usec = Time.get_ticks_usec()
	_update_resolution_screen_links()
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_screen_resolution_links", Time.get_ticks_usec() - process_section_started_usec)
		process_section_started_usec = Time.get_ticks_usec()
	_acceptance_refresh_elapsed += delta
	_advance_track_presentation(delta)
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_screen_track_interpolation", Time.get_ticks_usec() - process_section_started_usec)
		process_section_started_usec = Time.get_ticks_usec()
	if _acceptance_refresh_elapsed >= ACCEPTANCE_REFRESH_SECONDS:
		_acceptance_refresh_elapsed = 0.0
		_refresh_open_region_work()
		_refresh_live_standard_trade_surface()
		_refresh_live_commodity_economy_projection()
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_screen_commodity_interval", Time.get_ticks_usec() - process_section_started_usec)
		_record_v076_projection_section("frame_screen_process_total", Time.get_ticks_usec() - process_started_usec)


func presentation_cpu_profile_snapshot() -> Dictionary:
	# Fixed primitive diagnostic rows only. No snapshot, authority or private read.
	var counters: Dictionary = {}
	for section: String in ["frame_screen_publication_target_gate", "frame_screen_countdown", "frame_screen_resolution_links", "frame_screen_track_interpolation", "frame_screen_commodity_interval", "frame_screen_process_total"]:
		counters[section] = (_v076_projection_section_timings.get(section, {"count": 0, "total_usec": 0, "max_usec": 0, "last_usec": 0}) as Dictionary).duplicate(true)
	return {"schema": "V076ScreenProcessCpuProfileV1", "enabled": _v076_ui_process_cpu_profile_enabled, "diagnostic_only": true, "authority_reads": 0, "authority_writes": 0, "gpu_timing": false, "timings_may_nest_do_not_sum": true, "scope": "synchronous_process_body_elapsed_wall; total includes timer accounting; does not include RenderingServer.draw", "counters": counters}

func _refresh_live_commodity_economy_projection() -> void:
	# Existing one-second edge: read only commodity data, preserving action state.
	if not _commodity_candidate_enabled() or str(_v075_snapshot.get("phase", "")) != "submission" \
			or not is_instance_valid(_v075_flow) or not _v075_flow.has_method("local_commodity_display_snapshot"):
		return
	var started_usec := Time.get_ticks_usec()
	var current := _v075_flow.call("local_commodity_display_snapshot") as Dictionary
	var economy := current.get("commodity_economy", {}) as Dictionary
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	var previous_economy := _v075_snapshot.get("commodity_economy", {}) as Dictionary
	if current.get("accepted") == true and current.get("viewer_id") == viewer \
			and economy.get("accepted") == true and economy.get("owner_id") == viewer \
			and not str(current.get("session_id", "")).is_empty() \
			and current.get("session_id") == economy.get("session_id") \
			and current.get("session_id") == previous_economy.get("session_id") \
			and current.get("match_id") == _v075_snapshot.get("match_id") \
			and current.get("phase") == _v075_snapshot.get("phase") \
			and current.get("batch_id") == _v075_snapshot.get("batch_id") \
			and economy.get("economic_policy") == "commodity_chain_candidate_v1" \
			and economy.get("profile_id") == "commodity_chain_candidate_v1":
		var color := str(_selected_commodity_item.get("primary_color", _selected_card_color))
		var previous_status := _commodity_warehouse_status_text(color)
		_v075_snapshot["commodity_economy"] = economy.duplicate(true)
		_refresh_commodity_warehouse_preview_text()
		var status := _commodity_warehouse_status_text(color)
		if not previous_status.is_empty() and status != previous_status:
			if is_instance_valid(_region_popup_body) and _current_action_mode == "commodity_info" and _region_popup.visible:
				_region_popup_body.text = _region_popup_body.text.replace(previous_status, status)
			if is_instance_valid(_current_action_details):
				_current_action_details.tooltip_text = _current_action_details.tooltip_text.replace(previous_status, status)
	_record_v076_projection_section("v075_commodity_economy_refresh", Time.get_ticks_usec() - started_usec)


func _layout_bottom_countdown() -> void:
	if not is_instance_valid(_bottom_countdown_bar):
		return
	var viewport_size := size
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		viewport_size = get_viewport_rect().size
	var header := get_node_or_null("RootMargin/Shell/Header") as Control
	var header_bottom := 82.0
	if header != null:
		header_bottom = header.get_global_rect().end.y - global_position.y
	# The live theme gives the authored PanelContainer a 31 px combined minimum
	# (label + margins + border).  Keep one whole-pixel safety row around that
	# minimum: an exact 30 px host made the panel resolve to y=-0.5 / height=31
	# and visually clipped its border even though the text itself still fit.
	var bar_height := 32.0
	var bar_width := clampf(viewport_size.x * 0.44, 280.0, 560.0)
	var bar_x := (viewport_size.x - bar_width) * 0.5
	# The expanding spacer ends one header gap before the first visible control.
	var free_rect := get_global_transform().affine_inverse() * _header_utility_spacer.get_global_rect()
	if free_rect.size.x > 0.0:
		bar_width = minf(bar_width, free_rect.size.x)
		bar_x = clampf(bar_x, free_rect.position.x, free_rect.end.x - bar_width)
	var bar_y := clampf(
		header_bottom - bar_height - 4.0,
		2.0,
		maxf(2.0, viewport_size.y - bar_height - 2.0)
	)
	_bottom_countdown_bar.position = Vector2(bar_x, bar_y)
	_bottom_countdown_bar.size = Vector2(bar_width, bar_height)
	_bottom_countdown_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _fullscreen_turn_state() -> Array:
	return [_v075_snapshot.get("batch_id"), _v075_snapshot.get("phase"), _v075_snapshot.get("submission_locked"), _action_submission_pending]


func _set_fullscreen_clock_caption(caption: String) -> void:
	if caption == _fullscreen_clock_caption:
		return
	_fullscreen_clock_caption = caption
	if is_instance_valid(_planet_board):
		_planet_board.call("set_fullscreen_clock", caption)


func _sync_bottom_countdown(delta: float = 0.0) -> void:
	if not is_instance_valid(_bottom_countdown_bar):
		return
	if is_instance_valid(_planet_board) and _planet_board.call("is_fullscreen_open") and _last_fullscreen_turn_state != _fullscreen_turn_state():
		_sync_fullscreen_planet_operations()
	var phase := str(_snapshot.get("phase", "idle"))
	if phase != "submission":
		_set_fullscreen_clock_caption(tr(str(PHASE_DISPLAY_NAMES.get(phase, "待命")), &"phase_clock"))
		_bottom_countdown_bar.call("set_state", {"visible": false})
		return
	var total := float(_snapshot.get("submission_seconds_total", 0.0))
	if total <= 0.0:
		# Fail closed if the authority projection is missing.  Presentation must
		# never manufacture a replacement gameplay window duration.
		_set_fullscreen_clock_caption(tr("提交窗口", &"phase_clock"))
		_bottom_countdown_bar.call("set_state", {"visible": false})
		return
	var effective_multiplier := maxi(
		0,
		int(_pacing_state.get("effective_multiplier", _pacing_multiplier))
	)
	if _submission_clock_reader.is_valid():
		_submission_remaining = float(_submission_clock_reader.call(
			str(_snapshot.get("match_id", "")), int(_snapshot.get("batch_number", -1))
		))
	else:
		_submission_remaining = maxf(0.0, _submission_remaining - delta * float(effective_multiplier))
	var remaining := clampf(_submission_remaining, 0.0, total)
	_timer_label.text = "%02d s" % ceili(remaining)
	_timer_progress.value = remaining
	var coach_paused := _coach_pacing_gate_active
	var paused := coach_paused or effective_multiplier == 0
	var prefix := "规划行动"
	if coach_paused:
		prefix = "教学暂停"
	elif paused:
		prefix = "计时暂停"
	elif _snapshot.get("submission_locked") == true:
		prefix = "已锁定"
	var caption := "%s · %02ds" % [tr(prefix, &"phase_clock"), ceili(remaining)]
	_set_fullscreen_clock_caption(caption)
	_bottom_countdown_bar.call("set_state", {
		"visible": true,
		"remaining": remaining,
		"total": total,
		"ratio": remaining / total,
		"label": caption,
		"label_tooltip": tr("倒计时显示本轮共同提交行动的剩余时间。", &"phase_clock"),
		"bar_tooltip": tr("进度条越短，剩余提交时间越少。", &"phase_clock"),
		"accent": Color("#f6d365") if paused else Color("#7ee7c6"),
	})


func bind_application_flow(
	flow: Node,
	identity: Dictionary,
	capabilities: Dictionary
) -> void:
	if flow != _v075_flow:
		_close_supply_inspection()
		_standard_supply_advance.clear()
	_release_track_presentation_source()
	_v075_flow = flow
	_submission_clock_reader = Callable(flow, "submission_seconds_for_window") if is_instance_valid(flow) and flow.has_method("submission_seconds_for_window") else Callable()
	_v075_identity = identity.duplicate(true)
	_v075_capabilities = capabilities.duplicate(true)
	var viewer := _resolve_viewer_player_id(identity, flow)
	if viewer != _viewer_player_id:
		_close_supply_inspection()
		_reset_private_pending()
		_clear_combat_projection()
	_viewer_player_id = viewer
	_refresh_track_cash_heading({})
	_bind_presentation_source(flow)
	_bind_pacing_source(flow)
	_bind_track_presentation_source(flow)
	super.bind_application_flow(flow, identity, capabilities)
	if is_instance_valid(flow) and flow.has_method("bind_bounded_ui_render_port"):
		flow.call("bind_bounded_ui_render_port", self)
	call_deferred("_reconcile_coach_pacing_gate")
	_set_v075_chrome()
	_set_combat_projection_status({})
	_update_acceptance_state()


func apply_snapshot(snapshot: Dictionary) -> void:
	var v075_apply_started_usec := Time.get_ticks_usec()
	var v075_section_started_usec := v075_apply_started_usec
	var incoming := snapshot
	var incoming_ruleset := str(incoming.get("ruleset_id", ""))
	if incoming.get("match_id") != _v075_snapshot.get("match_id") or incoming.get("viewer_id") != _v075_snapshot.get("viewer_id"):
		_clear_opening_feedback()
		_reported_goods_results.clear()
		_standard_supply_advance.clear()
		_last_standard_trade_flow_signature = ""
		_shown_region_commodity_gdp_cents = -1
		_shown_standard_trade_price_revision = -1
	_refresh_public_end_progress(incoming)
	_refresh_track_cash_heading(incoming if incoming_ruleset in ["", V075_RULESET_ID] else {})
	_sync_standard_trade_map_surface(incoming if incoming_ruleset in ["", V075_RULESET_ID] else {})
	if (
		not incoming_ruleset.is_empty()
		and incoming_ruleset not in [BASE_V074_RULESET_ID, V075_RULESET_ID]
	):
		super.apply_snapshot(snapshot)
		return
	if _v076_screen_steps_begin(incoming, _v075_flow):
		_record_v076_projection_section("v075_apply_snapshot_dispatch", Time.get_ticks_usec() - v075_apply_started_usec)
		return
	if is_instance_valid(_deck_lifecycle_presentation):
		_deck_lifecycle_presentation.call(
			"apply_private_projection",
			incoming
		)
	_record_v076_projection_section("v075_deck_projection", Time.get_ticks_usec() - v075_section_started_usec)
	var previous_phase := str(_v075_snapshot.get("phase", ""))
	var incoming_phase := str(incoming.get("phase", ""))
	var previous_sequence := int((
		(_v075_snapshot.get("unified_track", {}) as Dictionary).get(
			"public_facts", {}
		) as Dictionary
	).get("scroll_sequence", -1))
	var incoming_sequence := int((
		(incoming.get("unified_track", {}) as Dictionary).get(
			"public_facts", {}
		) as Dictionary
	).get("scroll_sequence", -1))
	if (
		not _v076_handoff_fast_path_reentry
		and previous_phase == "maintenance"
		and incoming_phase == "submission"
		and incoming_sequence > previous_sequence
	):
		# Publish the new planning controls together. The hand reads legal targets
		# and affordability from this same viewer snapshot before accepting input.
		_v075_snapshot = incoming
		_pending_public_card_instance_ids = {}
		for pending_variant in incoming.get("pending_public_card_instance_ids", []) as Array:
			var pending_id := str(pending_variant)
			if not pending_id.is_empty():
				_pending_public_card_instance_ids[pending_id] = true
		_snapshot = _parent_compatibility_snapshot(incoming)
		# The fast handoff path returns before the inherited apply_snapshot() call.
		# Copy the remaining time from this same authoritative snapshot now, or the
		# prior maintenance value (0) is presented until the deferred full refresh.
		_submission_remaining = float(_snapshot.get(
			"submission_seconds_remaining",
			0.0
		))
		_refresh_phase()
		if _current_action_mode == "normal_merge":
			_revalidate_current_action()
		elif _current_action_mode == "commodity_merge":
			_update_current_action_panel()
		_sync_bottom_countdown()
		_refresh_track()
		_refresh_hand()
		_refresh_central_public_action_arrangement()
		_sync_terminal_phase(incoming_phase)
		# The authority edge is already committed. Defer the diagnostic-only
		# acceptance walk so it cannot block the next-player handoff.
		call_deferred("_update_acceptance_state")
		_v076_deferred_full_snapshot = incoming.duplicate(true)
		if not _v076_full_snapshot_scheduled:
			_v076_full_snapshot_scheduled = true
			get_tree().create_timer(0.35).timeout.connect(
				_flush_v076_handoff_snapshot
			)
		_record_v076_projection_section("v075_apply_snapshot_total", Time.get_ticks_usec() - v075_apply_started_usec)
		return
	# A newer complete projection supersedes the pending fast-handoff copy.
	_v076_deferred_full_snapshot = {}
	_v075_snapshot = incoming
	v075_section_started_usec = Time.get_ticks_usec()
	var pending_ids := incoming.get("pending_public_card_instance_ids", []) as Array
	_pending_public_card_instance_ids = {}
	for pending_variant in pending_ids:
		var pending_id := str(pending_variant)
		if not pending_id.is_empty():
			_pending_public_card_instance_ids[pending_id] = true
	_refresh_central_public_action_arrangement()
	_update_combat_session(incoming)
	_record_v076_projection_section("v075_central_session", Time.get_ticks_usec() - v075_section_started_usec)
	v075_section_started_usec = Time.get_ticks_usec()
	var parent_snapshot := _parent_compatibility_snapshot(incoming)
	_record_v076_projection_section("v075_parent_compatibility", Time.get_ticks_usec() - v075_section_started_usec)
	v075_section_started_usec = Time.get_ticks_usec()
	# Parent apply_snapshot refreshes the same diagnostic through virtual
	# dispatch before this class applies its combat projection. Keep one full
	# audit at the existing final edge and preserve any caller's suppression.
	var previous_acceptance_suppression := _v076_acceptance_refresh_suppressed
	_v076_acceptance_refresh_suppressed = true
	super.apply_snapshot(parent_snapshot)
	_v076_acceptance_refresh_suppressed = previous_acceptance_suppression
	_record_v076_projection_section("v075_parent_apply", Time.get_ticks_usec() - v075_section_started_usec)
	_v076_apply_snapshot_tail(incoming, v075_apply_started_usec)


func _v076_apply_snapshot_tail(incoming: Dictionary, v075_apply_started_usec: int) -> void:
	var v075_section_started_usec: int = Time.get_ticks_usec()
	call_deferred("_sync_public_arrangement_source_anchors")
	_sync_terminal_phase(str(incoming.get("phase", "")))
	var projection := _extract_combat_projection(incoming)
	if not projection.is_empty():
		projection = _projection_for_phase(
			projection,
			str(incoming.get("phase", ""))
		)
	_record_v076_projection_section("v075_combat_extract", Time.get_ticks_usec() - v075_section_started_usec)
	v075_section_started_usec = Time.get_ticks_usec()
	if projection.is_empty():
		_clear_combat_projection()
	else:
		apply_combat_projection(
			projection,
			str(incoming.get("preferred_source_instance_id", ""))
		)
	_record_v076_projection_section("v075_combat_apply", Time.get_ticks_usec() - v075_section_started_usec)
	v075_section_started_usec = Time.get_ticks_usec()
	_revalidate_current_action()
	if _v076_handoff_fast_path_reentry:
		call_deferred("_update_acceptance_state")
	else:
		_update_acceptance_state()
	_sync_bottom_countdown()
	_record_v076_projection_section("v075_action_bottom", Time.get_ticks_usec() - v075_section_started_usec)
	_record_v076_projection_section("v075_apply_snapshot_total", Time.get_ticks_usec() - v075_apply_started_usec)

func _flush_v076_handoff_snapshot() -> void:
	_v076_full_snapshot_scheduled = false
	if _v076_deferred_full_snapshot.is_empty():
		return
	var snapshot := _v076_deferred_full_snapshot.duplicate(true)
	_v076_deferred_full_snapshot = {}
	_v076_handoff_fast_path_reentry = true
	apply_snapshot(snapshot)
	_v076_handoff_fast_path_reentry = false


func _set_private_pending(pending: bool, intent_id := "") -> void:
	if pending and not _private_pending and _owned_monster_selector.is_visible_in_tree() and _owned_monster_selector.selected >= 0:
		_pending_skill_monster_label = _owned_monster_selector.get_item_text(_owned_monster_selector.selected)
	elif not pending:
		_pending_skill_monster_label = ""
	_owned_monster_selector.disabled = pending or _is_combat_terminal()
	if pending:
		_owned_monster_selector.get_popup().hide()
	_private_pending = pending
	_private_pending_id = intent_id.strip_edges() if pending else ""
	if (
		is_instance_valid(_combat_surface)
		and _combat_surface.has_method("set_private_skill_submission_pending")
	):
		_combat_surface.call("set_private_skill_submission_pending", pending)


func _refresh_action_submission_pending() -> void:
	_action_submission_pending = (
		_private_pending
		or not _military_pending_id.is_empty()
		or not _v076_buffered_action_context_by_intent.is_empty()
	)


func _reset_private_pending() -> void:
	var pending_id := _private_pending_id
	if not pending_id.is_empty(): _v076_buffered_action_context_by_intent.erase(pending_id)
	_set_private_pending(false)
	_refresh_action_submission_pending()


func _reset_military_pending() -> void:
	var pending_id := _military_pending_id
	if not pending_id.is_empty(): _v076_buffered_action_context_by_intent.erase(pending_id)
	_military_pending_id = ""
	_refresh_action_submission_pending()


func _consume_v076_pending_transport_receipt(receipt: Dictionary) -> bool:
	var schema := str(receipt.get("schema", ""))
	if schema not in ["V076BufferedApplicationInputV1", "V076BufferedInputCancellationV1"]:
		return false
	# Transport acknowledgements never imply authority acceptance or cost.
	if receipt.get("authority_committed") != false or receipt.has("accepted"):
		return true
	var intent_id := str(receipt.get("intent_id", ""))
	if intent_id.is_empty():
		return true
	if schema == "V076BufferedInputCancellationV1":
		var cancelled := bool(receipt.get("cancelled", false))
		var had_context := _v076_buffered_action_context_by_intent.has(intent_id)
		var cancel_kind := str(receipt.get("intent_kind", ""))
		var targets_private := (
			_private_pending and not _private_pending_id.is_empty()
			and intent_id == _private_pending_id
		)
		var targets_military := (
			not _military_pending_id.is_empty()
			and intent_id == _military_pending_id
		)
		var private_cancelled := (
			cancelled and targets_private
			and cancel_kind == _private_skill_intent_kind()
		)
		var military_cancelled := (
			cancelled and targets_military
			and cancel_kind == _military_intent_kind()
		)
		var remove_ctx := (
			cancelled and had_context
			and (
				not (targets_private or targets_military)
				or private_cancelled or military_cancelled
			)
		)
		if remove_ctx:
			_v076_buffered_action_context_by_intent.erase(intent_id)
		if private_cancelled:
			_combat_status.text = _skill_feedback_for_pending_monster(str(PlayerActionFeedback.REJECTED_TEXT.get(
				str(receipt.get("reason_code", "")), "已取消技能请求"
			)))
			_set_private_pending(false)
		if military_cancelled:
			_military_pending_id = ""
		if remove_ctx or private_cancelled or military_cancelled:
			_refresh_action_submission_pending()
			if str(receipt.get("reason_code", "")) == "mode_cancel" \
					and not _action_submission_pending:
				_cancel_current_action() # Only the requested local mode is closed.
			else:
				_update_current_action_panel()
		return true
	var kind := str(receipt.get("intent_kind", ""))
	var known_kind := kind in [
		"track.acquire", "card.queue", "commodity.queue", "merge.normal",
		"merge.commodity"
	] or kind in [_military_intent_kind(), _private_skill_intent_kind()]
	if not known_kind:
		return true
	if not _v076_buffered_action_context_by_intent.has(intent_id):
		_v076_buffered_action_context_by_intent[intent_id] = _current_action_receipt_context().duplicate(true)
	_action_submission_pending = true
	_update_current_action_panel() # Disable resubmit; do not clear selection/target/cost.
	return true


func apply_receipt(receipt: Dictionary) -> void:
	if not _keyboard_withdraw_return.is_empty() and receipt.get("intent_id") == _keyboard_withdraw_return.intent_id \
			and receipt.get("intent_kind") == "queue.remove":
		match receipt.get("schema", ""):
			"V076BufferedApplicationInputV1":
				if receipt.get("buffered") == true and receipt.get("pending") == true and receipt.get("authority_committed") == false:
					_keyboard_withdraw_return.buffered = true
			"V076BufferedInputCancellationV1":
				if receipt.get("cancelled") == true:
					_keyboard_withdraw_return.clear()
			_:
				if receipt.get("accepted") == true:
					_keyboard_withdraw_return.accepted = true
					_keyboard_withdraw_return.buffered = false
				else:
					_keyboard_withdraw_return.clear()
	if _consume_v076_pending_transport_receipt(receipt):
		if receipt.get("schema") == "V076BufferedInputCancellationV1" and receipt.get("intent_kind") == "track.set_stance" and receipt.get("cancelled") == true and receipt.get("authority_committed") == false and not receipt.has("accepted"):
			_local_stance_intents.erase(str(receipt.get("intent_id", "")))
		return
	var buffered_id := str(receipt.get("intent_id", ""))
	var buffered_context := (_v076_buffered_action_context_by_intent.get(buffered_id, {}) as Dictionary).duplicate(true)
	_v076_buffered_action_context_by_intent.erase(buffered_id)
	var receipt_intent := str(receipt.get("intent_kind", ""))
	if receipt_intent == "card.queue":
		_remember_opening_play(receipt)
	elif receipt_intent == "queue.remove" and receipt.get("accepted") == true:
		_forget_opening_play(receipt)
	var prior_status := _action_status.text
	var protect_new_feedback: bool = receipt_intent == "maintenance.finish" and receipt.get("accepted") == true \
		and _opening_submission_open() and (_current_action_mode != "idle" or _action_submission_pending \
			or not _selected_card_id.is_empty() or _current_batch_has_local_order() \
			or not _is_stale_batch_status(prior_status))
	if receipt_intent == "ui.pacing.set" and bool(receipt.get("accepted", false)) \
			and is_instance_valid(_v075_flow) and _v075_flow.has_method("pacing_snapshot"):
		var receipt_pace := receipt.get("pacing", {}) as Dictionary
		var current_pace := _v075_flow.call("pacing_snapshot") as Dictionary
		if current_pace.get("schema") == "V076PlaytestPaceStateV1" \
				and receipt_pace.get("schema") == current_pace.get("schema") \
				and (
					receipt_pace.get("multiplier") != current_pace.get("multiplier")
					or receipt_pace.get("effective_multiplier") != current_pace.get("effective_multiplier")
					or receipt_pace.get("fast_forward_active") != current_pace.get("fast_forward_active")
				):
			# The terminal FIFO can deliver an older pace after a newer choice
			# has already updated the screen. Keep only its Coach bookkeeping.
			_apply_human_flow_receipt(receipt, {}, int(current_pace.get("effective_multiplier", 1)))
			return
	if receipt_intent == "new_game.start" and bool(receipt.get("accepted", false)):
		_clear_opening_feedback()
		_close_supply_inspection()
		_standard_supply_advance.clear()
		_prepare_card_table_surfaces_for_new_game()
	var defer_acceptance_refresh := receipt_intent in ["new_game.start", "submission.lock"]
	if defer_acceptance_refresh:
		# RuntimeOwner already committed this lock; defer only the diagnostic
		# acceptance walk so the click and resolution theater stay responsive.
		_v076_acceptance_refresh_suppressed = true
	var action_before := buffered_context if not buffered_context.is_empty() else _current_action_receipt_context()
	super.apply_receipt(receipt)
	# The inherited stance path already handled the local, correlated result.
	if receipt_intent != "track.set_stance" or receipt.get("schema") != "V075ApplicationReceiptV1":
		_action_status.text = PlayerActionFeedback.text_for_reason(
			str(receipt.get("reason_code", "")),
			bool(receipt.get("accepted", false)),
			receipt_intent
		)
	var standard_reason := str(receipt.get("reason_code", ""))
	if STANDARD_ECONOMIC_PLAYER_REASONS.has(standard_reason):
		_action_status.text = str(STANDARD_ECONOMIC_PLAYER_REASONS[standard_reason])
	if defer_acceptance_refresh:
		_v076_acceptance_refresh_suppressed = false
	if (
		str(receipt.get("intent_kind", "")) == "card.queue"
		and bool(receipt.get("accepted", false))
		and str((receipt.get("binding", {}) as Dictionary).get(
			"action_domain",
			""
		)) == "monster"
	):
		_region_popup.visible = false
		_monster_mode_popup_card_id = ""
		_clear_selected_card()
	if (
		str(receipt.get("intent_kind", "")) == "new_game.start"
		and bool(receipt.get("accepted", false))
	):
		if is_instance_valid(_planet_first_layout):
			if receipt.has("standard_resume_view"):
				_planet_first_layout.call("open_player_table")
				_planet_first_layout.call("set_candidate_enabled", bool(receipt.standard_resume_view.planet))
			elif OS.get_environment("V076_EXPANDED_PLAYFIELD_LAYOUT") != "0":
				_planet_first_layout.call("open_player_table")
		call_deferred("_sync_batch_lock_cta_and_stepper")
		_seen_cargo_transit_ids.clear()
		if is_instance_valid(_planet_board) and _planet_board.has_method("reset_combat_impacts"):
			_planet_board.call("reset_combat_impacts")
		_reset_combat_state()
		_pending_deck_acquisition_contexts = {}
		_pending_deck_discard_receipts = {}
		_deferred_deck_lifecycle_receipts = []
		_deck_lifecycle_receipt_fingerprints = {}
		_deck_lifecycle_motion_parent_by_id = {}
		_deck_lifecycle_serial_active_receipt_id = ""
		_deck_lifecycle_duplicate_count = 0
		_deck_lifecycle_collision_count = 0
		_deck_lifecycle_rejection_count = 0
		_deck_lifecycle_last_rejection_reason = "none"
		_deck_lifecycle_started_receipt_count = 0
		_deck_lifecycle_finished_receipt_count = 0
		_deck_lifecycle_director_queue_count = 0
		_deck_lifecycle_director_finish_count = 0
		_deck_acquisition_private_receipt_match_count = 0
		_deck_acquisition_private_receipt_missing_count = 0
		_deck_acquisition_pending_cancel_count = 0
		_deck_discard_receipt_flush_count = 0
		_reset_card_table_presentation_bridge()
		if is_instance_valid(_presentation_animation_director):
			_presentation_animation_director.call("clear_presentation_queue")
		if is_instance_valid(_deck_lifecycle_presentation):
			_deck_lifecycle_presentation.call("reset_for_new_game")
			_deck_lifecycle_presentation.call(
				"apply_private_projection",
				_v075_snapshot.duplicate(true)
			)
	if _is_combat_receipt(receipt):
		apply_combat_receipt(receipt)
	_apply_human_flow_receipt(receipt, action_before)
	if protect_new_feedback:
		_action_status.text = prior_status
	elif receipt_intent == "maintenance.finish" and receipt.get("accepted") == true:
		_refresh_opening_feedback()
	# Keep the maintenance receipt path non-blocking.  The inherited V073
	# surface already schedules its diagnostic acceptance refresh; repeating
	# that full map/layout audit synchronously here would delay the next-player
	# authority edge even though the receipt itself is already committed.
	if receipt_intent == "maintenance.finish" \
			and bool(receipt.get("accepted", false)):
		call_deferred("_update_acceptance_state")
	elif receipt_intent in ["new_game.start", "submission.lock"]:
		call_deferred("_update_acceptance_state")
	elif receipt_intent in ["ui.pacing.set", "ui.pacing.fast_forward_next_decision"]:
		# V073 classifies this as a lightweight presentation receipt; do not
		# reintroduce the heavy audit after the superclass returns.
		pass
	else:
		if _v076_handoff_fast_path_reentry:
			call_deferred("_update_acceptance_state")
		else:
			_update_acceptance_state()


func _on_public_card_transition_started(
	transition_id: String,
	evidence: Dictionary
) -> void:
	var source_id := transition_id.strip_edges()
	var entry := evidence.get("entry", {}) as Dictionary
	if source_id.is_empty() or entry.is_empty():
		_reject_card_table_presentation(
			"CARD_PLAY_PUBLIC",
			"public_card_transition_projection_missing"
		)
		return
	var source_fingerprint := PresentationReceiptIdentity.canonical_sha256(entry)
	var accepted_queue_lineage := (
		_card_table_public_play_lineage_by_token.get(source_id, {}) as Dictionary
	).duplicate(true)
	var receipt_id := _card_table_bridge_receipt_id(
		"CARD_PLAY_PUBLIC",
		source_id
	)
	var envelope := {
		"schema": "V076PublicCardPlayPresentationEnvelopeV1",
		"schema_version": 1,
		"accepted": true,
		"receipt_id": receipt_id,
		"source_public_projection_id": source_id,
		"source_public_projection_sha256": source_fingerprint,
		"cue_id": "CARD_PLAY_PUBLIC",
		"receipt_kind": "public_card_play_receipt",
		"source_lineage_class": (
			"ACCEPTED_CARD_QUEUE_RECEIPT"
			if not accepted_queue_lineage.is_empty()
			else CARD_TABLE_PUBLIC_PROJECTION_CONSUMER
		),
		"source_application_receipt_sha256": str(
			accepted_queue_lineage.get(
				"source_application_receipt_sha256",
				""
			)
		),
		"source_queue_action_sha256": str(accepted_queue_lineage.get(
			"source_queue_action_sha256",
			""
		)),
		"source_public_receipt_sha256": PresentationReceiptIdentity.canonical_sha256({
			"source_receipt": str(entry.get("source_receipt", "")),
		}),
	}
	var result := enqueue_card_table_presentation(
		envelope,
		{
			"current_player_authorized": true,
			"public_label": str(entry.get("label", "公开出牌")),
			"source_global_rect": evidence.get("source_rect", Rect2()),
			"target_global_rect": evidence.get("target_rect", Rect2()),
			"public_projection_sha256": source_fingerprint,
		},
		CARD_TABLE_PUBLIC_PROJECTION_CONSUMER
	)
	if not bool(result.get("accepted", false)):
		return
	_card_table_presentation_surface_receipt_by_token[
		_card_table_surface_token_key("CARD_PLAY_PUBLIC", source_id)
	] = receipt_id
	if not begin_card_table_presentation_surface(
		receipt_id,
		_card_table_public_surface_evidence(evidence),
		CARD_TABLE_PUBLIC_PROJECTION_CONSUMER
	):
		_card_table_presentation_surface_receipt_by_token.erase(
			_card_table_surface_token_key("CARD_PLAY_PUBLIC", source_id)
		)
		_abort_card_table_presentation(
			receipt_id,
			"public_card_transition_surface_start_rejected"
		)


func _on_public_card_transition_finished(
	transition_id: String,
	evidence: Dictionary
) -> void:
	var token_key := _card_table_surface_token_key(
		"CARD_PLAY_PUBLIC",
		transition_id
	)
	var receipt_id := str(
		_card_table_presentation_surface_receipt_by_token.get(token_key, "")
	)
	if receipt_id.is_empty():
		_card_table_presentation_finish_missing_count += 1
		_card_table_presentation_last_rejection_reason = (
			"public_card_transition_finish_binding_missing"
		)
		return
	if finish_card_table_presentation(
		receipt_id,
		_card_table_public_surface_evidence(evidence),
		CARD_TABLE_PUBLIC_PROJECTION_CONSUMER
	):
		_card_table_presentation_surface_receipt_by_token.erase(token_key)
		_card_table_public_play_lineage_by_token.erase(transition_id)


func apply_public_resolution_receipt(receipt: Dictionary) -> void:
	# ApplicationFlow already removed actor/card-private fields.  Consume the
	# public receipt immediately so the action feed does not wait for a later
	# projection refresh; the stable public identity suppresses that later copy.
	if not bool(receipt.get("accepted", false)):
		return
	var focus_queued := false
	if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("consume_public_resolution_receipt"):
		var focus_result := _central_public_action_arrangement.call(
			"consume_public_resolution_receipt",
			receipt.duplicate(true)
		) as Dictionary
		focus_queued = (
			bool(focus_result.get("accepted", false))
			and _central_public_action_arrangement.has_signal(
				"resolution_focus_ready"
			)
		)
	if not focus_queued:
		# Fail closed to the same immutable public receipt.  A rejected focus
		# envelope must not strand an already-authoritative local discard/draw
		# lifecycle behind a signal that can no longer fire.
		_flush_pending_deck_discard_receipt(receipt, Rect2())
		call_deferred(
			"_apply_resolution_presentation",
			receipt.duplicate(true),
			Rect2()
		)
	_append_local_public_feedback(_public_history_entry(receipt))
	_update_acceptance_state()


func _on_resolution_presentation_started(
	receipt: Dictionary,
	evidence: Dictionary
) -> void:
	var source_id := _public_resolution_presentation_identity(receipt)
	if source_id.is_empty():
		_reject_card_table_presentation(
			"CARD_RESOLUTION_FOCUS",
			"public_resolution_presentation_identity_missing"
		)
		return
	var public_fingerprint := PresentationReceiptIdentity.canonical_sha256(
		receipt
	)
	var receipt_id := _card_table_bridge_receipt_id(
		"CARD_RESOLUTION_FOCUS",
		source_id
	)
	var envelope := {
		"schema": "V076PublicCardResolutionPresentationEnvelopeV1",
		"schema_version": 1,
		"accepted": true,
		"receipt_id": receipt_id,
		"source_public_receipt_id": source_id,
		"source_public_receipt_sha256": public_fingerprint,
		"cue_id": "CARD_RESOLUTION_FOCUS",
		"receipt_kind": "public_resolution_receipt",
	}
	var result := enqueue_card_table_presentation(
		envelope,
		{
			"current_player_authorized": true,
			"public_label": str(receipt.get(
				"public_effect_label",
				receipt.get("outcome_id", "公开结算")
			)),
			"source_global_rect": evidence.get("source_rect", Rect2()),
			"target_global_rect": evidence.get("target_rect", Rect2()),
			"public_receipt_sha256": public_fingerprint,
		},
		CARD_TABLE_PUBLIC_PROJECTION_CONSUMER
	)
	if not bool(result.get("accepted", false)):
		return
	_card_table_presentation_surface_receipt_by_token[
		_card_table_surface_token_key("CARD_RESOLUTION_FOCUS", source_id)
	] = receipt_id
	if not begin_card_table_presentation_surface(
		receipt_id,
		_card_table_public_surface_evidence(evidence),
		CARD_TABLE_PUBLIC_PROJECTION_CONSUMER
	):
		_card_table_presentation_surface_receipt_by_token.erase(
			_card_table_surface_token_key("CARD_RESOLUTION_FOCUS", source_id)
		)
		_abort_card_table_presentation(
			receipt_id,
			"public_resolution_surface_start_rejected"
		)


func _on_resolution_presentation_finished(
	source_receipt_id: String,
	evidence: Dictionary
) -> void:
	var token_key := _card_table_surface_token_key(
		"CARD_RESOLUTION_FOCUS",
		source_receipt_id
	)
	var receipt_id := str(
		_card_table_presentation_surface_receipt_by_token.get(token_key, "")
	)
	if receipt_id.is_empty():
		_card_table_presentation_finish_missing_count += 1
		_card_table_presentation_last_rejection_reason = (
			"public_resolution_finish_binding_missing"
		)
		return
	if finish_card_table_presentation(
		receipt_id,
		_card_table_public_surface_evidence(evidence),
		CARD_TABLE_PUBLIC_PROJECTION_CONSUMER
	):
		_card_table_presentation_surface_receipt_by_token.erase(token_key)
		if bool(evidence.get("parallel_public_lanes", false)) and is_instance_valid(_central_public_action_arrangement):
			if typeof(evidence.get("parallel_session")) == TYPE_INT and typeof(evidence.get("parallel_lease")) == TYPE_INT:
				_central_public_action_arrangement.call("acknowledge_parallel_public_resolution",
					source_receipt_id, int(evidence["parallel_session"]), int(evidence["parallel_lease"]))


func _public_resolution_presentation_identity(receipt: Dictionary) -> String:
	return str(receipt.get(
		"presentation_receipt_id",
		receipt.get(
			"combat_receipt_id",
			receipt.get("receipt_id", receipt.get("anonymous_action_id", ""))
		)
	)).strip_edges()


func _card_table_bridge_receipt_id(cue_id: String, source_id: String) -> String:
	var prefix := cue_id.to_lower().replace("_", "-")
	var source_sha := PresentationReceiptIdentity.canonical_sha256({
		"cue_id": cue_id,
		"source_id": source_id,
	})
	return "%s:%s" % [prefix, source_sha.left(32)]


func _card_table_surface_token_key(cue_id: String, surface_token: String) -> String:
	return "%s|%s" % [cue_id, surface_token]


func _card_table_public_surface_evidence(evidence: Dictionary) -> Dictionary:
	var sanitized := {
		"schema": str(evidence.get(
			"schema",
			"V076PublicCardTableSurfaceEvidenceV1"
		)),
	}
	for field_name in [
		"receipt_id",
		"transition_id",
		"source_rect",
		"target_rect",
		"end_rect",
		"from_ai_seat",
		"terminal_status",
		"presentation_only",
		"gameplay_mutation_count",
		"rng_draw_delta",
		"authority_sequence_delta",
	]:
		if evidence.has(field_name):
			sanitized[field_name] = evidence.get(field_name)
	return sanitized


func _on_previous_resolution_folded(batch_id: String) -> void:
	var map_view := _combat_map_view()
	if is_instance_valid(map_view) and map_view.has_method("release_public_resolution_camera"):
		map_view.call("release_public_resolution_camera", batch_id)


func _on_resolution_focus_ready(
	receipt: Dictionary,
	focus_global_rect: Rect2
) -> void:
	_flush_pending_deck_discard_receipt(receipt, focus_global_rect)
	_apply_resolution_presentation(receipt, focus_global_rect)


func _apply_resolution_presentation(
	receipt: Dictionary,
	focus_global_rect := Rect2()
) -> void:
	"""Link one public receipt to the existing map presentation layers.

	This is deliberately presentation-only: the RuntimeOwner has already
	committed the receipt and the map still consumes its authoritative facility
	projection.  The beam/pulse is transient and cannot create a facility.
	"""
	var map_view := _combat_map_view()
	if not is_instance_valid(map_view):
		return
	var region_id := str(receipt.get("target_region_id", receipt.get("region_id", "")))
	if region_id.is_empty():
		return
	var target_anchor := (
		map_view.call("region_global_screen_anchor", region_id) as Dictionary
		if map_view.has_method("region_global_screen_anchor")
		else {}
	)
	var region_index := int(target_anchor.get("region_index", -1))
	if region_index < 0:
		return
	var receipt_id := str(receipt.get(
		"presentation_receipt_id",
		receipt.get(
			"combat_receipt_id",
			receipt.get("receipt_id", receipt.get("anonymous_action_id", ""))
		)
	)).strip_edges()
	if receipt_id.is_empty():
		receipt_id = "resolution:%s:%d" % [region_id, _resolution_visual_sequence]
	if _resolution_visual_receipt_ids.has(receipt_id):
		return
	_resolution_visual_receipt_ids[receipt_id] = true
	_resolution_visual_sequence += 1
	var keep_user_view := false
	if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("parallel_public_resolution_is_compact"):
		keep_user_view = bool(_central_public_action_arrangement.call("parallel_public_resolution_is_compact", receipt_id))
	if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("serial_resolution_yields_camera"):
		keep_user_view = keep_user_view or bool(_central_public_action_arrangement.call("serial_resolution_yields_camera", receipt_id))
	if not keep_user_view and map_view.has_method("focus_public_resolution_district"):
		map_view.call("focus_public_resolution_district", region_index, receipt_id)
	elif not keep_user_view and map_view.has_method("focus_district"):
		map_view.call("focus_district", region_index, true)
	var fizzle := str(receipt.get("reason_code", "")).to_lower().contains("fizzle") \
		or str(receipt.get("outcome_id", "")).to_lower().contains("fizzle")
	var accent := Color("#fb7185") if fizzle else Color("#7ee7c6")
	var effect_id := "resolution_effect:%s" % receipt_id
	_ensure_resolution_screen_effect_layer()
	if not is_instance_valid(_resolution_screen_effect_layer):
		return
	if not focus_global_rect.has_area() and is_instance_valid(
		_central_public_action_arrangement
	) and _central_public_action_arrangement.has_method(
		"resolution_focus_global_rect"
	):
		focus_global_rect = _central_public_action_arrangement.call(
			"resolution_focus_global_rect"
		) as Rect2
	var beam := PlanetMapEventEffectScene.instantiate() as Control
	var pulse := PlanetMapEventEffectScene.instantiate() as Control
	if beam == null or pulse == null:
		if beam != null:
			beam.queue_free()
		if pulse != null:
			pulse.queue_free()
		return
	beam.name = "ResolutionCardToTargetBeam_%03d" % _resolution_visual_sequence
	pulse.name = "ResolutionTargetPulse_%03d" % _resolution_visual_sequence
	beam.z_index = 1
	pulse.z_index = 2
	_resolution_screen_effect_layer.add_child(beam)
	_resolution_screen_effect_layer.add_child(pulse)
	_apply_screen_effect_motion_policy(beam)
	_apply_screen_effect_motion_policy(pulse)
	var from_local := _resolution_effect_local_position(
		focus_global_rect.get_center()
	)
	var target_global := target_anchor.get("global_position", focus_global_rect.get_center()) as Vector2
	var target_local := _resolution_effect_local_position(target_global)
	beam.call("configure", {
		"kind": "beam",
		"from_position": from_local,
		"to_position": target_local,
		"screen_position": target_local,
		"label": "",
		"life": 2.4,
		"duration": 2.4,
		"radius_px": 32.0,
		"motion_family": "resolution_card_to_target",
		"effect_layer": "resolution_theater_screen_space",
		"accent": accent.to_html(false),
		"effect_index": _resolution_visual_sequence * 2,
	})
	pulse.call("configure", {
		"kind": "impact",
		"from_position": target_local,
		"to_position": target_local,
		"screen_position": target_local,
		"label": tr("未生效", &"public_action_feed") if fizzle else _facility_public_target_name(region_id),
		"life": 2.0,
		"duration": 2.0,
		"radius_px": 38.0,
		"motion_family": "resolution_target_pulse",
		"effect_layer": "resolution_theater_screen_space",
		"accent": accent.to_html(false),
		"effect_index": _resolution_visual_sequence * 2 + 1,
	})
	_resolution_screen_links[effect_id] = {
		"effect_id": effect_id,
		"receipt_id": receipt_id,
		"receipt": receipt.duplicate(true),
		"region_id": region_id,
		"focus_global_rect": focus_global_rect,
		"beam": beam,
		"pulse": pulse,
		"started_msec": Time.get_ticks_msec(),
		"facility_requested": false,
		"fizzle": fizzle,
		"facility_director_receipt_id": "",
		"facility_expiry_fallback_allowed": false,
	}
	if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("parallel_public_resolution_enabled") and bool(_central_public_action_arrangement.call("parallel_public_resolution_enabled")):
		_resolution_screen_links[effect_id]["camera_scope"] = "region" if keep_user_view else "global"
	_resolution_link_started_count += 1
	_update_resolution_screen_links()
	get_tree().create_timer(2.55).timeout.connect(
		Callable(self, "_expire_resolution_presentation").bind(effect_id)
	)


func _apply_screen_effect_motion_policy(effect: Control) -> void:
	if effect == null or not effect.has_method("set_presentation_motion_policy"):
		return
	effect.call(
		"set_presentation_motion_policy",
		bool(_presentation_settings_snapshot.get("reduced_motion", false)),
		bool(_presentation_settings_snapshot.get("screen_shake", true)),
		false
	)


func _expire_resolution_presentation(effect_id: String) -> void:
	var link := _resolution_screen_links.get(effect_id, {}) as Dictionary
	var facility_receipt_id := str(link.get(
		"facility_director_receipt_id",
		""
	))
	if (
		not facility_receipt_id.is_empty()
		and _facility_animation_active_receipts.has(facility_receipt_id)
		and bool(link.get("facility_expiry_fallback_allowed", false))
	):
		# Legacy Map views have no completion signal.  Expiry occurs after the
		# existing marker animation window and is kept only as a compatibility
		# finish path; Phase 6 production must use the explicit Map signal.
		_facility_animation_expiry_fallback_finish_count += 1
		_finish_facility_animation_receipt(facility_receipt_id, {
			"schema": "V076FacilityPresentationExpiryFallbackV1",
			"effect_id": effect_id,
			"completion_source": "resolution_presentation_expiry_fallback",
		})
	for key in ["beam", "pulse"]:
		var node := link.get(key, null) as Control
		if is_instance_valid(node):
			node.queue_free()
	_resolution_screen_links.erase(effect_id)
	if _resolution_screen_links.is_empty() and is_instance_valid(_resolution_target_overlap_cue):
		_resolution_target_overlap_cue.hide()


func _ensure_resolution_screen_effect_layer() -> void:
	if is_instance_valid(_resolution_screen_effect_layer):
		return
	var stage := get_node_or_null(
		"RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport"
	) as Control
	if stage == null:
		return
	_resolution_screen_effect_layer = Control.new()
	_resolution_screen_effect_layer.name = "ResolutionCardToMapEffectLayer"
	_resolution_screen_effect_layer.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	_resolution_screen_effect_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resolution_screen_effect_layer.z_index = 34
	stage.add_child(_resolution_screen_effect_layer)


func _resolution_effect_local_position(global_position: Vector2) -> Vector2:
	if not is_instance_valid(_resolution_screen_effect_layer):
		return Vector2.ZERO
	return (
		_resolution_screen_effect_layer.get_global_transform_with_canvas()
		.affine_inverse() * global_position
	)


func _update_resolution_screen_links() -> void:
	if _resolution_screen_links.is_empty():
		if is_instance_valid(_resolution_target_overlap_cue):
			_resolution_target_overlap_cue.hide()
		return
	var map_view := _combat_map_view()
	if not is_instance_valid(map_view):
		if is_instance_valid(_resolution_target_overlap_cue):
			_resolution_target_overlap_cue.hide()
		return
	var overlap: Dictionary = {}
	if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("submission_overlap_target_cue_geometry"):
		overlap = _central_public_action_arrangement.call("submission_overlap_target_cue_geometry") as Dictionary
	var occluder := overlap.get("occluder", Rect2()) as Rect2
	var cue_region := ""
	var cue_y := 0.0
	for effect_id_variant in _resolution_screen_links.keys().duplicate():
		var effect_id := str(effect_id_variant)
		var link := _resolution_screen_links.get(effect_id, {}) as Dictionary
		var beam := link.get("beam", null) as Control
		var pulse := link.get("pulse", null) as Control
		if not is_instance_valid(beam) or not is_instance_valid(pulse):
			_resolution_screen_links.erase(effect_id)
			continue
		var focus_rect := link.get("focus_global_rect", Rect2()) as Rect2
		var receipt_id := str(link.get("receipt_id", ""))
		if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("parallel_public_resolution_enabled") and bool(_central_public_action_arrangement.call("parallel_public_resolution_enabled")):
			var parallel_focus := _central_public_action_arrangement.call("resolution_focus_global_rect_for_receipt", receipt_id) as Rect2
			if parallel_focus.has_area():
				focus_rect = parallel_focus
		else:
			if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method(
				"resolution_focus_global_rect"
			):
				# This link needs one live receipt identity, not a recursive diagnostic
				# snapshot or hidden legacy card slots on every animation frame.
				var arrangement_state: Dictionary = {}
				if _central_public_action_arrangement.has_method("presentation_drain_snapshot"):
					arrangement_state = _central_public_action_arrangement.call(
						"presentation_drain_snapshot"
					) as Dictionary
				else:
					arrangement_state = _central_public_action_arrangement.call(
						"arrangement_debug_snapshot"
					) as Dictionary
				if str(arrangement_state.get("resolution_current_receipt_id", "")) == receipt_id:
					var live_focus := _central_public_action_arrangement.call(
						"resolution_focus_global_rect"
					) as Rect2
					if live_focus.has_area():
						focus_rect = live_focus
		var anchor := (
			map_view.call(
				"region_global_screen_anchor",
				str(link.get("region_id", ""))
			) as Dictionary
			if map_view.has_method("region_global_screen_anchor")
			else {}
		)
		if anchor.is_empty():
			continue
		var from_local := _resolution_effect_local_position(
			focus_rect.get_center()
		)
		var target_global := anchor.get("global_position", focus_rect.get_center()) as Vector2
		var target_local := _resolution_effect_local_position(target_global)
		var target_visible := bool(anchor.get("visible", true))
		beam.call("update_projection", {
			"from_position": from_local,
			"to_position": target_local,
			"screen_position": target_local,
			"visible": target_visible,
		})
		pulse.call("update_projection", {
			"from_position": target_local,
			"to_position": target_local,
			"screen_position": target_local,
			"visible": target_visible,
		})
		# The existing link dictionary is in admission order. One cue preserves
		# the earliest still-live target without stacking labels over the map.
		if cue_region.is_empty() and pulse.is_visible_in_tree() and occluder.has_point(target_global):
			cue_region = str(link.get("region_id", ""))
			cue_y = target_global.y
		var beam_debug := beam.call("debug_snapshot") as Dictionary
		var endpoint_error := (
			beam_debug.get("to_position", Vector2.ZERO) as Vector2
		).distance_to(target_local)
		_resolution_link_endpoint_sample_count += 1
		_resolution_link_max_endpoint_error_px = maxf(
			_resolution_link_max_endpoint_error_px,
			endpoint_error
		)
		if endpoint_error <= 1.0:
			_resolution_link_endpoint_parity_count += 1
		var elapsed_msec := Time.get_ticks_msec() - int(
			link.get("started_msec", Time.get_ticks_msec())
		)
		if not bool(link.get("facility_requested", false)) and elapsed_msec >= 520:
			link["facility_requested"] = true
			if bool(link.get("fizzle", false)):
				_resolution_fizzle_success_model_request_count += 0
			elif map_view.has_method("request_facility_commit_presentation"):
				var receipt := link.get("receipt", {}) as Dictionary
				var facility_id := str(receipt.get("facility_id", ""))
				var slot_id := str(receipt.get(
					"facility_slot_id",
					receipt.get("target_slot_id", receipt.get("slot_id", ""))
				))
				var facility_type := str(receipt.get("facility_type", ""))
				var facility_mode := str(receipt.get(
					"facility_action_mode",
					""
				))
				var facility_receipt_id := receipt_id
				var target_region_id := str(link.get(
					"region_id",
					receipt.get("target_region_id", "")
				))
				_bind_facility_presentation_finished_source()
				var facility_request_result: Dictionary = {}
				var used_extended_request := false
				if _method_argument_count(
					map_view,
					"request_facility_commit_presentation"
				) >= 6:
					facility_request_result = map_view.call(
						"request_facility_commit_presentation",
						facility_id,
						slot_id,
						facility_type,
						facility_mode,
						facility_receipt_id,
						target_region_id
					) as Dictionary
					used_extended_request = true
					_facility_animation_map_extended_request_count += 1
				else:
					facility_request_result = map_view.call(
						"request_facility_commit_presentation",
						facility_id,
						slot_id,
						facility_type
					) as Dictionary
					_facility_animation_map_legacy_fallback_count += 1
				_resolution_facility_animation_request_count += 1
				if bool(facility_request_result.get("accepted", false)):
					# Queue the single Director only after the presentation target
					# accepted this receipt.  This prevents a rejected Map request
					# from being reported as a completed facility animation.
					_enqueue_facility_director_receipt(receipt, focus_rect)
					if _facility_animation_active_receipts.has(
						facility_receipt_id
					):
						if link.has("camera_scope"):
							_facility_animation_active_receipts[facility_receipt_id]["camera_scope"] = link["camera_scope"]
						link["facility_director_receipt_id"] = (
							facility_receipt_id
						)
						link["facility_expiry_fallback_allowed"] = (
							not used_extended_request
						)
				else:
					_facility_animation_map_rejection_count += 1
					_facility_animation_last_rejection_reason = str(
						facility_request_result.get(
							"reason_code",
							"facility_animation_map_request_rejected"
						)
					)
		link["focus_global_rect"] = focus_rect
		link["target_global_position"] = anchor.get("global_position", Vector2.ZERO)
		link["target_visible"] = target_visible
		link["endpoint_error_px"] = endpoint_error
		_resolution_screen_links[effect_id] = link
	_update_resolution_target_overlap_cue(cue_region, cue_y, overlap.get("bounds", Rect2()) as Rect2)


func _update_resolution_target_overlap_cue(region_id: String, target_y: float, bounds: Rect2) -> void:
	if region_id.is_empty() or not bounds.has_area():
		if is_instance_valid(_resolution_target_overlap_cue):
			_resolution_target_overlap_cue.hide()
		return
	if not is_instance_valid(_resolution_target_overlap_cue):
		var cue := Label.new()
		cue.name = "ResolutionTargetOverlapCue"
		cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cue.z_index = 5
		cue.add_theme_font_size_override("font_size", 13)
		cue.add_theme_color_override("font_color", Color("#f3cd68"))
		var background := StyleBoxFlat.new()
		background.bg_color = Color("#111c2b")
		background.border_color = Color("#b39248")
		background.set_border_width_all(1)
		background.set_corner_radius_all(5)
		background.set_content_margin(SIDE_LEFT, 6.0)
		background.set_content_margin(SIDE_RIGHT, 6.0)
		background.set_content_margin(SIDE_TOP, 2.0)
		background.set_content_margin(SIDE_BOTTOM, 2.0)
		cue.add_theme_stylebox_override("normal", background)
		cue.hide()
		_resolution_screen_effect_layer.add_child(cue)
		_resolution_target_overlap_cue = cue
	var text := tr("‹ 上批 · %s") % _region_label(region_id)
	if _resolution_target_overlap_cue.text != text:
		_resolution_target_overlap_cue.text = text
	var cue_size := _resolution_target_overlap_cue.get_combined_minimum_size()
	if cue_size.x > bounds.size.x or cue_size.y > bounds.size.y:
		_resolution_target_overlap_cue.hide()
		return
	var top := clampf(target_y - cue_size.y * 0.5, bounds.position.y, bounds.end.y - cue_size.y)
	_resolution_target_overlap_cue.position = _resolution_effect_local_position(Vector2(bounds.position.x, top))
	_resolution_target_overlap_cue.size = cue_size
	_resolution_target_overlap_cue.show()


func _resolution_screen_link_debug_snapshot() -> Dictionary:
	var active_node_count := 0
	var target_occluded_count := 0
	var source_focus_rect_count := 0
	var live_links: Array[Dictionary] = []
	var sidecar_rect := Rect2()
	if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method(
		"resolution_sidecar_global_rect"
	):
		sidecar_rect = _central_public_action_arrangement.call(
			"resolution_sidecar_global_rect"
		) as Rect2
	for effect_id_variant in _resolution_screen_links.keys():
		var effect_id := str(effect_id_variant)
		var link := _resolution_screen_links.get(effect_id, {}) as Dictionary
		var beam := link.get("beam", null) as Control
		var pulse := link.get("pulse", null) as Control
		active_node_count += int(is_instance_valid(beam)) + int(is_instance_valid(pulse))
		var focus_rect := link.get("focus_global_rect", Rect2()) as Rect2
		if focus_rect.has_area():
			source_focus_rect_count += 1
		var target_global := link.get("target_global_position", Vector2.ZERO) as Vector2
		if sidecar_rect.has_area() and sidecar_rect.has_point(target_global):
			target_occluded_count += 1
		live_links.append({
			"effect_id": effect_id,
			"receipt_id": str(link.get("receipt_id", "")),
			"region_id": str(link.get("region_id", "")),
			"focus_global_rect": focus_rect,
			"target_global_position": target_global,
			"target_visible": bool(link.get("target_visible", false)),
			"endpoint_error_px": float(link.get("endpoint_error_px", -1.0)),
			"facility_requested": bool(link.get("facility_requested", false)),
			"fizzle": bool(link.get("fizzle", false)),
		})
	return {
		"active_link_count": _resolution_screen_links.size(),
		"active_effect_node_count": active_node_count,
		"link_started_count": _resolution_link_started_count,
		"source_focus_rect_count": source_focus_rect_count,
		"endpoint_sample_count": _resolution_link_endpoint_sample_count,
		"endpoint_parity_count": _resolution_link_endpoint_parity_count,
		"endpoint_max_error_px": _resolution_link_max_endpoint_error_px,
		"endpoint_authority_parity": (
			_resolution_link_endpoint_sample_count > 0
			and _resolution_link_endpoint_parity_count
				== _resolution_link_endpoint_sample_count
		),
		"target_region_occlusion_count": target_occluded_count,
		"facility_animation_request_count": _resolution_facility_animation_request_count,
		"fizzle_success_model_request_count": _resolution_fizzle_success_model_request_count,
		"screen_space_contract": "sidecar_focus_global_rect_to_live_region_global_anchor",
		"gameplay_mutation_count": 0,
		"live_links": live_links,
	}


func _enqueue_facility_director_receipt(
	receipt: Dictionary,
	settled_source_rect: Rect2 = Rect2()
) -> void:
	if (
		str(receipt.get("action_domain", "")) != "facility"
		or str(receipt.get("outcome_id", "")) != "facility_action_resolved"
	):
		return
	if _is_combat_terminal():
		_facility_animation_director_rejection_count += 1
		_facility_animation_last_rejection_reason = (
			"facility_animation_terminal_quiescent"
		)
		return
	var mode := str(receipt.get("facility_action_mode", "")).to_upper()
	var binding := FACILITY_ANIMATION_CUE_BY_MODE.get(mode, {}) as Dictionary
	var receipt_id := str(receipt.get(
		"presentation_receipt_id",
		receipt.get(
			"combat_receipt_id",
			receipt.get("receipt_id", "")
		)
	)).strip_edges()
	var region_id := str(receipt.get(
		"target_region_id",
		receipt.get("region_id", "")
	)).strip_edges()
	if binding.is_empty() or receipt_id.is_empty() or region_id.is_empty():
		_facility_animation_director_rejection_count += 1
		_facility_animation_last_rejection_reason = (
			"facility_animation_public_binding_missing"
		)
		return
	var source_rect := settled_source_rect
	if not source_rect.has_area():
		source_rect = _facility_animation_source_global_rect()
	var target_anchor := _combat_animation_region_anchor(region_id)
	var target_position := target_anchor.get(
		"global_position",
		Vector2.ZERO
	) as Vector2
	var target_rect := Rect2(
		target_position - Vector2(20.0, 20.0),
		Vector2(40.0, 40.0)
	) if not target_anchor.is_empty() else Rect2()
	if source_rect.has_area() and target_rect.has_area():
		_facility_animation_anchor_projection_count += 1
	else:
		_facility_animation_anchor_missing_count += 1
	var envelope := {
		"schema": "V076PublicFacilityAnimationEnvelopeV1",
		"accepted": true,
		"receipt_id": receipt_id,
		"source_public_receipt_id": receipt_id,
		"cue_id": str(binding.get("cue_id", "")),
		"receipt_kind": str(binding.get("receipt_kind", "")),
		"action_domain": "facility",
		"outcome_id": "facility_action_resolved",
		"facility_action_mode": mode,
		"facility_type": str(receipt.get("facility_type", "")),
		"target_region_id": region_id,
		"target_slot_id": str(receipt.get(
			"target_slot_id",
			receipt.get("facility_slot_id", receipt.get("slot_id", ""))
		)),
		"public_effect_label": str(receipt.get(
			"public_effect_label",
			"设施效果已展示"
		)),
	}
	# Deliberately omit `receipt_fingerprint`: the unified Director owns the
	# canonical presentation fingerprint.  The V2/gameplay fingerprint on the
	# public authority receipt is not valid for this independent envelope.
	var projection := {
		"current_player_authorized": true,
		"public_label": str(envelope.get("public_effect_label", "")),
		"facility_action_mode": mode,
		"facility_type": str(envelope.get("facility_type", "")),
		"target_region_id": region_id,
		"target_slot_id": str(envelope.get("target_slot_id", "")),
		"source_global_rect": source_rect,
		"target_global_rect": target_rect,
		"source_anchor": {
			"global_position": source_rect.get_center(),
			"global_rect": source_rect,
		},
		"target_anchor": target_anchor.duplicate(true),
	}
	if (
		not is_instance_valid(_presentation_animation_director)
		or not _presentation_animation_director.has_method("enqueue_receipt")
	):
		_facility_animation_director_rejection_count += 1
		_facility_animation_last_rejection_reason = (
			"facility_animation_director_missing"
		)
		return
	var queued := _presentation_animation_director.call(
		"enqueue_receipt",
		envelope.duplicate(true),
		projection
	) as Dictionary
	if queued.is_empty():
		_facility_animation_director_rejection_count += 1
		_facility_animation_last_rejection_reason = (
			_combat_animation_director_rejection_reason()
		)
		return
	_facility_animation_last_envelope = envelope.duplicate(true)
	_facility_animation_envelope_count += 1
	_facility_animation_director_queue_count += 1
	_facility_animation_active_receipts[receipt_id] = {
		"envelope": envelope.duplicate(true),
		"projection": projection.duplicate(true),
		"queued_cue": queued.duplicate(true),
	}
	_facility_animation_last_rejection_reason = "none"


func _facility_animation_source_global_rect() -> Rect2:
	if is_instance_valid(_central_public_action_arrangement):
		for method_name in [
			"resolution_focus_global_rect",
			"resolution_sidecar_global_rect",
		]:
			if not _central_public_action_arrangement.has_method(method_name):
				continue
			var rect := _central_public_action_arrangement.call(method_name) as Rect2
			if rect.has_area():
				return rect
		return _central_public_action_arrangement.get_global_rect()
	return Rect2()


func _bind_facility_presentation_finished_source() -> void:
	var map_view := _combat_map_view()
	if (
		not is_instance_valid(map_view)
		or not map_view.has_signal("facility_presentation_finished")
	):
		return
	var callback := Callable(self, "_on_facility_presentation_finished")
	if not map_view.is_connected("facility_presentation_finished", callback):
		map_view.connect("facility_presentation_finished", callback)


func _on_facility_presentation_finished(
	receipt_id: String,
	evidence: Dictionary
) -> void:
	_facility_animation_map_finish_signal_count += 1
	_finish_facility_animation_receipt(receipt_id, evidence)


func _finish_facility_animation_receipt(
	receipt_id: String,
	evidence: Dictionary
) -> void:
	if (
		receipt_id.is_empty()
		or not _facility_animation_active_receipts.has(receipt_id)
	):
		_facility_animation_director_finish_missing_count += 1
		return
	_facility_animation_active_receipts.erase(receipt_id)
	if (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method("finish_receipt")
		and bool(_presentation_animation_director.call(
			"finish_receipt",
			receipt_id
		))
	):
		_facility_animation_director_finish_count += 1
		return
	_facility_animation_director_finish_missing_count += 1
	_facility_animation_last_rejection_reason = (
		"facility_animation_director_finish_missing"
	)


func _method_argument_count(target: Object, method_name: String) -> int:
	if target == null:
		return -1
	for method_variant in target.get_method_list():
		var method := method_variant as Dictionary
		if str(method.get("name", "")) != method_name:
			continue
		var arguments_variant: Variant = method.get("args", [])
		return (
			(arguments_variant as Array).size()
			if arguments_variant is Array
			else -1
		)
	return -1


func apply_owner_private_receipt(receipt: Dictionary) -> void:
	if _consume_v076_pending_transport_receipt(receipt):
		return
	if str(receipt.get("receipt_scope", "")) != "owner_private":
		return
	var buffered_id := str(receipt.get("intent_id", ""))
	var receipt_schema := str(receipt.get("schema", ""))
	var receipt_owner := str(receipt.get("owner_player_id", ""))
	var exact_military_dto := (
		receipt_schema == "V076OwnerPrivateMilitaryApplicationReceiptV1"
		and receipt_owner == _viewer_player_id
	)
	# Military private DTOs retain the initial request id as receipt_id.
	if buffered_id.is_empty() and exact_military_dto:
		buffered_id = str(receipt.get("receipt_id", ""))
	var receipt_kind := str(receipt.get("intent_kind", ""))
	var skill := receipt_kind == _private_skill_intent_kind()
	if skill != (receipt_schema == "V075OwnerPrivateApplicationReceiptV1"):
		return
	var private_completed := _private_pending \
		and not buffered_id.is_empty() \
		and skill \
		and buffered_id == _private_pending_id
	if skill and (receipt_owner.is_empty() or receipt_owner != _viewer_player_id):
		if not (private_completed and receipt_owner.is_empty() and receipt.get("accepted") == false):
			return
	var military_completed := (
		not _military_pending_id.is_empty() and not buffered_id.is_empty()
		and exact_military_dto and buffered_id == _military_pending_id
		and (receipt_kind.is_empty() or receipt_kind == _military_intent_kind())
	)
	var protected_lease := (
		buffered_id == _private_pending_id or buffered_id == _military_pending_id
	)
	if not protected_lease or private_completed or military_completed:
		_v076_buffered_action_context_by_intent.erase(buffered_id)
	super.apply_receipt(receipt)
	_action_status.text = PlayerActionFeedback.text_for_reason(
		str(receipt.get("reason_code", "")),
		bool(receipt.get("accepted", false)),
		receipt_kind
	)
	_append_owner_private_feedback(receipt)
	if private_completed:
		_action_status.text = _skill_feedback_for_pending_monster(_action_status.text)
		_set_private_pending(false)
		_combat_status.text = _action_status.text
		_refresh_action_submission_pending()
		_update_current_action_panel()
	elif skill and _private_pending:
		_action_status.text = tr("当前技能请求处理中｜另一技能结果：%s") % tr(_action_status.text)
	if military_completed:
		_military_pending_id = ""
		_refresh_action_submission_pending()
		if _current_action_mode == "military":
			_record_action_feedback_latency(_current_action_receipt_context())
			_pending_confirm_binding = {}
			_current_action_mode = "idle"
			_current_action_source_surface = ""
			if not _selected_card_id.is_empty():
				_clear_selected_card()
		_update_current_action_panel()
	_update_acceptance_state()


func apply_deck_lifecycle_receipt(receipt: Dictionary) -> void:
	if (
		str(receipt.get("receipt_scope", "")) != "owner_private"
		or not bool(receipt.get("accepted", false))
		or not is_instance_valid(_deck_lifecycle_presentation)
	):
		_deck_lifecycle_rejection_count += 1
		return
	var copy := receipt.duplicate(true)
	var event_kind := str(copy.get("event_kind", ""))
	if event_kind in ["DECK_SHUFFLE", "CARD_DRAW", "CARD_DISCARD"] \
			and not copy.has("current_player_authorized"):
		copy["current_player_authorized"] = true
	if str(copy.get("owner_player_id", "")) != _viewer_player_id:
		_deck_lifecycle_rejection_count += 1
		_deck_lifecycle_last_rejection_reason = "owner_mismatch:%s!=%s" % [str(copy.get("owner_player_id", "")), _viewer_player_id]
		return
	if not bool(copy.get("current_player_authorized", true)):
		_deck_lifecycle_rejection_count += 1
		_deck_lifecycle_last_rejection_reason = "current_player_unauthorized"
		return
	if event_kind == "CARD_ACQUIRE":
		var source_track_id := str(copy.get("source_track_instance_id", ""))
		var receipt_id := str(copy.get("receipt_id", "")).strip_edges()
		var fingerprint := str(copy.get("receipt_fingerprint", "")).strip_edges()
		if source_track_id.is_empty() or receipt_id.is_empty() \
				or not PresentationReceiptIdentity.valid_sha256(fingerprint):
			_deck_lifecycle_rejection_count += 1
			_deck_lifecycle_last_rejection_reason = "acquisition_identity_invalid"
			return
		var fingerprint_source := copy.duplicate(true)
		fingerprint_source.erase("receipt_fingerprint")
		if PresentationReceiptIdentity.canonical_sha256(fingerprint_source) != fingerprint:
			_deck_lifecycle_rejection_count += 1
			_deck_lifecycle_last_rejection_reason = "acquisition_fingerprint_mismatch"
			return
		if _deck_lifecycle_receipt_fingerprints.has(receipt_id):
			if str(_deck_lifecycle_receipt_fingerprints.get(receipt_id, "")) == fingerprint:
				_deck_lifecycle_duplicate_count += 1
				return
			_deck_lifecycle_collision_count += 1
			return
		_deck_lifecycle_receipt_fingerprints[receipt_id] = fingerprint
		var acquisition_context := (
			_pending_deck_acquisition_contexts.get(source_track_id, {}) as Dictionary
		)
		# The owner-private lifecycle receipt may arrive before the generic
		# track.acquire application edge.  Preserve it until that edge supplies
		# the captured source Rect; do not reject a valid private-first receipt.
		if acquisition_context.is_empty():
			_pending_deck_acquisition_contexts[source_track_id] = {
				"private_receipt": copy,
				"application_received": false,
			}
			return
		acquisition_context["private_receipt"] = copy
		_pending_deck_acquisition_contexts[source_track_id] = acquisition_context
		# If the application edge already arrived, consume immediately with the
		# previously captured source rect; otherwise the generic edge will match it.
		if _pending_deck_acquisition_contexts[source_track_id].get("application_received", false):
			_consume_pending_deck_acquisition(source_track_id)
		return
	if event_kind == "CARD_DISCARD":
		_remember_opening_discard(receipt)
		var public_receipt_id := str(copy.get(
			"source_public_receipt_id",
			""
		))
		if public_receipt_id.is_empty():
			_deck_lifecycle_rejection_count += 1
			_deck_lifecycle_last_rejection_reason = "discard_public_identity_missing"
			return
		else:
			if _pending_deck_discard_receipts.has(public_receipt_id):
				_deck_lifecycle_collision_count += 1
				_deck_lifecycle_last_rejection_reason = "discard_identity_collision"
				return
			_pending_deck_discard_receipts[public_receipt_id] = copy
			# Runtime publishes the sanitized public receipt immediately before this
			# owner-private lifecycle receipt.  Consume against that stable public
			# identity on the next presentation edge; a sidecar focus callback may
			# replace the source Rect first, but draw/shuffle must never be stranded
			# behind an optional visual callback.
			call_deferred(
				"_flush_pending_deck_discard_after_focus_timeout",
				public_receipt_id
			)
		return
	copy["hand_target_global_rect"] = (
		_hand_rail.get_global_rect()
		if is_instance_valid(_hand_rail)
		else Rect2()
	)
	if not _pending_deck_discard_receipts.is_empty():
		_deferred_deck_lifecycle_receipts.append(copy)
		return
	_consume_deck_lifecycle_serial(copy)


func _consume_pending_deck_acquisition(source_track_id: String) -> void:
	if not _pending_deck_acquisition_contexts.has(source_track_id):
		_deck_acquisition_private_receipt_missing_count += 1
		return
	var context := _pending_deck_acquisition_contexts.get(source_track_id, {}) as Dictionary
	var private_receipt := context.get("private_receipt", {}) as Dictionary
	if private_receipt.is_empty():
		return
	var card_projection := private_receipt.get("card_projection", {}) as Dictionary
	# Receipt identity/provenance stays untouched; only the flying face gets
	# candidate display text from this already-authorized local projection.
	var acquisition_display := card_projection.duplicate(true)
	var commodity_player_text := CandidateCommodityPlayerText.for_authorized_card(card_projection, _commodity_candidate_enabled())
	if not commodity_player_text.is_empty():
		acquisition_display["short_effect"] = commodity_player_text["short_effect"]
		acquisition_display["effect"] = commodity_player_text["full_effect"]
	var source_rect := context.get("source_global_rect", Rect2()) as Rect2
	var target_rect := context.get("external_target_global_rect", Rect2()) as Rect2
	if (
		not target_rect.has_area()
		and str(private_receipt.get("target_zone", "")) == "commodity_inventory"
		and is_instance_valid(_commodity_hand_preview_panel)
	):
		target_rect = _commodity_hand_preview_panel.get_global_rect()
	if not target_rect.has_area():
		target_rect = _deck_lifecycle_presentation.call(
			"target_global_rect",
			str(private_receipt.get("target_zone", ""))
		) as Rect2
	private_receipt["source_global_rect"] = source_rect
	private_receipt["target_global_rect"] = target_rect
	var result := _deck_lifecycle_presentation.call(
		"consume_acquisition_receipt",
		private_receipt,
		acquisition_display,
		source_rect,
		target_rect
	) as Dictionary
	if bool(result.get("accepted", false)):
		_deck_acquisition_private_receipt_match_count += 1
		_enqueue_deck_director_receipt(private_receipt)
		_pending_deck_acquisition_contexts.erase(source_track_id)
	else:
		_deck_lifecycle_rejection_count += 1
		_deck_lifecycle_last_rejection_reason = "acquisition_component_rejected"


func _consume_deck_lifecycle_serial(receipt: Dictionary) -> void:
	var result := _deck_lifecycle_presentation.call(
		"consume_deck_lifecycle_receipt",
		receipt
	) as Dictionary
	if not bool(result.get("accepted", false)):
		_deck_lifecycle_rejection_count += 1
		_deck_lifecycle_last_rejection_reason = "deck_component_rejected"
		return
	_deck_lifecycle_started_receipt_count += 1
	_enqueue_deck_director_receipt(receipt)


func _enqueue_deck_director_receipt(receipt: Dictionary) -> void:
	if not is_instance_valid(_presentation_animation_director):
		return
	var projection := {
		"current_player_authorized": true,
		"public_label": str(receipt.get("event_kind", "")),
	}
	var wait_for_motion: bool = receipt.get("event_kind") in ["CARD_DRAW", "DECK_SHUFFLE"]
	var queued := _presentation_animation_director.call(
		"enqueue_receipt",
		receipt.duplicate(true),
		projection,
		wait_for_motion
	) as Dictionary
	if not queued.is_empty():
		_deck_lifecycle_director_queue_count += 1


func _on_deck_lifecycle_animation_finished(receipt_id: String, cue_id: String) -> void:
	_deck_lifecycle_finished_receipt_count += 1
	if is_instance_valid(_presentation_animation_director):
		if _presentation_animation_director.call("finish_receipt", receipt_id):
			_deck_lifecycle_director_finish_count += 1
	if cue_id == "CARD_DISCARD":
		_deck_lifecycle_serial_active_receipt_id = ""
		var deferred := _deferred_deck_lifecycle_receipts.duplicate(true)
		_deferred_deck_lifecycle_receipts.clear()
		for deferred_receipt in deferred:
			_consume_deck_lifecycle_serial(deferred_receipt)


func _flush_pending_deck_discard_receipt(
	public_receipt: Dictionary,
	focus_global_rect: Rect2
) -> void:
	var public_receipt_id := str(public_receipt.get(
		"combat_receipt_id",
		public_receipt.get("receipt_id", "")
	))
	if (
		public_receipt_id.is_empty()
		or not _pending_deck_discard_receipts.has(public_receipt_id)
		or not is_instance_valid(_deck_lifecycle_presentation)
	):
		return
	var receipt := (
		_pending_deck_discard_receipts.get(public_receipt_id, {}) as Dictionary
	).duplicate(true)
	_pending_deck_discard_receipts.erase(public_receipt_id)
	if not focus_global_rect.has_area() and is_instance_valid(
		_central_public_action_arrangement
	) and _central_public_action_arrangement.has_method(
		"resolution_focus_global_rect"
	):
		focus_global_rect = _central_public_action_arrangement.call(
			"resolution_focus_global_rect"
		) as Rect2
	# The public sidecar may reject or finish its focused envelope before the
	# owner-private receipt is paired.  In that case the previously captured
	# real hand Control remains the lawful presentation source; only the public
	# face itself is absent, never the authority receipt.
	if not focus_global_rect.has_area():
		focus_global_rect = _selected_card_transition_source_rect
	receipt["source_global_rect"] = focus_global_rect
	var result := _deck_lifecycle_presentation.call(
		"consume_deck_lifecycle_receipt",
		receipt
	) as Dictionary
	if bool(result.get("accepted", false)):
		_deck_discard_receipt_flush_count += 1
		_deck_lifecycle_started_receipt_count += 1
		_enqueue_deck_director_receipt(receipt)
	else:
		_deck_lifecycle_rejection_count += 1


func _flush_pending_deck_discard_after_focus_timeout(
	public_receipt_id: String
) -> void:
	# The existing sidecar owns the 240 ms focus tween. Give its normal
	# resolution_focus_ready signal the first chance to supply the real focus
	# Rect, then use the captured hand source only if that optional visual was
	# cancelled by a phase/session refresh.
	await get_tree().create_timer(0.32).timeout
	if _pending_deck_discard_receipts.has(public_receipt_id):
		_flush_pending_deck_discard_receipt(
			{"combat_receipt_id": public_receipt_id},
			Rect2()
		)


func _release_track_presentation_source() -> void:
	if not is_instance_valid(_v075_flow):
		return
	var callback := Callable(self, "_on_track_presentation_receipt_ready")
	if (
		_v075_flow.has_signal("track_presentation_receipt_ready")
		and _v075_flow.is_connected(
			"track_presentation_receipt_ready",
			callback
		)
	):
		_v075_flow.disconnect("track_presentation_receipt_ready", callback)


func _bind_track_presentation_source(flow: Node) -> void:
	if (
		flow == null
		or not is_instance_valid(flow)
		or not flow.has_signal("track_presentation_receipt_ready")
	):
		return
	var callback := Callable(self, "_on_track_presentation_receipt_ready")
	if not flow.is_connected("track_presentation_receipt_ready", callback):
		flow.connect("track_presentation_receipt_ready", callback)


func _on_track_presentation_receipt_ready(receipt: Dictionary) -> void:
	if _is_combat_terminal():
		_track_animation_director_rejection_count += 1
		_track_animation_last_rejection_reason = (
			"track_animation_terminal_quiescent"
		)
		return
	_track_animation_authority_receipt_count += 1
	var authority_receipt_id := str(receipt.get(
		"receipt_id",
		receipt.get("request_id", "")
	)).strip_edges()
	var authority_fingerprint := str(receipt.get(
		"receipt_fingerprint",
		""
	)).strip_edges()
	var public_facts := receipt.get("public_facts", {}) as Dictionary
	var sequence_delta := int(public_facts.get("advanced_steps", 0))
	var scroll_sequence := int(public_facts.get(
		"authoritative_scroll_sequence",
		-1
	))
	if (
		not bool(receipt.get("accepted", false))
		or str(receipt.get("action_id", "")) != "unified_track.advance"
		or authority_receipt_id.is_empty()
		or not PresentationReceiptIdentity.valid_sha256(authority_fingerprint)
		or sequence_delta <= 0
		or scroll_sequence < 0
	):
		_track_animation_director_rejection_count += 1
		_track_animation_last_rejection_reason = (
			"track_animation_authority_receipt_invalid"
		)
		return
	var presentation_receipt_id := "presentation.track_handoff.%s" % (
		authority_receipt_id.sha256_text().left(32).to_lower()
	)
	if (
		_track_animation_receipt_by_scroll_sequence.has(scroll_sequence)
		and str(_track_animation_receipt_by_scroll_sequence.get(
			scroll_sequence,
			""
		)) != presentation_receipt_id
	):
		_track_animation_director_rejection_count += 1
		_track_animation_last_rejection_reason = (
			"track_animation_scroll_sequence_collision"
		)
		return
	_remember_standard_supply_advance(receipt, scroll_sequence)
	var direction := _track_direction_players()
	var source_player_id := str(direction.get("source", ""))
	var target_player_id := str(direction.get("target", ""))
	var target_rect := _track_rect_union(_capture_track_screen_rects())
	var translation_px := _track_step_width() * float(sequence_delta)
	var source_rect := Rect2(
		target_rect.position - Vector2(translation_px, 0.0),
		target_rect.size
	) if target_rect.has_area() else Rect2()
	if source_rect.has_area() and target_rect.has_area():
		_track_animation_anchor_projection_count += 1
	else:
		_track_animation_anchor_missing_count += 1
	var envelope := {
		"schema": "V076TrackHandoffAnimationEnvelopeV1",
		"accepted": true,
		"receipt_id": presentation_receipt_id,
		"cue_id": "TRACK_HANDOFF",
		"receipt_kind": "track_handoff_receipt",
		"source_authority_receipt_id": authority_receipt_id,
		"source_authority_receipt_fingerprint": authority_fingerprint,
		"source_authority_result_revision": int(receipt.get(
			"result_revision",
			-1
		)),
		"scroll_sequence": scroll_sequence,
		"sequence_delta": sequence_delta,
		"source_player_id": source_player_id,
		"target_player_id": target_player_id,
	}
	# Do not copy the semantic authority fingerprint into `receipt_fingerprint`.
	# The Director seals this presentation envelope independently.
	var projection := {
		"current_player_authorized": true,
		"public_label": "%s → %s" % [
			_track_player_cue(source_player_id, "当前玩家"),
			_track_player_cue(target_player_id, "下位玩家"),
		],
		"scroll_sequence": scroll_sequence,
		"sequence_delta": sequence_delta,
		"source_player_id": source_player_id,
		"target_player_id": target_player_id,
		"source_player_label": _track_player_cue(
			source_player_id,
			"当前玩家"
		),
		"target_player_label": _track_player_cue(
			target_player_id,
			"下位玩家"
		),
		"source_global_rect": source_rect,
		"target_global_rect": target_rect,
		"source_anchor": {
			"global_position": source_rect.get_center(),
			"global_rect": source_rect,
		},
		"target_anchor": {
			"global_position": target_rect.get_center(),
			"global_rect": target_rect,
		},
	}
	if (
		not is_instance_valid(_presentation_animation_director)
		or not _presentation_animation_director.has_method("enqueue_receipt")
	):
		_track_animation_director_rejection_count += 1
		_track_animation_last_rejection_reason = (
			"track_animation_director_missing"
		)
		return
	var queued := _presentation_animation_director.call(
		"enqueue_receipt",
		envelope.duplicate(true),
		projection
	) as Dictionary
	if queued.is_empty():
		_track_animation_director_rejection_count += 1
		_track_animation_last_rejection_reason = (
			_combat_animation_director_rejection_reason()
		)
		return
	_track_animation_last_envelope = envelope.duplicate(true)
	_track_animation_envelope_count += 1
	_track_animation_director_queue_count += 1
	_track_animation_active_receipts[presentation_receipt_id] = {
		"scroll_sequence": scroll_sequence,
		"envelope": envelope.duplicate(true),
		"projection": projection.duplicate(true),
		"queued_cue": queued.duplicate(true),
	}
	_track_animation_receipt_by_scroll_sequence[scroll_sequence] = (
		presentation_receipt_id
	)
	_track_animation_last_rejection_reason = "none"


func _on_track_handoff_animation_finished(evidence: Dictionary) -> void:
	_track_animation_settle_signal_count += 1
	var scroll_sequence := int(evidence.get("scroll_sequence", -1))
	var previous_scroll_sequence := int(evidence.get(
		"previous_scroll_sequence",
		scroll_sequence - maxi(1, int(evidence.get("sequence_delta", 1)))
	))
	var completed_sequences: Array[int] = []
	for sequence_variant in (
		_track_animation_receipt_by_scroll_sequence.keys()
	):
		var receipt_sequence := int(sequence_variant)
		if (
			receipt_sequence > previous_scroll_sequence
			and receipt_sequence <= scroll_sequence
		):
			completed_sequences.append(receipt_sequence)
	if completed_sequences.is_empty():
		# V074-only fixtures legitimately exercise the inherited rail without the
		# V075 production receipt bridge.  Do not misclassify that as a Director
		# finish failure; production gates separately require queue/settle parity.
		return
	completed_sequences.sort()
	_track_animation_last_finish_evidence = evidence.duplicate(true)
	if completed_sequences.size() > 1:
		_track_animation_coalesced_finish_count += 1
	for completed_sequence in completed_sequences:
		var receipt_id := str(
			_track_animation_receipt_by_scroll_sequence.get(
				completed_sequence,
				""
			)
		)
		_track_animation_receipt_by_scroll_sequence.erase(completed_sequence)
		_finish_track_animation_receipt(receipt_id)


func _finish_track_animation_receipt(receipt_id: String) -> void:
	if (
		receipt_id.is_empty()
		or not _track_animation_active_receipts.has(receipt_id)
	):
		_track_animation_director_finish_missing_count += 1
		return
	_track_animation_active_receipts.erase(receipt_id)
	if (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method("finish_receipt")
		and bool(_presentation_animation_director.call(
			"finish_receipt",
			receipt_id
		))
	):
		_track_animation_director_finish_count += 1
		return
	_track_animation_director_finish_missing_count += 1
	_track_animation_last_rejection_reason = (
		"track_animation_director_finish_missing"
	)


func _bind_pacing_source(flow: Node) -> void:
	if flow == null or not is_instance_valid(flow):
		return
	if flow.has_signal("pacing_state_changed"):
		var callback := Callable(self, "_apply_pacing_state")
		if not flow.is_connected("pacing_state_changed", callback):
			flow.connect("pacing_state_changed", callback)
	if flow.has_method("pacing_snapshot"):
		_apply_pacing_state(flow.call("pacing_snapshot") as Dictionary)


func _apply_pacing_state(state: Dictionary) -> void:
	_pacing_state = state.duplicate(true)
	_pacing_multiplier = int(state.get("multiplier", 1))
	if (
		_coach_pacing_gate_active
		and _pacing_multiplier != 0
		and not (
			_coach_pacing_request_pending
			and _coach_pacing_request_target == 0
		)
	):
		# Fail closed if an out-of-band presentation update reports a running pace
		# while Coach is active; the existing typed pace request will reassert 0x.
		call_deferred("_reconcile_coach_pacing_gate")
	var paused := _pacing_multiplier == 0
	_pause_button.disabled = _coach_pacing_gate_active
	_pause_button.set_pressed_no_signal(paused)
	_pause_button.text = tr("Resume") if paused and not _coach_pacing_gate_active else tr("Pause")
	_pause_button.tooltip_text = tr("教学暂停", &"phase_clock") if _coach_pacing_gate_active else _pause_button.text
	_fast_forward_request_pending = false
	_update_fast_forward_button_state()
	_sync_bottom_countdown()


func _toggle_player_pause() -> void:
	if _coach_pacing_gate_active:
		return
	_coach_pacing_saved = false
	_coach_pacing_request_pending = false
	_coach_pacing_request_target = -1
	_emit_intent("ui.pacing.set", {"multiplier": 1 if _pacing_multiplier == 0 else 0})


func _on_coach_activity_changed(active: bool, _reason_code: String) -> void:
	if active:
		# A reopened Coach invalidates any pending close release.  The fence is
		# presentation-only and never owns the world clock or the match state.
		_coach_close_fence_generation += 1
		_coach_close_fence_active = false
		_coach_close_fence_release_scheduled = false
		_coach_restore_fence_passed = false
		if not _coach_pacing_gate_active:
			_coach_pacing_saved_multiplier = 1
			_coach_pacing_restore_multiplier = _coach_pacing_saved_multiplier
			_coach_pacing_saved = true
		_coach_pacing_gate_active = true
	else:
		if not _coach_pacing_gate_active:
			return
		# Hide the Coach immediately, then suppress diagnostic acceptance walks for
		# two normal frames.  The old close path could run the full map/layout
		# audit in the same frame as the pacing restore and present as a white
		# screen.  This fence only gates presentation diagnostics; authority,
		# Runtime, tick order, and RNG remain untouched.
		_coach_close_fence_generation += 1
		_coach_close_fence_active = true
		_coach_close_fence_release_scheduled = false
		_schedule_coach_close_fence_release(_coach_close_fence_generation)
		_coach_pacing_gate_active = false
	_sync_hand_keyboard_access()
	call_deferred("_reconcile_coach_pacing_gate")
	_update_pacing_button_state()


func _schedule_coach_close_fence_release(generation: int) -> void:
	if _coach_close_fence_release_scheduled:
		return
	_coach_close_fence_release_scheduled = true
	call_deferred("_release_coach_close_fence", generation)


func _release_coach_close_fence(generation: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if generation != _coach_close_fence_generation:
		return
	_coach_close_fence_release_scheduled = false
	_coach_close_fence_active = false
	# One low-priority refresh after the fence keeps acceptance evidence current
	# without putting the expensive audit on the close/input critical path.
	call_deferred("_update_acceptance_state")


func _reconcile_coach_pacing_gate() -> void:
	if not is_instance_valid(_v075_flow):
		return
	# Once the coach lifecycle has completed and its one-shot restore has been
	# acknowledged, ordinary player pace controls must remain authoritative.  In
	# particular, a manual PAUSE request must not be mistaken for a pending coach
	# restore and immediately overwritten with the saved multiplier.
	if not _coach_pacing_gate_active and not _coach_pacing_saved:
		return
	if not _coach_pacing_gate_active and not _coach_restore_fence_passed:
		# Let the Coach root hide and one normal frame render before restoring the
		# world pace.  This prevents the pacing receipt and the first AI burst from
		# landing in the same idle edge as the close click.
		_coach_restore_fence_passed = true
		call_deferred("_restore_coach_pacing_after_frame")
		return
	var target := 0 if _coach_pacing_gate_active else 1
	if (
		_coach_pacing_request_pending
		and _coach_pacing_request_target == target
	):
		return
	var effective := int(_pacing_state.get(
		"effective_multiplier",
		_pacing_multiplier
	))
	if effective == target:
		_coach_pacing_request_pending = false
		_coach_pacing_request_target = -1
		if not _coach_pacing_gate_active:
			_coach_pacing_saved = false
		_update_pacing_button_state()
		return
	_coach_pacing_request_pending = true
	_coach_pacing_request_target = target
	_emit_intent("ui.pacing.set", {"multiplier": target})


func _restore_coach_pacing_after_frame() -> void:
	await get_tree().process_frame
	if _coach_pacing_gate_active:
		_coach_restore_fence_passed = false
		return
	_reconcile_coach_pacing_gate()


func _update_pacing_button_state() -> void:
	_apply_pacing_state(_pacing_state)


func _request_fast_forward() -> void:
	var gate := _fast_forward_ui_gate()
	var reason := str(gate.get("reason", ""))
	if not reason.is_empty():
		_show_toast(reason, false)
		return
	_fast_forward_request_pending = true
	_update_fast_forward_button_state()
	_emit_intent(
		"ui.pacing.fast_forward_next_decision",
		gate.get("parameters", {}) as Dictionary
	)


func _fast_forward_ui_gate() -> Dictionary:
	var coach_open := false
	if (
		_coach_marks != null
		and is_instance_valid(_coach_marks)
		and _coach_marks.has_method("debug_snapshot")
	):
		var coach := _coach_marks.call("debug_snapshot") as Dictionary
		coach_open = bool(coach.get("active", false)) and not bool(
			coach.get("suspended", false)
		)
	var target_selection_open := (
		is_instance_valid(_region_popup) and _region_popup.visible
	)
	var human_confirmation_open := (
		_current_action_mode != "idle" or _action_submission_pending
	)
	var combat_intervention_open := (
		not _monster_mode_popup_card_id.is_empty()
		or _current_action_mode == "military"
	)
	var parameters := {
		"ui_gate_attested": true,
		"human_confirmation_open": human_confirmation_open,
		"purchase_confirmation_open": _current_action_mode == "purchase",
		"target_selection_open": target_selection_open,
		"coach_open": coach_open,
		"combat_intervention_open": combat_intervention_open,
	}
	var reason := ""
	if _fast_forward_request_pending:
		reason = "快进请求正在确认"
	elif human_confirmation_open:
		reason = "请先确认或取消当前行动"
	elif target_selection_open:
		reason = "请先关闭目标选择"
	elif coach_open:
		reason = "请先完成、跳过或关闭教学"
	elif combat_intervention_open:
		reason = "请先处理战斗干预"
	elif bool(_pacing_state.get("human_decision_required", false)):
		reason = "当前正在等待你的决定"
	elif not bool(_pacing_state.get("fast_forward_available", false)):
		reason = "当前没有可快进的等待阶段"
	return {"reason": reason, "parameters": parameters}


func _update_fast_forward_button_state() -> void:
	if not is_instance_valid(_fast_forward_button):
		return
	var active := bool(_pacing_state.get("fast_forward_active", false))
	var reason := str(_fast_forward_ui_gate().get("reason", ""))
	_fast_forward_button.text = "快进中…" if active else "快进到决策"
	_fast_forward_button.disabled = active or not reason.is_empty()
	_fast_forward_button.tooltip_text = (
		tr("正在通过既有 Tick 推进；真人决定出现后恢复 %d×") % _pacing_multiplier
		if active
		else tr(reason)
		if not reason.is_empty()
		else tr("通过既有 Tick 快进；出现真人决定时自动恢复原速度")
	)


func _on_coach_pacing_gate_shown(_mark_id: String) -> void:
	_update_fast_forward_button_state()


func _on_coach_pacing_gate_skipped(
	_mark_id: String,
	_skip_all: bool
) -> void:
	call_deferred("_update_fast_forward_button_state")


func _on_coach_pacing_gate_finished(
	_active: bool,
	_reason_code: String
) -> void:
	# Kept as a named bridge for older scene/test compositions that discover the
	# lifecycle callback by method name.  The signal connection uses the generic
	# activity handler above so completion, Skip and Close share one edge.
	_on_coach_activity_changed(_active, _reason_code)


func _current_action_receipt_context() -> Dictionary:
	var source_rect := _selected_card_transition_source_rect
	if _current_action_mode == "purchase":
		source_rect = _track_card_global_rect(str(
			_selected_track_item.get("instance_id", "")
		))
	elif not source_rect.has_area():
		source_rect = _hand_card_global_rect(_selected_card_id)
	return {
		"mode": _current_action_mode,
		"track_item": _selected_track_item.duplicate(true),
		"commodity_item": _selected_commodity_item.duplicate(true),
		"card_definition_id": _selected_card_definition_id,
		"card_instance_id": _selected_card_id,
		"card_color": _selected_card_color,
		"target_binding": _pending_confirm_binding.duplicate(true),
		# Capture the real hand Control before ApplicationFlow/superclass receipt
		# consumption can rebuild the projection and free that node.
		"source_rect": source_rect,
		"started_msec": _current_action_started_msec,
	}


func _accepted_track_status(receipt: Dictionary) -> String:
	# Application receipts identify the acquired kind and zone. The separate cash
	# participant owns the debit, so a purchase status cannot display an amount.
	var kind := str(receipt.get("card_kind", ""))
	var zone := str(receipt.get("destination_zone", ""))
	if kind == "commodity_card" and zone == "commodity_inventory":
		return "已免费领取，放入商品库存。"
	if kind == "normal_card" and zone == "personal_discard":
		if receipt.get("combat_card_domain") == "monster":
			return "怪兽牌已入弃牌堆。维护补手时，抽牌堆为空才会洗回，之后可能抽到。"
		return "已购入，放入弃牌堆。洗牌后才可能抽到。"
	match zone.to_lower():
		"discard", "personal_discard":
			return "已放入弃牌堆。"
		"hand", "personal_hand":
			return "已加入手牌。"
		"commodity_inventory":
			return "已放入商品库存。"
	return "已取得卡牌。"


func _apply_human_flow_receipt(
	receipt: Dictionary,
	action_before: Dictionary,
	superseding_effective_pace := -1
) -> void:
	var intent_kind := str(receipt.get("intent_kind", ""))
	var accepted := bool(receipt.get("accepted", false))
	if intent_kind == "track.acquire":
		_action_submission_pending = false
		var item := action_before.get("track_item", {}) as Dictionary
		var kind := str(item.get("card_kind", receipt.get("card_kind", "")))
		var destination := str(receipt.get("destination_zone", ""))
		if accepted:
			var destination_label := "商品库存" if kind == "commodity_card" else "个人牌区"
			match destination.to_lower():
				"discard", "personal_discard":
					destination_label = "弃牌堆"
				"hand", "personal_hand":
					destination_label = "手牌"
				"commodity_inventory":
					destination_label = "商品库存"
			# A play-asset cost is not an acquisition cash receipt.
			var payment := "免费取得" if kind == "commodity_card" else "已购入"
			_append_local_public_feedback({
				"actor_label": "你",
				"action_label": "取得" if kind == "commodity_card" else "购买",
				"subject_label": _track_item_public_name(item),
				"target_label": destination_label,
				"cost_label": payment,
				"status_label": "RESOLVED",
				"result_label": "成功",
			}, "", true)
			_show_toast(_accepted_track_status(receipt), true)
			var acquired_source_id := str(item.get("instance_id", ""))
			var acquisition_context := (
				_pending_deck_acquisition_contexts.get(
					acquired_source_id,
					{}
				) as Dictionary
			).duplicate(true)
			if acquisition_context.is_empty():
				_deck_acquisition_private_receipt_missing_count += 1
				_deck_lifecycle_rejection_count += 1
			else:
				# The generic application receipt only supplies the live source Rect.
				# Card identity and destination come exclusively from the matched
				# owner-private lifecycle receipt.
				acquisition_context["application_received"] = true
				if not acquisition_context.get("source_global_rect", Rect2()).has_area():
					acquisition_context["source_global_rect"] = action_before.get(
						"source_rect",
						Rect2()
					) as Rect2
				_pending_deck_acquisition_contexts[acquired_source_id] = acquisition_context
				_consume_pending_deck_acquisition(acquired_source_id)
			# Commodity cards already have a dedicated, always-discoverable preview
			# beside the general hand.  Do not switch the main hand category as a
			# side effect of acquisition: that made the player's ordinary cards appear
			# to vanish immediately after a successful claim.
		else:
			var rejected_source_id := str(item.get("instance_id", ""))
			if _pending_deck_acquisition_contexts.has(rejected_source_id):
				_pending_deck_acquisition_contexts.erase(rejected_source_id)
				_deck_acquisition_pending_cancel_count += 1
			_current_action_reason.text = _purchase_rejection_text(
				str(receipt.get("reason_code", "购买条件已变化"))
			)
			_show_toast(_current_action_reason.text, false)
		_record_action_feedback_latency(action_before)
		_selected_track_item = {}
		_current_action_mode = "idle"
		_pending_confirm_binding = {}
		_update_current_action_panel()
	elif intent_kind == "card.queue":
		_action_submission_pending = false
		if accepted:
			var accepted_card_id := str(action_before.get("card_instance_id", ""))
			var accepted_binding := receipt.get("binding", {}) as Dictionary
			var accepted_action_id := str(accepted_binding.get(
				"action_id",
				""
			))
			var public_transition_id := ""
			if not accepted_action_id.is_empty():
				public_transition_id = "public.card.%s" % (
					accepted_action_id.sha256_text().left(20)
				)
				_card_table_public_play_lineage_by_token[
					public_transition_id
				] = {
					"source_application_receipt_sha256": (
						PresentationReceiptIdentity.canonical_sha256(receipt)
					),
					"source_queue_action_sha256": (
						PresentationReceiptIdentity.canonical_sha256({
							"action_id": accepted_action_id,
						})
					),
				}
			var source_rect := action_before.get("source_rect", Rect2()) as Rect2
			if not source_rect.has_area():
				# A projection refresh may have happened between intent capture and
				# receipt delivery.  Use the live rect only as a diagnostic fallback;
				# the authoritative queue path remains unchanged.
				source_rect = _hand_card_global_rect(accepted_card_id)
			if source_rect.has_area():
				_card_transition_source_rect_capture_count += 1
			else:
				_card_transition_source_rect_missing_count += 1
			if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method("register_card_source_transition"):
				_central_public_action_arrangement.call(
					"register_card_source_transition",
					accepted_card_id,
					_general_card_face_data({
						"instance_id": accepted_card_id,
						"definition_id": action_before.get("card_definition_id", ""),
					}),
					source_rect,
					public_transition_id
				)
			_card_move_animation_count += 1
			var binding := action_before.get("target_binding", {}) as Dictionary
			_append_local_public_feedback({
				"actor_label": "你",
				"action_label": "入队",
				"subject_label": _card_type_label(str(
					action_before.get("card_definition_id", "")
				)),
				"target_label": _binding_target_label(binding),
				"feed_region_id": str(binding.get("target_region_id", "")),
				"cost_label": "资产预留",
				"status_label": "SUBMITTED",
				"result_label": "待本批锁定",
			}, accepted_action_id)
			_restore_public_arrangement_after_target_selection()
		else:
			_show_toast(_submission_asset_rejection_text(
				str(receipt.get("reason_code", "")), str(action_before.get("card_instance_id", ""))
			), false)
		_record_action_feedback_latency(action_before)
		_update_current_action_panel()
	elif intent_kind in ["commodity.queue", "merge.commodity"]:
		_action_submission_pending = false
		_record_action_feedback_latency(action_before)
		var message := _commodity_receipt_message(receipt, intent_kind)
		if accepted:
			# Acceptance means queued, not installed. Only the later authoritative
			# public result can report whether the commodity configuration committed.
			_selected_commodity_item = {}
			_pending_confirm_binding = {}
			_current_action_mode = "idle"
			_current_action_source_surface = ""
			_region_popup.visible = false
			_restore_public_arrangement_after_target_selection()
			_refresh_targets()
			_refresh_phase()
			_refresh_hand()
		_update_current_action_panel()
		_action_status.text = message
		if not accepted:
			_current_action_reason.text = message
			_current_action_reason.visible = true
		_show_toast(message, accepted)
	elif intent_kind == "merge.normal" and action_before.get("mode") == "normal_merge":
		_action_submission_pending = false
		_pending_confirm_binding = {}
		_current_action_mode = "idle"
		_current_action_source_surface = ""
		_refresh_phase()
		_refresh_targets()
		var message := "手牌已合成" if accepted else "无法合成，维护状态或手牌组合已变化"
		if accepted and bool(receipt.get("starter_privilege_consumed", false)):
			message += "，初始牌特权已消耗"
		_action_status.text = message
		_record_action_feedback_latency(action_before)
		_show_toast(message, accepted)
	elif intent_kind == "queue.remove":
		_action_submission_pending = false
		_pending_confirm_binding = {}
		if accepted:
			_current_action_mode = "idle"
			_current_action_source_surface = ""
			if not _selected_card_id.is_empty():
				_clear_selected_card()
			_show_toast(str(receipt.get("player_message", "已撤回提交，卡牌返回手牌")), true)
		else:
			_show_toast("撤回失败，队列状态已变化", false)
		_update_current_action_panel()
	elif intent_kind == "ui.pacing.set":
		var pacing_target := int((receipt.get("pacing", {}) as Dictionary).get(
			"multiplier",
			-1
		))
		var gate_request_matched := (
			_coach_pacing_request_pending
			and pacing_target == _coach_pacing_request_target
		)
		if gate_request_matched:
			_coach_pacing_request_pending = false
			_coach_pacing_request_target = -1
		if accepted:
			if pacing_target == 0 and _coach_pacing_gate_active and gate_request_matched:
				_coach_pacing_gate_apply_count += 1
			elif pacing_target > 0 and not _coach_pacing_gate_active and gate_request_matched:
				_coach_pacing_gate_restore_count += 1
				_coach_pacing_saved = false
			if superseding_effective_pace >= 0:
				if gate_request_matched and _coach_pacing_gate_active and superseding_effective_pace != 0:
					call_deferred("_reconcile_coach_pacing_gate")
				return
			_apply_pacing_state(receipt.get("pacing", {}) as Dictionary)
			if pacing_target == 0:
				_show_toast("已暂停", true)
			elif pacing_target == 1:
				_show_toast("计时已恢复", true)
			if (
				_coach_pacing_gate_active and pacing_target != 0
			) or (
				not _coach_pacing_gate_active
				and _coach_pacing_request_pending
				and pacing_target != _coach_pacing_request_target
			):
				call_deferred("_reconcile_coach_pacing_gate")
		else:
			_show_toast(tr("暂时无法暂停或继续。"), false)
	elif intent_kind == "ui.pacing.fast_forward_next_decision":
		_fast_forward_request_pending = false
		if accepted:
			_apply_pacing_state(receipt.get("pacing", {}) as Dictionary)
			_show_toast("正在快进到下一次真人决定", true)
		else:
			_show_toast("当前不能快进，请先处理可见决定", false)
		_update_fast_forward_button_state()


func _record_action_feedback_latency(action_before: Dictionary) -> void:
	var started := int(action_before.get("started_msec", 0))
	if started <= 0:
		return
	var elapsed_ms := maxi(0, Time.get_ticks_msec() - started)
	_action_feedback_samples_msec.append(elapsed_ms)
	while _action_feedback_samples_msec.size() > ACTION_FEEDBACK_SAMPLE_LIMIT:
		_action_feedback_samples_msec.pop_front()
	record_presentation_input_response("card", float(elapsed_ms))


func _append_owner_private_feedback(receipt: Dictionary) -> void:
	var event_kind := str(receipt.get("event_kind", "owner_private_action"))
	var action_label := (
		"军队直接行动"
		if event_kind.begins_with("military_")
		else "怪兽私密技能"
	)
	var result_label := (
		"已接受" if bool(receipt.get("accepted", false)) else "已拒绝"
	)
	_append_local_public_feedback({
		"actor_label": "你",
		"action_label": action_label,
		"subject_label": "自己的完整详情仅在行动区可见",
		"target_label": "私密目标",
		"cost_label": "按权威回执结算",
		"status_label": _public_status_label(event_kind, receipt),
		"result_label": result_label,
		"owner_private": true,
	})


func _cancel_unstarted_pending_deck_acquisitions() -> void:
	## Once authority has committed FinalSettlement no later local application
	## edge can start an acquisition presentation. Private-first contexts which
	## never received that edge own no Director cue or surface start, so retire
	## only those pending envelopes without fabricating a finish. Any context
	## whose application edge did arrive remains fail-closed in the drain gate.
	for source_id_variant in (
		_pending_deck_acquisition_contexts.keys().duplicate()
	):
		var source_id := str(source_id_variant)
		var context := (
			_pending_deck_acquisition_contexts.get(source_id, {}) as Dictionary
		)
		if bool(context.get("application_received", false)):
			continue
		_pending_deck_acquisition_contexts.erase(source_id)
		_deck_acquisition_pending_cancel_count += 1


func present_final_settlement(settlement: Dictionary) -> void:
	_sync_terminal_phase("final_settlement")
	_cancel_unstarted_pending_deck_acquisitions()
	_queue_pending_final_settlement(settlement)


func _queue_pending_final_settlement(settlement: Dictionary) -> void:
	## Authority has already committed the immutable FinalSettlement. Keep that
	## projection pending until every earlier presentation receipt has finished;
	## showing the modal overlay first would remove the Arrangement's live Rects
	## and turn the remaining public-resolution theater into prestart failures.
	var settlement_id := str(settlement.get("settlement_id", "")).strip_edges()
	if settlement_id.is_empty():
		push_error("FinalSettlement projection identity is missing")
		return
	var fingerprint := PresentationReceiptIdentity.canonical_sha256(settlement)
	if _final_settlement_projection_fingerprints.has(settlement_id):
		if str(_final_settlement_projection_fingerprints.get(
			settlement_id,
			""
		)) != fingerprint:
			push_error("FinalSettlement projection identity collision")
		return
	if (
		not _pending_final_settlement.is_empty()
		or _pending_final_settlement_present_count > 0
	):
		push_error("A second FinalSettlement projection was rejected")
		return
	_final_settlement_projection_fingerprints[settlement_id] = fingerprint
	_pending_final_settlement = settlement.duplicate(true)
	_pending_final_settlement_fingerprint = fingerprint
	_pending_final_settlement_generation += 1
	_pending_final_settlement_deadline_msec = (
		Time.get_ticks_msec() + FINAL_SETTLEMENT_DRAIN_TIMEOUT_MSEC
	)
	_pending_final_settlement_progress_signature = ""
	_pending_final_settlement_last_theater_debug = {}
	_update_final_settlement_phase_label()
	_schedule_pending_final_settlement_check(0.0)


func _schedule_pending_final_settlement_check(delay_seconds: float) -> void:
	if (
		_pending_final_settlement.is_empty()
		or _pending_final_settlement_check_scheduled
		or not is_inside_tree()
	):
		return
	_pending_final_settlement_check_scheduled = true
	var generation := _pending_final_settlement_generation
	if delay_seconds <= 0.0:
		call_deferred("_check_pending_final_settlement", generation)
		return
	get_tree().create_timer(delay_seconds).timeout.connect(
		Callable(self, "_check_pending_final_settlement").bind(generation),
		CONNECT_ONE_SHOT
	)


func _check_pending_final_settlement(generation: int) -> void:
	if generation != _pending_final_settlement_generation:
		return
	_pending_final_settlement_check_scheduled = false
	if _pending_final_settlement.is_empty() or not is_inside_tree():
		return
	var theater := _final_settlement_theater_snapshot()
	_pending_final_settlement_last_theater_debug = theater.duplicate(true)
	if bool(theater.get("drained", false)):
		_present_pending_final_settlement(generation)
		return
	# The theater may legitimately hold hundreds of normal public receipts after
	# a large natural batch.  Time out only a queue that has made no observable
	# progress for the full budget; do not reject an active, steadily draining
	# backlog merely because its total duration exceeds that fixed budget.
	var progress_signature := PresentationReceiptIdentity.canonical_sha256(theater)
	if progress_signature != _pending_final_settlement_progress_signature:
		_pending_final_settlement_progress_signature = progress_signature
		_pending_final_settlement_deadline_msec = (
			Time.get_ticks_msec() + FINAL_SETTLEMENT_DRAIN_TIMEOUT_MSEC
		)
	if Time.get_ticks_msec() >= _pending_final_settlement_deadline_msec:
		_pending_final_settlement_timeout_count += 1
		push_error("FinalSettlement presentation theater drain timed out")
		return
	_schedule_pending_final_settlement_check(
		FINAL_SETTLEMENT_DRAIN_POLL_SECONDS
	)


func _final_settlement_theater_snapshot() -> Dictionary:
	var arrangement_debug := {}
	if is_instance_valid(_central_public_action_arrangement):
		if _central_public_action_arrangement.has_method("presentation_drain_snapshot"):
			arrangement_debug = _central_public_action_arrangement.call(
				"presentation_drain_snapshot"
			) as Dictionary
		elif _central_public_action_arrangement.has_method("arrangement_debug_snapshot"):
			# Compatibility for older presentation consumers: preserve their exact
			# drain contract while current production avoids diagnostic construction.
			arrangement_debug = _central_public_action_arrangement.call(
				"arrangement_debug_snapshot"
			) as Dictionary
	var director_debug := {}
	if (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method(
			"animation_debug_snapshot"
		)
	):
		director_debug = _presentation_animation_director.call(
			"animation_debug_snapshot"
		) as Dictionary
	var arrangement_drained := (
		not arrangement_debug.is_empty()
		and int(arrangement_debug.get("pending_render_count", 0)) == 0
		and int(arrangement_debug.get("active_transition_count", -1)) == 0
		and int(arrangement_debug.get(
			"pending_source_transition_count",
			-1
		)) == 0
		and int(arrangement_debug.get(
			"inflight_source_transition_count",
			-1
		)) == 0
		and int(arrangement_debug.get(
			"pending_anchor_transition_count",
			-1
		)) == 0
		and int(arrangement_debug.get(
			"inflight_anchor_transition_count",
			-1
		)) == 0
		and int(arrangement_debug.get("resolution_queue_count", -1)) == 0
		and str(arrangement_debug.get(
			"resolution_current_receipt_id",
			"missing"
		)).is_empty()
		and str(arrangement_debug.get("resolution_stage", "")) == "IDLE"
		and not bool(arrangement_debug.get("resolution_window_active", true))
		and int(arrangement_debug.get(
			"resolution_prestart_failure_count",
			-1
		)) == 0
	)
	var card_table_drained := (
		_card_table_presentation_active_receipts.is_empty()
		and _card_table_presentation_surface_receipt_by_token.is_empty()
		and _card_table_presentation_queued_count
			== _card_table_presentation_finished_count
		and _card_table_presentation_surface_started_count
			== _card_table_presentation_surface_finished_count
	)
	var component_drained := (
		_facility_animation_active_receipts.is_empty()
		and _track_animation_active_receipts.is_empty()
		and _track_animation_receipt_by_scroll_sequence.is_empty()
		and _combat_animation_active_receipts.is_empty()
		and _pending_deck_acquisition_contexts.is_empty()
		and _pending_deck_discard_receipts.is_empty()
		and _deferred_deck_lifecycle_receipts.is_empty()
		and _deck_lifecycle_serial_active_receipt_id.is_empty()
	)
	var director_drained := (
		not director_debug.is_empty()
		and int(director_debug.get("queued_cue_count", -1)) == 0
	)
	return {
		"schema": "V076FinalSettlementTheaterDrainV1",
		"drained": (
			_v076_screen_steps_input.is_empty()
			and arrangement_drained
			and card_table_drained
			and component_drained
			and director_drained
		),
		"arrangement_drained": arrangement_drained,
		"card_table_drained": card_table_drained,
		"component_drained": component_drained,
		"director_drained": director_drained,
		"arrangement": arrangement_debug.duplicate(true),
		"director_queued_cue_count": director_debug.get(
			"queued_cue_count",
			-1
		),
		"card_table_active_receipt_count": (
			_card_table_presentation_active_receipts.size()
		),
		"pending_deck_acquisition_count": (
			_pending_deck_acquisition_contexts.size()
		),
		"pending_deck_discard_count": _pending_deck_discard_receipts.size(),
		"deferred_deck_lifecycle_count": (
			_deferred_deck_lifecycle_receipts.size()
		),
	}


func _present_pending_final_settlement(generation: int) -> void:
	if (
		generation != _pending_final_settlement_generation
		or _pending_final_settlement.is_empty()
	):
		return
	var settlement := _pending_final_settlement.duplicate(true)
	_pending_final_settlement = {}
	_pending_final_settlement_fingerprint = ""
	_pending_final_settlement_deadline_msec = 0
	_pending_final_settlement_progress_signature = ""
	_pending_final_settlement_present_count += 1
	_update_final_settlement_phase_label()
	if is_instance_valid(_standard_market_prices):
		_standard_market_prices.get_popup().hide()
	(_planet_board as SpaceSyndicatePlanetBoard).dismiss_trade_menus()
	super.present_final_settlement(settlement)
	_show_local_commodity_result(settlement)
	_show_standard_result_actions(str(settlement.get("settlement_id", "")))
	var queued := _enqueue_final_settlement_presentation(
		settlement,
		CARD_TABLE_SETTLEMENT_PROJECTION_CONSUMER
	)
	if bool(queued.get("accepted", false)):
		_start_final_settlement_presentation_surface(
			str(queued.get("receipt_id", "")),
			queued.get("queued_cue", {}) as Dictionary,
			CARD_TABLE_SETTLEMENT_PROJECTION_CONSUMER
		)
	_update_acceptance_state()


func _current_standard_result(settlement_id: String) -> Dictionary:
	if settlement_id.is_empty() or _last_settlement_id != settlement_id or _chapter_table \
			or not _settlement_overlay.is_visible_in_tree() or not is_instance_valid(_v075_flow) \
			or _v075_flow.call("runtime_phase") != "settled" or not standard_postgame_requested.has_connections():
		return {}
	var snapshot: Dictionary = _v075_flow.call("local_snapshot")
	return snapshot if snapshot.get("final_settlement", {}).get("settlement_id") == settlement_id else {}


func _show_standard_result_actions(settlement_id: String) -> void:
	var feedback := %SettlementClose as Button
	var parent := feedback.get_parent()
	var row := parent.get_node_or_null("StandardResultActions") as HBoxContainer
	var current := _current_standard_result(settlement_id)
	if current.is_empty():
		if is_instance_valid(row):
			row.hide()
		var old_market := parent.get_node_or_null("StandardResultMarket") as MenuButton
		if is_instance_valid(old_market):
			old_market.hide()
		return
	if not is_instance_valid(row):
		row = HBoxContainer.new()
		row.name = "StandardResultActions"
		row.add_theme_constant_override("separation", 10)
		parent.add_child(row)
		parent.move_child(row, feedback.get_index())
		for action: String in ["again", "menu"]:
			var button := Button.new()
			button.name = "PlayAgain" if action == "again" else "ReturnToMenu"
			button.text = tr("再玩一局", &"postgame") if action == "again" else tr("返回主菜单", &"postgame")
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.custom_minimum_size.y = 40.0
			var theme_tokens := preload("res://scripts/ui/v076/v076_tabletop_theme_tokens.gd")
			theme_tokens.apply_button_skin(button, theme_tokens.BRASS_GOLD if action == "again" else theme_tokens.CHART_CYAN, action == "again", 17)
			button.pressed.connect(_leave_standard_result.bind(action))
			row.add_child(button)
	row.show()
	_show_result_market_totals(parent, row, current)
	(row.get_node("PlayAgain") as Button).grab_focus()
	get_viewport().update_mouse_cursor_state.call_deferred()


func _show_result_market_totals(parent: Node, before: Control, snapshot: Dictionary) -> void:
	var menu := parent.get_node_or_null("StandardResultMarket") as MenuButton
	if is_instance_valid(menu):
		menu.hide()
	var trade: Dictionary = snapshot.get("standard_trade_public", {})
	var ledger: Variant = trade.get("region_commodity_gdp_cents")
	if trade.get("available") != true or not ledger is Dictionary:
		return
	var regions := _active_region_ids()
	if regions.is_empty():
		return
	var entries: Array[Dictionary] = []
	var total := 0
	for region: Variant in ledger:
		var cents: Variant = ledger[region]
		if not region is String or not regions.has(region) or not cents is int or cents < 0:
			return
		if cents > 0:
			var public_name := _public_map_region_name(region)
			if public_name.is_empty():
				return
			entries.append({"id": region, "name": public_name, "cents": cents})
			total += int(cents)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.cents > b.cents if a.cents != b.cents else a.id < b.id
	)
	if not is_instance_valid(menu):
		menu = MenuButton.new()
		menu.name = "StandardResultMarket"
		menu.focus_mode = Control.FOCUS_ALL
		parent.add_child(menu)
		parent.move_child(menu, before.get_index())
		menu.get_popup().index_pressed.connect(_select_result_market.bind(menu))
		menu.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventKey and event.is_action("ui_accept") and menu.has_focus():
				menu.accept_event()
				if event.is_pressed() and not event.is_echo():
					menu.show_popup()
					menu.get_popup().set_focused_item(menu.get_meta("selected_region_index", 0))
		)
	menu.show()
	menu.disabled = entries.is_empty()
	menu.tooltip_text = tr("按成交市场所在地区统计已结算的商品价值。", &"postgame")
	var popup := menu.get_popup()
	popup.clear()
	if entries.is_empty():
		menu.text = tr("本局没有已结算的市场交易。", &"postgame")
		return
	popup.add_radio_check_item(tr("所有地区 · %s", &"postgame") % _format_standard_cents(total))
	popup.set_item_metadata(0, {"id": "", "cents": total})
	for entry: Dictionary in entries:
		var name_text := V074VirtualizedTargetRail.region_name(entry.name)
		popup.add_radio_check_item("%s · %s" % [name_text, _format_standard_cents(entry.cents)])
		popup.set_item_metadata(popup.item_count - 1, {"id": entry.id, "cents": entry.cents})
	_select_result_market(0, menu)


func _select_result_market(index: int, menu: MenuButton) -> void:
	var popup := menu.get_popup()
	if index < 0 or index >= popup.item_count:
		return
	for item in popup.item_count:
		popup.set_item_checked(item, item == index)
	menu.set_meta("selected_region_index", index)
	var value := _format_standard_cents(int(popup.get_item_metadata(index).cents)) if index == 0 else popup.get_item_text(index)
	menu.text = "%s · %s ▾" % [tr("商品 GDP", &"standard_install"), value]


func _leave_standard_result(action: String) -> void:
	if _current_standard_result(_last_settlement_id).is_empty():
		return
	_settlement_overlay.hide()
	_emit_playtest_event("ui_backtracked", {"ui_surface": "final_settlement", "destination": action})
	_refresh_playtest_context()
	standard_postgame_requested.emit(action)


func _show_local_commodity_result(settlement: Dictionary) -> void:
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	if viewer.is_empty() or viewer != _viewer_player_id or not _commodity_candidate_enabled():
		return
	var economy := _v075_snapshot.get("commodity_economy", {}) as Dictionary
	if economy.get("accepted") != true:
		return
	for entry: Variant in settlement.get("standings", []) as Array:
		if not entry is Dictionary or entry.get("player_id") != viewer:
			continue
		var text := _local_commodity_result_copy(economy, entry)
		if not text.is_empty():
			var summary := Label.new()
			summary.name = "OwnCommodityResult"
			summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			summary.add_theme_font_size_override("font_size", 18)
			summary.set_meta(&"own_commodity_result", {
				"economy": economy.duplicate(true),
				"own_standing": entry.duplicate(true),
			})
			summary.text = text
			_settlement_standings.add_child(summary)
		return


func _refresh_standard_settlement_copy() -> void:
	super._refresh_standard_settlement_copy()
	if not is_instance_valid(_settlement_standings):
		return
	var summary := _settlement_standings.get_node_or_null("OwnCommodityResult") as Label
	if is_instance_valid(summary) and summary.has_meta(&"own_commodity_result"):
		var meta := summary.get_meta(&"own_commodity_result") as Dictionary
		var text := _local_commodity_result_copy(
			meta.get("economy", {}) as Dictionary,
			meta.get("own_standing", {}) as Dictionary
		)
		if not text.is_empty():
			summary.text = text


func _local_commodity_result_copy(economy: Dictionary, own_standing: Dictionary) -> String:
	var totals: Variant = economy.get("gdp_totals_milli")
	if not totals is Dictionary or economy.get("owner_id") != own_standing.get("player_id"):
		return ""
	var total_milli := 0
	for color: String in StandardCommodityProfile.COLORS:
		var value: Variant = totals.get(color)
		if not value is int or value < 0:
			return ""
		total_milli += int(value)
	var regions: Variant = own_standing.get("controlled_region_count")
	var control := tr("受控地区未公布", &"standard_result")
	if regions is int and regions >= 0:
		control = tr("受控地区 %d", &"standard_result") % int(regions)
	return tr("本席累计商品 GDP %.2f · %s", &"standard_result") % [float(total_milli) / 1000.0, control]


func _cancel_pending_final_settlement(_reason: String) -> void:
	if _pending_final_settlement.is_empty():
		return
	_pending_final_settlement_generation += 1
	_pending_final_settlement = {}
	_pending_final_settlement_fingerprint = ""
	_pending_final_settlement_check_scheduled = false
	_pending_final_settlement_deadline_msec = 0
	_pending_final_settlement_progress_signature = ""
	_pending_final_settlement_cancel_count += 1
	if _reason != "TREE_EXIT":
		_update_final_settlement_phase_label()


func present_final_settlement_fixture(
	settlement: Dictionary,
	fixture_receipt_id: String
) -> Dictionary:
	## Phase 8 may exercise the real settlement surface without emitting the
	## production FinalSettlement path a second time.  The explicit fixture class
	## remains visible in every bridge counter and can never claim production.
	var fixture_settlement := settlement.duplicate(true)
	fixture_settlement["settlement_id"] = fixture_receipt_id
	super.present_final_settlement(fixture_settlement)
	var queued := _enqueue_final_settlement_presentation(
		fixture_settlement,
		CARD_TABLE_FIXTURE_CONSUMER
	)
	if bool(queued.get("accepted", false)):
		_start_final_settlement_presentation_surface(
			str(queued.get("receipt_id", "")),
			queued.get("queued_cue", {}) as Dictionary,
			CARD_TABLE_FIXTURE_CONSUMER
		)
	return queued


func finish_final_settlement_fixture(fixture_receipt_id: String) -> bool:
	## Close only the explicit Phase 8 fixture settlement surface.  The
	## production FinalSettlement receipt remains owned by the Runtime/Victory
	## path and is never synthesized or settled by this helper.
	if _final_settlement_active_consumer_class != CARD_TABLE_FIXTURE_CONSUMER:
		return false
	if fixture_receipt_id.strip_edges().is_empty():
		return false
	var expected_receipt_id := _card_table_bridge_receipt_id(
		"FINAL_SETTLEMENT",
		fixture_receipt_id.strip_edges()
	)
	var active_receipt_id := str(_final_settlement_active_receipt_id)
	if active_receipt_id != expected_receipt_id:
		return false
	_cancel_final_settlement_presentation("FIXTURE_COMPLETE")
	return true


func _enqueue_final_settlement_presentation(
	settlement: Dictionary,
	consumer_class: String
) -> Dictionary:
	var settlement_id := str(settlement.get("settlement_id", "")).strip_edges()
	if settlement_id.is_empty():
		return _reject_card_table_presentation(
			"FINAL_SETTLEMENT",
			"final_settlement_identity_missing"
		)
	var settlement_fingerprint := PresentationReceiptIdentity.canonical_sha256(
		settlement
	)
	var receipt_id := _card_table_bridge_receipt_id(
		"FINAL_SETTLEMENT",
		settlement_id
	)
	var panel := get_node_or_null(
		"OverlayLayer/SettlementOverlay/Center/Panel"
	) as Control
	var target_rect := (
		panel.get_global_rect()
		if is_instance_valid(panel)
		else Rect2()
	)
	return enqueue_card_table_presentation(
		{
			"schema": (
				"V076PresentationFixtureEnvelopeV1"
				if consumer_class == CARD_TABLE_FIXTURE_CONSUMER
				else "V076FinalSettlementPresentationEnvelopeV1"
			),
			"schema_version": 1,
			"accepted": true,
			"receipt_id": receipt_id,
			"source_settlement_id_sha256": (
				PresentationReceiptIdentity.canonical_sha256({
					"settlement_id": settlement_id,
				})
			),
			"source_settlement_projection_sha256": settlement_fingerprint,
			"source_lineage_class": consumer_class,
			"cue_id": "FINAL_SETTLEMENT",
			"receipt_kind": "final_settlement_receipt",
			"fixture_class": (
				CARD_TABLE_FIXTURE_CONSUMER
				if consumer_class == CARD_TABLE_FIXTURE_CONSUMER
				else ""
			),
			"fixture_sealed": consumer_class == CARD_TABLE_FIXTURE_CONSUMER,
			"fixture_source": (
				"res://scenes/tools/CommercialPresentationShowcase.tscn"
				if consumer_class == CARD_TABLE_FIXTURE_CONSUMER
				else ""
			),
			"natural_gameplay": false,
			"gameplay_green": false,
			"production_green": false,
			"human_green": false,
		},
		{
			"current_player_authorized": true,
			"public_label": "终局结算",
			"winner_player_id": str(settlement.get(
				"winner_player_id",
				""
			)),
			"target_global_rect": target_rect,
			"settlement_projection_sha256": settlement_fingerprint,
		},
		consumer_class
	)


func _start_final_settlement_presentation_surface(
	receipt_id: String,
	queued_cue: Dictionary,
	consumer_class: String
) -> void:
	var overlay := get_node_or_null("OverlayLayer/SettlementOverlay") as Control
	var panel := get_node_or_null(
		"OverlayLayer/SettlementOverlay/Center/Panel"
	) as Control
	if not is_instance_valid(overlay) or not is_instance_valid(panel):
		_abort_card_table_presentation(
			receipt_id,
			"final_settlement_surface_missing"
		)
		return
	if not _final_settlement_active_receipt_id.is_empty():
		_cancel_final_settlement_presentation("REPLACED")
	_final_settlement_presentation_generation += 1
	var generation := _final_settlement_presentation_generation
	var target_rect := panel.get_global_rect()
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	# The confirmation is already live on the first frame.
	overlay.modulate = Color.WHITE
	var start_rect := panel.get_global_rect()
	if not begin_card_table_presentation_surface(
		receipt_id,
		{
			"schema": "V076FinalSettlementPresentationStartV1",
			"receipt_id": receipt_id,
			"source_rect": start_rect,
			"target_rect": target_rect,
			"presentation_only": true,
			"gameplay_mutation_count": 0,
			"rng_draw_delta": 0,
			"authority_sequence_delta": 0,
		},
		consumer_class
	):
		_abort_card_table_presentation(
			receipt_id,
			"final_settlement_surface_start_rejected"
		)
		return
	var duration := maxf(
		0.001,
		float(queued_cue.get("duration_ms", 900)) / 1000.0
	)
	_final_settlement_active_receipt_id = receipt_id
	_final_settlement_active_consumer_class = consumer_class
	_final_settlement_presentation_tween = create_tween()
	_final_settlement_presentation_tween.set_trans(Tween.TRANS_CUBIC)
	_final_settlement_presentation_tween.set_ease(Tween.EASE_OUT)
	_final_settlement_presentation_tween.tween_property(
		panel,
		"scale",
		Vector2.ONE,
		duration
	)
	_final_settlement_presentation_tween.finished.connect(
		_on_final_settlement_presentation_finished.bind(
			generation,
			receipt_id,
			consumer_class
		),
		CONNECT_ONE_SHOT
	)


func _on_final_settlement_presentation_finished(
	generation: int,
	receipt_id: String,
	consumer_class: String
) -> void:
	if generation != _final_settlement_presentation_generation:
		return
	var panel := get_node_or_null(
		"OverlayLayer/SettlementOverlay/Center/Panel"
	) as Control
	finish_card_table_presentation(
		receipt_id,
		{
			"schema": "V076FinalSettlementPresentationFinishV1",
			"receipt_id": receipt_id,
			"end_rect": (
				panel.get_global_rect()
				if is_instance_valid(panel)
				else Rect2()
			),
			"terminal_status": "SETTLED",
			"presentation_only": true,
			"gameplay_mutation_count": 0,
			"rng_draw_delta": 0,
			"authority_sequence_delta": 0,
		},
		consumer_class
	)
	_final_settlement_presentation_tween = null
	_final_settlement_active_receipt_id = ""
	_final_settlement_active_consumer_class = ""


func _cancel_final_settlement_presentation(reason: String) -> void:
	if _final_settlement_active_receipt_id.is_empty():
		return
	if (
		_final_settlement_presentation_tween != null
		and _final_settlement_presentation_tween.is_valid()
	):
		_final_settlement_presentation_tween.kill()
	var panel := get_node_or_null(
		"OverlayLayer/SettlementOverlay/Center/Panel"
	) as Control
	var overlay := get_node_or_null("OverlayLayer/SettlementOverlay") as Control
	if is_instance_valid(panel):
		panel.scale = Vector2.ONE
	if is_instance_valid(overlay):
		overlay.modulate = Color.WHITE
	finish_card_table_presentation(
		_final_settlement_active_receipt_id,
		{
			"schema": "V076FinalSettlementPresentationFinishV1",
			"receipt_id": _final_settlement_active_receipt_id,
			"end_rect": (
				panel.get_global_rect()
				if is_instance_valid(panel)
				else Rect2()
			),
			"terminal_status": "CANCELLED_%s" % reason.to_upper(),
			"presentation_only": true,
			"gameplay_mutation_count": 0,
			"rng_draw_delta": 0,
			"authority_sequence_delta": 0,
		},
		_final_settlement_active_consumer_class
	)
	_final_settlement_presentation_generation += 1
	_final_settlement_presentation_tween = null
	_final_settlement_active_receipt_id = ""
	_final_settlement_active_consumer_class = ""


func apply_combat_projection(
	projection: Dictionary,
	preferred_source_instance_id := ""
) -> void:
	var normalized := _normalize_projection(projection)
	if normalized.is_empty():
		_clear_combat_projection()
		return
	normalized = _projection_for_phase(
		normalized,
		str(normalized.get("phase", ""))
	)
	var had_projection := not _combat_projection.is_empty()
	_combat_projection = normalized.duplicate(true)
	_preferred_source_instance_id = _sync_owned_monster_selector(preferred_source_instance_id)
	_combat_projection_count += 1
	if not had_projection:
		_combat_collapsed = false
	if is_instance_valid(_combat_surface):
		_combat_surface.call(
			"apply_projection",
			normalized,
			_preferred_source_instance_id
		)
	_combat_overlay.visible = true
	_set_combat_projection_status(normalized)
	_set_combat_surface_visibility()
	_sync_combat_map_projection()
	combat_projection_applied.emit(normalized.duplicate(true))
	_resolve_combat_layout()
	# CombatSurface resolves its narrow grid on a deferred pass. Re-measure its
	# combined minimum after that pass so SurfaceHost selects fill vs scroll from
	# the final content height, not the previous frame's shape.
	call_deferred("_resolve_combat_layout")


func apply_combat_authority_snapshot(
	authority_snapshot: Dictionary,
	viewer_player_id := "",
	preferred_source_instance_id := ""
) -> void:
	if (
		not viewer_player_id.is_empty()
		and viewer_player_id != _viewer_player_id
	):
		return
	var projection := _projection_adapter.call(
		"project_for_viewer",
		authority_snapshot,
		_viewer_player_id
	) as Dictionary
	apply_combat_projection(projection, preferred_source_instance_id)


func apply_combat_receipt(receipt: Dictionary) -> Dictionary:
	if not _is_combat_receipt(receipt):
		return {
			"applied": false,
			"reason_code": "not_a_v075_combat_receipt",
		}
	_combat_receipt_count += 1
	var result := {}
	if (
		_presentation_source_mode == PRESENTATION_SOURCE_RUNTIME_SHARED
		and is_instance_valid(_presentation_consumer)
	):
		_presentation_suppressed_duplicate_consume_count += 1
		result = {
			"applied": true,
			"reason_code":
				"combat_presentation_runtime_shared_acknowledged",
			"consume_suppressed": true,
			"presentation_source_mode": _presentation_source_mode,
		}
	else:
		if not is_instance_valid(_presentation_consumer):
			result = {
				"applied": false,
				"reason_code": "combat_presentation_consumer_missing",
				"presentation_source_mode": _presentation_source_mode,
			}
		else:
			result = _presentation_consumer.call(
				"consume_receipt",
				receipt
			) as Dictionary
	if bool(result.get("applied", false)):
		_combat_receipt_applied_count += 1
	else:
		var reason := str(result.get("reason_code", ""))
		if reason == "combat_presentation_receipt_duplicate":
			_combat_receipt_duplicate_count += 1
		else:
			_combat_receipt_rejected_count += 1
	var receipt_id := str(
		receipt.get(
			"presentation_receipt_id",
			receipt.get("combat_receipt_id", receipt.get("receipt_id", ""))
		)
	)
	combat_receipt_processed.emit(receipt_id, result.duplicate(true))
	_update_acceptance_state()
	return result


func combat_debug_snapshot() -> Dictionary:
	# Full geometry diagnostics belong to this explicit read, not layout updates.
	_refresh_combat_geometry_snapshot()
	var presentation_debug := {}
	if is_instance_valid(_presentation_consumer):
		presentation_debug = _presentation_consumer.call(
			"debug_snapshot"
		) as Dictionary
	var surface_debug := {}
	if is_instance_valid(_combat_surface):
		surface_debug = _combat_surface.call("debug_snapshot") as Dictionary
	var arrangement_debug := {}
	if (
		is_instance_valid(_central_public_action_arrangement)
		and _central_public_action_arrangement.has_method(
			"arrangement_debug_snapshot"
		)
	):
		arrangement_debug = _central_public_action_arrangement.call(
			"arrangement_debug_snapshot"
		) as Dictionary
	var hand_control_debug := _hand_control_inventory_snapshot()
	var deck_lifecycle_debug := {}
	if (
		is_instance_valid(_deck_lifecycle_presentation)
		and _deck_lifecycle_presentation.has_method("debug_snapshot")
	):
		deck_lifecycle_debug = _deck_lifecycle_presentation.call(
			"debug_snapshot"
		) as Dictionary
	deck_lifecycle_debug["screen_receipt_fingerprint_count"] = (
		_deck_lifecycle_receipt_fingerprints.size()
	)
	deck_lifecycle_debug["screen_duplicate_count"] = _deck_lifecycle_duplicate_count
	deck_lifecycle_debug["screen_collision_count"] = _deck_lifecycle_collision_count
	deck_lifecycle_debug["screen_rejection_count"] = _deck_lifecycle_rejection_count
	deck_lifecycle_debug["screen_last_rejection_reason"] = _deck_lifecycle_last_rejection_reason
	deck_lifecycle_debug["screen_pending_acquisition_count"] = _pending_deck_acquisition_contexts.size()
	deck_lifecycle_debug["screen_acquisition_match_count"] = _deck_acquisition_private_receipt_match_count
	deck_lifecycle_debug["screen_acquisition_missing_count"] = _deck_acquisition_private_receipt_missing_count
	deck_lifecycle_debug["screen_deferred_count"] = _deferred_deck_lifecycle_receipts.size()
	var combat_animation_director_debug := {}
	if (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method(
			"animation_debug_snapshot"
		)
	):
		combat_animation_director_debug = (
			_presentation_animation_director.call(
				"animation_debug_snapshot"
			) as Dictionary
		).duplicate(true)
	var commercial_audio_debug := {}
	if (
		is_instance_valid(_commercial_audio_presentation_host)
		and _commercial_audio_presentation_host.has_method("debug_snapshot")
	):
		commercial_audio_debug = (
			_commercial_audio_presentation_host.call("debug_snapshot")
			as Dictionary
		).duplicate(true)
	return {
		"schema": "V075SampleGameScreenCombatDebugV1",
		"ruleset_id": V075_RULESET_ID,
		"viewer_player_id_present": not _viewer_player_id.is_empty(),
		"projection_count": _combat_projection_count,
		"receipt_count": _combat_receipt_count,
		"receipt_applied_count": _combat_receipt_applied_count,
		"receipt_duplicate_count": _combat_receipt_duplicate_count,
		"receipt_rejected_count": _combat_receipt_rejected_count,
		"presentation_source_mode": _presentation_source_mode,
		"presentation_shared_consumer_count": int(
			_presentation_source_mode == PRESENTATION_SOURCE_RUNTIME_SHARED
			and is_instance_valid(_presentation_consumer)
		),
		"presentation_local_preview_consumer_count": int(
			_presentation_source_mode == PRESENTATION_SOURCE_ISOLATED_PREVIEW
			and is_instance_valid(_presentation_consumer)
		),
		"presentation_source_bind_count":
			_presentation_source_bind_count,
		"presentation_local_preview_creation_count":
			_presentation_local_preview_creation_count,
		"presentation_suppressed_duplicate_consume_count":
			_presentation_suppressed_duplicate_consume_count,
		"presentation_signal_connection_count": int(
			_presentation_signal_is_connected()
		),
		"presentation_consumer_instance_id": (
			_presentation_consumer.get_instance_id()
			if is_instance_valid(_presentation_consumer)
			else 0
		),
		"presentation_runtime_owner_instance_id": (
			_presentation_consumer_owner.get_instance_id()
			if is_instance_valid(_presentation_consumer_owner)
			else 0
		),
		"presentation_shared_identity_green":
			_presentation_source_identity_green(),
		"combat_animation_director": combat_animation_director_debug,
		"card_table_presentation": (
			card_table_presentation_debug_snapshot()
		),
		"commercial_audio": commercial_audio_debug,
		"commercial_audio_director_bind_count": (
			_commercial_audio_director_bind_count
		),
		"presentation_settings": (
			_presentation_settings_snapshot.duplicate(true)
		),
		"presentation_settings_apply_count": (
			_presentation_settings_apply_count
		),
		"presentation_settings_rejection_count": (
			_presentation_settings_rejection_count
		),
		"presentation_settings_last_reason": (
			_presentation_settings_last_reason
		),
		"presentation_settings_consumers": (
			_presentation_settings_consumer_status.duplicate(true)
		),
		"presentation_settings_consumer_count": _true_value_count(
			_presentation_settings_consumer_status
		),
		"presentation_settings_owner_count": 0,
		"production_ui_instant_test_mode_reachable": false,
		"combat_animation_supported_event_count": (
			COMBAT_ANIMATION_CUE_BINDINGS.size()
		),
		"combat_animation_active_receipt_count": (
			_combat_animation_active_receipts.size()
		),
		"combat_animation_envelope_count": (
			_combat_animation_envelope_count
		),
		"combat_animation_envelope_rejection_count": (
			_combat_animation_envelope_rejection_count
		),
		"combat_animation_director_queue_count": (
			_combat_animation_director_queue_count
		),
		"combat_animation_director_rejection_count": (
			_combat_animation_director_rejection_count
		),
		"combat_animation_director_finish_count": (
			_combat_animation_director_finish_count
		),
		"combat_animation_director_finish_missing_count": (
			_combat_animation_director_finish_missing_count
		),
		"combat_animation_surface_applied_count": (
			_combat_animation_surface_applied_count
		),
		"combat_animation_surface_rejection_count": (
			_combat_animation_surface_rejection_count
		),
		"combat_animation_terminal_rejection_count": (
			_combat_animation_terminal_rejection_count
		),
		"combat_animation_privacy_rejection_count": (
			_combat_animation_privacy_rejection_count
		),
		"combat_animation_anchor_projection_count": (
			_combat_animation_anchor_projection_count
		),
		"combat_animation_anchor_missing_count": (
			_combat_animation_anchor_missing_count
		),
		"combat_animation_sanitized_field_count": (
			_combat_animation_sanitized_field_count
		),
		"combat_animation_finish_evidence_count": (
			_combat_animation_finish_evidence_count
		),
		"combat_animation_last_rejection_reason": (
			_combat_animation_last_rejection_reason
		),
		"combat_animation_last_envelope": (
			_combat_animation_last_envelope.duplicate(true)
		),
		"private_skill_intent_count": _combat_private_intent_count,
		"private_skill_submission_pending": _private_pending,
		"military_submission_pending": not _military_pending_id.is_empty(),
		"military_intent_count": _combat_military_intent_count,
		"last_intent_kind": _last_combat_intent_kind,
		"terminal_phase": _combat_terminal_phase,
		"surface_visible": (
			_combat_surface.visible
			if is_instance_valid(_combat_surface)
			else false
		),
		"overlay_visible": (
			_combat_overlay.visible
			if is_instance_valid(_combat_overlay)
			else false
		),
		"overlay_collapsed": _combat_collapsed,
		"layout_mode": _combat_layout_mode,
		"combat_layout": _combat_layout_snapshot.duplicate(true),
		"combat_panel_anchor": str(
			_combat_layout_snapshot.get("panel_anchor", "")
		),
		"combat_primary_planet_occlusion_count": int(
			_combat_layout_snapshot.get(
				"primary_planet_occlusion_count",
				0
			)
		),
		"combat_planet_right_half_occlusion_count": int(
			_combat_layout_snapshot.get(
				"planet_right_half_occlusion_count",
				0
			)
		),
		"combat_map_projection_apply_count":
			_combat_map_projection_apply_count,
		"combat_map_cue_apply_count": _combat_map_cue_apply_count,
		"combat_map_cue_history_count": _combat_map_cues.size(),
		"combat_map_marker_count": _combat_map_marker_count,
		"combat_map_trail_count": _combat_map_trail_count,
		"combat_map_effect_count": _combat_map_effect_count,
		"combat_map_callout_count": _combat_map_callout_count,
		"resolution_screen_link": _resolution_screen_link_debug_snapshot(),
		"facility_animation": {
			"active_receipt_count": _facility_animation_active_receipts.size(),
			"last_envelope": _facility_animation_last_envelope.duplicate(true),
			"envelope_count": _facility_animation_envelope_count,
			"director_queue_count": _facility_animation_director_queue_count,
			"director_rejection_count": _facility_animation_director_rejection_count,
			"director_finish_count": _facility_animation_director_finish_count,
			"director_finish_missing_count": _facility_animation_director_finish_missing_count,
			"map_extended_request_count": _facility_animation_map_extended_request_count,
			"map_legacy_fallback_count": _facility_animation_map_legacy_fallback_count,
			"map_rejection_count": _facility_animation_map_rejection_count,
			"map_finish_signal_count": _facility_animation_map_finish_signal_count,
			"expiry_fallback_finish_count": _facility_animation_expiry_fallback_finish_count,
			"anchor_projection_count": _facility_animation_anchor_projection_count,
			"anchor_missing_count": _facility_animation_anchor_missing_count,
			"last_rejection_reason": _facility_animation_last_rejection_reason,
			"exact_once": true,
		},
		"track_animation": {
			"active_receipt_count": _track_animation_active_receipts.size(),
			"authority_receipt_count": _track_animation_authority_receipt_count,
			"last_envelope": _track_animation_last_envelope.duplicate(true),
			"last_finish_evidence": _track_animation_last_finish_evidence.duplicate(true),
			"envelope_count": _track_animation_envelope_count,
			"director_queue_count": _track_animation_director_queue_count,
			"director_rejection_count": _track_animation_director_rejection_count,
			"director_finish_count": _track_animation_director_finish_count,
			"director_finish_missing_count": _track_animation_director_finish_missing_count,
			"settle_signal_count": _track_animation_settle_signal_count,
			"coalesced_finish_count": _track_animation_coalesced_finish_count,
			"anchor_projection_count": _track_animation_anchor_projection_count,
			"anchor_missing_count": _track_animation_anchor_missing_count,
			"last_rejection_reason": _track_animation_last_rejection_reason,
			"exact_once": true,
		},
		"central_public_arrangement_refresh_count": (
			_central_public_arrangement_refresh_count
		),
		"central_public_arrangement_hover_count": (
			_central_public_arrangement_hover_count
		),
		"central_public_arrangement_private_projection_violation_count": (
			_central_public_arrangement_private_projection_violation_count
		),
		"public_arrangement": arrangement_debug,
		"deck_lifecycle_presentation": deck_lifecycle_debug,
		"deck_lifecycle_receipt_fingerprint_count": (
			_deck_lifecycle_receipt_fingerprints.size()
		),
		"deck_lifecycle_duplicate_count": _deck_lifecycle_duplicate_count,
		"deck_lifecycle_collision_count": _deck_lifecycle_collision_count,
		"deck_lifecycle_rejection_count": _deck_lifecycle_rejection_count,
		"deck_lifecycle_last_rejection_reason": _deck_lifecycle_last_rejection_reason,
		"deck_lifecycle_started_receipt_count": _deck_lifecycle_started_receipt_count,
		"deck_lifecycle_finished_receipt_count": _deck_lifecycle_finished_receipt_count,
		"deck_lifecycle_director_queue_count": _deck_lifecycle_director_queue_count,
		"deck_lifecycle_director_finish_count": _deck_lifecycle_director_finish_count,
		"deck_acquisition_private_receipt_match_count": (
			_deck_acquisition_private_receipt_match_count
		),
		"pending_deck_acquisition_count": (
			_pending_deck_acquisition_contexts.size()
		),
		"deck_acquisition_private_receipt_missing_count": (
			_deck_acquisition_private_receipt_missing_count
		),
		"deck_acquisition_pending_cancel_count": (
			_deck_acquisition_pending_cancel_count
		),
		"deferred_deck_lifecycle_receipt_count": (
			_deferred_deck_lifecycle_receipts.size()
		),
		"pending_deck_discard_receipt_count": (
			_pending_deck_discard_receipts.size()
		),
		"deck_discard_receipt_flush_count": (
			_deck_discard_receipt_flush_count
		),
		"central_card_drop_count": _central_card_drop_count,
		"central_card_drop_submission_count": _central_card_drop_submission_count,
		"central_card_drop_rejection_count": _central_card_drop_rejection_count,
		"manual_drag_start_count": _manual_drag_start_count,
		"manual_drag_drop_count": _manual_drag_drop_count,
		"manual_drag_rejection_count": _manual_drag_rejection_count,
		"card_transition_source_rect_capture_count": _card_transition_source_rect_capture_count,
		"card_transition_source_rect_missing_count": _card_transition_source_rect_missing_count,
		"human_playability": {
			"schema": "V076HumanPlayabilityScreenDebugV1",
			"main_table_single_viewport": true,
			"main_table_vertical_split_count": find_children(
				"*", "VSplitContainer", true, false
			).size(),
			"main_table_drag_splitter_count": 0,
			"main_table_root_vertical_scroll_count": int(
				($RootMargin as ScrollContainer).vertical_scroll_mode
					!= ScrollContainer.SCROLL_MODE_DISABLED
			),
			"sushi_track_visible_slot_count": _track_ui_render_capacity,
			"current_hand_visible": _hand_rail.is_visible_in_tree(),
			"direct_action_tray_visible": _combat_overlay.is_visible_in_tree(),
			"asset_pool_visible": _asset_rail.is_visible_in_tree(),
			"primary_action_button_visible": (
				_current_action_confirm_button.is_visible_in_tree()
			),
			"current_action_mode": _current_action_mode,
			"track_card_activation_count": _track_card_activation_count,
			"hand_card_activation_count": _hand_card_activation_count,
			"action_submission_pending": _action_submission_pending,
			"public_action_feed_visible": (
				_public_action_feed_panel.is_visible_in_tree()
			),
			"current_action_banner_visible": (
				_current_action_banner.is_visible_in_tree()
			),
			"public_action_feed_visible_count": _public_action_feed_visible_count,
			"blank_public_action_count": _blank_public_action_count,
			"action_feed_duplicate_entry_count": 0,
			"action_feed_duplicate_suppression_count": (
				_action_feed_duplicate_entry_count
			),
			"action_feedback_p95_ms": _action_feedback_p95_ms(),
			"pacing_multiplier": _pacing_multiplier,
			"effective_pacing_multiplier": int(_pacing_state.get(
				"effective_multiplier",
				_pacing_multiplier
			)),
			"visible_submission_seconds_remaining": _submission_remaining,
			# The four typed pace intents remain available to headless/CI probes,
			# but their production presentation surface is retired from the human
			# candidate. Keep both facts explicit so a readiness receipt cannot
			# mistake test-only capability for a visible player control.
			"pace_control_mode_count": 4,
			"visible_pace_control_count": 0,
			"developer_pace_control_ui_reachable": false,
			"default_playtest_pace": 1,
			"coach_pacing_gate_active": _coach_pacing_gate_active,
			"coach_pacing_saved_multiplier": _coach_pacing_saved_multiplier,
			"coach_pacing_restore_multiplier": _coach_pacing_restore_multiplier,
			"coach_pacing_gate_apply_count": _coach_pacing_gate_apply_count,
			"coach_pacing_gate_restore_count": _coach_pacing_gate_restore_count,
			"coach_pacing_request_pending": _coach_pacing_request_pending,
			"coach_close_fence_active": _coach_close_fence_active,
			"coach_close_fence_generation": _coach_close_fence_generation,
			"coach_close_fence_skipped_refresh_count": _coach_close_fence_skipped_refresh_count,
			"mandatory_card_drag_count": _central_card_drop_submission_count,
			"manual_drag_start_count": _manual_drag_start_count,
			"manual_drag_drop_count": _manual_drag_drop_count,
			"manual_drag_rejection_count": _manual_drag_rejection_count,
			"card_transition_source_rect_capture_count": _card_transition_source_rect_capture_count,
			"card_transition_source_rect_missing_count": _card_transition_source_rect_missing_count,
			"public_batch_direct_action_entry_count": (
				_central_public_action_arrangement.call(
					"arrangement_debug_snapshot"
				) as Dictionary
			).get("last_public_entry_count", 0)
			if is_instance_valid(_central_public_action_arrangement)
			else 0,
			"shared_sushi_track_direct_action_resolution_count": (
				_v075_snapshot.get(
					"v076_public_action_arrangement",
					{}
				) as Dictionary
			).get("entries", []).size(),
			"private_information_violation_count": 0,
			"direct_hand_injection_count": 0,
			"direct_discard_injection_count": 0,
			"direct_asset_mutation_count": 0,
			"single_viewport_layout": (
				_single_viewport_layout_snapshot.duplicate(true)
			),
			"hand_control_inventory": hand_control_debug,
			"hand_duplicate_instance_control_count": int(hand_control_debug.get(
				"hand_duplicate_instance_control_count",
				0
			)),
			"hand_unexpected_control_overlap_count": int(hand_control_debug.get(
				"hand_unexpected_control_overlap_count",
				0
			)),
			"animation_clone_inside_hand_container_count": int(hand_control_debug.get(
				"animation_clone_inside_hand_container_count",
				0
			)),
			"stale_hand_control_after_commit_count": int(hand_control_debug.get(
				"stale_hand_control_after_commit_count",
				0
			)),
		},
		"presentation": presentation_debug,
		"surface": surface_debug,
		"application_flow_bound": is_instance_valid(_v075_flow),
		"special_support_placeholder_count": 0,
		"presentation_gameplay_mutation_count": 0,
		"presentation_rng_draw_delta": 0,
		"gameplay_mutation_count": 0,
		"rng_draw_delta": 0,
		# Preserve the inherited map-input diagnostics on the V075 wrapper.  The
		# target resolver remains owned by the existing V074/V075 runtime; these
		# counters are a read-only projection used by real-pointer evidence.
		"selected_region_id": _selected_region_id,
		"map_region_selection_count": _map_region_selection_count,
		"map_target_binding_count": _map_target_binding_count,
		"map_illegal_target_reject_count": _map_illegal_target_reject_count,
		"region_popup_opened_from_map": _map_region_popup_opened,
	}


func debug_snapshot() -> Dictionary:
	_ensure_acceptance_state_current()
	return combat_debug_snapshot()


func _bind_presentation_source(flow: Node) -> void:
	_release_presentation_source()
	var runtime_binding := _runtime_presentation_binding(flow)
	var runtime_owner := runtime_binding.get("owner") as Node
	var runtime_consumer := runtime_binding.get("consumer") as Node
	if is_instance_valid(runtime_owner):
		_presentation_consumer_owner = runtime_owner
		if not is_instance_valid(runtime_consumer):
			_presentation_source_mode = PRESENTATION_SOURCE_RUNTIME_MISSING
			return
		_presentation_consumer = runtime_consumer
		_presentation_source_mode = PRESENTATION_SOURCE_RUNTIME_SHARED
		_presentation_source_bind_count += 1
		_connect_presentation_signal()
		return
	if not _is_isolated_preview_flow(flow):
		_presentation_source_mode = PRESENTATION_SOURCE_RUNTIME_MISSING
		return
	_presentation_consumer = PresentationConsumer.new()
	_presentation_consumer.name = (
		"V075IsolatedPreviewPresentationConsumer"
	)
	add_child(_presentation_consumer)
	_presentation_source_mode = PRESENTATION_SOURCE_ISOLATED_PREVIEW
	_presentation_local_preview_creation_count += 1
	_connect_presentation_signal()


func _release_presentation_source() -> void:
	var previous_consumer := _presentation_consumer
	var previous_mode := _presentation_source_mode
	var previous_cue_source := _presentation_cue_source
	var previous_cue_signal := _presentation_cue_signal_name
	var cue_callback := Callable(self, "_on_presentation_cue_ready")
	if (
		is_instance_valid(previous_cue_source)
		and not previous_cue_signal.is_empty()
		and previous_cue_source.has_signal(previous_cue_signal)
		and previous_cue_source.is_connected(previous_cue_signal, cue_callback)
	):
		previous_cue_source.disconnect(previous_cue_signal, cue_callback)
	if (
		previous_mode == PRESENTATION_SOURCE_ISOLATED_PREVIEW
		and is_instance_valid(previous_consumer)
		and previous_consumer.get_parent() == self
	):
		previous_consumer.queue_free()
	_presentation_consumer = null
	_presentation_consumer_owner = null
	_presentation_cue_source = null
	_presentation_cue_signal_name = ""
	_presentation_signal_connected = false
	_presentation_source_mode = PRESENTATION_SOURCE_UNBOUND


func _connect_presentation_signal() -> void:
	if (
		not is_instance_valid(_presentation_consumer)
		or not _presentation_consumer.has_signal("presentation_cue_ready")
	):
		return
	var cue_source: Node = _presentation_consumer
	var cue_signal: String = "presentation_cue_ready"
	if _presentation_source_mode == PRESENTATION_SOURCE_RUNTIME_SHARED:
		# A runtime consumer's outward cue cannot bypass the formal Flow FIFO.
		# The Owner/consumer identity checks below remain the original checks.
		if not is_instance_valid(_v075_flow) or not _v075_flow.has_signal("combat_presentation_cue_ready"):
			return
		cue_source = _v075_flow
		cue_signal = "combat_presentation_cue_ready"
	elif _presentation_source_mode != PRESENTATION_SOURCE_ISOLATED_PREVIEW:
		return
	_presentation_cue_source = cue_source
	_presentation_cue_signal_name = cue_signal
	var cue_callback := Callable(self, "_on_presentation_cue_ready")
	if not cue_source.is_connected(cue_signal, cue_callback):
		cue_source.connect(cue_signal, cue_callback)
	_presentation_signal_connected = cue_source.is_connected(cue_signal, cue_callback)


func _runtime_presentation_binding(flow: Node) -> Dictionary:
	if not is_instance_valid(flow):
		return {}
	var pending: Array[Node] = [flow]
	var cursor := 0
	while cursor < pending.size():
		var candidate := pending[cursor]
		cursor += 1
		if candidate.has_method("combat_presentation_consumer"):
			var consumer_variant: Variant = candidate.call(
				"combat_presentation_consumer"
			)
			return {
				"owner": candidate,
				"consumer": (
					consumer_variant as Node
					if consumer_variant is Node
					else null
				),
			}
		for child_variant in candidate.get_children():
			if child_variant is Node:
				pending.append(child_variant as Node)
	return {}


func _is_isolated_preview_flow(flow: Node) -> bool:
	if not is_instance_valid(flow):
		return false
	if bool(flow.get_meta("v075_isolated_preview_flow", false)):
		return true
	if (
		flow.has_method("local_snapshot")
		or flow.has_method("capability_snapshot")
		or flow.has_method("planet_map_view_payload")
	):
		return false
	var flow_script: Variant = flow.get_script()
	if flow_script is Script:
		var script_path := (flow_script as Script).resource_path
		if (
			script_path.begins_with("res://tests/")
			or script_path.begins_with("res://scripts/tools/")
		):
			return true
	return flow.has_method("issue_intent")


func _presentation_signal_is_connected() -> bool:
	if (
		not _presentation_signal_connected
		or not is_instance_valid(_presentation_consumer)
		or not _presentation_consumer.has_signal("presentation_cue_ready")
		or not is_instance_valid(_presentation_cue_source)
		or _presentation_cue_signal_name.is_empty()
		or not _presentation_cue_source.has_signal(_presentation_cue_signal_name)
	):
		return false
	if _presentation_source_mode == PRESENTATION_SOURCE_RUNTIME_SHARED:
		if _presentation_cue_source != _v075_flow or _presentation_cue_signal_name != "combat_presentation_cue_ready":
			return false
	elif _presentation_source_mode == PRESENTATION_SOURCE_ISOLATED_PREVIEW:
		if _presentation_cue_source != _presentation_consumer or _presentation_cue_signal_name != "presentation_cue_ready":
			return false
	else:
		return false
	return _presentation_cue_source.is_connected(
		_presentation_cue_signal_name,
		Callable(self, "_on_presentation_cue_ready")
	)


func _presentation_source_identity_green() -> bool:
	if (
		_presentation_source_mode != PRESENTATION_SOURCE_RUNTIME_SHARED
		or not is_instance_valid(_presentation_consumer_owner)
		or not is_instance_valid(_presentation_consumer)
		or not _presentation_consumer_owner.has_method(
			"combat_presentation_consumer"
		)
	):
		return false
	return (
		_presentation_consumer_owner.call(
			"combat_presentation_consumer"
		) == _presentation_consumer
	)


func _acceptance_application_debug_snapshot() -> Dictionary:
	if _v076_acceptance_debug_scope_active:
		return _v076_acceptance_debug_scope_snapshot
	return super._acceptance_application_debug_snapshot()


func _update_acceptance_state() -> void:
	_v076_acceptance_state_dirty = true
	if _coach_close_fence_active:
		_coach_close_fence_skipped_refresh_count += 1
		return
	if _v076_acceptance_refresh_suppressed:
		return


func _ensure_acceptance_state_current() -> void:
	if (
		_v076_acceptance_refresh_active
		or _coach_close_fence_active
		or _v076_acceptance_refresh_suppressed
	):
		return
	_refresh_acceptance_state()


func acceptance_snapshot() -> Dictionary:
	# Explicit reads retain the complete current audit. Existing close/suppression
	# guards keep the previous diagnostic state visible until they are released.
	return acceptance_state.duplicate(true)


func _refresh_acceptance_state() -> void:
	if _v076_acceptance_refresh_active:
		return
	if _coach_close_fence_active:
		_coach_close_fence_skipped_refresh_count += 1
		return
	if _v076_acceptance_refresh_suppressed:
		return
	_v076_acceptance_refresh_active = true
	var audit_started_usec := Time.get_ticks_usec()
	# All inherited and terminal checks in this synchronous audit observe one
	# composition read. Do not carry it across a snapshot, receipt, cue, or frame.
	var previous_debug_scope_active := _v076_acceptance_debug_scope_active
	var previous_debug_scope_snapshot := _v076_acceptance_debug_scope_snapshot
	if not previous_debug_scope_active:
		_v076_acceptance_debug_scope_snapshot = (
			_flow.call("presentation_acceptance_observer_snapshot") as Dictionary
			if is_instance_valid(_flow) and _flow.has_method(
				"presentation_acceptance_observer_snapshot"
			)
			else super._acceptance_application_debug_snapshot()
		)
	_v076_acceptance_debug_scope_active = true
	super._update_acceptance_state()
	acceptance_state["schema"] = "V075SampleAcceptanceStateV1"
	acceptance_state["ruleset_id"] = V075_RULESET_ID
	acceptance_state["combat_wrapper"] = combat_debug_snapshot()
	acceptance_state["combat_direct_runtime_owner_count"] = 0
	acceptance_state["combat_direct_rng_owner_count"] = 0
	acceptance_state["runtime_acceptance_debug"] = (
		_runtime_acceptance_debug_snapshot()
		if bool(acceptance_state.get("match_completed", false))
		else {}
	)
	_v076_acceptance_debug_scope_active = previous_debug_scope_active
	_v076_acceptance_debug_scope_snapshot = previous_debug_scope_snapshot
	_combat_ui_acceptance_last_usec = Time.get_ticks_usec() - audit_started_usec
	_combat_ui_acceptance_call_count += 1
	_combat_ui_acceptance_total_usec += _combat_ui_acceptance_last_usec
	_combat_ui_acceptance_max_usec = maxi(_combat_ui_acceptance_max_usec, _combat_ui_acceptance_last_usec)
	_v076_acceptance_state_dirty = false
	_v076_acceptance_refresh_active = false


func combat_ui_performance_snapshot() -> Dictionary:
	# Read-only timing for the combat frame comparison. No authority/RNG state.
	return {"acceptance_call_count": _combat_ui_acceptance_call_count,
		"acceptance_total_msec": float(_combat_ui_acceptance_total_usec) / 1000.0,
		"acceptance_last_msec": float(_combat_ui_acceptance_last_usec) / 1000.0,
		"acceptance_max_msec": float(_combat_ui_acceptance_max_usec) / 1000.0}


func _runtime_acceptance_debug_snapshot() -> Dictionary:
	if (
		not is_instance_valid(_v075_flow)
		or not _v075_flow.has_method("debug_snapshot")
	):
		return {}
	# Production binding gives both aliases the same Flow. Preserve the live
	# source-specific behavior for any independently bound preview/debug caller.
	var composition_variant: Variant = (
		_acceptance_application_debug_snapshot()
		if _v075_flow == _flow
		else _v075_flow.call("debug_snapshot")
	)
	if not (composition_variant is Dictionary):
		return {}
	var composition_debug := composition_variant as Dictionary
	if (
		not _has_string_fields(
			composition_debug,
			["schema", "ruleset_id"]
		)
		or composition_debug["schema"]
			!= "V075RuntimeCompositionDebugV1"
		or composition_debug["ruleset_id"] != V075_RULESET_ID
		or not _has_dictionary_fields(composition_debug, ["runtime"])
	):
		return {}
	var runtime_debug := composition_debug["runtime"] as Dictionary
	if (
		not _has_string_fields(runtime_debug, ["ruleset_id", "phase"])
		or runtime_debug["ruleset_id"] != V075_RULESET_ID
		or runtime_debug["phase"] != "settled"
		or not _has_dictionary_fields(
			runtime_debug,
			[
				"combat",
				"facility_effect_integrity",
				"combat_presentation",
				"combat_telemetry",
			]
		)
		or not _has_nonnegative_int_fields(
			runtime_debug,
			[
				"facility_combat_damage_receipt_count",
				"combat_public_receipt_count",
				"final_settlement_count",
				"duplicate_settlement_count",
				"final_settlement_public_log_count",
				"final_settlement_presentation_count",
				"runtime_error_count",
				"hidden_info_violation_count",
				"combat_telemetry_hidden_field_count",
				"combat_telemetry_gameplay_owner_count",
				"combat_telemetry_rng_owner_count",
				"combat_telemetry_world_mutation_count",
				"invalid_action_count",
				"ai_combat_invalid_target_count",
				"nonfinite_count",
			]
		)
	):
		return {}
	var combat_debug := runtime_debug["combat"] as Dictionary
	if (
		not _has_dictionary_fields(
			combat_debug,
			[
				"monster_card_mode_counts",
				"combat_effect_integrity",
				"combat_receipt_integrity",
			]
		)
		or not _has_nonnegative_int_fields(
			combat_debug,
			[
				"monster_private_skill_commit_count",
				"monster_trample_region_receipt_count",
				"military_region_assault_count",
				"military_monster_assault_count",
				"runtime_error_count",
				"combat_duplicate_effect_count",
			]
		)
	):
		return {}
	var monster_modes := (
		combat_debug["monster_card_mode_counts"] as Dictionary
	)
	var effect_integrity := (
		combat_debug["combat_effect_integrity"] as Dictionary
	)
	var receipt_integrity := (
		combat_debug["combat_receipt_integrity"] as Dictionary
	)
	var facility_integrity := (
		runtime_debug["facility_effect_integrity"] as Dictionary
	)
	var presentation_debug := (
		runtime_debug["combat_presentation"] as Dictionary
	)
	var telemetry_debug := (
		runtime_debug["combat_telemetry"] as Dictionary
	)
	if (
		not _has_nonnegative_int_fields(
			monster_modes,
			MONSTER_CARD_MODES
		)
		or not _has_boolean_fields(effect_integrity, ["green"])
		or not _has_nonnegative_int_fields(
			effect_integrity,
			["violation_count"]
		)
		or not _has_boolean_fields(receipt_integrity, ["green"])
		or not _has_boolean_fields(facility_integrity, ["green"])
		or not _has_nonnegative_int_fields(
			presentation_debug,
			[
				"applied_receipt_count",
				"duplicate_receipt_count",
				"collision_receipt_count",
				"rejected_receipt_count",
				"presentation_gameplay_mutation_count",
				"presentation_rng_draw_delta",
			]
		)
		or not _has_string_fields(
			telemetry_debug,
			["schema", "ruleset_id"]
		)
		or telemetry_debug["schema"]
			!= "V075CombatTelemetryServiceDebugV1"
		or telemetry_debug["ruleset_id"] != V075_RULESET_ID
		or not _has_nonnegative_int_fields(
			telemetry_debug,
			[
				"hidden_input_field_count",
				"opponent_skill_definition_input_count",
				"opponent_skill_target_input_count",
				"opponent_skill_cooldown_input_count",
				"instant_sequence_input_count",
				"warehouse_private_stock_input_count",
				"ai_private_plan_input_count",
				"stored_hidden_field_count",
				"gameplay_owner_count",
				"rng_owner_count",
				"world_mutation_count",
			]
		)
	):
		return {}
	# Keep the public acceptance surface to scalar counters and integrity verdicts.
	# Runtime IDs, receipts, validation state, and presentation payloads stay private.
	return {
		"schema": "V075RuntimeAcceptanceDebugV1",
		"ruleset_id": runtime_debug["ruleset_id"],
		"phase": runtime_debug["phase"],
		"combat": {
			"monster_card_mode_counts": {
				"DEPLOY_NEW": monster_modes["DEPLOY_NEW"],
				"REFRESH_EXISTING": monster_modes["REFRESH_EXISTING"],
				"UPGRADE_EXISTING": monster_modes["UPGRADE_EXISTING"],
				"REPLACE_EXISTING": monster_modes["REPLACE_EXISTING"],
			},
			"monster_private_skill_commit_count": (
				combat_debug["monster_private_skill_commit_count"]
			),
			"monster_trample_region_receipt_count": (
				combat_debug["monster_trample_region_receipt_count"]
			),
			"military_region_assault_count": (
				combat_debug["military_region_assault_count"]
			),
			"military_monster_assault_count": (
				combat_debug["military_monster_assault_count"]
			),
			"runtime_error_count": combat_debug["runtime_error_count"],
			"combat_duplicate_effect_count": (
				combat_debug["combat_duplicate_effect_count"]
			),
			"combat_effect_integrity": {
				"green": effect_integrity["green"],
				"violation_count": effect_integrity["violation_count"],
			},
			"combat_receipt_integrity": {
				"green": receipt_integrity["green"],
			},
		},
		"facility_combat_damage_receipt_count": (
			runtime_debug["facility_combat_damage_receipt_count"]
		),
		"facility_effect_integrity": {
			"green": facility_integrity["green"],
		},
		"combat_presentation": {
			"applied_receipt_count": (
				presentation_debug["applied_receipt_count"]
			),
			"duplicate_receipt_count": (
				presentation_debug["duplicate_receipt_count"]
			),
			"collision_receipt_count": (
				presentation_debug["collision_receipt_count"]
			),
			"rejected_receipt_count": (
				presentation_debug["rejected_receipt_count"]
			),
			"presentation_gameplay_mutation_count": (
				presentation_debug["presentation_gameplay_mutation_count"]
			),
			"presentation_rng_draw_delta": (
				presentation_debug["presentation_rng_draw_delta"]
			),
		},
		"combat_public_receipt_count": (
			runtime_debug["combat_public_receipt_count"]
		),
		"final_settlement_count": runtime_debug["final_settlement_count"],
		"duplicate_settlement_count": (
			runtime_debug["duplicate_settlement_count"]
		),
		"final_settlement_public_log_count": (
			runtime_debug["final_settlement_public_log_count"]
		),
		"final_settlement_presentation_count": (
			runtime_debug["final_settlement_presentation_count"]
		),
		"runtime_error_count": runtime_debug["runtime_error_count"],
		"hidden_info_violation_count": (
			runtime_debug["hidden_info_violation_count"]
		),
		"combat_telemetry": {
			"schema": telemetry_debug["schema"],
			"ruleset_id": telemetry_debug["ruleset_id"],
			"hidden_input_field_count": (
				telemetry_debug["hidden_input_field_count"]
			),
			"opponent_skill_definition_input_count": (
				telemetry_debug["opponent_skill_definition_input_count"]
			),
			"opponent_skill_target_input_count": (
				telemetry_debug["opponent_skill_target_input_count"]
			),
			"opponent_skill_cooldown_input_count": (
				telemetry_debug["opponent_skill_cooldown_input_count"]
			),
			"instant_sequence_input_count": (
				telemetry_debug["instant_sequence_input_count"]
			),
			"warehouse_private_stock_input_count": (
				telemetry_debug["warehouse_private_stock_input_count"]
			),
			"ai_private_plan_input_count": (
				telemetry_debug["ai_private_plan_input_count"]
			),
			"stored_hidden_field_count": (
				telemetry_debug["stored_hidden_field_count"]
			),
			"gameplay_owner_count": telemetry_debug["gameplay_owner_count"],
			"rng_owner_count": telemetry_debug["rng_owner_count"],
			"world_mutation_count": telemetry_debug["world_mutation_count"],
		},
		"combat_telemetry_hidden_field_count": (
			runtime_debug["combat_telemetry_hidden_field_count"]
		),
		"combat_telemetry_gameplay_owner_count": (
			runtime_debug["combat_telemetry_gameplay_owner_count"]
		),
		"combat_telemetry_rng_owner_count": (
			runtime_debug["combat_telemetry_rng_owner_count"]
		),
		"combat_telemetry_world_mutation_count": (
			runtime_debug["combat_telemetry_world_mutation_count"]
		),
		"invalid_action_count": runtime_debug["invalid_action_count"],
		"ai_combat_invalid_target_count": (
			runtime_debug["ai_combat_invalid_target_count"]
		),
		"nonfinite_count": runtime_debug["nonfinite_count"],
	}


func _has_dictionary_fields(source: Dictionary, fields: Array) -> bool:
	for field_variant in fields:
		if not (field_variant is String):
			return false
		if (
			not source.has(field_variant)
			or not (source.get(field_variant) is Dictionary)
		):
			return false
	return true


func _has_string_fields(source: Dictionary, fields: Array) -> bool:
	for field_variant in fields:
		if not (field_variant is String):
			return false
		if (
			not source.has(field_variant)
			or not (source.get(field_variant) is String)
		):
			return false
	return true


func _has_boolean_fields(source: Dictionary, fields: Array) -> bool:
	for field_variant in fields:
		if not (field_variant is String):
			return false
		if (
			not source.has(field_variant)
			or not (source.get(field_variant) is bool)
		):
			return false
	return true


func _has_nonnegative_int_fields(source: Dictionary, fields: Array) -> bool:
	for field_variant in fields:
		if not (field_variant is String):
			return false
		if not source.has(field_variant):
			return false
		var value: Variant = source.get(field_variant)
		if not (value is int) or value < 0:
			return false
	return true


func _on_presentation_cue_ready(cue: Dictionary) -> void:
	if _is_combat_terminal():
		_combat_animation_terminal_rejection_count += 1
		_combat_animation_envelope_rejection_count += 1
		_combat_animation_last_rejection_reason = (
			"combat_animation_terminal_quiescent"
		)
		return
	if cue.get("event_kind") == "facility_combat_damaged" and _collect_trample_map_damage(cue):
		if not _trample_map_sync_pending:
			_trample_map_sync_pending = true
			_sync_pending_trample_map.call_deferred()
		return
	var request := _combat_animation_director_request(cue)
	if not bool(request.get("accepted", false)):
		_combat_animation_envelope_rejection_count += 1
		_combat_animation_last_rejection_reason = str(request.get(
			"reason_code",
			"combat_animation_envelope_invalid"
		))
		if bool(request.get("privacy_rejected", false)):
			_combat_animation_privacy_rejection_count += 1
		return
	var envelope := request.get("envelope", {}) as Dictionary
	var projection := request.get("projection", {}) as Dictionary
	_combat_animation_envelope_count += 1
	_combat_animation_last_envelope = envelope.duplicate(true)
	if (
		not is_instance_valid(_presentation_animation_director)
		or not _presentation_animation_director.has_method(
			"enqueue_receipt"
		)
	):
		_combat_animation_director_rejection_count += 1
		_combat_animation_last_rejection_reason = (
			"combat_animation_director_missing"
		)
		return
	var queued_animation_cue := _presentation_animation_director.call(
		"enqueue_receipt",
		envelope.duplicate(true),
		projection.duplicate(true)
	) as Dictionary
	if queued_animation_cue.is_empty():
		_combat_animation_director_rejection_count += 1
		_combat_animation_last_rejection_reason = (
			_combat_animation_director_rejection_reason()
		)
		return
	var receipt_id := str(envelope.get("receipt_id", ""))
	_combat_animation_active_receipts[receipt_id] = true
	_combat_animation_director_queue_count += 1
	var cue_result := {
		"applied": false,
		"reason_code": "combat_observatory_surface_missing",
	}
	if (
		is_instance_valid(_combat_surface)
		and _combat_surface.has_method("show_presentation_cue")
		and _combat_surface_accepts_animation_cue()
	):
		cue_result = _combat_surface.call(
			"show_presentation_cue",
			cue.duplicate(true),
			queued_animation_cue.duplicate(true)
		) as Dictionary
	if not bool(cue_result.get("applied", false)):
		_combat_animation_surface_rejection_count += 1
		_combat_animation_last_rejection_reason = str(cue_result.get(
			"reason_code",
			"combat_observatory_surface_rejected"
		))
		_finish_combat_animation_receipt(receipt_id)
		return
	_combat_animation_surface_applied_count += 1
	_combat_animation_last_rejection_reason = "none"
	_combat_map_cues.append(cue.duplicate(true))
	while _combat_map_cues.size() > COMBAT_MAP_CUE_HISTORY_LIMIT:
		_combat_map_cues.pop_front()
	_combat_map_cue_apply_count += 1
	_sync_combat_map_projection()
	_append_combat_public_feedback(cue)


func _collect_trample_map_damage(cue: Dictionary) -> bool:
	# This signal is emitted by the receipt consumer after identity, privacy and replay checks.
	if cue.get("schema") != "V075CombatPresentationCueV1" or cue.get("audience_scope") != "PUBLIC" or cue.get("presentation_only") != true:
		return false
	var source_id := str(cue.get("source_receipt_id", ""))
	var fact: Dictionary = cue.get("public_payload", {})
	var region := str(fact.get("region_id", ""))
	if source_id.is_empty() or region.is_empty() or not (fact.get("damage_before") is int and fact.get("damage_after") is int):
		return false
	var damage := int(fact.damage_after) - int(fact.damage_before)
	if damage <= 0 or int(fact.damage_before) < 0:
		return false
	for movement: Dictionary in _combat_map_cues:
		if movement.get("event_kind") != "monster_trample_resolved":
			continue
		var payload: Dictionary = movement.get("public_payload", {})
		if source_id not in (payload.get("facility_damage_receipt_ids", []) as Array):
			continue
		var regions: Dictionary = movement.get("map_damage_by_region", {})
		var hits: Dictionary = regions.get(region, {})
		hits[source_id] = damage
		regions[region] = hits
		movement["map_damage_by_region"] = regions
		return true
	return false


func _sync_pending_trample_map() -> void:
	if _trample_map_sync_pending:
		_trample_map_sync_pending = false
		if not _is_combat_terminal():
			_sync_combat_map_projection()


func _combat_animation_director_request(cue: Dictionary) -> Dictionary:
	if (
		str(cue.get("schema", "")) != "V075CombatPresentationCueV1"
		or str(cue.get("audience_scope", "")) != "PUBLIC"
		or not bool(cue.get("presentation_only", false))
	):
		return {
			"accepted": false,
			"reason_code": "combat_animation_public_cue_contract_invalid",
			"privacy_rejected": true,
		}
	var receipt_id := str(
		cue.get("presentation_receipt_id", "")
	).strip_edges()
	var event_kind := str(cue.get("event_kind", "")).strip_edges()
	var canonical_payload_fingerprint := str(
		cue.get("canonical_payload_fingerprint", "")
	)
	if (
		receipt_id.is_empty()
		or not PresentationReceiptIdentity.valid_sha256(
			canonical_payload_fingerprint
		)
		or not COMBAT_ANIMATION_CUE_BINDINGS.has(event_kind)
		or not (cue.get("public_payload", {}) is Dictionary)
	):
		return {
			"accepted": false,
			"reason_code": "combat_animation_event_or_identity_invalid",
			"privacy_rejected": false,
		}
	var binding := (
		COMBAT_ANIMATION_CUE_BINDINGS.get(event_kind, {}) as Dictionary
	)
	var public_payload := _combat_animation_public_payload(
		event_kind,
		cue.get("public_payload", {}) as Dictionary
	)
	var source_region_id := _combat_animation_source_region(
		event_kind,
		cue.get("public_payload", {}) as Dictionary
	)
	var target_region_id := _combat_animation_target_region(
		event_kind,
		cue.get("public_payload", {}) as Dictionary
	)
	var source_anchor := _combat_animation_region_anchor(source_region_id)
	var target_anchor := _combat_animation_region_anchor(target_region_id)
	_combat_animation_register_anchor_result(
		source_region_id,
		source_anchor
	)
	_combat_animation_register_anchor_result(
		target_region_id,
		target_anchor
	)
	var public_label := str(public_payload.get("public_summary", ""))
	if public_label.is_empty():
		public_label = _combat_map_cue_summary(event_kind, public_payload)
	if public_label.is_empty():
		public_label = _combat_map_cue_title(event_kind)
	var projection := {
		"schema": "V076CombatAnimationPublicProjectionV1",
		"audience_scope": "PUBLIC",
		"presentation_receipt_id": receipt_id,
		"event_kind": event_kind,
		"public_label": public_label,
		"asset_keys": _combat_animation_public_asset_keys(cue),
		"public_payload": public_payload,
		"source_region_id": source_region_id,
		"target_region_id": target_region_id,
		"source_anchor": source_anchor,
		"target_anchor": target_anchor,
		"presentation_only": true,
		"gameplay_mutation_count": 0,
		"rng_draw_delta": 0,
	}
	if not target_region_id.is_empty():
		var target_region_label := _combat_animation_clean_public_text(
			_region_label(target_region_id)
		)
		if not target_region_label.is_empty():
			projection["target_region_label"] = target_region_label
	if _combat_animation_private_field_count(projection) != 0:
		return {
			"accepted": false,
			"reason_code": "combat_animation_projection_private",
			"privacy_rejected": true,
		}
	# The V2 semantic fingerprint validates the incoming Consumer cue above but
	# deliberately does not cross this boundary.  Director owns the fingerprint
	# of this independent, minimal transport envelope.
	var envelope := {
		"receipt_id": receipt_id,
		"receipt_kind": str(binding.get("receipt_kind", "")),
		"cue_id": str(binding.get("cue_id", "")),
		"source_receipt_id": str(cue.get("source_receipt_id", "")),
		"source_authority_sequence": int(
			cue.get("source_authority_sequence", -1)
		),
		"presentation_ordinal": int(cue.get("presentation_ordinal", -1)),
	}
	return {
		"accepted": true,
		"reason_code": "none",
		"privacy_rejected": false,
		"envelope": envelope,
		"projection": projection,
	}


func _combat_animation_public_payload(
	event_kind: String,
	source: Dictionary
) -> Dictionary:
	var result := {}
	var allowed_fields := (
		CombatTelemetryContract.EVENT_PAYLOAD_FIELDS.get(
			event_kind,
			[]
		) as Array
	)
	for key_variant in source.keys():
		var key := str(key_variant)
		if (
			key not in CombatTelemetryContract.COMMON_PAYLOAD_FIELDS
			or key not in allowed_fields
			or _combat_animation_key_is_forbidden(key)
		):
			_combat_animation_sanitized_field_count += 1
			continue
		var value: Variant = source.get(key_variant)
		if not _combat_animation_safe_public_scalar(value):
			_combat_animation_sanitized_field_count += 1
			continue
		result[key] = _combat_animation_sanitize_public_scalar(value)
	return result


func _combat_animation_public_asset_keys(cue: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var asset_keys_variant: Variant = cue.get("asset_keys", [])
	if not (asset_keys_variant is Array):
		_combat_animation_sanitized_field_count += 1
		return result
	for value_variant in asset_keys_variant as Array:
		if not (value_variant is String or value_variant is StringName):
			_combat_animation_sanitized_field_count += 1
			continue
		var value := _combat_animation_clean_public_text(str(value_variant))
		if value.is_empty() or _combat_animation_key_is_forbidden(value):
			_combat_animation_sanitized_field_count += 1
			continue
		if value not in result:
			result.append(value)
	return result


func _combat_animation_source_region(
	event_kind: String,
	payload: Dictionary
) -> String:
	if event_kind == "military_withdrawn":
		return _combat_animation_public_region_field(
			payload,
			[
				"target_region_id",
				"destination_region_id",
				"region_id",
				"start_region_id",
			]
		)
	return _combat_animation_public_region_field(
		payload,
		[
			"start_region_id",
			"region_id",
			"target_region_id",
			"destination_region_id",
		]
	)


func _combat_animation_target_region(
	event_kind: String,
	payload: Dictionary
) -> String:
	if event_kind == "military_withdrawn":
		return _combat_animation_public_region_field(
			payload,
			[
				"start_region_id",
				"region_id",
				"destination_region_id",
				"target_region_id",
			]
		)
	if event_kind == "monster_moved":
		return _combat_animation_public_region_field(
			payload,
			[
				"destination_region_id",
				"target_region_id",
				"region_id",
				"start_region_id",
			]
		)
	return _combat_animation_public_region_field(
		payload,
		[
			"target_region_id",
			"destination_region_id",
			"region_id",
			"start_region_id",
		]
	)


func _combat_animation_public_region_field(
	payload: Dictionary,
	field_names: Array
) -> String:
	for field_variant in field_names:
		var field_name := str(field_variant)
		if field_name not in CombatTelemetryContract.COMMON_PAYLOAD_FIELDS:
			continue
		var value_variant: Variant = payload.get(field_name, "")
		if not (value_variant is String or value_variant is StringName):
			continue
		var value := _combat_animation_clean_public_text(str(value_variant))
		if not value.is_empty():
			return value
	return ""


func _combat_animation_region_anchor(region_id: String) -> Dictionary:
	if region_id.is_empty():
		return {}
	var map_view := _combat_map_view()
	if (
		not is_instance_valid(map_view)
		or not map_view.has_method("region_global_screen_anchor")
	):
		return {}
	var raw_anchor := map_view.call(
		"region_global_screen_anchor",
		region_id
	) as Dictionary
	if (
		str(raw_anchor.get("region_id", "")) != region_id
		or not (raw_anchor.get("region_index", -1) is int)
		or not (raw_anchor.get("visible", false) is bool)
		or not (raw_anchor.get("global_position", Vector2.ZERO) is Vector2)
	):
		return {}
	return {
		"region_id": region_id,
		"region_index": int(raw_anchor.get("region_index", -1)),
		"visible": bool(raw_anchor.get("visible", false)),
		"global_position": raw_anchor.get(
			"global_position",
			Vector2.ZERO
		) as Vector2,
	}


func _combat_animation_register_anchor_result(
	region_id: String,
	anchor: Dictionary
) -> void:
	if region_id.is_empty() or anchor.is_empty():
		_combat_animation_anchor_missing_count += 1
		return
	_combat_animation_anchor_projection_count += 1


func _combat_animation_safe_public_scalar(value: Variant) -> bool:
	return (
		value is bool
		or value is int
		or value is float
		or value is String
		or value is StringName
	)


func _combat_animation_sanitize_public_scalar(value: Variant) -> Variant:
	if value is String or value is StringName:
		return _combat_animation_clean_public_text(str(value))
	return value


func _combat_animation_clean_public_text(value: String) -> String:
	var clean := ""
	for character in value:
		var code := character.unicode_at(0)
		if code >= 32 and code != 127:
			clean += character
	return clean.left(120)


func _combat_animation_key_is_forbidden(key: String) -> bool:
	var normalized := key.to_lower()
	for fragment_variant in (
		CombatTelemetryContract.FORBIDDEN_FIELD_FRAGMENTS
	):
		if str(fragment_variant) in normalized:
			return true
	return false


func _combat_animation_private_field_count(value: Variant) -> int:
	var count := 0
	if value is Dictionary:
		var dictionary := value as Dictionary
		for key_variant in dictionary.keys():
			if _combat_animation_key_is_forbidden(str(key_variant)):
				count += 1
			count += _combat_animation_private_field_count(
				dictionary.get(key_variant)
			)
	elif value is Array:
		for child_variant in value as Array:
			count += _combat_animation_private_field_count(child_variant)
	return count


func _combat_surface_accepts_animation_cue() -> bool:
	if not is_instance_valid(_combat_surface):
		return false
	for method_variant in _combat_surface.get_method_list():
		var method := method_variant as Dictionary
		if str(method.get("name", "")) != "show_presentation_cue":
			continue
		var arguments_variant: Variant = method.get("args", [])
		return arguments_variant is Array and (
			arguments_variant as Array
		).size() >= 2
	return false


func _combat_animation_director_rejection_reason() -> String:
	if (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method(
			"animation_debug_snapshot"
		)
	):
		var debug := _presentation_animation_director.call(
			"animation_debug_snapshot"
		) as Dictionary
		return str(debug.get(
			"last_rejection_reason",
			"combat_animation_director_rejected"
		))
	return "combat_animation_director_rejected"


func _on_combat_observatory_animation_finished(
	receipt_id: String,
	evidence: Dictionary
) -> void:
	if _combat_animation_private_field_count(evidence) != 0:
		_combat_animation_privacy_rejection_count += 1
		_combat_animation_last_rejection_reason = (
			"combat_observatory_finish_evidence_private"
		)
	else:
		_combat_animation_finish_evidence_count += 1
	_finish_combat_animation_receipt(receipt_id)


func _finish_combat_animation_receipt(receipt_id: String) -> void:
	if (
		receipt_id.is_empty()
		or not _combat_animation_active_receipts.has(receipt_id)
	):
		_combat_animation_director_finish_missing_count += 1
		return
	_combat_animation_active_receipts.erase(receipt_id)
	if (
		is_instance_valid(_presentation_animation_director)
		and _presentation_animation_director.has_method("finish_receipt")
		and bool(_presentation_animation_director.call(
			"finish_receipt",
			receipt_id
		))
	):
		_combat_animation_director_finish_count += 1
		return
	_combat_animation_director_finish_missing_count += 1


func _on_private_target_selection_requested(request: Dictionary) -> void:
	if _v076_screen_steps_blocks_input() or _action_submission_pending \
			or _private_pending:
		return
	ReadableCardDetail.close_for(self)
	if _is_combat_terminal():
		return
	var canonical_request := _current_private_skill_request(request)
	if canonical_request.is_empty():
		return
	var parameters := canonical_request.duplicate(true)
	parameters["execution_mode"] = _private_skill_execution_mode()
	_action_submission_pending = true
	_set_private_pending(true)
	_update_current_action_panel()
	var intent := _issue_combat_intent(
		_private_skill_intent_kind(),
		parameters,
		true
	)
	if intent.is_empty():
		_set_private_pending(false)
		if _v076_buffered_action_context_by_intent.is_empty():
			_action_submission_pending = false
		_update_current_action_panel()
		return
	_combat_private_intent_count += 1
	if _private_pending_id == str(intent.get("intent_id", "")).strip_edges():
		_combat_status.text = _skill_feedback_for_pending_monster(PRIVATE_SKILL_WAITING)
	_update_acceptance_state()


func _on_military_mission_selected(option: Dictionary) -> void:
	var task_kind := str(option.get("task_kind", ""))
	if (
		_is_combat_terminal() or _action_submission_pending
		or not CapabilityCatalog.is_military_mission_kind(task_kind)
	):
		return
	var canonical_option := _current_military_option(option)
	if canonical_option.is_empty():
		return
	var parameters := canonical_option.duplicate(true)
	parameters["execution_mode"] = _military_execution_mode()
	_action_submission_pending = true
	_update_current_action_panel()
	var intent := _issue_combat_intent(
		_military_intent_kind(),
		parameters,
		true
	)
	if intent.is_empty():
		_reset_military_pending()
		_update_acceptance_state()
		return
	_combat_military_intent_count += 1
	_combat_status.text = (
		"攻击地区" if task_kind == "assault_region" else "攻击怪兽"
	) + " · 已进入私密直接行动通道"
	_update_acceptance_state()


func _current_private_skill_request(candidate: Dictionary) -> Dictionary:
	if (
		candidate.is_empty()
		or str(_combat_projection.get("viewer_player_id", ""))
			!= _viewer_player_id
	):
		return {}
	var source_id := str(candidate.get("source_instance_id", ""))
	var source_generation := int(candidate.get("source_generation", 0))
	var skill_id := str(candidate.get("skill_definition_id", ""))
	if (
		source_id.is_empty()
		or source_id != _preferred_source_instance_id
		or not _positive_int_field(candidate, "source_generation")
		or skill_id.is_empty()
	):
		return {}
	var public_source := _combat_public_source(source_id)
	if (
		public_source.is_empty()
		or str(public_source.get("owner_player_id", "")) != _viewer_player_id
		or not _positive_int_field(public_source, "source_generation")
		or public_source.get("source_generation")
			!= candidate.get("source_generation")
	):
		return {}
	for source_variant in _combat_projection.get(
		"own_monster_skill_sources",
		[]
	) as Array:
		if not (source_variant is Dictionary):
			continue
		var source := source_variant as Dictionary
		if (
			str(source.get("source_instance_id", "")) != source_id
			or str(source.get("owner_player_id", "")) != _viewer_player_id
			or not _positive_int_field(source, "source_generation")
			or source.get("source_generation")
				!= candidate.get("source_generation")
		):
			continue
		for skill_variant in source.get("skills", []) as Array:
			if not (skill_variant is Dictionary):
				continue
			var skill := skill_variant as Dictionary
			if (
				str(skill.get("skill_definition_id", "")) != skill_id
				or not bool(skill.get("can_request", false))
				or str(skill.get("state", "")) != "READY"
			):
				continue
			var expected_binding := skill.get("target_binding", {}) as Dictionary
			var requested_binding := candidate.get(
				"target_binding",
				{}
			) as Dictionary
			var expected_contract := skill.get("target_contract", {}) as Dictionary
			var requested_contract := candidate.get(
				"target_contract",
				{}
			) as Dictionary
			if (
				expected_binding.is_empty()
				or not _same_flat_dictionary(
					requested_binding,
					expected_binding
				)
				or not _same_flat_dictionary(
					requested_contract,
					expected_contract
				)
			):
				return {}
			return {
				"source_instance_id": source_id,
				"source_generation": source_generation,
				"skill_definition_id": skill_id,
				"target_binding": expected_binding.duplicate(true),
				"target_contract": expected_contract.duplicate(true),
			}
	return {}


func _current_military_option(candidate: Dictionary) -> Dictionary:
	if (
		candidate.is_empty()
		or str(_combat_projection.get("viewer_player_id", ""))
			!= _viewer_player_id
		or str(candidate.get("owner_player_id", "")) != _viewer_player_id
		or str(candidate.get("action_domain", "")) != "military"
		or not _card_action_binding_valid(candidate, _viewer_player_id)
	):
		return {}
	var task_kind := str(candidate.get("task_kind", ""))
	if (
		(task_kind == "assault_monster" and (
			not _positive_int_field(candidate, "target_source_generation")
		))
		or (task_kind == "assault_region" and candidate.has(
			"target_source_generation"
		))
		or not CapabilityCatalog.is_military_mission_kind(task_kind)
	):
		return {}
	for option_variant in _combat_projection.get(
		"military_task_options",
		[]
	) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		if (
			bool(option.get("enabled", false))
			and _same_military_option_identity(candidate, option)
		):
			return option.duplicate(true)
	return {}


func _same_military_option_identity(
	left: Dictionary,
	right: Dictionary
) -> bool:
	for field_name in [
		"option_id",
		"owner_player_id",
		"card_instance_id",
		"card_definition_id",
		"target_slot_id",
		"task_kind",
		"target_region_id",
		"target_monster_source_instance_id",
		"action_domain",
	]:
		if str(left.get(field_name, "")) != str(right.get(field_name, "")):
			return false
	if (
		not _card_action_binding_valid(
			left,
			str(left.get("owner_player_id", ""))
		)
		or not _card_action_binding_valid(
			right,
			str(right.get("owner_player_id", ""))
		)
		or left.get("card_action_binding") != right.get("card_action_binding")
		or str(left.get("candidate_fingerprint", "")).is_empty()
		or left.get("military_target_envelope")
			!= right.get("military_target_envelope")
		or left.get("target_binding") != right.get("target_binding")
		or not _military_candidate_fingerprint_matches_revision_history(
			left,
			right
		)
	):
		return false
	if str(left.get("task_kind", "")) == "assault_region":
		return (
			not left.has("target_source_generation")
			and not right.has("target_source_generation")
		)
	return (
		_positive_int_field(left, "target_source_generation")
		and _positive_int_field(right, "target_source_generation")
		and left.get("target_source_generation")
			== right.get("target_source_generation")
	)


func _military_candidate_fingerprint_matches_revision_history(
	published: Dictionary,
	current: Dictionary
) -> bool:
	var published_fingerprint := str(published.get(
		"candidate_fingerprint",
		""
	))
	var current_fingerprint := str(current.get(
		"candidate_fingerprint",
		""
	))
	if published_fingerprint == current_fingerprint:
		return true
	var published_canonical := CombatCandidate.military_candidate(
		published,
		int(published.get("score", 0))
	)
	var current_canonical := CombatCandidate.military_candidate(
		current,
		int(current.get("score", 0))
	)
	if (
		published_canonical.is_empty()
		or current_canonical.is_empty()
		or published_fingerprint != str(published_canonical.get(
			"candidate_fingerprint",
			""
		))
		or current_fingerprint != str(current_canonical.get(
			"candidate_fingerprint",
			""
		))
		or not bool(CombatCandidate.validation_report(
			published_canonical
		).get("valid", false))
		or not bool(CombatCandidate.validation_report(
			current_canonical
		).get("valid", false))
	):
		return false
	var published_world_revision := int(published_canonical.get(
		"expected_world_revision",
		0
	))
	var current_world_revision := int(current_canonical.get(
		"expected_world_revision",
		0
	))
	# Both sides are canonical, viewer-private projections with identical card,
	# target and envelope identity. Snapshot delivery can interleave at this
	# presentation consumer, so revision ordering is not authority here; the
	# Runtime Owner still performs the monotonic current >= published check.
	if published_world_revision <= 0 or current_world_revision <= 0:
		return false
	var historical_source := current_canonical.duplicate(true)
	historical_source["expected_world_revision"] = published_world_revision
	var historical := CombatCandidate.military_candidate(
		historical_source,
		int(current_canonical.get("score", 0))
	)
	return (
		not historical.is_empty()
		and published_fingerprint == str(historical.get(
			"candidate_fingerprint",
			""
		))
	)


func _card_action_binding_valid(
	option: Dictionary,
	expected_owner_id: String
) -> bool:
	var binding_variant: Variant = option.get("card_action_binding")
	if not (binding_variant is Dictionary):
		return false
	var binding := binding_variant as Dictionary
	return (
		not binding.is_empty()
		and str(binding.get("owner_player_id", "")) == expected_owner_id
		and str(binding.get("card_instance_id", ""))
			== str(option.get("card_instance_id", ""))
		and str(binding.get("card_definition_id", ""))
			== str(option.get("card_definition_id", ""))
		and binding.get("authoritative_zone") == "hand"
		and _positive_int_field(binding, "zone_revision")
		and str(binding.get("binding_fingerprint", "")).length() == 64
	)


func _positive_int_field(source: Dictionary, field_name: String) -> bool:
	return (
		source.has(field_name)
		and typeof(source.get(field_name)) == TYPE_INT
		and int(source.get(field_name)) > 0
	)


func _combat_public_source(source_instance_id: String) -> Dictionary:
	for source_variant in _combat_projection.get("public_monsters", []) as Array:
		if (
			source_variant is Dictionary
			and str((source_variant as Dictionary).get(
				"source_instance_id",
				""
			)) == source_instance_id
		):
			return (source_variant as Dictionary).duplicate(true)
	return {}


func _same_flat_dictionary(left: Dictionary, right: Dictionary) -> bool:
	if left.size() != right.size():
		return false
	for key_variant in left.keys():
		if (
			not right.has(key_variant)
			or left.get(key_variant) != right.get(key_variant)
		):
			return false
	return true


func _issue_combat_intent(
	intent_kind: String,
	parameters: Dictionary,
	private_intent: bool
) -> Dictionary:
	var intent_variant: Variant = null
	if is_instance_valid(_v075_flow) and _v075_flow.has_method("issue_intent"):
		intent_variant = _v075_flow.call(
			"issue_intent",
			intent_kind,
			parameters
		)
	else:
		_fallback_intent_sequence += 1
		intent_variant = {
			"schema": "V075CombatIntentV1",
			"intent_id": "intent.v075.combat.%06d" % _fallback_intent_sequence,
			"intent_kind": intent_kind,
			"ruleset_id": V075_RULESET_ID,
			"parameters": parameters.duplicate(true),
		}
	if not (intent_variant is Dictionary):
		return {}
	var intent := (intent_variant as Dictionary).duplicate(true)
	intent["combat_channel"] = (
		_military_execution_mode()
		if private_intent and intent_kind == _military_intent_kind()
		else "private_instant_serial"
		if private_intent
		else "public_batch"
	)
	_last_combat_intent_kind = intent_kind
	if private_intent and intent_kind in [
		_private_skill_intent_kind(), _military_intent_kind()
	]:
		var correlated_id := str(intent.get("intent_id", "")).strip_edges()
		if correlated_id.is_empty():
			return {}
		if intent_kind == _private_skill_intent_kind():
			_private_pending_id = correlated_id
		else:
			_military_pending_id = correlated_id
	application_intent_requested.emit(intent.duplicate(true))
	return intent


func _private_skill_execution_mode() -> String:
	var combat_capabilities := _v075_capabilities.get("combat", {}) as Dictionary
	return str(combat_capabilities.get(
		"private_skill_execution_mode",
		PRIVATE_SKILL_EXECUTION_MODE
	))


func _military_execution_mode() -> String:
	var combat_capabilities := _v075_capabilities.get("combat", {}) as Dictionary
	return str(combat_capabilities.get(
		"military_execution_mode",
		MILITARY_EXECUTION_MODE
	))


func _extract_combat_projection(snapshot: Dictionary) -> Dictionary:
	for key in COMBAT_PROJECTION_KEYS:
		var candidate: Variant = snapshot.get(key, {})
		if candidate is Dictionary:
			var normalized := _normalize_projection(candidate as Dictionary)
			if not normalized.is_empty():
				return normalized
	for key in COMBAT_AUTHORITY_KEYS:
		var authority: Variant = snapshot.get(key, {})
		if authority is Dictionary:
			return _project_authority(authority as Dictionary)
	var combat: Variant = snapshot.get("combat", {})
	if combat is Dictionary:
		var combat_dict := combat as Dictionary
		for key in ["projection", "player_projection"]:
			var nested_projection: Variant = combat_dict.get(key, {})
			if nested_projection is Dictionary:
				var normalized_nested := _normalize_projection(
					nested_projection as Dictionary
				)
				if not normalized_nested.is_empty():
					return normalized_nested
		for key in ["authority_snapshot", "authority"]:
			var nested_authority: Variant = combat_dict.get(key, {})
			if nested_authority is Dictionary:
				return _project_authority(nested_authority as Dictionary)
		var normalized_combat := _normalize_projection(combat_dict)
		if not normalized_combat.is_empty():
			return normalized_combat
	return {}


func _project_authority(authority_snapshot: Dictionary) -> Dictionary:
	return _projection_adapter.call(
		"project_for_viewer",
		authority_snapshot,
		_viewer_player_id
	) as Dictionary


func _normalize_projection(candidate: Dictionary) -> Dictionary:
	if candidate.is_empty():
		return {}
	var schema := str(candidate.get("schema", ""))
	if (
		schema == "V075CombatPlayerProjectionV1"
		or candidate.has("own_monster_skill_sources")
		or candidate.has("military_task_options")
	):
		var candidate_viewer_id := str(
			candidate.get("viewer_player_id", "")
		)
		if (
			candidate_viewer_id.is_empty()
			or candidate_viewer_id != _viewer_player_id
		):
			return {}
		var projection := candidate.duplicate(true)
		projection["schema"] = "V075CombatPlayerProjectionV1"
		projection["ruleset_id"] = V075_RULESET_ID
		var privacy := _projection_adapter.call(
			"privacy_report",
			projection
		) as Dictionary
		if not bool(privacy.get("valid", false)):
			return {}
		return projection
	if candidate.has("public_monsters") or candidate.has("monsters"):
		return _project_authority(candidate)
	return {}


func _parent_compatibility_snapshot(snapshot: Dictionary) -> Dictionary:
	var compatible := snapshot.duplicate(true)
	compatible["ruleset_id"] = BASE_V074_RULESET_ID
	var phase := str(compatible.get("phase", "idle"))
	compatible["phase"] = _parent_phase(phase)
	# The inherited renderer consumes only a local, non-authoritative copy.
	# Keep _v075_snapshot and its canonical signed projection byte-identical.
	var track := compatible.get("unified_track", {}) as Dictionary
	var private_facts := track.get("viewer_private_facts", {}) as Dictionary
	var has_purchase_display_fields := false
	for item_variant in private_facts.get("own_segment_items", []) as Array:
		var item := item_variant as Dictionary
		var quote := _own_track_cash_quote(item, snapshot)
		if quote.is_empty():
			continue
		item["normal_card_cash_quote"] = quote
		has_purchase_display_fields = true
	if has_purchase_display_fields:
		track["presentation_source_projection_fingerprint"] = str(
			track.get("projection_fingerprint", "")
		)
		track.erase("projection_fingerprint")
		track.erase("source_projection_fingerprint")
	return compatible


func _parent_phase(phase: String) -> String:
	match phase:
		"batch_active", "maintenance_before_autonomy":
			return "resolving"
		"public_resolution_between_receipts":
			return "resolving"
		"victory_pending", "victory_resolved", "final_settlement", "terminal":
			return "settled"
	return phase


func _resolve_viewer_player_id(identity: Dictionary, flow: Node) -> String:
	for key in ["viewer_player_id", "local_player_id", "player_id", "actor_id"]:
		var value := str(identity.get(key, ""))
		if not value.is_empty():
			return value
	if is_instance_valid(flow) and flow.has_method("local_player_id"):
		var flow_player_id := str(flow.call("local_player_id"))
		if not flow_player_id.is_empty():
			return flow_player_id
	return DEFAULT_VIEWER_ID


func _skill_feedback_for_pending_monster(message: String) -> String:
	return message if _pending_skill_monster_label.is_empty() else "%s｜%s" % [_pending_skill_monster_label, message]


func _refresh_existing_card_language() -> void:
	if is_instance_valid(_track_rail):
		for child in _track_rail.get_children():
			if child is V074TrackCardButton:
				var offer := child as V074TrackCardButton
				offer.refresh_supply_copy(_visible_supply_title(offer.payload()))
			elif child.has_meta("track_vacancy") and child.has_meta("track_local_slot_index"):
				child.set_meta("accessibility_label", tr("第%d轨位已取走，等待共享轨自然滚动") % (int(child.get_meta("track_local_slot_index")) + 1))
		_refresh_track_cash_heading(_v075_snapshot)
		_refresh_open_supply_inspection()
	_refresh_facility_choice_copy()
	if is_instance_valid(_queue_rail):
		var actions := _snapshot.get("queued_actions", []) as Array
		for i in mini(actions.size(), _queue_rail.get_child_count()):
			_refresh_facility_queue_row(i, _queue_rail.get_child(i), actions[i] as Dictionary)
	if not _v075_snapshot.is_empty() and is_instance_valid(_hand_rail):
		for child in _hand_rail.get_children():
			if child is V075InteractiveCardFace:
				var card := child as V075InteractiveCardFace
				var payload := card.payload()
				if payload.get("projection_role") == "private_hand_card" and payload.get("authority_zone") == "general_hand":
					card.refresh_language_copy(_general_card_face_data(payload))
		for rail in [_hand_rail, _commodity_hand_preview_rail]:
			if not is_instance_valid(rail):
				continue
			for child in rail.get_children():
				var goods := child as V075InteractiveCardFace
				if not is_instance_valid(goods) or goods.is_queued_for_deletion():
					continue
				var payload := goods.payload()
				if payload.get("authority_zone") == "commodity_hand" and payload.get("projection_role") == "private_commodity_card":
					goods.refresh_language_copy(_owned_commodity_face_data(payload, "dock_mini"))
		_apply_hand_drag_affordance()
		_update_current_action_panel()
	if _combat_projection.is_empty() or not is_instance_valid(_owned_monster_selector):
		return
	for i in _owned_monster_selector.item_count:
		var identity := _owned_monster_selector.get_item_metadata(i) as Dictionary
		var source := _combat_public_source(str(identity.get("source_instance_id", "")))
		if source.get("status") == "active" and source.get("owner_player_id") == _viewer_player_id and source.get("source_generation") == identity.get("source_generation"):
			_owned_monster_selector.set_item_text(i, _owned_monster_choice_label(i + 1, source))
	_refresh_owned_monster_tooltip()
	var dock := _combat_surface.get_node("%SkillDock") as V075MonsterPrivateSkillDock
	if is_instance_valid(dock):
		dock.refresh_display_language()


func _refresh_owned_monster_tooltip() -> void:
	var selector := _owned_monster_selector
	var help := tr("选择要查看状态和使用私密技能的怪兽")
	if selector.selected >= 0 and selector.selected < selector.item_count:
		help = selector.get_item_text(selector.selected) + "\n" + help
	selector.tooltip_text = help


func _owned_monster_choice_label(number: int, public_source: Dictionary) -> String:
	var name_text := tr(str(public_source.get("display_name", "怪兽")))
	var region_id := str(public_source.get("region_id", ""))
	var label := "%d · %s" % [number, name_text]
	if not region_id.is_empty():
		label += " · " + _region_label(region_id)
	return label


func _sync_owned_monster_selector(preferred: String) -> String:
	var identities: Array[Dictionary] = []
	var labels: Array[String] = []
	# Projection normalization has already verified owner, generation and public/private joins.
	for row in _combat_projection.get("own_monster_skill_sources", []) as Array:
		var source := row as Dictionary
		if source.get("status") != "active":
			continue
		var source_id := str(source["source_instance_id"])
		var public_source := _combat_public_source(source_id)
		if public_source.get("status") != "active" or public_source.get("owner_player_id") != _viewer_player_id \
			or public_source.get("source_generation") != source["source_generation"]:
			continue
		var identity := {"source_instance_id": source_id, "source_generation": source["source_generation"]}
		if identities.has(identity):
			continue
		identities.append(identity)
		labels.append(_owned_monster_choice_label(identities.size(), public_source))

	if not _chosen_owned_monster.is_empty() and not identities.has(_chosen_owned_monster):
		_chosen_owned_monster.clear()
	# An explicit preview may still select a public rival. Regular snapshots carry no preference.
	var selected_id := preferred
	if selected_id.is_empty():
		if not _chosen_owned_monster.is_empty():
			selected_id = str(_chosen_owned_monster["source_instance_id"])
		elif not identities.is_empty():
			selected_id = str(identities[0]["source_instance_id"])
		else:
			selected_id = _first_owned_source_id(_combat_projection)

	var rebuild := _owned_monster_selector.item_count != identities.size()
	if not rebuild:
		for i in identities.size():
			if _owned_monster_selector.get_item_metadata(i) != identities[i]:
				rebuild = true
				break
	if rebuild:
		_owned_monster_selector.get_popup().hide()
		_owned_monster_selector.clear()
	for i in identities.size():
		if rebuild:
			_owned_monster_selector.add_item(labels[i])
			_owned_monster_selector.set_item_metadata(i, identities[i])
		elif _owned_monster_selector.get_item_text(i) != labels[i]:
			_owned_monster_selector.set_item_text(i, labels[i])
		if identities[i]["source_instance_id"] == selected_id:
			_owned_monster_selector.select(i)
	_refresh_owned_monster_tooltip()
	_owned_monster_selector.get_parent().visible = identities.size() > 1
	_owned_monster_selector.disabled = _private_pending or _is_combat_terminal()
	return selected_id


func _on_owned_monster_selected(index: int) -> void:
	if not _owned_monster_selector.is_visible_in_tree() or index < 0 or index >= _owned_monster_selector.item_count:
		return
	if _owned_monster_selector.disabled or _v076_screen_steps_blocks_input():
		_sync_owned_monster_selector(_preferred_source_instance_id)
		return
	_chosen_owned_monster = (_owned_monster_selector.get_item_metadata(index) as Dictionary).duplicate()
	_preferred_source_instance_id = str(_chosen_owned_monster["source_instance_id"])
	_refresh_owned_monster_tooltip()
	_combat_surface.call("apply_projection", _combat_projection, _preferred_source_instance_id)


func _first_owned_source_id(projection: Dictionary) -> String:
	for source_variant in projection.get(
		"own_monster_skill_sources",
		[]
	) as Array:
		if source_variant is Dictionary:
			var source_id := str(
				(source_variant as Dictionary).get("source_instance_id", "")
			)
			if not source_id.is_empty():
				return source_id
	return ""


# Remember only copy this presenter owns. Existing public action and private
# skill feedback can replace the label, and a locale flip must not erase it.
var _last_combat_projection_status_copy := ""

func _set_combat_projection_status(projection: Dictionary) -> void:
	_last_combat_projection_status_copy = _projection_status(projection)
	if is_instance_valid(_combat_title):
		_combat_title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_combat_status.text = _last_combat_projection_status_copy
	_combat_status.tooltip_text = _last_combat_projection_status_copy


func _projection_status(projection: Dictionary) -> String:
	if _private_pending:
		return _skill_feedback_for_pending_monster(PRIVATE_SKILL_WAITING)
	if projection.is_empty():
		return tr("等待战斗投影", &"combat_status")
	var public_count := int(projection.get("public_monster_count", 0))
	var own_count := int(
		projection.get("own_private_skill_source_count", 0)
	)
	return tr("公开怪兽 %d · 所有者技能源 %d", &"combat_status") % [public_count, own_count]


func _projection_for_phase(
	projection: Dictionary,
	phase: String
) -> Dictionary:
	if phase not in TERMINAL_PHASES:
		return projection
	var quiescent := projection.duplicate(true)
	quiescent["combat_requests_allowed"] = false
	quiescent["terminal_combat_quiescent"] = bool(
		projection.get("terminal_combat_quiescent", false)
	)
	var skill_sources: Array[Dictionary] = []
	for source_variant in quiescent.get(
		"own_monster_skill_sources",
		[]
	) as Array:
		if not (source_variant is Dictionary):
			continue
		var source := (source_variant as Dictionary).duplicate(true)
		var skills: Array[Dictionary] = []
		for skill_variant in source.get("skills", []) as Array:
			if not (skill_variant is Dictionary):
				continue
			var skill := (skill_variant as Dictionary).duplicate(true)
			skill["can_request"] = false
			skills.append(skill)
		source["skills"] = skills
		skill_sources.append(source)
	quiescent["own_monster_skill_sources"] = skill_sources
	var military_options: Array[Dictionary] = []
	for option_variant in quiescent.get(
		"military_task_options",
		[]
	) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := (option_variant as Dictionary).duplicate(true)
		option["enabled"] = false
		military_options.append(option)
	quiescent["military_task_options"] = military_options
	return quiescent


func set_chapter_table(active: bool, opening_prompt: String = "", supply_hint: String = "") -> void:
	_chapter_table = active
	_refresh_standard_save_notice()
	_chapter_supply_hint = supply_hint if active else ""
	_coach_marks.call("set_opening_prompt", opening_prompt)
	_ruleset_label.text = tr("教学章节") if active else tr("标准局")
	_update_current_action_panel()


func set_chapter_supply_hint(hint: String) -> void:
	if not _chapter_table or _chapter_supply_hint == hint:
		return
	_chapter_supply_hint = hint
	_update_current_action_panel()


func _set_v075_chrome() -> void:
	_ruleset_label.text = tr("教学章节") if _chapter_table else tr("标准局")
	# The production surface has one visible countdown owner. The inherited
	# header values remain available to the compatibility base, but are hidden
	# so they cannot disagree with the reused BottomCountdownBar.
	_timer_progress.visible = false
	_timer_label.visible = false
	_save_notice.visible = false
	%SaveButton.visible = false
	%ContinueButton.visible = false
	%AccelerateButton.visible = false
	%AccelerateButton.disabled = true
	%HistoryLabel.visible = false
	# The commercial deck surface below is the one visible presentation of the
	# same private DBG projection. Retire the inherited text-only duplicates.
	%DeckLabel.visible = false
	%DiscardLabel.visible = false
	%CommodityLabel.visible = false
	%SpecialLabel.visible = false
	%Subtitle.text = "星际商业与战斗"
	_refresh_standard_save_notice()
	var dock_title := (
		$RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader/DockTitle
		as Label
	)
	dock_title.text = tr("你的手牌", &"player_table")
	# The category tabs carry the full counts. This secondary heading may
	# elide, rather than widening the whole table beyond a laptop viewport.
	dock_title.clip_text = true
	dock_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dock_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sync_title := Callable(self, "_sync_dock_title_clip_visibility")
	if not dock_title.resized.is_connected(sync_title):
		dock_title.resized.connect(sync_title)
	call_deferred("_sync_dock_title_clip_visibility")


func _sync_dock_title_clip_visibility() -> void:
	var dock_title := get_node_or_null("RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader/DockTitle") as Label
	if not is_instance_valid(dock_title):
		return
	var displayed := dock_title.atr(dock_title.text).strip_edges()
	var min_needed := 56.0
	var font := dock_title.get_theme_font("font")
	if font != null and not displayed.is_empty():
		var fsize := dock_title.get_theme_font_size("font_size")
		min_needed = maxf(min_needed, font.get_string_size(displayed, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)
	dock_title.self_modulate.a = 0.0 if dock_title.size.x < min_needed - 2.0 else 1.0


func _polish_modal_dialog_chrome() -> void:
	for panel_path: String in [
		"OverlayLayer/RegionPopup/Center/Panel",
		"OverlayLayer/SettlementOverlay/Center/Panel",
	]:
		var panel := get_node_or_null(panel_path) as PanelContainer
		if not is_instance_valid(panel):
			continue
		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = Color("#071220")
		panel_style.border_color = Color("#4fd1c5")
		panel_style.set_border_width_all(2)
		panel_style.set_corner_radius_all(12)
		panel_style.content_margin_left = 24.0
		panel_style.content_margin_right = 24.0
		panel_style.content_margin_top = 18.0
		panel_style.content_margin_bottom = 20.0
		panel.add_theme_stylebox_override("panel", panel_style)
	if is_instance_valid(_region_popup_body):
		_region_popup_body.custom_minimum_size = Vector2(440.0, 0.0)
	for button_name: String in ["RegionPopupClose", "SettlementClose"]:
		var btn := find_child(button_name, true, false) as Button
		if not is_instance_valid(btn):
			continue
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color("#0f2238")
		normal.border_color = Color("#38bdf8")
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(8)
		normal.content_margin_left = 18.0
		normal.content_margin_right = 18.0
		normal.content_margin_top = 7.0
		normal.content_margin_bottom = 7.0
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color("#16314f")
		hover.border_color = Color("#67e8f9")
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.bg_color = Color("#0b1a2c")
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("focus", hover)
	for setup_spec: Array in [
		["StartConfiguredButton", Color("#10324f"), Color("#38bdf8"), Color("#17466b"), 10, 18.0, 9.0],
		["StartOverlayClose", Color("#0d1829"), Color("#475569"), Color("#16263d"), 8, 16.0, 7.0],
		["RandomSeedButton", Color("#0f1c2e"), Color("#334155"), Color("#162942"), 6, 12.0, 5.0],
		["CopySeedButton", Color("#0f1c2e"), Color("#334155"), Color("#162942"), 6, 12.0, 5.0],
		["RegeneratePreviewButton", Color("#0f1c2e"), Color("#334155"), Color("#162942"), 6, 12.0, 5.0],
	]:
		var sbtn := find_child(str(setup_spec[0]), true, false) as Button
		if not is_instance_valid(sbtn):
			continue
		var sn := StyleBoxFlat.new()
		sn.bg_color = setup_spec[1] as Color
		sn.border_color = setup_spec[2] as Color
		sn.set_border_width_all(1)
		sn.set_corner_radius_all(int(setup_spec[4]))
		sn.content_margin_left = float(setup_spec[5])
		sn.content_margin_right = float(setup_spec[5])
		sn.content_margin_top = float(setup_spec[6])
		sn.content_margin_bottom = float(setup_spec[6])
		var sh := sn.duplicate() as StyleBoxFlat
		sh.bg_color = setup_spec[3] as Color
		sh.border_color = (setup_spec[2] as Color).lightened(0.24)
		var sp := sn.duplicate() as StyleBoxFlat
		sp.bg_color = (setup_spec[1] as Color).darkened(0.18)
		sbtn.add_theme_stylebox_override("normal", sn)
		sbtn.add_theme_stylebox_override("hover", sh)
		sbtn.add_theme_stylebox_override("pressed", sp)
		sbtn.add_theme_stylebox_override("focus", sh)
	if is_instance_valid(_current_action_details):
		_current_action_details.add_theme_font_size_override("font_size", 11)
		_current_action_details.add_theme_constant_override("line_spacing", 0)
	_ensure_tactical_scenario_presets_in_setup()


const FIRST_TRADE_SEED := 900626427
const TACTICAL_SCENARIO_PRESETS := [
	{"id": "standard_4p", "label": "标准四人星图", "desc": "4人 · 16区 · 均衡地貌", "players": "4", "regions": 16, "complexity": "STANDARD", "profile": "BALANCED", "accent": Color("#f5d68a")},
	{"id": "first_trade", "label": "第一条贸易线", "desc": "4人 · 固定星图与起手", "players": "4", "regions": 16, "complexity": "STANDARD", "profile": "BALANCED", "accent": Color("#73d4b8")},
	{"id": "oceanic_frontier", "label": "远洋群岛航运", "desc": "4人 · 18区 · 复杂群岛", "players": "4", "regions": 18, "complexity": "COMPLEX", "profile": "ARCHIPELAGO", "accent": Color("#38bdf8")},
	{"id": "grand_8p_clash", "label": "八方辛迪加混战", "desc": "8人 · 24区 · 复杂大陆", "players": "8", "regions": 24, "complexity": "COMPLEX", "profile": "CONTINENTAL", "accent": Color("#fb923c")},
]
var _active_scenario_preset_id := "standard_4p"
var _seed_before_trade_preset := ""
var _trade_preset_hint: Label
var _scenario_preset_buttons: Dictionary = {}


func _ensure_tactical_scenario_presets_in_setup() -> void:
	var start_btn := find_child("StartConfiguredButton", true, false) as Button
	if not is_instance_valid(start_btn):
		return
	var host_rows := start_btn.get_parent()
	if is_instance_valid(host_rows) and host_rows is HBoxContainer:
		host_rows = host_rows.get_parent()
	if not is_instance_valid(host_rows) or host_rows.get_node_or_null("TacticalScenarioPresetBox") != null:
		return
	var box := VBoxContainer.new()
	box.name = "TacticalScenarioPresetBox"
	box.add_theme_constant_override("separation", 5)
	var title := Label.new()
	title.name = "ScenarioPresetHeader"
	title.text = tr("选择开局", &"start_scenario")
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#f5d68a"))
	box.add_child(title)
	var row := GridContainer.new()
	row.name = "ScenarioPresetRow"
	row.columns = 2
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 4)
	box.add_child(row)
	_scenario_preset_buttons.clear()
	for spec_v in TACTICAL_SCENARIO_PRESETS:
		var spec := spec_v as Dictionary
		var pid := str(spec["id"])
		var btn := Button.new()
		btn.name = "ScenarioPreset_%s" % pid
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 44.0)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.text = "%s\n%s" % [tr(str(spec["label"])), tr(str(spec["desc"]))]
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(_apply_tactical_scenario_preset.bind(pid))
		row.add_child(btn)
		_scenario_preset_buttons[pid] = btn
	_trade_preset_hint = Label.new()
	_trade_preset_hint.name = "TradeOpeningHint"
	_trade_preset_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trade_preset_hint.add_theme_font_size_override("font_size", 14)
	_trade_preset_hint.hide()
	box.add_child(_trade_preset_hint)
	for option: OptionButton in [_player_count_option, _complexity_option, _profile_option, _standard_economic_mode_option]:
		option.item_selected.connect(_refresh_scenario_preset_styles.unbind(1))
	_region_count_input.value_changed.connect(_refresh_scenario_preset_styles.unbind(1))
	_seed_input.text_changed.connect(_refresh_scenario_preset_styles.unbind(1))
	%RandomSeedButton.pressed.connect(_refresh_scenario_preset_styles, CONNECT_DEFERRED)
	host_rows.add_child(box)
	host_rows.move_child(box, maxi(0, host_rows.get_child_count() - 2))
	_refresh_scenario_preset_styles()


func _select_option_by_meta(opt: OptionButton, target_meta: String) -> void:
	if not is_instance_valid(opt):
		return
	for idx in range(opt.item_count):
		if str(opt.get_item_metadata(idx)) == target_meta:
			opt.select(idx)
			return


func _apply_tactical_scenario_preset(preset_id: String) -> void:
	for spec_v in TACTICAL_SCENARIO_PRESETS:
		var spec := spec_v as Dictionary
		if str(spec["id"]) != preset_id:
			continue
		if preset_id == "first_trade":
			if _active_scenario_preset_id != "first_trade" or _seed_input.text != str(FIRST_TRADE_SEED):
				_seed_before_trade_preset = _seed_input.text
			_seed_input.text = str(FIRST_TRADE_SEED)
			set_standard_economic_mode(STANDARD_ECONOMIC_LEGACY)
		elif _active_scenario_preset_id == "first_trade" and _seed_input.text == str(FIRST_TRADE_SEED):
			_seed_input.text = _seed_before_trade_preset
		_active_scenario_preset_id = preset_id
		_select_option_by_meta(_player_count_option, str(spec["players"]))
		if is_instance_valid(_region_count_input):
			_region_count_input.value = float(spec["regions"])
		_select_option_by_meta(_complexity_option, str(spec["complexity"]))
		_select_option_by_meta(_profile_option, str(spec["profile"]))
		_emit_tabletop_audio("card.select", "scenario_preset_" + preset_id)
		_refresh_scenario_preset_styles()
		_request_map_preview()
		return


func _refresh_scenario_preset_styles() -> void:
	var hdr := find_child("ScenarioPresetHeader", true, false) as Label
	if is_instance_valid(hdr):
		hdr.text = tr("选择开局", &"start_scenario")
	if is_instance_valid(_trade_preset_hint):
		_trade_preset_hint.text = tr("为同产业的工厂和市场各安装一张相同商品。工厂生产，市场收货，交付成交后获得收入。", &"start_scenario")
		_trade_preset_hint.hide()
	for spec_v in TACTICAL_SCENARIO_PRESETS:
		var spec := spec_v as Dictionary
		var pid := str(spec["id"])
		var btn := _scenario_preset_buttons.get(pid) as Button
		if not is_instance_valid(btn):
			continue
		btn.text = "%s\n%s" % [tr(str(spec["label"])), tr(str(spec["desc"]))]
		var active := pid == _active_scenario_preset_id and _player_count_option.selected >= 0 and _complexity_option.selected >= 0 and _profile_option.selected >= 0
		if active:
			var draft := _map_parameters(_selected_player_count())
			active = str(draft.player_count) == str(spec.players) and draft.region_count == spec.regions and draft.geography_complexity == spec.complexity and draft.land_ocean_profile == spec.profile
			if pid == "first_trade":
				active = active and _seed_input.text.strip_edges() == str(FIRST_TRADE_SEED) and _standard_economic_setup_mode == STANDARD_ECONOMIC_LEGACY
				_trade_preset_hint.visible = active
		var acc: Color = spec["accent"] as Color
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#162840", 0.96) if active else Color("#0b1627", 0.92)
		st.border_color = acc if active else Color("#334a66", 0.82)
		st.set_border_width_all(2 if active else 1)
		st.set_corner_radius_all(8)
		st.content_margin_left = 8.0
		st.content_margin_right = 8.0
		st.content_margin_top = 4.0
		st.content_margin_bottom = 4.0
		var hov := st.duplicate() as StyleBoxFlat
		hov.bg_color = st.bg_color.lightened(0.12)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", st)
		btn.add_theme_color_override("font_color", Color("#fef9c3") if active else Color("#cbd5e1"))


func _refresh_assets() -> void:
	super._refresh_assets()
	_refresh_asset_rail_cash_pill(_v075_snapshot)
	if _planet_first_candidate_enabled() and _planet_first_layout.has_method("refresh_asset_readability"):
		_planet_first_layout.call("refresh_asset_readability")


func _refresh_asset_rail_cash_pill(snapshot: Dictionary) -> void:
	if not is_instance_valid(_asset_rail):
		return
	var pill := _asset_rail.get_node_or_null("PlayerCashHudPill") as PanelContainer
	var view: Variant = snapshot.get("v076_own_track_purchase_quotes")
	var has_cash: bool = (
		view is Dictionary
		and view.get("schema_version") == "v076.own_track_purchase_quotes.v1"
		and view.get("credits_remaining") is int
		and int(view.get("credits_remaining", -1)) >= 0
		and (str(view.get("viewer_id", "")) == _viewer_player_id or _viewer_player_id.is_empty())
	)
	if not has_cash:
		if is_instance_valid(pill):
			pill.visible = false
		return
	if not is_instance_valid(pill):
		pill = PanelContainer.new()
		pill.name = "PlayerCashHudPill"
		pill.custom_minimum_size = Vector2(76.0, 28.0)
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#162338", 0.96)
		st.border_color = Color("#f5cd61", 0.92)
		st.set_border_width_all(1)
		st.set_corner_radius_all(6)
		st.content_margin_left = 7.0
		st.content_margin_right = 8.0
		st.content_margin_top = 2.0
		st.content_margin_bottom = 2.0
		pill.add_theme_stylebox_override("panel", st)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		pill.add_child(row)
		var icon := TextureRect.new()
		icon.name = "CashIcon"
		icon.custom_minimum_size = Vector2(16.0, 16.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = _texture(CASH_HUD_ICON_PATH)
		icon.modulate = Color("#f8d77a")
		row.add_child(icon)
		var lbl := Label.new()
		lbl.name = "CashValueLabel"
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color("#fef08a"))
		row.add_child(lbl)
		_asset_rail.add_child(pill)
		_asset_rail.move_child(pill, 0)
	pill.visible = true
	var credits := int((view as Dictionary).get("credits_remaining", 0))
	var rem_v: Variant = (view as Dictionary).get("remainder_cents", 0)
	var rem := int(rem_v) if rem_v is int and int(rem_v) > 0 and int(rem_v) < 100 else 0
	var lbl := pill.find_child("CashValueLabel", true, false) as Label
	if is_instance_valid(lbl):
		lbl.text = ("¥%d.%02d" % [credits, rem]) if rem > 0 else ("¥%d" % credits)
	pill.tooltip_text = (
		tr("现金余额：¥%d.%02d（用于从左侧共享供给轨购买普通牌）") % [credits, rem]
		if rem > 0
		else tr("现金余额：¥%d（用于从左侧共享供给轨购买普通牌）") % credits
	)
	var sale := _latest_own_sale(snapshot)
	if not sale.is_empty():
		pill.tooltip_text += "\n%s\n%s\n%s" % [sale.amount, sale.goods, sale.route]


func _refresh_track() -> void:
	var expanded := _planet_first_candidate_enabled()
	var previous_slot := int(_planet_first_layout.call("suspend_supply_tab_order")) if expanded else -1
	super._refresh_track()
	_bind_supply_details()
	_sync_track_acquisition_controls(_v076_facility_publication_busy(), true)
	if expanded:
		_planet_first_layout.call("refresh_supply_tab_order", previous_slot)


func _sync_track_acquisition_controls(pending: bool, rail_refreshed := false) -> void:
	if not is_instance_valid(_track_rail):
		return
	var phase_reason := _track_acquisition_phase_rejection_reason()
	var phase_rejection := _purchase_rejection_text(phase_reason) if not phase_reason.is_empty() else ""
	if (
		not rail_refreshed
		and pending == _v076_publication_controls_pending
		and phase_rejection == _track_acquisition_phase_rejection
	):
		return
	_track_acquisition_phase_rejection = phase_rejection
	for child in _track_rail.get_children():
		var card := child as V074TrackCardButton
		if is_instance_valid(card):
			card.set_acquisition_phase_rejection(phase_rejection)
			card.set_acquisition_publication_pending(pending)
	_refresh_open_supply_inspection()
	_refresh_standard_supply_copy()


func _remember_standard_supply_advance(receipt: Dictionary, sequence: int) -> void:
	var current_batch := int(_v075_snapshot.get("batch_number", 0))
	if current_batch <= 0 or not _opening_standard_batch(_v075_snapshot, current_batch):
		return
	var request := str(receipt.get("request_id", ""))
	var completed := request.get_slice(".", 3).to_int()
	var match_id := str(_v075_snapshot.match_id)
	var source := "batch.%s.%04d" % [match_id, completed]
	if completed <= 0 or completed not in [current_batch, current_batch - 1] or request != "intent.track.advance.%d" % completed:
		return
	if receipt.get("presentation_source_batch_id") != source or receipt.get("receipt_id") != "receipt." + request.sha256_text().left(32):
		return
	if receipt.get("interface_id") != V07UnifiedCardTrackCore.RECEIPT_INTERFACE_ID or receipt.get("accepted") != true or receipt.get("action_id") != "unified_track.advance":
		return
	# Sequence and batch identify this presentation. The original receipt keeps
	# its exact Core fingerprint, independently of these two added fields.
	var original := receipt.duplicate(true)
	original.erase("presentation_source_batch_id")
	var facts := original.get("public_facts", {}) as Dictionary
	if facts.get("advanced_steps") != 1 or facts.get("authoritative_scroll_sequence") != sequence or sequence <= 0:
		return
	facts.erase("authoritative_scroll_sequence")
	if original.get("receipt_fingerprint") != V07UnifiedCardTrackCore.fingerprint(original, "receipt_fingerprint"):
		return
	if sequence >= int(_standard_supply_advance.get("sequence", -1)):
		_standard_supply_advance = {"source": source, "sequence": sequence}
		if current_batch == completed + 1:
			_refresh_standard_supply_copy()


func _advance_track_presentation(delta: float) -> void:
	if _standard_supply_meta_style.is_empty():
		super._advance_track_presentation(delta)


func _restore_standard_supply_meta() -> void:
	if _standard_supply_meta_style.is_empty():
		return
	_track_meta.clip_text = _standard_supply_meta_style.clip
	_track_meta.mouse_filter = _standard_supply_meta_style.mouse
	_track_meta.tooltip_text = _standard_supply_meta_style.tip
	if _standard_supply_meta_style.has("font_size"):
		_track_meta.add_theme_font_size_override(&"font_size", _standard_supply_meta_style.font_size)
	else:
		_track_meta.remove_theme_font_size_override(&"font_size")
	_standard_supply_meta_style.clear()
	super._advance_track_presentation(0.0)


func _standard_supply_has_offer(items: Array) -> bool:
	for value in items:
		if value is not Dictionary:
			continue
		var item := value as Dictionary
		if str(item.get("instance_id", "")).is_empty() or not _track_acquisition_rejection_reason(item).is_empty():
			continue
		if item.get("card_kind") == "commodity_card":
			return true
		var quote := _own_track_cash_quote(item)
		if quote.get("credits_affordable") == true and quote.get("cash_price") is int and int(quote.cash_price) >= 0:
			return true
	return false


func _refresh_standard_supply_copy() -> void:
	if not is_instance_valid(_track_meta):
		return
	var batch := int(_v075_snapshot.get("batch_number", 0))
	var track := _v075_snapshot.get("unified_track", {}) as Dictionary
	var facts := track.get("public_facts", {}) as Dictionary
	var own := track.get("viewer_private_facts", {}) as Dictionary
	if not _opening_standard_batch(_v075_snapshot, batch) or batch <= 0 or track.get("viewer_actor_id") != _viewer_player_id \
			or not own.get("own_segment_items") is Array or not facts.get("scroll_sequence") is int or int(facts.scroll_sequence) < 0:
		_restore_standard_supply_meta()
		return
	if _standard_supply_meta_style.is_empty():
		_standard_supply_meta_style = {"clip": _track_meta.clip_text, "mouse": _track_meta.mouse_filter, "tip": _track_meta.tooltip_text}
		if _track_meta.has_theme_font_size_override(&"font_size"):
			_standard_supply_meta_style["font_size"] = _track_meta.get_theme_font_size(&"font_size")
		_track_meta.clip_text = true
		_track_meta.mouse_filter = Control.MOUSE_FILTER_PASS
		_track_meta.add_theme_font_size_override(&"font_size", 13)
	var count := _track_real_card_count
	var capacity := V074_TRACK_VISIBLE_CAPACITY
	var sequence := int(facts.scroll_sequence)
	var caption := tr("供给暂停 · %d/%d", &"supply_rotation")
	var guide := tr("当前阶段不能取牌。", &"supply_rotation")
	if _v075_snapshot.get("phase") == "maintenance":
		caption = tr("维护中 · 暂停取牌 · %d/%d", &"supply_rotation")
		guide = tr("维护中不能取牌。若还有下一批，全桌结束维护后供给会轮换。", &"supply_rotation")
	elif _v075_snapshot.get("phase") == "submission":
		var available := _standard_supply_has_offer(own.own_segment_items)
		if available:
			caption = tr("本批可取 · %d/%d", &"supply_rotation")
			guide = tr("可购买标价的普通牌，或免费领取可取商品。若进入下一批，供给会先轮换。", &"supply_rotation")
		else:
			caption = tr("目前无可取牌 · %d/%d", &"supply_rotation")
			guide = tr("当前没有可取牌。", &"supply_rotation")
		var previous := "batch.%s.%04d" % [_v075_snapshot.match_id, batch - 1]
		if batch > 1 and _standard_supply_advance.get("source") == previous and _standard_supply_advance.get("sequence") == sequence:
			caption = tr("供给已轮换 · %d/%d", &"supply_rotation")
			if available:
				guide = tr("请从当前可取牌中选择，价格以牌上显示为准。", &"supply_rotation")
	var lines := PackedStringArray([guide, tr("当前可见 %d/%d · 空位 %d · 轮换序号 %d", &"supply_rotation") % [count, capacity, _track_vacancy_slot_count, sequence]])
	var ratio := facts.get("card_kind_ratio_basis_points", {}) as Dictionary
	var normal: Variant = ratio.get("normal_card")
	var goods: Variant = ratio.get("commodity_card")
	if normal is int and goods is int and normal >= 0 and goods >= 0 and normal + goods == 10000 and normal % 100 == 0 and goods % 100 == 0:
		lines.append(tr("生成牌池含 %d%% 普通牌、%d%% 商品。", &"supply_rotation") % [roundi(float(normal) / 100.0), roundi(float(goods) / 100.0)])
	lines.append(tr("每次轮换，供给沿轨道向右移一格。", &"supply_rotation"))
	_track_meta.text = caption % [count, capacity]
	_track_meta.tooltip_text = "\n".join(lines)


func _is_player_table_active() -> bool:
	return is_instance_valid(_planet_first_layout) and _planet_first_layout.has_method("is_player_table_active") and bool(_planet_first_layout.call("is_player_table_active"))


func _apply_planet_first_card_readability(enabled: bool) -> void:
	# Only this viewer's existing hand/commodity faces enter the profile.
	# In the live player table, hand cards & commodity thumbnails default to image-first.
	# Anonymous public backs keep their separate renderer and data path.
	var image_first := enabled and _is_player_table_active()
	for rail in [_hand_rail, _commodity_hand_preview_rail]:
		if not is_instance_valid(rail):
			continue
		for child in rail.get_children():
			if not child is V075InteractiveCardFace:
				continue
			var face := child.get_node_or_null("CardFace") as Control
			if is_instance_valid(face):
				if face.has_method("set_image_first_mode"):
					face.call("set_image_first_mode", image_first)
				if face.has_method("set_readable_profile"):
					face.call("set_readable_profile", enabled)
	_refresh_local_commander_avatar_dock()


func _bind_supply_details() -> void:
	if not is_instance_valid(_track_rail):
		return
	for child in _track_rail.get_children():
		var card := child as V074TrackCardButton
		if not is_instance_valid(card):
			continue
		var callback := _on_planet_first_supply_detail_input.bind(card)
		if not card.gui_input.is_connected(callback):
			card.gui_input.connect(callback)
		card.set_meta("supply_inspection_scope", [_v075_snapshot.get("match_id"), _v075_snapshot.get("viewer_id")])
		card.set_supply_details_available(true)


func _on_planet_first_supply_detail_input(event: InputEvent, card: V074TrackCardButton) -> void:
	var keyboard := false
	if event is InputEventKey:
		var key := event as InputEventKey
		if not card.has_focus() or key.keycode != KEY_F10 or not key.shift_pressed or key.ctrl_pressed or key.meta_pressed or key.alt_pressed or not key.pressed or key.echo:
			return
		keyboard = true
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_RIGHT:
			return
	else:
		return
	if card.is_queued_for_deletion() or not card.is_visible_in_tree() or card.get_parent() != _track_rail:
		return
	if card.get_meta("supply_inspection_scope", []) != [_v075_snapshot.get("match_id"), _v075_snapshot.get("viewer_id")]:
		return
	var source_id := str(card.payload().get("instance_id", ""))
	var presentation := _planet_first_supply_detail_data({"instance_id": source_id})
	if presentation.is_empty():
		return
	var panel := ReadableCardDetail.open_for(card, presentation, true, keyboard)
	if not is_instance_valid(panel):
		return
	panel.set_meta("supply_inspection", [source_id, _v075_snapshot.get("match_id"), _v075_snapshot.get("viewer_id")])
	_open_supply_inspection = weakref(panel)
	if not keyboard:
		# A right-click selects this live offer as the target for keyboard inspection.
		if card.focus_mode == Control.FOCUS_ALL:
			card.grab_focus()
		var close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button
		if is_instance_valid(close):
			close.pressed.connect(_return_from_pointer_supply_detail.bind(weakref(panel), weakref(card)), CONNECT_ONE_SHOT)
	if keyboard:
		var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer
		scroll.tooltip_text = "↑↓ 逐行滚动，PgUp / PgDn 翻页，Esc 返回供给牌"
	card.accept_event()


func _return_from_pointer_supply_detail(panel_ref: WeakRef, card_ref: WeakRef) -> void:
	# The actual Close was activated. Passive expiry and a replaced offer never
	# invoke this handler; recover focus only inside this exact viewer's view.
	var panel := panel_ref.get_ref() as PanelContainer
	var card := card_ref.get_ref() as V074TrackCardButton
	if _open_supply_inspection == null or not is_instance_valid(panel) or _open_supply_inspection.get_ref() != panel:
		return
	if not is_instance_valid(card) or card.is_queued_for_deletion() or card.get_parent() != _track_rail or not card.is_visible_in_tree() or card.focus_mode != Control.FOCUS_ALL:
		return
	var source_id := str(card.payload().get("instance_id", ""))
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	var match_id := str(_v075_snapshot.get("match_id", ""))
	var track: Dictionary = _v075_snapshot.get("unified_track", {})
	if viewer.is_empty() or match_id.is_empty() or viewer != _viewer_player_id or track.get("viewer_actor_id") != viewer:
		return
	if panel.get("_source_instance_id") != card.get_instance_id() or panel.get_meta("supply_inspection", []) != [source_id, match_id, viewer] or _current_track_item(source_id).is_empty():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or focused == card or panel.is_ancestor_of(focused):
		card.grab_focus()


func _refresh_open_supply_inspection() -> void:
	if _open_supply_inspection == null:
		return
	var panel := _open_supply_inspection.get_ref() as PanelContainer
	if not is_instance_valid(panel) or panel.is_queued_for_deletion() or not panel.is_visible_in_tree():
		_open_supply_inspection = null
		return
	var scope: Array = panel.get_meta("supply_inspection")
	var control_id := int(panel.get("_source_instance_id"))
	var source := instance_from_id(control_id) as V074TrackCardButton if is_instance_id_valid(control_id) else null
	if is_instance_valid(source) and not source.is_queued_for_deletion() and source.get_parent() == _track_rail and source.is_visible_in_tree() and scope == [source.payload().get("instance_id"), _v075_snapshot.get("match_id"), _v075_snapshot.get("viewer_id")]:
		var presentation := _planet_first_supply_detail_data({"instance_id": scope[0]})
		if not presentation.is_empty():
			ReadableCardDetail.refresh_open_for(source, presentation)
			return
	# The outgoing card may already have left the rail. Close only its original
	# detail, without returning focus to a different offer occupying the slot.
	_close_supply_inspection()


func _close_supply_inspection() -> void:
	if _open_supply_inspection == null:
		return
	var panel := _open_supply_inspection.get_ref() as PanelContainer
	if is_instance_valid(panel) and not panel.is_queued_for_deletion():
		panel.hide()
		panel.queue_free()
	_open_supply_inspection = null


func _planet_first_supply_detail_data(locator: Dictionary) -> Dictionary:
	var track: Dictionary = _v075_snapshot.get("unified_track", {})
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	if viewer.is_empty() or viewer != _viewer_player_id or track.get("viewer_actor_id") != viewer:
		return {}
	var item := _current_track_item(str(locator.get("instance_id", "")))
	if item.is_empty() or item.get("card_face_mode", "face") != "face" or bool(item.get("anonymous", false)) or not str(item.get("anonymous_action_id", "")).is_empty():
		return {}
	var blocked := _track_acquisition_rejection_reason(item)
	var state := tr("可取得") if blocked.is_empty() else tr("暂不可取")
	var reason := tr(_purchase_rejection_text(blocked)) if not blocked.is_empty() else ""
	var color := tr(_combat_color_label(str(item.get("primary_color", ""))), &"public_action_feed")
	if item.get("card_kind") == "commodity_card":
		var catalog := CandidateCommodityPlayerText.catalog_text_for_authorized_visible_commodity(item)
		if catalog.is_empty():
			return {}
		var effect := tr("从你的五格商品库存中选择两件相同商品，可免费合成。", &"owned_goods")
		effect += "\n" + tr("两件都须已解锁且本轮可用。1级＋1级升至2级，1级＋2级升至3级。", &"owned_goods")
		if _commodity_candidate_enabled():
			var rates := CandidateCommodityPlayerText.for_authorized_card(item, true)
			effect = tr("配置到你的一座同色设施。零资产费，占一个普通行动。", &"owned_goods")
			if rates.get("rates_confirmed") == true:
				effect += "\n" + tr("工厂基础生产 %s 单位/分；市场基础需求 %s 单位/分。", &"owned_goods") % [String.num(float(rates.production_units_per_minute)), String.num(float(rates.demand_units_per_minute))]
				effect += "\n" + tr("实际产销取决于吞吐、容量和匹配需求。只有售出才计入 GDP。", &"owned_goods")
			else:
				effect += "\n" + tr("本商品的基础速率待确认。", &"supply_inspection")
		var use := tr("领取后放入自己的五格商品库存。", &"supply_inspection")
		if _standard_goods_placement_visible() and not _chapter_table:
			var quote := _standard_goods_quote_text(str(catalog.name), str(item.get("commodity_id", item.get("card_definition_id", ""))))
			if not quote.is_empty():
				use += "\n" + quote
			var match_text := _opening_goods_match_text(_opening_starter_builds().get(item.get("primary_color", ""), {}))
			if not match_text.is_empty():
				use += "\n" + match_text
			effect = tr("同产业工厂生产该商品，市场产生需求。交货成交后卖方才收款。", &"standard_install") + "\n" + effect
		return {"name": tr(str(catalog.name), &"deck_zones"), "type": tr("商品牌", &"owned_goods"), "rank": "I",
			"route": color, "cost": tr("免费领取", &"supply_inspection"), "use_case": use,
			"full_effect": effect, "legality_state": state, "disabled_reason": reason}
	if item.get("card_kind") != "normal_card":
		return {}
	var definition := _v075_card_definition(str(item.get("card_definition_id", "")))
	var player := CurrentCardPlayerText.for_registered_card(definition)
	if player.is_empty():
		return {}
	var quote := _own_track_cash_quote(item)
	var price: Variant = quote.get("cash_price")
	var known: bool = price is int and price >= 0 and quote.get("acquisition_route", "personal_discard") == "personal_discard"
	if known and quote.has("credits_remaining"):
		var account: Variant = _v075_snapshot.get("v076_own_track_purchase_quotes", {}).get("credits_remaining")
		known = account is int and account >= 0 and account == quote.credits_remaining
	var cost := tr("购买价待确认")
	if known:
		cost = tr("购买：%d 现金", &"supply_inspection") % price
	var play_color := tr(_combat_color_label(str(definition.primary_color)), &"public_action_feed")
	cost += "\n" + (tr("打出所需%s资产：%d", &"supply_inspection") % [play_color, int(definition.primary_asset_cost)])
	if (blocked.is_empty() or blocked == "fixed_purchase_credit_unavailable") and (not known or not quote.get("credits_affordable") is bool):
		state = tr("待确认")
		reason = ""
	return {"name": tr(str(player.name)), "type": tr(str(player.type)), "rank": str(player.rank),
		"cost": cost, "route": play_color, "use_case": tr("购买后进入弃牌堆；洗牌并抽到手中后才可打出。", &"supply_inspection"),
		"target": tr(str(player.target)), "legality_state": state, "disabled_reason": reason,
		"requirement": tr(str(player.requirement)), "full_effect": tr(str(player.effect))}


func _refresh_hand() -> void:
	var facts := (
		(_v075_snapshot.get("personal_dbg", {}) as Dictionary).get(
			"facts",
			{}
		) as Dictionary
	)
	var dock_title := (
		$RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader/DockTitle
		as Label
	)
	var hand_count := int(facts.get("hand_count", (facts.get("hand", []) as Array).size()))
	var commodity_count := int(
		facts.get("commodity_inventory_count", (facts.get("commodity_inventory", []) as Array).size())
	)
	if _active_hand_category == "commodity":
		var inventory_title := tr("商品库存 %d/5 · 独立库存", &"owned_goods")
		if _goods_installation_enabled():
			inventory_title = tr("商品库存 %d/5 · 配置占普通行动槽", &"owned_goods")
		dock_title.text = inventory_title % commodity_count
	else:
		dock_title.text = tr("你的手牌 · %d", &"player_table") % hand_count
	_sync_inventory_market_prices()
	_sync_empty_goods_link(_active_hand_category == "commodity" and commodity_count == 0)
	if _active_hand_category == "commodity":
		_render_commodity_inventory(facts)
	else:
		_render_general_hand(facts)
	if _active_hand_category == "general":
		_apply_hand_drag_affordance()
	_render_commodity_hand_preview(facts)
	_general_hand_tab_button.button_pressed = _active_hand_category == "general"
	_commodity_hand_tab_button.button_pressed = (
		_active_hand_category == "commodity"
	)
	_general_hand_tab_button.text = tr("手牌 %d/5", &"deck_zones") % int(facts.get(
		"hand_count",
		(facts.get("hand", []) as Array).size()
	))
	_commodity_hand_tab_button.text = tr("商品 %d/5", &"deck_zones") % int(facts.get(
		"commodity_inventory_count",
		(facts.get("commodity_inventory", []) as Array).size()
	))
	_apply_planet_first_card_readability(_planet_first_candidate_enabled())
	_update_current_action_panel()
	_sync_dock_title_clip_visibility()
	_schedule_hand_layout_refresh()


func _on_short_viewport_track_minimum_changed() -> void:
	if not is_inside_tree() or get_viewport_rect().size.y >= 820.0 or _planet_first_candidate_enabled():
		return
	# The first Track projection may grow after the compact table is measured.
	var planned := float(_single_viewport_layout_snapshot.get("track_height", 0.0))
	var track_panel := $RootMargin/Shell/TrackPanel as Control
	if planned > 0.0 and track_panel.get_minimum_size().y > planned:
		_schedule_hand_layout_refresh()


func _schedule_hand_layout_refresh() -> void:
	if not _hand_layout_refresh_pending:
		_hand_layout_refresh_pending = true
		call_deferred("_refresh_hand_layout_budget")


func _refresh_hand_layout_budget() -> void:
	_hand_layout_refresh_pending = false
	if is_inside_tree():
		var started_usec := Time.get_ticks_usec() if _v076_ui_process_cpu_profile_enabled else 0
		_apply_single_viewport_layout()
		if _v076_ui_process_cpu_profile_enabled:
			_record_v076_projection_section("frame_deferred_hand_layout", Time.get_ticks_usec() - started_usec)


func _render_commodity_hand_preview(facts: Dictionary) -> void:
	if not is_instance_valid(_commodity_hand_preview_rail):
		return
	var inventory := facts.get("commodity_inventory", []) as Array
	_commodity_hand_visible_count = 0
	_commodity_hand_preview_content_revision += 1
	if is_instance_valid(_commodity_hand_preview_panel):
		# Compact play reaches the same owner-private inventory through its tab.
		# The hidden duplicate must not reserve a late descendant minimum.
		var show_duplicate_preview := _show_goods_preview(get_viewport_rect().size)
		var compact_preview := get_viewport_rect().size.x < 900.0
		_commodity_hand_preview_panel.custom_minimum_size.y = (
			54.0 if inventory.is_empty() else (82.0 if compact_preview else 104.0)
		) if show_duplicate_preview else 0.0
	if is_instance_valid(_commodity_hand_empty_hint):
		_commodity_hand_empty_hint.visible = inventory.is_empty() and _active_hand_category != "commodity"
	if inventory.is_empty() or _active_hand_category == "commodity":
		_commodity_hand_preview_rail.custom_minimum_size = Vector2.ZERO
	_refresh_commodity_warehouse_preview_text()
	if _active_hand_category == "commodity":
		_sync_commodity_card_rail(_commodity_hand_preview_rail, [], true)
		# The same authority-owned commodity instance is expanded in HandRail while
		# this tab is active.  Keep the compact sibling empty so one card never has
		# two simultaneous HandCardControls.
		if is_instance_valid(_commodity_hand_preview_panel):
			if _commodity_hand_preview_panel.visible:
				_commodity_hand_preview_panel.custom_minimum_size.y = 54.0
			else:
				_commodity_hand_preview_panel.custom_minimum_size = Vector2.ZERO
		return
	_commodity_hand_visible_count = _sync_commodity_card_rail(_commodity_hand_preview_rail, inventory, true)
	if _commodity_hand_visible_count > 0 and is_instance_valid(_commodity_hand_empty_hint):
		_commodity_hand_empty_hint.visible = false
		if not _commodity_hand_preview_panel.visible:
			_commodity_hand_preview_panel.visible = false
			_commodity_hand_preview_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_clear_hidden_commodity_preview_minimums()
			_schedule_v076_dock_minimum_settle()
			return
		_fit_preview_card_row()
		call_deferred("_fit_preview_card_row")


func _show_goods_preview(viewport_size: Vector2) -> bool:
	if viewport_size.x < 1180.0 or viewport_size.y < 820.0:
		return false
	if not _planet_first_candidate_enabled() or _chapter_table or _commodity_candidate_enabled():
		return true
	if _active_hand_category == "commodity":
		return false
	var facts: Dictionary = (_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {})
	return not (facts.get("commodity_inventory", []) as Array).is_empty()


func _compact_goods_tab_help(show_preview: bool) -> String:
	if show_preview:
		return tr("切换商品库存；旁侧预览只显示你的商品牌", &"deck_zones")
	var text := tr("打开商品库存；牌面详情只在库存页显示", &"deck_zones")
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	if viewer == _viewer_player_id and _commodity_candidate_enabled():
		var economy: Dictionary = _v075_snapshot.get("commodity_economy", {})
		var own := _standard_commodity_owner_feedback(economy, viewer)
		if not own.is_empty():
			text += "\n" + tr("商品经济候选", &"commodity_feedback") + "\n" + str(own.detail_text)
	return text


func _refresh_commodity_warehouse_preview_text() -> void:
	if not is_instance_valid(_commodity_hand_preview_label):
		return
	if is_instance_valid(_commodity_hand_tab_button):
		var viewport_size := get_viewport_rect().size
		_commodity_hand_tab_button.tooltip_text = _compact_goods_tab_help(_show_goods_preview(viewport_size))
	# Read this viewer's current inventory each time the tab, language or economy changes.
	var personal := _v075_snapshot.get("personal_dbg", {}) as Dictionary
	var facts := personal.get("facts", {}) as Dictionary
	var inventory := facts.get("commodity_inventory", []) as Array
	var template := "商品库存 %d/5（已展开）" if _active_hand_category == "commodity" else "商品库存 %d/5"
	var base_text := tr(template) % inventory.size()
	if is_instance_valid(_commodity_hand_empty_hint):
		_commodity_hand_empty_hint.text = tr("从统一卡牌轨领取商品。商品使用独立库存格。")
	_commodity_hand_preview_label.text = base_text
	_commodity_hand_preview_label.tooltip_text = ""
	if not _commodity_candidate_enabled():
		return
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	var economy := _v075_snapshot.get("commodity_economy", {}) as Dictionary
	if economy.get("accepted") != true or economy.get("owner_id") != viewer or viewer.is_empty():
		return
	# This label follows the actual owner-filtered projection, not the draft.
	base_text += " · " + tr("商品经济候选", &"commodity_feedback")
	_commodity_hand_preview_label.text = base_text
	var own_feedback := _standard_commodity_owner_feedback(economy, viewer)
	if not own_feedback.is_empty():
		_commodity_hand_preview_label.text = base_text + "\n" + str(own_feedback.visible_text)
		_commodity_hand_preview_label.tooltip_text = str(own_feedback.detail_text)
		_commodity_hand_preview_label.mouse_filter = Control.MOUSE_FILTER_PASS
	var summaries := economy.get("facility_status_by_id", {}) as Dictionary
	var ids: Array = summaries.keys()
	ids.sort()
	var lines: Array[String] = []
	var details: Array[String] = []
	for id in ids:
		if not summaries[id] is Dictionary:
			continue
		var row := summaries[id] as Dictionary
		if row.get("owner_id") != viewer or row.get("facility_type") != "warehouse":
			continue
		var scale := float(row.get("quantity_scale", 0))
		var denominator := float(row.get("rate_denominator", 0))
		var ticks_per_minute := float(row.get("ticks_per_minute", 0))
		if scale <= 0.0 or denominator <= 0.0 or ticks_per_minute <= 0.0:
			continue
		var line := tr("仓库 %s %.2f/%.2f｜进/出 %.1f/%.1f 件/分") % [
			_combat_color_label(str(row.get("primary_color", ""))),
			float(row.get("stock_available_quanta", 0)) / scale,
			float(row.get("capacity_quanta", 0)) / scale,
			float(row.get("ingress_rate_numerator", 0)) * ticks_per_minute / (denominator * scale),
			float(row.get("egress_rate_numerator", 0)) * ticks_per_minute / (denominator * scale),
		]
		lines.append(line)
		details.append(tr("%s · %s\n%s\n累计入库 %.2f，售出 %.2f") % [
			_region_label(str(row.get("region_id", ""))), str(id), line,
			float(row.get("stock_received_quanta", 0)) / scale,
			float(row.get("stock_sold_quanta", 0)) / scale,
		])
	if lines.is_empty():
		return
	var suffix := " (+%d)" % (lines.size() - 1) if lines.size() > 1 else ""
	_commodity_hand_preview_label.text = base_text + "\n" + tr("己方") + lines[0] + suffix
	var own_details := str(own_feedback.get("detail_text", ""))
	_commodity_hand_preview_label.tooltip_text = (
		own_details + "\n\n" if not own_details.is_empty() else ""
	) + "\n\n".join(details)
	_commodity_hand_preview_label.mouse_filter = Control.MOUSE_FILTER_PASS


func _standard_commodity_owner_feedback(economy: Dictionary, viewer: String) -> Dictionary:
	# A single selected-color summary from the already-published own DTO.
	# No Core/Owner query, full diagnostic snapshot, command or clock mutation.
	if viewer.is_empty() or economy.get("accepted") != true or economy.get("owner_id") != viewer \
			or economy.get("economic_policy") != StandardCommodityProfile.PROFILE_ID \
			or economy.get("profile_id") != StandardCommodityProfile.PROFILE_ID:
		return {}
	if not economy.get("installations", []) is Array or not economy.get("stocks", []) is Array \
			or not economy.get("completed_gdp_milli", {}) is Dictionary \
			or not economy.get("gdp_totals_milli", {}) is Dictionary:
		return {}
	var color := str(_selected_commodity_item.get("primary_color", _selected_card_color))
	if color not in StandardCommodityProfile.COLORS:
		color = "industry"
	var production_count := 0
	var demand_count := 0
	for value in economy.get("installations", []) as Array:
		if not value is Dictionary:
			continue
		var row := value as Dictionary
		if row.get("owner_id") != viewer or row.get("primary_color") != color or row.get("status") != "active":
			continue
		production_count += int(row.get("mode") == "production")
		demand_count += int(row.get("mode") == "demand")
	var available: int = 0
	var produced: int = 0
	var sold: int = 0
	for value in economy.get("stocks", []) as Array:
		if not value is Dictionary:
			continue
		var row := value as Dictionary
		if row.get("owner_id") != viewer or row.get("primary_color") != color:
			continue
		if typeof(row.get("available_quanta")) == TYPE_INT and int(row.available_quanta) >= 0:
			available += int(row.available_quanta)
		if typeof(row.get("produced_quanta")) == TYPE_INT and int(row.produced_quanta) >= 0:
			produced += int(row.produced_quanta)
		if typeof(row.get("sold_quanta")) == TYPE_INT and int(row.sold_quanta) >= 0:
			sold += int(row.sold_quanta)
	var current_gdp := economy.get("completed_gdp_milli", {}) as Dictionary
	var cumulative_gdp := economy.get("gdp_totals_milli", {}) as Dictionary
	if typeof(current_gdp.get(color)) != TYPE_INT or int(current_gdp.get(color)) < 0 \
			or typeof(cumulative_gdp.get(color)) != TYPE_INT or int(cumulative_gdp.get(color)) < 0:
		return {}
	var scale := float(StandardCommodityProfile.QUANTITY_SCALE)
	var color_label := tr(_combat_color_label(color), &"public_action_feed")
	return {
		"visible_text": tr("己方%s：生产%d项／需求%d项｜存%.2f／已售%.2f", &"commodity_feedback") % [
			color_label, production_count, demand_count, float(available) / scale, float(sold) / scale,
		],
		"detail_text": tr("己方%s｜生产配置%d项，需求配置%d项\n现存商品%.2f件，累计生产%.2f件，累计售出%.2f件\n当前GDP %.2f；累计销售贡献 %.2f GDP\n产销与仓库出入按已有合法路线自动进行；没有手动放货操作。", &"commodity_feedback") % [
			color_label, production_count, demand_count, float(available) / scale, float(produced) / scale,
			float(sold) / scale, float(current_gdp[color]) / 1000.0, float(cumulative_gdp[color]) / 1000.0,
		],
	}


func _owned_commodity_face_data(commodity: Dictionary, presentation_mode: String) -> Dictionary:
	var owned: Dictionary = {}
	if commodity.get("authority_zone") == "commodity_hand" and commodity.get("projection_role") == "private_commodity_card" \
			and not str(_v075_snapshot.get("viewer_id", "")).is_empty() and commodity.get("card_face_mode", "face") == "face" \
			and not bool(commodity.get("anonymous", false)) and str(commodity.get("anonymous_action_id", "")).is_empty():
		owned = _commodity_card_by_id(str(commodity.get("instance_id", "")))
	return _inventory_face_from_owned_card(owned, presentation_mode)


func _inventory_face_from_owned_card(owned: Dictionary, presentation_mode: String) -> Dictionary:
	var inventory := tr("库存", &"owned_goods")
	var inspect := tr("可查看", &"owned_goods")
	var generic := tr("商品牌", &"owned_goods")
	var summary := tr("查看库存", &"owned_goods")
	var details := tr("在你的商品库存中查看这张牌。", &"owned_goods")
	var title := generic
	var rank := ""
	var cost := ""
	var color_id := ""
	var color := ""
	var art := ""
	var family := str(owned.get("family_id", ""))
	var index := CARD_ILLUSTRATION_CATALOG.active_commodity_family_ids.find(family)
	var raw_level: Variant = owned.get("level")
	var level := int(raw_level) if typeof(raw_level) in [TYPE_INT, TYPE_FLOAT] else 0
	var ranked := "%s.rank_%d" % [family, level]
	var eligible: bool = owned.get("authority_zone") == "commodity_inventory" and owned.get("projection_role") == "commodity_hand" \
		and owned.get("card_face_mode", "face") == "face" and not bool(owned.get("anonymous", false)) \
		and str(owned.get("anonymous_action_id", "")).is_empty() \
		and index >= 0 and index < CARD_ILLUSTRATION_CATALOG.active_commodity_ids.size() \
		and level in [1, 2, 3] and float(raw_level) == float(level) \
		and owned.get("commodity_id") == family + ".rank_1" and owned.get("card_definition_id") == ranked
	if eligible:
		var definition: Dictionary = CARD_RUNTIME_CATALOG_V06.card_snapshot(ranked)
		var machine := definition.get("machine", {}) as Dictionary
		var player := definition.get("player", {}) as Dictionary
		var catalog_name: String = CARD_ILLUSTRATION_CATALOG.active_commodity_ids[index]
		if machine.get("category_id") == "commodity" and machine.get("card_id") == ranked and machine.get("rank") == level \
				and machine.get("industry_id") == owned.get("primary_color") and machine.get("purchase_cash") == 0 \
				and player.get("name") == catalog_name and player.get("cost") == "免费":
			title = tr(catalog_name, &"deck_zones")
			rank = str(player.get("rank", ""))
			cost = tr("免费")
			color_id = str(machine.industry_id)
			color = tr(_combat_color_label(color_id), &"public_action_feed")
			art = str(CARD_ILLUSTRATION_CATALOG.presentation_key_for_card(ranked))
			if _commodity_candidate_enabled():
				var rates := CandidateCommodityPlayerText.for_authorized_card(owned, true)
				if rates.get("rates_confirmed") == true:
					var made := String.num(float(rates.production_units_per_minute))
					var used := String.num(float(rates.demand_units_per_minute))
					summary = tr("基础 %s/%s 每分", &"owned_goods") % [made, used]
					details = tr("配置到你的一座同色设施。零资产费，占一个普通行动。", &"owned_goods")
					details += "\n" + tr("工厂基础生产 %s 单位/分；市场基础需求 %s 单位/分。", &"owned_goods") % [made, used]
					details += "\n" + tr("实际产销取决于吞吐、容量和匹配需求。只有售出才计入 GDP。", &"owned_goods")
			elif _standard_goods_placement_visible():
				summary = tr("安装到同色设施", &"standard_install") if level == 3 else tr("安装或合成", &"standard_install")
				details = tr("选择你的一座同色工厂或市场。安装占本轮一个行动，免费。", &"standard_install")
			elif level == 3:
				summary = tr("等级已满", &"owned_goods")
				details = tr("已到最高等级（3）。保存在你的五格商品库存中。", &"owned_goods")
			else:
				summary = tr("1级＋1级 → 2级", &"owned_goods") if level == 1 else tr("1级＋2级 → 3级", &"owned_goods")
				details = tr("从你的五格商品库存中选择两件相同商品，可免费合成。", &"owned_goods")
				details += "\n" + tr("两件都须已解锁且本轮可用。1级＋1级升至2级，1级＋2级升至3级。", &"owned_goods")
	var header := title if rank.is_empty() else tr("%s · %s · %s级", &"owned_goods") % [title, color, level]
	var blocked := _v076_screen_steps_blocks_input()
	return {
		"name": title, "type": generic, "rank": rank, "cost": cost, "route": color,
		"kind": "commodity_card", "owned_inventory_face": true, "presentation": presentation_mode,
		"accent": COLOR_VALUES.get(color_id, Color.WHITE), "illustration_key": art, "card_frame_key": "card.frame.commodity",
		"effect": summary, "summary": summary, "short_effect": summary, "full_effect": details,
		"use_case": inspect, "purpose": inspect, "target_type": inventory,
		"legality_state": inspect, "play_state": inspect, "disabled": blocked,
		"disabled_reason": tr("界面正在同步，请稍候") if blocked else "",
		"keywords": [
			{"text": inventory, "tooltip": tr("商品与普通手牌分开存放。", &"owned_goods"), "accent": Color("#bfdbfe")},
			{"text": inspect, "tooltip": tr("查看商品详情和当前可用操作。", &"owned_goods"), "accent": Color("#86efac")},
		],
		"keywords_authoritative": true, "tooltip": header + "\n" + details,
	}


func _commodity_card_face(
	commodity: Dictionary,
	presentation_mode := "dock_mini",
	existing: V075InteractiveCardFace = null
) -> V075InteractiveCardFace:
	var presentation := _owned_commodity_face_data(commodity, presentation_mode)
	var card := existing
	if card == null:
		card = V075InteractiveCardFaceScene.instantiate() as V075InteractiveCardFace
		if card == null:
			return null
		card.activated.connect(_on_commodity_inventory_activated)
		card.hover_summary.connect(_on_card_hover_summary.bind("commodity_inventory"))
	card.configure(commodity, presentation, false)
	card.set_selected(
		str(commodity.get("instance_id", ""))
			== str(_selected_commodity_item.get("instance_id", ""))
	)
	return card


func _clear_hidden_commodity_preview_minimums() -> void:
	if not is_instance_valid(_commodity_hand_preview_panel):
		return
	_commodity_hand_preview_panel.custom_minimum_size = Vector2.ZERO
	_commodity_hand_preview_rail.custom_minimum_size = Vector2.ZERO
	for child_variant in _commodity_hand_preview_rail.get_children():
		var child := child_variant as Control
		if child != null:
			child.custom_minimum_size = Vector2.ZERO
			child.update_minimum_size()
	_commodity_hand_preview_rail.update_minimum_size()
	_commodity_hand_preview_panel.update_minimum_size()
	_invalidate_v076_dock_minimum_chain()


func _fit_preview_card_row() -> void:
	# A compact viewport exposes this inventory through its category tab. A
	# deferred tall-layout callback must not recreate hidden descendant floors.
	if not _commodity_hand_preview_panel.visible:
		_clear_hidden_commodity_preview_minimums()
		return
	var available_width := _commodity_hand_preview_panel.size.x
	if available_width <= 1.0:
		available_width = _commodity_hand_preview_panel.custom_minimum_size.x
	var cards: Array[V075InteractiveCardFace] = []
	for child in _commodity_hand_preview_rail.get_children():
		var card := child as V075InteractiveCardFace
		if card != null and card.visible and not card.is_queued_for_deletion():
			cards.append(card)
	var card_count := cards.size()
	if card_count == 0:
		_commodity_hand_preview_rail.custom_minimum_size = Vector2.ZERO
		return
	var preview_card_width := clampf(
		(available_width - 24.0 - float(card_count - 1) * 4.0) / float(card_count),
		48.0,
		112.0
	)
	var short_view := get_viewport_rect().size.y < 820.0
	var preview_card_height := 98.0 if short_view else (124.0 if available_width >= 300.0 else 104.0)
	var preview_margin := _commodity_hand_preview_panel.get_node("PreviewMargin") as MarginContainer
	preview_margin.add_theme_constant_override("margin_top", 2 if short_view else 5)
	preview_margin.add_theme_constant_override("margin_bottom", 2 if short_view else 5)
	_commodity_hand_preview_rail.custom_minimum_size.y = _hand_card_rail_height(preview_card_height)
	_commodity_hand_preview_rail.alignment = BoxContainer.ALIGNMENT_CENTER
	for card in cards:
		card.custom_minimum_size = Vector2(preview_card_width, preview_card_height)
		card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		card.size_flags_vertical = Control.SIZE_SHRINK_END
		card.size_flags_stretch_ratio = 0.0


func _set_hand_category(category: String) -> void:
	if category not in ["general", "commodity"]:
		return
	if _action_submission_pending:
		return
	if _current_action_mode in ["commodity_info", "commodity_install", "commodity_merge", "normal_merge"]:
		_cancel_current_action()
	_active_hand_category = category
	_selected_commodity_item = {}
	_refresh_phase()
	_refresh_hand()
	# The dock/ScrollContainer resolves its final width after the category edge.
	# Refit once on the next layout edge so an explicitly opened commodity row
	# cannot briefly inherit a full-width card before the real geometry settles.
	call_deferred("_fit_hand_cards_to_single_row")


func _sync_inventory_market_prices() -> void:
	var market := _standard_public_market() if _active_hand_category == "commodity" and not _chapter_table and not _commodity_candidate_enabled() else {}
	var show_prices := not market.is_empty() and not _settlement_overlay.is_visible_in_tree()
	if not show_prices:
		if is_instance_valid(_standard_market_prices):
			_standard_market_prices.get_popup().hide()
			_standard_market_prices.hide()
		return
	if not is_instance_valid(_standard_market_prices):
		_standard_market_prices = MenuButton.new()
		_standard_market_prices.name = "InventoryMarketPrices"
		_standard_market_prices.focus_mode = Control.FOCUS_ALL
		var tabs := _commodity_hand_tab_button.get_parent()
		tabs.add_child(_standard_market_prices)
		tabs.move_child(_standard_market_prices, 0)
		_standard_market_prices.about_to_popup.connect(_populate_inventory_market_prices)
		_standard_market_prices.get_popup().index_pressed.connect(_follow_priced_goods)
		_standard_market_prices.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventKey and event.is_action("ui_accept") and _standard_market_prices.has_focus():
				_standard_market_prices.accept_event()
				if event.is_pressed() and not event.is_echo():
					_standard_market_prices.show_popup()
					if _standard_market_prices.get_popup().item_count > 1:
						_standard_market_prices.get_popup().set_focused_item(1)
		)
	_standard_market_prices.text = tr("市场单价 ▾", &"standard_market")
	_standard_market_prices.tooltip_text = tr("比较每件商品的现价。交货时按当时的市价成交。", &"standard_market")
	_standard_market_prices.show()
	var popup := _standard_market_prices.get_popup()
	if popup.visible and popup.get_meta("quote_revision", -1) != market.get("price_revision"):
		_populate_inventory_market_prices()


func _populate_inventory_market_prices() -> void:
	var popup := _standard_market_prices.get_popup()
	var previous := popup.get_focused_item()
	var focused_id := str(popup.get_item_metadata(previous)) if previous > 0 and previous < popup.item_count else ""
	popup.clear()
	popup.add_separator(tr("每件现价 · 选商品查看公开交付", &"standard_market"))
	var market := _standard_public_market()
	popup.set_meta("quote_revision", market.get("price_revision", -1))
	var quotes: Dictionary = market.get("quotes_by_product", {})
	var products := quotes.keys()
	products.sort()
	for product: Variant in products:
		var row: Dictionary = quotes[product]
		var cents: Variant = row.get("price_cents")
		var card_id := str(row.get("commodity_id", ""))
		if row.get("product_id") != product or row.get("price_revision") != market.get("price_revision") or not cents is int or cents <= 0:
			continue
		var definition := CARD_RUNTIME_CATALOG_V06.card_snapshot(card_id)
		if definition.get("machine", {}).get("effect_payload", {}).get("product_id") != product:
			continue
		var title := str(definition.get("player", {}).get("name", ""))
		if title.is_empty():
			continue
		var amount := "$%d.%02d" % [int(cents) / 100, int(cents) % 100]
		popup.add_icon_item(CARD_ILLUSTRATION_CATALOG.commodity_icon_for_id(card_id), "%s   %s" % [tr(title, &"deck_zones"), amount])
		var index := popup.item_count - 1
		popup.set_item_icon_max_width(index, 20)
		popup.set_item_metadata(index, card_id)
		if card_id == focused_id:
			popup.set_focused_item(index)
	if popup.item_count == 1:
		popup.set_item_text(0, tr("暂无公开报价", &"standard_market"))


func _follow_priced_goods(index: int) -> void:
	var popup := _standard_market_prices.get_popup()
	if index > 0 and index < popup.item_count:
		_follow_priced_goods_on_table.call_deferred(str(popup.get_item_metadata(index)))


func _follow_priced_goods_on_table(card_id: String) -> void:
	if _standard_market_prices.is_visible_in_tree() and not _settlement_overlay.is_visible_in_tree() and not _standard_public_market().is_empty():
		(_planet_board as SpaceSyndicatePlanetBoard).show_delivered_product(card_id)


func _sync_empty_goods_link(needed: bool) -> void:
	if not needed:
		if is_instance_valid(_empty_goods_link):
			_commodity_hand_tab_button.focus_next = _goods_tab_next_before_link
			_hand_rail.remove_child(_empty_goods_link)
			_empty_goods_link.queue_free()
			_empty_goods_link = null
		return
	if not is_instance_valid(_empty_goods_link):
		_empty_goods_link = Button.new()
		_empty_goods_link.name = "BrowseSupplyGoods"
		_empty_goods_link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_empty_goods_link.custom_minimum_size.y = 36
		_empty_goods_link.pressed.connect(_focus_goods_in_supply)
		_hand_rail.add_child(_empty_goods_link)
		_goods_tab_next_before_link = _commodity_hand_tab_button.focus_next
		_commodity_hand_tab_button.focus_next = _commodity_hand_tab_button.get_path_to(_empty_goods_link)
		_empty_goods_link.focus_previous = _empty_goods_link.get_path_to(_commodity_hand_tab_button)
	_empty_goods_link.text = tr("到补给轨查看商品", &"owned_goods")
	_empty_goods_link.tooltip_text = tr("从统一卡牌轨领取商品。商品使用独立库存格。")


func _focus_goods_in_supply() -> void:
	if not _table_keyboard_shortcuts_allowed() or _v076_screen_steps_blocks_input():
		return
	var builds := _opening_starter_builds()
	var best: V074TrackCardButton
	var best_roles := {}
	for child in _track_rail.get_children():
		var offer := child as V074TrackCardButton
		if not is_instance_valid(offer) or offer.is_queued_for_deletion() or not offer.is_visible_in_tree() or offer.focus_mode != Control.FOCUS_ALL:
			continue
		var visible_offer := offer.payload()
		if visible_offer.get("card_kind") != "commodity_card" or visible_offer.get("claimable") != true or visible_offer.get("card_face_mode", "face") != "face" \
				or visible_offer.get("anonymous") == true or not str(visible_offer.get("anonymous_action_id", "")).is_empty():
			continue
		var roles: Dictionary = builds.get(visible_offer.get("primary_color", ""), {})
		if best == null or roles.size() > best_roles.size():
			best = offer
			best_roles = roles
			if best_roles.size() == 2 or builds.is_empty():
				break
	if best == null:
		_show_toast(tr("当前补给轨没有可领取的商品。", &"owned_goods"), false)
		return
	best.grab_focus()
	var scroll := $RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackScroll as ScrollContainer
	if scroll.is_ancestor_of(best):
		scroll.ensure_control_visible(best)
	if not best_roles.is_empty():
		_action_status.text = _opening_goods_match_text(best_roles)


func _render_commodity_inventory(facts: Dictionary) -> void:
	_sync_commodity_card_rail(_hand_rail, facts.get("commodity_inventory", []) as Array)
	_fit_hand_cards_to_single_row()


func _sync_commodity_card_rail(rail: Control, inventory: Array, preview := false) -> int:
	var blocked := not inventory.is_empty() and (_v076_screen_steps_blocks_input() or not _table_keyboard_shortcuts_allowed() or _coach_pacing_gate_active or _v076_publication_controls_pending)
	var existing_cards: Dictionary = {}
	for child in rail.get_children():
		if not child is V075InteractiveCardFace:
			continue
		var card := child as V075InteractiveCardFace
		var payload := card.payload()
		var identity := str(payload.get("instance_id", ""))
		if payload.get("authority_zone") == "commodity_hand" \
				and payload.get("projection_role") == "private_commodity_card" \
				and not identity.is_empty() and not existing_cards.has(identity):
			existing_cards[identity] = card
	var cards: Array[V075InteractiveCardFace] = []
	var used: Dictionary = {}
	for entry in inventory:
		if not entry is Dictionary:
			continue
		var commodity := (entry as Dictionary).duplicate(true)
		var identity := str(commodity.get("instance_id", ""))
		if identity.is_empty() or used.has(identity):
			continue
		commodity["authority_zone"] = "commodity_hand"
		commodity["projection_role"] = "private_commodity_card"
		var existing := existing_cards.get(identity) as V075InteractiveCardFace
		existing_cards.erase(identity)
		var card := _commodity_card_face(commodity, "dock_mini", existing)
		if card == null:
			continue
		card.set_hand_keyboard_blocked(blocked)
		if card.get_parent() != rail:
			if preview:
				card.scale = Vector2(0.86, 0.86)
			rail.add_child(card)
		used[identity] = true
		cards.append(card)
	for child in rail.get_children():
		if child == _commodity_hand_empty_hint or child == _empty_goods_link or child in cards:
			continue
		rail.remove_child(child)
		child.queue_free()
	for index in range(cards.size()):
		rail.move_child(cards[index], index + (1 if preview else 0))
	return cards.size()


func _render_general_hand(facts: Dictionary) -> void:
	var staging := _v076_screen_steps_blocks_input()
	var keyboard_blocked := staging or not _table_keyboard_shortcuts_allowed()
	var existing_cards: Dictionary = {}
	for child_variant in _hand_rail.get_children():
		var child := child_variant as Control
		if child == null or not child.has_method("payload"):
			continue
		var payload := child.call("payload") as Dictionary
		var existing_id := str(payload.get("instance_id", ""))
		if not existing_id.is_empty():
			existing_cards[existing_id] = child
	var visible_cards: Array[Control] = []
	var visible_ids: Dictionary = {}
	for card_variant in facts.get("hand", []) as Array:
		if not (card_variant is Dictionary):
			continue
		var payload := (card_variant as Dictionary).duplicate(true)
		var instance_id := str(payload.get("instance_id", ""))
		if _pending_public_card_instance_ids.has(instance_id):
			# The authoritative queue has reserved this instance in
			# PENDING_PUBLIC_SUBMISSION.  Keep the DBG facts intact, but do not
			# paint a second hand projection while the public-card transition runs.
			continue
		payload["authority_zone"] = "general_hand"
		payload["projection_role"] = "private_hand_card"
		var card := existing_cards.get(instance_id) as V075InteractiveCardFace
		if card == null:
			card = (
				V075InteractiveCardFaceScene.instantiate()
				as V075InteractiveCardFace
			)
			if card == null:
				continue
			card.activated.connect(_on_hand_face_activated.bind(card))
			card.drag_started.connect(_on_hand_card_dragged)
			card.hover_summary.connect(
				_on_card_hover_summary.bind("hand_dock")
			)
			card.hover_ended.connect(_on_hand_card_hover_ended)
			card.selection_presentation_finished.connect(
				_on_hand_card_selection_presentation_finished
			)
			_hand_rail.add_child(card)
		card.set_hand_keyboard_blocked(keyboard_blocked)
		var face_data: Dictionary = _general_card_face_data(payload)
		if staging:
			face_data["disabled"] = true
			face_data["disabled_reason"] = "界面正在同步，请稍候"
		card.configure(payload, face_data, not staging)
		card.set_selected(
			instance_id == _selected_card_id
		)
		visible_cards.append(card)
		visible_ids[instance_id] = true
	for child_variant in _hand_rail.get_children().duplicate():
		var child := child_variant as Control
		if child == null or not child.has_method("payload"):
			continue
		var payload := child.call("payload") as Dictionary
		var child_id := str(payload.get("instance_id", ""))
		if child_id.is_empty() or not visible_ids.has(child_id):
			_hand_rail.remove_child(child)
			child.queue_free()
	for index in range(visible_cards.size()):
		var card := visible_cards[index]
		if card.get_parent() == _hand_rail:
			_hand_rail.move_child(card, index)
		if card.has_method("set_hotkey_badge"):
			card.call("set_hotkey_badge", index + 1)
	_fit_hand_cards_to_single_row()


func _hand_control_inventory_snapshot() -> Dictionary:
	var result := {
		"general_hand_authority_count": 0,
		"commodity_hand_authority_count": 0,
		"general_hand_control_count": 0,
		"general_hand_projection_count": 0,
		"commodity_hand_control_count": 0,
		"commodity_hand_projection_count": 0,
		"hand_duplicate_instance_control_count": 0,
		"hand_unexpected_control_overlap_count": 0,
		"animation_clone_inside_hand_container_count": 0,
		"stale_hand_control_after_commit_count": 0,
		"hand_instance_ids": [],
	}
	if not is_instance_valid(_hand_rail):
		return result
	var facts := (
		(_v075_snapshot.get("personal_dbg", {}) as Dictionary).get(
			"facts",
			{}
		) as Dictionary
	)
	var authority_hand := facts.get("hand", []) as Array
	var authority_commodity := facts.get("commodity_inventory", []) as Array
	result["general_hand_authority_count"] = authority_hand.size()
	result["commodity_hand_authority_count"] = authority_commodity.size()
	result["general_hand_projection_count"] = (
		authority_hand.size() if _active_hand_category == "general" else 0
	)
	result["commodity_hand_projection_count"] = authority_commodity.size()
	var ids: Dictionary = {}
	for rail_variant in [_hand_rail, _commodity_hand_preview_rail]:
		var rail := rail_variant as HBoxContainer
		if rail == null or not is_instance_valid(rail):
			continue
		var rail_cards: Array[Control] = []
		for child_variant in rail.get_children():
			var child := child_variant as Control
			if child == null or not child.visible:
				continue
			if not child.has_method("payload"):
				var lower_name := child.name.to_lower()
				if lower_name.contains("clone") or lower_name.contains("ghost") or lower_name.contains("transition"):
					result["animation_clone_inside_hand_container_count"] = int(
						result.get("animation_clone_inside_hand_container_count", 0)
					) + 1
				continue
			var payload := child.call("payload") as Dictionary
			var instance_id := str(payload.get("instance_id", ""))
			if instance_id.is_empty():
				continue
			var authority_zone := str(payload.get("authority_zone", ""))
			if authority_zone == "commodity_hand":
				result["commodity_hand_control_count"] = int(result.get(
					"commodity_hand_control_count",
					0
				)) + 1
			else:
				result["general_hand_control_count"] = int(result.get(
					"general_hand_control_count",
					0
				)) + 1
			if ids.has(instance_id):
				result["hand_duplicate_instance_control_count"] = int(
					result.get("hand_duplicate_instance_control_count", 0)
				) + 1
			ids[instance_id] = true
			rail_cards.append(child)
		var ordered := rail_cards.duplicate()
		ordered.sort_custom(func(left: Control, right: Control) -> bool:
			return left.get_global_rect().position.x < right.get_global_rect().position.x
		)
		var separation := float(rail.get_theme_constant("separation"))
		for index in range(1, ordered.size()):
			var previous: Rect2 = ordered[index - 1].get_global_rect()
			var current: Rect2 = ordered[index].get_global_rect()
			var overlap: float = previous.end.x - current.position.x
			if overlap > maxf(0.0, -separation) + 1.0:
				result["hand_unexpected_control_overlap_count"] = int(
					result.get("hand_unexpected_control_overlap_count", 0)
				) + 1
	var pending_ids := _pending_public_card_instance_ids
	for pending_id_variant in pending_ids.keys():
		if ids.has(str(pending_id_variant)):
			result["stale_hand_control_after_commit_count"] = int(
				result.get("stale_hand_control_after_commit_count", 0)
			) + 1
	result["hand_instance_ids"] = ids.keys()
	return result


func _general_card_face_data(card: Dictionary) -> Dictionary:
	var definition_id := str(card.get(
		"card_definition_id",
		card.get("definition_id", "")
	))
	var catalog_id := definition_id.trim_prefix("starter.")
	# This call receives only this viewer's authorized hand or its own play
	# transition. Canonical registered display text avoids obsolete economy
	# promises from the historical V0.6 catalog. Hidden public backs keep their
	# separate presentation path and never enter this definition lookup.
	var registered_definition := _v075_card_definition(definition_id)
	var player: Dictionary
	var owned_hand: bool = card.get("projection_role") == "private_hand_card" and card.get("authority_zone") == "general_hand"
	if owned_hand:
		var trade: Dictionary = _v075_snapshot.get("standard_trade_public", {})
		var standard_trade: bool = not _chapter_table and _standard_goods_placement_visible() and trade.get("available") == true
		player = CurrentCardPlayerText.for_owned_hand(registered_definition, _commodity_candidate_enabled(), standard_trade)
	else:
		player = CurrentCardPlayerText.for_registered_card(registered_definition)
	if player.is_empty():
		var catalog_definition := CARD_RUNTIME_CATALOG_V06.card_snapshot(catalog_id)
		player = catalog_definition.get("player", {}) as Dictionary
	var card_type := str(registered_definition.get("card_type", card.get("card_type", "card")))
	var color_id := str(registered_definition.get("primary_color", card.get("primary_color", "industry")))
	var level := int(registered_definition.get("level", card.get("level", 1)))
	var domain := _v075_card_domain(definition_id)
	var instance_id := str(card.get("instance_id", ""))
	var matching_actions: Array = []
	for option_variant in _v075_snapshot.get("legal_actions", []) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		if str(option.get("card_instance_id", "")) == instance_id:
			matching_actions.append(option.duplicate(true))
	var phase := str(_v075_snapshot.get("phase", "idle"))
	var submission_locked := bool(_v075_snapshot.get("submission_locked", false))
	var pending := _pending_public_card_instance_ids.has(instance_id)
	var asset_affordability := _card_submission_asset_affordability(instance_id)
	var assets_affordable := bool(asset_affordability.get("accepted", true))
	var actionable := phase == "submission" and not submission_locked \
		and not pending and not matching_actions.is_empty() and assets_affordable
	var target_type := ""
	var target_label := ""
	if not matching_actions.is_empty():
		var first_action := matching_actions[0] as Dictionary
		target_type = str(first_action.get("target_type", ""))
		if target_type.is_empty():
			if not str(first_action.get("target_region_id", "")).is_empty():
				target_type = "区域"
			elif not str(first_action.get("target_monster_source_instance_id", "")).is_empty():
				target_type = "怪兽"
			elif not str(first_action.get("facility_type", "")).is_empty():
				target_type = "设施"
		var target_region_id := str(first_action.get("target_region_id", ""))
		if not target_region_id.is_empty():
			target_label = _region_label(target_region_id)
	if owned_hand and registered_definition.get("origin_class") == "starter_bootstrap" and card_type in ["factory", "market"]:
		target_label = _starter_target_region if not instance_id.is_empty() and instance_id == _starter_target_card_id else tr("选择区域")
	if target_type.is_empty():
		# Read only the authored display target; never reconstruct private
		# targets when this card has no authorized action option.
		target_type = str(player.get(
			"target",
			player.get("target_type", "区域" if domain == "facility" else "私密目标")
		))
	var use_case := str(player.get(
		"use_case",
		player.get("purpose", {
			"facility": "建设设施",
			"monster": "制造地图压力",
			"military": "指挥军队",
		}.get(domain, "执行行动"))
	))
	var legality_state := "可出牌" if actionable else "不可用"
	var disabled_reason := ""
	if pending:
		disabled_reason = "已提交，等待公开结算"
	elif phase != "submission":
		disabled_reason = "等待出牌窗口"
	elif submission_locked:
		disabled_reason = "本轮已锁定"
	elif not assets_affordable:
		var feedback := _submission_asset_feedback(str(asset_affordability.get("reason_code", "")), instance_id)
		legality_state = str(feedback.legality_state)
		disabled_reason = str(feedback.disabled_reason)
	elif matching_actions.is_empty():
		disabled_reason = "暂无合法目标或资源"
	var name := str(player.get(
		"name",
		_card_type_label(definition_id)
	))
	var short_effect := str(player.get(
		"short_effect",
		"选择合法目标并提交到公开排列。"
		if domain == "facility"
		else "选择合法私密目标并执行直接行动。"
	))
	var illustration_key := str(
		CARD_ILLUSTRATION_CATALOG.presentation_key_for_card(catalog_id)
	)
	var illustration_path := ""
	var authored_tabletop_art := false
	if illustration_key.is_empty():
		illustration_path = TabletopCardArtwork.path_for_definition(definition_id, card_type)
		if not illustration_path.is_empty():
			authored_tabletop_art = true
		elif domain in ["monster", "military"]:
			var descriptor := V075CardDefinitionRegistry.presentation_descriptor(
				definition_id
			)
			illustration_path = str(descriptor.get("resource_path", ""))
	var cost_label := str(player.get(
		"cost",
		"%d %s" % [
			int(card.get("primary_asset_cost", 0)),
			_combat_color_label(color_id),
		]
	))
	# The actual owned instance remains the cost display authority. Registered
	# definitions provide the same static cost for an owned transition DTO,
	# which may omit instance fields. Purchase cash is a separate quote.
	if card.has("primary_asset_cost") or registered_definition.has("primary_asset_cost"):
		var primary_cost := int(card.get("primary_asset_cost", registered_definition.get("primary_asset_cost", 0)))
		cost_label = tr("免费") if primary_cost == 0 else tr("%d %s资产") % [
			primary_cost,
			tr(_combat_color_label(color_id)),
		]
	var result := {
		"name": name,
		"effect": short_effect,
		"summary": short_effect,
		"short_effect": short_effect,
		"full_effect": str(player.get("effect", short_effect)),
		"requirement": str(player.get("requirement", player.get("play_requirement", player.get("condition", "")))),
		"type": str(player.get("type", card_type)),
		"rank": str(player.get(
			"rank",
			CurrentCardPlayerText.rank_label(level)
		)),
		"cost": cost_label,
		"kind": card_type,
		"route": _combat_color_label(color_id),
		"use_case": use_case,
		"purpose": use_case,
		"target": target_label if not target_label.is_empty() else target_type,
		"target_type": target_type,
		"legality_state": legality_state,
		"play_state": legality_state,
		"action_state": legality_state,
		"disabled": not actionable,
		"drop_valid": actionable,
		"disabled_reason": disabled_reason,
		"block_reason": disabled_reason,
		"actions": _presentation_actions_for_card(matching_actions, use_case),
		"keywords": [
			{"text": use_case, "tooltip": tr("用途：%s") % tr(use_case), "accent": Color("#fde68a")},
			{"text": target_type, "tooltip": tr("目标类型：%s") % tr(target_type), "accent": Color("#bfdbfe")},
			{"text": legality_state, "tooltip": disabled_reason if not disabled_reason.is_empty() else "当前可以提交", "accent": Color("#86efac") if actionable else Color("#fca5a5")},
		],
		"keywords_authoritative": true,
		"accent": COLOR_VALUES.get(color_id, Color.WHITE),
		"presentation": "dock_mini",
		"illustration_key": illustration_key,
		"illustration_path": illustration_path,
		"illustration_profile": {
			"source_type": "authored" if authored_tabletop_art else "open_source_placeholder",
			"visual_source_id": definition_id,
			"fit_mode": "cover" if authored_tabletop_art else "contain",
			"tint_mode": "preserve",
			"overlay_intensity": 0.16 if authored_tabletop_art else 0.35,
		},
		"illustration_silent_fallback": true,
		"card_frame_key": "card.frame.normal",
	}
	if player.has("starter_face_effect"):
		result["starter_face_effect"] = player["starter_face_effect"]
	result["tooltip"] = ReadableCardDetail.authorized_text(result) + "\n" + tr("右键查看完整详情")
	return result


func _presentation_actions_for_card(
	matching_actions: Array,
	use_case: String
) -> Array:
	var result: Array = []
	for option_variant in matching_actions:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		result.append({
			"label": "%s · %s" % [
				tr(use_case),
				tr(_binding_target_label(option)),
			],
			"disabled": false,
		})
	return result


func _fit_hand_cards_to_single_row() -> void:
	if not is_inside_tree():
		return
	var started_usec := Time.get_ticks_usec() if _v076_ui_process_cpu_profile_enabled else 0
	var hand_scroll := (
		$RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody/HandScroll
		as ScrollContainer
	)
	hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand_scroll.follow_focus = false
	hand_scroll.clip_contents = true
	var available_width := maxf(hand_scroll.size.x, 1.0)
	var compact_view := get_viewport_rect().size.x < 1500.0 \
		or get_viewport_rect().size.y < 880.0
	var narrow_view := get_viewport_rect().size.x < 720.0
	# The rail can briefly contain stale/hidden controls while a projection
	# refresh is settling.  Size the row from the cards the player can actually
	# see, rather than from raw child count (which made a one-card commodity
	# projection inherit the five-card expansion model).
	var visible_card_count := 0
	for child_variant in _hand_rail.get_children():
		var child := child_variant as Control
		if child == null or not child.visible:
			continue
		if not child.has_method("debug_snapshot"):
			continue
		visible_card_count += 1
	var card_count := maxi(1, visible_card_count)
	var rail_separation := 6
	var fit_width := (
		available_width
		- 16.0
		- float(rail_separation) * float(card_count - 1)
	) / float(card_count)
	var min_width := 48.0 if narrow_view else (68.0 if compact_view else 84.0)
	var max_width := 76.0 if narrow_view else (116.0 if compact_view else 132.0)
	var card_width := clampf(fit_width, min_width, max_width)
	var card_height_budget := _hand_card_height_budget()
	var card_height := minf(card_width * 4.0 / 3.0, card_height_budget)
	# Only overlap when the actual lane cannot contain the minimum-size row.
	# Desktop lanes have enough room: do not cover neighboring names/ranks.
	if _active_hand_category != "commodity" and card_width * float(card_count) + float(rail_separation * (card_count - 1)) > available_width - 16.0:
		rail_separation = -int(ceil(maxf(
			0.0,
			(card_width * float(card_count) - available_width + 16.0) / float(maxi(card_count - 1, 1))
		)))
	_hand_rail.add_theme_constant_override("separation", rail_separation)
	var rail_height := _hand_card_rail_height(card_height)
	hand_scroll.custom_minimum_size.y = rail_height
	# ScrollContainer sizes its child from the child's minimum unless the rail
	# explicitly participates in horizontal expansion.  Without this flag the
	# five cards remain packed into their fallback-width cluster at the left
	# edge even though the viewport has a full hand lane available.
	_hand_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_rail.alignment = BoxContainer.ALIGNMENT_CENTER
	_hand_rail.custom_minimum_size = Vector2(0.0, rail_height)
	for child in _hand_rail.get_children():
		if child is Control and child != _empty_goods_link:
			(child as Control).custom_minimum_size = Vector2(
				card_width,
				card_height
			)
			(child as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			(child as Control).size_flags_vertical = Control.SIZE_SHRINK_END
			(child as Control).size_flags_stretch_ratio = 0.0
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_hand_row_fit", Time.get_ticks_usec() - started_usec)


func _hand_card_rail_height(card_height: float) -> float:
	# Reserve the existing face animation above its resting bottom alignment.
	# The face grows around its center, so lift alone is not enough headroom.
	return ceil(card_height + V075InteractiveCardFace.HOVER_LIFT_PX
		+ card_height * (V075InteractiveCardFace.HOVER_SCALE - 1.0) * 0.5)


func _hand_card_height_budget() -> float:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x < 720.0:
		return 96.0
	if viewport_size.y < 820.0:
		return 116.0
	return 132.0 if viewport_size.x < 1500.0 or viewport_size.y < 880.0 else 156.0


# The inherited row contains a label followed by the earlier, later and remove buttons.
enum QueueRowColumn { LABEL, EARLIER, LATER, REMOVE }

func _refresh_queue() -> void:
	var focused := get_viewport().gui_get_focus_owner() as Button
	var focused_action_id := ""
	var focused_column := -1
	if focused != null and focused.has_focus(true) and _queue_rail.is_ancestor_of(focused):
		focused_action_id = str(focused.get_parent().get_meta(&"queue_action_id", ""))
		focused_column = focused.get_index()

	super._refresh_queue()
	var actions := _snapshot.get("queued_actions", []) as Array
	var restore: Button
	for index in range(actions.size()):
		var action := actions[index] as Dictionary
		var action_id := str(action.get("action_id", ""))
		var row := _queue_rail.get_child(index)
		row.set_meta(&"queue_action_id", action_id)
		_refresh_facility_queue_row(index, row, action)
		if focused_action_id.is_empty() or action_id != focused_action_id:
			continue
		restore = row.get_child(focused_column) as Button
		if restore.disabled and focused_column == QueueRowColumn.EARLIER:
			restore = row.get_child(QueueRowColumn.LATER) as Button
		elif restore.disabled and focused_column == QueueRowColumn.LATER:
			restore = row.get_child(QueueRowColumn.EARLIER) as Button

	if restore != null and not restore.disabled and restore.is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null:
		# Only this existing restore of the same local remove button may carry
		# a buffered withdrawal across the row's replacement.
		if not _keyboard_withdraw_return.is_empty() and actions.size() == 1 and focused_column == QueueRowColumn.REMOVE \
				and focused.get_instance_id() == _keyboard_withdraw_return.source and focused_action_id == _keyboard_withdraw_return.action_id \
				and (actions[0] as Dictionary).get("actor_id") == _keyboard_withdraw_return.viewer:
			_keyboard_withdraw_return.source = restore.get_instance_id()
		restore.grab_focus()
		# The rebuilt row receives its final coordinates during container sorting.
		_reveal_rebuilt_queue_focus.call_deferred(restore.get_instance_id())


func _emit_intent(intent_kind: String, parameters: Dictionary = {}) -> void:
	if intent_kind in ["sample.accelerate", "ui.pacing.fast_forward_next_decision"]:
		return
	if intent_kind == "ui.pacing.set" and parameters.get("multiplier") not in [0, 1]:
		return
	if intent_kind not in ["ui.pacing.set", "new_game.start"] \
			and not _opening_play.is_empty() and _opening_submission_open() \
			and int(_opening_play.get("batch_number", -1)) < int(_v075_snapshot.get("batch_number", -1)):
		_opening_play["next_player_intent"] = true
	if intent_kind == "queue.remove":
		_keyboard_withdraw_return.clear()
		if _withdraw_accept_button_id != 0 and is_instance_valid(_flow):
			var pending := _keyboard_withdraw_context(str(parameters.get("action_id", "")))
			_withdraw_accept_button_id = 0
			if not pending.is_empty():
				# The rules owner can answer synchronously inside signal delivery.
				var typed: Variant = _flow.call("issue_intent", intent_kind, parameters)
				if not (typed is Dictionary):
					_show_toast("typed_intent_build_failed", false)
					return
				var intent := typed as Dictionary
				var id := str(intent.get("intent_id", ""))
				if not id.is_empty():
					pending.intent_id = id
					_keyboard_withdraw_return = pending
				application_intent_requested.emit(intent.duplicate(true))
				return
	super._emit_intent(intent_kind, parameters)


func _keyboard_withdraw_context(action_id: String) -> Dictionary:
	var button := get_viewport().gui_get_focus_owner() as Button
	var queue: Array = _v075_snapshot.get("queued_actions", [])
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	if button == null or button.get_instance_id() != _withdraw_accept_button_id or button.get_parent().get_meta(&"queue_action_id", "") != action_id:
		return {}
	if queue.size() != 1 or action_id.is_empty() or viewer.is_empty() or viewer != _viewer_player_id or not _withdraw_table_open():
		return {}
	if str(_v075_snapshot.get("match_id", "")).is_empty() or int(_v075_snapshot.get("batch_number", 0)) <= 0:
		return {}
	var action := queue[0] as Dictionary
	var card_id := str(action.get("card_instance_id", ""))
	if action.get("action_id") != action_id or action.get("actor_id") != viewer or action.get("authority_zone") != "committed_escrow" or card_id.is_empty():
		return {}
	var facts: Dictionary = (_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {})
	for entry: Dictionary in facts.get("committed_escrow", []):
		if entry.get("instance_id") == card_id and _hand_card_by_id(card_id).is_empty():
			return {"source": button.get_instance_id(), "action_id": action_id, "card_id": card_id, "match_id": _v075_snapshot.get("match_id"),
				"batch": _v075_snapshot.get("batch_number"), "viewer": viewer, "accepted": false, "buffered": false}
	return {}


func _withdraw_table_open() -> bool:
	return _active_hand_category == "general" and _table_keyboard_shortcuts_allowed() \
			and _v075_snapshot.get("phase") == "submission" and not bool(_v075_snapshot.get("submission_locked", false))


func _on_withdraw_focus_changed(owner: Control) -> void:
	if not _keyboard_withdraw_return.is_empty() and owner != null and owner.get_instance_id() != _keyboard_withdraw_return.source:
		_keyboard_withdraw_return.clear()


func _finish_keyboard_withdraw_return() -> void:
	# The request has returned and the local publication queue is drained.
	# Consume the result once, including missing receipts and incomplete returns.
	var pending := _keyboard_withdraw_return
	_keyboard_withdraw_return = {}
	if not pending.accepted or get_viewport().gui_get_focus_owner() != null or not _withdraw_table_open():
		return
	if pending.viewer != _viewer_player_id or not (_v075_snapshot.get("queued_actions", []) as Array).is_empty():
		return
	if _hand_card_by_id(pending.card_id).is_empty():
		return
	var card := _hand_card_control_by_id(pending.card_id) as V075InteractiveCardFace
	if card != null and card.is_visible_in_tree() and card.focus_mode == Control.FOCUS_ALL:
		var payload := card.payload()
		if payload.get("authority_zone") == "general_hand" and payload.get("projection_role") == "private_hand_card":
			card.grab_focus()


func _reveal_rebuilt_queue_focus(button_id: int) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and focused.get_instance_id() == button_id and focused.has_focus(true):
		var queue_scroll := _queue_rail.get_parent() as ScrollContainer
		queue_scroll.ensure_control_visible(focused)


func _v076_queue_control_minimum_height(viewport_size: Vector2) -> float:
	if viewport_size.y >= 820.0 or _current_action_mode != "idle":
		return 0.0
	# Only the compact idle prompt yields space to a real queue control row.
	# Active actions, empty queues and tall viewports retain the authored layout.
	for child_variant in _queue_rail.get_children():
		var row := child_variant as HBoxContainer
		if row != null and row.visible and not row.is_queued_for_deletion():
			return ceilf(row.get_combined_minimum_size().y)
	return 0.0


func _update_v076_queue_control_minimum(viewport_size: Vector2) -> bool:
	var queue_scroll := _queue_rail.get_parent() as ScrollContainer
	var minimum := _v076_queue_control_minimum_height(viewport_size)
	var compact_idle_queue := minimum > 0.0
	var title_visible := not compact_idle_queue
	var panel_minimum := 0.0 if compact_idle_queue else _v076_current_action_panel_authored_minimum_y
	var changed := false
	# Keep child detail/button minima authoritative. The compact idle case
	# removes only the repeated title and the panel's passive authored floor.
	if _current_action_title.visible != title_visible:
		_current_action_title.visible = title_visible
		changed = true
	if not is_equal_approx(_current_action_panel.custom_minimum_size.y, panel_minimum):
		_current_action_panel.custom_minimum_size.y = panel_minimum
		changed = true
	if not is_equal_approx(queue_scroll.custom_minimum_size.y, minimum):
		queue_scroll.custom_minimum_size.y = minimum
		changed = true
	var details_min_y := 48.0
	if viewport_size.y <= 820.0 and is_instance_valid(_current_action_reason) and _current_action_reason.visible:
		var two_lines := _current_action_details.get_line_height(0) * 2 + _current_action_details.get_theme_constant("line_spacing")
		details_min_y = maxf(32.0, float(two_lines))
	if is_instance_valid(_current_action_details_scroll) and not is_equal_approx(_current_action_details_scroll.custom_minimum_size.y, details_min_y):
		_current_action_details_scroll.custom_minimum_size.y = details_min_y
		changed = true
	return changed

func _apply_v076_short_viewport_dock_density(viewport_size: Vector2) -> void:
	var short_view := viewport_size.y < 820.0
	var dock_margin := (
		$RootMargin/Shell/DockPanel/DockMargin as MarginContainer
	)
	var dock_rows := (
		$RootMargin/Shell/DockPanel/DockMargin/DockRows as VBoxContainer
	)
	var command_row := dock_rows.get_node("CommandRow") as HBoxContainer
	var command_minimum := SHORT_VIEWPORT_COMMAND_ROW_MIN_HEIGHT if short_view else 0.0
	var command_minimum_changed := not is_equal_approx(command_row.custom_minimum_size.y, command_minimum)
	if command_minimum_changed:
		command_row.custom_minimum_size.y = command_minimum
	var queue_minimum_changed := _update_v076_queue_control_minimum(viewport_size)
	var dock_body := dock_rows.get_node_or_null("DockBody") as HBoxContainer
	var queue_title := dock_body.get_node_or_null(
		"QueuePanel/QueueRows/QueueTitle"
	) as Label
	# Preserve the original 39px CommandRow/buttons and header. The compact
	# budget comes only from redundant projection and passive whitespace.
	# The category tab remains the compact access to the same viewer-private
	# commodity inventory. Hide only its duplicated horizontal projection.
	# Restore first on a later tall viewport so a compact pass cannot leave a
	# stale underestimated desktop minimum.
	if is_instance_valid(_commodity_hand_preview_panel):
		var show_duplicate_preview := _show_goods_preview(viewport_size)
		var desired_margin := 2 if short_view else 5
		var desired_separation := 1 if short_view else 4
		var desired_tab_tooltip := _compact_goods_tab_help(show_duplicate_preview)
		var density_changed := (
			dock_margin.get_theme_constant("margin_top") != desired_margin
			or dock_margin.get_theme_constant("margin_bottom") != desired_margin
			or dock_rows.get_theme_constant("separation") != desired_separation
		)
		var preview_layout_changed := (
			_commodity_hand_preview_panel.visible != show_duplicate_preview
			or (
				not show_duplicate_preview
				and _commodity_hand_preview_panel.custom_minimum_size != Vector2.ZERO
			)
		)
		var queue_title_changed := (
			is_instance_valid(queue_title)
			and queue_title.visible == short_view
		)
		var minimum_layout_changed := (
			density_changed or preview_layout_changed or queue_title_changed
			or command_minimum_changed or queue_minimum_changed
		)
		if density_changed:
			dock_margin.add_theme_constant_override("margin_top", desired_margin)
			dock_margin.add_theme_constant_override("margin_bottom", desired_margin)
			dock_rows.add_theme_constant_override("separation", desired_separation)
		if queue_title_changed:
			# The short dock already identifies the current action. Remove only this
			# repeated heading; the action details, reason, buttons and queue remain.
			queue_title.visible = not short_view
		if not show_duplicate_preview:
			var focus_owner := get_viewport().gui_get_focus_owner()
			if focus_owner != null and _commodity_hand_preview_panel.is_ancestor_of(focus_owner):
				_commodity_hand_tab_button.grab_focus()
		_commodity_hand_tab_button.tooltip_text = desired_tab_tooltip
		_commodity_hand_preview_panel.visible = show_duplicate_preview
		_commodity_hand_preview_panel.mouse_filter = (
			Control.MOUSE_FILTER_PASS
			if show_duplicate_preview
			else Control.MOUSE_FILTER_IGNORE
		)
		if not show_duplicate_preview:
			_commodity_hand_preview_panel.custom_minimum_size = Vector2.ZERO
		# Re-invalidating an unchanged compact tree here discards the two-frame
		# leaf-to-parent settle that called this layout pass. Only a real density or
		# preview visibility/floor transition needs another propagation.
		if minimum_layout_changed:
			_invalidate_v076_dock_minimum_chain()


func _invalidate_v076_dock_minimum_chain() -> void:
	_invalidate_v076_dock_minimum_leaves()
	_invalidate_v076_dock_minimum_parents()


func _invalidate_v076_dock_minimum_leaves() -> void:
	var started_usec := Time.get_ticks_usec() if _v076_ui_process_cpu_profile_enabled else 0
	var dock_body := (
		$RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody
		as HBoxContainer
	)
	var hand_scroll := dock_body.get_node("HandScroll") as ScrollContainer
	var queue_panel := dock_body.get_node("QueuePanel") as PanelContainer
	var queue_rows := queue_panel.get_node("QueueRows") as VBoxContainer
	var queue_scroll := queue_rows.get_node("QueueScroll") as ScrollContainer
	# Set the row floor before the existing two-frame leaf-to-parent settle.
	_update_v076_queue_control_minimum(get_viewport_rect().size)
	for control_variant in [
		_current_action_details,
		_current_action_reason,
		_current_action_panel,
		_hand_rail,
		hand_scroll,
		_commodity_hand_preview_rail,
		_commodity_hand_preview_panel,
		_queue_rail,
		queue_scroll,
		queue_rows,
		queue_panel,
	]:
		var control := control_variant as Control
		if is_instance_valid(control):
			control.update_minimum_size()
	for container_variant in [queue_rows, queue_panel]:
		var container := container_variant as Container
		if is_instance_valid(container):
			container.queue_sort()
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_dock_leaf_invalidate", Time.get_ticks_usec() - started_usec)


func _invalidate_v076_dock_minimum_parents() -> void:
	var started_usec := Time.get_ticks_usec() if _v076_ui_process_cpu_profile_enabled else 0
	var dock_panel := $RootMargin/Shell/DockPanel as Container
	var dock_margin := $RootMargin/Shell/DockPanel/DockMargin as MarginContainer
	var dock_rows := $RootMargin/Shell/DockPanel/DockMargin/DockRows as VBoxContainer
	var dock_body := dock_rows.get_node("DockBody") as HBoxContainer
	for container in [dock_body, dock_rows, dock_margin, dock_panel]:
		container.update_minimum_size()
		container.queue_sort()
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_dock_parent_invalidate", Time.get_ticks_usec() - started_usec)


func _v076_dock_minimum_settle_signature() -> String:
	return JSON.stringify([
		str(get_viewport_rect().size),
		_active_hand_category,
		_current_action_mode,
		_current_action_title.text,
		_current_action_details.text,
		_current_action_reason.text,
		_current_action_reason.visible,
		_current_action_confirm_button.text,
		_current_action_confirm_button.visible,
		_general_hand_tab_button.text,
		_commodity_hand_tab_button.text,
		_commodity_hand_preview_content_revision,
		_hand_rail.get_child_count(),
		_commodity_hand_preview_rail.get_child_count(),
		(_snapshot.get("queued_actions", []) as Array).size(),
		_v076_queue_control_minimum_height(get_viewport_rect().size),
	])


func _schedule_v076_dock_minimum_settle(include_tall := false) -> void:
	if not is_inside_tree():
		return
	var signature := _v076_dock_minimum_settle_signature()
	if not include_tall and get_viewport_rect().size.y >= 820.0:
		return
	if signature == _v076_dock_minimum_settle_last_signature:
		return
	_v076_dock_minimum_settle_last_signature = signature
	if _v076_dock_minimum_settle_scheduled:
		if _v076_dock_minimum_settle_in_progress:
			_v076_dock_minimum_settle_reschedule_required = true
		return
	_v076_dock_minimum_settle_scheduled = true
	call_deferred("_prepare_v076_dock_minimum_settle")


func _prepare_v076_dock_minimum_settle() -> void:
	if not is_inside_tree():
		_v076_dock_minimum_settle_in_progress = false
		_v076_dock_minimum_settle_reschedule_required = false
		_v076_dock_minimum_settle_scheduled = false
		return
	_v076_dock_minimum_settle_in_progress = true
	_v076_dock_minimum_settle_reschedule_required = false
	# Godot propagates descendant minima one container level at a time. Let the
	# leaves settle before invalidating the parent chain, then measure only after
	# the parent containers have also completed their queued sort.
	_invalidate_v076_dock_minimum_leaves()
	await get_tree().process_frame
	if not is_inside_tree():
		_v076_dock_minimum_settle_in_progress = false
		_v076_dock_minimum_settle_reschedule_required = false
		_v076_dock_minimum_settle_scheduled = false
		return
	_invalidate_v076_dock_minimum_parents()
	await get_tree().process_frame
	if not is_inside_tree():
		_v076_dock_minimum_settle_in_progress = false
		_v076_dock_minimum_settle_reschedule_required = false
		_v076_dock_minimum_settle_scheduled = false
		return
	_apply_single_viewport_layout()
	_v076_dock_minimum_settle_completed_count += 1
	_v076_dock_minimum_settle_in_progress = false
	if _v076_dock_minimum_settle_reschedule_required:
		_v076_dock_minimum_settle_reschedule_required = false
		call_deferred("_prepare_v076_dock_minimum_settle")
		return
	_v076_dock_minimum_settle_scheduled = false


func _v076_dock_available_height() -> float:
	var viewport_size := get_viewport_rect().size
	var header := $RootMargin/Shell/Header as Control
	var track_panel := $RootMargin/Shell/TrackPanel as Control
	var table_area := $RootMargin/Shell/TableArea as HBoxContainer
	var target_panel := $RootMargin/Shell/TargetPanel as Control
	var compact := viewport_size.x < 1500.0 or viewport_size.y < 880.0
	var wide := viewport_size.x >= 1840.0 and viewport_size.y >= 1000.0
	# Mirror _apply_single_viewport_layout's exact floors. Direct-child
	# intrinsic measurement excludes TableArea/PlanetBoard custom heights left
	# by a prior viewport; at settled 1366x768 it is 229px, including the 188px
	# planet and production chrome. The old 220px constant overstates by 9.
	var header_height := maxf(
		82.0 if compact else 88.0,
		header.get_minimum_size().y
	)
	var track_height := maxf(
		144.0 if compact else (154.0 if wide else 148.0),
		track_panel.get_minimum_size().y
	)
	var table_intrinsic_height := 0.0
	for child_variant in table_area.get_children():
		var table_child := child_variant as Control
		if table_child != null and table_child.visible:
			table_intrinsic_height = maxf(
				table_intrinsic_height,
				table_child.get_minimum_size().y
			)
	var min_planet_h := _single_table_min_planet_height(viewport_size)
	var table_height := maxf(
		min_planet_h,
		minf(table_intrinsic_height, min_planet_h) if viewport_size.y < 756.0 else table_intrinsic_height
	)
	var target_height := maxf(
		34.0 if compact else 38.0,
		target_panel.get_minimum_size().y
	)
	var fixed_non_dock_height := (
		header_height
		+ track_height
		+ table_height
		+ target_height
		# V075 applies 3px immediately after this measurement. Do not reuse
		# inherited V074's 2px and overstate the dock budget by 4px.
		+ 3.0 * 4.0
	)
	return maxf(1.0, _single_table_available_height() - fixed_non_dock_height)


func _update_hand_dock_minimum_height(facts: Dictionary = {}) -> void:
	var dock_panel := $RootMargin/Shell/DockPanel as Control
	if dock_panel == null:
		return
	if facts.is_empty():
		facts = ((_v075_snapshot.get("personal_dbg", {}) as Dictionary).get(
			"facts", {}
		) as Dictionary)
	var inventory := facts.get("commodity_inventory", []) as Array
	var viewport_size := get_viewport_rect().size
	_apply_v076_short_viewport_dock_density(viewport_size)
	var narrow := viewport_size.x < 720.0
	var preview_height := 54.0 if inventory.is_empty() else (82.0 if viewport_size.x < 900.0 else 104.0)
	var hand_height := _hand_card_rail_height(_hand_card_height_budget())
	if narrow:
		hand_height = minf(hand_height, 96.0)
	# Remove only this control's former custom floor before measuring. Child
	# minimums, the PanelContainer stylebox and all hit targets stay authoritative,
	# so an unresolved overflow remains red instead of being force-clipped.
	dock_panel.custom_minimum_size.y = 0.0
	dock_panel.update_minimum_size()
	var planned_content_floor := maxf(
		hand_height,
		preview_height if viewport_size.y >= 820.0 else 0.0
	)
	var required_height := maxf(
		dock_panel.get_minimum_size().y,
		planned_content_floor
	)
	var available_max := _v076_dock_available_height()
	dock_panel.custom_minimum_size.y = minf(required_height, available_max)


func _on_commodity_inventory_activated(payload: Dictionary) -> void:
	if _v076_screen_steps_blocks_input():
		return
	if _action_submission_pending:
		return
	# Activation is only a locator. Never authorize or display an arbitrary
	# card-face payload: resolve it in this viewer's current private inventory.
	var card := _commodity_card_by_id(str(payload.get("instance_id", "")))
	if card.is_empty():
		_show_toast("商品已离开你的库存，请重新选择", false)
		return
	_clear_selected_card()
	_selected_track_item = {}
	_selected_commodity_item = card
	_pending_confirm_binding = {}
	_current_action_mode = "commodity_info"
	_current_action_source_surface = "commodity_inventory"
	_current_action_started_msec = Time.get_ticks_msec()
	ReadableCardDetail.close_for(self)
	_collapse_public_arrangement_for_target_selection()
	_render_commodity_action_popup()
	_refresh_targets()
	_refresh_hand()


func _standard_goods_placement_visible() -> bool:
	return _v075_snapshot.get("standard_goods_placements") is Array and not _viewer_player_id.is_empty() and _v075_snapshot.get("viewer_id") == _viewer_player_id


func _goods_installation_enabled() -> bool:
	return _commodity_candidate_enabled() or _standard_goods_placement_visible()


func _standard_goods_at(region_id: String) -> Array:
	if not _standard_goods_placement_visible():
		return []
	var visible := []
	for row: Dictionary in _v075_snapshot.standard_goods_placements:
		if row.region_id == region_id:
			var entry := row.duplicate()
			# Refresh an open inspector only when the displayed whole-unit total changes.
			if entry.has("work_total_milliunits"):
				entry["work_total_units"] = int(entry.work_total_milliunits) / 1000
				entry.erase("work_total_milliunits")
			visible.append(entry)
	return visible


func _refresh_open_region_work() -> void:
	if _shown_standard_goods.is_empty() or _region_display_id.is_empty() or not _region_popup.is_visible_in_tree() \
			or _region_popup_body.text != _region_display_body or not _standard_goods_placement_visible() \
			or _v075_snapshot.get("phase") != "submission" or not is_instance_valid(_v075_flow) or not _v075_flow.has_method("local_region_work_totals"):
		return
	var ids := []
	for shown: Dictionary in _shown_standard_goods:
		ids.append(shown.installation_id)
	var totals: Dictionary = _v075_flow.call("local_region_work_totals", _viewer_player_id, _v075_snapshot.match_id, _v075_snapshot.batch_id, _region_display_id, ids)
	var placements: Array = _v075_snapshot.standard_goods_placements
	var updated: Array = []
	for index in placements.size():
		var row: Dictionary = placements[index]
		var total: Variant = totals.get(row.installation_id)
		if typeof(total) == TYPE_INT and int(total) / 1000 != int(row.get("work_total_milliunits", 0)) / 1000:
			if updated.is_empty():
				updated = placements.duplicate()
			var fresh := row.duplicate()
			fresh["work_total_milliunits"] = total
			updated[index] = fresh
	if not updated.is_empty():
		_v075_snapshot = _v075_snapshot.duplicate()
		_v075_snapshot["standard_goods_placements"] = updated
		_sync_open_region_inspector(true)


func _format_standard_cents(cents: int) -> String:
	var whole := cents / 100
	var rem := cents % 100
	return tr("%d.%02d（%d 分）", &"standard_install") % [whole, rem, cents]


func _standard_trade_region_gdp_cents(region_id: String) -> int:
	var pub := _v075_snapshot.get("standard_trade_public", {}) as Dictionary
	var by_region := pub.get("region_commodity_gdp_cents", {}) as Dictionary
	return int(by_region.get(region_id, 0)) if by_region.get(region_id) is int else 0


func _standard_trade_quote_price_cents(product_id: String) -> int:
	var pub := _v075_snapshot.get("standard_trade_public", {}) as Dictionary
	var market := pub.get("public_market_snapshot", {}) as Dictionary
	var quotes := market.get("quotes_by_product", {}) as Dictionary
	var row := quotes.get(product_id, {}) as Dictionary
	return int(row.get("price_cents", 0)) if row.get("price_cents") is int else 0


func _standard_public_market() -> Dictionary:
	var trade: Dictionary = _v075_snapshot.get("standard_trade_public", {})
	var market: Dictionary = trade.get("public_market_snapshot", {})
	if trade.get("available") != true or market.get("available") != true or market.get("visibility_scope") != "public" or market.get("currency_scale") != 100:
		return {}
	return market


func _standard_goods_quote_text(product: String, commodity: String) -> String:
	var row: Dictionary = _standard_public_market().get("quotes_by_product", {}).get(product, {})
	var cents: Variant = row.get("price_cents")
	if row.get("product_id") != product or row.get("commodity_id") != commodity or not cents is int or cents <= 0:
		return ""
	var price := "%d.%02d" % [int(cents) / 100, int(cents) % 100]
	return tr("当前市价每件 $%s。交货时按当时市价结算。", &"standard_install") % price


func _sync_standard_trade_map_surface(snapshot: Dictionary) -> void:
	if not is_instance_valid(_planet_board):
		return
	var trade_public := snapshot.get("standard_trade_public", {}) as Dictionary
	if trade_public.is_empty() or not bool(trade_public.get("available", false)):
		return
	var flow_snapshot := trade_public.get("public_flow_snapshot", {}) as Dictionary
	var geometry := trade_public.get("route_geometry_by_route_id", {}) as Dictionary
	var world_seconds := float(trade_public.get("world_effective_seconds", 0.0))
	var sig := "%s|%d|%d|%d" % [
		str(snapshot.get("match_id", "")),
		int(flow_snapshot.get("public_revision", -1)),
		(flow_snapshot.get("rows", []) as Array).size(),
		geometry.size(),
	]
	if sig == _last_standard_trade_flow_signature:
		return
	var normalized: Dictionary = StandardRoutePublicSnapshot.new().apply_dictionary({
		"source_bound": true,
		"public_flow_snapshot": flow_snapshot,
		"route_geometry_by_route_id": geometry,
		"world_effective_seconds": world_seconds,
	}).to_ui_dictionary()
	if normalized.is_empty() or not bool(normalized.get("source_bound", false)):
		return
	_last_standard_trade_flow_signature = sig
	var board := _planet_board as SpaceSyndicatePlanetBoard
	if not is_instance_valid(board):
		return
	var maps: Array = [board.get_embedded_map_view(), board.fullscreen_map_view]
	for view_variant in maps:
		var map_view := view_variant as Control
		if not is_instance_valid(map_view):
			continue
		if map_view.has_method("set_optional_route_public_geometry"):
			map_view.call("set_optional_route_public_geometry", normalized.get("route_geometry_by_route_id", {}))
		if map_view.has_method("set_optional_route_public_snapshot"):
			map_view.call("set_optional_route_public_snapshot", normalized.get("public_flow_snapshot", {}), float(normalized.get("world_effective_seconds", -1.0)))
	board.refresh_selected_goods_report()
	_dispatch_real_cargo_transit_events(snapshot, board)


func _dispatch_real_cargo_transit_events(snapshot: Dictionary, board: SpaceSyndicatePlanetBoard) -> void:
	if not is_instance_valid(board) or not board.has_method("play_real_cargo_transit"):
		return
	var own_sales_v: Variant = snapshot.get("standard_goods_own_sales", [])
	var own_matched_routes: Dictionary = {}
	if own_sales_v is Array:
		for sale_v in (own_sales_v as Array):
			if not (sale_v is Dictionary):
				continue
			var sale := sale_v as Dictionary
			var rid := str(sale.get("receipt_id", "")).strip_edges()
			if rid.is_empty():
				continue
			var route_key := "%s|%s|%s" % [str(sale.get("product_id", "")), str(sale.get("from_region_id", "")), str(sale.get("to_region_id", ""))]
			own_matched_routes[route_key] = true
			if _seen_cargo_transit_ids.has(rid):
				continue
			_seen_cargo_transit_ids[rid] = true
			board.play_real_cargo_transit({
				"event_id": rid,
				"from_region_id": str(sale.get("from_region_id", "")),
				"to_region_id": str(sale.get("to_region_id", "")),
				"product_id": str(sale.get("product_id", sale.get("commodity_id", ""))),
				"gross_cents": int(sale.get("gross_cents", 0)),
				"is_own_sale": true,
			})
			_pulse_cash_heading_on_sale()
	var trade_public := snapshot.get("standard_trade_public", {}) as Dictionary
	var flow_snap := trade_public.get("public_flow_snapshot", {}) as Dictionary
	var rows_v: Variant = flow_snap.get("rows", [])
	if rows_v is Array:
		for row_v in (rows_v as Array):
			if not (row_v is Dictionary):
				continue
			var row := row_v as Dictionary
			var fid := str(row.get("flow_event_id", "")).strip_edges()
			if fid.is_empty() or _seen_cargo_transit_ids.has(fid):
				continue
			_seen_cargo_transit_ids[fid] = true
			var rkey := "%s|%s|%s" % [str(row.get("commodity_id", "")), str(row.get("from_region_id", "")), str(row.get("to_region_id", ""))]
			if own_matched_routes.has(rkey):
				continue
			board.play_real_cargo_transit({
				"event_id": fid,
				"from_region_id": str(row.get("from_region_id", "")),
				"to_region_id": str(row.get("to_region_id", "")),
				"product_id": str(row.get("commodity_id", "")),
				"gross_cents": 0,
				"is_own_sale": false,
			})


func _pulse_cash_heading_on_sale() -> void:
	if not is_instance_valid(_track_heading) or not is_inside_tree():
		return
	if is_instance_valid(_cash_pulse_tween) and _cash_pulse_tween.is_valid():
		_cash_pulse_tween.kill()
	_track_heading.modulate = Color("#ffe599")
	_cash_pulse_tween = create_tween()
	_cash_pulse_tween.tween_property(_track_heading, "modulate", Color.WHITE, 0.25 if _cargo_reduced_motion else 0.95)


func _refresh_live_standard_trade_surface() -> void:
	if not _standard_goods_placement_visible() or _v075_snapshot.get("phase") != "submission" \
			or not is_instance_valid(_v075_flow) or not _v075_flow.has_method("local_standard_trade_display_snapshot"):
		return
	var current: Dictionary = _v075_flow.call(
		"local_standard_trade_display_snapshot",
		_viewer_player_id,
		str(_v075_snapshot.get("match_id", "")),
		str(_v075_snapshot.get("batch_id", ""))
	)
	if not bool(current.get("accepted", false)) or current.get("viewer_id") != _viewer_player_id:
		return
	var trade_public := current.get("standard_trade_public", {}) as Dictionary
	var changed_snapshot := false
	if not trade_public.is_empty():
		var next_snap := _v075_snapshot.duplicate()
		next_snap["standard_trade_public"] = trade_public
		next_snap["standard_goods_own_sales"] = current.get("standard_goods_own_sales", [])
		var viewer_cash := current.get("viewer_cash", {}) as Dictionary
		var own_quotes := (next_snap.get("v076_own_track_purchase_quotes", {}) as Dictionary).duplicate(true)
		if not viewer_cash.is_empty() and not own_quotes.is_empty() and own_quotes.get("viewer_id") == _viewer_player_id:
			var next_credits := int(viewer_cash.get("credits_remaining", own_quotes.get("credits_remaining", 0)))
			var next_rem := int(viewer_cash.get("remainder_cents", own_quotes.get("remainder_cents", 0)))
			if next_credits != int(own_quotes.get("credits_remaining", -1)) or next_rem != int(own_quotes.get("remainder_cents", -1)):
				own_quotes["credits_remaining"] = next_credits
				own_quotes["remainder_cents"] = next_rem
				var by_src := own_quotes.get("quotes_by_source_id", {}) as Dictionary
				for src_id: String in by_src.keys():
					var q: Dictionary = (by_src[src_id] as Dictionary).duplicate(true)
					q["credits_remaining"] = next_credits
					q["credits_affordable"] = next_credits >= int(q.get("cash_price", 1))
					q["disabled_reason"] = "" if bool(q["credits_affordable"]) else "fixed_purchase_credit_unavailable"
					q["disabled_text"] = "" if bool(q["credits_affordable"]) else "现金不足，暂时不能购买普通牌。"
					by_src[src_id] = q
				own_quotes["quotes_by_source_id"] = by_src
				next_snap["v076_own_track_purchase_quotes"] = own_quotes
				changed_snapshot = true
		var previous_market: Dictionary = _v075_snapshot.get("standard_trade_public", {}).get("public_market_snapshot", {})
		var next_market: Dictionary = trade_public.get("public_market_snapshot", {})
		_v075_snapshot = next_snap
		if previous_market.get("price_revision") != next_market.get("price_revision") or previous_market.get("available") != next_market.get("available"):
			_sync_inventory_market_prices()
			_refresh_open_supply_inspection()
			if _current_action_mode == "commodity_info" and _region_popup.is_visible_in_tree():
				_refresh_commodity_action_copy()
		_sync_standard_trade_map_surface(_v075_snapshot)
		if changed_snapshot:
			_refresh_track_cash_heading(_v075_snapshot)
			if _planet_board.call("is_fullscreen_open"):
				_sync_fullscreen_planet_operations()
		if not _region_display_id.is_empty() and _region_popup.is_visible_in_tree() and _region_popup_body.text == _region_display_body:
			var market := trade_public.get("public_market_snapshot", {}) as Dictionary
			var rev := int(market.get("price_revision", -1))
			var gdp := _standard_trade_region_gdp_cents(_region_display_id)
			if gdp != _shown_region_commodity_gdp_cents or rev != _shown_standard_trade_price_revision:
				_sync_open_region_inspector(true)


func _sync_open_region_inspector(source_bound: bool) -> void:
	if not _region_display_id.is_empty() and _region_popup.is_visible_in_tree():
		var pub := _v075_snapshot.get("standard_trade_public", {}) as Dictionary
		var rev := int((pub.get("public_market_snapshot", {}) as Dictionary).get("price_revision", -1))
		if _shown_standard_goods != _standard_goods_at(_region_display_id) \
				or _shown_region_commodity_gdp_cents != _standard_trade_region_gdp_cents(_region_display_id) \
				or _shown_standard_trade_price_revision != rev:
			_region_display_fingerprint = ""
	super._sync_open_region_inspector(source_bound)
	if source_bound:
		_sync_region_install_choices()


func _render_region_popup(dto: Dictionary) -> void:
	var already_open := _region_popup.is_visible_in_tree()
	super._render_region_popup(dto)
	_build_district_deliveries_button()
	_sync_region_install_choices()
	if not already_open and _region_popup.is_visible_in_tree() and _planet_board.is_fullscreen_open():
		%RegionPopupClose.grab_focus()


func _build_district_deliveries_button() -> void:
	if _chapter_table or _v075_snapshot.get("standard_trade_public", {}).get("available") != true:
		return
	var button := MenuButton.new()
	button.name = "DistrictDeliveries"
	button.text = tr("市场运单", &"goods_flow") + " ▾"
	button.tooltip_text = tr("选择一笔已公开的交付，在地图上查看该商品。", &"goods_flow")
	button.focus_mode = Control.FOCUS_ALL
	_region_popup_choices.add_child(button)
	var popup := button.get_popup()
	popup.about_to_popup.connect(_fill_district_deliveries.bind(popup))
	popup.index_pressed.connect(_on_district_delivery_chosen.bind(popup))
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventKey and event.is_action("ui_accept") and button.has_focus():
			button.accept_event()
			if event.is_pressed() and not event.is_echo():
				button.show_popup()
				popup.set_focused_item(0)
	)


func _current_district_deliveries() -> Dictionary:
	if _chapter_table or not _region_popup.is_visible_in_tree() or _region_display_id.is_empty() or _region_display_body != _region_popup_body.text:
		return {}
	var reports: Dictionary = _v075_snapshot.get("standard_trade_public", {})
	if reports.get("available") != true:
		return {}
	var public_data: Dictionary = StandardRoutePublicSnapshot.new().apply_dictionary({
		"source_bound": true, "public_flow_snapshot": reports.get("public_flow_snapshot", {}),
	}).to_ui_dictionary()
	if public_data.get("available") != true:
		return {}
	var groups := {}
	var seen_events := {}
	var regions := _active_region_ids()
	for row: Dictionary in public_data.public_flow_snapshot.rows:
		if row.flow_kind != "market_sale" or row.from_region_id == row.to_region_id \
				or _region_display_id not in [row.from_region_id, row.to_region_id] \
				or not regions.has(row.from_region_id) or not regions.has(row.to_region_id) or seen_events.has(row.flow_event_id):
			continue
		seen_events[row.flow_event_id] = true
		var key := [row.commodity_id, row.from_region_id, row.to_region_id, row.delivered_units_band]
		if not groups.has(key):
			groups[key] = {"key": key, "commodity_id": row.commodity_id, "from_region_id": row.from_region_id,
				"to_region_id": row.to_region_id, "delivered_units_band": row.delivered_units_band, "event_ids": []}
		groups[key].event_ids.append(row.flow_event_id)
	return {"groups": groups}


func _fill_district_deliveries(popup: PopupMenu) -> void:
	popup.clear()
	var report := _current_district_deliveries()
	var board := _planet_board as SpaceSyndicatePlanetBoard
	for row: Dictionary in (report.get("groups", {}) as Dictionary).values():
		board.add_district_delivery(popup, row)
	if popup.item_count == 0:
		var empty := tr("该区近期无公开的跨区市场交付。", &"goods_flow") if report.has("groups") else tr("暂无公开运单报告。", &"goods_flow")
		popup.add_item(empty)
		popup.set_item_disabled(0, true)


func _on_district_delivery_chosen(index: int, popup: PopupMenu) -> void:
	if index < 0 or index >= popup.item_count or popup.is_item_disabled(index):
		return
	var chosen: Variant = popup.get_item_metadata(index)
	if chosen is Dictionary and _current_district_deliveries().get("groups", {}).has(chosen.key):
		_region_popup.hide()
		(_planet_board as SpaceSyndicatePlanetBoard).show_delivered_product(chosen.commodity_id)


func _can_select_region_install() -> bool:
	return not _chapter_table and _standard_goods_placement_visible() and _current_action_mode == "idle" \
		and _v075_snapshot.get("phase") == "submission" and _v075_snapshot.get("submission_locked") != true \
		and not _action_submission_pending and _v076_buffered_action_context_by_intent.is_empty() \
		and _region_popup.is_visible_in_tree() and not _region_display_id.is_empty() and _region_popup_body.text == _region_display_body


func _sync_region_install_choices() -> void:
	if not _region_popup.is_visible_in_tree() or _region_popup_body.text != _region_display_body:
		return
	var rows := _region_popup_choices.get_children()
	rows.erase(_region_popup_choices.get_node_or_null("DistrictDeliveries"))
	if not rows.is_empty() and not rows[0].has_meta("region_goods_option"):
		return
	var options: Array[Dictionary] = []
	if _can_select_region_install():
		var inventory: Array = _v075_snapshot.get("personal_dbg", {}).get("facts", {}).get("commodity_inventory", [])
		for card: Dictionary in inventory:
			for option in _commodity_install_options(str(card.get("instance_id", ""))):
				if option.target_region_id == _region_display_id:
					options.append(option)
	var unchanged := rows.size() == options.size()
	for index in options.size():
		if not unchanged or rows[index].get_meta("region_goods_option") != options[index]:
			unchanged = false
			break
	if not unchanged:
		var focused := get_viewport().gui_get_focus_owner()
		if is_instance_valid(focused) and _region_popup_choices.is_ancestor_of(focused):
			%RegionPopupClose.grab_focus()
		for row in rows:
			_region_popup_choices.remove_child(row)
			row.queue_free()
	for index in options.size():
		var option := options[index]
		var button: Button
		if unchanged:
			button = rows[index] as Button
		else:
			button = Button.new()
			button.custom_minimum_size.y = 36
			button.set_meta("region_goods_option", option)
			button.pressed.connect(_select_region_install.bind(option))
			_region_popup_choices.add_child(button)
		var caption := tr("在工厂生产 %s", &"standard_install") if option.commodity_mode == "production" else tr("为市场配置 %s", &"standard_install")
		button.text = caption % _owned_standard_install_label(option)
	if not unchanged:
		_fit_region_popup_choices_scroll()


func _select_region_install(binding: Dictionary) -> void:
	if not _can_select_region_install() or _v076_screen_steps_blocks_input() or binding.get("target_region_id") != _region_display_id:
		return
	var current := _current_commodity_install_option(binding)
	if current.is_empty():
		_sync_region_install_choices()
		return
	_selected_track_item = {}
	_selected_commodity_item = _commodity_card_by_id(str(current.card_instance_id))
	_current_action_started_msec = Time.get_ticks_msec()
	_collapse_public_arrangement_for_target_selection()
	_preview_commodity_install(current, "region_popup")
	_refresh_hand()
	if _current_action_confirm_button.is_visible_in_tree() and not _current_action_confirm_button.disabled:
		_current_action_confirm_button.grab_focus()


func _region_owner_text(facility: Dictionary) -> String:
	if facility.get("anonymous") == true or facility.get("owner_hidden") == true:
		return tr("所有者未公开", &"target_rail")
	if _region_public_roster_visuals.is_empty():
		return super._region_owner_text(facility)
	var visual := PlayerIdentityVisuals.resolve_public_owner(str(facility.get("owner_public_id", "")), _region_public_roster_visuals)
	if facility.get("occupancy") != "occupied" or visual.get("is_anonymous", true):
		return tr("所有者未公开", &"target_rail")
	var badge := "[color=%s][b]%s[/b][/color]" % [visual.color_hex, visual.code]
	var alias := tr("你") if visual.is_local_player else str(visual.display_alias)
	return "%s %s" % [badge, alias] if V074VirtualizedTargetRail.safe_public_name(alias) else badge


func _set_public_region_copy(dto: Dictionary) -> void:
	var roster: Array = _v075_snapshot.get("roster", [])
	_region_public_roster_visuals = PlayerIdentityVisuals.build_public_roster_map(roster, Callable(self, "_standard_roster_display_alias"))
	super._set_public_region_copy(dto)
	var region_id := str(dto.get("region_id", ""))
	var gdp_cents := _standard_trade_region_gdp_cents(region_id)
	_shown_region_commodity_gdp_cents = gdp_cents
	var pub := _v075_snapshot.get("standard_trade_public", {}) as Dictionary
	_shown_standard_trade_price_revision = int((pub.get("public_market_snapshot", {}) as Dictionary).get("price_revision", -1))
	if gdp_cents > 0:
		_region_popup_body.text += "\n[b]%s[/b]  %s" % [tr("商品 GDP", &"standard_install"), _format_standard_cents(gdp_cents)]
	_shown_standard_goods = _standard_goods_at(region_id)
	for placed: Dictionary in _shown_standard_goods:
		var name_text := tr(str(placed.product_id), &"deck_zones")
		var caption := tr("已安装于工厂：%s · L%d · 基础 %d 单位/分", &"standard_install") if placed.mode == "production" else tr("已安装于市场：%s · L%d · 基础 %d 单位/分", &"standard_install")
		var line := caption % [name_text, placed.level, placed.units_per_minute]
		var rate: Variant = placed.get("site_rate_milliunits_per_minute")
		if typeof(rate) == TYPE_INT:
			var units := ("%.3f" % (float(rate) / 1000.0)).rstrip("0").rstrip(".")
			line += " · " + tr("当地速率 %s 单位/分", &"standard_install") % units
		var price_cents := _standard_trade_quote_price_cents(str(placed.product_id))
		if price_cents > 0:
			line += " · " + tr("公开价 %s", &"standard_install") % _format_standard_cents(price_cents)
		if placed.has("work_total_units"):
			var total_copy := tr("累计可供 %d 件", &"standard_install") if placed.mode == "production" else tr("累计需求 %d 件", &"standard_install")
			line += " · " + total_copy % placed.work_total_units
		_region_popup_body.text += "\n" + line
	_region_display_body = _region_popup_body.text


func _commodity_candidate_enabled() -> bool:
	var economy := _v075_snapshot.get("commodity_economy", {}) as Dictionary
	return (
		str(economy.get("economic_policy", "")) == "commodity_chain_candidate_v1"
		and str(economy.get("profile_id", "")) == "commodity_chain_candidate_v1"
		and not str(_v075_snapshot.get("viewer_id", "")).is_empty()
		and str(economy.get("owner_id", "")) == str(_v075_snapshot.get("viewer_id", ""))
	)


func _commodity_warehouse_status_text(color_id: String) -> String:
	# Read only this viewer's same-snapshot summary. Never query authority or
	# derive a rival's stock from the public facility slot list.
	if not _commodity_candidate_enabled():
		return ""
	var economy := _v075_snapshot.get("commodity_economy", {}) as Dictionary
	if not (economy.get("warehouse_buffers") is Array):
		return ""
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	var summaries := economy.get("facility_status_by_id", {}) as Dictionary
	var ids: Array = summaries.keys()
	ids.sort()
	var lines: Array[String] = []
	for id in ids:
		if not summaries[id] is Dictionary:
			continue
		var row := summaries[id] as Dictionary
		if row.get("owner_id") != viewer or row.get("facility_type") != "warehouse" \
				or row.get("primary_color") != color_id:
			continue
		var scale := float(row.get("quantity_scale", 0))
		var denominator := float(row.get("rate_denominator", 0))
		var ticks_per_minute := float(row.get("ticks_per_minute", 0))
		if scale <= 0.0 or denominator <= 0.0 or ticks_per_minute <= 0.0:
			continue
		lines.append(tr("%s仓库：存货 %.2f/%.2f；入库 %.2f、已售 %.2f\n进/出 %.1f/%.1f 单位/分") % [
			_region_label(str(row.get("region_id", ""))),
			float(row.get("stock_available_quanta", 0)) / scale,
			float(row.get("capacity_quanta", 0)) / scale,
			float(row.get("stock_received_quanta", 0)) / scale,
			float(row.get("stock_sold_quanta", 0)) / scale,
			float(row.get("ingress_rate_numerator", 0)) * ticks_per_minute / (denominator * scale),
			float(row.get("egress_rate_numerator", 0)) * ticks_per_minute / (denominator * scale),
		])
		if lines.size() >= 3:
			break
	if lines.is_empty():
		return tr("本色尚无己方仓库；工厂缓冲满后，无法容纳的产量不会产生。")
	return "\n".join(lines)


func _commodity_card_by_id(card_id: String) -> Dictionary:
	if card_id.is_empty():
		return {}
	var facts := (_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for card_variant in facts.get("commodity_inventory", []) as Array:
		if card_variant is Dictionary and str((card_variant as Dictionary).get("instance_id", "")) == card_id:
			return (card_variant as Dictionary).duplicate(true)
	return {}


func _owned_standard_install_label(binding: Dictionary) -> String:
	if not _standard_goods_placement_visible() or binding.get("actor_id", _viewer_player_id) != _viewer_player_id \
			or binding.get("viewer_owned", true) != true or binding.get("anonymous") == true \
			or not str(binding.get("anonymous_action_id", "")).is_empty() or binding.get("card_face_mode", "face") != "face":
		return ""
	var owned := _commodity_card_by_id(str(binding.get("card_instance_id", "")))
	if owned.is_empty() or owned.get("commodity_id") != binding.get("commodity_id", binding.get("card_definition_id", "")):
		return ""
	var face := _inventory_face_from_owned_card(owned, "dock_mini")
	return "%s %s" % [face.name, face.rank] if not str(face.rank).is_empty() else ""


func _commodity_install_options(card_id: String, mode: String = "") -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if not _goods_installation_enabled() or _commodity_card_by_id(card_id).is_empty():
		return options
	for option_variant in _v075_snapshot.get("commodity_install_actions", []) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		if (
			str(option.get("action_domain", "")) != "commodity"
			or str(option.get("source_kind", "")) != "commodity_card"
			or str(option.get("card_instance_id", "")) != card_id
			or str(option.get("commodity_mode", "")) not in ["production", "demand"]
			or (not mode.is_empty() and str(option.get("commodity_mode", "")) != mode)
			or str(option.get("target_slot_id", "")).is_empty()
			or str(option.get("target_facility_id", "")).is_empty()
			or not _commodity_option_has_candidate_cost(option)
		):
			continue
		# Narrow owner-private UI DTO only. Native cards/provenance, reservations,
		# claims and the full authority binding never enter a menu or an intent.
		var narrow := {}
		for field in [
			"action_domain", "source_kind", "card_instance_id", "commodity_id",
			"level", "primary_color", "target_slot_id", "target_facility_id",
			"target_region_id", "facility_type", "commodity_mode",
			"asset_cost", "action_slot_cost", "available_from_batch_id",
		]:
			if option.has(field):
				var field_value: Variant = option[field]
				narrow[field] = field_value.duplicate(true) if field_value is Dictionary else field_value
		options.append(narrow)
	return options


func _commodity_option_has_candidate_cost(option: Dictionary) -> bool:
	var cost_variant: Variant = option.get("asset_cost")
	if not (cost_variant is Dictionary) or (cost_variant as Dictionary).size() != 7:
		return false
	for amount in (cost_variant as Dictionary).values():
		if not (amount is int) or int(amount) != 0:
			return false
	return option.get("action_slot_cost") is int and int(option["action_slot_cost"]) == 1


func _current_commodity_install_option(binding: Dictionary) -> Dictionary:
	var card_id := str(binding.get("card_instance_id", ""))
	for option in _commodity_install_options(card_id, str(binding.get("commodity_mode", ""))):
		var matches := true
		for field in [
			"card_instance_id", "commodity_id", "level", "primary_color",
			"target_slot_id", "target_facility_id", "target_region_id",
			"facility_type", "commodity_mode",
		]:
			if option.get(field) != binding.get(field):
				matches = false
				break
		if matches:
			return option
	return {}


func _commodity_unavailable_text(mode: String) -> String:
	var card_id := str(_selected_commodity_item.get("instance_id", ""))
	var reasons := _v075_snapshot.get("commodity_install_disabled_reasons_by_card", {}) as Dictionary
	var reason := str((reasons.get(card_id, {}) as Dictionary).get(mode, ""))
	if not reason.is_empty():
		return _commodity_reason_text(reason)
	if not _goods_installation_enabled():
		return tr("本局使用标准规则；商品配置试行只在第一、二教学关开放")
	if str(_v075_snapshot.get("phase", "")) != "submission":
		return tr("商品配置只能在提交阶段加入行动")
	if bool(_v075_snapshot.get("submission_locked", false)):
		return tr("你已锁定本轮行动，请等待下一轮")
	if bool(_selected_commodity_item.get("locked", false)):
		return tr("这张商品已被预留，请先撤回对应行动")
	return tr("需要己方同色工厂作为生产目标", &"standard_install") if mode == "production" else tr("需要己方同色市场作为需求目标", &"standard_install")


func _commodity_reason_text(reason: String) -> String:
	if reason == "owned_same_color_factory_required":
		return tr("需要己方同色工厂作为生产目标", &"standard_install")
	if reason == "owned_same_color_market_required":
		return tr("需要己方同色市场作为需求目标", &"standard_install")
	if reason == "commodity_install_committed":
		return tr("商品配置已生效", &"public_action_feed")
	return tr(str({
		"commodity_not_available_this_batch": "这张商品需等到可用批次才能配置或合成",
		"actor_submission_locked": "你已锁定本轮行动，请等待下一轮",
		"submission_locked": "你已锁定本轮行动，请等待下一轮",
		"local_queue_full": "本轮五个普通行动槽已用完；请先撤回一个行动",
		"commodity_install_bound_target_changed": "原设施条件已变化，商品已返回库存，本次行动不补回",
		"commodity_action_ready_for_authority": "正在校验商品配置，尚未确认生效",
		"commodity_action_pending": "商品配置等待权威结算，尚未确认生效",
		"merge_card_locked": "合成商品已被预留，请先撤回对应行动",
		"commodity_merge_source_already_queued": "可合成商品已加入行动队列；请先撤回对应配置",
		"commodity_already_queued": "这张商品已在行动队列中",
	}.get(reason, "商品或目标条件已变化，请重新选择")))


func _commodity_receipt_message(receipt: Dictionary, intent_kind: String) -> String:
	var authored := str(receipt.get("player_message", ""))
	if not authored.is_empty():
		# Owner authors this finite player-language field; never display the raw
		# reason_code fallback inherited from generic application receipts.
		return tr(authored, &"standard_install")
	if bool(receipt.get("accepted", false)):
		return (
			tr("商品配置已加入本轮行动：零资产费，占1个行动；请锁定后等待结算")
			if intent_kind == "commodity.queue" else tr("商品已按现有免费合成规则升级")
		)
	return _commodity_reason_text(str(receipt.get("reason_code", "")))


func _commodity_target_label(option: Dictionary) -> String:
	return "%s · %s" % [
		_facility_public_target_name(str(option.get("target_region_id", ""))),
		tr("己方同色工厂", &"standard_install") if str(option.get("commodity_mode", "")) == "production" else tr("己方同色市场", &"standard_install"),
	]


func _render_commodity_action_popup() -> void:
	_region_popup.visible = true
	_refresh_commodity_action_copy()
	_clear_children(_region_popup_choices)
	var card_id := str(_selected_commodity_item.get("instance_id", ""))
	_sync_commodity_install_rows(card_id)
	_sync_commodity_merge_choices(card_id, _merge_input_blocked(_v076_facility_publication_busy()))


func _refresh_commodity_action_copy() -> void:
	var market: Dictionary = _v075_snapshot.get("standard_trade_public", {}).get("public_market_snapshot", {})
	_install_quote_revision = int(market.get("price_revision", -1)) if market.get("available") == true else -1
	var terms: Dictionary = {}
	_region_popup_title.text = tr("安装商品", &"standard_install") if _goods_installation_enabled() else tr("商品库存", &"owned_goods")
	_region_popup_body.text = tr(
		"[indent]%s商品 · L%d\n生产配置到己方同色工厂；需求配置到己方同色市场。\n"
		+ "试行费用：零资产，占1个普通行动槽。确认只加入队列，锁定后按普通批次结算。[/indent]"
	) % [
		tr(_combat_color_label(str(_selected_commodity_item.get("primary_color", "")))),
		int(_selected_commodity_item.get("level", 1)),
	]
	var warehouse_status := _commodity_warehouse_status_text(str(_selected_commodity_item.get("primary_color", "")))
	if not warehouse_status.is_empty():
		_region_popup_body.text += "\n" + warehouse_status + "\n" + tr("仓库只缓冲己方同色同区余货；搬运不计GDP，实际售出才计GDP。")
	if not _commodity_candidate_enabled():
		_region_popup_body.text = tr("本局商品可保留或免费合成。工厂和市场未启用商品配置。", &"owned_goods")
		if _standard_goods_placement_visible():
			_region_popup_body.text = tr("选择你的一座同色工厂或市场。安装占本轮一个行动，免费。", &"standard_install")
		terms = GoodsSource.standard_installation_terms(
			str(_selected_commodity_item.get("commodity_id", "")), int(_selected_commodity_item.get("level", 0)),
			str(_selected_commodity_item.get("primary_color", ""))
		)
		if not terms.is_empty():
			_region_popup_body.text += "\n" + tr("安装后的牌面基础速率：%d 单位/分。", &"owned_goods") % int(terms.units_per_minute)
	var card_id := str(_selected_commodity_item.get("instance_id", ""))
	if _standard_goods_placement_visible():
		var owned := _commodity_card_by_id(card_id)
		var face := _inventory_face_from_owned_card(owned, "dock_mini")
		if not str(face.rank).is_empty():
			var heading := "%s %s · %s" % [face.name, face.rank, face.route]
			var icon := CARD_ILLUSTRATION_CATALOG.texture_for_key(StringName(face.illustration_key))
			var image := "[img=24x24]%s[/img]  " % icon.resource_path if icon != null else ""
			_region_popup_body.text = "%s[b]%s[/b]\n%s" % [image, heading, _region_popup_body.text]
			var quote := _standard_goods_quote_text(str(terms.get("product_id", "")), str(owned.commodity_id))
			if not _chapter_table and not quote.is_empty():
				_region_popup_body.text += "\n" + quote


func _sync_commodity_install_rows(card_id: String) -> void:
	if not _goods_installation_enabled():
		return
	var all_options := _commodity_install_options(card_id)
	for index in range(COMMODITY_INSTALL_MODES.size()):
		var mode: String = COMMODITY_INSTALL_MODES[index]
		var options: Array[Dictionary] = []
		for option in all_options:
			if option.get("commodity_mode") == mode:
				options.append(option)
		var previous := _region_popup_choices.get_child(index) as Control if index < _region_popup_choices.get_child_count() else null
		_sync_commodity_install_row(index, mode, options, previous)


func _opening_starter_builds() -> Dictionary:
	if _chapter_table or not _standard_goods_placement_visible() or _v075_snapshot.get("phase") != "submission" or _v075_snapshot.get("submission_locked") == true \
			or int(_v075_snapshot.get("batch_number", 0)) != 1 or _own_queued_action_count() != 0:
		return {}
	var buildable := {}
	for option: Dictionary in _v075_snapshot.get("legal_actions", []):
		if option.get("facility_action_mode") == "BUILD_NEW":
			buildable[option.get("card_instance_id")] = true
	var by_industry := {}
	var personal: Dictionary = _v075_snapshot.get("personal_dbg", {})
	for card: Dictionary in personal.get("facts", {}).get("hand", []):
		var id := str(card.get("instance_id", ""))
		var role := str(card.get("card_type", ""))
		var industry := str(card.get("primary_color", ""))
		if id.is_empty() or not buildable.has(id) or _pending_public_card_instance_ids.has(id) or role not in ["factory", "market"] or industry.is_empty() \
				or card.get("primary_asset_cost") != 0 or not str(card.get("definition_id", "")).begins_with("starter.facility."):
			continue
		if not by_industry.has(industry):
			by_industry[industry] = {}
		if not by_industry[industry].has(role):
			by_industry[industry][role] = id
	return by_industry


func _opening_goods_match_text(roles: Dictionary) -> String:
	if roles.has("factory") and roles.has("market"):
		return tr("你的起手牌有同产业的工厂和市场。", &"supply_match")
	if roles.has("factory"):
		return tr("你的起手牌有同产业的工厂。", &"supply_match")
	if roles.has("market"):
		return tr("你的起手牌有同产业的市场。", &"supply_match")
	return ""


func _matching_goods_starter(mode: String) -> String:
	if _current_action_mode != "commodity_info" or str(_selected_commodity_item.get("instance_id", "")).is_empty() or _selected_commodity_item.get("locked") == true:
		return ""
	var roles: Dictionary = _opening_starter_builds().get(_selected_commodity_item.get("primary_color", ""), {})
	return str(roles.get("factory" if mode == "production" else "market", ""))


func _browse_goods_starter(button: Button, mode: String) -> void:
	var id := _matching_goods_starter(mode)
	if id.is_empty() or id != button.get_meta("starter_card_id", "") or _action_submission_pending or _v076_screen_steps_blocks_input() \
			or not _commodity_install_options(str(_selected_commodity_item.get("instance_id", "")), mode).is_empty():
		return
	_set_hand_category("general")
	var card := _hand_card_control_by_id(id)
	if is_instance_valid(card) and card.is_visible_in_tree() and card.focus_mode == Control.FOCUS_ALL:
		card.grab_focus()
		var scroll := _hand_rail.get_parent() as ScrollContainer
		if is_instance_valid(scroll):
			scroll.ensure_control_visible(card)
		if card.has_focus():
			_action_status.text = tr("已在手牌中找到。按回车或点击这张牌。", &"standard_install")


func _sync_commodity_install_row(index: int, mode: String, options: Array[Dictionary], previous: Control) -> void:
	var mode_label := tr("生产", &"standard_install") if mode == "production" else tr("需求", &"standard_install")
	var same_mode: bool = previous != null and previous.get_meta("commodity_install_mode", "") == mode
	var old_menu := previous.get_child(0) as OptionButton if same_mode and previous is HBoxContainer else null
	var old_choose := previous.get_child(1) as Button if old_menu != null else null
	var unavailable_text := tr("%s：%s") % [mode_label, _commodity_unavailable_text(mode)] if options.is_empty() else ""
	var starter_id := _matching_goods_starter(mode) if options.is_empty() else ""
	var browse_text := tr("生产：到手牌查看同产业工厂", &"standard_install") if mode == "production" else tr("需求：到手牌查看同产业市场", &"standard_install")
	if same_mode and previous is Button and not starter_id.is_empty():
		previous.set_meta("starter_card_id", starter_id)
		(previous as Button).text = browse_text
		previous.tooltip_text = unavailable_text
		return
	if same_mode and previous is Label and starter_id.is_empty() and options.is_empty() and (previous as Label).text == unavailable_text:
		return
	if old_menu != null and _commodity_install_menu_matches(old_menu, options):
		return

	var row: Control
	var focus_target: Control
	var focused := get_viewport().gui_get_focus_owner()
	var restore_focus := (previous is Button and previous == focused) or (old_menu != null and (focused == old_menu or focused == old_choose or old_menu.get_popup().visible))
	if not starter_id.is_empty():
		var browse := Button.new()
		browse.text = browse_text
		browse.tooltip_text = unavailable_text
		browse.set_meta("starter_card_id", starter_id)
		browse.pressed.connect(_browse_goods_starter.bind(browse, mode))
		row = browse
		if restore_focus:
			focus_target = browse
	elif options.is_empty():
		var unavailable := Label.new()
		unavailable.text = unavailable_text
		unavailable.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		unavailable.add_theme_color_override("font_color", Color("#9aa9bc"))
		row = unavailable
		if restore_focus:
			focus_target = %RegionPopupClose
	else:
		var choice_row := HBoxContainer.new()
		choice_row.custom_minimum_size = Vector2(0.0, 42.0)
		choice_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice_row.add_theme_constant_override("separation", 7)
		var target_menu := OptionButton.new()
		target_menu.custom_minimum_size = Vector2(0.0, 42.0)
		target_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		target_menu.fit_to_longest_item = false
		target_menu.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var selected := old_menu.get_selected_metadata() as Dictionary if old_menu != null and old_menu.selected >= 0 else {}
		var selected_index := -1
		for option in options:
			var item_index := target_menu.item_count
			target_menu.add_item(_commodity_target_label(option))
			target_menu.set_item_metadata(item_index, option)
			if selected == option:
				selected_index = item_index
		target_menu.select(maxi(0, selected_index))
		var choose_button := Button.new()
		choose_button.custom_minimum_size = Vector2(118.0, 42.0)
		choose_button.text = tr("选择工厂", &"standard_install") if mode == "production" else tr("选择市场", &"standard_install")
		choose_button.pressed.connect(_choose_commodity_from_menu.bind(target_menu))
		choice_row.add_child(target_menu)
		choice_row.add_child(choose_button)
		row = choice_row
		if restore_focus:
			focus_target = choose_button if focused == old_choose and selected_index >= 0 else target_menu
	row.set_meta("commodity_install_mode", mode)
	if previous != null:
		if old_menu != null:
			old_menu.get_popup().hide()
		_region_popup_choices.remove_child(previous)
		previous.queue_free()
	_region_popup_choices.add_child(row)
	_region_popup_choices.move_child(row, index)
	if is_instance_valid(focus_target) and focus_target.is_visible_in_tree():
		focus_target.grab_focus()


func _commodity_install_menu_matches(menu: OptionButton, options: Array[Dictionary]) -> bool:
	if menu.item_count != options.size():
		return false
	for index in range(options.size()):
		if menu.get_item_metadata(index) != options[index] or menu.get_item_text(index) != _commodity_target_label(options[index]):
			return false
	return true


func _choose_commodity_from_menu(target_menu: OptionButton) -> void:
	if _v076_screen_steps_blocks_input():
		return
	if _action_submission_pending or not is_instance_valid(target_menu) or target_menu.selected < 0:
		return
	var selected := target_menu.get_item_metadata(target_menu.selected) as Dictionary
	var current := _current_commodity_install_option(selected)
	if current.is_empty():
		_show_toast("商品或设施条件已变化，请重新选择", false)
		_render_commodity_action_popup()
		return
	_preview_commodity_install(current, "commodity_target_popup")


func _preview_commodity_install(current: Dictionary, source: String) -> void:
	_pending_confirm_binding = current
	_current_action_mode = "commodity_install"
	_current_action_source_surface = source
	_region_popup.visible = false
	_update_current_action_panel()


func _commodity_merge_pairs(card_id: String = "", include_queued := false) -> Array[Dictionary]:
	var pairs: Array[Dictionary] = []
	var queued_ids := _v075_snapshot.get("commodity_queued_card_ids", []) as Array
	var facts := (_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for pair_variant in facts.get("eligible_commodity_merge_pairs", []) as Array:
		if not (pair_variant is Array) or (pair_variant as Array).size() != 2:
			continue
		var pair := pair_variant as Array
		var left_id := str(pair[0])
		var right_id := str(pair[1])
		if not card_id.is_empty() and card_id not in [left_id, right_id]:
			continue
		if not include_queued and (left_id in queued_ids or right_id in queued_ids):
			continue
		if left_id == right_id or _commodity_card_by_id(left_id).is_empty() or _commodity_card_by_id(right_id).is_empty():
			continue
		pairs.append({"left_instance_id": left_id, "right_instance_id": right_id})
	return pairs


func _current_commodity_merge_pair(binding: Dictionary) -> Dictionary:
	for pair in _commodity_merge_pairs():
		if pair == binding:
			return pair
	return {}


func _commodity_merge_phase_reason() -> String:
	match str(_v075_snapshot.get("phase", "")):
		"submission":
			return "已锁定本轮；等待维护阶段或下一轮" if bool(_v075_snapshot.get("submission_locked", false)) else ""
		"maintenance":
			return "已完成本轮维护；等待下一轮" if bool(_v075_snapshot.get("maintenance_done", false)) else ""
	return "合成在提交或维护阶段进行"


func _merge_input_blocked(publication_pending: bool) -> bool:
	return _action_submission_pending or _v076_screen_steps_blocks_input() or publication_pending


func _sync_commodity_merge_choices(card_id: String, blocked: bool) -> void:
	# Only an install-enabled inventory has controls above its merge choices.
	var title_index := COMMODITY_INSTALL_MODES.size() if not card_id.is_empty() and _goods_installation_enabled() else 0
	if _region_popup_choices.get_child_count() == title_index:
		var title := Label.new()
		if card_id.is_empty():
			title.set_meta("commodity_merge_popup_title", true)
		_region_popup_choices.add_child(title)
	if title_index < _region_popup_choices.get_child_count() and _region_popup_choices.get_child(title_index) is Label:
		(_region_popup_choices.get_child(title_index) as Label).text = tr("商品合成", &"owned_goods")

	var reason := _commodity_merge_phase_reason()
	var pairs: Array[Dictionary] = []
	if reason.is_empty():
		pairs = _commodity_merge_pairs(card_id)
		if pairs.is_empty():
			reason = "当前没有规则允许的商品合成组合" if _commodity_merge_pairs(card_id, true).is_empty() \
				else _commodity_reason_text("commodity_merge_source_already_queued")

	var unavailable: Label
	var matching_buttons: Dictionary = {}
	var focused := get_viewport().gui_get_focus_owner()
	var restore_focus := false
	for index in range(_region_popup_choices.get_child_count() - 1, title_index, -1):
		var row := _region_popup_choices.get_child(index)
		if row is Label and not reason.is_empty():
			unavailable = row as Label
			continue
		if row is Button:
			var pair: Dictionary = row.get_meta("commodity_merge_pair", {})
			var pair_index := pairs.find(pair)
			if pair_index >= 0:
				matching_buttons[pair_index] = row
				continue
		restore_focus = restore_focus or row == focused
		_region_popup_choices.remove_child(row)
		row.queue_free()

	if not reason.is_empty():
		if unavailable == null:
			unavailable = Label.new()
			unavailable.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_region_popup_choices.add_child(unavailable)
		unavailable.text = tr(reason, &"owned_goods")
	else:
		for pair_index in range(pairs.size()):
			var pair := pairs[pair_index]
			var button := matching_buttons.get(pair_index) as Button
			if button == null:
				button = Button.new()
				button.custom_minimum_size = Vector2(0.0, 42.0)
				button.set_meta("commodity_merge_pair", pair)
				button.pressed.connect(_choose_commodity_merge_pair.bind(pair))
				_region_popup_choices.add_child(button)
			var left := _commodity_card_by_id(str(pair["left_instance_id"]))
			var right := _commodity_card_by_id(str(pair["right_instance_id"]))
			button.text = tr("合成 %s商品 · L%d + L%d", &"owned_goods") % [
				tr(_combat_color_label(str(left.get("primary_color", ""))), &"public_action_feed"),
				int(left.get("level", 1)), int(right.get("level", 1)),
			]
			button.disabled = blocked
			var button_index := title_index + 1 + pair_index
			if button.get_index() != button_index:
				_region_popup_choices.move_child(button, button_index)
	if restore_focus and %RegionPopupClose.is_visible_in_tree():
		%RegionPopupClose.grab_focus()


func _choose_commodity_merge_pair(pair: Dictionary) -> void:
	if _merge_input_blocked(_v076_facility_publication_busy()) or not _commodity_merge_phase_reason().is_empty():
		return
	var current := _current_commodity_merge_pair(pair)
	if current.is_empty():
		_show_toast("合成组合已变化，请重新选择", false)
		return
	_pending_confirm_binding = current
	_current_action_mode = "commodity_merge"
	_current_action_source_surface = "commodity_merge_popup"
	_region_popup.visible = false
	_update_current_action_panel()


func _request_merge() -> void:
	if _v076_screen_steps_blocks_input():
		return
	if _active_hand_category != "commodity":
		if _v075_snapshot.is_empty():
			super._request_merge()
		else:
			_request_normal_merge()
		return
	if _merge_input_blocked(_v076_facility_publication_busy()) or not _commodity_merge_phase_reason().is_empty():
		return
	_clear_selected_card()
	_selected_track_item = {}
	_selected_commodity_item = {}
	_pending_confirm_binding = {}
	_current_action_mode = "commodity_merge"
	_current_action_source_surface = "commodity_merge_popup"
	_current_action_started_msec = Time.get_ticks_msec()
	ReadableCardDetail.close_for(self)
	_collapse_public_arrangement_for_target_selection()
	_region_popup.visible = true
	_region_popup_title.text = tr("免费商品合成 · 选择组合")
	_region_popup_body.text = tr("合成条件与结果沿用现有商品规则。确认前可检查两张商品；不收费、不占普通行动槽。")
	_clear_children(_region_popup_choices)
	_sync_commodity_merge_choices("", _merge_input_blocked(_v076_facility_publication_busy()))
	_refresh_targets()
	_update_current_action_panel()


func _normal_merge_available() -> bool:
	return _v075_snapshot.get("phase") == "maintenance" and not bool(_v075_snapshot.get("maintenance_done", false))


func _normal_merge_pairs() -> Array[Dictionary]:
	var pairs: Array[Dictionary] = []
	var facts := (_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for value in facts.get("eligible_merge_pairs", []) as Array:
		if not value is Array or (value as Array).size() != 2:
			continue
		var pair := value as Array
		var left := str(pair[0])
		var right := str(pair[1])
		if left != right and not _hand_card_by_id(left).is_empty() and not _hand_card_by_id(right).is_empty():
			pairs.append({"left_instance_id": left, "right_instance_id": right})
	return pairs


func _normal_merge_card_label(card: Dictionary) -> String:
	var name_text := tr("%s%s", &"merge_card_name") % [
		tr(_combat_color_label(str(card.get("primary_color", ""))), &"public_action_feed"),
		tr(_card_type_label(str(card.get("definition_id", "")))),
	]
	return "%s · L%d · %s" % [
		name_text,
		int(card.get("level", 1)),
		tr("初始牌") if card.get("origin_class") == V075CardDefinitionRegistry.ORIGIN_STARTER else tr("标准牌"),
	]


func _normal_merge_pair_label(pair: Dictionary) -> String:
	return "%s + %s" % [
		_normal_merge_card_label(_hand_card_by_id(str(pair.get("left_instance_id", "")))),
		_normal_merge_card_label(_hand_card_by_id(str(pair.get("right_instance_id", "")))),
	]


func _normal_merge_result_text(left: Dictionary, consumes_starter: bool) -> String:
	var card_type := str(left.get("card_type", ""))
	if V075CardDefinitionRegistry.card_domain(card_type) == "facility":
		var result_id := V075CardDefinitionRegistry.standard_definition_id(
			card_type, str(left.get("primary_color", "")), int(left.get("level", 0)) + 1
		)
		var result := _v075_card_definition(result_id)
		if not result.is_empty():
			var result_text := tr("合成结果：%s") % _normal_merge_card_label(result)
			if consumes_starter:
				result_text += tr(" · 打出需%d点主色资产") % int(result.get("primary_asset_cost", 0))
			return result_text
	return tr("合成结果：一张更高等级的标准牌")


func _compact_normal_merge_preview(left: Dictionary, right: Dictionary, result_text: String) -> String:
	var result := result_text.replace("合成结果：", "结果：")
	var sources := "%s + %s" % [_normal_merge_card_label(left), _normal_merge_card_label(right)]
	if left.get("primary_color") == right.get("primary_color") and left.get("card_type") == right.get("card_type") \
			and left.get("level") == right.get("level"):
		var shared_name := tr("%s%s", &"merge_card_name") % [
			tr(_combat_color_label(str(left.get("primary_color", ""))), &"public_action_feed"),
			tr(_card_type_label(str(left.get("definition_id", "")))),
		]
		var left_origin := tr("初始牌") if left.get("origin_class") == V075CardDefinitionRegistry.ORIGIN_STARTER else tr("标准牌")
		var right_origin := tr("初始牌") if right.get("origin_class") == V075CardDefinitionRegistry.ORIGIN_STARTER else tr("标准牌")
		sources = "%s L%d · %s + %s" % [shared_name, int(left.get("level", 1)), left_origin, right_origin]
		result = result.replace("结果：%s · " % shared_name, "结果：")
		result = result.replace(" · 打出需", " · 出牌需").replace("点主色资产", "主色资产")
	return result + "\n" + sources


func _request_normal_merge() -> void:
	if _commercial_menu_is_visible() or not _normal_merge_available() or _merge_input_blocked(_v076_facility_publication_busy()):
		return
	var pairs := _normal_merge_pairs()
	if pairs.is_empty():
		_show_toast("当前没有可合成组合", false)
		return
	_clear_selected_card()
	_selected_track_item = {}
	_selected_commodity_item = {}
	_pending_confirm_binding = {}
	_current_action_mode = "normal_merge"
	_current_action_source_surface = "normal_merge_toolbar"
	_current_action_started_msec = Time.get_ticks_msec()
	ReadableCardDetail.close_for(self)
	_region_popup.visible = false
	if pairs.size() == 1:
		_pending_confirm_binding = pairs[0]
	else:
		_region_popup_title.text = tr("普通手牌合成 · 选择组合")
		_region_popup_body.text = tr("选择要消耗的两张手牌。预览后可在当前行动区确认或取消。")
		_clear_children(_region_popup_choices)
		var row := HBoxContainer.new()
		row.name = "NormalMergePairRow"
		row.add_theme_constant_override("separation", 7)
		var menu := OptionButton.new()
		menu.name = "NormalMergePairOption"
		menu.custom_minimum_size = Vector2(0.0, 42.0)
		menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		menu.fit_to_longest_item = false
		menu.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var choose := Button.new()
		choose.name = "NormalMergeChooseButton"
		choose.custom_minimum_size = Vector2(118.0, 42.0)
		choose.text = tr("预览所选组合")
		choose.pressed.connect(_choose_normal_merge_pair.bind(menu))
		menu.item_selected.connect(func(index: int) -> void:
			choose.disabled = index <= 0 or _merge_input_blocked(_v076_facility_publication_busy())
		)
		row.add_child(menu)
		row.add_child(choose)
		_region_popup_choices.add_child(row)
		_region_popup.visible = true
		_sync_normal_merge_menu(pairs)
	_refresh_targets()


func _sync_normal_merge_menu(pairs: Array[Dictionary]) -> void:
	var row := _region_popup_choices.get_node_or_null("NormalMergePairRow") as HBoxContainer
	if not _region_popup.visible or row == null:
		return
	var menu := row.get_node("NormalMergePairOption") as OptionButton
	var choose := row.get_node("NormalMergeChooseButton") as Button
	choose.text = tr("预览所选组合")
	var selected := menu.get_selected_metadata() as Dictionary if menu.selected > 0 else {}
	var matches := menu.item_count == pairs.size() + 1 and menu.get_item_text(0) == tr("请选择合成组合")
	if matches:
		for index in range(pairs.size()):
			if menu.get_item_metadata(index + 1) != pairs[index] or menu.get_item_text(index + 1) != _normal_merge_pair_label(pairs[index]):
				matches = false
				break
	if not matches:
		menu.get_popup().hide()
		menu.clear()
		menu.add_item(tr("请选择合成组合"))
		for pair in pairs:
			menu.add_item(_normal_merge_pair_label(pair))
			menu.set_item_metadata(menu.item_count - 1, pair)
		menu.select(pairs.find(selected) + 1)
	menu.disabled = pairs.is_empty()
	choose.disabled = menu.selected <= 0 or _merge_input_blocked(_v076_facility_publication_busy())


func _choose_normal_merge_pair(menu: OptionButton) -> void:
	if _current_action_mode != "normal_merge" or not _region_popup.is_visible_in_tree() \
			or _commercial_menu_is_visible() or not _normal_merge_available() \
			or _merge_input_blocked(_v076_facility_publication_busy()) or menu.selected <= 0:
		return
	var pair := menu.get_selected_metadata() as Dictionary
	var pairs := _normal_merge_pairs()
	if pair not in pairs:
		_sync_normal_merge_menu(pairs)
		_show_toast("手牌合成组合已变化，请重新选择", false)
		return
	_pending_confirm_binding = pair
	_region_popup.visible = false
	_update_current_action_panel()


func _on_merge_opener_gui_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_focus_next", false, true) or not _merge_button.has_focus():
		return
	if _commercial_menu_is_visible() or _v076_screen_steps_blocks_input() \
			or not _region_popup.is_visible_in_tree() or not _pending_confirm_binding.is_empty():
		return
	if _current_action_mode == "normal_merge":
		var menu := _region_popup_choices.get_node_or_null("NormalMergePairRow/NormalMergePairOption") as OptionButton
		if menu != null and menu.is_visible_in_tree() and not menu.disabled:
			menu.grab_focus()
			_merge_button.accept_event()
		return
	if _active_hand_category != "commodity" or _current_action_mode != "commodity_merge":
		return
	if _region_popup_choices.get_child_count() == 0 \
			or not _region_popup_choices.get_child(0).has_meta("commodity_merge_popup_title"):
		return

	# The nonmodal inspector is in a separate CanvasLayer focus root.
	var target: Control = %RegionPopupClose
	for row in _region_popup_choices.get_children():
		var button := row as Button
		if button != null and button.has_meta("commodity_merge_pair") \
				and button.is_visible_in_tree() and not button.disabled:
			target = button
			break
	if target.is_visible_in_tree():
		target.grab_focus()
		_merge_button.accept_event()


func _update_final_settlement_phase_label() -> void:
	if not _pending_final_settlement.is_empty():
		_phase_label.text = tr(FINAL_SETTLEMENT_DRAIN_LABEL, &"phase_clock")
	elif _phase_label.text == tr(FINAL_SETTLEMENT_DRAIN_LABEL, &"phase_clock"):
		_phase_label.text = tr("终局结算", &"phase_clock")


func _opening_standard_batch(snapshot: Dictionary, number: int) -> bool:
	var match_id := str(snapshot.get("match_id", ""))
	return snapshot.get("ruleset_id") == V075_RULESET_ID and snapshot.get("match_started") == true \
		and not match_id.is_empty() and snapshot.get("viewer_id") == _viewer_player_id \
		and snapshot.get("standard_end_progress_state") in ["tracking", "qualified"] \
		and int(snapshot.get("batch_number", -1)) == number \
		and snapshot.get("batch_id") == "batch.%s.%04d" % [match_id, number]


func _clear_opening_feedback() -> void:
	if not _opening_status_text.is_empty() and is_instance_valid(_action_status) and _action_status.text == _opening_status_text:
		_action_status.text = ""
	_opening_status_text = ""
	_opening_play.clear()


func _local_batch_build_subject(receipt: Dictionary, batch: String, viewer: String) -> Dictionary:
	var subject := PlayerActionFeedback.opening_build_binding(receipt, batch, viewer)
	if subject.is_empty() or subject.has("card"):
		return subject
	if receipt.get("reason_code") != "card_action_prebound":
		return subject
	var binding := receipt.get("binding", {}) as Dictionary
	var action := str(subject.get("action", ""))
	if action.is_empty() or binding.get("authority_zone") != "committed_escrow" \
			or binding.get("target_bound") != true \
			or binding.get("facility_action_mode") != "BUILD_NEW" \
			or binding.get("card_reservation_request_id") != "intent.reserve." + action:
		return subject
	var definition := str(binding.get("card_definition_id", ""))
	var parts := definition.split(".")
	var facility := ""
	var industry := ""
	if parts.size() == 5 and parts[0] == "starter" and parts[1] == "facility" \
			and parts[2] in ["factory", "market"] and parts[4] == "rank_1":
		facility = parts[2]
		industry = parts[3]
	elif parts.size() == 4 and parts[0] == "facility" \
			and parts[1] in ["factory", "market"] and parts[3] in ["rank_1", "rank_2", "rank_3", "rank_4"]:
		facility = parts[1]
		industry = parts[2]
	else:
		return subject
	var region := str(binding.get("target_region_id", ""))
	var card := str(binding.get("card_instance_id", ""))
	var slot := str(binding.get("target_slot_id", ""))
	if not region.begins_with("region.") or card.is_empty() or slot != "slot.%s.%s.%s" % [region, facility, industry]:
		return subject
	subject.merge({"card": card, "definition": definition, "facility": facility, "industry": industry, "slot": slot, "region": region})
	return subject


func _remember_opening_play(receipt: Dictionary) -> void:
	var batch_number := int(_v075_snapshot.get("batch_number", -1))
	if batch_number < 1 or not _opening_standard_batch(_v075_snapshot, batch_number) \
			or _v075_snapshot.get("phase") != "submission":
		return
	var batch := str(_v075_snapshot.batch_id)
	var subject := _local_batch_build_subject(receipt, batch, _viewer_player_id)
	if subject.is_empty():
		return
	var match_id := str(_v075_snapshot.match_id)
	if _opening_play.is_empty() or _opening_play.get("match_id") != match_id \
			or _opening_play.get("viewer") != _viewer_player_id \
			or _opening_play.get("batch") != batch:
		_opening_status_text = ""
		_opening_play = {
			"match_id": match_id,
			"viewer": _viewer_player_id,
			"batch": batch,
			"batch_number": batch_number,
			"subject": subject,
			"public_id": "",
			"ambiguous": false,
			"entries": {},
			"order": [],
		}
	var action := str(subject.action)
	var entries := _opening_play.get("entries", {}) as Dictionary
	var order := _opening_play.get("order", []) as Array
	if entries.has(action):
		var existing := entries[action] as Dictionary
		if existing.get("subject") != subject:
			existing["ambiguous"] = true
			entries[action] = existing
			_opening_play["ambiguous"] = true
	else:
		var card_id := str(subject.get("card", ""))
		var duplicate_card := false
		if not card_id.is_empty():
			for existing_action: String in order:
				var existing := entries.get(existing_action, {}) as Dictionary
				if str((existing.get("subject", {}) as Dictionary).get("card", "")) == card_id:
					existing["ambiguous"] = true
					entries[existing_action] = existing
					duplicate_card = true
		entries[action] = {"subject": subject, "public_id": "", "ambiguous": duplicate_card}
		order.append(action)
		if order.size() > 1 or duplicate_card:
			_opening_play["ambiguous"] = true
	_opening_play["entries"] = entries
	_opening_play["order"] = order
	if order.size() == 1:
		var single := entries[order[0]] as Dictionary
		_opening_play["subject"] = single.subject
		_opening_play["public_id"] = str(single.get("public_id", ""))


func _forget_opening_play(receipt: Dictionary) -> void:
	if _opening_play.is_empty() or _opening_play.get("viewer") != _viewer_player_id \
			or _opening_play.get("match_id") != _v075_snapshot.get("match_id") \
			or _opening_play.get("batch") != _v075_snapshot.get("batch_id"):
		return
	var removed_action := str(receipt.get("action_id", (receipt.get("binding", {}) as Dictionary).get("action_id", "")))
	if removed_action.is_empty():
		return
	var entries := _opening_play.get("entries", {}) as Dictionary
	if not entries.has(removed_action):
		return
	entries.erase(removed_action)
	var order := _opening_play.get("order", []) as Array
	order.erase(removed_action)
	if order.is_empty():
		_opening_play.clear()
		return
	_opening_play["entries"] = entries
	_opening_play["order"] = order
	if order.size() == 1:
		var single := entries[order[0]] as Dictionary
		_opening_play["subject"] = single.subject
		_opening_play["public_id"] = str(single.get("public_id", ""))
		_opening_play["ambiguous"] = bool(single.get("ambiguous", false))


func _remember_opening_discard(receipt: Dictionary) -> void:
	if _opening_play.is_empty() or _opening_play.get("viewer") != _viewer_player_id \
			or _opening_play.get("match_id") != _v075_snapshot.get("match_id"):
		return
	var batch := str(_opening_play.get("batch", ""))
	var entries := _opening_play.get("entries", {}) as Dictionary
	var order := _opening_play.get("order", []) as Array
	var matched_any := false
	for action: String in order:
		var entry := entries.get(action, {}) as Dictionary
		if entry.is_empty() or bool(entry.get("ambiguous", false)):
			continue
		var subject := entry.get("subject", {}) as Dictionary
		var id := PlayerActionFeedback.opening_discard_public_id(receipt, subject, batch, _viewer_player_id)
		if id.is_empty():
			continue
		matched_any = true
		if not str(entry.get("public_id", "")).is_empty() and str(entry.get("public_id", "")) != id:
			entry["ambiguous"] = true
			_opening_play["ambiguous"] = true
		else:
			entry["public_id"] = id
		entries[action] = entry
	if not matched_any:
		return
	_opening_play["entries"] = entries
	if order.size() == 1:
		var single := entries[order[0]] as Dictionary
		_opening_play["public_id"] = str(single.get("public_id", ""))
		_opening_play["ambiguous"] = bool(single.get("ambiguous", false))
	_refresh_opening_feedback()


func _opening_submission_open() -> bool:
	var batch_number := int(_v075_snapshot.get("batch_number", -1))
	return batch_number >= 2 and _opening_standard_batch(_v075_snapshot, batch_number) \
		and _v075_snapshot.get("phase") == "submission" \
		and _v075_snapshot.get("submission_locked") == false \
		and not _v076_screen_steps_blocks_input()


func _current_batch_has_local_order() -> bool:
	var current_batch := int(_v075_snapshot.get("batch_number", -1))
	if current_batch < 1:
		return false
	if not (_v075_snapshot.get("queued_actions", []) as Array).is_empty():
		return true
	return not _opening_play.is_empty() \
		and _opening_play.get("match_id") == _v075_snapshot.get("match_id") \
		and _opening_play.get("viewer") == _viewer_player_id \
		and int(_opening_play.get("batch_number", -1)) == current_batch


func _is_stale_batch_status(text: String) -> bool:
	if text.is_empty():
		return true
	if not _opening_status_text.is_empty() and text == _opening_status_text:
		return true
	return text in [
		UPKEEP_ACTION_HINT,
		tr(UPKEEP_ACTION_HINT),
		PlayerActionFeedback.text_for_reason("", true, "card.queue"),
		PlayerActionFeedback.text_for_reason("submission_locked_with_full_asset_reservation", true, "submission.lock"),
		PlayerActionFeedback.text_for_reason("maintenance_already_finished", true, "maintenance.finish"),
	]


func _opening_resolution_sentence(subject: Dictionary, result: String) -> String:
	var region := _feed_region_text(str(subject.get("region", "")))
	if result.is_empty() or region.is_empty():
		return ""
	var facility := str(subject.get("facility", ""))
	if facility not in ["factory", "market"]:
		return ""
	if result == "built":
		return tr("你的工厂已在%s建成。请选择下一项行动。", &"opening_resolution") % region \
			if facility == "factory" else tr("你的市场已在%s建成。请选择下一项行动。", &"opening_resolution") % region
	return tr("你的工厂未建成。%s的槽位已被占用。请选择下一项行动。", &"opening_resolution") % region \
		if facility == "factory" else tr("你的市场未建成。%s的槽位已被占用。请选择下一项行动。", &"opening_resolution") % region


func _opening_resolution_message(current_batch: int) -> String:
	var generic := tr("请选择下一项行动。", &"opening_resolution")
	if _opening_play.is_empty() or _opening_play.get("viewer") != _viewer_player_id \
			or _opening_play.get("match_id") != _v075_snapshot.get("match_id") \
			or int(_opening_play.get("batch_number", -1)) != current_batch - 1:
		return generic
	var batch := str(_opening_play.get("batch", ""))
	var history := _v075_snapshot.get("public_history", []) as Array
	var entries := _opening_play.get("entries", {}) as Dictionary
	var order := _opening_play.get("order", []) as Array
	if order.is_empty():
		return generic
	if order.size() == 1:
		if bool(_opening_play.get("ambiguous", false)):
			return generic
		var entry := entries.get(order[0], {}) as Dictionary
		if entry.is_empty() or bool(entry.get("ambiguous", false)):
			return generic
		var subject := entry.get("subject", {}) as Dictionary
		var result := PlayerActionFeedback.opening_public_result(history, str(entry.get("public_id", "")), subject, batch)
		var sentence := _opening_resolution_sentence(subject, result)
		return sentence if not sentence.is_empty() else generic
	if order.size() > 2:
		return generic
	var clauses: Array[String] = []
	var seen_public_ids := {}
	for action: String in order:
		var entry := entries.get(action, {}) as Dictionary
		if entry.is_empty() or bool(entry.get("ambiguous", false)):
			return generic
		var subject := entry.get("subject", {}) as Dictionary
		var public_id := str(entry.get("public_id", ""))
		if public_id.is_empty() or seen_public_ids.has(public_id):
			return generic
		seen_public_ids[public_id] = true
		var result := PlayerActionFeedback.opening_public_result(history, public_id, subject, batch)
		var full := _opening_resolution_sentence(subject, result)
		if full.is_empty():
			return generic
		clauses.append(full.trim_suffix(generic).strip_edges())
	if clauses.size() != order.size():
		return generic
	var sep := " " if TranslationServer.get_locale().get_slice("_", 0) == "en" else ""
	return sep.join(clauses) + sep + generic


func _refresh_standard_goods_feedback() -> void:
	if not _standard_goods_placement_visible() or _v075_snapshot.get("phase") != "submission":
		return
	for result: Dictionary in _v075_snapshot.get("standard_goods_results", []):
		if _reported_goods_results.has(result.action_id):
			continue
		_reported_goods_results[result.action_id] = true
		var product := tr(str(result.product_id), &"deck_zones")
		var region := _facility_public_target_name(str(result.region_id))
		var message := tr("%s已安装于%s。", &"standard_install") if result.status == "committed" else tr("%s的目标%s已变化，商品已退回库存。", &"standard_install")
		_action_status.text = message % [product, region]


func _refresh_opening_feedback() -> void:
	if not is_instance_valid(_action_status):
		return
	_refresh_standard_goods_feedback()
	if not _opening_submission_open():
		if not _opening_status_text.is_empty() and _action_status.text == _opening_status_text:
			_action_status.text = ""
		_opening_status_text = ""
		return
	if _current_batch_has_local_order():
		if not _opening_status_text.is_empty() and _action_status.text == _opening_status_text:
			_action_status.text = ""
		_opening_status_text = ""
		return
	var current_batch := int(_v075_snapshot.get("batch_number", -1))
	if not _opening_play.is_empty() and int(_opening_play.get("batch_number", -1)) == current_batch - 1 \
			and bool(_opening_play.get("next_player_intent", false)):
		return
	if _current_action_mode != "idle" or _action_submission_pending or not _selected_card_id.is_empty():
		return
	if not _is_stale_batch_status(_action_status.text):
		return
	var message := _opening_resolution_message(current_batch)
	_action_status.text = message
	_opening_status_text = message


func _refresh_phase() -> void:
	super._refresh_phase()
	_phase_label.text = tr(_phase_label.text, &"phase_clock")
	_update_final_settlement_phase_label()
	_finish_button.disabled = _finish_button.disabled or bool(_snapshot.get("maintenance_done", false))
	if _snapshot.get("phase") == "maintenance" and _snapshot.get("standard_end_progress_state") == "tracking":
		_refresh_public_end_progress(_snapshot)
	var publication_pending := _v076_facility_publication_busy()
	var merge_blocked := _merge_input_blocked(publication_pending)
	if _active_hand_category == "commodity":
		_merge_button.disabled = not _commodity_merge_phase_reason().is_empty() or merge_blocked
		_merge_button.text = tr("商品合成", &"owned_goods")
	else:
		if not _v075_snapshot.is_empty():
			_merge_button.disabled = not _normal_merge_available() or merge_blocked
		_merge_button.text = "合成"
	_gate_v076_publication_controls(publication_pending)
	if _snapshot.get("phase") == "maintenance" and is_instance_valid(_action_status) and _action_status.text in ["行动已锁定，等待结算。", tr("行动已锁定，等待结算。")]:
		_action_status.text = UPKEEP_ACTION_HINT
	_refresh_opening_feedback()
	_sync_batch_lock_cta_and_stepper()
	if _region_popup.visible:
		if _current_action_mode == "commodity_info":
			var card_id := str(_selected_commodity_item.get("instance_id", ""))
			_sync_commodity_merge_choices(card_id, merge_blocked)
		elif _current_action_mode == "commodity_merge":
			_sync_commodity_merge_choices("", merge_blocked)


func _gate_v076_publication_controls(pending: bool) -> void:
	# Flow rejects gameplay intents while this publication barrier is active.
	# Gate the existing controls; never queue or retry an action automatically.
	# The caller already recomputed all normal phase/lock/commodity rules.
	var controls: Array[Button] = [_finish_button, _lock_button, _merge_button, _apply_stance_button]
	for button in controls:
		if not is_instance_valid(button):
			continue
		var control_id: int = button.get_instance_id()
		if pending:
			if not _v076_publication_control_tooltips.has(control_id):
				_v076_publication_control_tooltips[control_id] = button.tooltip_text
			button.disabled = true
			button.tooltip_text = "正在同步已结算行动，请稍候再操作。"
		elif _v076_publication_control_tooltips.has(control_id):
			button.tooltip_text = str(_v076_publication_control_tooltips[control_id])
	if not pending:
		_v076_publication_control_tooltips.clear()
	_sync_track_acquisition_controls(pending)
	if _planet_first_candidate_enabled():
		_planet_first_layout.call("refresh_supply_command_focus")
	var publication_changed := _v076_publication_controls_pending != pending
	_v076_publication_controls_pending = pending
	if publication_changed:
		_sync_hand_keyboard_access()
	if publication_changed and _current_action_mode == "card_play" and _v075_card_domain(_selected_card_definition_id) == "facility":
		_update_current_action_panel()


func _refresh_history() -> void:
	super._refresh_history()
	if not is_instance_valid(_public_action_feed):
		return
	var entries: Array[Dictionary] = []
	var seen_receipts := {}
	for local_variant in _local_public_feedback:
		_append_unique_action_feed_entry(
			entries,
			seen_receipts,
			(local_variant as Dictionary).duplicate(true)
		)
	var arrangement_projection := _v075_snapshot.get(
		"v076_public_action_arrangement",
		{}
	) as Dictionary
	for ai_receipt_variant in arrangement_projection.get(
		"ai_public_action_receipts",
		[]
	) as Array:
		if ai_receipt_variant is Dictionary:
			var public_entry := _ai_public_action_feed_entry(ai_receipt_variant as Dictionary)
			if not public_entry.is_empty():
				_append_unique_action_feed_entry(entries, seen_receipts, public_entry)
	for row_variant in _v075_snapshot.get("public_history", []) as Array:
		if row_variant is Dictionary:
			_append_unique_action_feed_entry(
				entries,
				seen_receipts,
				_public_history_entry(row_variant as Dictionary)
			)
	for row_variant in _v075_snapshot.get("combat_public_history", []) as Array:
		if row_variant is Dictionary:
			_append_unique_action_feed_entry(
				entries,
				seen_receipts,
				_combat_history_entry(row_variant as Dictionary)
			)
	var current_queue_feedback := _live_owned_card_queue_feedback()
	var history_limit := 10
	if not _latest_owned_card_queue_feedback.is_empty():
		var tracked_entry := _latest_owned_card_queue_feedback["entry"] as Dictionary
		entries.erase(tracked_entry)
		if current_queue_feedback.is_empty():
			# A published lock/removal/phase change retires only this exact queued note.
			_local_public_feedback.erase(tracked_entry)
			_latest_owned_card_queue_feedback.clear()
		else:
			history_limit -= 1
	# Public history can already fill every row when a new batch opens.
	# Keep the local purchase readable behind any still-pending queued action.
	var purchase := _current_track_purchase_feedback()
	if not purchase.is_empty():
		entries.erase(purchase)
		history_limit -= 1
	if entries.size() > history_limit:
		entries.assign(entries.slice(entries.size() - history_limit))
	if not purchase.is_empty():
		entries.push_front(purchase)
	if not current_queue_feedback.is_empty():
		entries.push_front(current_queue_feedback)
	var lines: Array[String] = []
	_blank_public_action_count = 0
	for entry in entries:
		var line := _public_action_line(entry)
		if line.strip_edges().is_empty():
			_blank_public_action_count += 1
			continue
		lines.append(line)
	if lines.is_empty():
		lines.append("[color=#8ca2bd]%s[/color]" % _feed_term("等待第一条公开行动"))
		_current_action_banner.text = _feed_term("当前：等待公开行动")
	elif not current_queue_feedback.is_empty():
		_current_action_banner.text = _feed_term("当前：入队 · %s → %s") % [
			_feed_subject(current_queue_feedback), _feed_target(current_queue_feedback),
		]
	else:
		_current_action_banner.text = _public_feed_headline(entries.back())
	_current_action_banner.tooltip_text = "" if entries.is_empty() else _plain_public_action_line(current_queue_feedback if not current_queue_feedback.is_empty() else entries.back())
	_public_action_feed.text = "\n".join(lines)
	_public_action_feed_visible_count = maxi(
		_public_action_feed_visible_count,
		lines.size() if not entries.is_empty() else 0
	)
	_refresh_central_public_action_arrangement()


func _sync_public_arrangement_source_anchors() -> void:
	if (
		not is_instance_valid(_central_public_action_arrangement)
		or not _central_public_action_arrangement.has_method(
			"set_source_anchor_rects"
		)
	):
		return
	var anchors := {}
	if is_instance_valid(_planet_board):
		var bounds := _planet_board.get_global_rect()
		if bounds.has_area():
			var origin := Vector2(bounds.get_center().x - 16.0, bounds.position.y + 4.0)
			anchors[V075PublicActionArrangement.PUBLIC_QUEUE_ANCHOR] = Rect2(origin, Vector2(32, 44))
	_central_public_action_arrangement.call(
		"set_source_anchor_rects",
		anchors
	)


func _previous_public_batch_for_planning(projection: Dictionary) -> String:
	var match_id := str(_v075_snapshot.get("match_id", ""))
	var batch := int(_v075_snapshot.get("batch_number", 0))
	var current := "batch.%s.%04d" % [match_id, batch]
	if _v075_snapshot.get("ruleset_id") != V075_RULESET_ID or _v075_snapshot.get("match_started") != true \
			or match_id.is_empty() or batch < 2 or _v075_snapshot.get("viewer_id") != _viewer_player_id \
			or _v075_snapshot.get("phase") != "submission" or _v075_snapshot.get("submission_locked") != false \
			or _v075_snapshot.get("batch_id") != current or projection.get("batch_id") != current or projection.get("phase") != "submission":
		return ""
	return "batch.%s.%04d" % [match_id, batch - 1]


func _refresh_central_public_action_arrangement() -> void:
	if not is_instance_valid(_central_public_action_arrangement):
		return
	_central_public_action_arrangement.set("public_region_readout", _feed_region_text)
	var runtime_projection: Dictionary = _v075_snapshot.get(
		"v076_public_action_arrangement",
		{}
	) as Dictionary
	if (
		str(runtime_projection.get("schema", ""))
			== "V076PublicActionArrangementProjectionV1"
		and runtime_projection.get("entries", []) is Array
	):
		# RuntimeOwner owns queue order and receipts. A concealed card has no
		# player-facing seat, tooltip attribution or seat-specific flight origin.
		var projected_entries: Array = (
			runtime_projection.get("entries", []) as Array
		)
		# A viewer-owned row may carry its own instance id solely for the local
		# hand -> arrangement transition.  Rival rows remain fail-closed.  Filter
		# malformed rows individually so one stale/private row cannot erase every
		# valid public card from the player's table.
		var sanitized_entries: Array = []
		for entry_variant in projected_entries:
			if not (entry_variant is Dictionary):
				continue
			var entry := entry_variant as Dictionary
			var row_violation := _public_arrangement_private_key_count(entry)
			if row_violation > 0:
				_central_public_arrangement_private_projection_violation_count += row_violation
				continue
			if entry.get("card_face_mode") in ["back", "card_back"]:
				entry = entry.duplicate()
				entry["seat_label"] = "匿名"
				entry["owner_hint"] = "匿名"
				entry["viewer_owned"] = false
				entry["tooltip"] = tr("匿名牌")
				entry.erase("card_instance_id")
				entry.erase("card_definition_id")
				if entry.has("source_anchor"):
					entry["source_anchor"] = V075PublicActionArrangement.PUBLIC_QUEUE_ANCHOR
			sanitized_entries.append(entry)
		projected_entries = sanitized_entries
		var projection_phase := str(runtime_projection.get("phase", "idle"))
		var projection_phase_text: String = str({
			"submission": "30秒·悬停",
			"resolving": "结算中",
			"maintenance": "历史",
		}.get(projection_phase, "等待提交"))
		var projection_summary: String = (
			"行动按权威公开顺序排列；匿名身份与未公开牌面保持隐藏。"
			if not projected_entries.is_empty()
			else "提交后，玩家行动会在这里形成可悬停排列。"
		)
		_central_public_arrangement_refresh_count += 1
		_central_public_action_arrangement.call(
			"apply_public_arrangement",
			projected_entries,
			str(projection_phase_text),
			projection_summary,
			"归属未公开前显示匿名行动；仅当前玩家自己的授权牌面可见。",
			{
				"phase": projection_phase,
				"previous_planning_batch": _previous_public_batch_for_planning(runtime_projection),
				"batch_id": str(runtime_projection.get("batch_id", "")),
				"revision": int(runtime_projection.get("revision", -1)),
				"handoff_sequence": int(runtime_projection.get("handoff_sequence", 0)),
			}
		)
		_sync_queued_actions_side_rail(projected_entries, projection_phase)
		return
	var entries: Array = []
	var seen_ids: Dictionary = {}
	var contention: Dictionary = _v075_snapshot.get("facility_contention", {}) as Dictionary
	var public_queue_variant: Variant = contention.get(
		"anonymous_global_queue",
		contention.get("anonymous_public_queue", [])
	)
	if public_queue_variant is Array:
		for index in range((public_queue_variant as Array).size()):
			var row_variant: Variant = (public_queue_variant as Array)[index]
			if not (row_variant is Dictionary):
				continue
			var row: Dictionary = row_variant as Dictionary
			var anonymous_id := str(row.get(
				"anonymous_action_id",
				"anonymous.%06d" % index
			))
			var status := str(row.get(
				"resolution_status",
				"pending"
			)).to_lower()
			var state_label := "RESOLVED"
			var accent := "#52d6b8"
			if status in ["fizzled", "fizzle"]:
				state_label = "FIZZLED"
				accent = "#ef8b77"
			elif status in ["pending", "queued"]:
				state_label = "QUEUED"
				accent = "#f3c969"
			elif status in ["resolving", "active"]:
				state_label = "RESOLVING"
				accent = "#7fb6ff"
			var reason := str(row.get("public_reason_code", "等待匿名结算"))
			if str(row.get("action_domain", "")) == "commodity":
				reason = (
					"等待匿名商品行动结算" if status in ["pending", "queued", "resolving", "active"]
					else _commodity_reason_text(reason)
				)
			var entry_id := "central:%s" % anonymous_id
			seen_ids[entry_id] = true
			entries.append({
				"id": entry_id,
				"resolution_id": int(row.get("queue_index", index)),
				"label": "一张匿名牌",
				"title": tr("公开行动 #%d") % (index + 1),
				"owner_hint": "匿名玩家",
				"state": state_label,
				"detail": reason,
				"summary": reason,
				"tooltip": "%s · %s\n%s" % [
					state_label,
					"匿名玩家",
					reason,
				],
				"active": state_label in ["QUEUED", "RESOLVING"],
				"accent": accent,
				"badges": [state_label],
				"hover_action": entry_id,
			})
	# A locally authorized submission is shown by its public card/effect name;
	# rival rows above remain anonymous until the authority publishes them.
	for local_variant in _local_public_feedback:
		if not (local_variant is Dictionary):
			continue
		var local: Dictionary = local_variant as Dictionary
		var local_status := str(local.get("status_label", ""))
		if local_status not in ["SUBMITTED", "QUEUED", "RESOLVING"]:
			continue
		var local_id := "local:%s" % str(local.get(
			"public_receipt_identity",
			_local_feedback_sequence
		))
		if seen_ids.has(local_id):
			continue
		entries.append({
			"id": local_id,
			"resolution_id": 1000 + entries.size(),
			"label": str(local.get("subject_label", "你的行动")),
			"owner_hint": "你",
			"state": local_status,
			"detail": str(local.get("target_label", "等待公开结算")),
			"summary": str(local.get("result_label", "等待结算")),
			"tooltip": "%s · %s\n%s" % [
				str(local.get("action_label", "提交")),
				str(local.get("target_label", "公开目标")),
				str(local.get("result_label", "等待结算")),
			],
			"active": true,
			"accent": "#f3c969",
			"badges": [local_status],
			"hover_action": local_id,
		})
	# Public history is already privacy-sanitized by the RuntimeOwner.  Keep it
	# after the live queue so the center reads left-to-right as current -> past.
	for history_variant in _v075_snapshot.get("public_history", []) as Array:
		if not (history_variant is Dictionary):
			continue
		var history: Dictionary = _public_history_entry(history_variant as Dictionary)
		var history_id := "history:%s" % str(history.get(
			"public_receipt_identity",
			entries.size()
		))
		if seen_ids.has(history_id):
			continue
		seen_ids[history_id] = true
		entries.append({
			"id": history_id,
			"resolution_id": 2000 + entries.size(),
			"label": str(history.get("subject_label", "公开行动")),
			"owner_hint": str(history.get("actor_label", "匿名玩家")),
			"state": str(history.get("status_label", "RESOLVED")),
			"detail": str(history.get("result_label", "已结算")),
			"summary": str(history.get("target_label", "公开目标")),
			"tooltip": _plain_public_action_line(history),
			"active": false,
			"accent": "#52d6b8" if str(history.get("status_label", "")) != "FIZZLED" else "#ef8b77",
			"badges": [str(history.get("status_label", "RESOLVED"))],
			"hover_action": history_id,
		})
	while entries.size() > 16:
		entries.pop_front()
	var phase := str(_v075_snapshot.get("phase", "idle"))
	var phase_text: String = str({
		"submission": "30秒·悬停",
		"resolving": "结算中",
		"maintenance": "历史",
	}.get(phase, "等待提交"))
	var summary: String = (
		"行动会按公开顺序排列；匿名身份与未公开牌面保持隐藏。"
		if not entries.is_empty()
		else "提交后，玩家行动会在这里形成可悬停排列。"
	)
	_central_public_arrangement_refresh_count += 1
	_central_public_action_arrangement.call(
		"apply_public_arrangement",
		entries,
		str(phase_text),
		summary,
		"归属未公开前显示匿名玩家与一张匿名牌；仅公开回执可展开详情。",
		{
			"phase": phase,
			"batch_id": str((_v075_snapshot.get("v076_public_action_arrangement", {}) as Dictionary).get("batch_id", "")),
			"revision": int((_v075_snapshot.get("v076_public_action_arrangement", {}) as Dictionary).get("revision", -1)),
		}
	)


func _on_central_public_entry_hovered(entry: Dictionary) -> void:
	_central_public_arrangement_hover_count += 1
	var state := str(entry.get("state", "")).strip_edges()
	var label := str(entry.get("label", "一张匿名牌")).strip_edges()
	var owner := str(entry.get("owner_hint", "匿名玩家")).strip_edges()
	if label.is_empty():
		label = "一张匿名牌"
	if owner.is_empty():
		owner = "匿名玩家"
	var shown_state := V075PublicActionArrangement.public_state_text(state)
	_current_action_banner.text = _feed_term("当前：%s · %s · %s") % [
		_feed_value(owner, "匿名玩家"), _feed_value(label, "一张匿名牌"), _feed_term(shown_state, "公开状态"),
	]
	_current_action_banner.tooltip_text = _current_action_banner.text


func _public_arrangement_private_key_count(
	value: Variant,
	allow_viewer_owned_card_instance_id := false
) -> int:
	var forbidden := [
		"actor_id", "owner_id", "player_id", "seat", "player_index",
		"card_instance_id", "target_binding", "private_queue",
		"authority_queue", "hidden_order", "true_owner",
	]
	if value is Dictionary:
		var count := 0
		var viewer_owned_scope := allow_viewer_owned_card_instance_id or bool(
			(value as Dictionary).get("viewer_owned", false)
		)
		for key_variant in (value as Dictionary).keys():
			var key := str(key_variant).to_lower()
			var allowed_local_instance_id := (
				key == "card_instance_id" and viewer_owned_scope
			)
			if (key in forbidden and not allowed_local_instance_id) \
				or key.begins_with("private_") \
				or key.begins_with("hidden_"):
				count += 1
			count += _public_arrangement_private_key_count(
				(value as Dictionary).get(key_variant),
				viewer_owned_scope
			)
		return count
	if value is Array:
		var count := 0
		for item in value as Array:
			count += _public_arrangement_private_key_count(
				item,
				allow_viewer_owned_card_instance_id
			)
		return count
	return 0


func _commercial_menu_is_visible() -> bool:
	return is_instance_valid(_commercial_menu_overlay) and _commercial_menu_overlay.is_visible_in_tree()


func _on_commercial_menu_visibility_changed() -> void:
	var menu_open := _commercial_menu_is_visible()
	_virtual_target_rail.set_process_unhandled_key_input(not menu_open)
	_sync_hand_keyboard_access()
	if not menu_open:
		return
	var drag_was_active := _manual_drag_active
	_reset_manual_drag()
	var viewport := get_viewport()
	var drag_data: Variant = viewport.gui_get_drag_data()
	if drag_data is Dictionary and drag_data.get("drag_type") == "v073_card":
		var payload := drag_data.get("payload", {}) as Dictionary
		var card_id := str(payload.get("instance_id", ""))
		if not card_id.is_empty() and is_instance_valid(_hand_card_control_by_id(card_id)):
			viewport.gui_cancel_drag()
			drag_was_active = true
	if drag_was_active and is_instance_valid(_central_public_action_arrangement) \
			and _central_public_action_arrangement.has_method("end_drag_drop_mode"):
		_central_public_action_arrangement.call("end_drag_drop_mode")


func _sync_hand_keyboard_access() -> void:
	if not is_node_ready() or not is_visible_in_tree():
		return
	var table_open := _table_keyboard_shortcuts_allowed()
	if not table_open:
		_keyboard_withdraw_return.clear()
	var blocked := _v076_screen_steps_blocks_input() or not table_open
	var goods_blocked := blocked or _coach_pacing_gate_active or _v076_publication_controls_pending
	for rail: Control in [_hand_rail, _commodity_hand_preview_rail]:
		if not is_instance_valid(rail):
			continue
		for child in rail.get_children():
			var card := child as V075InteractiveCardFace
			if card != null:
				card.set_hand_keyboard_blocked(goods_blocked if card.is_owned_goods_face() else blocked)


func _table_keyboard_shortcuts_allowed() -> bool:
	return (
		not _table_loading_visible
		and not _commercial_menu_is_visible()
		and _public_interaction_mode() not in ["pre_game", "region_popup", "final_settlement", "questionnaire"]
	)


func _shortcut_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.get_modifiers_mask() != 0:
		return
	if not _table_keyboard_shortcuts_allowed() or _v076_screen_steps_blocks_input() or _v076_facility_publication_busy():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	if key.keycode == KEY_H:
		var source := focused as V074TrackCardButton
		if source == null or source.get_parent() != _track_rail or _active_hand_category != "general":
			return
		var destination: V075InteractiveCardFace
		for child in _hand_rail.get_children():
			var card := child as V075InteractiveCardFace
			if card == null or card.focus_mode != Control.FOCUS_ALL or not card.is_visible_in_tree():
				continue
			if not card.is_play_disabled():
				destination = card
				break
			if destination == null:
				destination = card
		if destination != null:
			destination.grab_focus()
			if destination.has_focus():
				get_viewport().set_input_as_handled()
		return
	# Tactile tabletop speed-play shortcuts (never fire while First-Game Guide is active!)
	var coach_active := is_instance_valid(_coach_marks) and bool(_coach_marks.get("_active")) and not bool(_coach_marks.get("_suspended"))
	if coach_active:
		return
	if key.keycode == KEY_F and is_instance_valid(_planet_board) and _planet_board.has_method("is_fullscreen_open"):
		if bool(_planet_board.call("is_fullscreen_open")):
			_planet_board.call("close_fullscreen_map")
		else:
			_planet_board.call("open_fullscreen_map")
		_emit_tabletop_audio("card.select", "hotkey_fullscreen")
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE:
		if is_instance_valid(_planet_board) and _planet_board.has_method("is_fullscreen_open") and bool(_planet_board.call("is_fullscreen_open")):
			_planet_board.call("close_fullscreen_map")
			_emit_tabletop_audio("ui.cancel", "hotkey_esc_fullscreen")
			get_viewport().set_input_as_handled()
			return
		if not _selected_card_id.is_empty():
			_clear_selected_card_and_preview()
			_emit_tabletop_audio("ui.cancel", "hotkey_esc_clear_card")
			get_viewport().set_input_as_handled()
			return
	var digit_idx := -1
	match key.keycode:
		KEY_1: digit_idx = 0
		KEY_2: digit_idx = 1
		KEY_3: digit_idx = 2
		KEY_4: digit_idx = 3
		KEY_5: digit_idx = 4
	if digit_idx >= 0 and _active_hand_category == "general" and str(_v075_snapshot.get("phase", "")) == "submission" and not bool(_v075_snapshot.get("submission_locked", false)):
		var hand_cards: Array[V075InteractiveCardFace] = []
		for child in _hand_rail.get_children():
			var c := child as V075InteractiveCardFace
			if c != null and c.is_visible_in_tree():
				hand_cards.append(c)
		if digit_idx < hand_cards.size():
			var target_card := hand_cards[digit_idx]
			var c_payload := target_card.payload()
			_activate_hand_card(c_payload, false)
			_preview_hand_card_legal_regions_on_globe(c_payload)
			_emit_tabletop_audio("card.select", "hotkey_hand_%d" % (digit_idx + 1))
			get_viewport().set_input_as_handled()


func _clear_selected_card_and_preview() -> void:
	_selected_card_id = ""
	_pending_confirm_binding.clear()
	if is_instance_valid(_planet_board) and _planet_board.has_method("clear_hover_card_legal_preview"):
		_planet_board.call("clear_hover_card_legal_preview")
	if is_instance_valid(_hand_rail):
		for child in _hand_rail.get_children():
			if child is V075InteractiveCardFace:
				(child as V075InteractiveCardFace).set_selected(false)
	_sync_fullscreen_planet_operations()
	_update_current_action_panel()


func _preview_hand_card_legal_regions_on_globe(payload: Dictionary) -> void:
	if not is_instance_valid(_planet_board) or not _planet_board.has_method("set_hover_card_legal_preview"):
		return
	var instance_id := str(payload.get("instance_id", ""))
	if instance_id.is_empty():
		return
	if str(_v075_snapshot.get("phase", "")) != "submission" or bool(_v075_snapshot.get("submission_locked", false)):
		return
	var legal_region_ids := {}
	for opt_v in _v075_snapshot.get("legal_actions", []) as Array:
		if opt_v is Dictionary and str((opt_v as Dictionary).get("card_instance_id", "")) == instance_id:
			var rid := str((opt_v as Dictionary).get("target_region_id", ""))
			if not rid.is_empty():
				legal_region_ids[rid] = true
	for mil_opt in _military_options_for_card(instance_id):
		var mrid := str(mil_opt.get("target_region_id", ""))
		if not mrid.is_empty():
			legal_region_ids[mrid] = true
	var active_ids := _active_region_ids()
	var legal_indices: Array = []
	for i in range(active_ids.size()):
		if legal_region_ids.has(str(active_ids[i])):
			legal_indices.append(i)
	if legal_indices.is_empty():
		_planet_board.call("clear_hover_card_legal_preview")
		return
	var def_id := str(payload.get("card_definition_id", payload.get("definition_id", "")))
	var face_data := _general_card_face_data(payload)
	var card_title := tr(str(face_data.get("name", _card_type_label(def_id))))
	var color_id := str(payload.get("primary_color", "energy"))
	var accent: Color = COLOR_VALUES.get(color_id, Color("#f5d68a"))
	_planet_board.call("set_hover_card_legal_preview", legal_indices, card_title, accent)


func _on_hand_card_hover_ended() -> void:
	if not is_instance_valid(_planet_board) or not _planet_board.has_method("clear_hover_card_legal_preview"):
		return
	if _selected_card_id.is_empty():
		_planet_board.call("clear_hover_card_legal_preview")


func _input(event: InputEvent) -> void:
	if not _keyboard_target_focus.is_empty() and event.is_pressed() and not event.is_echo():
		_keyboard_target_focus.clear()
	if not _keyboard_withdraw_return.is_empty() and event.is_pressed() and not event.is_echo():
		_keyboard_withdraw_return.clear()
	_withdraw_accept_button_id = 0
	if event is InputEventKey and not event.is_echo() and event.is_action(&"ui_accept", true):
		var button := get_viewport().gui_get_focus_owner() as Button
		if button != null and not button.disabled and button.get_index() == QueueRowColumn.REMOVE and _queue_rail.is_ancestor_of(button):
			# BaseButton can emit pressed on either edge of the actual key event.
			_withdraw_accept_button_id = button.get_instance_id()
			set_deferred("_withdraw_accept_button_id", 0)
	if _commercial_menu_is_visible() or _v076_screen_steps_blocks_input():
		return
	if event.is_action_pressed(&"ui_cancel") and is_instance_valid(_start_overlay) and _start_overlay.is_visible_in_tree():
		var start_close := get_node_or_null("%StartOverlayClose") as Button
		if is_instance_valid(start_close):
			get_viewport().set_input_as_handled()
			start_close.pressed.emit()
			return
	# This presentation-only bridge preserves release across a hand-rail rebuild
	# and forwards the same payload to the legal-action path.
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			_manual_drag_last_drop_card_id = ""
			_manual_drag_last_drop_msec = -1
			_manual_drag_payload = _hand_payload_at_position(button.position)
			_manual_drag_card_id = str(_manual_drag_payload.get("instance_id", ""))
			_manual_drag_start_position = button.position
			_manual_drag_active = false
			if not _manual_drag_card_id.is_empty():
				_manual_drag_start_count += 1
			return
		if _manual_drag_active and not _manual_drag_payload.is_empty():
			var drop_position := button.position
			var drop_rect := Rect2()
			if is_instance_valid(_central_public_action_arrangement):
				if _central_public_action_arrangement.has_method("drag_drop_rect"):
					var active_rect: Variant = _central_public_action_arrangement.call(
						"drag_drop_rect"
					)
					if active_rect is Rect2:
						drop_rect = active_rect
				elif _central_public_action_arrangement.has_method("drawer_global_rect"):
					var candidate_rect: Variant = _central_public_action_arrangement.call(
						"drawer_global_rect"
					)
					if candidate_rect is Rect2:
						drop_rect = candidate_rect
			if drop_rect.has_point(drop_position):
				_manual_drag_drop_count += 1
				_on_central_card_drop_requested(
					_manual_drag_payload.duplicate(true)
				)
			else:
				_manual_drag_rejection_count += 1
			if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method(
				"end_drag_drop_mode"
			):
				_central_public_action_arrangement.call("end_drag_drop_mode")
			_reset_manual_drag()
		return
	if event is InputEventMouseMotion and not _manual_drag_payload.is_empty():
		var motion := event as InputEventMouseMotion
		if (
			(motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
			and not _manual_drag_active
			and motion.position.distance_to(_manual_drag_start_position) >= 10.0
		):
			_manual_drag_active = true
			if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method(
				"begin_drag_drop_mode"
			):
				_central_public_action_arrangement.call("begin_drag_drop_mode")


func _hand_payload_at_position(position: Vector2) -> Dictionary:
	if _active_hand_category != "general":
		return {}
	for child in _hand_rail.get_children():
		if not child.has_method("payload") or not (child is Control):
			continue
		var card := child as Control
		if not card.is_visible_in_tree() or not card.get_global_rect().has_point(position):
			continue
		var reader := ReadableCardDetail.active_for(card)
		if is_instance_valid(reader) and reader.is_visible_in_tree() and reader.get_global_rect().has_point(position):
			return {}
		if card is V075InteractiveCardFace and not (card as V075InteractiveCardFace).can_start_card_drag():
			return {}
		var payload := card.call("payload") as Dictionary
		if not payload.is_empty() and payload.has("instance_id"):
			return payload.duplicate(true)
	return {}


func _reset_manual_drag() -> void:
	_manual_drag_card_id = ""
	_manual_drag_payload = {}
	_manual_drag_start_position = Vector2.ZERO
	_manual_drag_active = false


func _on_central_card_drop_requested(payload: Dictionary) -> void:
	if _commercial_menu_is_visible() or _v076_screen_steps_blocks_input():
		return
	var duplicate_key := str(payload.get("instance_id", ""))
	var now_msec := Time.get_ticks_msec()
	if (
		not duplicate_key.is_empty()
		and duplicate_key == _manual_drag_last_drop_card_id
		and now_msec - _manual_drag_last_drop_msec <= 250
	):
		# The native Godot drop callback can follow the manual release bridge in
		# the same frame.  Preserve exact-once submission at the presentation
		# boundary; the authoritative owner still owns the real ledger.
		return
	_manual_drag_last_drop_card_id = duplicate_key
	_manual_drag_last_drop_msec = now_msec
	_central_card_drop_count += 1
	if payload.is_empty():
		_central_card_drop_rejection_count += 1
		return
	_refresh_card_interaction_snapshot()
	if str(_v075_snapshot.get("phase", "idle")) != "submission":
		_central_card_drop_rejection_count += 1
		_show_toast("当前不在出牌窗口", false)
		return
	var card_id := str(payload.get("instance_id", ""))
	if card_id.is_empty():
		_central_card_drop_rejection_count += 1
		_show_toast("拖拽牌身份已失效，请重新选择", false)
		return
	var hand_card := _hand_card_by_id(card_id)
	if hand_card.is_empty():
		# A stale drag payload must never select a card that is no longer in the
		# viewer's authoritative hand.  The arrangement remains presentation-only;
		# revalidation happens against the latest private projection here.
		_central_card_drop_rejection_count += 1
		_show_toast("这张牌已不在手牌中，请重新拖拽", false)
		return
	_central_card_drop_submission_count += 1
	# Reuse typed selection; mouse-down already selected this card, so its drop
	# must not toggle it again before resolving the legal target.
	if _selected_card_id != card_id:
		_on_hand_card_activated(payload)
	var domain := _v075_card_domain(str(payload.get("definition_id", "")))
	if domain != "facility":
		return
	var options: Array = []
	for option_variant in _v075_snapshot.get("legal_actions", []) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		if (
			str(option.get("card_instance_id", "")) == card_id
			and str(option.get("action_domain", "facility")) == "facility"
		):
			options.append(option.duplicate(true))
	if options.is_empty():
		_central_card_drop_rejection_count += 1
		_show_toast("当前没有合法目标，不能提交这张牌", false)
		return
	if options.size() == 1:
		_queue_option_binding(options[0] as Dictionary, "central_drag")
		return
	_region_popup.visible = true
	_region_popup_title.text = "拖拽出牌 · 选择合法目标"
	_region_popup_body.text = "这张牌有 %d 个合法目标；选择后在固定行动区确认。" % options.size()
	_render_target_choices(options, "central_drag")


func _render_target_choices(options: Array, source_surface: String) -> void:
	# The inherited buttons own the original bindings, input and focus.
	super._render_target_choices(options, source_surface)
	if _v075_card_domain(_selected_card_definition_id) != "facility":
		return
	# Legacy facility options omit action_domain. The current selected definition
	# identifies them, while an explicitly different domain keeps its original UI.
	for option: Dictionary in options:
		if option.get("action_domain", "facility") != "facility":
			return
	for i in options.size():
		var option := options[i] as Dictionary
		var button := _region_popup_choices.get_child(i) as Button
		button.set_meta(&"facility_choice_copy", {
			"region": str(option.get("target_region_id", "")),
			"mode": str(option.get("facility_action_mode", "")),
			"role": str(CurrentCardPlayerText.FACILITY_NAMES.get(option.get("facility_type"), "设施")),
			"industry": str(CurrentCardPlayerText.COLORS.get(option.get("industry_id"), "行业")),
			"from_drop": source_surface == "central_drag",
		})
	_refresh_facility_choice_copy()


func _facility_mode_text(mode: String) -> String:
	return tr(str(FACILITY_ACTION_VERBS.get(mode, "设施行动")))


func _facility_public_target_name(region_id: String) -> String:
	var region := _feed_region_text(region_id)
	return region if not region.is_empty() else tr("目标区域")


func _refresh_facility_choice_copy() -> void:
	if not is_instance_valid(_region_popup_choices) or not _region_popup.is_visible_in_tree():
		return
	var count := _region_popup_choices.get_child_count()
	var from_drop := false
	for child in _region_popup_choices.get_children():
		if not child is Button or not child.has_meta(&"facility_choice_copy"):
			return
		var button := child as Button
		var copy := button.get_meta(&"facility_choice_copy") as Dictionary
		button.text = "%s · %s · %s · %s" % [
			_facility_public_target_name(str(copy.region)), _facility_mode_text(str(copy.mode)), tr(str(copy.role)), tr(str(copy.industry)),
		]
		from_drop = bool(copy.from_drop)
	if from_drop and count > 0:
		_region_popup_title.text = tr("拖拽出牌 · 选择合法目标")
		_region_popup_body.text = tr("这张牌有 %d 个合法目标；选择后在固定行动区确认。") % count


func _refresh_facility_queue_row(index: int, row: Node, action: Dictionary) -> void:
	if not row is HBoxContainer or row.get_meta(&"queue_action_id", "") != action.get("action_id"):
		return
	var definition_id := str(action.get("card_definition_id", ""))
	if str(action.get("action_domain", "")) == "commodity" or definition_id.begins_with("commodity."):
		var label := row.get_child(QueueRowColumn.LABEL) as Label
		var region := _facility_public_target_name(str(action.get("target_region_id", "")))
		var product := _owned_standard_install_label(action)
		label.text = tr("%d · 安装商品 → %s", &"standard_install") % [index + 1, region]
		if not product.is_empty():
			label.text = "%d · %s\n→ %s" % [index + 1, product, region]
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			label.mouse_filter = Control.MOUSE_FILTER_PASS
			label.tooltip_text = "%s → %s" % [product, region]
		return
	if _v075_card_domain(definition_id) != "facility":
		return
	var label := row.get_child(QueueRowColumn.LABEL) as Label
	label.text = "%d · %s → %s" % [
		index + 1, tr(_card_type_label(definition_id)), _facility_public_target_name(str(action.get("target_region_id", ""))),
	]
	(row.get_child(QueueRowColumn.EARLIER) as Button).tooltip_text = tr("提前")
	(row.get_child(QueueRowColumn.LATER) as Button).tooltip_text = tr("延后")
	(row.get_child(QueueRowColumn.REMOVE) as Button).tooltip_text = tr("移除")


func _refresh_card_interaction_snapshot() -> void:
	# Refresh the viewer-authorized cache before a rapid requeue drop; this
	# read-only edge never mutates authority, assets, ticks, or RNG.
	if not is_instance_valid(_v075_flow) or not _v075_flow.has_method("local_snapshot"):
		return
	var current := _v075_flow.call("local_snapshot") as Dictionary
	if current.is_empty():
		return
	var ruleset_id := str(current.get("ruleset_id", ""))
	if ruleset_id not in [BASE_V074_RULESET_ID, V075_RULESET_ID]:
		return
	_v075_snapshot = current.duplicate(true)


func _append_unique_action_feed_entry(
	entries: Array[Dictionary],
	seen_receipts: Dictionary,
	entry: Dictionary
) -> void:
	var identity := str(entry.get("public_receipt_identity", ""))
	if identity.is_empty():
		identity = "fallback:%s" % _public_feed_dedup_text(entry)
	if seen_receipts.has(identity):
		_action_feed_duplicate_entry_count += 1
		return
	seen_receipts[identity] = true
	entries.append(entry)


func _live_owned_card_queue_feedback() -> Dictionary:
	if _latest_owned_card_queue_feedback.is_empty() or str(_v075_snapshot.get("phase", "")) != "submission" \
		or bool(_v075_snapshot.get("submission_locked", false)):
		return {}
	var action_id := str(_latest_owned_card_queue_feedback["action_id"])
	var viewer_id := str(_v075_snapshot.get("viewer_id", ""))
	if not viewer_id.is_empty():
		for row in _v075_snapshot.get("queued_actions", []) as Array:
			if row is Dictionary and str(row.get("action_id", "")) == action_id \
				and str(row.get("actor_id", "")) == viewer_id:
				return _latest_owned_card_queue_feedback["entry"] as Dictionary
	return {}


func _current_track_purchase_feedback() -> Dictionary:
	if (
		_latest_track_purchase_feedback.is_empty()
		or _v075_snapshot.get("phase") != "submission"
		or _v075_snapshot.get("viewer_id") != _viewer_player_id
		or _latest_track_purchase_feedback.viewer != _viewer_player_id
		or _latest_track_purchase_feedback.match_id != _v075_snapshot.get("match_id")
		or _latest_track_purchase_feedback.batch != _v075_snapshot.get("batch_number")
	):
		return {}
	var entry: Dictionary = _latest_track_purchase_feedback.entry
	return entry if _local_public_feedback.has(entry) else {}


func _append_local_public_feedback(entry: Dictionary, queued_action_id := "", track_purchase := false) -> void:
	_local_feedback_sequence += 1
	var sanitized := {
		"public_receipt_identity": str(entry.get(
			"public_receipt_identity",
			"local:%06d" % _local_feedback_sequence
		)),
		"actor_label": str(entry.get("actor_label", "你")),
		"action_label": str(entry.get("action_label", "行动")),
		"subject_label": str(entry.get("subject_label", "公开效果")),
		"target_label": str(entry.get("target_label", "公开目标")),
		"cost_label": str(entry.get("cost_label", "成本已结算")),
		"status_label": str(entry.get("status_label", "RESOLVED")),
		"result_label": str(entry.get("result_label", "成功")),
	}
	if entry.has("feed_combat"):
		sanitized["feed_combat"] = (entry["feed_combat"] as Dictionary).duplicate()
	if entry.has("feed_region_id"):
		sanitized["feed_region_id"] = str(entry["feed_region_id"])
	_local_public_feedback.append(sanitized)
	if track_purchase and not _viewer_player_id.is_empty() and _v075_snapshot.get("viewer_id") == _viewer_player_id:
		_latest_track_purchase_feedback = {
			"match_id": _v075_snapshot.get("match_id"), "viewer": _viewer_player_id,
			"batch": _v075_snapshot.get("batch_number"), "entry": sanitized,
		}
	elif sanitized["actor_label"] == "你":
		_latest_track_purchase_feedback.clear()
	if not queued_action_id.is_empty():
		if not _latest_owned_card_queue_feedback.is_empty():
			_local_public_feedback.erase(_latest_owned_card_queue_feedback["entry"] as Dictionary)
		_latest_owned_card_queue_feedback = {"action_id": queued_action_id, "entry": sanitized}
	while _local_public_feedback.size() > 6:
		_local_public_feedback.pop_front()
	_refresh_history()


func _append_combat_public_feedback(cue: Dictionary) -> void:
	var event_kind := str(cue.get("event_kind", ""))
	var payload := _combat_public_display_payload(cue)
	var summary := _combat_public_summary(event_kind, payload)
	if summary.is_empty():
		summary = "公开战斗效果"
	_append_local_public_feedback({
		"public_receipt_identity": "combat:%s" % str(cue.get(
			"observer_correlation_id",
			cue.get("presentation_receipt_id", "")
		)),
		"actor_label": "匿名玩家",
		"action_label": _combat_map_cue_title(event_kind),
		"subject_label": summary if not summary.is_empty() else "一张匿名牌",
		"target_label": _region_label(_combat_cue_target_region(payload)),
		"feed_region_id": _combat_cue_target_region(payload),
		"feed_combat": _feed_combat_facts(event_kind, payload),
		"cost_label": _public_asset_cost_label(payload),
		"status_label": _public_status_label(event_kind, payload),
		"result_label": _public_result_label(event_kind, payload),
	})
	if not _private_pending:
		_combat_status.text = _plain_public_action_line(_local_public_feedback.back())


func _ai_public_action_feed_entry(receipt: Dictionary) -> Dictionary:
	# These are planning receipts. Private requests and passes have no public card;
	# any later committed effect arrives through public_history.
	if receipt.get("public_card") != true or receipt.get("status", "QUEUED") != "QUEUED" \
			or receipt.get("card_face_mode", "back") != "back":
		return {}
	var receipt_identity: Variant = receipt.get("receipt_id")
	if not receipt.has("receipt_id"):
		receipt_identity = JSON.stringify(receipt).sha256_text()
	return {
		"public_receipt_identity": "ai:%s" % str(receipt_identity),
		"actor_label": "匿名玩家",
		"action_label": "出牌",
		"subject_label": "一张匿名牌",
		"target_label": "按公开结算顺序",
		"cost_label": "成本按规则结算",
		"status_label": "QUEUED",
		"result_label": "已进入公开排列",
	}


func _public_history_entry(row: Dictionary) -> Dictionary:
	var outcome := str(row.get("outcome_id", ""))
	var reason := str(row.get("reason_code", ""))
	if str(row.get("action_domain", "")) == "commodity":
		var committed := (
			outcome == "commodity_action_resolved"
			and reason == "commodity_install_committed"
			and row.get("effect_committed") is bool and bool(row["effect_committed"])
		)
		var fizzled := (
			outcome == "commodity_action_fizzled"
			and reason == "commodity_install_bound_target_changed"
			and row.get("effect_committed") is bool and not bool(row["effect_committed"])
		)
		return {
			"public_receipt_identity": _public_receipt_key("public", row),
			"actor_label": "匿名玩家",
			"action_label": "商品配置",
			"subject_label": "一项商品行动",
			"target_label": "原绑定设施",
			"cost_label": "零资产费 · 1个普通行动",
			"status_label": "RESOLVED" if committed else "FIZZLED" if fizzled else "UNCONFIRMED",
			"result_label": "商品配置已生效" if committed else "条件变化，商品退回；行动不补回" if fizzled else "结果待权威确认",
		}
	var display := V075PublicActionArrangement.public_outcome_display(row)
	var action_label := "结算"
	if outcome == "unified_track_acquisition":
		action_label = "购买" if reason == "normal_card_purchased_to_discard" else "取得"
	elif outcome == "final_settlement":
		action_label = "终局结算"
	elif outcome == "victory_qualification_latched":
		action_label = "胜利资格"
	elif outcome in ["facility_action_resolved", "facility_action_fizzled"]:
		action_label = "设施行动"
	elif outcome in ["monster_action_resolved", "monster_action_fizzled"]:
		action_label = "怪兽行动"
	elif outcome in ["military_action_resolved", "military_action_fizzled"]:
		action_label = "军队行动"
	var target_region := str(row.get("target_region_id", ""))
	if target_region.is_empty():
		target_region = str(row.get("region_id", "公开目标"))
	return {
		"public_receipt_identity": _public_receipt_key("public", row),
		"actor_label": "匿名玩家",
		"action_label": action_label,
		"subject_label": _public_card_or_effect_label(row, reason, outcome),
		"target_label": _region_label(target_region),
		"feed_region_id": target_region if target_region.begins_with("region.") else "",
		"cost_label": _public_asset_cost_label(row),
		"status_label": str(display.get("status", "UNCONFIRMED")),
		"result_label": str(display.get("result", "结果待确认")),
	}


func _combat_public_summary(event_kind: String, payload: Dictionary) -> String:
	var status := _public_status_label(event_kind, payload)
	if status == "FIZZLED":
		return "行动未生效"
	if status == "UNCONFIRMED":
		return "公开结果待确认"
	return _combat_map_cue_summary(event_kind, payload)


func _combat_history_entry(row: Dictionary) -> Dictionary:
	var event_kind := str(row.get("event_kind", row.get("outcome_id", "")))
	var payload := _combat_public_display_payload(row)
	var summary := _combat_public_summary(event_kind, payload)
	if summary.is_empty():
		summary = "公开战斗结果"
	return {
		"public_receipt_identity": _public_receipt_key("combat", row),
		"actor_label": "匿名玩家",
		"action_label": _combat_map_cue_title(event_kind),
		"subject_label": summary if not summary.is_empty() else "一张匿名牌",
		"target_label": _region_label(_combat_cue_target_region(payload)),
		"feed_region_id": _combat_cue_target_region(payload),
		"feed_combat": _feed_combat_facts(event_kind, payload),
		"cost_label": _public_asset_cost_label(payload),
		"status_label": _public_status_label(event_kind, payload),
		"result_label": _public_result_label(event_kind, payload),
	}


func _combat_public_display_payload(row: Dictionary) -> Dictionary:
	# Runtime history is already projected as public data, while presentation
	# cues wrap the same facts in `public_payload`. Copy only the display fields
	# consumed below so a malformed or future row can never become a UI
	# pass-through merely because the wrapper is absent.
	var source_variant: Variant = row.get("public_payload", row)
	if not (source_variant is Dictionary):
		# Local display diagnostic only; never forwarded to an Owner or receipt.
		return {"_display_payload_invalid": true}
	var source := source_variant as Dictionary
	var result := {}
	if row.get("event_kind") == "monster_trample_resolved" and source.get("facility_damage_receipt_ids") is Array:
		return {"public_trample_route": true}
	for field_name in [
		"public_summary",
		"region_id",
		"target_region_id",
		"destination_region_id",
		"start_region_id",
		"target_monster_source_instance_id",
		"primary_asset_cost",
		"asset_debit_count",
		"fizzled",
		"outcome",
		"refresh_percent",
		"new_rank",
		"source_rank",
		"distance_milli_arc",
		"region_damage_budget",
		"damage_amount",
		"facility_type",
		"preferred_industry_color",
	]:
		if source.has(field_name):
			result[field_name] = source.get(field_name)
	return result


func _feed_term(source: String, fallback := "公开效果") -> String:
	# Only authored terms from this context are eligible. A future receipt field
	# or debug identifier cannot accidentally become a player-facing caption.
	var english := str(PUBLIC_FEED_ENGLISH.get_message(source, &"public_action_feed"))
	if english.is_empty():
		source = fallback
		english = str(PUBLIC_FEED_ENGLISH.get_message(fallback, &"public_action_feed"))
	return source if TranslationServer.get_locale().get_slice("_", 0) == "zh" else english


func _feed_region_text(value: String) -> String:
	var number := _public_region_number(_public_map_region_name(value))
	return _feed_term("区域 %s") % number if not number.is_empty() else ""


func _public_map_region_name(value: String) -> String:
	# Region IDs are zero-based internal keys. Use the public map's own name
	# so the displayed number agrees with the planet and target selector.
	if value.begins_with("region."):
		var projection := _snapshot.get("map_player_projection", {}) as Dictionary
		if projection.is_empty():
			projection = _v075_snapshot.get("map_player_projection", {}) as Dictionary
		var popup := (projection.get("region_popup_by_id", {}) as Dictionary).get(value, {}) as Dictionary
		return str(popup.get("display_name", ""))
	return value


func _public_region_number(value: String) -> String:
	for prefix: String in ["Region ", "区域 "]:
		if value.begins_with(prefix):
			var suffix := value.trim_prefix(prefix)
			if suffix.length() <= 4 and suffix.is_valid_int() and suffix.to_int() > 0:
				return suffix
	return ""


func _feed_value(value: String, fallback: String) -> String:
	if value.begins_with("AI玩家 "):
		var seat := value.trim_prefix("AI玩家 ")
		if seat.is_valid_int() and seat.to_int() >= 1 and seat.to_int() <= 8:
			return _feed_term("AI玩家 %d") % seat.to_int()
	for prefix: String in ["公开成本 ", "资产消耗 "]:
		if value.begins_with(prefix):
			var amount := value.trim_prefix(prefix)
			if amount.is_valid_int() and amount.to_int() >= 0:
				return _feed_term(prefix + "%d") % amount.to_int()
	var region := _feed_region_text(value)
	if not region.is_empty():
		return region
	var colors := ["生命", "能源", "工业", "科技", "商业", "航运"]
	if value in CurrentCardPlayerText.MONSTER_NAMES.values() or value in CurrentCardPlayerText.MILITARY_NAMES.values():
		return tr(value)
	for noun: String in ["工厂", "市场", "仓库"]:
		if value.ends_with(noun) and value.trim_suffix(noun) in colors:
			return tr(value)
	if value.ends_with("商品") and value.trim_suffix("商品") in colors:
		return _feed_term("%s商品") % _feed_term(value.trim_suffix("商品"))
	var parts := value.split(" · ")
	if parts.size() == 2 and parts[0] in ["工厂", "市场", "仓库", "军队", "怪兽"] and parts[1] in colors:
		return "%s · %s" % [_feed_term(parts[0]), _feed_term(parts[1])]
	return _feed_term(value, fallback)


func _feed_combat_facts(event_kind: String, payload: Dictionary) -> Dictionary:
	var facts := {"event": event_kind}
	# These are the same published fields used by _combat_map_cue_summary.
	# Private costs, actors, instance IDs and an arbitrary summary stay out.
	for key: String in ["damage_amount", "new_rank", "source_rank", "region_damage_budget", "refresh_percent"]:
		if payload.get(key) is int:
			facts[key] = payload[key]
	if payload.get("facility_type") in ["factory", "market", "warehouse"]:
		facts["facility_type"] = payload["facility_type"]
	return facts


func _feed_combat_text(facts: Dictionary, status: String) -> String:
	if status == "FIZZLED":
		return _feed_term("行动未生效")
	if status == "UNCONFIRMED":
		return _feed_term("公开结果待确认")
	match str(facts.get("event", "")):
		"monster_refreshed":
			if facts.has("refresh_percent"):
				return _feed_term("同族牌恢复 %d%% 最大生命") % int(facts["refresh_percent"])
			return _feed_term("同族牌恢复生命")
		"monster_upgraded":
			var level := int(facts.get("new_rank", facts.get("source_rank", 0)))
			return _feed_term("升级至 L%d，旧技能冷却保持") % level if level > 0 else _feed_term("怪兽已升级")
		"monster_trample_resolved":
			if facts.has("region_damage_budget") or facts.has("damage_amount"):
				return _feed_term("践踏伤害预算 %d") % int(facts.get("region_damage_budget", facts.get("damage_amount")))
			return _feed_term("践踏已结算")
		"monster_basic_attack":
			if facts.has("damage_amount"):
				return _feed_term("到达后基础攻击 · %d 伤害") % int(facts["damage_amount"])
			return _feed_term("到达后基础攻击")
		"monster_damaged":
			if facts.has("damage_amount"):
				return _feed_term("怪兽受到 %d 伤害") % int(facts["damage_amount"])
			return _feed_term("怪兽受到伤害")
		"facility_combat_damaged":
			var facility := str({"factory": "工厂", "market": "市场", "warehouse": "仓库"}.get(facts.get("facility_type", ""), ""))
			return _feed_term("%s受到战斗伤害") % _feed_term(facility) if not facility.is_empty() else _feed_term("设施受到战斗伤害")
	var caption := str({
		"monster_deployed": "怪兽已部署", "monster_replaced": "旧怪兽撤回，新怪兽部署",
		"monster_moved": "沿动态地区最短路径移动", "monster_private_skill_resolved": "私密技能公开效果已结算",
		"monster_downed": "怪兽倒地", "monster_destroyed": "怪兽被摧毁",
		"military_region_assault": "区域总伤害预算已分配", "military_monster_assault": "锁定怪兽受到一次攻击",
		"military_withdrawn": "任务完成，军队撤离并进入弃牌池", "armor_absorbed": "护甲吸收伤害",
	}.get(facts.get("event", ""), "公开战斗效果"))
	return _feed_term(caption)


func _feed_subject(entry: Dictionary) -> String:
	var facts := entry.get("feed_combat", {}) as Dictionary
	if not facts.is_empty():
		return _feed_combat_text(facts, str(entry.get("status_label", "UNCONFIRMED")))
	return _feed_value(str(entry.get("subject_label", "")), "公开效果")


func _feed_target(entry: Dictionary) -> String:
	if entry.has("feed_region_id") and not str(entry["feed_region_id"]).is_empty():
		var region := _feed_region_text(str(entry["feed_region_id"]))
		return region if not region.is_empty() else _feed_term("公开目标")
	return _feed_value(str(entry.get("target_label", "")), "未公布目标")


func _feed_state(entry: Dictionary) -> String:
	return _feed_term(V075PublicActionArrangement.public_state_text(str(entry.get("status_label", "UNCONFIRMED"))))


func _configure_public_feed_keyboard() -> void:
	_public_feed_scroll.focus_mode = Control.FOCUS_ALL
	_public_feed_scroll.draw_focus_border = true
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.border_color = Color("#8adfea")
	outline.set_border_width_all(2)
	_public_feed_scroll.add_theme_stylebox_override(&"focus", outline)
	_public_feed_scroll.gui_input.connect(_on_public_feed_gui_input)
	var layout_button := %PlanetFirstLayoutButton as Button
	var previous_pause_next := _pause_button.focus_next
	var previous_layout_previous := layout_button.focus_previous
	var sync_focus_order := func() -> void:
		if not is_instance_valid(_pause_button) or not is_instance_valid(layout_button) or not is_instance_valid(_public_feed_scroll):
			return
		if not _public_feed_scroll.is_visible_in_tree():
			_pause_button.focus_next = previous_pause_next
			layout_button.focus_previous = previous_layout_previous
			return
		if not _pause_button.is_inside_tree() or not layout_button.is_inside_tree():
			return
		# These adjacent stable table controls straddle the visible history. They
		# do not depend on the lifetime of individual cards in the rotating rail.
		_pause_button.focus_next = _pause_button.get_path_to(_public_feed_scroll)
		_public_feed_scroll.focus_previous = _public_feed_scroll.get_path_to(_pause_button)
		_public_feed_scroll.focus_next = _public_feed_scroll.get_path_to(layout_button)
		layout_button.focus_previous = layout_button.get_path_to(_public_feed_scroll)
	_public_feed_scroll.visibility_changed.connect(sync_focus_order)
	sync_focus_order.call()
	_current_action_banner.mouse_filter = Control.MOUSE_FILTER_PASS
	_refresh_public_feed_accessibility()


func _refresh_public_feed_accessibility() -> void:
	_public_feed_scroll.accessibility_name = tr("公开行动记录")
	_public_feed_scroll.accessibility_description = tr("上下键逐行滚动，上下翻页键翻页，Tab 离开。")


func _on_public_feed_gui_input(event: InputEvent) -> void:
	if not _public_feed_scroll.has_focus() or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.alt_pressed or key.ctrl_pressed or key.meta_pressed or key.shift_pressed:
		return
	var font := _public_action_feed.get_theme_font(&"normal_font")
	var line := maxi(1, ceili(font.get_height(_public_action_feed.get_theme_font_size(&"normal_font_size"))))
	var page := maxi(line, int(_public_feed_scroll.get_v_scroll_bar().page) - line)
	match key.keycode:
		KEY_UP:
			_public_feed_scroll.scroll_vertical -= line
		KEY_DOWN:
			_public_feed_scroll.scroll_vertical += line
		KEY_PAGEUP:
			_public_feed_scroll.scroll_vertical -= page
		KEY_PAGEDOWN:
			_public_feed_scroll.scroll_vertical += page
		_:
			return
	_public_feed_scroll.accept_event()


func _public_action_line(entry: Dictionary) -> String:
	return _public_feed_detail(entry, true)


func _plain_public_action_line(entry: Dictionary) -> String:
	return _public_feed_detail(entry, false)


func _public_feed_detail(entry: Dictionary, rich: bool) -> String:
	var actor := _feed_value(str(entry.get("actor_label", "")), "匿名玩家")
	var action := _feed_value(str(entry.get("action_label", "")), "行动")
	var subject := _feed_subject(entry)
	var target := _feed_target(entry)
	var state := _feed_state(entry)
	var parts: PackedStringArray = []
	parts.append("[color=#7fd8d0]%s[/color]" % _bbcode_safe(actor) if rich else actor)
	parts.append("[b]%s[/b]" % _bbcode_safe(action) if rich else action)
	if target == _feed_term("未公布目标"):
		parts.append(_bbcode_safe(subject) if rich else subject)
	else:
		parts.append("%s → %s" % [_bbcode_safe(subject), _bbcode_safe(target)] if rich else "%s → %s" % [subject, target])
	parts.append("[color=#8fb8e8]%s[/color]" % _bbcode_safe(state) if rich else state)
	var raw_cost := str(entry.get("cost_label", ""))
	if raw_cost in ["无消耗", "免费取得", "零资产费 · 1个普通行动"] or raw_cost.begins_with("公开成本 ") or raw_cost.begins_with("资产消耗 "):
		var cost := _feed_value(raw_cost, "")
		if not cost.is_empty():
			parts.append(_bbcode_safe(cost) if rich else cost)
	var raw_result := str(entry.get("result_label", ""))
	if not raw_result.is_empty() and not (raw_result == "成功" and entry.get("status_label") == "RESOLVED"):
		var result := _feed_value(raw_result, "结果待确认")
		if result != state and result != subject:
			parts.append("[color=#f0c76b]%s[/color]" % _bbcode_safe(result) if rich else result)
	return " · ".join(parts)


func _public_feed_headline(entry: Dictionary) -> String:
	var target := _feed_target(entry)
	var action := _feed_value(str(entry.get("action_label", "")), "行动")
	var status := str(entry.get("status_label", "UNCONFIRMED"))
	var facts := entry.get("feed_combat", {}) as Dictionary
	if status == "RESOLVED" and facts.get("event") == "facility_combat_damaged":
		var named := str({"factory":"工厂受损", "market":"市场受损", "warehouse":"仓库受损"}.get(facts.get("facility_type", ""), ""))
		action = tr(named) if not named.is_empty() else _feed_term("设施受损")
	elif status in ["FIZZLED", "UNCONFIRMED"]:
		action = _feed_state(entry)
	if target in [_feed_term("公开目标"), _feed_term("未公布目标")]:
		return action
	return "%s · %s" % [target, action]


func _bbcode_safe(value: String) -> String:
	return value.replace("[", "［").replace("]", "］")


func _public_feed_dedup_text(entry: Dictionary) -> String:
	return "%s · %s · %s → %s · %s · %s" % [
		str(entry.get("actor_label", "匿名玩家")),
		str(entry.get("action_label", "行动")),
		str(entry.get("subject_label", "一张匿名牌")),
		str(entry.get("target_label", "公开目标")),
		V075PublicActionArrangement.public_state_text(str(entry.get("status_label", "UNCONFIRMED"))),
		str(entry.get("result_label", "结果待确认")),
	]


func _public_card_or_effect_label(
	row: Dictionary,
	reason: String,
	outcome: String
) -> String:
	for field_name in [
		"public_card_name",
		"public_effect_name",
		"public_summary",
	]:
		var label := str(row.get(field_name, "")).strip_edges()
		if not label.is_empty():
			return label
	if outcome in ["unified_track_acquisition", "final_settlement"]:
		return _public_reason_text(reason, outcome)
	return "一张匿名牌"


func _public_receipt_key(prefix: String, row: Dictionary) -> String:
	for field_name in [
		"presentation_receipt_id",
		"combat_receipt_id",
		"receipt_id",
		"anonymous_action_id",
	]:
		var identity := str(row.get(field_name, "")).strip_edges()
		if not identity.is_empty():
			return "%s:%s" % [prefix, identity]
	return "%s:fallback:%s" % [prefix, JSON.stringify(row).sha256_text()]


func _public_reason_text(reason: String, outcome: String) -> String:
	return {
		"normal_card_purchased_to_discard": "普通卡进入弃牌堆",
		"commodity_claimed": "商品进入库存",
		"final_settlement_committed_exact_once": "终局结果已确认",
		"facility_action_resolved": "匿名设施牌已结算",
	}.get(reason, "公开效果") as String


func _public_asset_cost_label(payload: Dictionary) -> String:
	if payload.has("primary_asset_cost"):
		return "公开成本 %d" % int(payload.get("primary_asset_cost", 0))
	if payload.has("asset_debit_count"):
		return "资产消耗 %d" % int(payload.get("asset_debit_count", 0))
	return "成本按规则结算"


func _combat_public_outcome_state(payload: Dictionary) -> String:
	# Physical mission history already publishes this finite enum. Do not copy
	# raw mission receipts or private fields into the display projection.
	if payload.get("_display_payload_invalid", false) == true:
		return "UNCONFIRMED"
	if payload.has("fizzled") and not (payload.get("fizzled") is bool):
		return "UNCONFIRMED"
	if not payload.has("outcome"):
		return ""
	var outcome := str(payload.get("outcome", ""))
	if outcome not in ["resolved", "fizzled"]:
		return "UNCONFIRMED"
	if payload.has("fizzled") and (not (payload.get("fizzled") is bool) or bool(payload.get("fizzled")) != (outcome == "fizzled")):
		return "UNCONFIRMED"
	return "FIZZLED" if outcome == "fizzled" else "RESOLVED"


func _public_result_label(event_kind: String, payload: Dictionary) -> String:
	var public_outcome := _combat_public_outcome_state(payload)
	if public_outcome == "UNCONFIRMED":
		return "结果待确认"
	if public_outcome == "FIZZLED":
		return "行动未生效"
	if bool(payload.get("fizzled", false)) or "fizzled" in event_kind:
		return "行动未生效"
	if event_kind in ["military_region_assault", "military_monster_assault"]:
		return "攻击"
	if event_kind == "monster_moved":
		return "移动"
	if event_kind == "military_withdrawn":
		return "撤离"
	return "成功"


func _public_status_label(event_kind: String, payload: Dictionary) -> String:
	var public_outcome := _combat_public_outcome_state(payload)
	if public_outcome in ["UNCONFIRMED", "FIZZLED"]:
		return public_outcome
	if bool(payload.get("fizzled", false)) or "fizzled" in event_kind:
		return "FIZZLED"
	if "withdraw" in event_kind:
		return "WITHDRAWN"
	if "submitted" in event_kind:
		return "SUBMITTED"
	if "queued" in event_kind:
		return "QUEUED"
	if "resolving" in event_kind:
		return "RESOLVING"
	return "RESOLVED"


func _action_feedback_p95_ms() -> float:
	if _action_feedback_samples_msec.is_empty():
		return 0.0
	var ordered: Array[int] = _action_feedback_samples_msec.duplicate()
	ordered.sort()
	var index := mini(
		ordered.size() - 1,
		ceili(float(ordered.size()) * 0.95) - 1
	)
	return float(ordered[index])


func _clear_combat_projection() -> void:
	_chosen_owned_monster.clear()
	_owned_monster_selector.get_popup().hide()
	_owned_monster_selector.clear()
	_owned_monster_selector.get_parent().hide()
	_combat_projection = {}
	_preferred_source_instance_id = ""
	_combat_collapsed = true
	if is_instance_valid(_combat_surface):
		_combat_surface.call(
			"apply_projection",
			{
				"schema": "V075CombatPlayerProjectionV1",
				"ruleset_id": V075_RULESET_ID,
				"viewer_player_id": _viewer_player_id,
				"phase": "idle",
				"combat_requests_allowed": false,
				"terminal_combat_quiescent": false,
				"public_monsters": [],
				"own_monster_skill_sources": [],
				"military_task_options": [],
				"public_monster_count": 0,
				"own_private_skill_source_count": 0,
			},
			""
		)
	_set_combat_projection_status(_combat_projection)
	_set_combat_surface_visibility()
	_sync_combat_map_projection()


func _update_combat_session(snapshot: Dictionary) -> void:
	var session_key := str(
		snapshot.get(
			"session_id",
			snapshot.get("match_id", snapshot.get("game_id", ""))
		)
	)
	if (
		not session_key.is_empty()
		and not _combat_session_key.is_empty()
		and session_key != _combat_session_key
	):
		_reset_combat_state()
	if not session_key.is_empty():
		_combat_session_key = session_key
	if str(snapshot.get("phase", "")) == "idle":
		if not _combat_terminal_phase.is_empty():
			_reset_combat_state()


func _sync_terminal_phase(phase: String) -> void:
	if phase in TERMINAL_PHASES:
		_combat_terminal_phase = phase
		if (
			_presentation_source_mode
				== PRESENTATION_SOURCE_ISOLATED_PREVIEW
			and is_instance_valid(_presentation_consumer)
		):
			_presentation_consumer.call("set_terminal_phase", phase)
	elif phase in ["idle", "submission", "batch_active", "maintenance"]:
		if not _combat_terminal_phase.is_empty():
			_reset_combat_state()


func _is_combat_terminal() -> bool:
	return not _combat_terminal_phase.is_empty()


func _reset_combat_animation_bridge() -> void:
	for receipt_id_variant in (
		_combat_animation_active_receipts.keys().duplicate()
	):
		_finish_combat_animation_receipt(str(receipt_id_variant))
	_combat_animation_active_receipts.clear()
	_combat_animation_last_envelope = {}
	_combat_animation_envelope_count = 0
	_combat_animation_envelope_rejection_count = 0
	_combat_animation_director_queue_count = 0
	_combat_animation_director_rejection_count = 0
	_combat_animation_director_finish_count = 0
	_combat_animation_director_finish_missing_count = 0
	_combat_animation_surface_applied_count = 0
	_combat_animation_surface_rejection_count = 0
	_combat_animation_terminal_rejection_count = 0
	_combat_animation_privacy_rejection_count = 0
	_combat_animation_anchor_projection_count = 0
	_combat_animation_anchor_missing_count = 0
	_combat_animation_sanitized_field_count = 0
	_combat_animation_finish_evidence_count = 0
	_combat_animation_last_rejection_reason = "none"


func _reset_combat_state() -> void:
	var map_view := _combat_map_view()
	if is_instance_valid(map_view) and map_view.has_method("reset_public_resolution_camera"):
		map_view.call("reset_public_resolution_camera")
	_reset_private_pending()
	_reset_military_pending()
	_reset_combat_animation_bridge()
	_reset_phase6_animation_bridges()
	_combat_terminal_phase = ""
	_combat_map_cues.clear()
	_trample_map_sync_pending = false
	for effect_id_variant in _resolution_screen_links.keys().duplicate():
		_expire_resolution_presentation(str(effect_id_variant))
	_resolution_screen_links.clear()
	_resolution_visual_receipt_ids.clear()
	_resolution_visual_sequence = 0
	_resolution_link_started_count = 0
	_resolution_link_endpoint_sample_count = 0
	_resolution_link_endpoint_parity_count = 0
	_resolution_link_max_endpoint_error_px = 0.0
	_resolution_facility_animation_request_count = 0
	_resolution_fizzle_success_model_request_count = 0
	_combat_map_last_sync_signature = ""
	if (
		_presentation_source_mode
			== PRESENTATION_SOURCE_ISOLATED_PREVIEW
		and is_instance_valid(_presentation_consumer)
	):
		_presentation_consumer.call("reset_for_new_match")
	if (
		is_instance_valid(_combat_surface)
		and _combat_surface.has_method("reset_presentation_cues")
	):
		_combat_surface.call("reset_presentation_cues")
	_clear_combat_projection()


func _reset_phase6_animation_bridges() -> void:
	for receipt_id_variant in _facility_animation_active_receipts.keys().duplicate():
		_finish_facility_animation_receipt(str(receipt_id_variant), {
			"completion_source": "session_reset",
		})
	for receipt_id_variant in _track_animation_active_receipts.keys().duplicate():
		_finish_track_animation_receipt(str(receipt_id_variant))
	_facility_animation_active_receipts.clear()
	_facility_animation_last_envelope = {}
	_facility_animation_envelope_count = 0
	_facility_animation_director_queue_count = 0
	_facility_animation_director_rejection_count = 0
	_facility_animation_director_finish_count = 0
	_facility_animation_director_finish_missing_count = 0
	_facility_animation_map_extended_request_count = 0
	_facility_animation_map_legacy_fallback_count = 0
	_facility_animation_map_rejection_count = 0
	_facility_animation_map_finish_signal_count = 0
	_facility_animation_expiry_fallback_finish_count = 0
	_facility_animation_anchor_projection_count = 0
	_facility_animation_anchor_missing_count = 0
	_facility_animation_last_rejection_reason = "none"
	_track_animation_active_receipts.clear()
	_track_animation_receipt_by_scroll_sequence.clear()
	_track_animation_last_envelope = {}
	_track_animation_last_finish_evidence = {}
	_track_animation_authority_receipt_count = 0
	_track_animation_envelope_count = 0
	_track_animation_director_queue_count = 0
	_track_animation_director_rejection_count = 0
	_track_animation_director_finish_count = 0
	_track_animation_director_finish_missing_count = 0
	_track_animation_settle_signal_count = 0
	_track_animation_coalesced_finish_count = 0
	_track_animation_anchor_projection_count = 0
	_track_animation_anchor_missing_count = 0
	_track_animation_last_rejection_reason = "none"


func _is_combat_receipt(receipt: Dictionary) -> bool:
	var event_kind := str(
		receipt.get(
			"presentation_kind",
			receipt.get("event_kind", receipt.get("kind", ""))
		)
	)
	return (
		not str(receipt.get("presentation_receipt_id", "")).is_empty()
		or not str(receipt.get("combat_receipt_id", "")).is_empty()
		or event_kind in COMBAT_EVENT_KINDS
	)


func _private_skill_intent_kind() -> String:
	var combat_capabilities := _v075_capabilities.get("combat", {}) as Dictionary
	return str(combat_capabilities.get(
		"private_skill_intent_kind",
		DEFAULT_PRIVATE_SKILL_INTENT_KIND
	))


func _military_intent_kind() -> String:
	var combat_capabilities := _v075_capabilities.get("combat", {}) as Dictionary
	return str(combat_capabilities.get(
		"military_intent_kind",
		DEFAULT_MILITARY_INTENT_KIND
	))


func _set_combat_surface_visibility() -> void:
	if not is_instance_valid(_combat_surface):
		return
	_combat_surface.visible = not _combat_collapsed
	_combat_collapse_button.text = "展开" if _combat_collapsed else "收起"
	_combat_collapse_button.tooltip_text = (
		"展开战斗投影" if _combat_collapsed else "收起战斗投影"
	)


func _toggle_combat_surface() -> void:
	_combat_collapsed = not _combat_collapsed
	_set_combat_surface_visibility()
	_resolve_combat_layout()
	# Containers finish the expanded/collapsed minimum-size negotiation on the
	# following frame. Re-measure once so a populated surface cannot retain the
	# previous state's fill-vs-scroll decision.
	call_deferred("_resolve_combat_layout")


func _on_combat_viewport_size_changed() -> void:
	_apply_responsive_layout()
	_resolve_combat_layout()
	# The private grid also changes its column count on resize. Its combined
	# minimum is authoritative only after that deferred container pass.
	call_deferred("_resolve_combat_layout")
	_schedule_v076_dock_minimum_settle(true)


func _on_combat_surface_minimum_resolved(preferred_height: float) -> void:
	_combat_surface_preferred_height = maxf(410.0, preferred_height)
	_schedule_combat_layout_remeasure()


func _schedule_combat_layout_remeasure() -> void:
	if _combat_layout_remeasure_scheduled:
		return
	_combat_layout_remeasure_scheduled = true
	call_deferred("_remeasure_combat_layout_from_surface")


func _remeasure_combat_layout_from_surface() -> void:
	_combat_layout_remeasure_scheduled = false
	if is_inside_tree():
		_resolve_combat_layout()


func _resolve_combat_layout() -> void:
	if _planet_first_candidate_enabled():
		_combat_layout_mode = "FLOATING"
		_combat_overlay.custom_minimum_size = Vector2(0.0, 74.0 if _combat_collapsed else 410.0)
		if is_instance_valid(_combat_surface_host) and is_instance_valid(_combat_surface):
			_combat_surface_host.custom_minimum_size = Vector2.ZERO
			_combat_surface.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
			_combat_surface.custom_minimum_size = Vector2(0.0, maxf(410.0, _combat_surface_preferred_height))
			_combat_surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_combat_surface.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			if _combat_surface_host is ScrollContainer:
				(_combat_surface_host as ScrollContainer).queue_sort()
		_planet_first_layout.call("request_layout")
		return
	if (
		not is_instance_valid(_combat_overlay)
		or not is_instance_valid(_combat_stack_host)
	):
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var responsive_width := float(get_window().size.x)
	if responsive_width <= 0.0:
		responsive_width = viewport_size.x
	var sidebar_size := (
		_right_sidebar.get_global_rect().size
		if is_instance_valid(_right_sidebar)
		else ($RootMargin as ScrollContainer).get_global_rect().size
	)
	# Container negotiation may temporarily report the sidebar's content minimum
	# after a resize. The single-table budget remains the authority for how much
	# vertical space the combat detail and feed may consume together.
	var table_height_budget := float(
		_single_viewport_layout_snapshot.get("table_height", sidebar_size.y)
	)
	if table_height_budget > 0.0:
		sidebar_size.y = table_height_budget
	var layout := _combat_layout_plan(
		viewport_size,
		sidebar_size,
		_combat_collapsed,
		responsive_width
	)
	_combat_layout_mode = str(layout.get("layout_mode", "COMPACT"))
	var panel_size := layout.get("panel_size", Vector2()) as Vector2
	_combat_overlay.custom_minimum_size = panel_size
	_combat_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combat_overlay.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_combat_surface_host.custom_minimum_size = Vector2(0.0, 0.0)
	if _combat_surface_host is ScrollContainer:
		_combat_surface.set_anchors_and_offsets_preset(
			Control.PRESET_TOP_WIDE
		)
		_combat_surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var content_height := 410.0
		if _combat_surface_preferred_height >= 0.0:
			content_height = _combat_surface_preferred_height
		elif _combat_surface.has_method("preferred_content_height"):
			content_height = float(
				_combat_surface.call("preferred_content_height")
			)
		_combat_surface.custom_minimum_size = Vector2(
			0.0,
			content_height
		)
		# Fill a taller desktop host from its top edge; when content is taller,
		# retain its real minimum so the ScrollContainer exposes a usable range.
		_combat_surface.size_flags_vertical = (
			Control.SIZE_SHRINK_BEGIN
			if content_height
				> _combat_surface_host.size.y + GEOMETRY_INTERSECTION_EPSILON
			else Control.SIZE_EXPAND_FILL
		)
		(_combat_surface_host as ScrollContainer).queue_sort()
	else:
		_combat_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_combat_surface.custom_minimum_size = Vector2(0.0, 0.0)
	_combat_stack_host.queue_sort()
	_right_sidebar.queue_sort()
	($RootMargin/Shell/TableArea as HBoxContainer).queue_sort()
	($RootMargin/Shell as VBoxContainer).queue_sort()
	_schedule_combat_host_layout_settle()


func _schedule_combat_host_layout_settle() -> void:
	if _combat_host_layout_settle_scheduled:
		return
	_combat_host_layout_settle_scheduled = true
	call_deferred("_prepare_combat_host_layout_settle")


func _prepare_combat_host_layout_settle() -> void:
	if (
		is_instance_valid(_combat_surface)
		and is_instance_valid(_combat_surface_host)
	):
		_combat_surface.update_minimum_size()
		_combat_surface_host.update_minimum_size()
		if _combat_surface_host is ScrollContainer:
			(_combat_surface_host as ScrollContainer).queue_sort()
	call_deferred("_finish_combat_host_layout_settle")


func _finish_combat_host_layout_settle() -> void:
	_combat_host_layout_settle_scheduled = false
	if _combat_surface_host is ScrollContainer:
		(_combat_surface_host as ScrollContainer).queue_sort()
	_refit_root_viewport_height()


func _single_table_available_height() -> float:
	# The inherited profile already expresses its safe inset in logical
	# viewport coordinates. Never budget from the expanded ScrollContainer.
	var content := _layout_profile.get("content_rect", Rect2()) as Rect2
	return maxf(1.0, get_viewport_rect().size.y - 2.0 * content.position.y)


func _refit_root_viewport_height() -> void:
	if not is_inside_tree():
		return
	if _planet_first_candidate_enabled():
		_planet_first_layout.call("request_layout")
		return
	var started_usec := Time.get_ticks_usec() if _v076_ui_process_cpu_profile_enabled else 0
	var root_scroll := $RootMargin as ScrollContainer
	var content := _layout_profile.get("content_rect", Rect2()) as Rect2
	var top := content.position.y
	var available := _single_table_available_height()
	var nominal_width := content.size.x if content.size.x > 0.0 else root_scroll.size.x
	var minimum := root_scroll.get_combined_minimum_size()
	# After a resize, the old anchored size can outlive both child minimums.
	# Fit the current logical safe area without squeezing its intrinsic content.
	root_scroll.size = Vector2(maxf(nominal_width, minimum.x), maxf(available, minimum.y))
	# Keep the shell centered when its minimum is wider than the safe area.
	root_scroll.position.x = (get_viewport_rect().size.x - root_scroll.size.x) * 0.5
	root_scroll.position.y = top
	root_scroll.queue_sort()
	if is_instance_valid(_marker_panel) and _marker_panel.has_method("apply_safe_layout"):
		var roster_panel := get_node_or_null("RootMargin/Shell/TableArea/RosterPanel") as Control
		if is_instance_valid(roster_panel) and roster_panel.visible and roster_panel.size.y > 48.0:
			var mode := str(_layout_profile.get("mode", "REGULAR_DESKTOP"))
			var roster_bottom := roster_panel.get_global_rect().end.y
			_marker_panel.call("apply_safe_layout", get_viewport_rect().size, mode, maxf(12.0, roster_bottom - 38.0))
	if _v076_ui_process_cpu_profile_enabled:
		_record_v076_projection_section("frame_viewport_height_refit", Time.get_ticks_usec() - started_usec)


# Both table widths can wrap the latest purchase onto a second line.
# A short table keeps its existing feed floor and room for combat controls.
func _public_feed_height(viewport_size: Vector2, table_height: float) -> float:
	var compact := viewport_size.x < 1500.0 or viewport_size.y < 880.0
	var minimum_height := 88.0 if compact else 112.0
	return clampf(table_height - COMBAT_LAYOUT_MIN_HEIGHT - 5.0, minimum_height, 124.0)


func _combat_layout_plan(
	viewport_size: Vector2,
	safe_size: Vector2,
	collapsed: bool,
	responsive_width: float = -1.0
) -> Dictionary:
	var resolved_viewport := Vector2(
		maxf(1.0, viewport_size.x),
		maxf(1.0, viewport_size.y)
	)
	var resolved_responsive_width := (
		responsive_width if responsive_width > 0.0 else resolved_viewport.x
	)
	var layout_mode := "REGULAR"
	if resolved_responsive_width < COMBAT_LAYOUT_NARROW_MAX_WIDTH:
		layout_mode = "NARROW"
	elif resolved_responsive_width < COMBAT_LAYOUT_REGULAR_MIN_WIDTH:
		layout_mode = "COMPACT"
	var available_width := maxf(
		1.0,
		minf(
			resolved_viewport.x - COMBAT_LAYOUT_HORIZONTAL_GUTTER * 2.0,
			maxf(1.0, safe_size.x)
		)
	)
	var panel_width := minf(COMBAT_LAYOUT_MAX_WIDTH, available_width)
	var feed_reserve := _public_feed_height(resolved_viewport, safe_size.y)
	var panel_height := clampf(
		minf(
			resolved_viewport.y * 0.55,
			maxf(46.0, safe_size.y - feed_reserve - 5.0)
		),
		46.0,
		COMBAT_LAYOUT_MAX_HEIGHT
	)
	if collapsed:
		panel_height = 46.0
	return {
		"schema": "V075CombatLayoutPlanV2",
		"layout_mode": layout_mode,
		"responsive_physical_width": resolved_responsive_width,
		"panel_anchor": "single_table_right_sidebar",
		"panel_size": Vector2(panel_width, panel_height),
		"available_width": available_width,
		"panel_width": panel_width,
		"panel_height": panel_height,
		"acceptance_geometry_source": "runtime_control_rects_required",
	}


func _dock_target_rail_in_production_flow() -> void:
	if (
		not is_instance_valid(_virtual_target_rail_float)
		or not is_instance_valid(_virtual_target_rail)
		or not is_instance_valid(_combat_stack_host)
		or not is_instance_valid(_marker_panel)
	):
		return
	var safe_area := $PlaytestUtilityLayer/PlaytestSafeArea as Control
	if _virtual_target_rail_float.get_parent() != safe_area:
		_virtual_target_rail_float.reparent(safe_area)
	if (_marker_panel as Control).get_parent() != safe_area:
		(_marker_panel as Control).reparent(safe_area)
	# Keep both historical utilities as compact overlays. They no longer consume
	# vertical rows in the production table, and the fixed Current Action panel
	# remains the primary target/confirmation surface.
	var target_rect := _layout_profile.get(
		"target_rail_float_rect",
		Rect2(Vector2(12.0, 104.0), Vector2(320.0, 210.0))
	) as Rect2
	if get_viewport_rect().size.x < 540.0:
		# Reserve the left edge for the utility rail on the smallest phone-like
		# viewport; the direct-action panel occupies the right-hand lane.
		target_rect.position.x = COMBAT_LAYOUT_HORIZONTAL_GUTTER
		target_rect.size.x = minf(
			target_rect.size.x,
			maxf(120.0, get_viewport_rect().size.x - 316.0)
		)
	_virtual_target_rail_float.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_virtual_target_rail_float.position = target_rect.position
	_virtual_target_rail_float.custom_minimum_size = Vector2(target_rect.size.x, 0.0)
	_virtual_target_rail_float.size = Vector2(target_rect.size.x, 0.0)
	_virtual_target_rail_float.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_virtual_target_rail_float.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_virtual_target_rail_float.z_index = 30
	_virtual_target_rail.custom_minimum_size.x = target_rect.size.x
	# The inherited marker owner already clamps itself to the current viewport.
	# Reparenting preserves that safe placement; do not replace it with an
	# anchor-relative offset after a live resize.
	(_marker_panel as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	(_marker_panel as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	(_marker_panel as Control).z_index = 31


func _refresh_combat_geometry_snapshot() -> void:
	if not is_instance_valid(_combat_overlay):
		return
	var viewport_rect := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var root_scroll := $RootMargin as ScrollContainer
	var shell := $RootMargin/Shell as VBoxContainer
	var table_area := $RootMargin/Shell/TableArea as Control
	var track_panel := $RootMargin/Shell/TrackPanel as Control
	var dock_panel := $RootMargin/Shell/DockPanel as Control
	var asset_rail := (
		$RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader/AssetRail
		as Control
	)
	var planet_stage := (
		$RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport
		as Control
	)
	var panel_rect := _combat_overlay.get_global_rect()
	var safe_rect := root_scroll.get_global_rect()
	var shell_rect := shell.get_global_rect()
	var table_rect := table_area.get_global_rect()
	var track_rect := track_panel.get_global_rect()
	var dock_rect := dock_panel.get_global_rect()
	var asset_rect := asset_rail.get_global_rect()
	var planet_rect := planet_stage.get_global_rect()
	var surface_host_rect := (_combat_surface_host as Control).get_global_rect()
	var combat_surface_rect := _combat_surface.get_global_rect()
	var utility_rail_rect := _virtual_target_rail.get_global_rect()
	var utility_rail_visible := (
		_virtual_target_rail.visible
		and _virtual_target_rail.is_visible_in_tree()
	)
	var marker_rect := Rect2()
	var marker_visible := false
	var marker_offscreen_count := 0
	if is_instance_valid(_marker_panel):
		marker_rect = (_marker_panel as Control).get_global_rect()
		marker_visible = (
			(_marker_panel as Control).visible
			and (_marker_panel as Control).is_visible_in_tree()
		)
		if _marker_panel.has_method("debug_snapshot"):
			marker_offscreen_count = int(
				(_marker_panel.call("debug_snapshot") as Dictionary).get(
					"offscreen_count",
					1
				)
			)
	var planet_right_half := Rect2(
		planet_rect.position + Vector2(planet_rect.size.x * 0.5, 0.0),
		Vector2(planet_rect.size.x * 0.5, planet_rect.size.y)
	)
	var surface_audit := {}
	if _combat_surface.has_method("debug_geometry_audit"):
		surface_audit = _combat_surface.call("debug_geometry_audit") as Dictionary
	var child_overlap_count := int(
		surface_audit.get("unintended_overlap_count", 0)
	)
	var child_outside_count := int(
		surface_audit.get("outside_surface_count", 0)
	)
	var child_unreachable_count := int(
		surface_audit.get("unreachable_clipped_control_count", 0)
	)
	var planet_overlap_count := _rect_overlap_count(panel_rect, planet_rect)
	var track_overlap_count := _rect_overlap_count(panel_rect, track_rect)
	var dock_overlap_count := _rect_overlap_count(panel_rect, dock_rect)
	var asset_overlap_count := _rect_overlap_count(panel_rect, asset_rect)
	var utility_rail_overlap_count := 0
	if utility_rail_visible:
		for protected_rect in [
			panel_rect,
			track_rect,
			dock_rect,
			asset_rect,
		]:
			utility_rail_overlap_count += _rect_overlap_count(
				utility_rail_rect,
				protected_rect as Rect2
			)
	var marker_overlap_count := 0
	if marker_visible:
		for protected_rect in [
			panel_rect,
			track_rect,
			dock_rect,
			asset_rect,
		]:
			marker_overlap_count += _rect_overlap_count(
				marker_rect,
				protected_rect as Rect2
			)
		if utility_rail_visible:
			marker_overlap_count += _rect_overlap_count(
				marker_rect,
				utility_rail_rect
			)
	var protected_rects := [table_rect, planet_rect, dock_rect, asset_rect]
	if utility_rail_visible:
		protected_rects.append(utility_rail_rect)
	if marker_visible:
		protected_rects.append(marker_rect)
	var protected_nonempty_count := 0
	var protected_content_containment_count := 0
	var protected_scroll_reachable_count := 0
	for protected_rect in protected_rects:
		var resolved_rect := protected_rect as Rect2
		if (
			resolved_rect.size.x > GEOMETRY_INTERSECTION_EPSILON
			and resolved_rect.size.y > GEOMETRY_INTERSECTION_EPSILON
		):
			protected_nonempty_count += 1
		if _rect_encloses_with_epsilon(shell_rect, resolved_rect):
			protected_content_containment_count += 1
		if _rect_reachable_by_root_scroll(
			resolved_rect,
			safe_rect,
			root_scroll
		):
			protected_scroll_reachable_count += 1
	var horizontal_bar := root_scroll.get_h_scroll_bar()
	var vertical_bar := root_scroll.get_v_scroll_bar()
	var horizontal_scroll_range := maxf(
		0.0,
		horizontal_bar.max_value - horizontal_bar.page
	)
	var vertical_scroll_range := maxf(
		0.0,
		vertical_bar.max_value - vertical_bar.page
	)
	var surface_vertical_scroll_range := 0.0
	if _combat_surface_host is ScrollContainer:
		var surface_vertical_bar := (
			(_combat_surface_host as ScrollContainer).get_v_scroll_bar()
		)
		surface_vertical_scroll_range = maxf(
			0.0,
			surface_vertical_bar.max_value - surface_vertical_bar.page
		)
	var panel_overflow_count := int(not viewport_rect.encloses(panel_rect))
	var safe_overflow_count := int(not safe_rect.encloses(panel_rect))
	_combat_layout_snapshot = {
		"schema": "V075CombatLayoutGeometryV3",
		"geometry_source": "instantiated_production_controls",
		"layout_mode": _combat_layout_mode,
		"responsive_physical_width": float(get_window().size.x),
		"panel_anchor": "single_table_right_sidebar",
		"viewport_rect": viewport_rect,
		"safe_area_rect": safe_rect,
		"shell_content_rect": shell_rect,
		"panel_rect": panel_rect,
		"table_rect": table_rect,
		"track_rect": track_rect,
		"dock_rect": dock_rect,
		"asset_reserve_lane_rect": asset_rect,
		"planet_stage_rect": planet_rect,
		"combat_surface_host_rect": surface_host_rect,
		"combat_surface_content_rect": combat_surface_rect,
		"combat_surface_preferred_content_height": float(
			surface_audit.get("preferred_content_height", 0.0)
		),
		"combat_surface_rows_combined_minimum_height": float(
			surface_audit.get("rows_combined_minimum_height", 0.0)
		),
		"combat_surface_host_vertical_scroll_range": (
			surface_vertical_scroll_range
		),
		"combat_surface_content_origin_green": (
			absf(combat_surface_rect.position.x - surface_host_rect.position.x)
				<= GEOMETRY_INTERSECTION_EPSILON
			and absf(combat_surface_rect.position.y - surface_host_rect.position.y)
				<= GEOMETRY_INTERSECTION_EPSILON
		),
		"utility_target_rail_rect": utility_rail_rect,
		"utility_marker_rect": marker_rect,
		"panel_width": panel_rect.size.x,
		"panel_height": panel_rect.size.y,
		"panel_available_width": safe_rect.size.x,
		"panel_viewport_overflow_count": panel_overflow_count,
		"panel_safe_area_overflow_count": safe_overflow_count,
		"panel_width_green": (
			panel_rect.size.x > 0.0
			and panel_rect.size.x <= safe_rect.size.x + GEOMETRY_INTERSECTION_EPSILON
		),
		"primary_planet_occlusion_count": planet_overlap_count,
		"planet_right_half_occlusion_count": _rect_overlap_count(
			panel_rect,
			planet_right_half
		),
		"track_panel_overlap_count": track_overlap_count,
		"dock_panel_overlap_count": dock_overlap_count,
		"asset_reserve_lane_overlap_count": asset_overlap_count,
		"utility_target_rail_visible": utility_rail_visible,
		"utility_target_rail_parent_is_flow": (
			_virtual_target_rail_float.get_parent()
				== $PlaytestUtilityLayer/PlaytestSafeArea
		),
		"utility_target_rail_flow_index_green": true,
		"utility_target_rail_overlap_count": utility_rail_overlap_count,
		"utility_marker_visible": marker_visible,
		"utility_marker_parent_is_flow": (
			is_instance_valid(_marker_panel)
			and (_marker_panel as Control).get_parent()
				== $PlaytestUtilityLayer/PlaytestSafeArea
		),
		"utility_marker_flow_index_green": is_instance_valid(_marker_panel),
		"utility_marker_offscreen_count": marker_offscreen_count,
		"utility_marker_overlap_count": marker_overlap_count,
		"protected_surface_nonempty_count": protected_nonempty_count,
		"protected_surface_content_containment_count": (
			protected_content_containment_count
		),
		"protected_surface_scroll_reachable_count": (
			protected_scroll_reachable_count
		),
		"protected_surface_expected_count": protected_rects.size(),
		"root_horizontal_scroll_range": horizontal_scroll_range,
		"root_vertical_scroll_range": vertical_scroll_range,
		"ui_child_collision_count": child_overlap_count,
		"ui_child_outside_surface_count": child_outside_count,
		"ui_child_unreachable_clipped_control_count": (
			child_unreachable_count
		),
		"private_grid_columns": int(
			surface_audit.get("private_grid_columns", 0)
		),
		"two_column_information_contract": (
			child_overlap_count == 0 and child_unreachable_count == 0
		),
		"track_and_asset_surfaces_untouched": (
			track_overlap_count == 0
			and dock_overlap_count == 0
			and asset_overlap_count == 0
		),
		"root_scroll_accessible": (
			root_scroll.horizontal_scroll_mode
				!= ScrollContainer.SCROLL_MODE_DISABLED
			and root_scroll.vertical_scroll_mode
				!= ScrollContainer.SCROLL_MODE_DISABLED
			and root_scroll.follow_focus
		),
		"root_scroll_disabled": (
			root_scroll.horizontal_scroll_mode
				== ScrollContainer.SCROLL_MODE_DISABLED
			and root_scroll.vertical_scroll_mode
				== ScrollContainer.SCROLL_MODE_DISABLED
			and horizontal_scroll_range <= GEOMETRY_INTERSECTION_EPSILON
			and vertical_scroll_range <= GEOMETRY_INTERSECTION_EPSILON
		),
		"single_viewport_layout": _single_viewport_layout_snapshot.duplicate(true),
	}


func v075_responsive_geometry_audit() -> Dictionary:
	_refresh_combat_geometry_snapshot()
	return _combat_layout_snapshot.duplicate(true)


func _rect_overlap_count(left: Rect2, right: Rect2) -> int:
	var intersection := left.intersection(right)
	return int(
		intersection.size.x > GEOMETRY_INTERSECTION_EPSILON
		and intersection.size.y > GEOMETRY_INTERSECTION_EPSILON
	)


func _rect_encloses_with_epsilon(outer: Rect2, inner: Rect2) -> bool:
	return (
		inner.position.x >= outer.position.x - GEOMETRY_INTERSECTION_EPSILON
		and inner.position.y >= outer.position.y - GEOMETRY_INTERSECTION_EPSILON
		and inner.end.x <= outer.end.x + GEOMETRY_INTERSECTION_EPSILON
		and inner.end.y <= outer.end.y + GEOMETRY_INTERSECTION_EPSILON
	)


func _rect_reachable_by_root_scroll(
	target_rect: Rect2,
	safe_rect: Rect2,
	root_scroll: ScrollContainer
) -> bool:
	if (
		target_rect.size.x <= GEOMETRY_INTERSECTION_EPSILON
		or target_rect.size.y <= GEOMETRY_INTERSECTION_EPSILON
	):
		return false
	var horizontal_bar := root_scroll.get_h_scroll_bar()
	var vertical_bar := root_scroll.get_v_scroll_bar()
	var horizontal_before := float(root_scroll.scroll_horizontal)
	var vertical_before := float(root_scroll.scroll_vertical)
	var horizontal_after := maxf(
		0.0,
		horizontal_bar.max_value - horizontal_bar.page - horizontal_before
	)
	var vertical_after := maxf(
		0.0,
		vertical_bar.max_value - vertical_bar.page - vertical_before
	)
	var horizontal_reachable := true
	if target_rect.end.x <= safe_rect.position.x:
		horizontal_reachable = (
			horizontal_before + GEOMETRY_INTERSECTION_EPSILON
				>= safe_rect.position.x - target_rect.end.x
		)
	elif target_rect.position.x >= safe_rect.end.x:
		horizontal_reachable = (
			horizontal_after + GEOMETRY_INTERSECTION_EPSILON
				>= target_rect.position.x - safe_rect.end.x
		)
	var vertical_reachable := true
	if target_rect.end.y <= safe_rect.position.y:
		vertical_reachable = (
			vertical_before + GEOMETRY_INTERSECTION_EPSILON
				>= safe_rect.position.y - target_rect.end.y
		)
	elif target_rect.position.y >= safe_rect.end.y:
		vertical_reachable = (
			vertical_after + GEOMETRY_INTERSECTION_EPSILON
				>= target_rect.position.y - safe_rect.end.y
		)
	return horizontal_reachable and vertical_reachable


func _configure_planet_shell() -> void:
	if _planet_board.has_method("set_board_state"):
		_planet_board.call("set_board_state", {
			"title": "动态星球",
			"hint": "MAP %s" % str(
				_v075_snapshot.get("map_fingerprint", "")
			).left(12),
			"left_rail": {"hidden": true},
			"right_rail": {"hidden": true},
			"flow_compass": {"hidden": true},
		})


func _apply_responsive_layout() -> void:
	super._apply_responsive_layout()
	_dock_target_rail_in_production_flow()
	_apply_single_viewport_layout()
	_set_v075_chrome()
	call_deferred("_resolve_combat_layout")


func _single_table_min_planet_height(viewport_size: Vector2) -> float:
	if viewport_size.y > 0.0 and viewport_size.y < 756.0:
		return 156.0
	return SINGLE_TABLE_MIN_PLANET_HEIGHT


func _apply_single_viewport_layout() -> void:
	if _planet_first_candidate_enabled():
		_update_hand_dock_minimum_height()
		var candidate_view := get_viewport_rect().size
		var supply_width := 196.0 if candidate_view.x >= 1500.0 and candidate_view.y >= 880.0 else 176.0
		# Size the duplicate commodity lane from the actual right column; the
		# independent commodity tab remains the compact access to all five slots.
		_apply_commodity_preview_geometry(Vector2(candidate_view.x - 24.0 - supply_width - 8.0, candidate_view.y))
		_planet_first_layout.call("request_layout")
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var root_scroll := $RootMargin as ScrollContainer
	var shell := $RootMargin/Shell as VBoxContainer
	var header := $RootMargin/Shell/Header as Control
	var track_panel := $RootMargin/Shell/TrackPanel as Control
	var table_area := $RootMargin/Shell/TableArea as HBoxContainer
	var roster_panel := $RootMargin/Shell/TableArea/RosterPanel as Control
	var target_panel := $RootMargin/Shell/TargetPanel as Control
	var dock_panel := $RootMargin/Shell/DockPanel as Control
	var weather_strip := (
		_planet_board.get_node_or_null("PlanetRows/WeatherForecastStrip")
		as Control
	)
	var left_space_rail := (
		_planet_board.get_node_or_null(
			"PlanetRows/PlanetStageViewport/PlanetLeftSpaceRail"
		)
		as Control
	)
	var right_space_rail := (
		_planet_board.get_node_or_null(
			"PlanetRows/PlanetStageViewport/PlanetRightSpaceRail"
		)
		as Control
	)
	var map_host := (
		_planet_board.get_node_or_null(
			"PlanetRows/PlanetStageViewport/MapHost"
		)
		as Control
	)
	var planet_stage := (
		$RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport
		as Control
	)
	var compact := viewport_size.x < 1500.0 or viewport_size.y < 880.0
	var wide := viewport_size.x >= 1840.0 and viewport_size.y >= 1000.0
	var short_720 := viewport_size.y > 0.0 and viewport_size.y < 756.0
	var header_height := (74.0 if short_720 else 82.0) if compact else 88.0
	var track_height := (136.0 if short_720 else 144.0) if compact else (154.0 if wide else 148.0)
	var target_height := 34.0 if compact else 38.0
	header_height = maxf(header_height, header.get_minimum_size().y)
	track_height = maxf(track_height, track_panel.get_minimum_size().y)
	target_height = maxf(target_height, target_panel.get_minimum_size().y)
	# Resolve commodity preview visibility before measuring dock height so tall
	# 1080p viewports budget table_height from the true dock minimum (0px overflow).
	_apply_commodity_preview_geometry(viewport_size)
	# Resolve the dock from the actual hand/commodity content contract.  The
	# previous fixed 220px shell clipped five production CardUI faces as soon
	# as the independent commodity preview and current-action row were present.
	_update_hand_dock_minimum_height()
	var dock_height := maxf(dock_panel.custom_minimum_size.y, dock_panel.get_minimum_size().y)
	if dock_height <= 1.0:
		dock_height = 220.0 if compact else (226.0 if wide else 220.0)
	var narrow := viewport_size.x < COMBAT_LAYOUT_NARROW_MAX_WIDTH
	var shell_separation := 3.0
	var available_height := _single_table_available_height()
	var fixed_height := (
		header_height + track_height + target_height + dock_height
		+ shell_separation * 4.0
	)
	var min_planet_h := _single_table_min_planet_height(viewport_size)
	var table_height := maxf(
		min_planet_h,
		available_height - fixed_height
	)
	root_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_scroll.follow_focus = false
	root_scroll.clip_contents = true
	root_scroll.scroll_horizontal = 0
	root_scroll.scroll_vertical = 0
	shell.custom_minimum_size = Vector2(0.0, available_height)
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", int(shell_separation))
	header.custom_minimum_size.y = header_height
	track_panel.custom_minimum_size.y = track_height
	table_area.custom_minimum_size.y = table_height
	table_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The inherited Shell can retain a wider desktop minimum from the hand and
	# map surfaces. Constrain the actual table row to the current viewport on
	# compact/narrow screens and center it inside that shell; otherwise the
	# right-side direct-action panel inherits an offscreen HBox position.
	var compact_table := viewport_size.x < COMBAT_LAYOUT_REGULAR_MIN_WIDTH
	if compact_table:
		table_area.custom_minimum_size.x = maxf(1.0, viewport_size.x)
		table_area.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		table_area.custom_minimum_size.x = 0.0
		table_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_panel.custom_minimum_size.y = target_height
	dock_panel.custom_minimum_size.y = dock_height
	if not _v075_snapshot.is_empty():
		_refresh_roster()
	# The inherited roster/weather rails carry desktop-width minimums that force
	# the right-side direct-action panel outside a genuinely narrow viewport.
	# Narrow play uses the single-table contract: keep the planet map and direct
	# action surface, while collapsing secondary roster/weather rails.
	roster_panel.visible = not narrow
	roster_panel.custom_minimum_size.x = (
		0.0 if narrow else (154.0 if compact else 190.0)
	)
	# PlanetBoard already owns the collapsed weather-strip layout. A hand
	# refresh must not resurrect that extra row after set_layout_mode hid it.
	if weather_strip != null and narrow:
		weather_strip.visible = false
	if left_space_rail != null:
		left_space_rail.visible = false
	if right_space_rail != null:
		right_space_rail.visible = false
	if map_host != null and narrow:
		map_host.custom_minimum_size.x = 0.0
	_planet_board.custom_minimum_size = Vector2(0.0, table_height)
	_planet_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	planet_stage.custom_minimum_size.y = maxf(
		min_planet_h - 48.0,
		table_height - 48.0
	)
	_right_sidebar.custom_minimum_size.x = (
		SINGLE_TABLE_COMPACT_SIDEBAR_WIDTH
		if compact
		else SINGLE_TABLE_REGULAR_SIDEBAR_WIDTH
	)
	_right_sidebar.size_flags_horizontal = Control.SIZE_SHRINK_END
	_right_sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_sidebar.clip_contents = true
	_public_action_feed_panel.custom_minimum_size.y = _public_feed_height(viewport_size, table_height)
	%DeckLabel.visible = false
	%DiscardLabel.visible = false
	%SpecialLabel.visible = false
	%CommodityLabel.visible = false
	%HistoryLabel.visible = false
	var previous_table_height := float(_single_viewport_layout_snapshot.get("table_height", -1.0))
	_single_viewport_layout_snapshot = {
		"schema": "V076HumanPlayableSingleTableLayoutV1",
		"viewport_size": viewport_size,
		"main_table_single_viewport": true,
		"main_table_vertical_split_count": 0,
		"main_table_drag_splitter_count": 0,
		"main_table_root_vertical_scroll_count": 0,
		"header_height": header_height,
		"track_height": track_height,
		"table_height": table_height,
		"target_height": target_height,
		"dock_height": dock_height,
		"sidebar_width": _right_sidebar.custom_minimum_size.x,
	}
	# The combat scroll viewport shares this budget with the public feed.
	if not is_equal_approx(previous_table_height, table_height):
		_schedule_combat_layout_remeasure()
	planet_stage.update_minimum_size()
	_planet_board.update_minimum_size()
	table_area.queue_sort()
	shell.queue_sort()
	# Refit the ScrollContainer child after propagated minimums settle; its
	# previous expanded size must not survive a commodity-tab height change.
	call_deferred("_refit_root_viewport_height")
	# HandScroll receives its final width only after the Shell/TableArea sort.
	# Refit the five card faces on the next frame so an early projection cannot
	# leave them permanently at the fallback width.
	call_deferred("_fit_hand_cards_to_single_row")


func _apply_commodity_preview_geometry(viewport_size: Vector2) -> void:
	if not is_instance_valid(_commodity_hand_preview_panel):
		return
	# At desktop/table widths the independent commodity projection gets a
	# horizontal lane beside the general hand.  On genuinely narrow screens the
	# existing fixed category tabs remain the compact access path; hiding only
	# this duplicate preview avoids pushing the hand or queue off-screen.
	var show_preview := _show_goods_preview(viewport_size)
	_commodity_hand_preview_panel.visible = show_preview
	_commodity_hand_preview_panel.mouse_filter = (
		Control.MOUSE_FILTER_PASS if show_preview else Control.MOUSE_FILTER_IGNORE
	)
	if not show_preview:
		_commodity_hand_preview_panel.custom_minimum_size = Vector2.ZERO
		return
	var preview_width := clampf(viewport_size.x * 0.28, 300.0, 460.0)
	_commodity_hand_preview_panel.custom_minimum_size = Vector2(preview_width, 0.0)
	_commodity_hand_preview_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_commodity_hand_preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fit_preview_card_row()
	# HandScroll receives its final width only after the Shell/TableArea sort.
	# Refit the five card faces on the next frame so an early projection cannot
	# leave them permanently at the 68px fallback width.
	call_deferred("_fit_hand_cards_to_single_row")


func _refresh_targets() -> void:
	# Combat cards have typed runtime targets, not V0.7.4 facility bindings.
	# Keep the inherited map rail for facilities and hide it while a combat card
	# is waiting for its explicit owner-private mode/mission choice.
	var combat_domain := _v075_card_domain(_selected_card_definition_id)
	var target_panel := $RootMargin/Shell/TargetPanel as Control
	if combat_domain in ["monster", "military"] or _current_action_mode in ["commodity_info", "commodity_install", "commodity_merge", "normal_merge"]:
		if target_panel != null:
			target_panel.visible = false
		_update_current_action_panel()
		return
	if target_panel != null:
		target_panel.visible = true
	super._refresh_targets()
	_update_current_action_panel()


func _on_card_hover_summary(payload: Dictionary, surface: String) -> void:
	super._on_card_hover_summary(payload, surface)
	if surface == "hand_dock" and not _action_submission_pending and not get_viewport().gui_is_dragging():
		_preview_hand_card_legal_regions_on_globe(payload)
		return
	if surface != "unified_track" or _action_submission_pending:
		return
	if _current_action_mode not in ["idle", "purchase"]:
		return
	if not _pending_confirm_binding.is_empty() or not _selected_card_id.is_empty():
		return
	if not _selected_commodity_item.is_empty() or _manual_drag_active or not _manual_drag_card_id.is_empty():
		return
	if get_viewport().gui_is_dragging() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	if is_instance_valid(_region_popup) and _region_popup.is_visible_in_tree():
		return
	var source_id := str(payload.get("instance_id", ""))
	var item := _current_track_item(source_id)
	if source_id.is_empty() or item.is_empty():
		return
	# Membership comes only from the current viewer-private canonical segment.
	# This is a read preview; no hand selection, target binding or intent changes.
	var actual_card: Control
	for child in _track_rail.get_children():
		if child is Control and child.has_method("payload"):
			var actual_payload := child.call("payload") as Dictionary
			if str(actual_payload.get("instance_id", "")) == source_id:
				actual_card = child as Control
				break
	if not is_instance_valid(actual_card):
		return
	var exit_callable := _on_track_purchase_hover_exited.bind(source_id)
	if not actual_card.mouse_exited.is_connected(exit_callable):
		actual_card.mouse_exited.connect(exit_callable)
	_track_purchase_hover_source_id = source_id
	_selected_track_item = item
	_current_action_mode = "purchase"
	_current_action_source_surface = "track_hover_preview"
	_update_current_action_panel()


func _on_track_purchase_hover_exited(source_id: String) -> void:
	if _track_purchase_hover_source_id != source_id:
		return
	_track_purchase_hover_source_id = ""
	if _current_action_mode != "purchase" or _current_action_source_surface != "track_hover_preview":
		return
	if _action_submission_pending or not _pending_confirm_binding.is_empty() or not _selected_card_id.is_empty():
		return
	_selected_track_item = {}
	_current_action_mode = "idle"
	_current_action_source_surface = ""
	_update_current_action_panel()


func _on_track_card_activated(payload: Dictionary) -> void:
	if _v076_screen_steps_blocks_input() or _v076_facility_publication_busy():
		return
	if _action_submission_pending or payload.is_empty():
		return
	var item := _current_track_item(str(payload.get("instance_id", "")))
	if item.is_empty():
		return
	_clear_v076_facility_target_context()
	_track_purchase_hover_source_id = ""
	_track_card_activation_count += 1
	var was_targeting := (
		not _selected_card_id.is_empty()
		and _current_action_mode in ["card_play", "military"]
	)
	if not _selected_card_id.is_empty():
		_clear_selected_card()
	_pending_confirm_binding = {}
	_pending_target_event = {}
	_selected_region_id = ""
	_selected_commodity_item = {}
	_region_popup.visible = false
	_monster_mode_popup_card_id = ""
	if was_targeting and _selected_card_id.is_empty():
		_restore_public_arrangement_after_target_selection()
	_refresh_planet_presentation()
	_selected_track_item = item
	_current_action_mode = "purchase"
	_current_action_source_surface = "unified_track"
	_current_action_started_msec = Time.get_ticks_msec()
	_last_public_ui_surface = "unified_track"
	_emit_playtest_event("track_offer_seen", _card_summary(
		item,
		"unified_track"
	))
	_update_current_action_panel()
	# Acquisition is one click; targeted hand-card play still uses fixed Confirm.
	# Resolve only the current own-segment item, never trust stale card payload facts.
	if (
		str(_selected_track_item.get("card_kind", "")) == "commodity_card"
		and _track_acquisition_rejection_reason(_selected_track_item).is_empty()
	):
		_action_submission_pending = true
		_current_action_confirm_button.disabled = true
		super._on_track_card_activated(_selected_track_item)
	elif str(_selected_track_item.get("card_kind", "")) == "normal_card":
		# In the live player table, always show actual paid amount & explicit Confirm Buy button before spending cash.
		if _is_player_table_active():
			_pending_track_event = {"staged_source_id": str(_selected_track_item.get("instance_id", ""))}
			_update_current_action_panel()
		else:
			_confirm_current_action()


func _handle_region_selection(
	region_id: String,
	source_surface: String
) -> void:
	if _v076_screen_steps_blocks_input() or _action_submission_pending:
		return
	if _selected_card_id.is_empty():
		super._handle_region_selection(region_id, source_surface)
		return
	_last_public_ui_surface = source_surface
	var legal := _legal_option_for_selected(region_id)
	var facility_region_target := (
		_current_action_mode == "card_play"
		and _v075_card_domain(_selected_card_definition_id) == "facility"
	)
	if legal.is_empty():
		var phase := str(_v075_snapshot.get("phase", _snapshot.get("phase", "")))
		var message: String
		if phase != "submission":
			message = tr("这次未选中目标。请在出牌阶段选择地区。")
		elif bool(_v075_snapshot.get("submission_locked", false)):
			message = tr("本轮行动已锁定，无法选择目标。")
		else:
			var region_name := _feed_region_text(region_id)
			if region_name.is_empty():
				region_name = _public_map_region_name(region_id)
			if region_name.is_empty():
				message = tr("这张牌不能放在这里。请选择高亮地区。")
			else:
				message = tr("这张牌不能放在%s。请选择高亮地区。") % region_name
		if facility_region_target:
			_reject_v076_facility_target_choice(source_surface, message)
			return
		_selected_region_id = region_id
		_refresh_planet_presentation()
		if source_surface == "planet_map":
			_map_illegal_target_reject_count += 1
		_update_current_action_panel()
		_current_action_reason.text = message
		_current_action_reason.visible = true
		_show_toast(message, false)
		return
	_selected_region_id = region_id
	_refresh_planet_presentation()
	_queue_option_binding(legal, source_surface)


func _reject_v076_facility_target_choice(
	source_surface: String,
	message: String
) -> void:
	_clear_v076_facility_target_context()
	_pending_confirm_binding = {}
	_pending_target_event = {}
	_selected_region_id = ""
	_current_action_source_surface = source_surface
	_refresh_planet_presentation()
	if source_surface == "planet_map":
		_map_illegal_target_reject_count += 1
	_update_current_action_panel()
	_current_action_reason.text = message
	_current_action_reason.visible = true
	_show_toast(message, false)


func _queue_option_binding(
	option: Dictionary,
	source_surface: String
) -> void:
	if _v076_screen_steps_blocks_input():
		return
	# The inherited V0.7.4 helper submits a facility card immediately.  V0.7.5
	# production cards use the fixed action tray instead: resolve the current
	# target once, retain the canonical binding, and let the existing Confirm
	# button create the exact-once card.queue intent.  This also keeps the
	# remove -> requeue path on the same UI contract as the first submission.
	if option.is_empty() or _selected_card_id.is_empty():
		_current_action_reason.text = "请先选择一个合法目标"
		_current_action_reason.visible = true
		_update_current_action_panel()
		return
	var facility_region_target := (
		_current_action_mode == "card_play"
		and _v075_card_domain(_selected_card_definition_id) == "facility"
	)
	if not is_instance_valid(_v075_flow):
		_show_toast("v075_runtime_composition_not_ready", false)
		return
	var resolved := _v075_flow.call(
		"resolve_map_target",
		_selected_card_id,
		str(option.get("target_region_id", "")),
		str(option.get("facility_type", "")),
		str(option.get("industry_id", "")),
		str(option.get("facility_action_mode", ""))
	) as Dictionary
	if not bool(resolved.get("accepted", false)):
		var reason_code := str(resolved.get("reason_code", "target_not_legal"))
		if reason_code == "projection_publication_pending" and facility_region_target:
			_hold_v076_facility_target(option, {}, source_surface)
			_pending_confirm_binding = {}
			_pending_target_event = {}
			_current_action_source_surface = source_surface
			_show_toast("已记录目标，正在同步已结算行动", false)
			_update_current_action_panel()
			return
		if facility_region_target:
			_reject_v076_facility_target_choice(
				source_surface,
				PlayerActionFeedback.text_for_reason(
					reason_code,
					false,
					"card.queue"
				)
			)
			return
		_show_toast(reason_code, false)
		return
	_queue_target_binding(
		(resolved.get("binding", {}) as Dictionary).duplicate(true),
		source_surface
	)


func _on_virtual_target_binding_requested(binding: Dictionary) -> void:
	# A search field submits on Enter even if the last pointer click hid its focus ring.
	var source := get_viewport().gui_get_focus_owner()
	var from_keyboard := source != null and _virtual_target_rail.is_ancestor_of(source) and (source is LineEdit or source.has_focus(true))
	_keyboard_target_focus = {}
	super._on_virtual_target_binding_requested(binding)
	if from_keyboard and not binding.is_empty() and _current_action_source_surface == "target_rail" and _pending_confirm_binding == binding:
		_keyboard_target_focus = {
			"source": source.get_instance_id(), "binding": binding.duplicate(true),
			"match": _v075_snapshot.get("match_id"), "batch": _v075_snapshot.get("batch_number"),
		}
		_update_keyboard_target_focus.call_deferred()


func _update_keyboard_target_focus() -> void:
	if _keyboard_target_focus.is_empty():
		return
	var source := get_viewport().gui_get_focus_owner()
	var original: Dictionary = _keyboard_target_focus["binding"]
	if source == null or source.get_instance_id() != int(_keyboard_target_focus["source"]) \
			or not _table_keyboard_shortcuts_allowed() or not _virtual_target_rail.is_visible_in_tree() or _virtual_target_rail.call("is_collapsed") \
			or _v075_snapshot.get("match_id") != _keyboard_target_focus["match"] or _v075_snapshot.get("batch_number") != _keyboard_target_focus["batch"] \
			or _v075_snapshot.get("phase") != "submission" or _current_action_mode != "card_play" or _current_action_source_surface != "target_rail" \
			or _selected_card_id != str(original.get("card_instance_id", "")) or _action_submission_pending:
		_keyboard_target_focus = {}
		return
	if original != _pending_confirm_binding and (_v075_card_domain(_selected_card_definition_id) != "facility" or not _same_v076_facility_target_commitment(original, _pending_confirm_binding)):
		_keyboard_target_focus = {}
		return
	if _v075_card_domain(_selected_card_definition_id) == "facility" and (_v076_screen_steps_blocks_input() or _v076_facility_publication_busy()):
		return
	if not _current_action_confirm_button.is_visible_in_tree() or _current_action_confirm_button.disabled:
		# The publication fence can clear one frame before the button refreshes.
		return
	# Keep the target-selection press and its release on the original control.
	if Input.is_action_pressed("ui_accept"):
		return
	_keyboard_target_focus = {}
	_virtual_target_rail.call("set_collapsed", true)
	_current_action_confirm_button.grab_focus()


func _queue_target_binding(
	binding: Dictionary,
	source_surface: String
) -> void:
	if _v076_screen_steps_blocks_input():
		if source_surface == "target_rail" and not binding.is_empty():
			_current_action_reason.text = tr("正在同步已结算行动，请稍候再操作。")
			_current_action_reason.visible = true
		return
	if binding.is_empty():
		_current_action_reason.text = "目标授权已失效，请重新选择"
		_current_action_reason.visible = true
		_update_current_action_panel()
		return
	_clear_v076_facility_target_context()
	_pending_confirm_binding = binding.duplicate(true)
	_current_action_mode = "card_play"
	_current_action_source_surface = source_surface
	_current_action_started_msec = Time.get_ticks_msec()
	_pending_target_event = {
		"card_definition_id": _selected_card_definition_id,
		"color_id": _selected_card_color,
		"region_id": str(binding.get("target_region_id", "")),
		"facility_type": str(binding.get("facility_type", "")),
		"facility_action_mode": str(binding.get("facility_action_mode", "")),
		"asset_cost": int(binding.get("asset_cost", 0)),
		"source_surface": source_surface,
	}
	if source_surface == "planet_map":
		_map_target_binding_count += 1
	elif source_surface == "target_rail" and _v075_card_domain(_selected_card_definition_id) == "facility":
		var region := str(binding.get("target_region_id", ""))
		if not region.is_empty() and region != _selected_region_id:
			_selected_region_id = region
			_refresh_planet_presentation()
	_region_popup.visible = false
	_action_status.text = BOUND_TARGET_READY_TEXT
	_emit_playtest_event("target_bound", {
		"region_id": str(binding.get("target_region_id", "")),
		"source_surface": source_surface,
	})
	_update_current_action_panel()


func _on_hand_face_activated(payload: Dictionary, card: V075InteractiveCardFace) -> void:
	_activate_hand_card(payload, card.activating_from_keyboard)


func _on_hand_card_activated(payload: Dictionary) -> void:
	_activate_hand_card(payload, false)


func _activate_hand_card(payload: Dictionary, focus_deployment: bool) -> void:
	if _commercial_menu_is_visible() or _v076_screen_steps_blocks_input():
		return
	if not _v076_buffered_action_context_by_intent.is_empty():
		return
	ReadableCardDetail.close_for(self)
	_hand_card_activation_count += 1
	var incoming_id := str(payload.get("instance_id", ""))
	var definition_id := str(payload.get("definition_id", ""))
	var domain := _v075_card_domain(definition_id)
	# Mouse-down may become a drag: keep an ordinary/facility target until Cancel;
	# monster and military cards retain their own toggles.
	if (
		domain not in ["monster", "military"]
		and not incoming_id.is_empty()
		and incoming_id == _selected_card_id
		and _current_action_mode == "card_play"
	):
		return
	_clear_v076_facility_target_context()
	_selected_track_item = {}
	_selected_commodity_item = {}
	_pending_confirm_binding = {}
	_action_submission_pending = false
	if domain == "military":
		_select_military_hand_card(payload)
		return
	if domain != "monster":
		_region_popup.visible = false
		_monster_mode_popup_card_id = ""
		# Keep the mouse-down node alive through drag resolution; update only its
		# selection, not inherited target or presentation projections.
		_select_hand_card_without_rebuild(payload)
		_current_action_mode = (
			"idle" if _selected_card_id.is_empty() else "card_play"
		)
		_current_action_source_surface = "hand_dock"
		_current_action_started_msec = Time.get_ticks_msec()
		_update_current_action_panel()
		return
	if incoming_id.is_empty():
		return
	if incoming_id == _selected_card_id:
		_region_popup.visible = false
		_monster_mode_popup_card_id = ""
		_clear_selected_card()
		return
	_selected_card_id = incoming_id
	_selected_card_definition_id = definition_id
	_selected_card_color = str(payload.get("primary_color", ""))
	_selected_card_type = str(payload.get("card_type", ""))
	_selected_card_transition_source_rect = _hand_card_global_rect(incoming_id)
	_interaction_counts["card_selected"] += 1
	_last_public_ui_surface = "hand_dock"
	var summary := _card_summary(payload, "hand_dock")
	_emit_playtest_event("card_selected", summary)
	_emit_playtest_event("target_selection_started", summary)
	_action_status.text = "已选怪兽牌 · 请选择预绑定模式"
	_current_action_mode = "card_play"
	_current_action_source_surface = "hand_dock"
	_current_action_started_msec = Time.get_ticks_msec()
	_set_hand_selection_visual(_selected_card_id)
	_refresh_targets()
	_render_monster_card_mode_popup(payload, focus_deployment)
	_update_current_action_panel()
	_update_acceptance_state()


func _select_military_hand_card(payload: Dictionary) -> void:
	var incoming_id := str(payload.get("instance_id", ""))
	if incoming_id.is_empty():
		return
	if incoming_id == _selected_card_id:
		_cancel_current_action()
		return
	_selected_card_id = incoming_id
	_selected_card_definition_id = str(payload.get("definition_id", ""))
	_selected_card_color = str(payload.get("primary_color", ""))
	_selected_card_type = str(payload.get("card_type", ""))
	_selected_card_transition_source_rect = _hand_card_global_rect(incoming_id)
	_interaction_counts["card_selected"] += 1
	_last_public_ui_surface = "hand_dock"
	_current_action_mode = "military"
	_current_action_source_surface = "hand_dock"
	_current_action_started_msec = Time.get_ticks_msec()
	var summary := _card_summary(payload, "hand_dock")
	_emit_playtest_event("card_selected", summary)
	_emit_playtest_event("target_selection_started", summary)
	_set_hand_selection_visual(_selected_card_id)
	_refresh_targets()
	_render_military_card_action_popup(payload)
	_update_current_action_panel()
	_update_acceptance_state()


func _select_hand_card_without_rebuild(payload: Dictionary) -> void:
	var incoming_id := str(payload.get("instance_id", ""))
	if incoming_id.is_empty():
		return
	if incoming_id == _selected_card_id:
		# A second mouse-down can be the beginning of a drag from an already
		# selected card.  Keep the source Control alive; explicit Cancel remains
		# the unambiguous deselection path.
		return
	_selected_card_id = incoming_id
	_selected_card_definition_id = str(payload.get("definition_id", ""))
	_selected_card_color = str(payload.get("primary_color", ""))
	_selected_card_type = str(payload.get("card_type", ""))
	_selected_card_transition_source_rect = _hand_card_global_rect(incoming_id)
	_interaction_counts["card_selected"] += 1
	_last_public_ui_surface = "hand_dock"
	var summary := _card_summary(payload, "hand_dock")
	_emit_playtest_event("card_selected", summary)
	_emit_playtest_event("target_selection_started", summary)
	_action_status.text = tr("已选 %s · 请选择地区目标") % tr(_card_type_label(_selected_card_definition_id))
	_set_hand_selection_visual(_selected_card_id)
	# Region-target cards give the map primary pointer ownership.  The public
	# arrangement remains the same presentation owner, but its expanded rail
	# must collapse before the player can discover/click a legal district.
	_collapse_public_arrangement_for_target_selection()
	_refresh_targets()
	_refresh_planet_presentation()
	_update_acceptance_state()


func _collapse_public_arrangement_for_target_selection() -> void:
	ReadableCardDetail.close_for(self)
	if not is_instance_valid(_central_public_action_arrangement):
		return
	if _central_public_action_arrangement.has_method(
		"collapse_for_target_selection"
	):
		_central_public_action_arrangement.call(
			"collapse_for_target_selection"
		)


func _restore_public_arrangement_after_target_selection() -> void:
	if not is_instance_valid(_central_public_action_arrangement):
		return
	if _central_public_action_arrangement.has_method(
		"restore_after_target_selection"
	):
		_central_public_action_arrangement.call(
			"restore_after_target_selection"
		)


func _set_hand_selection_visual(card_id: String) -> void:
	for child in _hand_rail.get_children():
		if not child.has_method("payload") or not child.has_method("set_selected"):
			continue
		var card_payload := child.call("payload") as Dictionary
		child.call(
			"set_selected",
			not card_id.is_empty()
			and str(card_payload.get("instance_id", "")) == card_id
		)
	if not card_id.is_empty():
		_play_authorized_hand_selection_presentation(card_id)


func _play_authorized_hand_selection_presentation(card_id: String) -> void:
	# CARD_SELECT has no Authority Receipt.  Revalidate the existing lawful
	# current-player hand Projection, then issue a presentation-only authorized
	# input envelope.  The local sequence is not an authority sequence.
	_refresh_card_interaction_snapshot()
	var card_projection := _hand_card_by_id(card_id)
	var card_control := _hand_card_control_by_id(card_id)
	if card_projection.is_empty() or card_control == null:
		_reject_card_table_presentation(
			"CARD_SELECT",
			"card_selection_own_hand_revalidation_failed"
		)
		return
	if (
		not card_control.has_method("play_authorized_selection_presentation")
		or not card_control.has_method("card_face")
	):
		_reject_card_table_presentation(
			"CARD_SELECT",
			"card_selection_surface_capability_missing"
		)
		return
	var lawful_projection := {
		"schema": "V076OwnHandSelectionProjectionV1",
		"viewer_player_id": _viewer_player_id,
		"match_id": str(_v075_snapshot.get(
			"match_id",
			_combat_session_key
		)),
		"public_batch_id": str((
			_v075_snapshot.get(
				"v076_public_action_arrangement",
				{}
			) as Dictionary
		).get("batch_id", "")),
		"ruleset_id": str(_v075_snapshot.get("ruleset_id", V075_RULESET_ID)),
		"phase": str(_v075_snapshot.get("phase", "")),
		"card_instance_id": str(card_projection.get("instance_id", "")),
		"card_definition_id": str(card_projection.get("definition_id", "")),
		"authority_zone": str(card_projection.get(
			"authority_zone",
			"general_hand"
		)),
	}
	var projection_fingerprint := PresentationReceiptIdentity.canonical_sha256(
		lawful_projection
	)
	_card_table_presentation_input_sequence += 1
	var receipt_id := _card_table_bridge_receipt_id(
		"CARD_SELECT",
		"%s:%d:%s" % [
			_viewer_player_id,
			_card_table_presentation_input_sequence,
			projection_fingerprint,
		]
	)
	var face := card_control.call("card_face") as Control
	var source_rect := (
		face.get_global_rect()
		if is_instance_valid(face)
		else card_control.get_global_rect()
	)
	var envelope := {
		"schema": "V076AuthorizedPresentationInputEnvelopeV1",
		"schema_version": 1,
		"accepted": true,
		"receipt_id": receipt_id,
		"cue_id": "CARD_SELECT",
		"receipt_kind": "card_selection_receipt",
		"authorized_input_kind": "own_hand_card_selection",
		"authorization_class": CARD_TABLE_AUTHORIZED_INPUT_CONSUMER,
		"own_hand_projection_sha256": projection_fingerprint,
		"presentation_input_sequence": (
			_card_table_presentation_input_sequence
		),
	}
	var result := enqueue_card_table_presentation(
		envelope,
		{
			"current_player_authorized": true,
			"public_label": "当前玩家合法手牌选择",
			"source_anchor": {
				"global_position": source_rect.get_center(),
				"global_rect": source_rect,
			},
			"target_anchor": {
				"global_position": source_rect.get_center(),
				"global_rect": source_rect,
			},
		},
		CARD_TABLE_AUTHORIZED_INPUT_CONSUMER
	)
	if not bool(result.get("accepted", false)):
		return
	var started := bool(card_control.call(
		"play_authorized_selection_presentation",
		receipt_id,
		bool(_presentation_settings_snapshot.get("reduced_motion", false))
	))
	if not started:
		_abort_card_table_presentation(
			receipt_id,
			"card_selection_surface_rejected"
		)
		return
	var start_rect := (
		face.get_global_rect()
		if is_instance_valid(face)
		else card_control.get_global_rect()
	)
	if not begin_card_table_presentation_surface(
		receipt_id,
		{
			"schema": "V076CardSelectionPresentationStartV1",
			"receipt_id": receipt_id,
			"source_rect": source_rect,
			"target_rect": start_rect,
			"own_hand_projection_sha256": projection_fingerprint,
			"presentation_only": true,
			"gameplay_mutation_count": 0,
			"rng_draw_delta": 0,
			"authority_sequence_delta": 0,
		},
		CARD_TABLE_AUTHORIZED_INPUT_CONSUMER
	):
		_abort_card_table_presentation(
			receipt_id,
			"card_selection_surface_start_rejected"
		)


func _on_hand_card_selection_presentation_finished(
	receipt_id: String,
	evidence: Dictionary
) -> void:
	finish_card_table_presentation(
		receipt_id,
		evidence,
		CARD_TABLE_AUTHORIZED_INPUT_CONSUMER
	)


func _hand_card_control_by_id(card_id: String) -> Control:
	for child_variant in _hand_rail.get_children():
		var child := child_variant as Control
		if child == null or not child.has_method("payload"):
			continue
		var payload := child.call("payload") as Dictionary
		if str(payload.get("instance_id", "")) == card_id:
			return child
	return null


# Mouse-down already selects this drag source. The central arrangement routes
# its drop through the existing legal-action path without a second toggle.
func _on_hand_card_dragged(payload: Dictionary) -> void:
	if _commercial_menu_is_visible():
		get_viewport().gui_cancel_drag()
		return
	if _v076_screen_steps_blocks_input():
		return
	ReadableCardDetail.close_for(self)
	if _is_player_table_active() and is_instance_valid(_planet_board) and _planet_board.has_method("begin_card_drag"):
		_start_planet_direct_card_drag(payload)
		return
	if _planet_first_candidate_enabled():
		_planet_first_layout.call("show_hand_drop_target")
	# The semantic card wrapper emits this after the real CardFace hit control
	# crosses the drag dead-zone.  Open the same bounded target used by the
	# manual InputEvent bridge; no gameplay state is changed here.
	if is_instance_valid(_central_public_action_arrangement) and _central_public_action_arrangement.has_method(
		"begin_drag_drop_mode"
	):
		_central_public_action_arrangement.call("begin_drag_drop_mode")


func _render_military_card_action_popup(payload: Dictionary) -> void:
	_region_popup.visible = true
	_clear_children(_region_popup_choices)
	_sync_military_target_popup(payload)


func _is_military_target_popup_open() -> bool:
	if not _region_popup.visible or _region_popup_choices.get_child_count() != MILITARY_TARGET_TASKS.size():
		return false
	for index in range(MILITARY_TARGET_TASKS.size()):
		if _region_popup_choices.get_child(index).get_meta("military_target_task", "") != MILITARY_TARGET_TASKS[index]:
			return false
	return true


func _close_military_target_popup() -> void:
	_region_popup.hide()
	for row in _region_popup_choices.get_children():
		if row is HBoxContainer:
			var menu := row.get_child(0) as OptionButton
			if menu != null:
				menu.get_popup().hide()
	_clear_children(_region_popup_choices)


func _sync_military_target_popup(payload: Dictionary) -> void:
	_region_popup_title.text = tr("军队直接行动 · 选择目标", &"military_order")
	var options := _military_options_for_card(str(payload.get("instance_id", "")))
	var body := (
		"[indent][b]%s[/b] · %s\n"
		+ tr("仅执行一次攻击，按物理 ETA 到达，结算后撤离。", &"military_order") + "\n"
		+ tr("当前合法目标 %d 个", &"military_order") + "[/indent]"
	) % [
		tr(_card_type_label(str(payload.get("definition_id", ""))), &"public_action_feed"),
		tr(_combat_color_label(str(payload.get("primary_color", "")))),
		options.size(),
	]
	if _region_popup_body.text != body:
		_region_popup_body.text = body
	for index in range(MILITARY_TARGET_TASKS.size()):
		var task_kind: String = MILITARY_TARGET_TASKS[index]
		var task_options: Array[Dictionary] = []
		for option in options:
			if str(option.get("task_kind", "")) == task_kind:
				task_options.append(option)
		var previous := _region_popup_choices.get_child(index) as Control if index < _region_popup_choices.get_child_count() else null
		_sync_military_target_row(index, task_kind, task_options, previous)


func _sync_military_target_row(index: int, task_kind: String, options: Array[Dictionary], previous: Control) -> void:
	var old_menu := previous.get_child(0) as OptionButton if previous is HBoxContainer else null
	var choose_text := tr("选择地区", &"military_order") if task_kind == "assault_region" else tr("选择怪兽", &"military_order")
	var empty_text := tr("攻击地区 · 当前无合法目标", &"military_order") if task_kind == "assault_region" else tr("攻击怪兽 · 当前无合法目标", &"military_order")
	if previous is Label and options.is_empty():
		(previous as Label).text = empty_text
		return
	if old_menu != null and _military_target_menu_matches(old_menu, options):
		(previous.get_child(1) as Button).text = choose_text
		return

	var row: Control
	var focus_target: Control
	var focused := get_viewport().gui_get_focus_owner()
	if options.is_empty():
		var unavailable := Label.new()
		unavailable.text = empty_text
		unavailable.add_theme_color_override("font_color", Color("#68788d"))
		row = unavailable
	else:
		var choice_row := HBoxContainer.new()
		choice_row.custom_minimum_size = Vector2(0.0, 42.0)
		choice_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice_row.add_theme_constant_override("separation", 7)
		var target_menu := OptionButton.new()
		target_menu.custom_minimum_size = Vector2(0.0, 42.0)
		target_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		target_menu.fit_to_longest_item = false
		var selected := old_menu.get_selected_metadata() as Dictionary if old_menu != null and old_menu.selected >= 0 else {}
		var selected_index := 0
		for option in options:
			var item_index := target_menu.item_count
			target_menu.add_item(_military_option_target_label(option))
			target_menu.set_item_metadata(item_index, option)
			if not selected.is_empty() and _same_military_option_identity(selected, option):
				selected_index = item_index
		target_menu.select(selected_index)
		var choose_button := Button.new()
		choose_button.custom_minimum_size = Vector2(118.0, 42.0)
		choose_button.text = choose_text
		choose_button.pressed.connect(_activate_military_target_choice.bind(target_menu))
		choice_row.add_child(target_menu)
		choice_row.add_child(choose_button)
		row = choice_row
		if old_menu != null and focused == old_menu:
			focus_target = target_menu
		elif old_menu != null and focused == previous.get_child(1):
			focus_target = choose_button
	row.set_meta("military_target_task", task_kind)
	if previous != null:
		if old_menu != null:
			old_menu.get_popup().hide()
		_region_popup_choices.remove_child(previous)
		previous.queue_free()
	_region_popup_choices.add_child(row)
	_region_popup_choices.move_child(row, index)
	if focus_target != null:
		focus_target.grab_focus()


func _military_target_menu_matches(menu: OptionButton, options: Array[Dictionary]) -> bool:
	if menu.item_count != options.size():
		return false
	for index in range(options.size()):
		if not _same_military_option_identity(menu.get_item_metadata(index) as Dictionary, options[index]):
			return false
		if menu.get_item_text(index) != _military_option_target_label(options[index]):
			return false
	return true


func _activate_military_target_choice(target_menu: OptionButton) -> void:
	if _v076_screen_steps_blocks_input():
		return
	if not _region_popup.visible or not is_instance_valid(target_menu) or not target_menu.is_visible_in_tree():
		return
	var selected := target_menu.get_selected_metadata() as Dictionary
	if not selected.is_empty():
		_queue_military_target(selected)


func _military_options_for_card(card_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for option_variant in _combat_projection.get("military_task_options", []) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		if (
			str(option.get("card_instance_id", "")) == card_id
			and str(option.get("owner_player_id", "")) == _viewer_player_id
			and str(option.get("task_kind", "")) in [
				"assault_region",
				"assault_monster",
			]
			and bool(option.get("enabled", true))
		):
			result.append(option.duplicate(true))
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("option_id", "")) < str(right.get("option_id", ""))
	)
	return result


func _military_option_target_label(option: Dictionary) -> String:
	if str(option.get("task_kind", "")) == "assault_region":
		var region := _military_target_name(option)
		var cost := int(option.get("primary_asset_cost", option.get("asset_cost", 0)))
		var preview := _military_region_attack_preview(option)
		if not preview.is_empty():
			return tr("%s｜成本%d｜%s", &"military_order") % [region, cost, preview]
		return tr("地区 · %s · 成本 %d", &"military_order") % [region, cost]
	return tr("怪兽 · %s · 成本 %d", &"military_order") % [
		_military_target_name(option),
		int(option.get("primary_asset_cost", option.get("asset_cost", 0))),
	]


func _military_region_attack_preview(option: Dictionary) -> String:
	if option.get("task_kind") != "assault_region" or option.get("action_domain") != "military" \
			or option.get("enabled") != true or option.get("owner_player_id") != _viewer_player_id \
			or _combat_projection.get("viewer_player_id") != _viewer_player_id:
		return ""
	var region_id := str(option.get("target_region_id", ""))
	var packet: Variant = option.get("military_target_envelope")
	if not (packet is Dictionary) or region_id.is_empty():
		return ""
	var envelope := packet as Dictionary
	if envelope.get("contract_id") != "v075.military.target_envelope.v1" or envelope.get("task_kind") != "assault_region" \
			or envelope.get("target_region_id") != region_id or not _positive_int_field(envelope, "region_damage_budget"):
		return ""
	var public_fingerprint: Variant = envelope.get("public_information_fingerprint")
	var facilities: Variant = envelope.get("locked_enemy_facility_ids")
	if not (public_fingerprint is String) or public_fingerprint.is_empty() or not (facilities is Array) or facilities.is_empty():
		return ""
	var seen := {}
	for facility_id: Variant in facilities:
		if not (facility_id is String) or facility_id.strip_edges().is_empty() or seen.has(facility_id):
			return ""
		seen[facility_id] = true
	return tr("敌方设施%d座｜总伤害预算%d", &"military_order") % [seen.size(), envelope.region_damage_budget]


func _military_target_name(option: Dictionary) -> String:
	if str(option.get("task_kind", "")) == "assault_region":
		return _military_region_name(str(option.get("target_region_id", "")))
	var source := _combat_public_source(str(option.get("target_monster_source_instance_id", "")))
	var envelope := option.get("military_target_envelope", {}) as Dictionary
	var target_name := tr("公开怪兽", &"military_order")
	var seat_name := ""
	var target_generation := int(option.get("target_source_generation", 0))
	if target_generation > 0 and int(source.get("source_generation", 0)) == target_generation:
		var public_name := str(source.get("display_name", "")).strip_edges()
		if not public_name.is_empty():
			target_name = public_name
		var public_owner := str(source.get("owner_player_id", ""))
		if public_owner == str(envelope.get("target_monster_owner_player_id", "")):
			seat_name = _track_player_cue(public_owner, "").strip_edges()
	var parts := PackedStringArray([target_name])
	var region_id := str(envelope.get("public_target_region_id", ""))
	if not region_id.is_empty():
		parts.append(_military_region_name(region_id))
	if not seat_name.is_empty():
		parts.append(seat_name)
	return " · ".join(parts)


func _military_region_name(region_id: String) -> String:
	var projection := _snapshot.get("map_player_projection", {}) as Dictionary
	var popups := projection.get("region_popup_by_id", {}) as Dictionary
	var popup: Variant = popups.get(region_id)
	if popup is Dictionary and popup.get("region_id") == region_id and popup.get("display_name") is String:
		return V074VirtualizedTargetRail.region_name(popup.display_name)
	return V074VirtualizedTargetRail.region_name("")


func _queue_military_target(option: Dictionary) -> void:
	if _v076_screen_steps_blocks_input():
		return
	var canonical := _current_military_option(option)
	if canonical.is_empty() or str(canonical.get("card_instance_id", "")) != _selected_card_id:
		_show_toast(tr("军队目标已过期，请重新选择手牌", &"military_order"), false)
		return
	_pending_confirm_binding = canonical.duplicate(true)
	_current_action_mode = "military"
	_current_action_source_surface = "military_target_popup"
	_current_action_started_msec = Time.get_ticks_msec()
	_region_popup.visible = false
	_action_status.text = tr("军队目标已选 · 请在固定行动区确认或取消", &"military_order")
	_emit_playtest_event("target_bound", {
		"interaction_mode": str(canonical.get("task_kind", "")),
		"region_id": str(canonical.get("target_region_id", "")),
		"source_surface": "military_target_popup",
	})
	_update_current_action_panel()


func _clear_selected_card() -> void:
	if not _v076_buffered_action_context_by_intent.is_empty():
		return # Buffered local action still owns its selection/target/cost display.
	_clear_v076_facility_target_context()
	super._clear_selected_card()
	_selected_card_transition_source_rect = Rect2()
	_pending_confirm_binding = {}
	_action_submission_pending = false
	if _current_action_mode in ["card_play", "military"]:
		_current_action_mode = "idle"
		_current_action_source_surface = ""
	_update_current_action_panel()



func _on_facility_confirm_gui_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_action(&"ui_accept"):
		return
	if _current_action_mode != "card_play" or _v075_card_domain(_selected_card_definition_id) != "facility":
		return
	if _current_action_confirm_button.disabled or not _current_action_confirm_button.has_focus():
		return
	# A simulation tick can disable Confirm between key down and key up.
	# The focused button accepts the player's fresh press while the target is legal.
	_current_action_confirm_button.accept_event()
	if event.pressed and not event.echo:
		_current_action_confirm_button.pressed.emit()


func _confirm_current_action() -> void:
	if _v076_screen_steps_blocks_input():
		return
	MonsterConfirmEdge.observe(self, "pressed")
	if _action_submission_pending:
		return
	match _current_action_mode:
		"purchase":
			var current_item := _current_track_item(str(
				_selected_track_item.get("instance_id", "")
			))
			var rejection_reason := _track_acquisition_rejection_reason(
				current_item
			)
			if not rejection_reason.is_empty():
				if not current_item.is_empty():
					_selected_track_item = current_item
				_current_action_reason.text = _purchase_rejection_text(
					rejection_reason
				)
				_current_action_reason.visible = true
				_update_current_action_panel()
				return
			_selected_track_item = current_item
			_current_action_started_msec = Time.get_ticks_msec()
			_action_submission_pending = true
			_current_action_confirm_button.disabled = true
			var source_instance_id := str(_selected_track_item.get(
				"instance_id",
				""
			))
			var external_target_global_rect := Rect2()
			if (
				str(_selected_track_item.get("card_kind", ""))
					== "commodity_card"
				and is_instance_valid(_commodity_hand_preview_panel)
			):
				external_target_global_rect = (
					_commodity_hand_preview_panel.get_global_rect()
				)
			_pending_deck_acquisition_contexts[source_instance_id] = {
				"source_global_rect": _track_card_global_rect(source_instance_id),
				"external_target_global_rect": external_target_global_rect,
				"card_projection": _selected_track_item.duplicate(true),
			}
			_pending_track_event = _card_summary(_selected_track_item, "unified_track")
			_emit_intent("track.acquire", {
				"source_instance_id": source_instance_id,
			})
		"card_play":
			if _v075_card_domain(_selected_card_definition_id) == "facility" and (not _v076_facility_target_context.is_empty() or _v076_facility_publication_busy()):
				_update_current_action_panel()
				return
			var asset_affordability := _card_submission_asset_affordability(_selected_card_id)
			if not bool(asset_affordability.get("accepted", true)):
				MonsterConfirmEdge.observe(self, "affordability_rejected", asset_affordability)
				_current_action_reason.text = _submission_asset_rejection_text(
					str(asset_affordability.get("reason_code", "")), _selected_card_id
				)
				_current_action_reason.visible = true
				_update_current_action_panel()
				return
			if _selected_card_id.is_empty() or _pending_confirm_binding.is_empty():
				MonsterConfirmEdge.observe(self, "selection_empty", asset_affordability)
				_current_action_reason.text = "请先选择一个合法目标"
				_current_action_reason.visible = true
				return
			var current_binding := _current_card_queue_binding(
				_pending_confirm_binding
			)
			if current_binding.is_empty():
				MonsterConfirmEdge.observe(self, "binding_expired", asset_affordability)
				_current_action_reason.text = "卡牌或目标授权已过期，请重新选择"
				_current_action_reason.visible = true
				_update_current_action_panel()
				return
			MonsterConfirmEdge.observe(self, "binding_ready", asset_affordability)
			_pending_confirm_binding = current_binding
			_current_action_started_msec = Time.get_ticks_msec()
			_action_submission_pending = true
			_current_action_confirm_button.disabled = true
			_register_selected_card_transition_source()
			_emit_intent("card.queue", {
				"card_instance_id": str(_pending_confirm_binding.get(
					"card_instance_id",
					_selected_card_id
				)),
				"target_slot_id": str(_pending_confirm_binding.get(
					"target_slot_id",
					""
				)),
				"target_binding": _pending_confirm_binding.duplicate(true),
			})
		"commodity_install":
			var current := _current_commodity_install_option(_pending_confirm_binding)
			if current.is_empty():
				_show_toast("商品或设施条件已变化，请重新选择", false)
				_pending_confirm_binding = {}
				_update_current_action_panel()
				return
			_pending_confirm_binding = current
			_current_action_started_msec = Time.get_ticks_msec()
			_action_submission_pending = true
			_current_action_confirm_button.disabled = true
			_emit_intent("commodity.queue", {
				"card_instance_id": str(current.get("card_instance_id", "")),
				"target_slot_id": str(current.get("target_slot_id", "")),
				"commodity_mode": str(current.get("commodity_mode", "")),
			})
		"commodity_merge":
			if _merge_input_blocked(_v076_facility_publication_busy()) or not _commodity_merge_phase_reason().is_empty():
				_update_current_action_panel()
				return
			var pair := _current_commodity_merge_pair(_pending_confirm_binding)
			if pair.is_empty():
				_show_toast("合成组合已变化，请重新选择", false)
				_pending_confirm_binding = {}
				_update_current_action_panel()
				return
			_current_action_started_msec = Time.get_ticks_msec()
			_action_submission_pending = true
			_current_action_confirm_button.disabled = true
			_emit_intent("merge.commodity", pair)
		"normal_merge":
			if _commercial_menu_is_visible() or not _normal_merge_available() or _merge_input_blocked(_v076_facility_publication_busy()):
				_revalidate_current_action()
				return
			if _pending_confirm_binding not in _normal_merge_pairs():
				_revalidate_current_action()
				return
			_current_action_started_msec = Time.get_ticks_msec()
			_action_submission_pending = true
			_current_action_confirm_button.disabled = true
			_emit_intent("merge.normal", _pending_confirm_binding.duplicate(true))
		"military":
			if _selected_card_id.is_empty() or _pending_confirm_binding.is_empty():
				_current_action_reason.text = tr("请先选择一个合法军队目标", &"military_order")
				_current_action_reason.visible = true
				return
			var current_option := _current_military_option(
				_pending_confirm_binding
			)
			if (
				current_option.is_empty()
				or str(current_option.get("card_instance_id", "")) != _selected_card_id
			):
				_current_action_reason.text = tr("军队目标授权已过期，请重新选择", &"military_order")
				_current_action_reason.visible = true
				_update_current_action_panel()
				return
			_pending_confirm_binding = current_option
			_current_action_started_msec = Time.get_ticks_msec()
			_current_action_confirm_button.disabled = true
			_on_military_mission_selected(current_option)


func _on_current_action_cancel_pressed() -> void:
	var source_id := ""
	var from_bound_facility: bool = (
		_current_action_source_surface == "target_rail"
		and _pending_confirm_binding.get("card_instance_id") == _selected_card_id
		and _v075_card_domain(_selected_card_definition_id) == "facility"
	)
	if _current_action_cancel_button.has_focus(true) and _current_action_mode == "card_play" \
			and (_current_action_source_surface == "hand_dock" or from_bound_facility) \
			and _v075_card_domain(_selected_card_definition_id) not in ["military", "monster"] \
			and not _action_submission_pending and _v076_buffered_action_context_by_intent.is_empty():
		source_id = _selected_card_id
	_cancel_current_action()
	if source_id.is_empty() or _current_action_mode != "idle":
		return
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and owner != _current_action_cancel_button:
		return
	var card := _hand_card_control_by_id(source_id)
	if card != null and card.is_visible_in_tree() and card.focus_mode == Control.FOCUS_ALL:
		card.grab_focus()


func _cancel_current_action() -> void:
	if not _v076_buffered_action_context_by_intent.is_empty():
		# Only buffered, not-yet-accepted input is locally cancellable.
		var intent_ids := _v076_buffered_action_context_by_intent.keys()
		_emit_intent("ui.pending_input.cancel", {"intent_id": str(intent_ids[0])})
		return
	if _action_submission_pending:
		return
	_clear_v076_facility_target_context()
	var cancelled_surface := _current_action_source_surface
	_selected_track_item = {}
	_selected_commodity_item = {}
	_pending_confirm_binding = {}
	_pending_target_event = {}
	_current_action_mode = "idle"
	_current_action_source_surface = ""
	_action_submission_pending = false
	_region_popup.visible = false
	_monster_mode_popup_card_id = ""
	_monster_mode_popup_payload = {}
	if not _selected_card_id.is_empty():
		_clear_selected_card()
	_restore_public_arrangement_after_target_selection()
	_refresh_targets()
	_emit_playtest_event("target_cancelled", {
		"source_surface": cancelled_surface,
	})
	_action_status.text = "已取消当前行动"
	_update_current_action_panel()


func _on_region_popup_closed_for_action() -> void:
	if _planet_board.is_fullscreen_open():
		_planet_board.fullscreen_map_view.grab_focus()
	_monster_mode_popup_card_id = ""
	_monster_mode_popup_payload = {}
	if _current_action_mode != "idle" and not _action_submission_pending:
		_cancel_current_action()


func _update_current_action_panel() -> void:
	if not is_instance_valid(_current_action_panel):
		return
	_current_action_details.tooltip_text = ""
	_current_action_details_scroll.tooltip_text = _current_action_details_scroll_help
	_sync_batch_lock_cta_and_stepper()
	_current_action_confirm_button.visible = (_current_action_mode != "purchase") or _is_player_table_active()
	_current_action_cancel_button.disabled = _v076_buffered_action_context_by_intent.is_empty() and (
		_current_action_mode == "idle" or _action_submission_pending
	)
	var planet_hint := ""
	var detail_card_id := ""
	var detail_region := ""
	var panel_mode := _current_action_mode
	if _v075_snapshot.get("phase") == "settled":
		var settlement := _v075_snapshot.get("final_settlement", {}) as Dictionary
		var settlement_id := str(settlement.get("settlement_id", ""))
		if settlement_id == _last_settlement_id and (
			_questionnaire as V073PlaytestQuestionnaire
		).completed_for_settlement(settlement_id):
			panel_mode = "settled"
	match panel_mode:
		"settled":
			_current_action_title.text = "本局已结束"
			_current_action_details.text = "本局已结束。打开右上角菜单可开始下一局。"
			_current_action_details_scroll.tooltip_text = _current_action_details.text
			_current_action_reason.text = ""
			_current_action_reason.hide()
			_current_action_confirm_button.text = tr("确认", &"supply_preference")
			_current_action_confirm_button.disabled = true
			_current_action_cancel_button.disabled = true
		"purchase":
			var item := _selected_track_item
			var rejection_reason := _track_acquisition_rejection_reason(item)
			var claimable := rejection_reason.is_empty()
			var kind := str(item.get("card_kind", "normal_card"))
			var quote := _own_track_cash_quote(item)
			var purchase_cost_text := tr("免费取得", &"supply_action")
			if kind != "commodity_card":
				purchase_cost_text = (
					_own_track_purchase_cost_text(quote)
					if not quote.is_empty()
					else tr("购买价格待确认", &"supply_action")
				)
			_current_action_title.text = _visible_supply_title(item)
			var destination := tr("放入商品库存", &"supply_action") if kind == "commodity_card" else tr("放入弃牌堆，洗牌后可抽到。", &"supply_action")
			var paid_price := int(quote.get("cash_price", 0)) if not quote.is_empty() else 0
			var cur_credits := int(quote.get("credits_remaining", 0)) if not quote.is_empty() else 0
			if _is_player_table_active() and kind != "commodity_card" and not quote.is_empty():
				var after_credits := cur_credits - paid_price
				if claimable:
					purchase_cost_text = tr("实付金额：¥%d（当前 ¥%d → 购后 ¥%d）", &"supply_action") % [paid_price, cur_credits, after_credits]
				else:
					purchase_cost_text = tr("实付金额：¥%d｜当前 ¥%d｜还差 ¥%d", &"supply_action") % [paid_price, cur_credits, maxi(0, paid_price - cur_credits)]
			_current_action_details.text = purchase_cost_text + "\n" + destination
			var rejection_text := _purchase_rejection_text(rejection_reason)
			if rejection_reason == "fixed_purchase_credit_unavailable" and not quote.is_empty():
				rejection_text = _own_track_purchase_cost_text(quote)
			var ready_purchase_hint := (
				tr("确认前请核对实付金额；可点击右侧确认购买，或取消。", &"supply_action")
				if (_is_player_table_active() and kind != "commodity_card")
				else tr("单击牌面取得", &"supply_action")
			)
			_current_action_reason.text = (
				tr("正在取得", &"supply_action") if _action_submission_pending else ready_purchase_hint
				if claimable
				else tr(rejection_text)
			)
			_current_action_reason.visible = true
			_current_action_confirm_button.text = (
				tr("取得", &"supply_action")
				if kind == "commodity_card"
				else (
					tr("确认购买 ¥%d", &"supply_action") % paid_price
					if (_is_player_table_active() and not quote.is_empty())
					else tr("购买", &"supply_action")
				)
			)
			_current_action_confirm_button.disabled = (
				not claimable or _action_submission_pending
			)
		"card_play":
			var card := _selected_hand_card()
			var color_id := str(card.get("primary_color", _selected_card_color))
			var cost := int(card.get("primary_asset_cost", 0))
			var domain := _v075_card_domain(_selected_card_definition_id)
			var facility_sync_pending := domain == "facility" and (not _v076_facility_target_context.is_empty() or _v076_facility_publication_busy())
			var title := _card_type_label(_selected_card_definition_id)
			_current_action_title.text = tr("打出卡牌 · %s") % tr(title)
			var target_label := "请选择高亮目标"
			if not _pending_confirm_binding.is_empty():
				if domain == "facility":
					target_label = _facility_public_target_name(str(_pending_confirm_binding.get("target_region_id", "")))
				else:
					target_label = _binding_target_label(_pending_confirm_binding)
			var cost_copy := tr("免费") if cost == 0 else tr("{color}资产 {amount}").format({
				"color": tr(_combat_color_label(color_id)), "amount": cost,
			})
			var action_copy := tr("怪兽模式") if domain == "monster" else tr("公共批次行动")
			if domain == "facility" and FACILITY_ACTION_VERBS.has(_pending_confirm_binding.get("facility_action_mode")):
				action_copy = _facility_mode_text(str(_pending_confirm_binding["facility_action_mode"]))
			elif domain == "monster":
				var chosen_mode := str(_pending_confirm_binding.get("monster_card_mode", ""))
				if MONSTER_CARD_MODE_LABELS.has(chosen_mode):
					action_copy = tr(MONSTER_CARD_MODE_LABELS[chosen_mode])
			_current_action_details.text = tr("成本：{cost}｜任务：{action}\n目标：{target}").format({
				"cost": cost_copy, "action": action_copy, "target": tr(target_label),
			})
			var starter_effect := _opening_starter_build_effect(card)
			if not starter_effect.is_empty():
				_current_action_details.text = tr("免费建造 · %s\n目标：%s", &"opening_trade") % [starter_effect, tr(target_label)]
				var trade := _v075_snapshot.get("standard_trade_public", {}) as Dictionary
				var tip := tr("在同色设施装入商品。", &"opening_trade")
				if trade.get("available", false):
					tip += " " + tr("相邻工厂与市场装入同款商品后可以交易。", &"opening_trade")
				_current_action_details_scroll.tooltip_text = _current_action_details.text + "\n" + tip
			if str(card.get("card_type", "")) == "warehouse" and _commodity_candidate_enabled() \
					and ((_v075_snapshot.get("commodity_economy", {}) as Dictionary).get("warehouse_buffers") is Array):
				_current_action_details.text += "\n" + tr("试行仓库：缓冲余货，实际售出才计GDP")
				_current_action_details.tooltip_text = tr("试行仓库只缓冲己方同色同区的实际未售存货；进出库受真实吞吐和容量约束。建造仍按普通批次结算，搬运不计GDP。") + "\n" + _commodity_warehouse_status_text(color_id)
			var legal_count := _selected_card_legal_option_count()
			var asset_affordability := _card_submission_asset_affordability(_selected_card_id)
			var assets_affordable := bool(asset_affordability.get("accepted", true))
			if domain == "facility" and card.get("card_type") in ["factory", "market"] and card.get("definition_id") == _selected_card_definition_id:
				var bound_region := _current_facility_hint_region()
				planet_hint = _facility_planet_hint(title, legal_count, assets_affordable, facility_sync_pending, bound_region)
				if not bound_region.is_empty() and _v075_card_definition(_selected_card_definition_id).get("origin_class") == "starter_bootstrap":
					detail_card_id = _selected_card_id
					detail_region = bound_region
			_current_action_reason.text = (
				BOUND_TARGET_UPDATING_TEXT
				if facility_sync_pending
				else _submission_asset_rejection_text(str(asset_affordability.get("reason_code", "")), _selected_card_id)
				if not assets_affordable
				else "目标合法，请确认；或取消重新选择"
				if not _pending_confirm_binding.is_empty()
				else "当前没有合法目标"
				if legal_count == 0
				else tr("可选合法目标 %d 个") % legal_count
			)
			_current_action_reason.visible = true
			_current_action_confirm_button.text = "确认出牌"
			_current_action_confirm_button.disabled = (
				facility_sync_pending
				or not assets_affordable
				or _selected_card_id.is_empty()
				or _pending_confirm_binding.is_empty()
				or _action_submission_pending
			)
			# Refresh only feedback owned by the current target selection.
			if domain == "facility" and not _pending_confirm_binding.is_empty() \
					and _action_status.text in [BOUND_TARGET_READY_TEXT, BOUND_TARGET_UPDATING_TEXT]:
				if facility_sync_pending:
					_action_status.text = BOUND_TARGET_UPDATING_TEXT
				elif not _current_action_confirm_button.disabled:
					_action_status.text = BOUND_TARGET_READY_TEXT
				elif not assets_affordable:
					_action_status.text = _current_action_reason.text
				else:
					_action_status.text = tr("等待")
		"military":
			var card := _selected_hand_card()
			var color_id := str(card.get("primary_color", _selected_card_color))
			var cost := int(card.get("primary_asset_cost", 0))
			_current_action_title.text = tr("军队直接行动 · %s", &"military_order") % tr(_card_type_label(_selected_card_definition_id), &"public_action_feed")
			var cost_and_task := tr("成本：%s资产 %d｜任务：攻击一次后撤离", &"military_order") % [tr(_combat_color_label(color_id)), cost]
			var target := tr("请选择地区或怪兽", &"military_order") if _pending_confirm_binding.is_empty() else _military_target_name(_pending_confirm_binding)
			var preview := _military_region_attack_preview(_pending_confirm_binding)
			if preview.is_empty():
				_current_action_details.text = tr("%s\n目标：%s", &"military_order") % [cost_and_task, target]
			else:
				_current_action_details.text = tr("目标：%s｜%s\n%s", &"military_order") % [target, preview, cost_and_task]
			var military_count := _military_options_for_card(
				_selected_card_id
			).size()
			_current_action_reason.text = (
				tr("目标合法，将进入私密战斗行动；不进入公共批次", &"military_order")
				if not _pending_confirm_binding.is_empty()
				else tr("当前没有合法军队目标", &"military_order")
				if military_count == 0
				else tr("可选合法军队目标 %d 个", &"military_order") % military_count
			)
			_current_action_reason.visible = true
			_current_action_confirm_button.text = tr("确认行动", &"military_order")
			_current_action_confirm_button.disabled = (
				_selected_card_id.is_empty()
				or _pending_confirm_binding.is_empty()
				or _action_submission_pending
			)
		"commodity_info":
			_current_action_title.text = tr("库存 · %s · %d级", &"owned_goods") % [
				tr(_combat_color_label(str(_selected_commodity_item.get("primary_color", ""))), &"public_action_feed"),
				int(_selected_commodity_item.get("level", 1)),
			]
			_current_action_details.text = (
				tr("选择生产或需求，并选择己方同色设施；零资产费，占1个普通行动槽。", &"owned_goods")
				if _goods_installation_enabled()
				else tr("商品单独存放，可免费合成。", &"owned_goods")
			)
			_current_action_reason.text = (
				tr("请选择弹窗中的用途和目标，或免费合成组合", &"owned_goods") if _goods_installation_enabled()
				else tr("关闭商品面板即可回到桌面。", &"owned_goods")
			)
			_current_action_reason.visible = true
			_current_action_confirm_button.text = tr("先选择目标" if _goods_installation_enabled() else "仅查看", &"owned_goods")
			_current_action_confirm_button.disabled = true
		"commodity_install":
			var current := _current_commodity_install_option(_pending_confirm_binding)
			_current_action_title.text = tr("安装到工厂", &"standard_install") if current.get("commodity_mode") == "production" else tr("安装到市场", &"standard_install")
			var product := _owned_standard_install_label(current)
			if not product.is_empty():
				_current_action_title.text = product
			_current_action_details.text = tr("免费 · 一个行动 · %s", &"standard_install") % _commodity_target_label(_pending_confirm_binding)
			_current_action_reason.text = (
				"正在加入本轮队列"
				if _action_submission_pending
				else tr("目标已变化，请重新选择。", &"standard_install")
				if current.is_empty()
				else tr("本轮结算时安装。若目标失效，商品退回库存。", &"standard_install")
			)
			_current_action_reason.visible = true
			_current_action_confirm_button.text = tr("确认安装", &"standard_install")
			_current_action_confirm_button.disabled = current.is_empty() or _action_submission_pending
		"commodity_merge":
			var pair := _current_commodity_merge_pair(_pending_confirm_binding)
			var left := _commodity_card_by_id(str(pair.get("left_instance_id", "")))
			var right := _commodity_card_by_id(str(pair.get("right_instance_id", "")))
			_current_action_title.text = "免费商品合成"
			_current_action_details.text = (
				tr("%s商品 · L%d + L%d｜零资产费，不占行动槽") % [
					tr(_combat_color_label(str(left.get("primary_color", "")))),
					int(left.get("level", 1)), int(right.get("level", 1)),
				] if not pair.is_empty() else tr("请在弹窗中选择规则允许的合成组合")
			)
			var phase_reason := _commodity_merge_phase_reason()
			var input_blocked := _merge_input_blocked(_v076_facility_publication_busy())
			_current_action_reason.text = (
				"正在合成" if _action_submission_pending
				else phase_reason if not phase_reason.is_empty()
				else "正在同步已结算行动，请稍候再操作。" if input_blocked
				else "两张商品将按现有规则合成，确认前可取消"
			)
			_current_action_reason.visible = true
			_current_action_confirm_button.text = "确认免费合成"
			_current_action_confirm_button.disabled = pair.is_empty() or not phase_reason.is_empty() or input_blocked
		"normal_merge":
			var pair := _pending_confirm_binding
			_current_action_title.text = "普通手牌合成"
			_current_action_confirm_button.text = "确认合成"
			_current_action_confirm_button.disabled = pair.is_empty() or not _normal_merge_available() or _merge_input_blocked(_v076_facility_publication_busy())
			_current_action_details.text = "请先选择要合成的两张手牌" if pair.is_empty() else _normal_merge_pair_label(pair)
			_current_action_reason.text = ""
			if not pair.is_empty():
				var left := _hand_card_by_id(str(pair.get("left_instance_id", "")))
				var right := _hand_card_by_id(str(pair.get("right_instance_id", "")))
				var consumes_starter: bool = (
					left.get("origin_class") == V075CardDefinitionRegistry.ORIGIN_STARTER
					or right.get("origin_class") == V075CardDefinitionRegistry.ORIGIN_STARTER
				)
				_current_action_reason.text = "初始牌特权将永久消耗。" if consumes_starter else "确认后消耗这两张手牌。"
				var result_text := _normal_merge_result_text(left, consumes_starter)
				_current_action_details.text += "\n" + result_text
				_current_action_details.tooltip_text = _current_action_details.text
				_current_action_details_scroll.tooltip_text = _current_action_details.text
				_current_action_details.text = _compact_normal_merge_preview(left, right, result_text)
			if _action_submission_pending:
				_current_action_reason.text = "正在合成"
			_current_action_reason.visible = true
		_:
			_current_action_title.text = "当前行动 · 请选择卡牌"
			var hand_help := tr("在牌轨按 H 到手牌，Shift+F10 看全文。") if _active_hand_category == "general" else tr("按 Tab 浏览牌桌。")
			var opening_help := _opening_build_prompt()
			if not _chapter_supply_hint.is_empty() and _active_hand_category == "general" and _v075_snapshot.get("phase") == "submission" and int(_v075_snapshot.get("batch_number", 0)) == 1 and _live_owned_card_queue_feedback().is_empty():
				_current_action_title.text = tr("本课下一步")
				_current_action_details.text = tr(_chapter_supply_hint)
			elif opening_help.is_empty():
				_current_action_details.text = hand_help + "\n" + tr("点击手牌选择行动。") + " " + tr(HAND_DRAG_HELP)
			else:
				_current_action_title.text = tr("在星球上建造")
				_current_action_details.text = opening_help
			_current_action_reason.text = ""
			_current_action_reason.visible = false
			_current_action_confirm_button.text = tr("确认", &"supply_preference")
			_current_action_confirm_button.disabled = true
	_sync_starter_target_copy(detail_card_id, detail_region)
	var board := _planet_board as SpaceSyndicatePlanetBoard
	if is_instance_valid(board):
		board.set_map_action_hint(planet_hint)
	# Wrapped labels need a scene-owned height budget; retain complete details
	# for a legitimately long target without moving submission authority.
	if _current_action_details.tooltip_text.is_empty():
		_current_action_details.tooltip_text = _current_action_details.text
	_update_fast_forward_button_state()
	if _v076_screen_steps_blocks_input():
		_current_action_confirm_button.disabled = true
	_update_v076_queue_control_minimum(get_viewport_rect().size)
	_schedule_v076_dock_minimum_settle()
	_sync_fullscreen_planet_operations()


func _sync_starter_target_copy(card_id: String, region: String) -> void:
	if card_id == _starter_target_card_id and region == _starter_target_region:
		return
	var previous := _starter_target_card_id
	_starter_target_card_id = card_id
	_starter_target_region = region
	if not previous.is_empty() and previous != card_id:
		_refresh_starter_card_target(previous)
	if not card_id.is_empty():
		_refresh_starter_card_target(card_id)


func _refresh_starter_card_target(card_id: String) -> void:
	if not is_instance_valid(_hand_rail):
		return
	var face := _hand_card_control_by_id(card_id) as V075InteractiveCardFace
	if is_instance_valid(face):
		var payload := face.payload()
		if payload.get("projection_role") == "private_hand_card" and payload.get("authority_zone") == "general_hand":
			face.refresh_language_copy(_general_card_face_data(payload))


func _current_facility_hint_region() -> String:
	if _pending_confirm_binding.is_empty() or _pending_confirm_binding.get("card_instance_id") != _selected_card_id or _v075_snapshot.get("phase") != "submission" or _v075_snapshot.get("submission_locked") == true:
		return ""
	var region_id := str(_pending_confirm_binding.get("target_region_id", ""))
	for choice: Dictionary in _legal_options_for_selected(region_id):
		if _same_v076_facility_target_commitment(_pending_confirm_binding, choice):
			return _feed_region_text(region_id)
	return ""


func _facility_planet_hint(role_name: String, legal_count: int, affordable: bool, syncing: bool, bound_region: String) -> String:
	if _v075_snapshot.get("phase") != "submission" or _v075_snapshot.get("submission_locked") == true:
		return ""
	if _action_submission_pending:
		return tr("等待")
	if syncing or _v076_screen_steps_blocks_input():
		return tr("已选%s，请稍候。") % bound_region if not bound_region.is_empty() else tr("等待")
	if not affordable:
		return tr("资产不足")
	if legal_count == 0:
		return tr("当前没有合法目标")
	if not bound_region.is_empty():
		return tr("已选%s，可确认或取消。") % bound_region
	return tr("已选 %s · 请选择地区目标") % tr(role_name)


func _opening_starter_build_effect(card: Dictionary) -> String:
	if _chapter_table or not _standard_goods_placement_visible() \
			or _v075_snapshot.get("phase") != "submission" or int(_v075_snapshot.get("batch_number", 0)) != 1 \
			or card.get("primary_asset_cost", -1) != 0 \
			or not str(card.get("definition_id", "")).begins_with("starter.facility."):
		return ""
	var role := str(card.get("card_type", ""))
	if role not in ["factory", "market"] or _selected_card_id.is_empty():
		return ""
	var can_build := false
	if not _pending_confirm_binding.is_empty():
		can_build = _pending_confirm_binding.get("facility_action_mode") == "BUILD_NEW"
	else:
		for option: Dictionary in _v075_snapshot.get("legal_actions", []):
			if option.get("card_instance_id") == _selected_card_id and option.get("facility_action_mode") == "BUILD_NEW":
				can_build = true
				break
	if not can_build:
		return ""
	return tr("装货后生产", &"opening_trade") if role == "factory" else tr("装货后产生需求", &"opening_trade")


func _opening_build_prompt() -> String:
	if _v075_snapshot.get("phase") != "submission" or int(_v075_snapshot.get("batch_number", 0)) != 1 or _active_hand_category != "general":
		return ""
	if not _live_owned_card_queue_feedback().is_empty():
		return tr("行动已排队。锁定提交后，查看实际结算结果。")
	var facts := (_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var free_starters := {}
	for card: Dictionary in facts.get("hand", []):
		var role := str(card.get("card_type", ""))
		var id := str(card.get("instance_id", ""))
		if role in ["factory", "market"] and str(card.get("definition_id", "")).begins_with("starter.facility.") and card.get("primary_asset_cost") == 0 and not _pending_public_card_instance_ids.has(id):
			free_starters[id] = role
	var buildable := {}
	for option: Dictionary in _v075_snapshot.get("legal_actions", []):
		var id := str(option.get("card_instance_id", ""))
		if free_starters.has(id) and option.get("facility_action_mode") == "BUILD_NEW":
			buildable[free_starters[id]] = true
			if buildable.size() == 2:
				break
	if buildable.has("factory") and buildable.has("market"):
		return tr("从手牌选工厂或市场（0 资产）。\n选区、确认，再锁定提交。")
	if buildable.has("factory"):
		return tr("从手牌选工厂（0 资产）。\n选区、确认，再锁定提交。")
	if buildable.has("market"):
		return tr("从手牌选市场（0 资产）。\n选区、确认，再锁定提交。")
	return ""


func _selected_hand_card() -> Dictionary:
	return _hand_card_by_id(_selected_card_id)


func _hand_card_by_id(instance_id: String) -> Dictionary:
	if instance_id.is_empty():
		return {}
	var facts := (
		(_v075_snapshot.get("personal_dbg", {}) as Dictionary).get(
			"facts",
			{}
		) as Dictionary
	)
	for card_variant in facts.get("hand", []) as Array:
		if not (card_variant is Dictionary):
			continue
		var card := card_variant as Dictionary
		if _pending_public_card_instance_ids.has(str(card.get("instance_id", ""))):
			continue
		if str(card.get("instance_id", "")) == instance_id:
			return card.duplicate(true)
	return {}


func _track_card_global_rect(instance_id: String) -> Rect2:
	if instance_id.is_empty():
		return Rect2()
	var rects := _capture_track_screen_rects()
	var key := "card:%s" % instance_id
	var value: Variant = rects.get(key, Rect2())
	return value as Rect2 if value is Rect2 else Rect2()


func _hand_card_global_rect(instance_id: String) -> Rect2:
	if instance_id.is_empty():
		return Rect2()
	for child in _hand_rail.get_children():
		if not child.has_method("payload") or not (child is Control):
			continue
		var payload := child.call("payload") as Dictionary
		if str(payload.get("instance_id", "")) == instance_id:
			return (child as Control).get_global_rect()
	return Rect2()


func _register_selected_card_transition_source() -> void:
	if _selected_card_id.is_empty() or not is_instance_valid(_central_public_action_arrangement):
		return
	if not _central_public_action_arrangement.has_method("register_card_source_transition"):
		return
	var source_rect := _selected_card_transition_source_rect
	if not source_rect.has_area():
		source_rect = _hand_card_global_rect(_selected_card_id)
	_central_public_action_arrangement.call(
		"register_card_source_transition",
		_selected_card_id,
		_general_card_face_data({
			"instance_id": _selected_card_id,
			"definition_id": _selected_card_definition_id,
			"primary_color": _selected_card_color,
		}),
		source_rect
	)


func _apply_hand_drag_affordance() -> void:
	var drag_help := tr(HAND_DRAG_HELP)
	for child in _hand_rail.get_children():
		var card := child as V075InteractiveCardFace
		if card == null or not card.can_start_card_drag():
			continue
		var payload := card.payload()
		if payload.get("authority_zone") != "general_hand" or payload.get("projection_role") != "private_hand_card" or str(payload.get("instance_id", "")).is_empty():
			continue
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var base_tooltip := card.tooltip_text.strip_edges()
		if not base_tooltip.ends_with(drag_help):
			card.tooltip_text = drag_help if base_tooltip.is_empty() else "%s\n%s" % [base_tooltip, drag_help]
		var face := card.card_face()
		if is_instance_valid(face):
			face.tooltip_text = card.tooltip_text


func _current_track_item(instance_id: String) -> Dictionary:
	if instance_id.is_empty():
		return {}
	var track := _v075_snapshot.get("unified_track", {}) as Dictionary
	var private_facts := track.get("viewer_private_facts", {}) as Dictionary
	for item_variant in private_facts.get("own_segment_items", []) as Array:
		if not (item_variant is Dictionary):
			continue
		var item := item_variant as Dictionary
		if str(item.get("instance_id", "")) == instance_id:
			return item.duplicate(true)
	return {}


func _clear_v076_facility_target_context() -> void:
	_v076_facility_target_context = {}
	_v076_facility_target_generation += 1
	_v076_facility_target_resume_scheduled = false


func _v076_facility_publication_busy() -> bool:
	if not is_instance_valid(_v075_flow) or not _v075_flow.has_method("projection_publication_snapshot"):
		return false
	return bool((_v075_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false))


func _hold_v076_facility_target(option: Dictionary, binding: Dictionary, source_surface: String) -> void:
	if not binding.is_empty() and not _v076_facility_target_context.is_empty() and _v076_facility_target_context.get("binding") == binding:
		return # Repeated FIFO snapshots must not renew the original card/batch lease.
	var held := {"option": option.duplicate(true), "binding": binding.duplicate(true), "source_surface": source_surface, "card_instance_id": _selected_card_id, "card_definition_id": _selected_card_definition_id, "viewer_id": str(_v075_snapshot.get("viewer_id", "")), "match_id": str(_v075_snapshot.get("match_id", "")), "batch_number": int(_v075_snapshot.get("batch_number", -1))}
	if held == _v076_facility_target_context:
		return
	_clear_v076_facility_target_context()
	_v076_facility_target_context = held


func _poll_v076_facility_target_context() -> void:
	# No context means no extra Flow read. While waiting, read only fixed-size
	# publication status; never refresh a snapshot, rebuild nodes or query targets.
	if _v076_facility_target_context.is_empty() or _v076_facility_target_resume_scheduled:
		return
	if _current_action_mode != "card_play" or _selected_card_id != str(_v076_facility_target_context.get("card_instance_id", "")) or _selected_card_definition_id != str(_v076_facility_target_context.get("card_definition_id", "")):
		_clear_v076_facility_target_context()
		return
	if str(_v075_snapshot.get("phase", "")) != "submission" or str(_v075_snapshot.get("viewer_id", "")) != str(_v076_facility_target_context.get("viewer_id", "")) or str(_v075_snapshot.get("match_id", "")) != str(_v076_facility_target_context.get("match_id", "")) or int(_v075_snapshot.get("batch_number", -1)) != int(_v076_facility_target_context.get("batch_number", -1)):
		_cancel_v076_facility_target(tr("本轮行动或玩家已变化，请重新选择目标", &"target_rail"))
		return
	if not is_instance_valid(_v075_flow) or not _v075_flow.has_method("projection_publication_snapshot"):
		_cancel_v076_facility_target("目标同步连接已失效，请重新选择")
		return
	var publication := _v075_flow.call("projection_publication_snapshot") as Dictionary
	if not str(publication.get("fault_reason", "")).is_empty():
		_cancel_v076_facility_target("目标同步失败，请重新选择")
		return
	if bool(publication.get("pending", false)):
		return
	_v076_facility_target_resume_scheduled = true
	call_deferred("_resume_v076_facility_target", _v076_facility_target_generation)


func _cancel_v076_facility_target(message: String) -> void:
	_clear_v076_facility_target_context()
	_pending_confirm_binding = {}
	_pending_target_event = {}
	_show_toast(message, false)
	_update_current_action_panel()


func _same_v076_facility_target_commitment(expected: Dictionary, current: Dictionary) -> bool:
	if expected.is_empty() or current.is_empty():
		return false
	for key in ["card_instance_id", "card_definition_id", "target_region_id", "target_slot_id", "facility_type", "industry_id", "facility_action_mode", "asset_cost", "expected_facility_id", "expected_facility_generation", "expected_owner_id", "expected_rank", "expected_damage_revision"]:
		# Null denotes an unused expectation for the original mode. It must not
		# be reinterpreted as authorization for a different mode or entity.
		if str(key).begins_with("expected_") and current.get(key) == null and expected.get(key) in ["", 0, null]:
			continue # Closed binding normalizes unused raw-option null to empty/zero.
		if expected.has(key) and expected.get(key) != null and expected.get(key) != current.get(key):
			return false
	for aliases in [["target_revision", "region_revision"], ["target_slot_generation", "slot_generation"]]:
		var old_value: Variant = expected.get(aliases[0], expected.get(aliases[1]))
		var new_value: Variant = current.get(aliases[0], current.get(aliases[1]))
		if old_value != null and old_value != new_value:
			return false
	return true


func _resume_v076_facility_target(generation: int) -> void:
	if generation != _v076_facility_target_generation or _v076_facility_target_context.is_empty():
		return
	_v076_facility_target_resume_scheduled = false
	if _v076_facility_publication_busy():
		return # A later _process edge will schedule once after the real FIFO drains.
	var held := _v076_facility_target_context.duplicate(true)
	var binding: Dictionary = held.get("binding", {}) as Dictionary
	var expected: Dictionary = held.get("option", {}) as Dictionary
	if expected.is_empty():
		expected = binding
	if _action_submission_pending or _current_action_mode != "card_play" or _selected_card_id != str(held.get("card_instance_id", "")) or _selected_card_definition_id != str(held.get("card_definition_id", "")) or _v075_card_domain(_selected_card_definition_id) != "facility":
		_clear_v076_facility_target_context()
		return # A newer UI choice or official submission owns the action panel.
	if str(_v075_snapshot.get("phase", "")) != "submission" or str(_v075_snapshot.get("viewer_id", "")) != str(held.get("viewer_id", "")) or str(_v075_snapshot.get("match_id", "")) != str(held.get("match_id", "")) or int(_v075_snapshot.get("batch_number", -1)) != int(held.get("batch_number", -1)):
		_cancel_v076_facility_target(tr("本轮行动或玩家已变化，请重新选择目标", &"target_rail"))
		return
	var card := _selected_hand_card()
	if card.is_empty() or str(card.get("instance_id", "")) != _selected_card_id or str(card.get("definition_id", card.get("card_definition_id", ""))) != _selected_card_definition_id:
		_cancel_v076_facility_target("手牌状态已变化，请重新选择")
		return
	if _pending_confirm_binding != binding:
		_clear_v076_facility_target_context()
		return # Never replace a newer canonical choice.
	var fresh: Dictionary = {}
	for value in _v075_snapshot.get("legal_actions", []) as Array:
		if value is Dictionary and _same_v076_facility_target_commitment(expected, value as Dictionary):
			fresh = value as Dictionary
			break
	if fresh.is_empty():
		_cancel_v076_facility_target("所选目标、行动模式或设施状态已变化，请重新选择")
		return
	var resolved := _v075_flow.call("resolve_map_target", _selected_card_id, str(fresh.get("target_region_id", "")), str(fresh.get("facility_type", "")), str(fresh.get("industry_id", "")), str(fresh.get("facility_action_mode", ""))) as Dictionary
	if not bool(resolved.get("accepted", false)):
		if str(resolved.get("reason_code", "")) == "projection_publication_pending":
			return
		_cancel_v076_facility_target("所选目标当前不可用，请重新选择")
		return
	var current: Dictionary = resolved.get("binding", {}) as Dictionary
	# Fresh authority must agree with the original commitment. No retarget,
	# BUILD/UPGRADE/REPAIR switch, resource write, or automatic confirmation.
	if not _same_v076_facility_target_commitment(expected, current):
		_cancel_v076_facility_target("所选目标、行动模式或设施状态已变化，请重新选择")
		return
	_queue_target_binding(current.duplicate(true), str(held.get("source_surface", "")))


func _current_card_queue_binding(candidate: Dictionary) -> Dictionary:
	if candidate.is_empty() or _selected_card_id.is_empty():
		return {}
	var candidate_option_id := str(candidate.get("option_id", ""))
	var candidate_target_slot := str(candidate.get("target_slot_id", ""))
	for option_variant in _v075_snapshot.get("legal_actions", []) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		if _v075_card_domain(_selected_card_definition_id) == "monster":
			if str(option.get("card_instance_id", "")) == _selected_card_id and MonsterTargetCommitment.matches(candidate, option):
				return option.duplicate(true)
			continue
		if (
			str(option.get("card_instance_id", "")) == _selected_card_id
			and (
				candidate_option_id.is_empty()
				or str(option.get("option_id", "")) == candidate_option_id
			)
			and str(option.get("target_slot_id", "")) == candidate_target_slot
		):
			if _v075_card_domain(_selected_card_definition_id) == "facility":
				if not is_instance_valid(_v075_flow):
					return {}
				var resolved := _v075_flow.call(
					"resolve_map_target",
					_selected_card_id,
					str(option.get("target_region_id", "")),
					str(option.get("facility_type", "")),
					str(option.get("industry_id", "")),
					str(option.get("facility_action_mode", ""))
				) as Dictionary
				if not bool(resolved.get("accepted", false)):
					return {}
				var current_binding: Dictionary = resolved.get("binding", {}) as Dictionary
				if not _same_v076_facility_target_commitment(candidate, current_binding):
					return {} # Fresh authority may revoke a choice, never change its promise.
				return (
					resolved.get("binding", {}) as Dictionary
				).duplicate(true)
			return option.duplicate(true)
	return {}


func _revalidate_current_action() -> void:
	if _action_submission_pending:
		return
	match _current_action_mode:
		"purchase":
			var current_item := _current_track_item(str(
				_selected_track_item.get("instance_id", "")
			))
			if current_item.is_empty():
				_selected_track_item = {}
				_current_action_mode = "idle"
				_current_action_source_surface = ""
				_show_toast("牌轨报价已变化，请重新选择", false)
			else:
				_selected_track_item = current_item
		"commodity_info", "commodity_install":
			var card := _commodity_card_by_id(str(_selected_commodity_item.get("instance_id", "")))
			if card.is_empty():
				_selected_commodity_item = {}
				_pending_confirm_binding = {}
				_current_action_mode = "idle"
				_current_action_source_surface = ""
				_region_popup.visible = false
				_restore_public_arrangement_after_target_selection()
				_show_toast("商品库存已变化，请重新选择", false)
			else:
				_selected_commodity_item = card
				if _current_action_mode == "commodity_info" and _region_popup.visible:
					var market: Dictionary = _v075_snapshot.get("standard_trade_public", {}).get("public_market_snapshot", {})
					var revision := int(market.get("price_revision", -1)) if market.get("available") == true else -1
					if _install_quote_revision != revision:
						_refresh_commodity_action_copy()
					_sync_commodity_install_rows(str(card.get("instance_id", "")))
				elif _current_action_mode == "commodity_install" and _current_commodity_install_option(_pending_confirm_binding).is_empty():
					_pending_confirm_binding = {}
		"commodity_merge":
			if not _pending_confirm_binding.is_empty() and _current_commodity_merge_pair(_pending_confirm_binding).is_empty():
				_pending_confirm_binding = {}
				_show_toast("商品合成组合已变化，请重新选择", false)
		"normal_merge":
			if not _normal_merge_available():
				_cancel_current_action()
				_show_toast("本轮维护已结束", false)
				return
			var pairs := _normal_merge_pairs()
			if not _pending_confirm_binding.is_empty() and _pending_confirm_binding not in pairs:
				_cancel_current_action()
				_show_toast("手牌合成组合已变化，请重新选择", false)
				return
			_sync_normal_merge_menu(pairs)
		"card_play", "military":
			var selected_card := _selected_hand_card()
			if selected_card.is_empty():
				if _current_action_mode == "military" and _is_military_target_popup_open():
					_close_military_target_popup()
				_pending_confirm_binding = {}
				_current_action_mode = "idle"
				_current_action_source_surface = ""
				_clear_selected_card()
				_show_toast("手牌状态已变化，请重新选择", false)
			elif _current_action_mode == "military" and _pending_confirm_binding.is_empty() and _is_military_target_popup_open():
				_sync_military_target_popup(selected_card)
			elif not _pending_confirm_binding.is_empty():
				if _current_action_mode == "card_play" and _v075_card_domain(_selected_card_definition_id) == "facility" and _v076_facility_publication_busy():
					# The FIFO head is retained throughout snapshot callbacks. Busy is
					# not revoked target authorization; keep only this local choice.
					_hold_v076_facility_target({}, _pending_confirm_binding, _current_action_source_surface)
					_update_current_action_panel()
					return
				var current_binding := (
					_current_military_option(_pending_confirm_binding)
					if _current_action_mode == "military"
					else _current_card_queue_binding(_pending_confirm_binding)
				)
				if current_binding.is_empty():
					_pending_confirm_binding = {}
					_show_toast("目标授权已变化，请重新选择", false)
				elif _current_action_mode == "card_play" and _v075_card_domain(_selected_card_definition_id) == "monster":
					_pending_confirm_binding = current_binding
	_update_current_action_panel()


# Affordability is authored by the runtime owner using its shared queue planner.
# Older projections without this private view preserve their prior UI behavior;
# the authoritative queue boundary always validates assets again.
func _card_submission_asset_affordability(card_instance_id: String) -> Dictionary:
	var view := _v075_snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary
	return (view.get(card_instance_id, {
		"accepted": true,
		"reason_code": "",
	}) as Dictionary).duplicate(true)


func present_runtime_fault(receipt: Dictionary) -> void:
	_keyboard_withdraw_return.clear()
	# Keep the immutable fault receipt in the runtime/diagnostic lane. The base
	# callback only writes this status/toast and refreshes acceptance diagnostics.
	var message := PlayerActionFeedback.text_for_reason(
		str(receipt.get("reason_code", "")), false, "runtime.fault"
	)
	_show_toast(message, false)
	_update_acceptance_state()


# Existing authored player messages remain unchanged. Machine-code toasts from
# inherited target/receipt callbacks receive the same finite display mapping.
func _show_toast(message: String, positive: bool) -> void:
	var display_message := str(STANDARD_ECONOMIC_PLAYER_REASONS.get(message, message))
	var rendered := PlayerActionFeedback.display_message(display_message, positive)
	super._show_toast(rendered, positive)
	if is_instance_valid(_planet_board) and _planet_board.has_method("is_fullscreen_open") and bool(_planet_board.call("is_fullscreen_open")):
		_planet_board.call("show_fullscreen_feedback", rendered, positive)


func _submission_asset_rejection_text(reason_code: String, card_id: String = "") -> String:
	return str(_submission_asset_feedback(reason_code, card_id).disabled_reason)


func _submission_asset_feedback(reason_code: String, card_id: String) -> Dictionary:
	var feedback := {
		"legality_state": "不可用",
		"disabled_reason": PlayerActionFeedback.text_for_reason(reason_code, false, "card.queue"),
	}
	if reason_code != "full_queue_unaffordable" or card_id.is_empty():
		return feedback
	if _v075_snapshot.get("phase") != "submission" or _v075_snapshot.get("submission_locked", false):
		return feedback
	var projected := _card_submission_asset_affordability(card_id)
	if projected.get("accepted") != false or projected.get("reason_code") != reason_code:
		return feedback
	var card := _hand_card_by_id(card_id)
	var available := (_v075_snapshot.get("six_color_assets", {}) as Dictionary).get("own_available_assets", {}) as Dictionary
	var amount: Variant = available.get(card.get("primary_color", ""))
	var cost: Variant = card.get("primary_asset_cost")
	if not (amount is int and cost is int) or int(amount) < 0 or int(cost) < 0:
		return feedback
	if int(cost) > int(amount):
		feedback.legality_state = "资产不足"
	elif int(cost) + _queued_hand_card_cost(str(card.primary_color)) > int(amount):
		feedback.legality_state = "预算不足"
		feedback.disabled_reason = "队列预算不足。可先撤回占用同色资产的行动，再打出这张手牌。"
	return feedback


func _queued_hand_card_cost(color: String) -> int:
	# Only the viewer's editable, escrowed normal cards can free this color's queue budget.
	var queued_ids := {}
	var viewer := str(_v075_snapshot.get("viewer_id", ""))
	for binding: Dictionary in _v075_snapshot.get("queued_actions", []):
		if binding.get("actor_id") == viewer and binding.get("authority_zone") == "committed_escrow" \
				and not str(binding.get("action_id", "")).is_empty():
			queued_ids[binding.get("card_instance_id")] = true
	var facts := (_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var total := 0
	for escrowed: Dictionary in facts.get("committed_escrow", []):
		if queued_ids.has(escrowed.get("instance_id")) and escrowed.get("primary_color") == color:
			var cost: Variant = escrowed.get("primary_asset_cost")
			if cost is int and int(cost) > 0:
				total += int(cost)
	return total

func _selected_card_legal_option_count() -> int:
	if _selected_card_id.is_empty():
		return 0
	var count := 0
	for option_variant in _v075_snapshot.get("legal_actions", []) as Array:
		if (
			option_variant is Dictionary
			and str((option_variant as Dictionary).get(
				"card_instance_id",
				""
			)) == _selected_card_id
		):
			count += 1
	return count


func _binding_target_label(binding: Dictionary) -> String:
	var region_id := str(binding.get("target_region_id", ""))
	if not region_id.is_empty():
		return _region_label(region_id)
	var source_id := str(binding.get("target_source_instance_id", ""))
	if source_id.is_empty():
		source_id = str(binding.get("target_monster_source_instance_id", ""))
	return "已预绑定怪兽" if not source_id.is_empty() else "已预绑定目标"


func _track_item_public_name(item: Dictionary) -> String:
	var kind := str(item.get("card_kind", "normal_card"))
	# The feed validates and translates authored terms when each row is displayed.
	var industry := _combat_color_label(str(item.get("primary_color", "")))
	if kind == "commodity_card":
		return "%s商品" % industry
	return "%s · %s" % [_card_type_label(str(item.get("card_definition_id", ""))), industry]


func _purchase_rejection_text(reason_code: String) -> String:
	return PlayerActionFeedback.text_for_reason(reason_code, false, "track.acquire")

func _refresh_public_end_progress(snapshot: Dictionary) -> void:
	if not is_instance_valid(_public_end_progress_label):
		return
	var state: Variant = snapshot.get("standard_end_progress_state")
	var points: Variant = snapshot.get("public_progress_points")
	var target: Variant = snapshot.get("public_progress_target")
	var caption := ""
	if (
		state in ["tracking", "qualified"] and snapshot.get("match_started", false)
		and snapshot.get("phase") in ["submission", "resolving", "maintenance"]
		and points is int and points >= 0 and target is int and target > 0
		and snapshot.get("final_settlement", {}) == {}
	):
		caption = tr("全场目标 · 设施行动 %d/%d") % [points, target]
		var detail := ""
		if state == "qualified":
			var round_number: Variant = snapshot.get("batch_number")
			var roster: Variant = snapshot.get("roster")
			if round_number is int and round_number > 0 and roster is Array and not roster.is_empty():
				var seats := (roster as Array).size()
				if round_number < seats:
					caption = tr("目标已达成（%d/%d）· 第 %d 轮，至少需 %d 轮") % [points, target, round_number, seats]
				else:
					caption = tr("目标已达成（%d/%d）· 维护后检查结算") % [points, target]
			else:
				detail = tr("等待终局结算")
		elif points >= target:
			if snapshot.get("phase") != "maintenance":
				detail = tr("维护后检查")
			elif snapshot.get("maintenance_done") == false and is_instance_valid(_finish_button) \
					and _finish_button.is_visible_in_tree() and not _finish_button.disabled:
				detail = tr("完成维护")
			else:
				detail = tr("等待维护结束")
		if not detail.is_empty():
			caption += " · " + detail
	if _public_end_progress_label.text != caption:
		_public_end_progress_label.text = caption
	_public_end_progress_label.visible = not caption.is_empty()


func _refresh_track_cash_heading(snapshot: Dictionary) -> void:
	if not is_instance_valid(_track_heading):
		return
	var caption := tr(_track_heading_caption)
	var track: Variant = snapshot.get("unified_track")
	var view: Variant = snapshot.get("v076_own_track_purchase_quotes")
	if (
		is_instance_valid(_v075_flow) and not _viewer_player_id.is_empty()
		and snapshot.get("viewer_id") == _viewer_player_id
		and track is Dictionary and track.get("viewer_actor_id") == _viewer_player_id
		and track.get("viewer_private_facts") is Dictionary
		and track["viewer_private_facts"].get("own_segment_items") is Array
		and view is Dictionary and view.get("viewer_id") == _viewer_player_id
		and view.get("schema_version") == "v076.own_track_purchase_quotes.v1"
		and view.get("credits_remaining") is int and view["credits_remaining"] >= 0
	):
		var credits := int(view["credits_remaining"])
		var rem_v: Variant = view.get("remainder_cents", 0)
		var rem := int(rem_v) if rem_v is int and int(rem_v) > 0 and int(rem_v) < 100 else 0
		if rem > 0:
			caption += tr(" · 现金 %d.%02d") % [credits, rem]
			_track_heading.tooltip_text = tr("可用信用点 %d，商品售出余分 %d 分（满 100 分进 1 信用点）。", &"standard_install") % [credits, rem]
		else:
			caption += tr(" · 现金 %d") % credits
			_track_heading.tooltip_text = ""
	else:
		_track_heading.tooltip_text = ""
	if _track_heading.text != caption:
		_track_heading.text = caption
	_refresh_asset_rail_cash_pill(snapshot)


func _own_track_cash_quote(item: Dictionary, snapshot: Dictionary = {}) -> Dictionary:
	var source := _v075_snapshot if snapshot.is_empty() else snapshot
	var source_id := str(item.get("instance_id", ""))
	if source_id.is_empty() or str(item.get("card_kind", "")) != "normal_card":
		return {}
	var track := source.get("unified_track", {}) as Dictionary
	var viewer_id := str(source.get("viewer_id", ""))
	if viewer_id.is_empty() or str(track.get("viewer_actor_id", "")) != viewer_id:
		return {}
	var own_items := (track.get("viewer_private_facts", {}) as Dictionary).get(
		"own_segment_items", []
	) as Array
	var source_is_own := false
	for own_item_variant in own_items:
		var own_item := own_item_variant as Dictionary
		if str(own_item.get("instance_id", "")) == source_id and str(
			own_item.get("card_kind", "")
		) == "normal_card":
			source_is_own = true
			break
	if not source_is_own:
		return {}
	var view := source.get("v076_own_track_purchase_quotes", {}) as Dictionary
	if str(view.get("schema_version", "")) != "v076.own_track_purchase_quotes.v1" or str(
		view.get("viewer_id", "")
	) != viewer_id:
		return {}
	var quote := (view.get("quotes_by_source_id", {}) as Dictionary).get(source_id, {}) as Dictionary
	if str(quote.get("schema_version", "")) != "v076.normal_card_cash_quote.v1":
		return {}
	return quote.duplicate(true)


func _own_track_purchase_cost_text(quote: Dictionary) -> String:
	var price := maxi(0, int(quote.get("cash_price", 0)))
	var current_cash := maxi(0, int(quote.get("credits_remaining", 0)))
	if not bool(quote.get("credits_affordable", false)):
		return tr("需要¥%d｜现有¥%d｜还差¥%d", &"supply_action") % [
			price,
			current_cash,
			maxi(0, price - current_cash),
		]
	return tr("现金 %d（余款 %d）", &"supply_action") % [price, current_cash]


func _track_acquisition_phase_rejection_reason() -> String:
	var phase := str(_v075_snapshot.get("phase", _snapshot.get("phase", "idle")))
	return "" if phase == "submission" else "track_acquisition_outside_submission"


func _track_acquisition_rejection_reason(item: Dictionary) -> String:
	var phase_reason := _track_acquisition_phase_rejection_reason()
	if not phase_reason.is_empty():
		return phase_reason
	if item.is_empty():
		return "track_item_not_claimable"
	if bool(item.get("claimable", false)):
		if _v076_facility_publication_busy():
			return "projection_publication_pending"
		var quote := _own_track_cash_quote(item)
		if not quote.is_empty() and not bool(quote.get("credits_affordable", false)):
			return str(quote.get("disabled_reason", "fixed_purchase_credit_unavailable"))
		return ""
	return str(item.get(
		"public_claim_disabled_reason",
		"track_item_not_claimable"
	))


var _monster_mode_popup_payload: Dictionary = {}


func _render_monster_card_mode_popup(payload: Dictionary, focus_deployment := false) -> void:
	var card_id := str(payload.get("instance_id", ""))
	var options := _monster_card_options_for_card(card_id)
	_monster_mode_popup_card_id = card_id
	_monster_mode_popup_payload = payload.duplicate(true)
	_region_popup.visible = true
	_region_popup_title.text = tr("怪兽牌 · 预绑定模式")
	_clear_children(_region_popup_choices)
	var available_mode_count := 0
	for mode in MONSTER_CARD_MODES:
		var mode_options: Array = []
		for option_variant in options:
			var option := option_variant as Dictionary
			if str(option.get("monster_card_mode", "")) == mode:
				mode_options.append(option)
		if not mode_options.is_empty():
			available_mode_count += 1
			var row := HBoxContainer.new()
			row.custom_minimum_size = Vector2(0.0, 42.0)
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 7)
			var target_menu := OptionButton.new()
			target_menu.custom_minimum_size = Vector2(0.0, 42.0)
			target_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			target_menu.fit_to_longest_item = false
			target_menu.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			for option_variant in mode_options:
				var option := option_variant as Dictionary
				var target_index := target_menu.item_count
				target_menu.add_item(_monster_mode_target_label(option))
				target_menu.set_item_metadata(
					target_index,
					option.duplicate(true)
				)
			target_menu.select(0)
			var choose_button := Button.new()
			choose_button.custom_minimum_size = Vector2(132.0, 42.0)
			choose_button.text = tr(str(MONSTER_CARD_MODE_LABELS.get(mode, mode)))
			choose_button.tooltip_text = tr(str(
				MONSTER_CARD_MODE_HINTS.get(mode, "")
			))
			_apply_monster_mode_button_style(choose_button, mode)
			choose_button.pressed.connect(func() -> void:
				var selected := target_menu.get_item_metadata(
					target_menu.selected
				) as Dictionary
				_queue_monster_card_mode(selected)
			)
			row.add_child(target_menu)
			row.add_child(choose_button)
			_region_popup_choices.add_child(row)
			if focus_deployment and mode == "DEPLOY_NEW":
				_focus_first_deployment_target(target_menu, choose_button)
		if mode_options.is_empty():
			var unavailable := Label.new()
			unavailable.custom_minimum_size = Vector2(0.0, 26.0)
			unavailable.text = tr("%s · 当前不可用") % tr(MONSTER_CARD_MODE_LABELS[mode])
			unavailable.add_theme_color_override(
				"font_color",
				Color("#68788d")
			)
			_region_popup_choices.add_child(unavailable)
	_region_popup_body.text = tr(
		"[indent][b]%s[/b] · %s\n"
		+ "模式在锁定前选择；结算时不会自动转换。\n"
		+ "可用模式 %d / %d · 目标选项 %d[/indent]"
	) % [
		tr(_card_type_label(str(payload.get("definition_id", "")))),
		tr(_combat_color_label(str(payload.get("primary_color", "")))),
		available_mode_count,
		MONSTER_CARD_MODES.size(),
		options.size(),
	]


func _focus_first_deployment_target(targets: OptionButton, choose: Button) -> void:
	if targets.disabled or targets.focus_mode != Control.FOCUS_ALL or not targets.is_visible_in_tree():
		return
	if choose.disabled or not choose.is_visible_in_tree():
		return
	for index in range(targets.item_count):
		var option := targets.get_item_metadata(index) as Dictionary
		if option.get("enabled") == true and not targets.is_item_disabled(index):
			targets.select(index)
			targets.grab_focus()
			return


func _monster_card_options_for_card(card_id: String) -> Array:
	var result: Array = []
	if card_id.is_empty():
		return result
	for option_variant in _v075_snapshot.get("legal_actions", []) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		if (
			str(option.get("action_domain", "")) == "monster"
			and str(option.get("card_instance_id", "")) == card_id
			and str(option.get("monster_card_mode", "")) in MONSTER_CARD_MODES
			and bool(option.get("mode_prebound", true))
		):
			result.append(option.duplicate(true))
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_mode := MONSTER_CARD_MODES.find(
			str(left.get("monster_card_mode", ""))
		)
		var right_mode := MONSTER_CARD_MODES.find(
			str(right.get("monster_card_mode", ""))
		)
		if left_mode != right_mode:
			return left_mode < right_mode
		return str(left.get("option_id", "")) < str(
			right.get("option_id", "")
		)
	)
	return result


func _monster_mode_target_label(option: Dictionary) -> String:
	var mode := str(option.get("monster_card_mode", ""))
	var region_label := _region_label(str(option.get("target_region_id", "")))
	if mode == "DEPLOY_NEW":
		return tr("部署至 %s") % region_label
	if mode == "REPLACE_EXISTING":
		return tr("现有怪兽 → %s") % region_label
	return tr("现有怪兽 · %s") % region_label


func _queue_monster_card_mode(option: Dictionary) -> void:
	if (
		option.is_empty()
		or str(option.get("card_instance_id", "")) != _monster_mode_popup_card_id
		or str(option.get("monster_card_mode", "")) not in MONSTER_CARD_MODES
		or not bool(option.get("mode_prebound", true))
	):
		_show_toast("怪兽模式选项已过期，请重新选择手牌", false)
		return
	var current := _current_card_queue_binding(option)
	if current.is_empty():
		var selected_card := _selected_hand_card()
		if not selected_card.is_empty():
			_render_monster_card_mode_popup(selected_card)
			_update_current_action_panel()
		_show_toast("怪兽模式选项已过期，请重新选择目标", false)
		return
	_emit_playtest_event("target_bound", {
		"region_id": str(current.get("target_region_id", "")),
		"interaction_mode": str(current.get(
			"monster_card_mode",
			"unknown"
		)).to_lower(),
		"source_surface": "monster_mode_popup",
	})
	_action_status.text = tr("%s · 已预绑定，等待锁定") % tr(
		MONSTER_CARD_MODE_LABELS[str(current["monster_card_mode"])]
	)
	_pending_confirm_binding = current
	_pending_target_event = {
		"card_definition_id": _selected_card_definition_id,
		"color_id": _selected_card_color,
		"region_id": str(current.get("target_region_id", "")),
		"monster_card_mode": str(current.get("monster_card_mode", "")),
		"source_surface": "monster_mode_popup",
	}
	_current_action_mode = "card_play"
	_current_action_source_surface = "monster_mode_popup"
	_current_action_started_msec = Time.get_ticks_msec()
	_region_popup.visible = false
	_update_current_action_panel()


func _apply_monster_mode_button_style(button: Button, mode: String) -> void:
	var accent := Color("#55d6bc")
	if mode == "REFRESH_EXISTING":
		accent = Color("#75d994")
	elif mode == "UPGRADE_EXISTING":
		accent = Color("#7bb8ff")
	elif mode == "REPLACE_EXISTING":
		accent = Color("#e48c78")
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#162238")
	normal.border_color = accent.darkened(0.35)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 12.0
	normal.content_margin_right = 12.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = accent.darkened(0.68)
	hover.border_color = accent
	hover.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", hover)


# V0.7.5 combat cards use the authoritative registry domain before falling
# back to the inherited facility renderer. This keeps the public card face
# aligned with the combat definition without changing supply or projection.
func _v075_card_definition(definition_id: String) -> Dictionary:
	if definition_id.is_empty():
		return {}
	return V075CardDefinitionRegistry.definition(definition_id)


func _v075_card_domain(definition_id: String) -> String:
	var definition := _v075_card_definition(definition_id)
	if definition.is_empty():
		return ""
	return V075CardDefinitionRegistry.card_domain(
		str(definition.get("card_type", ""))
	)


func _v075_combat_card_art_path(definition_id: String) -> String:
	return str(
		V075CardDefinitionRegistry.presentation_descriptor(
			definition_id
		).get("resource_path", "")
	)


func _card_type_label(definition_id: String) -> String:
	match _v075_card_domain(definition_id):
		"monster":
			return "怪兽"
		"military":
			return "军队"
	return super._card_type_label(definition_id)


func _visible_supply_title(item: Dictionary) -> String:
	if item.get("card_kind") == "commodity_card":
		var id := str(item.get("card_definition_id", ""))
		var definition: Dictionary = CARD_RUNTIME_CATALOG_V06.card_snapshot(id)
		var machine: Dictionary = definition.get("machine", {})
		var player: Dictionary = definition.get("player", {})
		if machine.get("category_id") == "commodity" and machine.get("rank") == item.get("level") \
				and machine.get("industry_id") == item.get("primary_color"):
			var name_text := tr(str(player.get("name", "")), &"deck_zones")
			var industry := tr(_combat_color_label(str(machine.industry_id)), &"public_action_feed")
			return "%s %s · %s" % [name_text, player.get("rank", ""), industry]
	return super._visible_supply_title(item)


func _card_art(item: Dictionary) -> Texture2D:
	var definition_id := str(item.get("card_definition_id", ""))
	if item.get("card_kind") == "commodity_card":
		var key := CARD_ILLUSTRATION_CATALOG.presentation_key_for_card(definition_id)
		if not key.is_empty():
			return CARD_ILLUSTRATION_CATALOG.texture_for_key(key)
	var domain := _v075_card_domain(definition_id)
	if domain in ["monster", "military"]:
		# Known combat definitions fail closed when their typed presentation
		# resource cannot be loaded; facility art must never mask that failure.
		return V075CardDefinitionRegistry.presentation_texture(definition_id)
	if domain == "facility":
		var facility_art := V075CardCodexProjection.illustration_texture(definition_id)
		if facility_art != null:
			return facility_art
	return super._card_art(item)


func v075_card_presentation_audit(item: Dictionary) -> Dictionary:
	var definition_id := str(item.get("card_definition_id", ""))
	var definition := _v075_card_definition(definition_id)
	var card_type := str(definition.get("card_type", ""))
	var domain := _v075_card_domain(definition_id)
	var descriptor := V075CardDefinitionRegistry.presentation_descriptor(
		definition_id
	)
	var descriptor_error := (
		V075CardDefinitionRegistry.presentation_descriptor_error(descriptor)
		if not descriptor.is_empty()
		else "presentation_descriptor_missing"
	)
	var art := _card_art(item)
	var art_path := str(art.resource_path) if art != null else ""
	var mapped_path := _v075_combat_card_art_path(definition_id)
	var expected_art := V075CardDefinitionRegistry.presentation_texture(
		definition_id
	)
	var uses_facility_art := (
		art_path in V075_FACILITY_ART_PATHS
		or mapped_path in V075_FACILITY_ART_PATHS
	)
	return {
		"schema": "V075CardPresentationAuditV2",
		"local_slot_index": int(item.get("local_slot_index", -1)),
		"card_definition_id": definition_id,
		"card_type": card_type,
		"domain": domain,
		"type_label": _card_type_label(definition_id),
		"art_present": art != null,
		"art_resource_path": art_path,
		"stable_mapping_path": mapped_path,
		"presentation_asset_key": str(
			descriptor.get("presentation_asset_key", "")
		),
		"presentation_descriptor_error": descriptor_error,
		"resource_loader_exists": (
			ResourceLoader.exists(mapped_path, "Texture2D")
			if not mapped_path.is_empty()
			else false
		),
		"resource_loaded_as_texture": expected_art != null,
		"instance_binding_green": art != null and art == expected_art,
		"uses_facility_art": uses_facility_art,
		"combat_art_mapping_green": (
			domain in ["monster", "military"]
			and descriptor_error.is_empty()
			and art != null
			and art == expected_art
			and art_path == mapped_path
			and not uses_facility_art
			and not mapped_path.is_empty()
		),
	}


func _refresh_planet_presentation() -> void:
	super._refresh_planet_presentation()
	_sync_public_owner_visuals_to_planet()
	call_deferred("_sync_combat_map_projection")


func _connect_planet_board_tabletop_signals() -> void:
	if not is_instance_valid(_planet_board):
		return
	if _planet_board.has_signal("fullscreen_hand_card_selected"):
		var cb := Callable(self, "_on_fullscreen_hand_card_selected")
		if not _planet_board.is_connected("fullscreen_hand_card_selected", cb):
			_planet_board.connect("fullscreen_hand_card_selected", cb)
	if _planet_board.has_signal("fullscreen_confirm_requested"):
		var confirm_cb := Callable(self, "_confirm_current_action")
		if not _planet_board.is_connected("fullscreen_confirm_requested", confirm_cb):
			_planet_board.connect("fullscreen_confirm_requested", confirm_cb)
	if _planet_board.has_signal("fullscreen_cancel_requested"):
		var cancel_cb := Callable(self, "_cancel_current_action")
		if not _planet_board.is_connected("fullscreen_cancel_requested", cancel_cb):
			_planet_board.connect("fullscreen_cancel_requested", cancel_cb)
	if _planet_board.has_signal("fullscreen_changed"):
		var fs_cb := Callable(self, "_on_planet_fullscreen_toggled")
		if not _planet_board.is_connected("fullscreen_changed", fs_cb):
			_planet_board.connect("fullscreen_changed", fs_cb)
	if _planet_board.has_signal("planet_card_dropped_on_region"):
		var drop_cb := Callable(self, "_on_planet_card_dropped_on_region")
		if not _planet_board.is_connected("planet_card_dropped_on_region", drop_cb):
			_planet_board.connect("planet_card_dropped_on_region", drop_cb)
	if _planet_board.has_signal("fullscreen_hand_card_drag_started"):
		var fs_drag_cb := Callable(self, "_start_planet_direct_card_drag")
		if not _planet_board.is_connected("fullscreen_hand_card_drag_started", fs_drag_cb):
			_planet_board.connect("fullscreen_hand_card_drag_started", fs_drag_cb)
	if _planet_board.has_signal("fullscreen_lock_requested"):
		var fl_cb := Callable(self, "_on_batch_lock_cta_pressed")
		if not _planet_board.is_connected("fullscreen_lock_requested", fl_cb):
			_planet_board.connect("fullscreen_lock_requested", fl_cb)
	if is_instance_valid(_planet_first_layout) and _planet_first_layout.has_method("queued_actions_rail"):
		var rail := _planet_first_layout.call("queued_actions_rail") as V076QueuedActionsSideRail
		if is_instance_valid(rail) and rail.has_signal("lock_batch_requested"):
			var ql_cb := Callable(self, "_on_batch_lock_cta_pressed")
			if not rail.is_connected("lock_batch_requested", ql_cb):
				rail.connect("lock_batch_requested", ql_cb)


func _on_planet_fullscreen_toggled(open: bool) -> void:
	if open:
		_sync_public_owner_visuals_to_planet()
		_sync_fullscreen_planet_operations()
	else:
		_refresh_hand()
		_update_current_action_panel()


func _on_fullscreen_hand_card_selected(card_payload: Dictionary) -> void:
	if card_payload.is_empty():
		return
	_activate_hand_card(card_payload, false)
	_sync_fullscreen_planet_operations()


func _sync_public_owner_visuals_to_planet() -> void:
	if not is_instance_valid(_planet_board) or not _planet_board.has_method("set_public_owner_visuals"):
		return
	var roster := _v075_snapshot.get("roster", _snapshot.get("roster", [])) as Array
	if roster.is_empty():
		return
	var owner_map := PlayerIdentityVisuals.build_public_roster_map(roster, Callable(self, "_standard_roster_display_alias"))
	_planet_board.call("set_public_owner_visuals", owner_map)
	for row_v in roster:
		if row_v is Dictionary and bool((row_v as Dictionary).get("is_local_player", false)):
			_local_avatar_seat_index = int((row_v as Dictionary).get("public_order_index", 0))
			break
	_refresh_local_commander_avatar_dock()


func _ensure_local_commander_avatar_dock() -> void:
	if is_instance_valid(_local_avatar_dock_panel):
		return
	var dock_body := get_node_or_null("RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody") as HBoxContainer
	if not is_instance_valid(dock_body):
		return
	_local_avatar_dock_panel = PanelContainer.new()
	_local_avatar_dock_panel.name = "LocalCommanderAvatarDock"
	_local_avatar_dock_panel.custom_minimum_size = Vector2(72.0, 96.0)
	_local_avatar_dock_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_local_avatar_dock_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_local_avatar_dock_panel.visible = false
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 3)
	_local_avatar_dock_panel.add_child(vbox)
	var portrait := TextureRect.new()
	portrait.name = "LocalCommanderPortrait"
	portrait.custom_minimum_size = Vector2(56.0, 56.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = PlayerIdentityVisuals.local_avatar_texture()
	vbox.add_child(portrait)
	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 3)
	vbox.add_child(badge_row)
	_local_avatar_dock_emblem = Control.new()
	_local_avatar_dock_emblem.name = "LocalCommanderEmblem"
	_local_avatar_dock_emblem.custom_minimum_size = Vector2(14.0, 14.0)
	_local_avatar_dock_emblem.draw.connect(func() -> void:
		var vis := PlayerIdentityVisuals.seat_visual(_local_avatar_seat_index)
		PlayerIdentityVisuals.draw_emblem_badge(_local_avatar_dock_emblem, _local_avatar_dock_emblem.size * 0.5, 6.0, vis)
	)
	badge_row.add_child(_local_avatar_dock_emblem)
	_local_avatar_dock_badge = Label.new()
	_local_avatar_dock_badge.name = "LocalCommanderYouBadge"
	_local_avatar_dock_badge.add_theme_font_size_override("font_size", 11)
	_local_avatar_dock_badge.add_theme_color_override("font_color", Color("#fef3c7"))
	_local_avatar_dock_badge.text = tr("我", &"player_roster")
	badge_row.add_child(_local_avatar_dock_badge)
	dock_body.add_child(_local_avatar_dock_panel)
	dock_body.move_child(_local_avatar_dock_panel, 0)
	_refresh_local_commander_avatar_dock()


func _refresh_local_commander_avatar_dock() -> void:
	if not is_instance_valid(_local_avatar_dock_panel):
		return
	var show_avatar := _is_player_table_active()
	_local_avatar_dock_panel.visible = show_avatar
	if not show_avatar:
		return
	var vis := PlayerIdentityVisuals.seat_visual(_local_avatar_seat_index)
	var seat_col := vis.get("color", Color("#38bdf8")) as Color
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#081527", 0.96).lerp(seat_col, 0.14)
	style.border_color = seat_col
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 5.0
	style.content_margin_right = 5.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	_local_avatar_dock_panel.add_theme_stylebox_override("panel", style)
	if is_instance_valid(_local_avatar_dock_badge):
		_local_avatar_dock_badge.text = tr("我", &"player_roster")
	if is_instance_valid(_local_avatar_dock_emblem):
		_local_avatar_dock_emblem.queue_redraw()
	var quotes := _v075_snapshot.get("v076_own_track_purchase_quotes", {}) as Dictionary
	var cash_val: Variant = quotes.get("credits_remaining", null)
	var cash_str := (tr("现金：¥%d") % int(cash_val)) if cash_val is int else ""
	_local_avatar_dock_panel.tooltip_text = tr("你（当前席位）") + (("\n" + cash_str) if not cash_str.is_empty() else "") + "\n" + tr("仅用于标识本席与公开建筑归属，不附加到匿名行动。")


func _sync_queued_actions_side_rail(entries: Array, phase: String) -> void:
	if not is_instance_valid(_planet_first_layout) or not _planet_first_layout.has_method("queued_actions_rail"):
		return
	var rail := _planet_first_layout.call("queued_actions_rail") as V076QueuedActionsSideRail
	if not is_instance_valid(rail):
		return
	_sync_batch_lock_cta_and_stepper()
	var combined: Array = []
	var seen_ids := {}
	var viewer_id := str(_v075_snapshot.get("viewer_id", _viewer_player_id))
	var sub_locked := bool(_v075_snapshot.get("submission_locked", _snapshot.get("submission_locked", false)))
	var active_ids := _active_region_ids()
	var escrow_by_id := {}
	var dbg_facts := ((_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary)
	for esc_v in dbg_facts.get("committed_escrow", []) as Array:
		if esc_v is Dictionary:
			escrow_by_id[str((esc_v as Dictionary).get("instance_id", ""))] = esc_v
	var own_added_count := 0
	for q_v in _v075_snapshot.get("queued_actions", []) as Array:
		if not (q_v is Dictionary):
			continue
		var q := q_v as Dictionary
		var q_actor := str(q.get("actor_id", ""))
		if not viewer_id.is_empty() and not q_actor.is_empty() and q_actor != viewer_id:
			continue
		var act_id := str(q.get("action_id", ""))
		var qid := "own:%s" % (act_id if not act_id.is_empty() else str(q.get("card_instance_id", own_added_count)))
		if seen_ids.has(qid):
			continue
		seen_ids[qid] = true
		own_added_count += 1
		var cid := str(q.get("card_instance_id", ""))
		var esc := escrow_by_id.get(cid, {}) as Dictionary
		var def_id := str(q.get("card_definition_id", esc.get("card_definition_id", esc.get("definition_id", ""))))
		var card_lbl: String
		if q.get("action_domain") == "commodity" or def_id.begins_with("commodity."):
			card_lbl = _owned_standard_install_label(q)
		else:
			card_lbl = tr(str(_general_card_face_data(esc).get("name", _card_type_label(def_id)))) if not esc.is_empty() else tr(_card_type_label(def_id))
		if card_lbl.strip_edges().is_empty():
			card_lbl = tr("你的行动")
		var rid := str(q.get("target_region_id", ""))
		var dist_idx := active_ids.find(rid) if not rid.is_empty() else -1
		var tgt_lbl := (tr("区域 %02d") % (dist_idx + 1)) if dist_idx >= 0 else (_public_map_region_name(rid) if not rid.is_empty() else tr("已绑定目标"))
		combined.append({
			"id": qid,
			"action_id": act_id,
			"district_index": dist_idx,
			"can_cancel": (phase == "submission" and not sub_locked and not act_id.is_empty()),
			"lane": "next",
			"state": "QUEUED",
			"owner_hint": "你",
			"viewer_owned": true,
			"label": card_lbl,
			"detail": tgt_lbl,
		})
	for row_v in entries:
		if not (row_v is Dictionary):
			continue
		var row := (row_v as Dictionary).duplicate(true)
		var oh := str(row.get("owner_hint", "")).strip_edges()
		var is_dup_own := own_added_count > 0 and phase == "submission" and (oh == "你" or oh == "You" or bool(row.get("viewer_owned", false)))
		if is_dup_own:
			continue
		var eid := str(row.get("id", ""))
		if not eid.is_empty() and seen_ids.has(eid):
			continue
		if not eid.is_empty():
			seen_ids[eid] = true
		combined.append(row)
	if own_added_count == 0:
		for local_v in _local_public_feedback:
			if not (local_v is Dictionary):
				continue
			var local := local_v as Dictionary
			var st := str(local.get("status_label", ""))
			if st not in ["SUBMITTED", "QUEUED", "RESOLVING"]:
				continue
			var lid := "local:%s" % str(local.get("public_receipt_identity", ""))
			if seen_ids.has(lid):
				continue
			seen_ids[lid] = true
			var frid := str(local.get("feed_region_id", ""))
			var fdist := active_ids.find(frid) if not frid.is_empty() else -1
			combined.append({
				"id": lid,
				"district_index": fdist,
				"lane": "active" if st == "RESOLVING" else "next",
				"state": st,
				"owner_hint": "你",
				"viewer_owned": true,
				"label": str(local.get("subject_label", tr("你的行动"))),
				"detail": str(local.get("target_label", tr("等待执行"))),
			})
	rail.apply_queue_projection(combined, phase)


func _on_combat_flank_occupancy_changed(active: bool) -> void:
	if not is_instance_valid(_planet_first_layout) or not _planet_first_layout.has_method("queued_actions_rail"):
		return
	var rail := _planet_first_layout.call("queued_actions_rail") as V076QueuedActionsSideRail
	if is_instance_valid(rail):
		rail.set_combat_flank_busy(active)
		_planet_first_layout.call("request_layout")


func _latest_own_sale(snapshot: Dictionary) -> Dictionary:
	if _chapter_table or _viewer_player_id.is_empty() or snapshot.get("viewer_id") != _viewer_player_id \
			or str(snapshot.get("match_id", "")).is_empty() or snapshot.get("match_id") != _v075_snapshot.get("match_id"):
		return {}
	var quotes: Dictionary = snapshot.get("v076_own_track_purchase_quotes", {})
	var sales: Array = snapshot.get("standard_goods_own_sales", [])
	if quotes.get("viewer_id") != _viewer_player_id or quotes.get("schema_version") != "v076.own_track_purchase_quotes.v1" or sales.is_empty() or not sales.back() is Dictionary:
		return {}
	var sale: Dictionary = sales.back()
	var product := str(sale.get("product_id", ""))
	var catalog: Dictionary = snapshot.get("standard_trade_public", {}).get("public_market_snapshot", {}).get("quotes_by_product", {}).get(product, {})
	if product.is_empty() or str(sale.get("receipt_id", "")).is_empty() or catalog.get("product_id") != product or catalog.get("commodity_id") != sale.get("commodity_id"):
		return {}
	var units: Variant = sale.get("units")
	var price: Variant = sale.get("unit_price_cents")
	var gross: Variant = sale.get("gross_cents")
	if not units is int or units <= 0 or not price is int or price <= 0 or not gross is int or gross != units * price:
		return {}
	var districts: Dictionary = snapshot.get("map_player_projection", {}).get("region_popup_by_id", {})
	var from_number := _public_region_number(str(districts.get(sale.get("from_region_id"), {}).get("display_name", "")))
	var to_number := _public_region_number(str(districts.get(sale.get("to_region_id"), {}).get("display_name", "")))
	if from_number.is_empty() or to_number.is_empty():
		return {}
	return {
		"amount": tr("我的最近成交 · +$%d.%02d", &"fullscreen_wallet") % [int(gross) / 100, int(gross) % 100],
		"goods": tr("%s · %d 件 × $%d.%02d", &"fullscreen_wallet") % [tr(product, &"deck_zones"), units, int(price) / 100, int(price) % 100],
		"route": "%s → %s" % [tr("区域 %02d") % from_number.to_int(), tr("区域 %02d") % to_number.to_int()],
	}


func _fullscreen_account(snapshot: Dictionary) -> Dictionary:
	if _viewer_player_id.is_empty() or snapshot.get("viewer_id") != _viewer_player_id:
		return {}
	var account := {}
	var quote: Dictionary = snapshot.get("v076_own_track_purchase_quotes", {})
	if quote.get("viewer_id") == _viewer_player_id and quote.get("schema_version") == "v076.own_track_purchase_quotes.v1":
		var credits: Variant = quote.get("credits_remaining")
		var remainder: Variant = quote.get("remainder_cents", 0)
		if credits is int and credits >= 0 and remainder is int and remainder >= 0 and remainder < 100:
			var amount := "%d.%02d" % [credits, remainder] if remainder > 0 else str(credits)
			account["cash"] = tr("现金 %s", &"fullscreen_wallet") % amount
			account["latest_sale"] = _latest_own_sale(snapshot)
			account["cash_hint"] = tr("可用信用点 %d，商品售出余分 %d 分（满 100 分进 1 信用点）。", &"standard_install") % [credits, remainder]
	var projection: Dictionary = snapshot.get("six_color_assets", {})
	if projection.get("viewer_id") != _viewer_player_id:
		return account
	var available: Dictionary = projection.get("own_available_assets", {})
	var rows: Array[Dictionary] = []
	for industry: String in COLORS:
		var quantity: Variant = available.get(industry)
		if not quantity is int or quantity < 0:
			return account
		rows.append({"text": "%s   %d" % [V074VirtualizedTargetRail.industry_name(industry), quantity], "icon": _texture(ICON_PATHS[industry])})
	account["industries"] = rows
	return account


func _sync_fullscreen_planet_operations() -> void:
	if not is_instance_valid(_planet_board) or not _planet_board.has_method("sync_fullscreen_operations"):
		return
	var facts := ((_v075_snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary)
	var hand_entries: Array = []
	for card_v in facts.get("hand", []) as Array:
		if not (card_v is Dictionary):
			continue
		var payload := (card_v as Dictionary).duplicate(true)
		var iid := str(payload.get("instance_id", ""))
		if _pending_public_card_instance_ids.has(iid):
			continue
		payload["authority_zone"] = "general_hand"
		payload["projection_role"] = "private_hand_card"
		hand_entries.append({
			"payload": payload,
			"face_data": _general_card_face_data(payload),
		})
	var account := _fullscreen_account(_v075_snapshot)
	var own_queued := _own_queued_action_count()
	var phase_now := str(_v075_snapshot.get("phase", _snapshot.get("phase", "idle")))
	var sub_locked := bool(_v075_snapshot.get("submission_locked", _snapshot.get("submission_locked", false)))
	var can_lock_now := phase_now == "submission" and not sub_locked
	var fs_lock_lbl := (tr("锁定结算(%d)") % own_queued) if own_queued > 0 else (tr("✓已锁定") if sub_locked else tr("结束本轮"))
	_last_fullscreen_turn_state = _fullscreen_turn_state()
	_planet_board.call("sync_fullscreen_operations", {
		"timer_text": _fullscreen_clock_caption,
		"account": account,
		"local_seat_index": _local_avatar_seat_index,
		"hand_cards": hand_entries,
		"selected_card_id": _selected_card_id,
		"action_title": _current_action_title.text if is_instance_valid(_current_action_title) else "",
		"action_detail": _current_action_details.text if is_instance_valid(_current_action_details) else "",
		"action_reason": _current_action_reason.text if is_instance_valid(_current_action_reason) else "",
		"confirm_label": _current_action_confirm_button.text if is_instance_valid(_current_action_confirm_button) else tr("确认出牌"),
		"can_confirm": is_instance_valid(_current_action_confirm_button) and not _current_action_confirm_button.disabled and _current_action_mode in ["card_play", "military", "commodity_install"],
		"can_cancel": is_instance_valid(_current_action_cancel_button) and not _current_action_cancel_button.disabled,
		"submission_pending": _action_submission_pending,
		"own_queued_count": own_queued,
		"can_lock": can_lock_now,
		"lock_label": fs_lock_lbl,
	})


func _own_queued_action_count() -> int:
	var viewer_id := str(_v075_snapshot.get("viewer_id", _viewer_player_id))
	var live_q := 0
	for q_v in _v075_snapshot.get("queued_actions", []) as Array:
		if not (q_v is Dictionary):
			continue
		var q_actor := str((q_v as Dictionary).get("actor_id", ""))
		if viewer_id.is_empty() or q_actor.is_empty() or q_actor == viewer_id:
			live_q += 1
	if live_q > 0:
		return live_q
	var own_arr := _v075_snapshot.get("own_queued_actions", []) as Array
	if not own_arr.is_empty():
		return own_arr.size()
	var count := 0
	for row_v in _local_public_feedback:
		if row_v is Dictionary and str((row_v as Dictionary).get("status_label", "")) in ["SUBMITTED", "QUEUED", "RESOLVING"]:
			count += 1
	return count


func _emit_tabletop_audio(event_id: String, source_tag: String) -> void:
	if is_instance_valid(_commercial_audio_presentation_host) and _commercial_audio_presentation_host.has_method("emit_presentation_event"):
		_commercial_audio_presentation_host.call("emit_presentation_event", event_id, {"source": source_tag})


func _on_batch_lock_cta_pressed() -> void:
	var phase := str(_v075_snapshot.get("phase", _snapshot.get("phase", "idle")))
	if phase == "maintenance":
		if is_instance_valid(_finish_button) and not _finish_button.disabled:
			_emit_tabletop_audio("ui.confirm", "batch_maintenance_cta")
			_emit_intent("maintenance.finish")
	elif phase == "submission":
		if is_instance_valid(_lock_button) and not _lock_button.disabled:
			_emit_tabletop_audio("card.lock", "batch_lock_cta")
			_emit_intent("submission.lock")


func _sync_batch_lock_cta_and_stepper() -> void:
	var phase := str(_v075_snapshot.get("phase", _snapshot.get("phase", "idle")))
	var sub_locked := bool(_v075_snapshot.get("submission_locked", _snapshot.get("submission_locked", false)))
	if (phase != "submission" or sub_locked) and is_instance_valid(_planet_board):
		if _planet_board.has_method("clear_hover_card_legal_preview"):
			_planet_board.call("clear_hover_card_legal_preview")
		if _planet_board.has_method("clear_queue_preview_target"):
			_planet_board.call("clear_queue_preview_target")
	var own_queued := _own_queued_action_count()
	var can_maint := phase == "maintenance" and is_instance_valid(_finish_button) and not _finish_button.disabled
	if is_instance_valid(_lock_button):
		if phase == "submission" and not sub_locked:
			_lock_button.text = (tr("锁定并结算（已排 %d 张）") % own_queued) if own_queued > 0 else tr("结束本轮（空过）")
			_lock_button.tooltip_text = tr("本轮可连续排多张牌，全部排完后点一次「锁定并结算」同步执行。")
			var lstyle := StyleBoxFlat.new()
			lstyle.set_corner_radius_all(6)
			lstyle.content_margin_left = 10.0
			lstyle.content_margin_right = 10.0
			lstyle.content_margin_top = 4.0
			lstyle.content_margin_bottom = 4.0
			if own_queued > 0:
				lstyle.bg_color = Color("#4a3208", 0.98)
				lstyle.border_color = Color("#facc15", 0.98)
				lstyle.set_border_width_all(2)
				_lock_button.add_theme_color_override("font_color", Color("#fef9c3"))
			else:
				lstyle.bg_color = Color("#132238", 0.94)
				lstyle.border_color = Color("#4b6a8d", 0.80)
				lstyle.set_border_width_all(1)
				_lock_button.add_theme_color_override("font_color", Color("#e2e8f0"))
			_lock_button.add_theme_stylebox_override("normal", lstyle)
		elif sub_locked:
			_lock_button.text = tr("✓ 已锁定（%d 张）") % own_queued
		else:
			_lock_button.text = tr("锁定提交")
	if is_instance_valid(_phase_label) and _is_player_table_active():
		if phase == "submission":
			if sub_locked:
				_phase_label.text = tr("①排牌✓ → ②等待结算 → ③维护")
			else:
				_phase_label.text = tr("①排牌(%d张) → ②锁定 → ③维护") % own_queued
		elif phase == "resolving":
			_phase_label.text = tr("①排牌✓ → ②同步结算 → ③维护")
		elif phase == "maintenance":
			_phase_label.text = tr("①排牌✓ → ②结算✓ → ③维护")
		_phase_label.tooltip_text = tr("本轮可连续排多张牌，全部排完后点一次「锁定并结算」同步执行。")
	if is_instance_valid(_planet_first_layout) and _planet_first_layout.has_method("queued_actions_rail"):
		var rail := _planet_first_layout.call("queued_actions_rail") as V076QueuedActionsSideRail
		if is_instance_valid(rail):
			if is_instance_valid(_coach_marks) and _coach_marks.get("_anchors") is Dictionary:
				var ca := _coach_marks.get("_anchors") as Dictionary
				if ca.get("queue_rail") != rail:
					ca["queue_rail"] = rail
			var ql_cb := Callable(self, "_on_batch_lock_cta_pressed")
			if rail.has_signal("lock_batch_requested") and not rail.is_connected("lock_batch_requested", ql_cb):
				rail.connect("lock_batch_requested", ql_cb)
			var qh_cb := Callable(self, "_on_queue_rail_row_hovered")
			if rail.has_signal("queue_row_hovered") and not rail.is_connected("queue_row_hovered", qh_cb):
				rail.connect("queue_row_hovered", qh_cb)
			var qu_cb := Callable(self, "_on_queue_rail_row_unhovered")
			if rail.has_signal("queue_row_unhovered") and not rail.is_connected("queue_row_unhovered", qu_cb):
				rail.connect("queue_row_unhovered", qu_cb)
			var qc_cb := Callable(self, "_on_queue_rail_row_cancel_requested")
			if rail.has_signal("queue_row_cancel_requested") and not rail.is_connected("queue_row_cancel_requested", qc_cb):
				rail.connect("queue_row_cancel_requested", qc_cb)
			rail.update_batch_lock_state(phase, own_queued, sub_locked, can_maint)


func _on_queue_rail_row_hovered(district_index: int, badge_text: String) -> void:
	if district_index < 0 or not is_instance_valid(_planet_board):
		return
	if _planet_board.has_method("set_queue_preview_target"):
		_planet_board.call("set_queue_preview_target", district_index, badge_text, Color("#38bdf8"))


func _on_queue_rail_row_unhovered() -> void:
	if is_instance_valid(_planet_board) and _planet_board.has_method("clear_queue_preview_target"):
		_planet_board.call("clear_queue_preview_target")


func _on_queue_rail_row_cancel_requested(action_id: String) -> void:
	if action_id.is_empty() or _v076_screen_steps_blocks_input() or _action_submission_pending:
		return
	if str(_v075_snapshot.get("phase", "")) != "submission" or bool(_v075_snapshot.get("submission_locked", false)):
		return
	_on_queue_rail_row_unhovered()
	_emit_tabletop_audio("ui.cancel", "queue_row_undo_" + action_id)
	_emit_intent("queue.remove", {"action_id": action_id})


func _start_planet_direct_card_drag(payload: Dictionary) -> void:
	var instance_id := str(payload.get("instance_id", ""))
	if instance_id.is_empty():
		return
	var def_id := str(payload.get("card_definition_id", payload.get("definition_id", "")))
	var face_data := _general_card_face_data(payload)
	var card_title := tr(str(face_data.get("name", _card_type_label(def_id))))
	var color_id := str(payload.get("primary_color", "energy"))
	var accent: Color = COLOR_VALUES.get(color_id, Color("#f5cd61"))
	var legal_region_ids := {}
	for opt_v in _v075_snapshot.get("legal_actions", []) as Array:
		if not (opt_v is Dictionary):
			continue
		var opt := opt_v as Dictionary
		if str(opt.get("card_instance_id", "")) == instance_id:
			var rid := str(opt.get("target_region_id", ""))
			if not rid.is_empty():
				legal_region_ids[rid] = true
	for mil_opt in _military_options_for_card(instance_id):
		var mrid := str(mil_opt.get("target_region_id", ""))
		if not mrid.is_empty():
			legal_region_ids[mrid] = true
	var active_ids := _active_region_ids()
	var legal_indices: Array = []
	var region_names: Dictionary = {}
	for i in range(active_ids.size()):
		var rid := str(active_ids[i])
		var rname := _public_map_region_name(rid)
		if rname.is_empty():
			rname = tr("区域 %02d") % (i + 1)
		region_names[i] = rname
		if legal_region_ids.has(rid):
			legal_indices.append(i)
	_emit_tabletop_audio("card.drag_start", "planet_direct_drag")
	_planet_board.call("begin_card_drag", payload, legal_indices, region_names, card_title, accent)


func _on_planet_card_dropped_on_region(card_payload: Dictionary, district_index: int) -> void:
	if card_payload.is_empty() or _v076_screen_steps_blocks_input() or _action_submission_pending:
		return
	var active_ids := _active_region_ids()
	if district_index < 0 or district_index >= active_ids.size():
		_emit_tabletop_audio("ui.cancel", "planet_drop_outside")
		_show_toast(tr("请将卡牌拖到星球上的高亮地区再松开。"), false)
		return
	var region_id := str(active_ids[district_index])
	_activate_hand_card(card_payload, false)
	if _selected_card_id.is_empty():
		return
	var legal := _legal_option_for_selected(region_id)
	var mil_match := false
	if legal.is_empty():
		for mil_opt in _military_options_for_card(_selected_card_id):
			if str(mil_opt.get("target_region_id", "")) == region_id:
				mil_match = true
				break
	if legal.is_empty() and not mil_match:
		var rname := _public_map_region_name(region_id)
		if rname.is_empty():
			rname = tr("区域 %02d") % (district_index + 1)
		var err_msg := tr("这张牌不能放在%s，请拖到高亮地区。") % rname
		_emit_tabletop_audio("ui.cancel", "planet_drop_illegal")
		_show_toast(err_msg, false)
		if is_instance_valid(_planet_board) and _planet_board.has_method("show_fullscreen_feedback") and bool(_planet_board.call("is_fullscreen_open")):
			_planet_board.call("show_fullscreen_feedback", err_msg, false)
		return
	# Bind the region cleanly via existing authoritative route
	_handle_region_selection(region_id, "planet_map")
	# If unambiguous single action across ANY domain (facility, single-target military/monster/interaction/supply) and Confirm is ready, auto-queue on drop!
	var can_auto_queue := (
		not _region_popup.visible
		and is_instance_valid(_current_action_confirm_button)
		and not _current_action_confirm_button.disabled
		and (not _pending_confirm_binding.is_empty() or _current_action_mode in ["military", "card_play"])
	)
	if can_auto_queue:
		_confirm_current_action()
		_emit_tabletop_audio("card.drop", "planet_drop_queued")
		var ok_msg := tr("已排入本轮队列！可继续拖牌出牌，排完点「锁定并结算」。")
		_show_toast(ok_msg, true)
		if is_instance_valid(_planet_board) and _planet_board.has_method("show_fullscreen_feedback") and bool(_planet_board.call("is_fullscreen_open")):
			_planet_board.call("show_fullscreen_feedback", ok_msg, true)
		_sync_batch_lock_cta_and_stepper()
	else:
		_emit_tabletop_audio("card.select", "planet_drop_staged")
		var stage_msg := tr("已选定目标地区，请确认行动模式或点「确认」。")
		_show_toast(stage_msg, true)
		if is_instance_valid(_planet_board) and _planet_board.has_method("show_fullscreen_feedback") and bool(_planet_board.call("is_fullscreen_open")):
			_planet_board.call("show_fullscreen_feedback", stage_msg, true)


func _combat_map_view() -> Control:
	if not is_instance_valid(_planet_board):
		return null
	var map_view_variant: Variant = _planet_board.call(
		"get_embedded_map_view"
	)
	return (
		map_view_variant as Control
		if map_view_variant is Control
		else null
	)


func _sync_combat_map_projection() -> bool:
	var total_started: int = Time.get_ticks_usec()
	var result: bool = _v076_combat_map_sync_body()
	_record_v076_projection_section("v075_combat_map_sync_total", Time.get_ticks_usec() - total_started)
	return result


func _v076_combat_map_sync_body() -> bool:
	var prepare_started: int = Time.get_ticks_usec()
	var map_view := _combat_map_view()
	if not is_instance_valid(map_view) or not map_view.has_method("set_map"):
		return false
	var districts := _combat_array(map_view.get("districts"))
	var palette := _combat_array(map_view.get("palette"))
	if districts.is_empty() or palette.size() != districts.size():
		return false
	var centers := _combat_region_centers(districts)
	if centers.is_empty():
		return false

	var base_markers := _without_v075_combat_rows(
		map_view.get("auto_monster_markers")
	)
	var markers := base_markers.duplicate(true)
	markers.append_array(_combat_monster_markers(centers))

	var base_trails := _without_v075_combat_rows(
		map_view.get("movement_trails")
	)
	var base_effects := _without_v075_combat_rows(
		map_view.get("map_event_effects")
	)
	var base_callouts := _without_v075_combat_rows(
		map_view.get("action_callouts")
	)
	var trails := base_trails.duplicate(true)
	var effects := base_effects.duplicate(true)
	var callouts := base_callouts.duplicate(true)
	for cue in _combat_map_cues:
		_append_combat_cue_layers(
			cue,
			centers,
			trails,
			effects,
			callouts
		)

	_record_v076_projection_section("v075_combat_map_sync_prepare", Time.get_ticks_usec() - prepare_started)
	var signature_started: int = Time.get_ticks_usec()
	var sync_signature := _combat_sync_signature({
		"districts": districts,
		"markers": markers,
		"trails": trails,
		"effects": effects,
		"callouts": callouts,
	})
	_record_v076_projection_section("v075_combat_map_sync_signature", Time.get_ticks_usec() - signature_started)
	if sync_signature == _combat_map_last_sync_signature:
		return true
	_combat_map_last_sync_signature = sync_signature
	_combat_map_marker_count = markers.size() - base_markers.size()
	_combat_map_trail_count = trails.size() - base_trails.size()
	_combat_map_effect_count = effects.size() - base_effects.size()
	_combat_map_callout_count = callouts.size() - base_callouts.size()
	var setter_started: int = Time.get_ticks_usec()
	map_view.call(
		"set_map",
		districts,
		float(map_view.get("map_width_m")),
		float(map_view.get("map_height_m")),
		int(map_view.get("selected_district")),
		palette,
		trails,
		callouts,
		effects,
		markers,
		_combat_array(map_view.get("city_markers")),
		_combat_array(map_view.get("trade_route_markers")),
		str(map_view.get("trade_product")),
		str(map_view.get("visual_layer_focus"))
	)
	_record_v076_projection_section("v075_combat_map_sync_set_map", Time.get_ticks_usec() - setter_started)
	_combat_map_projection_apply_count += 1
	return true


func _combat_sync_signature(value: Variant) -> String:
	if value is Dictionary:
		var dictionary := value as Dictionary
		var keys: Array[String] = []
		for key_variant in dictionary.keys():
			keys.append(str(key_variant))
		keys.sort()
		var fields: Array[String] = []
		for key in keys:
			fields.append(
				"%s:%s" % [
					JSON.stringify(key),
					_combat_sync_signature(dictionary.get(key)),
				]
			)
		return "{%s}" % ",".join(fields)
	if value is Array:
		var items: Array[String] = []
		for item in value as Array:
			items.append(_combat_sync_signature(item))
		return "[%s]" % ",".join(items)
	return JSON.stringify(value)


func _combat_array(value: Variant) -> Array:
	return (
		(value as Array).duplicate(true)
		if value is Array
		else []
	)


func _without_v075_combat_rows(value: Variant) -> Array:
	var rows: Array = []
	if not (value is Array):
		return rows
	for row_variant in value as Array:
		if (
			row_variant is Dictionary
			and bool(
				(row_variant as Dictionary).get(
					"v075_combat_presentation",
					false
				)
			)
		):
			continue
		rows.append(
			(row_variant as Dictionary).duplicate(true)
			if row_variant is Dictionary
			else row_variant
		)
	return rows


func _combat_region_centers(districts: Array) -> Dictionary:
	var centers := {}
	for district_variant in districts:
		if not (district_variant is Dictionary):
			continue
		var district := district_variant as Dictionary
		var region_id := str(district.get("region_id", ""))
		var center_variant: Variant = district.get("center")
		if region_id.is_empty() or not (center_variant is Vector2):
			continue
		centers[region_id] = center_variant
	return centers


func _combat_monster_markers(centers: Dictionary) -> Array:
	var markers: Array = []
	for source_variant in _combat_projection.get(
		"public_monsters",
		[]
	) as Array:
		if not (source_variant is Dictionary):
			continue
		var source := source_variant as Dictionary
		var region_id := str(source.get("region_id", ""))
		if region_id.is_empty() or not centers.has(region_id):
			continue
		var color_id := str(
			source.get("preferred_industry_color", "")
		)
		var accent := _combat_map_color(color_id)
		var display_name := str(
			source.get(
				"display_name",
				source.get("monster_family_id", "怪兽")
			)
		)
		markers.append({
			"v075_combat_presentation": true,
			"source_instance_id": str(
				source.get("source_instance_id", "")
			),
			"owner_player_id": str(
				source.get("owner_player_id", "")
			),
			"position": centers.get(region_id),
			"name": display_name,
			"label": "L%d" % int(source.get("rank", 1)),
			"glyph": "M",
			"display_subtitle": (
				tr("HP %d/%d · 护甲 %d · 偏好%s")
				% [
					int(source.get("hp", 0)),
					int(source.get("max_hp", 0)),
					int(source.get("armor", 0)),
					tr(_combat_color_label(color_id)),
				]
			),
			"color": accent,
			"secondary": accent.lightened(0.28),
			"model_asset_key": str(
				source.get("model_asset_key", "")
			),
			"status": str(source.get("status", "active")),
			"region_id": region_id,
		})
	return markers


func _append_combat_cue_layers(
	cue: Dictionary,
	centers: Dictionary,
	trails: Array,
	effects: Array,
	callouts: Array
) -> void:
	var event_kind := str(cue.get("event_kind", ""))
	var payload := cue.get("public_payload", {}) as Dictionary
	var accent := _combat_map_cue_color(event_kind, payload)
	var target_region_id := _combat_cue_target_region(payload)
	var itinerary := ""
	var ground_visits: Array = []
	var suppress_military_impact: bool = event_kind in ["military_region_assault", "military_monster_assault"] and (
		payload.get("outcome") == "fizzled" or V075CombatPresentationConsumer.observed_damage(payload) <= 0
	)
	if event_kind == "monster_moved":
		var profile := str(payload.get("movement_profile", ""))
		var path := payload.get("ordered_region_path", []) as Array
		# Flight follows the published route. Teleportation reveals arrival only.
		if profile not in ["ground_trample", "flying_no_trample"]:
			path = []
		if profile == "ground_trample" and payload.get("distance_milli_arc", -1) != 0:
			ground_visits = path
		if path.size() >= 2:
			itinerary = _combat_region_itinerary(path)
		for index in range(maxi(0, path.size() - 1)):
			var from_region_id := str(path[index])
			var to_region_id := str(path[index + 1])
			if (
				not centers.has(from_region_id)
				or not centers.has(to_region_id)
			):
				continue
			trails.append({
				"v075_combat_presentation": true,
				"from": centers.get(from_region_id),
				"to": centers.get(to_region_id),
				"label": _combat_map_cue_summary(event_kind, payload) if index == path.size() - 2 else "",
				"style": "monster_flight" if profile == "flying_no_trample" else "monster",
				"life": 6.0,
				"duration": 6.0,
				"color": accent,
				"source_region_id": from_region_id,
				"target_region_id": to_region_id,
			})
			if profile == "ground_trample":
				trails.back()["visits_only"] = true
	elif event_kind == "monster_trample_resolved":
		if payload.has("facility_damage_receipt_ids"):
			var regions: Dictionary = cue.get("map_damage_by_region", {})
			for region: String in regions:
				if not centers.has(region):
					continue
				var hits: Dictionary = regions[region]
				var amount := 0
				for delta: int in hits.values():
					amount += delta
				var effect := _trample_map_impact(region, centers[region], amount, accent)
				effect["movement_id"] = payload["movement_id"]
				effect["source_receipt_ids"] = hits.keys()
				effect["damage_amount"] = amount
				effects.append(effect)
				if is_instance_valid(_planet_board) and _planet_board.has_method("play_combat_impact_event"):
					_planet_board.call("play_combat_impact_event", {
						"receipt_id": "%s:%s" % [str(cue.get("source_receipt_id", payload.get("movement_id", ""))), region],
						"region_id": region,
						"event_kind": event_kind,
						"damage_amount": amount,
						"accent": accent,
					})
			# This receipt covers the entire movement. Its destination is not a damage allocation.
			return
		var dealt := V075CombatPresentationConsumer.observed_damage(payload)
		if dealt > 0 and centers.has(target_region_id):
			effects.append(_trample_map_impact(target_region_id, centers[target_region_id], dealt, accent))
			if is_instance_valid(_planet_board) and _planet_board.has_method("play_combat_impact_event"):
				_planet_board.call("play_combat_impact_event", {
					"receipt_id": str(cue.get("source_receipt_id", payload.get("presentation_receipt_id", ""))),
					"region_id": target_region_id,
					"event_kind": event_kind,
					"damage_amount": dealt,
					"accent": accent,
				})
	elif event_kind in [
		"monster_deployed",
		"monster_refreshed",
		"monster_upgraded",
		"monster_replaced",
		"monster_basic_attack",
		"monster_private_skill_resolved",
		"monster_damaged",
		"monster_downed",
		"monster_destroyed",
		"facility_combat_damaged",
		"armor_absorbed",
		"military_region_assault",
		"military_monster_assault",
	]:
		var public_miss: bool = event_kind == "monster_basic_attack" and (
			payload.get("outcome") == "fizzled" or payload.get("damage_amount") == 0
		)
		if centers.has(target_region_id) and not public_miss and not suppress_military_impact:
			effects.append({
				"v075_combat_presentation": true,
				"kind": (
					"beam"
					if event_kind in [
						"monster_basic_attack",
						"monster_private_skill_resolved",
					]
					else "impact"
				),
				"from": centers.get(
					str(payload.get("start_region_id", "")),
					centers.get(target_region_id)
				),
				"to": centers.get(target_region_id),
				"position": centers.get(target_region_id),
				"label": _combat_map_cue_summary(
					event_kind,
					payload
				),
				"life": 6.0,
				"duration": 6.0,
				"radius_m": 90.0,
				"motion_family": event_kind,
				"effect_layer": "combat",
				"color": accent,
				"region_id": target_region_id,
			})
			if is_instance_valid(_planet_board) and _planet_board.has_method("play_combat_impact_event"):
				_planet_board.call("play_combat_impact_event", {
					"receipt_id": str(cue.get("source_receipt_id", payload.get("presentation_receipt_id", ""))),
					"region_id": target_region_id,
					"event_kind": event_kind,
					"military_unit_kind": str(payload.get("military_unit_kind", payload.get("unit_kind", ""))),
					"damage_amount": V075CombatPresentationConsumer.observed_damage(payload),
					"accent": accent,
				})
	var summary := _combat_map_cue_summary(event_kind, payload)
	if summary.is_empty():
		return
	var callout := {
		"v075_combat_presentation": true,
		"title": summary if suppress_military_impact or not itinerary.is_empty() else _combat_map_cue_title(event_kind),
		"detail": "" if suppress_military_impact else (itinerary if not itinerary.is_empty() else summary),
		"show_itinerary": not itinerary.is_empty(),
		"life": 8.0,
		"duration": 8.0,
		"color": accent,
		"event_kind": event_kind,
		"region_id": target_region_id,
	}
	if not ground_visits.is_empty():
		callout["ground_region_visits"] = ground_visits.duplicate()
		callout["movement_id"] = str(payload.get("movement_id", cue.get("source_receipt_id", "")))
	callouts.append(callout)


func _combat_region_itinerary(path: Array) -> String:
	var names := PackedStringArray()
	for region_id: String in path:
		var display_name := _public_map_region_name(region_id)
		if not V074VirtualizedTargetRail.safe_public_name(display_name):
			return ""
		var number := _public_region_number(display_name)
		names.append(display_name if number.is_empty() else number)
	return " → ".join(names)


func _trample_map_impact(region: String, center: Vector2, amount: int, accent: Color) -> Dictionary:
	return {
		"v075_combat_presentation": true,
		"kind": "impact",
		"position": center,
		"label": tr("践踏 · %d 伤害", &"player_table") % amount,
		"life": 6.0,
		"duration": 6.0,
		"radius_m": 110.0,
		"motion_family": "monster_trample",
		"effect_layer": "combat",
		"color": accent,
		"region_id": region,
	}


func _combat_cue_target_region(payload: Dictionary) -> String:
	for field in [
		"region_id",
		"target_region_id",
		"destination_region_id",
		"start_region_id",
	]:
		var region_id := str(payload.get(field, ""))
		if not region_id.is_empty():
			return region_id
	var target_source_id := str(
		payload.get("target_monster_source_instance_id", "")
	)
	if target_source_id.is_empty():
		return ""
	for source_variant in _combat_projection.get(
		"public_monsters",
		[]
	) as Array:
		if not (source_variant is Dictionary):
			continue
		var source := source_variant as Dictionary
		if str(source.get("source_instance_id", "")) == target_source_id:
			return str(source.get("region_id", ""))
	return ""


func _combat_map_cue_title(event_kind: String) -> String:
	if event_kind == "monster_deployed":
		return tr("怪兽已部署", &"public_action_feed")
	if event_kind.begins_with("military_"):
		return _feed_term("军队")
	if event_kind == "facility_combat_damaged":
		return _feed_term("设施受损")
	if event_kind == "monster_trample_resolved":
		return _feed_term("怪兽践踏")
	return _feed_term("怪兽")


func _combat_map_cue_summary(
	event_kind: String,
	payload: Dictionary
) -> String:
	match event_kind:
		"monster_deployed":
			return _facility_public_target_name(_combat_cue_target_region(payload))
		"monster_refreshed":
			return _feed_term("同族牌恢复 %d%% 最大生命") % int(
				payload.get("refresh_percent", 0)
			)
		"monster_upgraded":
			return _feed_term("升级至 L%d，旧技能冷却保持") % int(
				payload.get("new_rank", payload.get("source_rank", 1))
			)
		"monster_replaced":
			return _feed_term("旧怪兽撤回，新怪兽部署")
		"monster_moved":
			match str(payload.get("movement_profile", "")):
				"ground_trample":
					return tr("地面移动", &"player_table")
				"flying_no_trample":
					return tr("飞越", &"player_table")
				"teleport_no_trample":
					return tr("瞬移抵达", &"player_table")
				_:
					return tr("怪兽抵达", &"player_table")
		"monster_trample_resolved":
			if payload.has("facility_damage_receipt_ids") or payload.get("public_trample_route", false):
				return tr("地面移动", &"player_table")
			var details := PackedStringArray()
			var region := _combat_cue_target_region(payload)
			if not region.is_empty():
				details.append(region)
			if payload.get("distance_milli_arc") is int:
				details.append(tr("路程 %d 毫弧", &"player_table") % int(payload.distance_milli_arc))
			var dealt := V075CombatPresentationConsumer.observed_damage(payload)
			if dealt > 0:
				details.append(tr("践踏 · %d 伤害", &"player_table") % dealt)
			elif dealt == 0:
				details.append(tr("未造成伤害"))
			else:
				details.append(tr("已通过", &"player_table"))
			return " · ".join(details)
		"monster_basic_attack":
			if payload.get("outcome") == "fizzled":
				return tr("目标失效")
			if payload.get("damage_amount") is int:
				var dealt := int(payload.damage_amount)
				if dealt == 0:
					return tr("未造成伤害")
				if dealt > 0:
					return tr("基础攻击 · %d 伤害", &"player_table") % dealt
			return tr("攻击已结算", &"player_table")
		"monster_private_skill_resolved":
			return _feed_term("私密技能公开效果已结算")
		"monster_damaged":
			return _feed_term("怪兽受到 %d 伤害") % int(
				payload.get("damage_amount", 0)
			)
		"monster_downed":
			return _feed_term("怪兽倒地")
		"monster_destroyed":
			return _feed_term("怪兽被摧毁")
		"military_region_assault", "military_monster_assault":
			if payload.get("outcome") == "fizzled":
				return _feed_term("行动未生效")
			var allocation := V075CombatPresentationConsumer.observed_damage(payload)
			if allocation < 0:
				return _feed_term("公开结果待确认")
			if allocation == 0:
				return tr("未造成伤害")
			if event_kind == "military_region_assault":
				return _feed_term("区域总伤害预算已分配")
			return _feed_term("锁定怪兽受到一次攻击")
		"military_withdrawn":
			return _feed_term("任务完成，军队撤离并进入弃牌池")
		"facility_combat_damaged":
			return tr("%s · %s设施受到战斗伤害") % [
				_combat_cue_target_region(payload),
				str(payload.get("facility_type", "")),
			]
		"armor_absorbed":
			return _feed_term("护甲吸收伤害")
	return ""


func _combat_map_cue_color(
	event_kind: String,
	payload: Dictionary
) -> Color:
	if event_kind.begins_with("military_"):
		return Color("#ef9a74")
	if event_kind == "facility_combat_damaged":
		return Color("#e4bd69")
	return _combat_map_color(
		str(payload.get("preferred_industry_color", ""))
	)


func _combat_map_color(color_id: String) -> Color:
	var value: Variant = COMBAT_MAP_COLOR_VALUES.get(
		color_id,
		COMBAT_MAP_DEFAULT_COLOR
	)
	return value as Color if value is Color else COMBAT_MAP_DEFAULT_COLOR


func _combat_color_label(color_id: String) -> String:
	return str({
		"life": "生命",
		"energy": "能源",
		"industry": "工业",
		"technology": "科技",
		"commerce": "商业",
		"shipping": "航运",
	}.get(color_id, color_id))


func _parallel_public_resolution_resources_clear() -> bool:
	# Live presentation leases only. Do not move the shared map camera while an
	# earlier link, private combat or accepted facility surface still owns it.
	return _resolution_screen_links.is_empty() and _combat_animation_active_receipts.is_empty() and _facility_animation_active_receipts.is_empty()


func _parallel_public_resolution_scoped_resources_clear(context: Dictionary) -> bool:
	# Only the closed public region/bool context crosses this boundary. Never
	# accept card, actor, binding, target candidates or a full receipt here.
	if context.size() < 2 or context.size() > 3:
		return false
	for key in context:
		if typeof(key) != TYPE_STRING or key not in ["schema", "serial_public_surface", "target_region_id"]:
			return false
	if typeof(context.get("serial_public_surface")) != TYPE_BOOL or typeof(context.get("target_region_id")) != TYPE_STRING:
		return false
	if context.has("schema") and (typeof(context["schema"]) != TYPE_STRING or context["schema"] != "V076ParallelPublicResourceContextV1"):
		return false
	if not _combat_animation_active_receipts.is_empty():
		return false
	if context["serial_public_surface"]:
		return _resolution_screen_links.is_empty() and _facility_animation_active_receipts.is_empty()
	var region_id: String = context["target_region_id"]
	for link_variant in _resolution_screen_links.values():
		if not (link_variant is Dictionary):
			return false
		var link := link_variant as Dictionary
		if typeof(link.get("camera_scope")) != TYPE_STRING or link["camera_scope"] != "region":
			return false
		if typeof(link.get("region_id")) != TYPE_STRING or link["region_id"] == region_id:
			return false
	for record_variant in _facility_animation_active_receipts.values():
		if not (record_variant is Dictionary):
			return false
		var record := record_variant as Dictionary
		if typeof(record.get("camera_scope")) != TYPE_STRING or record["camera_scope"] != "region":
			return false
		var envelope_variant: Variant = record.get("envelope")
		if not (envelope_variant is Dictionary):
			return false
		var envelope := envelope_variant as Dictionary
		if typeof(envelope.get("target_region_id")) != TYPE_STRING or envelope["target_region_id"] == region_id:
			return false
	return true


var _parallel_public_region_scope_program: Callable = _create_parallel_public_region_scope_program(weakref(self)):
	set(_incoming_callable):
		# Reflection cannot replace the verified program with a caller verdict.
		_parallel_public_region_scope_program = _create_parallel_public_region_scope_program(weakref(self))


static func _create_parallel_public_region_scope_program(owner_weak: WeakRef) -> Callable:
	# The closure owns only four bounded source Strings and a WeakRef. It cannot
	# retain this Node or export mutable program/receipt/authority records.
	var verified_sources: Dictionary = {}
	var expected_map: Script = preload("res://scripts/ui/planet_map_view.gd")
	var expected_base: Script = preload("res://scripts/map_view.gd")
	var expected_marker: Script = preload("res://scripts/ui/map/planet_city_marker.gd")
	var expected_screen_base: Script = preload("res://scripts/ui/v074/v074_sample_game_screen.gd")
	var verify_program: Callable = func(program: Script, tag: String, expected_sha: String, is_self: bool) -> bool:
		if program == null or not is_instance_valid(program):
			return false
		var text: String = program.source_code
		if text.is_empty() or text.length() > 600000:
			verified_sources.erase(tag)
			return false
		if verified_sources.get(tag, "") == text:
			return true
		var fingerprint_source: String = text
		if is_self:
			fingerprint_source = text.replace(_V076_PARALLEL_REGION_OWN_SOURCE_DIGEST, "0000000000000000000000000000000000000000000000000000000000000000")
		if fingerprint_source.sha256_text() != expected_sha.to_lower():
			verified_sources.erase(tag)
			return false
		verified_sources[tag] = text
		return true
	return func() -> bool:
		if OS.get_thread_caller_id() != OS.get_main_thread_id():
			return false
		var owner: Control = owner_weak.get_ref() as Control
		if not is_instance_valid(owner):
			return false
		var owner_script: Script = owner.get_script() as Script
		var native_owner_script: Script = load("res://scripts/ui/v075/v075_sample_game_screen.gd") as Script
		if owner_script != native_owner_script:
			return false
		if owner_script == null or owner_script.resource_path != "res://scripts/ui/v075/v075_sample_game_screen.gd" or owner_script.get_base_script() != expected_screen_base:
			return false
		if not bool(verify_program.call(owner_script, "screen", _V076_PARALLEL_REGION_OWN_SOURCE_DIGEST, true)):
			return false
		# This helper is read-only in the complete verified native Screen source.
		var map_view: Control = owner.call("_combat_map_view") as Control
		if not is_instance_valid(map_view) or map_view.get_script() != expected_map or expected_map.get_base_script() != expected_base:
			return false
		if not bool(verify_program.call(expected_map, "map", "1F945CBE13FE0EF39311D79326F8ACCCABA08982312A57D29528267F53425E16", false)) or not bool(verify_program.call(expected_base, "base", "98419C35EC7A3F5B50FF306BEFC9CE6DF8168CA7816443C0CE3F1950752B6969", false)):
			return false
		if not bool(verify_program.call(expected_marker, "marker", "FB1500DA5D9ECD8902F72928A96F6B73E9AE589EAB4FBA0B7B57CB5CF0E23B51", false)):
			return false
		var markers_variant: Variant = map_view.get("_sceneized_city_marker_nodes")
		if not (markers_variant is Array) or markers_variant.size() > 256:
			return false
		for marker_variant in markers_variant:
			if not (marker_variant is Control) or not is_instance_valid(marker_variant) or marker_variant.get_script() != expected_marker:
				return false
		return true


# The actual bound Flow issues the scope privately while emitting one FIFO head.
# This port never accepts a caller-supplied event token or gameplay authority.
func begin_bounded_projection_publication(issuer: Node) -> bool:
	if not _v076_bounded_projection_issuer_valid(issuer):
		return false
	var sequence: int = int(issuer.call("claim_bounded_ui_publication_scope", self))
	if sequence <= 0 or _v076_bounded_projection_sequence != 0:
		return false
	_v076_bounded_projection_sequence = sequence
	_v076_screen_steps_cancel(false)
	_v076_bounded_projection_fault = ""
	return true


func _v076_bounded_projection_issuer_valid(issuer: Node) -> bool:
	return (OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER") == "1" or OS.get_environment("V076_SCREEN_PROJECTION_STEPS") == "1") and is_instance_valid(issuer) and issuer == _v075_flow and get_script() == load("res://scripts/ui/v075/v075_sample_game_screen.gd") and issuer.get_script() == load("res://scripts/v075_runtime/v075_application_flow.gd") and is_inside_tree()


func bounded_render_issue_for_component(component: Node) -> int:
	if component != _central_public_action_arrangement or not is_instance_valid(component) or component.get_script() != load("res://scripts/ui/v075/v075_public_action_arrangement.gd") or not is_ancestor_of(component) or not _v076_bounded_projection_issuer_valid(_v075_flow):
		return 0
	var actual: int = int(_v075_flow.call("current_bounded_ui_publication_sequence", self))
	return actual if actual > 0 and actual == _v076_bounded_projection_sequence else 0


func poll_bounded_projection_publication(issuer: Node) -> Dictionary:
	if not _v076_bounded_projection_issuer_valid(issuer) or int(issuer.call("current_bounded_ui_publication_sequence", self)) != _v076_bounded_projection_sequence or _v076_bounded_projection_sequence <= 0:
		return {"status": "failed", "reason_code": "bounded_ui_scope_stale"}
	if not _v076_screen_steps_input.is_empty():
		var step_result: Dictionary = _v076_screen_steps_poll(issuer)
		if str(step_result.get("status", "")) != "ready":
			return step_result
	if is_instance_valid(_central_public_action_arrangement):
		_central_public_action_arrangement.call("bounded_render_step", self)
		var result: Dictionary = _central_public_action_arrangement.call("bounded_render_snapshot") as Dictionary
		_v076_bounded_projection_fault = str(result.get("fault_reason", ""))
		if not _v076_bounded_projection_fault.is_empty():
			return {"status": "failed", "reason_code": _v076_bounded_projection_fault}
		if bool(result.get("pending", false)):
			return {"status": "pending"}
	# The original 0.35-second handoff still owns this same event until its full
	# apply has run. A later FIFO event may not overtake the deferred snapshot.
	if not _v076_deferred_full_snapshot.is_empty():
		return {"status": "pending"}
	return {"status": "ready"}


func finish_bounded_projection_publication(issuer: Node) -> bool:
	if not _v076_bounded_projection_issuer_valid(issuer) or int(issuer.call("current_bounded_ui_publication_sequence", self)) != _v076_bounded_projection_sequence:
		return false
	_v076_bounded_projection_sequence = 0
	_v076_bounded_projection_completed += 1
	return true


func bounded_projection_render_snapshot() -> Dictionary:
	var result: Dictionary = {"enabled": OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER") == "1", "pending": _v076_bounded_projection_sequence > 0, "issued_event_sequence": _v076_bounded_projection_sequence, "deferred_full_apply_pending": not _v076_deferred_full_snapshot.is_empty(), "completed_event_count": _v076_bounded_projection_completed, "fault_reason": _v076_bounded_projection_fault, "writes_authority": false}
	if is_instance_valid(_central_public_action_arrangement):
		var component: Dictionary = _central_public_action_arrangement.call("bounded_render_snapshot") as Dictionary
		for field: String in ["session_generation", "entry_cursor", "entry_count", "step_count", "total_step_usec", "max_step_usec", "cancelled_job_count", "fallback_event_count"]:
			result[field] = component.get(field, 0)
	return result


func screen_projection_steps_contract_ready() -> bool:
	# Capability identifies this exact compiled production Screen, not a caller.
	return get_script() == load("res://scripts/ui/v075/v075_sample_game_screen.gd")


func _v076_screen_steps_blocks_input() -> bool:
	return OS.get_environment("V076_SCREEN_PROJECTION_STEPS") == "1" and (_v076_screen_steps_input_hold or not _v076_screen_steps_input.is_empty())


func _v076_screen_steps_native_cards() -> bool:
	for rail: Control in [_hand_rail, _commodity_hand_preview_rail]:
		if not is_instance_valid(rail):
			continue
		for child: Node in rail.get_children():
			if child.has_method("configure") and child.has_method("payload") and child.get_script() != load("res://scripts/ui/v075/v075_interactive_card_face.gd"):
				return false
	return true


func _v076_screen_steps_begin(incoming: Dictionary, issuer: Node) -> bool:
	if OS.get_environment("V076_SCREEN_PROJECTION_STEPS") != "1" or _v076_bounded_projection_sequence <= 0:
		return false
	if not _v076_bounded_projection_issuer_valid(issuer) or issuer != _v075_flow or int(issuer.call("current_bounded_ui_publication_sequence", self)) != _v076_bounded_projection_sequence:
		return false
	if _coach_close_fence_active or (is_instance_valid(_region_popup) and _region_popup.visible) or not _v076_screen_steps_native_cards() or not _v076_screen_steps_input.is_empty():
		_v076_screen_steps_fallback += 1
		return false
	if not _v076_handoff_fast_path_reentry and str(_v075_snapshot.get("phase", "")) == "maintenance" and str(incoming.get("phase", "")) == "submission":
		return false
	_v076_screen_steps_input = incoming.duplicate(true)
	_v075_snapshot = _v076_screen_steps_input
	_pending_public_card_instance_ids = {}
	for pending: Variant in incoming.get("pending_public_card_instance_ids", []) as Array:
		var pending_id: String = str(pending)
		if not pending_id.is_empty():
			_pending_public_card_instance_ids[pending_id] = true
	if not _v076_prepare_parent_render(_parent_compatibility_snapshot(_v076_screen_steps_input)):
		_v076_screen_steps_cancel()
		return false
	_v076_deferred_full_snapshot = {}
	_v076_screen_steps_cursor = -1
	_v076_screen_steps_planet_substeps = OS.get_environment("V076_PLANET_BOUNDED_UI_REFRESH") == "1" and _v076_planet_projection_substeps_supported()
	_v076_screen_steps_planet_prepare_usec = 0
	_v076_screen_steps_planet_apply_usec = 0
	if OS.get_environment("V076_PLANET_BOUNDED_UI_REFRESH") == "1" and not _v076_screen_steps_planet_substeps:
		_v076_screen_steps_planet_fallback += 1
	_v076_screen_steps_frame = Engine.get_process_frames()
	_v076_screen_steps_cpu_usec = 0
	_v076_screen_steps_parent_usec = 0
	_v076_screen_steps_input_hold = true
	_reset_manual_drag()
	if is_instance_valid(_central_public_action_arrangement):
		_central_public_action_arrangement.call("end_drag_drop_mode")
	_refresh_phase()
	_revalidate_current_action()
	_v076_screen_steps_gate_cards()
	return true


func _v076_screen_steps_gate_cards() -> void:
	_gate_v076_publication_controls(true)
	if is_instance_valid(_queue_rail):
		for button: Node in _queue_rail.find_children("*", "Button", true, false):
			(button as Button).disabled = true
	if is_instance_valid(_current_action_confirm_button):
		_current_action_confirm_button.disabled = true
	for rail: Control in [_hand_rail, _commodity_hand_preview_rail]:
		if not is_instance_valid(rail):
			continue
		for child: Node in rail.get_children():
			if child.get_script() != load("res://scripts/ui/v075/v075_interactive_card_face.gd"):
				continue
			var payload: Dictionary = child.call("payload") as Dictionary
			var display: Dictionary = child.call("presentation_data") as Dictionary
			(child as V075InteractiveCardFace).set_hand_keyboard_blocked(true)
			display["disabled"] = true
			display["disabled_reason"] = "界面正在同步，请稍候"
			child.call("configure", payload, display, false)
	# Selection/drag callbacks are blocked, but unrelated window operations and
	# readonly inspection keep their normal GUI paths.


func _v076_screen_steps_poll(issuer: Node) -> Dictionary:
	if _v076_screen_steps_input.is_empty():
		return {"status": "ready"}
	if not _v076_bounded_projection_issuer_valid(issuer) or issuer != _v075_flow or int(issuer.call("current_bounded_ui_publication_sequence", self)) != _v076_bounded_projection_sequence:
		return {"status": "failed", "reason_code": "screen_steps_scope_stale"}
	var frame: int = Engine.get_process_frames()
	if frame == _v076_screen_steps_frame:
		return {"status": "pending"}
	_v076_screen_steps_frame = frame
	var frame_started: int = Time.get_ticks_usec()
	var sections: int = 0
	var parent_section_count: int = 10 if _v076_screen_steps_planet_substeps else 8
	while sections < 2 and not _v076_screen_steps_input.is_empty():
		var planet_slot: bool = _v076_screen_steps_planet_substeps and _v076_screen_steps_cursor >= 5 and _v076_screen_steps_cursor <= 7
		# One original atomic planet unit per frame. This is not an 8ms guarantee:
		# the authorized payload query is still synchronous (~20ms in baseline).
		if planet_slot and sections > 0:
			break
		var started: int = Time.get_ticks_usec()
		if _v076_screen_steps_cursor == -1:
			if is_instance_valid(_deck_lifecycle_presentation):
				_deck_lifecycle_presentation.call("apply_private_projection", _v076_screen_steps_input)
			_refresh_central_public_action_arrangement()
			_update_combat_session(_v076_screen_steps_input)
			_v076_screen_steps_cursor = 0
		elif _v076_screen_steps_cursor < parent_section_count:
			var old_suppression: bool = _v076_acceptance_refresh_suppressed
			_v076_acceptance_refresh_suppressed = true
			var success: bool = false
			if _v076_screen_steps_planet_substeps:
				success = _v076_render_parent_with_planet_substeps(_v076_screen_steps_cursor)
			else:
				success = _v076_render_parent_section(_v076_screen_steps_cursor)
			_v076_acceptance_refresh_suppressed = old_suppression
			if not success:
				return {"status": "failed", "reason_code": "screen_steps_bad_section"}
			_v076_screen_steps_parent_usec += Time.get_ticks_usec() - started
			_v076_screen_steps_cursor += 1
			_v076_screen_steps_gate_cards()
		else:
			_record_v076_projection_section("v075_parent_apply", _v076_screen_steps_parent_usec)
			_v076_apply_snapshot_tail(_v076_screen_steps_input, Time.get_ticks_usec() - _v076_screen_steps_cpu_usec)
			_v076_screen_steps_input = {}
			_v076_screen_steps_cursor = -1
			_v076_screen_steps_completed += 1
			# All cards remain gated until the entire Flow barrier is drained.
			_v076_screen_steps_gate_cards()
		var duration: int = Time.get_ticks_usec() - started
		_v076_screen_steps_cpu_usec += duration
		_v076_screen_steps_count += 1
		_v076_screen_steps_total_usec += duration
		_v076_screen_steps_max_usec = maxi(_v076_screen_steps_max_usec, duration)
		sections += 1
		if planet_slot or Time.get_ticks_usec() - frame_started >= 8000:
			break
	return {"status": "pending" if not _v076_screen_steps_input.is_empty() else "ready"}


# OFF retains the original eight parent sections. ON replaces only section 5:
# 0..4 unchanged; 5 prepare; 6 complete setter/batch/flush; 7 combat sync;
# 8 original history/context; 9 original acceptance. Flow owns the same event
# and kernel lease until every slot, rail render and existing handoff finishes.
func _v076_render_parent_with_planet_substeps(section: int) -> bool:
	if section < 5:
		return _v076_render_parent_section(section)
	if section >= 8:
		return _v076_render_parent_section(section - 2)
	var started_usec: int = Time.get_ticks_usec()
	var success: bool = true
	match section:
		5:
			success = _v076_prepare_planet_projection_substep()
			_v076_screen_steps_planet_prepare_usec = Time.get_ticks_usec() - started_usec
			_record_v076_projection_section("planet_bounded_prepare", _v076_screen_steps_planet_prepare_usec)
		6:
			success = _v076_apply_planet_projection_substep()
			_v076_screen_steps_planet_apply_usec = Time.get_ticks_usec() - started_usec
			_record_v076_projection_section("planet_bounded_apply", _v076_screen_steps_planet_apply_usec)
			if success:
				# Same original planet section CPU, now disjoint from frame wait.
				# Combat sync has always had its own counter and is not summed here.
				_record_v076_projection_section("planet", _v076_screen_steps_planet_prepare_usec + _v076_screen_steps_planet_apply_usec)
		7:
			# This replaces only the original unconditional deferred callback for
			# this FIFO event; all other combat-sync callers remain unchanged.
			_sync_combat_map_projection()
			_v076_cancel_planet_projection_substeps()
			_record_v076_projection_section("planet_bounded_combat_sync", Time.get_ticks_usec() - started_usec)
		_:
			return false
	return success

func _v076_screen_steps_cancel(release_input_hold: bool = true) -> void:
	_v076_screen_steps_input = {}
	_v076_screen_steps_cursor = -1
	_v076_cancel_planet_projection_substeps()
	_v076_screen_steps_planet_substeps = false
	_v076_screen_steps_planet_prepare_usec = 0
	_v076_screen_steps_planet_apply_usec = 0
	if release_input_hold:
		_v076_screen_steps_input_hold = false


func screen_projection_steps_snapshot() -> Dictionary:
	return {"enabled": OS.get_environment("V076_SCREEN_PROJECTION_STEPS") == "1", "pending": not _v076_screen_steps_input.is_empty(), "input_hold": _v076_screen_steps_input_hold, "section_cursor": _v076_screen_steps_cursor, "planet_bounded_enabled": OS.get_environment("V076_PLANET_BOUNDED_UI_REFRESH") == "1", "planet_substeps_active": _v076_screen_steps_planet_substeps, "planet_substep_cursor": _v076_screen_steps_cursor - 5 if _v076_screen_steps_planet_substeps and _v076_screen_steps_cursor >= 5 and _v076_screen_steps_cursor <= 7 else -1, "parent_section_count": 10 if _v076_screen_steps_planet_substeps else 8, "planet_substeps_fallback_count": _v076_screen_steps_planet_fallback, "completed_event_count": _v076_screen_steps_completed, "step_count": _v076_screen_steps_count, "total_step_usec": _v076_screen_steps_total_usec, "max_step_usec": _v076_screen_steps_max_usec, "fallback_event_count": _v076_screen_steps_fallback, "max_sections_per_frame": 2, "soft_budget_usec": 8000, "writes_authority": false}
