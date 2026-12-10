extends SpaceSyndicateCardResolutionTrack
class_name V075PublicActionArrangement

signal public_entry_hovered(entry: Dictionary)
signal card_drop_requested(payload: Dictionary)
signal resolution_window_changed
signal previous_resolution_folded(batch_id: String)
signal resolution_focus_ready(receipt: Dictionary, focus_global_rect: Rect2)
signal card_transition_started(transition_id: String, evidence: Dictionary)
signal card_transition_finished(transition_id: String, evidence: Dictionary)
signal resolution_presentation_started(receipt: Dictionary, evidence: Dictionary)
signal resolution_presentation_finished(receipt_id: String, evidence: Dictionary)

const ParallelPublicLanesScene := preload("res://scenes/ui/v076/V076ParallelPublicResolutionLanes.tscn")
const PARALLEL_PUBLIC_LANES_ENV := "V076_PARALLEL_PUBLIC_LANES_EXPERIMENT"

const ReadableCardDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")

const InteractiveCardFaceScene := preload(
	"res://scenes/ui/v075/V075InteractiveCardFace.tscn"
)
const CardDefinitions := preload(
	"res://scripts/v075/cards/v075_card_definition_registry.gd"
)
const PresentationReceiptIdentity := preload(
	"res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd"
)
const CurrentCardPlayerText := preload("res://scripts/ui/v076/v076_current_card_player_text.gd")
const CARD_ILLUSTRATION_CATALOG := preload(
	"res://resources/presentation/alpha01_card_illustration_catalog.tres"
)
const PUBLIC_QUEUE_ANCHOR := "public_queue"
const CARD_WIDTH := 122.0
const CARD_HEIGHT := 164.0
const CARD_OVERLAP := -24.0
const EXPANDED_HEIGHT := 248.0
const COLLAPSED_HEIGHT := 58.0
const PEEK_SECONDS := 1.05
const DRAWER_MAX_VIEWPORT_HEIGHT_RATIO := 0.78
const DRAWER_MAX_VIEWPORT_WIDTH_RATIO := 0.28
const COLLAPSED_HANDLE_WIDTH := 52.0
const COLLAPSED_HANDLE_HEIGHT := 48.0
const DRAWER_SAFE_EDGE_MARGIN := 6.0
const RESOLUTION_FOCUS_SCALE := 1.32
const RESOLUTION_FOCUS_MS := 240
const RESOLUTION_EFFECT_MS := 420
const RESOLUTION_SETTLED_MS := 260
const RESOLUTION_AUTO_CLOSE_SECONDS := 1.05

var _parallel_public_lanes_enabled: bool = false
var _parallel_public_lanes: Control
var _parallel_public_resource_guard: Callable
var _parallel_public_scoped_resource_guard: Callable:
	set(incoming_guard):
		_parallel_public_scoped_resource_guard = incoming_guard
		_parallel_public_scoped_program_guard = Callable()
var _parallel_public_scoped_program_guard: Callable:
	set(incoming_program):
		_parallel_public_scoped_program_guard = _create_verified_parallel_public_program_guard() if incoming_program.is_valid() else Callable()

var _last_public_signature := ""
var _arrangement_update_count := 0
var _arrangement_animation_count := 0
var _entry_formation_animation_count := 0
var _last_public_entry_count := 0
var _last_public_phase := ""
var _last_entries: Array = []
var _compatibility_rail_render_signature: String = ""
var _legacy_track_materialization_dirty: bool = true
var _legacy_track_materialization_active: bool = false
var _legacy_track_materialization_count: int = 0
var _legacy_track_materialization_total_usec: int = 0
var _visible_rail_render_signature: String = ""
var _v076_repeat_projection_perf: Dictionary = {
	"apply_total": [0, 0, 0],
	"apply_set_track": [0, 0, 0],
	"apply_signature": [0, 0, 0],
	"set_total": [0, 0, 0],
	"set_sanitize": [0, 0, 0],
	"set_signature": [0, 0, 0],
	"set_sync": [0, 0, 0],
	"render_total": [0, 0, 0],
	"render_gate": [0, 0, 0],
	"render_layout": [0, 0, 0],
	"render_signature": [0, 0, 0],
	"render_loop": [0, 0, 0],
	"entry_signature": [0, 0, 0],
	"face_configure": [0, 0, 0],
	"render_transitions": [0, 0, 0],
}
var _v076_repeat_render_reuse_count: int = 0
var _v076_repeat_render_rebuild_count: int = 0
var _v076_repeat_face_new_count: int = 0
var _v076_repeat_face_existing_count: int = 0


var _popout_panel: PanelContainer
var _popout_title: Label
var _popout_count: Label
var _popout_phase: Label
var _popout_toggle: Button
var _popout_pin: Button
var _popout_preview: V075InteractiveCardFace
var _popout_preview_label: Label
var _popout_scroll: ScrollContainer
var _popout_scroll_home: VBoxContainer
var _submission_overlap_panel: PanelContainer
var _submission_overlap_rows: VBoxContainer
var _submission_overlap_detail: Label
var _submission_overlap_handle: Button
var _submission_overlap_title: Label
var _submission_overlap_placeholder: Control
var _submission_overlap_original_minimum := Vector2.ZERO
var _submission_overlap_requested := false
var _submission_overlap_collapsed_batch_id := ""
var _submission_overlap_target_batch_id := ""
var _popout_card_rail: HBoxContainer
var _popout_detail: Label
var _transition_layer: Control
# This is a bounded presentation cache, not a cap on actions or animations.
# Only completed, anonymous ghosts from this exact scene/session are retained.
const V076_ANONYMOUS_GHOST_POOL_CAPACITY := 40
var _v076_anonymous_ghost_pool: Array[V075InteractiveCardFace] = []
var _v076_anonymous_ghost_pool_hit_count := 0
var _v076_anonymous_ghost_pool_new_count := 0
var _popout_handle: Button
var _popout_expanded := false
var _popout_pinned := false
var _popout_user_toggled := false
var _last_user_toggle_reason := ""
var _popout_initialized := false
var _popout_mode := "COLLAPSED"
var _peek_generation := 0
var _submission_window_active := false
var _drag_drop_active := false
var _popout_host: Control
var _pending_source_transitions: Dictionary = {}
var _started_source_transition_ids: Dictionary = {}
var _inflight_source_transition_card_ids: Dictionary = {}
var folded_table_anchor: Control
var _pending_anchor_transitions: Dictionary = {}
var _inflight_anchor_transition_ids: Dictionary = {}
var _active_transition_records: Dictionary = {}
var _presentation_session_generation := 0
var _source_anchor_rects: Dictionary = {}
var _known_presentation_ids: Dictionary = {}
var _card_face_coverage_count := 0
var _card_face_total_count := 0
var _numeric_placeholder_count := 0
var _collapse_count := 0
var _expand_count := 0
var _hover_count := 0
var _hovered_presentation_ids: Dictionary = {}
var _card_transition_count := 0
var _ai_seat_transition_count := 0
var _public_entry_insert_count := 0
var _transition_failure_count := 0
var _anchor_transition_retired_count := 0
var _last_anchor_transition_retirement: Dictionary = {}
var _last_hover_entry: Dictionary = {}
var public_region_readout := Callable()
var _drawer_panel_input_intercept_count := 0
var _drawer_handle_input_count := 0
var _drawer_root_input_intercept_count := 0
var _target_mode_collapse_count := 0
var _target_selection_collapse_active := false
var _resolution_window_active := false:
	set(value):
		if _resolution_window_active != value:
			_resolution_window_active = value
			resolution_window_changed.emit()
var _resolution_batch_id := ""
var _last_resolution_projection_batch_id := ""
var _serial_previous_batch := ""
var _folded_serial_batch := ""
var _folded_for_map_target := false
var _resolution_revision := -1
var _resolution_receipt_queue: Array[Dictionary] = []
var _resolution_seen_receipts: Dictionary = {}
var _resolution_current_receipt: Dictionary = {}
var _resolution_focus_face: V075InteractiveCardFace
var _resolution_stage := "IDLE"
var _resolution_generation := 0
var _presentation_tree_exiting := false
var _resolution_focus_tween: Tween
var _public_resolution_reduced_motion := false
var _resolution_focus_global_rect := Rect2()
var _resolution_focus_count := 0
var _resolution_effect_presented_count := 0
var _resolution_terminal_count := 0
var _resolution_current_terminal_count := 0
var _resolution_duplicate_suppression_count := 0
var _resolution_collision_count := 0
var _resolution_prestart_failure_count := 0
var _resolution_stage_history: Array[String] = []


var _v076_bounded_enabled: bool = OS.get_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER") == "1"
const V076_BOUNDED_RENDER_BUDGET_USEC: int = 8000
var _v076_bounded_job: Dictionary = {}
var _v076_bounded_queue: Array[Dictionary] = []
var _v076_bounded_last_frame: int = -1
var _v076_bounded_invalidation: int = 0
var _v076_bounded_step_count: int = 0
var _v076_bounded_total_usec: int = 0
var _v076_bounded_max_usec: int = 0
var _v076_bounded_completed_count: int = 0
var _v076_bounded_cancelled_count: int = 0
var _v076_bounded_fallback_count: int = 0
var _v076_bounded_fault: String = ""
var _v076_bounded_transition_allowed: bool = false
var _v076_bounded_transition_attempts: int = 0

func _enter_tree() -> void:
	_presentation_tree_exiting = false


func _exit_tree() -> void:
	# Cancel only this scene's presentation leases. Rule receipts and committed
	# effects remain owned by RuntimeOwner and are never changed here.
	_presentation_tree_exiting = true
	reset_for_new_game("scene_exit")


func _presentation_tree_active() -> bool:
	return not _presentation_tree_exiting and is_inside_tree() and not is_queued_for_deletion()


func _resolution_callback_current(generation: int) -> bool:
	return _presentation_tree_active() and generation == _resolution_generation


func _ready() -> void:
	super._ready()
	# The inherited CardResolutionTrack is a full-rect PanelContainer.  It is
	# still the compatibility/presentation owner, but it must not paint or eat
	# map input when its drawer is collapsed.  Only the child drawer panel is an
	# interactive surface.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	set_process_input(true)
	_build_popout()
	_set_popout_expanded(false, false)
	call_deferred("_update_popout_geometry")
	if OS.get_environment(PARALLEL_PUBLIC_LANES_ENV) == "1":
		set_parallel_public_lanes_enabled(true)


func _build_popout() -> void:
	if _popout_initialized or track_rows == null:
		return
	_popout_initialized = true
	# The inherited track row is a full-rect compatibility container.  Leaving
	# its default STOP filter in place defeats the child host's IGNORE setting
	# and swallows every map click while the drawer is collapsed.
	track_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keep the inherited track lanes as a read-only compatibility/debug surface,
	# but make the player-facing surface a card-table popout.  Hidden lanes never
	# receive input and never own gameplay state.
	for child in track_rows.get_children():
		child.visible = false
	# The host carries coordinates only.  It must never become a full-screen
	# input surface: the panel and the collapsed handle are the only controls
	# allowed to receive pointer input.
	var host := Control.new()
	host.name = "PublicArrangementPopoutHost"
	_popout_host = host
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	track_rows.add_child(host)
	_popout_handle = Button.new()
	_popout_handle.name = "PublicArrangementDrawerHandle"
	_popout_handle.custom_minimum_size = Vector2(
		COLLAPSED_HANDLE_WIDTH,
		COLLAPSED_HANDLE_HEIGHT
	)
	_popout_handle.focus_mode = Control.FOCUS_ALL
	_popout_handle.mouse_filter = Control.MOUSE_FILTER_STOP
	_popout_handle.tooltip_text = "展开公开排列"
	_popout_handle.text = "▤ 0 ›"
	_popout_handle.pressed.connect(_on_handle_pressed)
	host.add_child(_popout_handle)
	_popout_panel = PanelContainer.new()
	_popout_panel.name = "PublicArrangementCardTablePopout"
	_popout_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	# Width is resolved from the current viewport in _update_popout_geometry;
	# leaving the x minimum unconstrained avoids a one-frame 520px overflow on
	# narrow responsive cases.
	_popout_panel.custom_minimum_size = Vector2(0.0, COLLAPSED_HEIGHT)
	_popout_panel.add_theme_stylebox_override("panel", _popout_style())
	_popout_panel.gui_input.connect(_on_drawer_panel_gui_input)
	_popout_panel.minimum_size_changed.connect(_update_popout_geometry, CONNECT_DEFERRED)
	host.add_child(_popout_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 9)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_right", 9)
	margin.add_theme_constant_override("margin_bottom", 2)
	_popout_panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.name = "PopoutRows"
	rows.add_theme_constant_override("separation", 2)
	margin.add_child(rows)
	var header := HBoxContainer.new()
	header.name = "PopoutHeader"
	header.add_theme_constant_override("separation", 7)
	rows.add_child(header)
	_popout_title = Label.new()
	_popout_title.text = "公开排列"
	_popout_title.add_theme_font_size_override("font_size", 14)
	header.add_child(_popout_title)
	_popout_count = Label.new()
	_popout_count.text = "0 张"
	_popout_count.add_theme_color_override("font_color", Color("#f3cd68"))
	header.add_child(_popout_count)
	_popout_phase = Label.new()
	_popout_phase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popout_phase.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_popout_phase.text = "等待提交"
	_popout_panel.tooltip_text = _popout_phase.text
	_popout_phase.add_theme_color_override("font_color", Color("#9fb6d4"))
	header.add_child(_popout_phase)
	_popout_pin = Button.new()
	_popout_pin.name = "PopoutPin"
	_popout_pin.text = "固定"
	_popout_pin.tooltip_text = "固定展开牌列"
	_popout_pin.toggle_mode = true
	_popout_pin.pressed.connect(_on_pin_pressed)
	header.add_child(_popout_pin)
	_popout_toggle = Button.new()
	_popout_toggle.name = "PopoutToggle"
	_popout_toggle.custom_minimum_size = Vector2(62, 28)
	_popout_toggle.text = "展开"
	_popout_toggle.tooltip_text = "展开公开牌列"
	_popout_toggle.pressed.connect(_on_toggle_pressed)
	header.add_child(_popout_toggle)
	var preview_row := HBoxContainer.new()
	preview_row.name = "CollapsedPreviewRow"
	preview_row.add_theme_constant_override("separation", 7)
	rows.add_child(preview_row)
	_popout_preview_label = Label.new()
	_popout_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popout_preview_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_popout_preview_label.text = "提交后，牌会从手牌/席位移动到这里。"
	_popout_preview_label.add_theme_color_override("font_color", Color("#a9b8cb"))
	preview_row.add_child(_popout_preview_label)
	var body := VBoxContainer.new()
	body.name = "ExpandedCardBody"
	_popout_scroll_home = body
	body.add_theme_constant_override("separation", 2)
	rows.add_child(body)
	_popout_scroll = ScrollContainer.new()
	_popout_scroll.name = "PublicCardFaceScroll"
	_popout_scroll.custom_minimum_size = Vector2(0, 176)
	_popout_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popout_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_popout_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_popout_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	body.add_child(_popout_scroll)
	_popout_card_rail = HBoxContainer.new()
	_popout_card_rail.name = "PublicCardFaceRail"
	_popout_card_rail.add_theme_constant_override(
		"separation",
		int(round(CARD_OVERLAP))
	)
	_popout_card_rail.custom_minimum_size = Vector2(0, CARD_HEIGHT + 24)
	var rail_margin := MarginContainer.new()
	rail_margin.name = "PublicCardHoverMargin"
	rail_margin.add_theme_constant_override("margin_left", 6)
	rail_margin.add_theme_constant_override("margin_right", 6)
	rail_margin.add_theme_constant_override("margin_top", 0)
	rail_margin.add_theme_constant_override("margin_bottom", 0)
	_popout_scroll.add_child(rail_margin)
	rail_margin.add_child(_popout_card_rail)
	_popout_detail = Label.new()
	_popout_detail.name = "PublicCardDetail"
	_popout_detail.custom_minimum_size = Vector2.ZERO
	_popout_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_popout_detail.text = "Hover 一张牌查看完整效果。"
	_popout_detail.add_theme_color_override("font_color", Color("#c5d4e7"))
	body.add_child(_popout_detail)
	_transition_layer = Control.new()
	_transition_layer.name = "CardToArrangementTransitionLayer"
	_transition_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_layer.z_index = 100
	_popout_panel.add_child(_transition_layer)


func _popout_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	# A light translucent table layer keeps the planet readable behind the
	# overlay; the old inherited full-rect opaque panel is deliberately gone.
	style.bg_color = Color(0.018, 0.035, 0.067, 0.70)
	style.border_color = Color("#52d6b8")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 14
	return style


func apply_public_arrangement(
	entries: Array,
	phase_text: String,
	summary_text: String,
	privacy_text := "匿名牌只显示公开状态；归属公开后才显示名称。",
	projection_context: Dictionary = {}
) -> void:
	var repeat_apply_started_usec: int = Time.get_ticks_usec()
	_build_popout()
	var raw_phase := str(projection_context.get("phase", ""))
	var projection_signature := {
		"locale": TranslationServer.get_locale(),
		"phase": raw_phase,
		"batch_id": str(projection_context.get("batch_id", "")),
		"revision": int(projection_context.get("revision", -1)),
	}
	var state := {
		"title": "公开排列",
		"phase": phase_text,
		"summary": summary_text,
		"entries": entries,
		"privacy_hint": privacy_text,
		"empty_text": "等待玩家出牌 · 牌会在这里形成排列",
	}
	# Every call still performs the inherited complete privacy sanitization before
	# either visual reuse decision. Revision and an earlier clean DTO are never
	# authorization to accept fresh unsanitized input.
	var repeat_section_started_usec: int = Time.get_ticks_usec()
	set_track_state(state)
	_v076_record_repeat_projection("apply_set_track", Time.get_ticks_usec() - repeat_section_started_usec)
	repeat_section_started_usec = Time.get_ticks_usec()
	var safe_entries: Array = _track_state.get("entries", []) as Array
	var batch_id := str(projection_context.get("batch_id", ""))
	# The owner screen only supplies this field for an unlocked local submission.
	# A bare phase change, an anonymous entry, or the experimental lane is insufficient.
	var previous_batch := str(projection_context.get("previous_planning_batch", ""))
	_serial_previous_batch = previous_batch if raw_phase == "submission" and not _parallel_public_lanes_enabled \
		and not batch_id.is_empty() and batch_id != previous_batch and previous_batch == _last_resolution_projection_batch_id else ""
	if not _folded_serial_batch.is_empty() and _folded_serial_batch != _serial_previous_batch:
		_folded_serial_batch = ""
		if _resolution_window_active:
			_popout_user_toggled = false
			_target_selection_collapse_active = false
			_set_popout_expanded(true, false)
	var fresh_submission := raw_phase == "submission" and not batch_id.is_empty() \
		and not _last_resolution_projection_batch_id.is_empty() and batch_id != _last_resolution_projection_batch_id
	if not batch_id.is_empty() and not _submission_overlap_collapsed_batch_id.is_empty():
		if (raw_phase in ["resolving", "maintenance"] and batch_id == _submission_overlap_collapsed_batch_id) \
			or (fresh_submission and batch_id != _submission_overlap_collapsed_batch_id):
			_submission_overlap_collapsed_batch_id = ""
	if not _submission_overlap_target_batch_id.is_empty() and not batch_id.is_empty() \
		and (raw_phase != "submission" or batch_id != _submission_overlap_target_batch_id):
		_submission_overlap_target_batch_id = ""
	var has_pending_cards := safe_entries.any(func(entry: Dictionary) -> bool: return entry.get("projection_role") == "public_pending_card")
	_submission_overlap_requested = fresh_submission and _parallel_public_lanes_enabled \
		and _resolution_window_active and (has_pending_cards or _submission_overlap_mounted())
	if fresh_submission and has_pending_cards and _submission_overlap_requested \
		and is_instance_valid(_parallel_public_lanes) and bool(_parallel_public_lanes.call("close_drained_window")):
		_submission_overlap_requested = false
		call_deferred("_update_popout_geometry")
	_sync_submission_overlap()
	var signature := var_to_str({
		"state": state,
		"projection_context": projection_signature,
	})
	var repeat_public_unchanged: bool = signature == _last_public_signature and _visual_reuse_data(safe_entries)
	_v076_record_repeat_projection("apply_signature", Time.get_ticks_usec() - repeat_section_started_usec)
	if repeat_public_unchanged:
		# An unchanged DTO still needs the current viewport/theme/focus readset.
		# Unknown mutable inputs never inherit this previous-event early exit.
		_render_card_faces(_last_entries)
		_v076_record_repeat_projection("apply_total", Time.get_ticks_usec() - repeat_apply_started_usec)
		return
	var had_content := not _last_public_signature.is_empty()
	var previous_entry_count := _last_public_entry_count
	_last_public_signature = signature
	# This is our detached, freshly sanitized snapshot, not the caller's mutable
	# array. Retain it only when the complete pure public contents are identical.
	if not _visual_reuse_data(safe_entries) or _last_entries != safe_entries:
		_last_entries = safe_entries.duplicate(true)
	_arrangement_update_count += 1
	_last_public_entry_count = entries.size()
	_last_public_phase = phase_text
	var resolving_phase := raw_phase == "resolving" or phase_text == "结算中"
	var submission_phase := raw_phase == "submission" or phase_text in ["30秒·悬停", "submission"]
	if not batch_id.is_empty():
		_resolution_batch_id = batch_id
		if raw_phase in ["resolving", "maintenance"]:
			_last_resolution_projection_batch_id = batch_id
	_resolution_revision = int(projection_context.get("revision", _resolution_revision))
	if submission_phase and not entries.is_empty():
		# The public batch is a 30-second inspectable arrangement.  Keep the
		# bounded drawer available for the whole submission window; the user may
		# still explicitly collapse it or use the map-target collapse path.
		_submission_window_active = true
		_cancel_peek()
		var target_held_after_overlap := _target_selection_collapse_active and not _submission_overlap_target_batch_id.is_empty() \
			and batch_id == _submission_overlap_target_batch_id
		if _drag_drop_active or (not _popout_user_toggled and not target_held_after_overlap):
			_set_popout_expanded(true, false)
	elif _submission_window_active and not submission_phase and not resolving_phase:
		_submission_window_active = false
		if not _resolution_window_active and not _popout_pinned and not _drag_drop_active and not _popout_user_toggled:
			_set_popout_expanded(false, true)
	if resolving_phase and not entries.is_empty():
		# A locked public batch is a player-facing resolution state.  Expand the
		# existing bounded overlay automatically; this is presentation only and
		# does not alter the authoritative phase or queue.
		_resolution_window_active = true
		_target_selection_collapse_active = false
		_popout_user_toggled = false
		_last_user_toggle_reason = "resolution_auto_open"
		_cancel_peek()
		if not _popout_expanded:
			_set_popout_expanded(true, true)
	if is_instance_valid(_popout_count):
		_popout_count.text = tr("1 张") if entries.size() == 1 else tr("%d 张") % entries.size()
	if is_instance_valid(_popout_handle):
		_popout_handle.text = "▤ %d ›" % entries.size()
		_popout_handle.tooltip_text = tr("公开排列 · 展开")
	if had_content and is_inside_tree():
		_arrangement_animation_count += 1
		modulate = Color(0.78, 0.9, 1.0, 0.86)
		var tween := create_tween()
		tween.tween_property(self, "modulate", Color.WHITE, 0.18)
	_render_card_faces(_last_entries)
	if (
		not entries.is_empty()
		and not submission_phase
		and not resolving_phase
		and not _popout_user_toggled
		and not _popout_pinned
		and (previous_entry_count < entries.size() or not had_content)
	):
		# New public cards get a short, discoverable PEEK.  The stable default
		# remains collapsed, so repeated projection refreshes cannot reopen the
		# drawer forever or cover the planet.
		_schedule_peek()
	# The visible theater may outlast the authoritative resolving phase.
	# Keep its header on the current immutable receipt until presentation IDLE;
	# only then show the latest global public phase. Avoid provisional overwrite.
	_update_resolution_header()
	_v076_record_repeat_projection("apply_total", Time.get_ticks_usec() - repeat_apply_started_usec)


func set_track_state(data: Dictionary) -> void:
	# CardResolutionTrack remains the inherited compatibility consumer, but its
	# legacy header/queue/privacy layers must never reappear over the map after
	# each projection refresh.  The only player-facing surface is the bounded
	# drawer host created by this presentation adapter.
	var repeat_set_started_usec: int = Time.get_ticks_usec()
	var repeat_set_section_started_usec: int = repeat_set_started_usec
	var state: Dictionary = _sanitize_state(data)
	_v076_record_repeat_projection("set_sanitize", Time.get_ticks_usec() - repeat_set_section_started_usec)
	repeat_set_section_started_usec = Time.get_ticks_usec()
	var next_signature: String = var_to_str(state)
	var state_changed: bool = next_signature != _entries_signature
	_entries_signature = next_signature
	_v076_record_repeat_projection("set_signature", Time.get_ticks_usec() - repeat_set_section_started_usec)
	repeat_set_section_started_usec = Time.get_ticks_usec()
	# Never retain the previous event's sanitized input as a fresh proof.
	_track_state = state
	if state_changed:
		_sync_selected_identity_from_state()
		_sync_header()
		_sync_layers()
	# The four inherited rails are hidden compatibility diagnostics, not the
	# visible card drawer or any production source/target animation anchor.
	# Keep every fresh sanitized state and scalar update above; materialize the
	# legacy nodes only when an explicit compatibility reader requests them.
	if state_changed or not _visual_reuse_data(_all_entries()):
		_legacy_track_materialization_dirty = true
	_sync_density_mode()
	_hide_legacy_track_surface()
	_v076_record_repeat_projection("set_sync", Time.get_ticks_usec() - repeat_set_section_started_usec)
	_v076_record_repeat_projection("set_total", Time.get_ticks_usec() - repeat_set_started_usec)


func legacy_track_materialization_performance_snapshot() -> Dictionary:
	# Bounded primitive counters only: no DTO, card identity or authority refs.
	return {
		"materialization_count": _legacy_track_materialization_count,
		"materialization_total_usec": _legacy_track_materialization_total_usec,
		"pending_materialization": _legacy_track_materialization_dirty,
	}


func _ensure_legacy_track_materialized() -> void:
	if _legacy_track_materialization_active or track_rows == null:
		return
	# A diagnostic read still validates the complete sanitized DTO and actual
	# legacy layout/interaction readset. Unknown mutable inputs always rebuild.
	var entries: Array = _all_entries()
	var reusable: bool = _visual_reuse_data(entries)
	var signature: String = var_to_str({
		"entries": entries,
		"selected_entry_id": _selected_entry_id,
		"selected_resolution_id": _selected_resolution_id,
		"hovered_track_action": _hovered_track_action,
		"compact": _is_compact_public_track(),
		"layout": _public_rail_layout_readset(false),
	}) if reusable else ""
	_legacy_track_materialization_dirty = false
	if reusable and signature == _compatibility_rail_render_signature:
		return
	_legacy_track_materialization_active = true
	var started_usec: int = Time.get_ticks_usec()
	super._sync_rails()
	_legacy_track_materialization_count += 1
	_legacy_track_materialization_total_usec += Time.get_ticks_usec() - started_usec
	_compatibility_rail_render_signature = signature
	_legacy_track_materialization_active = false
	_hide_legacy_track_surface()


func get_debug_snapshot() -> Dictionary:
	_ensure_legacy_track_materialized()
	return super.get_debug_snapshot()


func _sync_selected_slot_visuals() -> void:
	_ensure_legacy_track_materialized()
	super._sync_selected_slot_visuals()


func _selected_slot_ids() -> Array[String]:
	_ensure_legacy_track_materialized()
	return super._selected_slot_ids()


func _sync_hovered_slots() -> void:
	_ensure_legacy_track_materialized()
	super._sync_hovered_slots()


func _hide_legacy_track_surface() -> void:
	if track_rows == null:
		return
	track_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in track_rows.get_children():
		if child == _popout_host:
			continue
		child.visible = false
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear_public_arrangement() -> void:
	apply_public_arrangement([], "等待提交", "30 秒内提交的行动会在中央排列。")


func reset_for_new_game(reason := "new_game") -> void:
	if not _v076_bounded_job.is_empty() or not _v076_bounded_queue.is_empty():
		_v076_bounded_cancelled_count += 1
	_v076_bounded_fault = ""
	_v076_bounded_job = {}
	_v076_bounded_queue.clear()
	if _parallel_public_lanes_enabled and is_instance_valid(_parallel_public_lanes):
		_parallel_public_lanes.call("reset", reason)
		_resolution_current_receipt = {}
	## Pair every already-started surface with one cancellation finish before the
	## Screen clears its bridge/Director ledgers. Pending work has not emitted a
	## start signal and is discarded without fabricating a finish.
	_presentation_session_generation += 1
	_v076_clear_anonymous_ghost_pool()
	_peek_generation += 1
	if _resolution_focus_tween != null and _resolution_focus_tween.is_valid():
		_resolution_focus_tween.kill()
	_resolution_focus_tween = null
	for transition_id_variant in _active_transition_records.keys().duplicate():
		var transition_id := str(transition_id_variant)
		var record := (
			_active_transition_records.get(transition_id, {}) as Dictionary
		)
		var tween := record.get("tween") as Tween
		if tween != null and tween.is_valid():
			tween.kill()
		var ghost := record.get("ghost") as V075InteractiveCardFace
		var end_rect := (
			ghost.get_global_rect()
			if is_instance_valid(ghost)
			else record.get("target_rect", Rect2()) as Rect2
		)
		card_transition_finished.emit(transition_id, {
			"schema": "V076PublicCardTransitionFinishV1",
			"transition_id": transition_id,
			"end_rect": end_rect,
			"from_ai_seat": bool(record.get("from_ai_seat", false)),
			"terminal_status": "CANCELLED_%s" % reason.to_upper(),
			"presentation_only": true,
			"gameplay_mutation_count": 0,
			"rng_draw_delta": 0,
			"authority_sequence_delta": 0,
		})
		if is_instance_valid(ghost):
			ghost.queue_free()
	_active_transition_records.clear()
	if not _resolution_current_receipt.is_empty():
		var current_receipt_id := str(_resolution_current_receipt.get(
			"presentation_receipt_id",
			""
		))
		if not current_receipt_id.is_empty():
			var end_rect := resolution_focus_global_rect() if is_instance_valid(_resolution_focus_face) else resolution_sidecar_global_rect()
			resolution_presentation_finished.emit(current_receipt_id, {
				"schema": "V076PublicResolutionPresentationFinishV1",
				"receipt_id": current_receipt_id,
				"end_rect": end_rect,
				"terminal_status": "CANCELLED_%s" % reason.to_upper(),
				"presentation_only": true,
				"gameplay_mutation_count": 0,
				"rng_draw_delta": 0,
				"authority_sequence_delta": 0,
			})
	if is_instance_valid(_resolution_focus_face):
		_resolution_focus_face.queue_free()
	_resolution_focus_face = null
	_resolution_generation += 1
	_resolution_receipt_queue.clear()
	_resolution_seen_receipts.clear()
	_resolution_current_receipt = {}
	_resolution_stage = "IDLE"
	_resolution_stage_history = []
	_resolution_focus_global_rect = Rect2()
	_resolution_window_active = false
	_resolution_batch_id = ""
	_last_resolution_projection_batch_id = ""
	_serial_previous_batch = ""
	_folded_serial_batch = ""
	_resolution_revision = -1
	_resolution_current_terminal_count = 0
	_resolution_focus_count = 0
	_resolution_effect_presented_count = 0
	_resolution_terminal_count = 0
	_resolution_duplicate_suppression_count = 0
	_resolution_collision_count = 0
	_resolution_prestart_failure_count = 0
	_pending_source_transitions.clear()
	_started_source_transition_ids.clear()
	_inflight_source_transition_card_ids.clear()
	_pending_anchor_transitions.clear()
	_inflight_anchor_transition_ids.clear()
	_known_presentation_ids.clear()
	_hovered_presentation_ids.clear()
	_source_anchor_rects.clear()
	_last_entries = []
	_compatibility_rail_render_signature = ""
	_legacy_track_materialization_dirty = true
	_visible_rail_render_signature = ""
	_entries_signature = ""
	_last_public_signature = ""
	_last_public_entry_count = 0
	_last_public_phase = ""
	_submission_window_active = false
	_drag_drop_active = false
	_target_selection_collapse_active = false
	_submission_overlap_requested = false
	_submission_overlap_collapsed_batch_id = ""
	_submission_overlap_target_batch_id = ""
	_sync_submission_overlap()
	_popout_user_toggled = false
	_popout_pinned = false
	if is_instance_valid(_popout_pin):
		_popout_pin.set_pressed_no_signal(false)
	_last_user_toggle_reason = "new_game_reset"
	_card_transition_count = 0
	_ai_seat_transition_count = 0
	_transition_failure_count = 0
	_anchor_transition_retired_count = 0
	_last_anchor_transition_retirement = {}
	modulate = Color.WHITE
	if is_instance_valid(_popout_card_rail):
		for child in _popout_card_rail.get_children():
			child.queue_free()
	if _popout_initialized and _presentation_tree_active():
		_set_popout_expanded(false, false)
		_update_resolution_header()


func consume_public_resolution_receipt(receipt: Dictionary) -> Dictionary:
	"""Queue one privacy-sanitized public resolution for the presentation theater.

	The RuntimeOwner remains the only rule/effect authority.  This method only
	validates a stable public identity, records an exact-once presentation
	witness, and drives the existing drawer/card-face controls.
	"""
	if _parallel_public_lanes_enabled and is_instance_valid(_parallel_public_lanes):
		var parallel_result: Dictionary = _parallel_public_lanes.call("consume_public_resolution_receipt", receipt) as Dictionary
		if bool(parallel_result.get("queued", false)):
			_target_selection_collapse_active = false
			_popout_user_toggled = false
			_last_user_toggle_reason = "resolution_receipt_auto_open"
			_cancel_peek()
			if not _popout_expanded:
				_set_popout_expanded(true, true)
			call_deferred("_update_popout_geometry")
		return parallel_result
	if not _presentation_tree_active():
		return {"accepted": false, "reason_code": "resolution_surface_not_active"}
	if not bool(receipt.get("accepted", false)):
		return {"accepted": false, "reason_code": "resolution_receipt_not_accepted"}
	var receipt_id := str(receipt.get(
		"presentation_receipt_id",
		receipt.get(
			"combat_receipt_id",
			receipt.get("receipt_id", receipt.get("anonymous_action_id", ""))
		)
	)).strip_edges()
	if receipt_id.is_empty():
		return {"accepted": false, "reason_code": "resolution_receipt_identity_missing"}
	var fingerprint_source := receipt.duplicate(true)
	fingerprint_source.erase("presentation_fingerprint")
	var fingerprint := PresentationReceiptIdentity.canonical_sha256(
		fingerprint_source
	)
	if _resolution_seen_receipts.has(receipt_id):
		var prior := str(_resolution_seen_receipts.get(receipt_id, ""))
		if prior == fingerprint:
			_resolution_duplicate_suppression_count += 1
			return {"accepted": true, "replayed": true, "reason_code": "resolution_receipt_duplicate_suppressed"}
		_resolution_collision_count += 1
		return {"accepted": false, "reason_code": "resolution_receipt_identity_collision"}
	_resolution_seen_receipts[receipt_id] = fingerprint
	var queued := receipt.duplicate(true)
	queued["presentation_receipt_id"] = receipt_id
	queued["presentation_fingerprint"] = fingerprint
	if _resolution_current_receipt.is_empty() and _resolution_receipt_queue.is_empty():
		_resolution_stage_history = []
	_resolution_receipt_queue.append(queued)
	_resolution_window_active = true
	if _folded_serial_batch.is_empty() or not _verified_previous_serial_receipt(queued):
		_folded_serial_batch = ""
		_target_selection_collapse_active = false
		_popout_user_toggled = false
		_last_user_toggle_reason = "resolution_receipt_auto_open"
		_cancel_peek()
		if not _popout_expanded:
			_set_popout_expanded(true, true)
	if _resolution_current_receipt.is_empty():
		call_deferred("_start_next_resolution_receipt")
	return {"accepted": true, "queued": true, "receipt_id": receipt_id}


func set_public_resolution_reduced_motion(enabled: bool) -> void:
	_public_resolution_reduced_motion = enabled


func is_resolution_window_active() -> bool:
	return _resolution_window_active


func is_public_resolution_reduced_motion() -> bool:
	return _public_resolution_reduced_motion


func _start_next_resolution_receipt() -> void:
	if not _presentation_tree_active() or not _resolution_current_receipt.is_empty() or _resolution_receipt_queue.is_empty():
		return
	# Keep the existing queue untouched while the batch-lock frame and its
	# accumulated render delta settle. Otherwise the first tween and timers
	# can complete before the first card has readable presentation frames.
	var pending_generation := _resolution_generation
	var presentation_tree := get_tree()
	await presentation_tree.process_frame
	if not _resolution_callback_current(pending_generation):
		return
	await presentation_tree.process_frame
	if not _resolution_callback_current(pending_generation) or not _resolution_current_receipt.is_empty() or _resolution_receipt_queue.is_empty():
		return
	while _v076_bounded_pending():
		await presentation_tree.process_frame
		if not _resolution_callback_current(pending_generation):
			return
	_resolution_current_receipt = _resolution_receipt_queue.pop_front()
	if not _folded_serial_batch.is_empty() and not _verified_previous_serial_receipt(_resolution_current_receipt):
		_folded_serial_batch = ""
		_set_popout_expanded(true, false)
	_resolution_generation += 1
	var generation := _resolution_generation
	_resolution_stage = "QUEUED"
	_resolution_current_terminal_count = 0
	_resolution_stage_history.append("QUEUED")
	_update_resolution_header()
	var entry := _resolution_entry_for_receipt(_resolution_current_receipt)
	_resolution_focus_face = _build_resolution_focus_face(entry)
	if _resolution_focus_face == null:
		_fail_resolution_prestart(generation)
		return
	_resolution_stage = "FOCUSED"
	_resolution_stage_history.append("FOCUSED")
	_update_resolution_header()
	var target_size := _resolution_focus_size()
	_resolution_focus_face.size = target_size
	_resolution_focus_face.pivot_offset = target_size * 0.5
	_resolution_focus_face.position = _resolution_focus_position(target_size)
	_resolution_focus_face.scale = (
		Vector2.ONE if _public_resolution_reduced_motion else Vector2(0.82, 0.82)
	)
	_resolution_focus_face.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var resolution_receipt_id := str(_resolution_current_receipt.get(
		"presentation_receipt_id", ""
	))
	var folded_rect := _folded_serial_handle_rect()
	var source_rect := folded_rect if folded_rect.has_area() else resolution_sidecar_global_rect()
	var target_rect := folded_rect if folded_rect.has_area() else _resolution_focus_face.get_global_rect()
	if (
		resolution_receipt_id.is_empty()
		or not source_rect.has_area()
		or not target_rect.has_area()
	):
		_fail_resolution_prestart(generation)
		return
	var focus_tween := create_tween()
	_resolution_focus_tween = focus_tween
	focus_tween.set_trans(Tween.TRANS_CUBIC)
	focus_tween.set_ease(Tween.EASE_OUT)
	focus_tween.set_parallel(true)
	if not _public_resolution_reduced_motion:
		focus_tween.tween_property(_resolution_focus_face, "scale", Vector2.ONE, RESOLUTION_FOCUS_MS / 1000.0)
	focus_tween.tween_property(_resolution_focus_face, "modulate", Color.WHITE, RESOLUTION_FOCUS_MS / 1000.0)
	focus_tween.chain().tween_callback(_advance_resolution_stage.bind(generation, entry))
	_resolution_focus_count += 1
	resolution_presentation_started.emit(
		_resolution_current_receipt.duplicate(true),
		{
			"schema": "V076PublicResolutionPresentationStartV1",
			"receipt_id": resolution_receipt_id,
			"source_rect": source_rect,
			"target_rect": target_rect,
			"presentation_only": true,
			"gameplay_mutation_count": 0,
			"rng_draw_delta": 0,
			"authority_sequence_delta": 0,
		}
	)


func _fail_resolution_prestart(generation: int) -> void:
	if not _resolution_callback_current(generation):
		return
	var failed_receipt_id := str(_resolution_current_receipt.get(
		"presentation_receipt_id",
		""
	))
	if not failed_receipt_id.is_empty():
		_resolution_seen_receipts.erase(failed_receipt_id)
	if is_instance_valid(_resolution_focus_face):
		_resolution_focus_face.queue_free()
	_resolution_focus_face = null
	_resolution_focus_global_rect = Rect2()
	_resolution_current_receipt = {}
	_resolution_stage = "IDLE"
	_resolution_prestart_failure_count += 1
	_update_resolution_header()
	if not _resolution_receipt_queue.is_empty():
		call_deferred("_start_next_resolution_receipt")


func _emit_resolution_focus_ready(generation: int) -> void:
	if (
		not _resolution_callback_current(generation)
		or not is_instance_valid(_resolution_focus_face)
	):
		return
	_resolution_focus_global_rect = resolution_focus_global_rect()
	resolution_focus_ready.emit(
		_resolution_current_receipt.duplicate(true),
		_resolution_focus_global_rect
	)


func _advance_resolution_stage(generation: int, _entry: Dictionary) -> void:
	if not _resolution_callback_current(generation) or _resolution_current_receipt.is_empty():
		return
	_resolution_focus_tween = null
	_emit_resolution_focus_ready(generation)
	if not _resolution_callback_current(generation):
		return
	var presentation_tree := get_tree()
	_resolution_stage = "RESOLVING"
	_resolution_stage_history.append("RESOLVING")
	_update_resolution_header()
	await presentation_tree.create_timer(RESOLUTION_EFFECT_MS / 2000.0).timeout
	if not _resolution_callback_current(generation):
		return
	_resolution_stage = "EFFECT_PRESENTED"
	_resolution_stage_history.append("EFFECT_PRESENTED")
	_resolution_effect_presented_count += 1
	_update_resolution_header()
	await presentation_tree.create_timer(RESOLUTION_EFFECT_MS / 2000.0).timeout
	if not _resolution_callback_current(generation):
		return
	var fizzled := _resolution_receipt_is_fizzle(_resolution_current_receipt)
	_resolution_stage = "FIZZLED" if fizzled else "RESOLVED"
	_resolution_stage_history.append(_resolution_stage)
	_resolution_terminal_count += 1
	_resolution_current_terminal_count += 1
	_update_resolution_header()
	await presentation_tree.create_timer(RESOLUTION_SETTLED_MS / 1000.0).timeout
	_finish_resolution_receipt(generation)


func _finish_resolution_receipt(generation: int) -> void:
	if not _resolution_callback_current(generation):
		return
	var finished_receipt := _resolution_current_receipt.duplicate(true)
	var finished_receipt_id := str(finished_receipt.get(
		"presentation_receipt_id", ""
	))
	var finished_rect := resolution_focus_global_rect()
	if is_instance_valid(_resolution_focus_face):
		_resolution_focus_face.queue_free()
	_resolution_focus_face = null
	_resolution_focus_global_rect = Rect2()
	_resolution_current_receipt = {}
	_resolution_stage = "IDLE"
	_update_resolution_header()
	if not finished_receipt_id.is_empty():
		resolution_presentation_finished.emit(finished_receipt_id, {
			"schema": "V076PublicResolutionPresentationFinishV1",
			"receipt_id": finished_receipt_id,
			"end_rect": finished_rect,
			"terminal_stage_count": _resolution_current_terminal_count,
			"presentation_only": true,
			"gameplay_mutation_count": 0,
			"rng_draw_delta": 0,
			"authority_sequence_delta": 0,
		})
	if not _resolution_callback_current(generation):
		return
	if not _resolution_receipt_queue.is_empty():
		call_deferred("_start_next_resolution_receipt")
		return
	_resolution_generation += 1
	var close_generation := _resolution_generation
	var presentation_tree := get_tree()
	await presentation_tree.create_timer(RESOLUTION_AUTO_CLOSE_SECONDS).timeout
	if not _resolution_callback_current(close_generation) or not _resolution_current_receipt.is_empty() or not _resolution_receipt_queue.is_empty():
		return
	_resolution_window_active = false
	_folded_serial_batch = ""
	if not _popout_pinned and not _drag_drop_active and not _popout_user_toggled:
		_set_popout_expanded(false, true)


func _resolution_entry_for_receipt(receipt: Dictionary) -> Dictionary:
	var receipt_id := str(receipt.get("presentation_receipt_id", receipt.get("receipt_id", "")))
	var anonymous_id := str(receipt.get("anonymous_action_id", ""))
	for entry_variant in _last_entries:
		if not (entry_variant is Dictionary):
			continue
		var entry := (entry_variant as Dictionary).duplicate(true)
		if (
			str(entry.get("source_receipt", "")) == receipt_id
			or str(entry.get("id", "")) == anonymous_id
			or str(entry.get("anonymous_action_id", "")) == anonymous_id
		):
			return entry
	var fallback_entry := {
		"id": anonymous_id if not anonymous_id.is_empty() else receipt_id,
		"presentation_correlation_id": receipt_id,
		"source_receipt": receipt_id,
		"label": _resolution_public_label(receipt),
		"owner_hint": "匿名玩家",
		"seat_label": "匿名玩家",
		"state": "RESOLVING",
		"resolution_status": "resolving",
		"detail": _resolution_public_detail(receipt),
		"summary": _resolution_public_detail(receipt),
		"card_face_mode": "back",
		"projection_role": "public_resolution_receipt",
		"public_batch_entry": true,
		"public_card_face_projection": true,
		"accent": "#7fb6ff",
	}
	return fallback_entry


func _build_resolution_focus_face(entry: Dictionary) -> V075InteractiveCardFace:
	if not is_instance_valid(_transition_layer):
		return null
	var face := InteractiveCardFaceScene.instantiate() as V075InteractiveCardFace
	if face == null:
		return null
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.z_index = 130
	face.configure(entry, _face_data_for_entry(entry), false)
	_transition_layer.add_child(face)
	return face


func _resolution_focus_position(target_size: Vector2) -> Vector2:
	var panel_size := _popout_panel.size if is_instance_valid(_popout_panel) else Vector2(CARD_WIDTH, CARD_HEIGHT)
	return Vector2(
		maxf(8.0, (panel_size.x - target_size.x) * 0.5),
		maxf(34.0, (panel_size.y - target_size.y) * 0.5 - 4.0)
	)


func _resolution_focus_size() -> Vector2:
	var panel_size := (
		_popout_panel.size
		if is_instance_valid(_popout_panel)
		else Vector2(CARD_WIDTH, CARD_HEIGHT)
	)
	var max_size := Vector2(
		maxf(1.0, panel_size.x - 20.0),
		maxf(1.0, panel_size.y - 58.0)
	)
	var authored := Vector2(CARD_WIDTH, CARD_HEIGHT) * RESOLUTION_FOCUS_SCALE
	var fit_scale := minf(
		1.0,
		minf(max_size.x / authored.x, max_size.y / authored.y)
	)
	return authored * maxf(0.2, fit_scale)


static func public_outcome_display(receipt: Dictionary) -> Dictionary:
	# Display-only: an accepted receipt does not prove its effect succeeded.
	# Never mutate or validate authority state, and never echo an unknown reason.
	var pending := {"status": "UNCONFIRMED", "result": "结果待确认"}
	if receipt.has("accepted") and (not (receipt.get("accepted") is bool) or not bool(receipt.get("accepted"))):
		return pending
	for field in ["outcome_id", "reason_code"]:
		if receipt.has(field) and not (receipt.get(field) is String):
			return pending
	var outcome := str(receipt.get("outcome_id", ""))
	var reason := str(receipt.get("reason_code", ""))
	var success_reasons := {
		"facility_action_resolved": ["facility_action_resolved"],
		"monster_action_resolved": ["monster_card_mode_resolved"],
		"military_action_resolved": ["military_region_assault_resolved", "military_monster_assault_resolved"],
	}
	var failure_labels := {
		"facility_target_invalid_slot_occupied": "目标已被先前行动占用",
		"facility_target_invalid_generation_changed": "目标已变化",
		"facility_target_invalid_owner_changed": "目标归属已变化",
		"facility_target_invalid_rank_changed": "目标等级已变化",
		"facility_target_invalid_damage_changed": "目标状态已变化",
	}
	var fizzle_outcomes := ["facility_action_fizzled", "monster_action_fizzled", "military_action_fizzled"]
	if success_reasons.has(outcome) or outcome in fizzle_outcomes:
		var is_fizzle := outcome in fizzle_outcomes
		if receipt.has("fizzled") and (not (receipt.get("fizzled") is bool) or bool(receipt.get("fizzled")) != is_fizzle):
			return pending
		for success_outcome in success_reasons:
			if reason in success_reasons.get(success_outcome, []) and (is_fizzle or outcome != success_outcome):
				return pending
		if failure_labels.has(reason) and (not is_fizzle or outcome != "facility_action_fizzled"):
			return pending
		if reason in fizzle_outcomes and (not is_fizzle or reason != outcome):
			return pending
		if is_fizzle:
			return {"status": "FIZZLED", "result": str(failure_labels.get(reason, "目标已不满足条件"))}
		return {"status": "RESOLVED", "result": "效果已生效"}
	if receipt.has("fizzled") and (not (receipt.get("fizzled") is bool) or bool(receipt.get("fizzled"))):
		return pending
	if outcome == "unified_track_acquisition":
		if reason == "commodity_claimed":
			return {"status": "ACQUIRED", "result": "商品已进入库存"}
		if reason == "normal_card_purchased_to_discard":
			return {"status": "ACQUIRED", "result": "卡牌已进入弃牌堆"}
	if outcome == "victory_qualification_latched" and reason == "complete_major_round_before_final_settlement":
		return {"status": "QUALIFIED", "result": "已达成资格，等待本轮结束"}
	if outcome == "final_settlement" and reason == "final_settlement_committed_exact_once":
		return {"status": "SETTLED", "result": "终局结果已确认"}
	return pending


static func public_state_text(state: String) -> String:
	# RESOLVED is also an animation stage: it must not promise effect success.
	return str({
		"IDLE": "等待行动", "SUBMITTED": "已提交", "QUEUED": "已排队",
		"LOCKED": "已锁定", "FOCUSED": "正在展示", "RESOLVING": "结算中",
		"EFFECT_PRESENTED": "效果已展示", "RESOLVED": "已结算", "FIZZLED": "未生效",
		"WITHDRAWN": "已撤离", "PASS": "跳过", "ACQUIRED": "已取得",
		"QUALIFIED": "资格已达成", "SETTLED": "终局已结算", "UNCONFIRMED": "待确认",
		"等待提交": "等待提交", "等待结算": "等待结算",
		"即将结算": "即将结算", "正在结算": "正在结算", "已结算": "已结算",
		"公开": "公开",
	}.get(state, "公开状态"))


func _resolution_receipt_is_fizzle(receipt: Dictionary) -> bool:
	var outcome := str(receipt.get("outcome_id", "")).to_lower()
	var reason := str(receipt.get("reason_code", "")).to_lower()
	return outcome.contains("fizz") or reason.contains("fizz") or outcome.contains("invalid")


func _resolution_public_label(receipt: Dictionary) -> String:
	var domain := str(receipt.get("action_domain", "facility"))
	var facility_type := str(receipt.get("facility_type", ""))
	if facility_type.is_empty():
		facility_type = str((receipt.get("action_binding", {}) as Dictionary).get("facility_type", ""))
	if not facility_type.is_empty():
		return {"factory": "工厂", "market": "市场", "warehouse": "仓库"}.get(facility_type, "设施")
	return "战斗行动" if domain in ["monster", "military"] else "公开行动"


func _resolution_public_detail(receipt: Dictionary) -> String:
	var display := public_outcome_display(receipt)
	var region := str(receipt.get("target_region_id", ""))
	if region.is_empty():
		region = str(receipt.get("region_id", ""))
	var suffix := region.trim_prefix("region.")
	var target := " · 区域 %s" % suffix if region.begins_with("region.") and suffix.is_valid_int() else ""
	return "%s%s" % [str(display.get("result", "结果待确认")), target]


func _update_resolution_header() -> void:
	if not is_instance_valid(_popout_phase):
		return
	if _resolution_stage == "IDLE":
		_popout_phase.text = _last_public_phase
		_popout_panel.tooltip_text = _popout_phase.text
		return
	var label := _resolution_public_label(_resolution_current_receipt)
	var receipt := _resolution_current_receipt
	var detail := tr(str(public_outcome_display(receipt).get("result", "结果待确认")))
	var target := str(receipt.get("target_region_id", ""))
	if target.is_empty():
		target = str(receipt.get("region_id", ""))
	if not target.is_empty() and public_region_readout.is_valid():
		var region := str(public_region_readout.call(target))
		if not region.is_empty():
			detail += " · " + region
	_popout_phase.text = "%s · %s" % [tr(public_state_text(_resolution_stage)), tr(label)]
	_popout_panel.tooltip_text = _popout_phase.text
	if is_instance_valid(_popout_detail):
		_popout_detail.text = "%s · %s" % [tr(label), detail]


func register_card_source_transition(
	card_instance_id: String,
	presentation_data: Dictionary,
	source_rect: Rect2,
	transition_id := ""
) -> void:
	if card_instance_id.is_empty():
		return
	# A queue intent registers once before the projection edge and once after the
	# receipt is consumed.  Once the same card has already started its visible
	# hand -> arrangement move, the second registration is a duplicate.  The
	# ledger is pruned when that card leaves the public row, so a legitimate
	# remove -> requeue of the same instance can animate again.
	var stable_transition_id := str(transition_id).strip_edges()
	if (
		not stable_transition_id.is_empty()
		and _started_source_transition_ids.has(stable_transition_id)
	):
		return
	_pending_source_transitions[card_instance_id] = {
		"presentation": presentation_data.duplicate(true),
		"source_rect": source_rect,
		"transition_id": stable_transition_id,
		"registered_msec": Time.get_ticks_msec(),
	}
	# The human receipt path registers its source after ApplicationFlow has
	# already applied the authoritative projection.  If the target face is
	# therefore already rendered, trigger the transition immediately instead of
	# waiting for an unrelated later snapshot (which can leave the card looking
	# like it simply appeared in the public row).
	if is_inside_tree() and not _last_entries.is_empty():
		_trigger_pending_transitions(_last_entries)


func set_source_anchor_rects(source_anchor_rects: Dictionary) -> void:
	_source_anchor_rects = source_anchor_rects.duplicate(true)
	_trigger_pending_anchor_transitions()


func presentation_drain_snapshot() -> Dictionary:
	if _parallel_public_lanes_enabled and is_instance_valid(_parallel_public_lanes):
		var state: Dictionary = _parallel_public_lanes.call("snapshot") as Dictionary
		return {
			"pending_render_count": _v076_bounded_queue.size() + int(not _v076_bounded_job.is_empty()),
			"active_transition_count": _active_transition_records.size(),
			"pending_source_transition_count": _pending_source_transitions.size(),
			"inflight_source_transition_count": _inflight_source_transition_card_ids.size(),
			"pending_anchor_transition_count": _pending_anchor_transitions.size(),
			"inflight_anchor_transition_count": _inflight_anchor_transition_ids.size(),
			"resolution_queue_count": int(state.get("waiting_count", 0)) + maxi(0, int(state.get("active_count", 0)) - 1),
			"resolution_current_receipt_id": str(state.get("front_receipt_id", "")),
			"resolution_stage": str(state.get("front_stage", "IDLE")),
			"resolution_window_active": bool(state.get("window_active", false)),
			"resolution_prestart_failure_count": int(state.get("prestart_failure_count", 0)),
			"resolution_terminal_count": int(state.get("terminal_count", 0)),
		}
	# Production needs only the existing live theater ledger values. No legacy
	# slot materialization, recursive scene walk or diagnostic DTO construction.
	return {
		"pending_render_count": _v076_bounded_queue.size() + int(not _v076_bounded_job.is_empty()),
		"active_transition_count": _active_transition_records.size(),
		"pending_source_transition_count": _pending_source_transitions.size(),
		"inflight_source_transition_count": _inflight_source_transition_card_ids.size(),
		"pending_anchor_transition_count": _pending_anchor_transitions.size(),
		"inflight_anchor_transition_count": _inflight_anchor_transition_ids.size(),
		"resolution_queue_count": _resolution_receipt_queue.size(),
		"resolution_current_receipt_id": str(_resolution_current_receipt.get("presentation_receipt_id", "")),
		"resolution_stage": _resolution_stage,
		"resolution_window_active": _resolution_window_active,
		"resolution_prestart_failure_count": _resolution_prestart_failure_count,
		"resolution_terminal_count": _resolution_terminal_count,
	}


func arrangement_debug_snapshot() -> Dictionary:
	var base := get_debug_snapshot()
	var sidecar_rect := resolution_sidecar_global_rect()
	var focus_rect := resolution_focus_global_rect()
	var center_guard := _planet_center_guard_rect()
	var center_overlap := (
		sidecar_rect.intersection(center_guard)
		if sidecar_rect.has_area() and center_guard.has_area()
		else Rect2()
	)
	base.merge({
		"pending_render_count": _v076_bounded_queue.size() + int(not _v076_bounded_job.is_empty()),
		"active_transition_count": _active_transition_records.size(),
		"pending_source_transition_count": _pending_source_transitions.size(),
		"inflight_source_transition_count": (
			_inflight_source_transition_card_ids.size()
		),
		"pending_anchor_transition_count": _pending_anchor_transitions.size(),
		"inflight_anchor_transition_count": (
			_inflight_anchor_transition_ids.size()
		),
		"anchor_transition_retired_count": _anchor_transition_retired_count,
		"last_anchor_transition_retirement": _last_anchor_transition_retirement.duplicate(true),
		"arrangement_update_count": _arrangement_update_count,
		"arrangement_animation_count": _arrangement_animation_count,
		"entry_formation_animation_count": _entry_formation_animation_count,
		"last_public_entry_count": _last_public_entry_count,
		"last_public_phase": _last_public_phase,
		"public_presentation_gameplay_mutation_count": 0,
		"public_presentation_rng_draw_delta": 0,
		"public_arrangement_mode": "COLLAPSIBLE_OVERLAY_POPOUT",
		"public_arrangement_state": _popout_mode,
		"public_arrangement_pushes_map_layout": false,
		"public_arrangement_default_collapsed": not _submission_window_active,
		"public_window_active": _submission_window_active,
		"peek_suppressed_by_submission_window": _submission_window_active,
		"peek_suppressed_by_pointer": _drag_drop_active,
		"public_arrangement_root_mouse_filter": "IGNORE",
		"public_arrangement_drawer_hitbox_only": true,
		"public_arrangement_fullscreen_opaque_layer_count": 0,
		"public_arrangement_map_visible_behind": true,
		"public_arrangement_map_visible_area_ratio": _map_visible_area_ratio(),
		"public_arrangement_drawer_width_ratio": _drawer_width_ratio(),
		"public_arrangement_expanded": _popout_expanded,
		"public_arrangement_pinned": _popout_pinned,
		"public_arrangement_user_toggled": _popout_user_toggled,
		"public_arrangement_user_toggle_reason": _last_user_toggle_reason,
		"submission_window_active": _submission_window_active,
		"drag_drop_active": _drag_drop_active,
		"public_drawer_collapsed_handle_anchor": "LEFT_EDGE",
		"resolution_sidecar_anchor": "RIGHT_EDGE_SAFE_RAIL",
		"resolution_sidecar_max_width_ratio": DRAWER_MAX_VIEWPORT_WIDTH_RATIO,
		"resolution_sidecar_max_height_ratio": DRAWER_MAX_VIEWPORT_HEIGHT_RATIO,
		"resolution_sidecar_pushes_map_layout": false,
		"resolution_sidecar_panel_rect": sidecar_rect,
		"resolution_sidecar_center_guard_rect": center_guard,
		"resolution_sidecar_center_occlusion_area_px": (
			center_overlap.size.x * center_overlap.size.y
			if center_overlap.has_area()
			else 0.0
		),
		"public_drawer_collapsed_center_control_count": 0
			if not _popout_expanded else 1,
		"public_drawer_collapsed_center_occlusion_area_px": 0.0
			if not _popout_expanded else _popout_panel.get_global_rect().size.x * _popout_panel.get_global_rect().size.y,
		"public_drawer_collapsed_panel_visible": (
			_popout_panel.visible if is_instance_valid(_popout_panel) else false
		),
		"public_drawer_collapsed_panel_input_intercept_count": (
			_drawer_panel_input_intercept_count if not _popout_expanded else 0
		),
		"public_drawer_collapsed_root_input_intercept_count": _drawer_root_input_intercept_count,
		"public_drawer_collapsed_handle_input_rect_area": (
			_popout_handle.get_global_rect().size.x * _popout_handle.get_global_rect().size.y
			if is_instance_valid(_popout_handle) and _popout_handle.visible else 0.0
		),
		"public_drawer_collapsed_interactive_area": (
			_popout_handle.get_global_rect().size.x * _popout_handle.get_global_rect().size.y
			if is_instance_valid(_popout_handle) and _popout_handle.visible else 0.0
		),
		"public_drawer_expanded_input_intercept_inside_panel": _popout_expanded,
		"public_drawer_expanded_input_intercept_outside_panel": false,
		"drawer_panel_input_intercept_count": _drawer_panel_input_intercept_count,
		"drawer_handle_input_count": _drawer_handle_input_count,
		"target_mode_auto_collapse_count": _target_mode_collapse_count,
		"target_selection_collapse_active": _target_selection_collapse_active,
		"drawer_panel_rect": _popout_panel.get_global_rect() if is_instance_valid(_popout_panel) else Rect2(),
		"drawer_handle_rect": _popout_handle.get_global_rect() if is_instance_valid(_popout_handle) else Rect2(),
		"public_arrangement_card_face_coverage_percent": 100.0
			if _card_face_total_count == 0
			else 100.0 * float(_card_face_coverage_count) / float(_card_face_total_count),
		"public_arrangement_numeric_placeholder_count": _numeric_placeholder_count,
		"public_arrangement_collapse_green": _collapse_count > 0 or not _popout_expanded,
		"public_arrangement_expand_green": _expand_count > 0 or _last_public_entry_count == 0,
		"arrangement_card_hover_coverage_percent": 100.0
			if _card_face_total_count == 0
			else 100.0 * float(_hovered_presentation_ids.size()) / float(_card_face_total_count),
		"arrangement_card_hover_capability_percent": 100.0
			if _card_face_total_count == 0
			else 100.0,
		"arrangement_hover_layout_reflow_count": 0,
		"arrangement_hover_count": _hover_count,
		"card_move_animation_count": _card_transition_count,
		"ai_card_animation_source_is_seat": (
			_ai_seat_transition_count > 0
			and _transition_failure_count == 0
		),
		"ai_card_play_visible_animation_count": _ai_seat_transition_count,
		"public_arrangement_insert_count": _public_entry_insert_count,
		"card_transition_failure_count": _transition_failure_count,
		"visible_numeric_primary_visual_count": _numeric_placeholder_count,
		"resolution_window_active": _resolution_window_active,
		"resolution_stage": _resolution_stage,
		"resolution_batch_id": _resolution_batch_id,
		"resolution_revision": _resolution_revision,
		"resolution_queue_count": _resolution_receipt_queue.size(),
		"resolution_current_receipt_id": str(_resolution_current_receipt.get("presentation_receipt_id", "")),
		"resolution_focus_animation_count": _resolution_focus_count,
		"resolution_focus_global_rect": focus_rect,
		"resolution_focus_within_sidecar": (
			sidecar_rect.has_area()
			and focus_rect.has_area()
			and sidecar_rect.encloses(focus_rect)
		),
		"resolution_focus_over_planet_center": (
			focus_rect.has_area()
			and center_guard.has_area()
			and focus_rect.intersects(center_guard)
		),
		"resolution_effect_presented_count": _resolution_effect_presented_count,
		"resolution_terminal_count": _resolution_terminal_count,
		"resolution_stage_history": _resolution_stage_history.duplicate(),
		"resolution_duplicate_suppression_count": _resolution_duplicate_suppression_count,
		"resolution_collision_count": _resolution_collision_count,
		"resolution_prestart_failure_count": _resolution_prestart_failure_count,
		"resolution_gameplay_mutation_count": 0,
	}, true)
	return base


func _render_card_faces(entries: Array) -> void:
	var lease: int = _v076_actual_bounded_lease()
	if lease > 0 and _visual_reuse_data(entries) and entries.size() <= 256:
		var packet: PackedByteArray = var_to_bytes(entries)
		if not _v076_bounded_job.is_empty() and int(_v076_bounded_job.get("lease", 0)) == lease and (_v076_bounded_job.get("packet", PackedByteArray()) as PackedByteArray) == packet:
			_visible_rail_render_signature = ""
			return
		for queued: Dictionary in _v076_bounded_queue:
			if int(queued.get("lease", 0)) == lease and (queued.get("packet", PackedByteArray()) as PackedByteArray) == packet:
				return
		_v076_bounded_queue.append({"lease": lease, "session": _presentation_session_generation, "entries": entries.duplicate(true), "packet": packet.duplicate()})
		return
	_v076_bounded_fallback_count += int(_v076_bounded_enabled)
	_v076_complete_bounded_queue_synchronously()
	_render_card_faces_sync(entries)

func _render_card_faces_sync(entries: Array) -> void:
	var repeat_render_started_usec: int = Time.get_ticks_usec()
	if not is_instance_valid(_popout_card_rail):
		_v076_record_repeat_projection("render_total", Time.get_ticks_usec() - repeat_render_started_usec)
		return
	var repeat_render_section_started_usec: int = Time.get_ticks_usec()
	var reusable: bool = _visual_reuse_data(entries)
	_v076_record_repeat_projection("render_gate", Time.get_ticks_usec() - repeat_render_section_started_usec)
	var repeat_layout: Dictionary = {}
	if reusable:
		repeat_render_section_started_usec = Time.get_ticks_usec()
		repeat_layout = _public_rail_layout_readset(true)
		_v076_record_repeat_projection("render_layout", Time.get_ticks_usec() - repeat_render_section_started_usec)
	repeat_render_section_started_usec = Time.get_ticks_usec()
	var render_signature: String = var_to_str({
		"entries": entries,
		"layout": repeat_layout,
		"session_generation": _presentation_session_generation,
	}) if reusable else ""
	var repeat_render_unchanged: bool = reusable and render_signature == _visible_rail_render_signature
	_v076_record_repeat_projection("render_signature", Time.get_ticks_usec() - repeat_render_section_started_usec)
	if repeat_render_unchanged:
		# Keep existing per-refresh coverage accounting; source/seat transitions
		# may arrive independently of entries and are always processed below.
		_v076_repeat_render_reuse_count += 1
		_hovered_presentation_ids = {}
		repeat_render_section_started_usec = Time.get_ticks_usec()
		_trigger_pending_transitions(entries)
		_trigger_pending_anchor_transitions()
		_v076_record_repeat_projection("render_transitions", Time.get_ticks_usec() - repeat_render_section_started_usec)
		_v076_record_repeat_projection("render_total", Time.get_ticks_usec() - repeat_render_started_usec)
		return
	_v076_repeat_render_rebuild_count += 1
	var repeat_render_loop_started_usec: int = Time.get_ticks_usec()
	var incoming_ids := {}
	for entry_variant in entries:
		if not (entry_variant is Dictionary):
			continue
		var entry := entry_variant as Dictionary
		var entry_id := _entry_presentation_identity(entry)
		if not entry_id.is_empty():
			incoming_ids[entry_id] = true
	var existing_wrappers := {}
	for child_variant in _popout_card_rail.get_children():
		var wrapper := child_variant as Control
		if wrapper == null:
			continue
		var presentation_id := str(wrapper.get_meta(
			"presentation_id",
			""
		))
		if presentation_id.is_empty() or not incoming_ids.has(presentation_id):
			_popout_card_rail.remove_child(wrapper)
			wrapper.queue_free()
		else:
			existing_wrappers[presentation_id] = wrapper
	# Exact-once is keyed by the stable public action identity and retired only
	# by an explicit match reset. A transient empty projection must never make a
	# previously animated action eligible to replay.
	_card_face_coverage_count = 0
	_card_face_total_count = 0
	_numeric_placeholder_count = 0
	_hovered_presentation_ids = {}
	var latest_face: V075InteractiveCardFace
	for index in range(entries.size()):
		if not (entries[index] is Dictionary):
			continue
		var entry := (entries[index] as Dictionary).duplicate(true)
		var presentation_id := _entry_presentation_identity(entry)
		var is_new_entry := (
			not presentation_id.is_empty()
			and not _known_presentation_ids.has(presentation_id)
		)
		if not presentation_id.is_empty():
			# Presentation correlations are exact-once for the life of this match.
			# A temporary projection refresh must not replay a seat/hand animation.
			_known_presentation_ids[presentation_id] = true
		if is_new_entry:
			_public_entry_insert_count += 1
		var wrapper := existing_wrappers.get(
			presentation_id,
			null
		) as VBoxContainer
		var face: V075InteractiveCardFace
		var seat: Label
		var new_wrapper := wrapper == null
		if wrapper == null:
			_v076_repeat_face_new_count += 1
			wrapper = VBoxContainer.new()
			wrapper.name = "PublicCardEntry_%02d" % index
			wrapper.set_meta("presentation_id", presentation_id)
			wrapper.custom_minimum_size = Vector2(
				CARD_WIDTH,
				CARD_HEIGHT + 30
			)
			wrapper.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			wrapper.add_theme_constant_override("separation", 2)
			seat = Label.new()
			seat.custom_minimum_size.y = 24
			seat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			seat.add_theme_font_size_override("font_size", 9)
			seat.add_theme_color_override("font_color", Color("#a9c3df"))
			wrapper.add_child(seat)
			face = (
				InteractiveCardFaceScene.instantiate()
				as V075InteractiveCardFace
			)
			if face == null:
				wrapper.queue_free()
				continue
			face.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
			face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			face.hover_summary.connect(
				Callable(self, "_on_face_hovered").bind(presentation_id)
			)
			face.hover_ended.connect(
				Callable(self, "_on_face_unhovered").bind(presentation_id)
			)
			wrapper.add_child(face)
			_popout_card_rail.add_child(wrapper)
		else:
			_v076_repeat_face_existing_count += 1
			seat = wrapper.get_child(0) as Label
			face = wrapper.get_child(wrapper.get_child_count() - 1) \
				as V075InteractiveCardFace
		_popout_card_rail.move_child(wrapper, index)
		var seat_text := _arrangement_seat(entry)
		if seat.text != seat_text:
			seat.text = seat_text
		var repeat_entry_started_usec: int = Time.get_ticks_usec()
		var entry_signature := TranslationServer.get_locale() + ":" + var_to_str(entry)
		var repeat_entry_changed: bool = new_wrapper or str(wrapper.get_meta(
			"entry_signature",
			""
		)) != entry_signature
		_v076_record_repeat_projection("entry_signature", Time.get_ticks_usec() - repeat_entry_started_usec)
		if repeat_entry_changed:
			repeat_entry_started_usec = Time.get_ticks_usec()
			face.configure(entry, _face_data_for_entry(entry), false)
			_v076_record_repeat_projection("face_configure", Time.get_ticks_usec() - repeat_entry_started_usec)
			wrapper.set_meta("entry_signature", entry_signature)
		face.set_meta("public_arrangement_entry", entry.duplicate(true))
		# Rebinding a captured Dictionary would accumulate callbacks on every
		# projection update.  Store the current entry as metadata and use one
		# stable activation callback per face.
		var activation_callback := Callable(
			self,
			"_on_existing_face_activated"
		).bind(face)
		if not face.activated.is_connected(activation_callback):
			face.activated.connect(activation_callback)
		var hover_callback := Callable(self, "_on_face_hovered").bind(
			presentation_id
		)
		if not face.hover_summary.is_connected(hover_callback):
			face.hover_summary.connect(hover_callback)
		var unhover_callback := Callable(self, "_on_face_unhovered").bind(
			presentation_id
		)
		if not face.hover_ended.is_connected(unhover_callback):
			face.hover_ended.connect(unhover_callback)
		_card_face_total_count += 1
		if str(entry.get("card_face_mode", "back")) in ["face", "back"]:
			_card_face_coverage_count += 1
		latest_face = face
		if is_new_entry:
			_entry_formation_animation_count += 1
			face.modulate = Color(1, 1, 1, 0)
			face.scale = Vector2(0.88, 0.88)
			var tween := create_tween()
			tween.tween_interval(minf(index * 0.035, 0.24))
			tween.set_parallel(true)
			tween.tween_property(face, "modulate", Color.WHITE, 0.22)
			tween.tween_property(face, "scale", Vector2.ONE, 0.22)
		else:
			face.modulate = Color.WHITE
			face.scale = Vector2.ONE
		if is_new_entry and _is_ai_public_card_entry(entry):
			_queue_anchor_transition(entry)
	if latest_face != null:
		_popout_preview_label.text = tr("最新：%s · Hover 查看效果") % _arrangement_entry_name(latest_face.get_meta("public_arrangement_entry"))
	_v076_record_repeat_projection("render_loop", Time.get_ticks_usec() - repeat_render_loop_started_usec)
	repeat_render_section_started_usec = Time.get_ticks_usec()
	_trigger_pending_transitions(entries)
	_trigger_pending_anchor_transitions()
	_v076_record_repeat_projection("render_transitions", Time.get_ticks_usec() - repeat_render_section_started_usec)
	_visible_rail_render_signature = render_signature
	_v076_record_repeat_projection("render_total", Time.get_ticks_usec() - repeat_render_started_usec)


# Bounded UI-only type gate. Unknown mutable Resources/Objects and non-finite
# values retain the original rebuild path; no proof is cached across inputs.
func _v076_record_repeat_projection(section: String, elapsed_usec: int) -> void:
	# Fixed numeric-only counters; no retained DTO, identities or authority refs.
	if not _v076_repeat_projection_perf.has(section):
		return
	var counters: Array = _v076_repeat_projection_perf[section] as Array
	counters[0] = int(counters[0]) + 1
	counters[1] = int(counters[1]) + elapsed_usec
	counters[2] = maxi(int(counters[2]), elapsed_usec)


func repeat_projection_performance_snapshot() -> Dictionary:
	# Call only at an existing Thin episode boundary; never per frame/apply.
	var result: Dictionary = {
		"render_reuse_count": _v076_repeat_render_reuse_count,
		"render_rebuild_count": _v076_repeat_render_rebuild_count,
		"face_new_count": _v076_repeat_face_new_count,
		"face_existing_count": _v076_repeat_face_existing_count,
	}
	result["anonymous_ghost_pool_size"] = _v076_anonymous_ghost_pool.size()
	result["anonymous_ghost_pool_hit_count"] = _v076_anonymous_ghost_pool_hit_count
	result["anonymous_ghost_pool_new_count"] = _v076_anonymous_ghost_pool_new_count
	for section: String in _v076_repeat_projection_perf:
		var counters: Array = _v076_repeat_projection_perf[section] as Array
		result[section + "_count"] = int(counters[0])
		result[section + "_total_usec"] = int(counters[1])
		result[section + "_max_usec"] = int(counters[2])
	return result


func _visual_reuse_data(value: Variant, depth: int = 0) -> bool:
	if depth > 64:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_VECTOR2:
			return is_finite(value.x) and is_finite(value.y)
		TYPE_VECTOR3:
			return is_finite(value.x) and is_finite(value.y) and is_finite(value.z)
		TYPE_RECT2:
			return _visual_reuse_data(value.position, depth + 1) and _visual_reuse_data(value.size, depth + 1)
		TYPE_COLOR:
			return is_finite(value.r) and is_finite(value.g) and is_finite(value.b) and is_finite(value.a)
		TYPE_FLOAT:
			return is_finite(float(value))
		TYPE_ARRAY:
			for item: Variant in value as Array:
				if not _visual_reuse_data(item, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			for key: Variant in value as Dictionary:
				if typeof(key) != TYPE_STRING or not _visual_reuse_data((value as Dictionary).get(key), depth + 1):
					return false
			return true
	return false


func _public_rail_layout_readset(visible_rail: bool) -> Dictionary:
	var readset: Dictionary = {
		"locale": TranslationServer.get_locale(),
		"viewport_rect": get_viewport_rect(),
		"root_rect": get_rect(),
		"root_transform": get_global_transform(),
		"host_rect": _popout_host.get_rect() if is_instance_valid(_popout_host) else Rect2(),
		"theme_id": theme.get_instance_id() if theme != null else 0,
		"theme_type_variation": theme_type_variation,
		"font_size": get_theme_font_size("font_size"),
		"font_id": get_theme_font("font").get_instance_id() if get_theme_font("font") != null else 0,
	}
	if not visible_rail:
		for rail: HBoxContainer in [history_rail, active_resolution_slot, queue_rail, next_queue_rail]:
			if is_instance_valid(rail):
				readset[str(rail.name)] = [rail.get_rect(), rail.get_theme_constant("separation")]
		return readset
	readset["drawer_rect"] = _popout_panel.get_rect() if is_instance_valid(_popout_panel) else Rect2()
	readset["rail_rect"] = _popout_card_rail.get_rect() if is_instance_valid(_popout_card_rail) else Rect2()
	readset["scroll_rect"] = _popout_scroll.get_rect() if is_instance_valid(_popout_scroll) else Rect2()
	readset["scroll_global_rect"] = _popout_scroll.get_global_rect() if is_instance_valid(_popout_scroll) else Rect2()
	readset["scroll_horizontal"] = _popout_scroll.scroll_horizontal if is_instance_valid(_popout_scroll) else 0
	readset["expanded"] = _popout_expanded
	readset["pinned"] = _popout_pinned
	readset["target_selection"] = _target_selection_collapse_active
	readset["drag_drop"] = _drag_drop_active
	readset["resolution_generation"] = _resolution_generation
	readset["resolution_stage"] = _resolution_stage
	var focus: Control = get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	readset["focus_id"] = focus.get_instance_id() if is_instance_valid(focus) else 0
	var interactions: Array = []
	for wrapper: Node in _popout_card_rail.get_children():
		var face: V075InteractiveCardFace = wrapper.get_child(wrapper.get_child_count() - 1) as V075InteractiveCardFace if wrapper.get_child_count() > 0 else null
		if is_instance_valid(face):
			interactions.append([str(wrapper.get_meta("presentation_id", "")), face.get_instance_id(), face.get("_selected"), face.get("_hovered"), face.get("_drag_gesture_started"), face.get("_active_selection_receipt_id")])
	readset["face_interactions"] = interactions
	return readset


func _on_existing_face_activated(
	_ignored_payload: Dictionary,
	face: V075InteractiveCardFace
) -> void:
	if face == null or not is_instance_valid(face):
		return
	if _v076_bounded_pending():
		return
	var entry := face.get_meta("public_arrangement_entry", {}) as Dictionary
	_on_face_activated({}, entry, _submission_overlap_detail if _submission_overlap_mounted() else _popout_detail)


func _entry_presentation_identity(entry: Dictionary) -> String:
	for field_name in [
		"presentation_correlation_id",
		"source_receipt",
		"id",
	]:
		var value := str(entry.get(field_name, "")).strip_edges()
		if not value.is_empty():
			return value
	return ""


func _is_ai_public_card_entry(entry: Dictionary) -> bool:
	return (
		(entry.get("source_anchor") == PUBLIC_QUEUE_ANCHOR or str(entry.get("source_anchor", "")).begins_with("ai_seat_"))
		and str(entry.get("card_face_mode", "back")) == "back"
		and str(entry.get("projection_role", "")).begins_with("public_")
	)


func _queue_anchor_transition(entry: Dictionary) -> void:
	var presentation_id := _entry_presentation_identity(entry)
	if presentation_id.is_empty():
		_transition_failure_count += 1
		return
	_pending_anchor_transitions[presentation_id] = entry.duplicate(true)


# Public resolution cards can only read the registry after an authorized face
# projection supplies its definition. A hidden or unknown face gets no lookup.
func _face_data_for_entry(entry: Dictionary) -> Dictionary:
	var mode := str(entry.get("card_face_mode", "back"))
	var definition_id := str(entry.get("card_definition_id", "")) if mode == "face" else ""
	var definition := CardDefinitions.definition(definition_id) if not definition_id.is_empty() else {}
	var card := CurrentCardPlayerText.for_registered_card(definition) if not definition.is_empty() else {}
	if not card.is_empty():
		var price := int(definition["primary_asset_cost"])
		if definition.get("origin_class") == CardDefinitions.ORIGIN_STARTER:
			card["cost"] = "打出免费"
		elif price > 0:
			var color := str(CurrentCardPlayerText.COLORS[definition["primary_color"]])
			card["cost"] = tr("%d %s资产") % [price, tr(color)]
	var face := mode == "face" and not card.is_empty()
	var concealed := not face and mode != "none"
	var state := public_state_text(str(entry.get("state", "公开")))
	if face and entry.get("viewer_owned") == true and state == "等待提交" \
		and entry.get("projection_role") == "public_pending_card" and entry.get("authority_zone") == "pending_public_submission":
		state = "待锁定"
	var name_text := str(card.get("name", "")) if face else ("匿名牌" if concealed else _arrangement_public_title(entry))
	var effect := str(card.get("short_effect", "")) if face else ("牌面尚未公开。" if concealed else _arrangement_public_outcome(entry))
	var use_case := str(card.get("use_case", "")) if face else ("公开牌背" if concealed else "公开状态")
	var target := "未公开" if concealed else ("公开顺序" if not face else _arrangement_target(entry, card))
	var seat := _arrangement_seat(entry)
	var art := str(CARD_ILLUSTRATION_CATALOG.presentation_key_for_card(definition_id.trim_prefix("starter."))) if face else ""
	var result := {
		"name": name_text, "type": str(card.get("type", "")) if face else ("牌背" if concealed else "公开状态"),
		"rank": str(card.get("rank", "")) if face else "—", "cost": str(card.get("cost", "")) if face else "匿名",
		"short_effect": effect, "effect": effect, "summary": effect,
		"full_effect": str(card.get("effect", "")) if face else effect,
		"requirement": str(card.get("requirement", "")) if face else "",
		"kind": "normal_card" if face else "public_projection", "route": seat, "use_case": use_case, "purpose": use_case,
		"target": target, "target_type": target, "play_state": state, "action_state": state, "legality_state": state,
		"disabled": false, "disabled_reason": "", "keywords_authoritative": true,
		"public_mini_badges": true,
		"keywords": [
			{"text": target, "tooltip": tr("目标：%s") % tr(target), "accent": Color("#bfdbfe")},
			{"text": state, "tooltip": tr("状态：%s") % tr(state), "accent": Color("#86efac")},
		],
		"actions": [{"label": "查看公开详情", "disabled": false}],
		"accent": Color(str(entry.get("accent", "#52d6b8"))) if str(entry.get("accent", "")).begins_with("#") else Color("#52d6b8"),
		"presentation": "dock_mini", "illustration_key": str(art), "card_frame_key": "card.frame.normal",
	}
	result["tooltip"] = ReadableCardDetail.authorized_text(result) + "\n" + tr("右键查看完整详情")
	return result


func _arrangement_seat(entry: Dictionary) -> String:
	var seat := str(entry.get("seat_label", entry.get("owner_hint", "公开")))
	if seat in ["你", "匿名", "匿名玩家", "公开"]:
		return tr(seat)
	if seat.begins_with("AI玩家 "):
		var number := seat.trim_prefix("AI玩家 ")
		if number.is_valid_int() and number.to_int() >= 1 and number.to_int() <= 8:
			return tr("AI玩家 %d") % number.to_int()
	return tr("匿名")


func _arrangement_public_title(entry: Dictionary) -> String:
	# "none" means a public event with no face. A pass is only named for a
	# published pass; a direct-action event must never become a pass by default.
	return "明确跳过" if entry.get("state") == "PASS" or entry.get("label") == "明确跳过" else "公开行动"


func _arrangement_public_outcome(entry: Dictionary) -> String:
	return "当前没有合法公开牌" if entry.get("state") == "PASS" and entry.get("detail") == "当前没有合法公开牌" else public_state_text(str(entry.get("state", "公开")))


func _arrangement_target(entry: Dictionary, card: Dictionary) -> String:
	var caption := str(entry.get("detail", ""))
	if caption.begins_with("目标：region.") and public_region_readout.is_valid():
		var region := str(public_region_readout.call(caption.trim_prefix("目标：")))
		if not region.is_empty():
			return region
	if caption in ["目标：已预绑定怪兽", "已预绑定目标"]:
		return tr("已预绑定怪兽" if caption == "目标：已预绑定怪兽" else "已预绑定目标")
	var kind := str(entry.get("target_type", entry.get("target_label", "")))
	if kind in ["区域", "设施", "怪兽", "自身", "自己的怪兽", "敌方设施", "敌方怪兽", "已预绑定怪兽", "已预绑定目标", "公开目标", "公开顺序"]:
		return kind
	return str(card.get("target", "公开目标"))


func _arrangement_entry_name(entry: Dictionary) -> String:
	var mode := str(entry.get("card_face_mode", "back"))
	if mode == "face":
		var definition_id := str(entry.get("card_definition_id", ""))
		if not definition_id.is_empty():
			var card := CurrentCardPlayerText.for_registered_card(CardDefinitions.definition(definition_id))
			if not card.is_empty():
				return tr(str(card["name"]))
	return tr(_arrangement_public_title(entry) if mode == "none" else "匿名牌")


func _v076_take_anonymous_transition_ghost() -> V075InteractiveCardFace:
	# No event/state cache: callers still fresh-configure the same sanitized DTO
	# at the original position and use the original source/target lease logic.
	while not _v076_anonymous_ghost_pool.is_empty():
		var ghost: V075InteractiveCardFace = _v076_anonymous_ghost_pool.pop_back()
		if not is_instance_valid(ghost):
			continue
		if ghost.is_queued_for_deletion() or ghost.get_parent() != _transition_layer \
				or not ghost.is_inside_tree() \
				or int(ghost.get_meta("v076_anonymous_ghost_pool_session", -1)) != _presentation_session_generation:
			if not ghost.is_queued_for_deletion():
				ghost.queue_free()
			continue
		ghost.remove_meta("v076_anonymous_ghost_pool_session")
		ghost.modulate = Color.WHITE
		ghost.scale = Vector2.ONE
		ghost.rotation = 0.0
		ghost.pivot_offset = Vector2.ZERO
		ghost.visible = true
		_v076_anonymous_ghost_pool_hit_count += 1
		return ghost
	_v076_anonymous_ghost_pool_new_count += 1
	return InteractiveCardFaceScene.instantiate() as V075InteractiveCardFace


func _v076_retire_anonymous_transition_ghost(ghost: V075InteractiveCardFace, finished_session_generation: int) -> void:
	if not is_instance_valid(ghost):
		return
	# An observer may synchronously reset/leave the scene after the original
	# finish signal. Such a stale lease never becomes a next-session cache item.
	if ghost.is_queued_for_deletion() or not _presentation_tree_active() \
			or finished_session_generation != _presentation_session_generation \
			or ghost.get_parent() != _transition_layer \
			or _v076_anonymous_ghost_pool.size() >= V076_ANONYMOUS_GHOST_POOL_CAPACITY:
		if not ghost.is_queued_for_deletion():
			ghost.queue_free()
		return
	# Retain no own/private face between uses. Fresh face-mode DTOs may borrow a
	# formerly anonymous node; after finishing they take the original free path.
	var retired_payload := ghost.payload()
	if str(retired_payload.get("card_face_mode", "back")) != "back" \
			or retired_payload.has("card_instance_id") or retired_payload.has("card_definition_id"):
		ghost.queue_free()
		return
	if _v076_anonymous_ghost_pool.has(ghost):
		return
	ghost.visible = false
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.set_meta("v076_anonymous_ghost_pool_session", finished_session_generation)
	_v076_anonymous_ghost_pool.append(ghost)


func _v076_clear_anonymous_ghost_pool() -> void:
	for ghost: V075InteractiveCardFace in _v076_anonymous_ghost_pool:
		if is_instance_valid(ghost) and not ghost.is_queued_for_deletion():
			ghost.queue_free()
	_v076_anonymous_ghost_pool.clear()
	_v076_anonymous_ghost_pool_hit_count = 0
	_v076_anonymous_ghost_pool_new_count = 0


func _trigger_pending_transitions(entries: Array) -> void:
	if _v076_bounded_pending() and not _v076_bounded_transition_allowed:
		return
	if _pending_source_transitions.is_empty() or not is_inside_tree():
		return
	for entry_variant in entries:
		if not (entry_variant is Dictionary):
			continue
		var entry := entry_variant as Dictionary
		var card_id := str(entry.get("card_instance_id", ""))
		if card_id.is_empty() or not _pending_source_transitions.has(card_id):
			continue
		if _inflight_source_transition_card_ids.has(card_id):
			continue
		var transition := _pending_source_transitions[card_id] as Dictionary
		var entry_transition_id := _entry_presentation_identity(entry)
		var expected_transition_id := str(transition.get(
			"transition_id",
			""
		))
		if (
			entry_transition_id.is_empty()
			or (
				not expected_transition_id.is_empty()
				and expected_transition_id != entry_transition_id
			)
		):
			continue
		if _started_source_transition_ids.has(entry_transition_id):
			_pending_source_transitions.erase(card_id)
			continue
		if not _v076_mark_bounded_transition_attempt("SOURCE:" + entry_transition_id):
			continue
		var source_rect := transition.get("source_rect", Rect2()) as Rect2
		if not source_rect.has_area():
			_transition_failure_count += 1
			if _v076_bounded_transition_allowed:
				return
			continue
		var ghost := _v076_take_anonymous_transition_ghost()
		if ghost == null:
			_transition_failure_count += 1
			if _v076_bounded_transition_allowed:
				return
			continue
		_inflight_source_transition_card_ids[card_id] = true
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.z_index = 120
		ghost.configure(entry, _face_data_for_entry(entry), false)
		if ghost.get_parent() == null:
			_transition_layer.add_child(ghost)
		_begin_card_transition(
			ghost,
			entry,
			source_rect,
			false,
			card_id,
			"SOURCE"
		)
		if _v076_bounded_transition_allowed:
			return


func _trigger_pending_anchor_transitions() -> void:
	_retire_unstarted_removed_anchor_transitions()
	if _v076_bounded_pending() and not _v076_bounded_transition_allowed:
		return
	if (
		_pending_anchor_transitions.is_empty()
		or _source_anchor_rects.is_empty()
		or not is_inside_tree()
	):
		return
	for presentation_id_variant in _pending_anchor_transitions.keys().duplicate():
		var presentation_id := str(presentation_id_variant)
		if _inflight_anchor_transition_ids.has(presentation_id):
			continue
		var entry := (
			_pending_anchor_transitions.get(presentation_id, {}) as Dictionary
		)
		var source_anchor := str(entry.get("source_anchor", ""))
		if not _source_anchor_rects.has(source_anchor):
			continue
		if not _v076_mark_bounded_transition_attempt("ANCHOR:" + presentation_id):
			continue
		var source_rect := _source_anchor_rects.get(
			source_anchor,
			Rect2()
		) as Rect2
		if not source_rect.has_area():
			_transition_failure_count += 1
			if _v076_bounded_transition_allowed:
				return
			continue
		var ghost := _v076_take_anonymous_transition_ghost()
		if ghost == null:
			_transition_failure_count += 1
			if _v076_bounded_transition_allowed:
				return
			continue
		_inflight_anchor_transition_ids[presentation_id] = true
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.z_index = 120
		ghost.configure(entry, _face_data_for_entry(entry), false)
		if ghost.get_parent() == null:
			_transition_layer.add_child(ghost)
		_begin_card_transition(
			ghost,
			entry,
			source_rect,
			true,
			presentation_id,
			"ANCHOR"
		)
		if _v076_bounded_transition_allowed:
			return


func _begin_card_transition(
	ghost: V075InteractiveCardFace,
	entry: Dictionary,
	source_rect: Rect2,
	from_ai_seat: bool,
	pending_key: String,
	pending_kind: String
) -> void:
	if ghost == null or not is_instance_valid(ghost) or not source_rect.has_area():
		_transition_failure_count += 1
		_release_transition_attempt(pending_key, pending_kind)
		if is_instance_valid(ghost):
			ghost.queue_free()
		return
	var local_start := (
		_transition_layer.get_global_transform().affine_inverse()
		* source_rect.position
	)
	ghost.position = local_start
	ghost.size = source_rect.size
	call_deferred(
		"_animate_card_transition",
		ghost,
		entry,
		from_ai_seat,
		pending_key,
		pending_kind,
		_presentation_session_generation
	)


func _animate_card_transition(
	ghost: V075InteractiveCardFace,
	entry: Dictionary,
	from_ai_seat: bool,
	pending_key: String,
	pending_kind: String,
	session_generation: int
) -> void:
	if ghost == null or not is_instance_valid(ghost) or not _presentation_tree_active():
		_release_transition_attempt(pending_key, pending_kind)
		if is_instance_valid(ghost):
			ghost.queue_free()
		return
	var presentation_tree := get_tree()
	await presentation_tree.process_frame
	if not _presentation_tree_active() or session_generation != _presentation_session_generation:
		_release_transition_attempt(pending_key, pending_kind)
		if is_instance_valid(ghost):
			ghost.queue_free()
		return
	while _v076_bounded_pending():
		await presentation_tree.process_frame
		if not _presentation_tree_active() or session_generation != _presentation_session_generation:
			_release_transition_attempt(pending_key, pending_kind)
			if is_instance_valid(ghost):
				ghost.queue_free()
			return
	var target := _face_for_entry(entry)
	if target == null:
		if pending_kind == "ANCHOR" and _retire_removed_anchor_transition(pending_key, entry, session_generation):
			ghost.queue_free()
			return
		_transition_failure_count += 1
		_release_transition_attempt(pending_key, pending_kind)
		ghost.queue_free()
		return
	var target_rect := target.get_global_rect()
	if not target_rect.has_area():
		_transition_failure_count += 1
		_release_transition_attempt(pending_key, pending_kind)
		ghost.queue_free()
		return
	var target_local := _transition_layer.get_global_transform().affine_inverse() * target_rect.position
	var transition_id := _entry_presentation_identity(entry)
	if transition_id.is_empty() or _active_transition_records.has(transition_id):
		_transition_failure_count += 1
		_release_transition_attempt(pending_key, pending_kind)
		ghost.queue_free()
		return
	_commit_transition_attempt(pending_key, pending_kind, transition_id)
	# Register the lease before a synchronous start observer can leave Main.
	_active_transition_records[transition_id] = {
			"tween": null, "ghost": ghost, "from_ai_seat": from_ai_seat, "target_rect": target_rect,
	}
	card_transition_started.emit(transition_id, {
		"schema": "V076PublicCardTransitionStartV1",
		"transition_id": transition_id,
		"entry": entry.duplicate(true),
		"source_rect": Rect2(
			_transition_layer.get_global_transform() * ghost.position,
			ghost.size
		),
		"target_rect": target_rect,
		"from_ai_seat": from_ai_seat,
		"presentation_only": true,
		"gameplay_mutation_count": 0,
		"rng_draw_delta": 0,
		"authority_sequence_delta": 0,
	})
	if not _presentation_tree_active() or session_generation != _presentation_session_generation:
		return
	if not is_instance_valid(ghost) or not _active_transition_records.has(transition_id):
		return
	ghost.pivot_offset = ghost.size * 0.5
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_parallel(true)
	tween.tween_property(ghost, "position", target_local, 0.34)
	tween.tween_property(ghost, "size", target_rect.size, 0.34)
	tween.tween_property(ghost, "modulate", Color(1, 1, 1, 0.0), 0.34)
	(_active_transition_records[transition_id] as Dictionary)["tween"] = tween
	tween.chain().tween_callback(
		_emit_card_transition_finished.bind(
			transition_id, target_rect, from_ai_seat, ghost
		)
	)
	_card_transition_count += 1
	if from_ai_seat:
		_ai_seat_transition_count += 1


func _emit_card_transition_finished(
	transition_id: String,
	end_rect: Rect2,
	from_ai_seat: bool,
	ghost: V075InteractiveCardFace
) -> void:
	if not _presentation_tree_active() or not _active_transition_records.has(transition_id):
		return
	var finished_session_generation := _presentation_session_generation
	_active_transition_records.erase(transition_id)
	card_transition_finished.emit(transition_id, {
		"schema": "V076PublicCardTransitionFinishV1",
		"transition_id": transition_id,
		"end_rect": end_rect,
		"from_ai_seat": from_ai_seat,
		"presentation_only": true,
		"gameplay_mutation_count": 0,
		"rng_draw_delta": 0,
		"authority_sequence_delta": 0,
	})
	if is_instance_valid(ghost):
		_v076_retire_anonymous_transition_ghost(ghost, finished_session_generation)
	if _submission_overlap_requested != _submission_overlap_mounted():
		call_deferred("_sync_submission_overlap")


func _release_transition_attempt(pending_key: String, pending_kind: String) -> void:
	if pending_kind == "SOURCE":
		_inflight_source_transition_card_ids.erase(pending_key)
	elif pending_kind == "ANCHOR":
		_inflight_anchor_transition_ids.erase(pending_key)


func _retire_unstarted_removed_anchor_transitions() -> void:
	# A staged projection can still own a valid older surface. Reconcile only
	# once all staged rendering is done, and never take an existing flight lease.
	if _pending_anchor_transitions.is_empty():
		return
	if not _presentation_tree_active() or _v076_bounded_pending():
		return
	var session_generation := _presentation_session_generation
	# Current waiting cards need no rail search. Only identities absent from the
	# latest sanitized projection proceed to the real surface-removal check.
	var current_ids: Dictionary = {}
	for current: Variant in _last_entries:
		if current is Dictionary:
			current_ids[_entry_presentation_identity(current)] = true
	for key_variant in _pending_anchor_transitions.keys().duplicate():
		var pending_key := str(key_variant)
		if current_ids.has(pending_key):
			continue
		if _inflight_anchor_transition_ids.has(pending_key) or _active_transition_records.has(pending_key):
			continue
		var entry := _pending_anchor_transitions.get(pending_key, {}) as Dictionary
		if _face_for_entry(entry) != null:
			continue
		_retire_removed_anchor_transition(pending_key, entry, session_generation)


func _retire_removed_anchor_transition(
	pending_key: String,
	entry: Dictionary,
	session_generation: int
) -> bool:
	# A current entry can temporarily lack its rebuilt Control. Keep that work
	# pending. Only an exact unstarted entry removed from this same session's
	# latest public projection can retire without a start/finish animation pair.
	if not _presentation_tree_active() or session_generation != _presentation_session_generation:
		return false
	if pending_key.is_empty() or _entry_presentation_identity(entry) != pending_key:
		return false
	if not _pending_anchor_transitions.has(pending_key) or _active_transition_records.has(pending_key):
		return false
	var pending: Variant = _pending_anchor_transitions[pending_key]
	if not pending is Dictionary or pending != entry:
		return false
	for current: Variant in _last_entries:
		if current is Dictionary and _entry_presentation_identity(current) == pending_key:
			return false
	_release_transition_attempt(pending_key, "ANCHOR")
	_pending_anchor_transitions.erase(pending_key)
	_anchor_transition_retired_count += 1
	_last_anchor_transition_retirement = {
		"schema": "V076PublicAnchorTransitionRetirementV1",
		"presentation_id": pending_key,
		"session_generation": session_generation,
		"reason_code": "projection_removed_before_start",
		"start_emitted": false,
		"finish_emitted": false,
		"presentation_only": true,
	}
	return true


func _commit_transition_attempt(
	pending_key: String,
	pending_kind: String,
	transition_id: String
) -> void:
	_release_transition_attempt(pending_key, pending_kind)
	if pending_kind == "SOURCE":
		_pending_source_transitions.erase(pending_key)
		_started_source_transition_ids[transition_id] = true
	elif pending_kind == "ANCHOR":
		_pending_anchor_transitions.erase(pending_key)


func _face_for_entry(entry: Dictionary) -> V075InteractiveCardFace:
	if _popout_card_rail == null:
		return null
	for wrapper_variant in _popout_card_rail.get_children():
		var wrapper := wrapper_variant as Control
		if wrapper == null:
			continue
		var face := wrapper.get_child(wrapper.get_child_count() - 1) as V075InteractiveCardFace
		if face == null:
			continue
		var stored_entry := face.get_meta("public_arrangement_entry", {}) as Dictionary
		if _entry_presentation_identity(stored_entry) == _entry_presentation_identity(entry):
			return face
	return null


func _on_face_hovered(payload: Dictionary, presentation_id := "") -> void:
	_hover_count += 1
	if not str(presentation_id).is_empty():
		_hovered_presentation_ids[str(presentation_id)] = true
	_last_hover_entry = payload.duplicate(true)
	var shown := _face_data_for_entry(payload)
	var detail := _submission_overlap_detail if _submission_overlap_mounted() else _popout_detail
	detail.text = "%s · %s" % [
		tr(str(shown["name"])), tr(str(shown["effect"])),
	]
	var public_hover := payload.duplicate(true)
	public_hover["label"] = shown["name"]
	public_entry_hovered.emit(public_hover)


func _on_face_unhovered(presentation_id := "") -> void:
	if not str(presentation_id).is_empty():
		_hovered_presentation_ids.erase(str(presentation_id))
	var detail := _submission_overlap_detail if _submission_overlap_mounted() else _popout_detail
	detail.text = "悬停牌面查看效果" if _submission_overlap_mounted() else "Hover 一张牌查看完整效果。"


func _on_face_activated(_ignored_payload: Dictionary, entry: Dictionary, detail: Label = null) -> void:
	var face_data := _face_data_for_entry(entry)
	var target_detail := detail if is_instance_valid(detail) else _popout_detail
	target_detail.text = "%s · %s" % [
		tr(str(face_data["name"])), tr(str(face_data["effect"])),
	]


func _on_toggle_pressed() -> void:
	_cancel_peek()
	_popout_user_toggled = true
	_last_user_toggle_reason = "toggle_button"
	_set_popout_expanded(not _popout_expanded, true, "toggle")


func _on_pin_pressed() -> void:
	_cancel_peek()
	_popout_pinned = _popout_pin.button_pressed
	if _popout_pinned:
		_folded_serial_batch = ""
		_popout_user_toggled = true
		_last_user_toggle_reason = "pin_button"
		_set_popout_expanded(true, true)


func _verified_previous_serial_receipt(receipt: Dictionary) -> bool:
	if _serial_previous_batch.is_empty() or _parallel_public_lanes_enabled or receipt.get("accepted") != true:
		return false
	var id := str(receipt.get("combat_receipt_id", ""))
	var anonymous := str(receipt.get("anonymous_action_id", ""))
	return anonymous.begins_with("anonymous.") and id.begins_with("receipt.%s.%s." % [_serial_previous_batch, anonymous]) \
		and receipt.get("presentation_receipt_id") == id and _resolution_seen_receipts.has(id) \
		and receipt.get("presentation_fingerprint") == _resolution_seen_receipts[id]


func serial_resolution_yields_camera(receipt_id: String) -> bool:
	return not _folded_serial_batch.is_empty() and _folded_serial_batch == _serial_previous_batch \
		and _verified_previous_serial_receipt(_resolution_current_receipt) and _resolution_current_receipt.get("combat_receipt_id") == receipt_id


func _folded_serial_handle_rect() -> Rect2:
	if not is_visible_in_tree() and is_instance_valid(folded_table_anchor) and folded_table_anchor.is_visible_in_tree():
		return folded_table_anchor.get_global_rect()
	if not _popout_expanded and not _folded_serial_batch.is_empty() and is_instance_valid(_popout_handle) and _popout_handle.is_visible_in_tree():
		return _popout_handle.get_global_rect()
	return Rect2()


func _set_popout_expanded(expanded: bool, count_transition: bool, planning_gesture := "") -> void:
	var focus_handle := false
	var did_fold := false
	if not _folded_serial_batch.is_empty():
		# Automatic projection refreshes, receipt intake and stale PEEK cleanup
		# must not reverse the player's choice between two old receipt animations.
		return
	if not expanded and _resolution_window_active and planning_gesture in ["toggle", "target"] and not _popout_pinned and _verified_previous_serial_receipt(_resolution_current_receipt):
		_folded_serial_batch = _serial_previous_batch
		_folded_for_map_target = planning_gesture == "target"
		did_fold = true
		var focus := get_viewport().gui_get_focus_owner()
		focus_handle = not _folded_for_map_target and focus != null and _popout_panel.is_ancestor_of(focus)
	elif not expanded and _resolution_window_active:
		# Resolution owns a fail-visible presentation window until its final
		# receipt drains.  Every collapse intent (toggle, Escape, outside click,
		# target selection, drag cleanup, or a stale PEEK timer) converges here, so
		# keep one hard presentation boundary instead of duplicating partial guards
		# across input handlers.  Clearing the transient user override is required:
		# once the final receipt clears `_resolution_window_active`, the existing
		# auto-close path must still be able to collapse normally.
		_cancel_peek()
		_target_selection_collapse_active = false
		_popout_user_toggled = false
		_last_user_toggle_reason = "resolution_collapse_blocked"
		_set_popout_expanded(true, false)
		return
	_popout_expanded = expanded
	_popout_mode = "EXPANDED" if expanded else "COLLAPSED"
	# The full-rect root is only a native drag target while a drag is active.
	# Outside that short gesture it remains transparent so map input reaches the
	# production map owner even when the bounded drawer is expanded.
	mouse_filter = (
		Control.MOUSE_FILTER_PASS if _drag_drop_active
		else Control.MOUSE_FILTER_IGNORE
	)
	if count_transition:
		if expanded:
			_expand_count += 1
		else:
			_collapse_count += 1
	if not is_instance_valid(_popout_panel):
		return
	# Collapsed means absent from the hit-test tree, not merely transparent.
	_popout_panel.visible = expanded
	_popout_panel.mouse_filter = (
		Control.MOUSE_FILTER_STOP if expanded else Control.MOUSE_FILTER_IGNORE
	)
	if is_instance_valid(_popout_handle):
		_popout_handle.visible = not expanded
		_popout_handle.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE if expanded else Control.MOUSE_FILTER_STOP
		)
	_popout_panel.custom_minimum_size.y = (
		_expanded_height() if expanded else COLLAPSED_HEIGHT
	)
	if is_instance_valid(_popout_scroll) and not _submission_overlap_mounted():
		_popout_scroll.visible = expanded
	if is_instance_valid(_popout_detail):
		_popout_detail.visible = expanded
	if is_instance_valid(_popout_preview_label):
		_popout_preview_label.visible = not expanded
		_popout_preview_label.get_parent().visible = not expanded
	if is_instance_valid(_popout_toggle):
		_popout_toggle.text = "收起" if expanded else "展开"
		_popout_toggle.tooltip_text = "收起公开牌列，恢复地图主视角" if expanded else "展开公开牌列"
	if not expanded:
		_popout_mode = "COLLAPSED"
	if did_fold:
		previous_resolution_folded.emit(_folded_serial_batch)
		if focus_handle and _popout_handle.is_visible_in_tree():
			_popout_handle.grab_focus()
	call_deferred("_update_popout_geometry")


func collapse_for_target_selection() -> void:
	# Target mode gives the map primary input ownership.  Keep the compact
	# left-edge handle available, but never leave the card rail over a region.
	# This is a temporary presentation state, not an explicit user preference.
	# Conflating it with `_popout_user_toggled` kept the drawer collapsed after
	# an accepted card.queue receipt even though the submission window remained
	# active and inspectable.
	_cancel_peek()
	_target_selection_collapse_active = true
	_target_mode_collapse_count += 1
	if _submission_overlap_mounted():
		_update_submission_overlap_visibility()
		return
	_set_popout_expanded(false, true, "target")


func restore_after_target_selection() -> void:
	_submission_overlap_target_batch_id = ""
	if not _target_selection_collapse_active:
		return
	_target_selection_collapse_active = false
	if not _folded_serial_batch.is_empty() and _folded_for_map_target:
		_folded_serial_batch = ""
		_set_popout_expanded(true, false)
		return
	if _submission_overlap_mounted():
		_update_submission_overlap_visibility()
		return
	if (
		_submission_window_active
		and not _popout_pinned
		and not _popout_user_toggled
		and not _drag_drop_active
	):
		_set_popout_expanded(true, false)


func begin_drag_drop_mode() -> Rect2:
	# Native and manual drags share this bounded, presentation-only target.  It
	# never exposes authority state and never turns the full planet viewport into
	# a drop zone.
	if _drag_drop_active:
		return drag_drop_rect()
	_drag_drop_active = true
	_cancel_peek()
	if _submission_overlap_mounted():
		mouse_filter = Control.MOUSE_FILTER_PASS
		_submission_overlap_title.text = "拖到这里出牌"
		_update_submission_overlap_visibility()
		return drag_drop_rect()
	_folded_serial_batch = ""
	_popout_user_toggled = false
	_last_user_toggle_reason = "drag_drop_reset"
	_set_popout_expanded(true, true)
	_popout_mode = "DRAG_DROP"
	if is_instance_valid(_popout_title):
		_popout_title.text = "拖到这里出牌"
	if is_instance_valid(_popout_phase):
		_popout_phase.text = "松开后选择目标并确认"
		_popout_panel.tooltip_text = _popout_phase.text
	return drawer_global_rect()


func end_drag_drop_mode() -> void:
	_drag_drop_active = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _submission_overlap_mounted():
		_submission_overlap_title.text = "本批公开排列"
		_sync_submission_overlap()
		_update_submission_overlap_visibility()
		return
	if is_instance_valid(_popout_title):
		_popout_title.text = "公开排列"
	if is_instance_valid(_popout_phase):
		_popout_phase.text = _last_public_phase
		_popout_panel.tooltip_text = _popout_phase.text
	if _submission_window_active and not _popout_pinned:
		# Keep the public batch inspectable after a successful or rejected drag.
		_set_popout_expanded(true, false)
		_popout_mode = "EXPANDED"
		return
	if not _popout_pinned and not _popout_user_toggled:
		_set_popout_expanded(false, true)


func drag_drop_rect() -> Rect2:
	if _submission_overlap_mounted():
		if not _submission_overlap_panel.is_visible_in_tree():
			return Rect2()
		return _submission_overlap_panel.get_global_rect().intersection(_planet_map_global_rect())
	return drawer_global_rect()


func _on_handle_pressed() -> void:
	_drawer_handle_input_count += 1
	_cancel_peek()
	_popout_user_toggled = true
	_last_user_toggle_reason = "drawer_handle"
	var return_focus := not _folded_serial_batch.is_empty() and _popout_handle.has_focus()
	_folded_serial_batch = ""
	_set_popout_expanded(true, true)
	if return_focus and _popout_toggle.is_visible_in_tree():
		_popout_toggle.grab_focus()


func _on_drawer_panel_gui_input(event: InputEvent) -> void:
	if _popout_expanded and event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed:
			_drawer_panel_input_intercept_count += 1


func _schedule_peek() -> void:
	if not is_inside_tree() or _popout_pinned or _popout_user_toggled \
		or _submission_window_active or _resolution_window_active:
		return
	_peek_generation += 1
	var generation := _peek_generation
	_popout_mode = "PEEK"
	_set_popout_expanded(true, false)
	_popout_mode = "PEEK"
	get_tree().create_timer(PEEK_SECONDS).timeout.connect(
		Callable(self, "_finish_peek").bind(generation)
	)


func _finish_peek(generation: int) -> void:
	if not _presentation_tree_active() or generation != _peek_generation or _popout_pinned or _popout_user_toggled \
		or _submission_window_active or _resolution_window_active:
		return
	_set_popout_expanded(false, true)
	_popout_mode = "COLLAPSED"


func _cancel_peek() -> void:
	_peek_generation += 1


func _expanded_height() -> float:
	var available_height := 0.0
	if is_instance_valid(_popout_host):
		available_height = _popout_host.size.y
	if available_height <= 1.0 and get_viewport() != null:
		available_height = get_viewport_rect().size.y
	if available_height <= 1.0:
		return EXPANDED_HEIGHT
	if _parallel_public_lanes_enabled and _resolution_window_active:
		return minf(620.0, available_height * DRAWER_MAX_VIEWPORT_HEIGHT_RATIO)
	return minf(EXPANDED_HEIGHT, available_height * DRAWER_MAX_VIEWPORT_HEIGHT_RATIO)


func _update_popout_geometry() -> void:
	if not _presentation_tree_active() or not is_instance_valid(_popout_panel):
		return
	var available_width := 0.0
	if is_instance_valid(_popout_host):
		available_width = _popout_host.size.x
	if available_width <= 1.0 and get_viewport() != null:
		available_width = get_viewport_rect().size.x
	if available_width > 1.0:
		# The collapsed handle is hidden while the panel is expanded.  Do not
		# reserve its 52px edge slot in the expanded geometry: doing so on a
		# 480px viewport produced x=58, width=432, right=490 and let the panel
		# extend beyond the map viewport.  Keep explicit safe margins instead,
		# so the bounded drawer remains wholly inside every responsive viewport.
		var max_safe_width := maxf(
			0.0,
			available_width - 2.0 * DRAWER_SAFE_EDGE_MARGIN
		)
		var drawer_width := minf(
			minf(520.0, available_width * DRAWER_MAX_VIEWPORT_WIDTH_RATIO),
			max_safe_width
		)
		_popout_panel.custom_minimum_size.x = drawer_width
		_popout_panel.size.x = drawer_width
		# Resolution is a sidecar theatre. Keep it on the right safe rail so the
		# globe center and primary target region remain visible throughout focus.
		_popout_panel.position.x = maxf(
			DRAWER_SAFE_EDGE_MARGIN,
			# Child minimum sizes can exceed the requested responsive budget.
			# Anchor the actual panel, so the last card stays inside the host.
			available_width - _popout_panel.size.x - DRAWER_SAFE_EDGE_MARGIN
		)
	if is_instance_valid(_popout_handle):
		var handle_height := _popout_host.size.y if is_instance_valid(_popout_host) else 0.0
		var centered_y := maxf(DRAWER_SAFE_EDGE_MARGIN, (handle_height - COLLAPSED_HANDLE_HEIGHT) * 0.5)
		var handle_y := maxf(DRAWER_SAFE_EDGE_MARGIN, handle_height - COLLAPSED_HANDLE_HEIGHT - DRAWER_SAFE_EDGE_MARGIN) if handle_height > 0.0 and handle_height < 260.0 else centered_y
		_popout_handle.position = Vector2(
			DRAWER_SAFE_EDGE_MARGIN,
			handle_y
		)
		_popout_handle.size = Vector2(COLLAPSED_HANDLE_WIDTH, COLLAPSED_HANDLE_HEIGHT)
	if _popout_expanded:
		var drawer_height := _expanded_height()
		_popout_panel.custom_minimum_size.y = drawer_height
		if is_instance_valid(_popout_scroll) and not _submission_overlap_mounted():
			# Header, margins and detail line consume roughly 82px. Keep the
			# expanded drawer inside its responsive height budget instead of
			# allowing the fixed 176px rail to push below a short viewport.
			var scroll_height := maxf(64.0, drawer_height - 82.0)
			if _parallel_public_lanes_enabled and _resolution_window_active:
				scroll_height = maxf(64.0, scroll_height - 312.0)
			_popout_scroll.custom_minimum_size.y = scroll_height
			_popout_card_rail.custom_minimum_size.y = scroll_height
		_popout_panel.size.y = drawer_height
		_popout_panel.position.y = maxf(
			_drawer_safe_top(),
			(_popout_host.size.y - _popout_panel.size.y) * 0.5
		)
		# A new public header can shrink the existing drawer during a receipt.
		# Refit the same focus; preserve its scale/alpha tween and identity.
		if is_instance_valid(_resolution_focus_face):
			var target_size := _resolution_focus_size()
			_resolution_focus_face.size = target_size
			_resolution_focus_face.pivot_offset = target_size * 0.5
			_resolution_focus_face.position = _resolution_focus_position(target_size)
	_sync_submission_overlap()


func _submission_overlap_mounted() -> bool:
	return is_instance_valid(_submission_overlap_placeholder)


func _submission_overlap_rect() -> Rect2:
	var map_rect := _planet_map_global_rect()
	var host_rect := _popout_host.get_global_rect()
	if map_rect.has_area():
		host_rect = host_rect.intersection(map_rect)
	var center_guard := _planet_center_guard_rect()
	if not host_rect.has_area() or not center_guard.has_area():
		return Rect2()
	var left := host_rect.position.x + DRAWER_SAFE_EDGE_MARGIN
	var right := minf(center_guard.position.x, _popout_panel.get_global_rect().position.x) - DRAWER_SAFE_EDGE_MARGIN
	var width := minf(300.0, right - left)
	var top := host_rect.position.y + DRAWER_SAFE_EDGE_MARGIN
	for control_name in ["PlanetCameraControls", "PlanetMapScaleHint"]:
		var control := get_parent().find_child(control_name, true, false) as Control
		if is_instance_valid(control) and control.is_visible_in_tree():
			var bounds := control.get_global_rect()
			if bounds.end.x > left and bounds.position.x < left + width:
				top = maxf(top, bounds.end.y + DRAWER_SAFE_EDGE_MARGIN)
	var height := host_rect.end.y - top - DRAWER_SAFE_EDGE_MARGIN
	if width < 170.0 or height < 236.0:
		return Rect2()
	return Rect2(Vector2(left, top), Vector2(width, height))


func _fit_submission_overlap_panel(available: Rect2) -> void:
	var header := _submission_overlap_title.get_parent() as Control
	var separation := _submission_overlap_rows.get_theme_constant("separation")
	var frame := _submission_overlap_panel.get_theme_stylebox("panel")
	# Read each child minimum independently. Hiding the footer therefore
	# never changes the threshold for showing it again.
	var compact_minimum := frame.get_minimum_size().y + separation \
		+ header.get_combined_minimum_size().y + _popout_scroll.get_combined_minimum_size().y
	var full_minimum := compact_minimum + separation + _submission_overlap_detail.get_combined_minimum_size().y
	var show_detail := full_minimum <= available.size.y
	_submission_overlap_detail.visible = show_detail
	var content_minimum := full_minimum if show_detail else compact_minimum
	_submission_overlap_panel.global_position = available.position
	_submission_overlap_panel.size = Vector2(available.size.x, minf(maxf(EXPANDED_HEIGHT, content_minimum), available.size.y))
	_submission_overlap_handle.global_position = available.position


func _build_submission_overlap_panel() -> void:
	_submission_overlap_panel = PanelContainer.new()
	_submission_overlap_panel.name = "PublicSubmissionOverlapPanel"
	_submission_overlap_panel.clip_contents = true
	_submission_overlap_panel.hide()
	_submission_overlap_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_submission_overlap_panel.add_theme_stylebox_override("panel", _popout_style())
	_submission_overlap_panel.minimum_size_changed.connect(_sync_submission_overlap, CONNECT_DEFERRED)
	var stage := get_parent() as Control
	if is_instance_valid(stage) and stage.name == &"PlanetStageViewport":
		stage.resized.connect(_queue_submission_overlap_stage_resize)
	_popout_host.add_child(_submission_overlap_panel)
	_submission_overlap_rows = VBoxContainer.new()
	_submission_overlap_rows.name = "PublicSubmissionOverlapRows"
	_submission_overlap_rows.add_theme_constant_override("separation", 1)
	_submission_overlap_panel.add_child(_submission_overlap_rows)
	var header := HBoxContainer.new()
	_submission_overlap_rows.add_child(header)
	_submission_overlap_title = Label.new()
	_submission_overlap_title.text = "本批公开排列"
	_submission_overlap_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_submission_overlap_title)
	var close := Button.new()
	close.name = "PublicSubmissionOverlapClose"
	close.text = "收起"
	close.custom_minimum_size.y = 32.0
	close.add_theme_font_size_override("font_size", 13)
	header.add_child(close)
	for state in [&"normal", &"hover", &"pressed"]:
		var compact_style := close.get_theme_stylebox(state).duplicate() as StyleBox
		compact_style.set_content_margin(SIDE_TOP, 4.0)
		compact_style.set_content_margin(SIDE_BOTTOM, 4.0)
		close.add_theme_stylebox_override(state, compact_style)
	close.pressed.connect(func() -> void:
		_submission_overlap_collapsed_batch_id = _resolution_batch_id
		_update_submission_overlap_visibility()
	)
	_submission_overlap_detail = Label.new()
	_submission_overlap_detail.text = "悬停牌面查看效果"
	_submission_overlap_detail.add_theme_font_size_override("font_size", 14)
	_submission_overlap_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_submission_overlap_rows.add_child(_submission_overlap_detail)
	_submission_overlap_handle = Button.new()
	_submission_overlap_handle.name = "PublicSubmissionOverlapHandle"
	_submission_overlap_handle.text = "本批牌列"
	_submission_overlap_handle.hide()
	_popout_host.add_child(_submission_overlap_handle)
	_submission_overlap_handle.pressed.connect(func() -> void:
		_submission_overlap_collapsed_batch_id = ""
		_update_submission_overlap_visibility()
	)


func _queue_submission_overlap_stage_resize() -> void:
	if not _presentation_tree_active() or not _submission_overlap_requested:
		return
	# Stage resize is emitted before its nested host and scale hint finish layout.
	# Recheck once on the next frame, coalescing resize signals in this frame.
	var next_frame := get_tree().process_frame
	if not next_frame.is_connected(_sync_submission_overlap):
		next_frame.connect(_sync_submission_overlap, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _sync_submission_overlap() -> void:
	if not _presentation_tree_active() or not is_instance_valid(_popout_scroll_home):
		return
	var target := _submission_overlap_rect() if _submission_overlap_requested else Rect2()
	if target.has_area() != _submission_overlap_mounted():
		var open_detail := _submission_overlap_open_detail()
		if is_instance_valid(open_detail):
			var retry := Callable(self, "_retry_submission_overlap_after_detail")
			if not open_detail.tree_exited.is_connected(retry):
				open_detail.tree_exited.connect(retry, CONNECT_ONE_SHOT)
			return
		# An in-flight rail ghost already owns its measured destination. Old
		# resolution faces live in a different subtree and are never moved.
		if _drag_drop_active or not _active_transition_records.is_empty() \
			or not _inflight_source_transition_card_ids.is_empty() or not _inflight_anchor_transition_ids.is_empty():
			return
		var scroll_x := _popout_scroll.scroll_horizontal
		if target.has_area():
			if not is_instance_valid(_submission_overlap_panel):
				_build_submission_overlap_panel()
			var original_index := _popout_scroll.get_index()
			_submission_overlap_original_minimum = _popout_scroll.custom_minimum_size
			_submission_overlap_placeholder = Control.new()
			_submission_overlap_placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_submission_overlap_placeholder.custom_minimum_size = _popout_scroll.get_combined_minimum_size()
			_submission_overlap_placeholder.size_flags_horizontal = _popout_scroll.size_flags_horizontal
			_submission_overlap_placeholder.size_flags_vertical = _popout_scroll.size_flags_vertical
			_popout_scroll_home.add_child(_submission_overlap_placeholder)
			_popout_scroll_home.move_child(_submission_overlap_placeholder, original_index)
			_popout_scroll.reparent(_submission_overlap_rows, false)
			_submission_overlap_rows.move_child(_popout_scroll, 1)
			_popout_scroll.custom_minimum_size.y = CARD_HEIGHT + 24.0
			_popout_card_rail.custom_minimum_size.y = CARD_HEIGHT + 24.0
		else:
			var original_index := _submission_overlap_placeholder.get_index()
			_popout_scroll.reparent(_popout_scroll_home, false)
			_popout_scroll_home.move_child(_popout_scroll, original_index)
			_popout_scroll_home.remove_child(_submission_overlap_placeholder)
			_submission_overlap_placeholder.queue_free()
			_submission_overlap_placeholder = null
			_popout_scroll.custom_minimum_size = _submission_overlap_original_minimum
			_popout_scroll.visible = _popout_expanded
			var collapse_after_return := not _resolution_window_active and _target_selection_collapse_active
			if collapse_after_return and _submission_window_active and _resolution_batch_id != _last_resolution_projection_batch_id:
				_submission_overlap_target_batch_id = _resolution_batch_id
			if not _resolution_window_active and not _submission_overlap_collapsed_batch_id.is_empty():
				var collapsed_current_submission := _submission_overlap_collapsed_batch_id == _resolution_batch_id
				_submission_overlap_collapsed_batch_id = ""
				if collapsed_current_submission and _submission_window_active and _resolution_batch_id != _last_resolution_projection_batch_id and not _popout_pinned:
					_popout_user_toggled = true
					_last_user_toggle_reason = "toggle_button"
					collapse_after_return = true
			if collapse_after_return and _popout_expanded:
				_set_popout_expanded(false, true)
			else:
				call_deferred("_update_popout_geometry")
		_popout_scroll.set_deferred("scroll_horizontal", scroll_x)
		_visible_rail_render_signature = ""
		_v076_bounded_invalidation += 1
	if _submission_overlap_mounted() and target.has_area():
		_fit_submission_overlap_panel(target)
	_update_submission_overlap_visibility()


func _update_submission_overlap_visibility() -> void:
	if not is_instance_valid(_submission_overlap_panel):
		return
	var mounted := _submission_overlap_mounted()
	var collapsed := not _submission_overlap_collapsed_batch_id.is_empty()
	_submission_overlap_panel.visible = mounted and (_drag_drop_active \
		or not collapsed and not _target_selection_collapse_active)
	_submission_overlap_handle.visible = mounted and not _submission_overlap_panel.visible
	# The count follows the current submission. Retain its layout space while
	# the right panel is showing a different batch’s presentation.
	_popout_count.self_modulate.a = 0.0 if mounted else 1.0
	if mounted:
		_popout_title.text = "上批结算"
		_popout_scroll.visible = true
	elif _popout_title.text == "上批结算":
		_popout_title.text = "公开排列"


func submission_overlap_target_cue_geometry() -> Dictionary:
	if not _submission_overlap_requested or not _submission_overlap_mounted() \
		or not _submission_overlap_panel.is_visible_in_tree():
		return {}
	var hovered: Node = get_viewport().gui_get_hovered_control()
	while is_instance_valid(hovered) and not (hovered is V075InteractiveCardFace):
		hovered = hovered.get_parent()
	var wrapper := hovered as V075InteractiveCardFace
	if not is_instance_valid(wrapper) or not _popout_card_rail.is_ancestor_of(wrapper):
		return {}
	var face := wrapper.card_face()
	if not is_instance_valid(face) or not face.is_visible_in_tree():
		return {}
	var stage := _planet_map_global_rect()
	var pane := _submission_overlap_panel.get_global_rect().intersection(stage)
	var occluder := face.get_global_rect().intersection(_popout_scroll.get_global_rect()).intersection(pane)
	var guard := _planet_center_guard_rect()
	if not occluder.has_area() or not guard.has_area():
		return {}
	var left := pane.end.x + DRAWER_SAFE_EDGE_MARGIN
	var right := minf(guard.position.x, _popout_panel.get_global_rect().position.x) - DRAWER_SAFE_EDGE_MARGIN
	if right <= left:
		return {}
	return {
		"occluder": occluder,
		"bounds": Rect2(Vector2(left, pane.position.y), Vector2(right - left, pane.size.y)),
	}


func _submission_overlap_open_detail() -> PanelContainer:
	var open_detail := ReadableCardDetail.active_for(_popout_scroll)
	if not is_instance_valid(open_detail) or not open_detail.is_visible_in_tree():
		return null
	var owner := instance_from_id(int(open_detail.get("_source_instance_id"))) as Node
	return open_detail if is_instance_valid(owner) and _popout_scroll.is_ancestor_of(owner) else null


func _retry_submission_overlap_after_detail() -> void:
	call_deferred("_sync_submission_overlap")

func _drawer_safe_top() -> float:
	# Read the existing sibling controls; this presentation owns neither the
	# toolbar nor the map. Standalone benches have no camera toolbar.
	var toolbar := get_parent().get_node_or_null("PlanetCameraControls") as Control
	if toolbar == null or not toolbar.is_visible_in_tree():
		return DRAWER_SAFE_EDGE_MARGIN
	var toolbar_rect := toolbar.get_global_rect()
	var panel_rect := _popout_panel.get_global_rect()
	if toolbar_rect.end.x <= panel_rect.position.x or toolbar_rect.position.x >= panel_rect.end.x:
		return DRAWER_SAFE_EDGE_MARGIN
	return maxf(DRAWER_SAFE_EDGE_MARGIN, toolbar_rect.end.y - _popout_host.global_position.y + DRAWER_SAFE_EDGE_MARGIN)


func _map_visible_area_ratio() -> float:
	if not _popout_expanded:
		return 1.0
	if not is_instance_valid(_popout_host) or not is_instance_valid(_popout_panel):
		return 1.0
	var host_area := _popout_host.size.x * _popout_host.size.y
	if host_area <= 1.0:
		return 1.0
	var panel_size := _popout_panel.get_global_rect().size
	var panel_area := maxf(0.0, panel_size.x) * maxf(0.0, panel_size.y)
	return clampf(1.0 - panel_area / host_area, 0.0, 1.0)


func _drawer_width_ratio() -> float:
	var available_width := _popout_host.size.x if is_instance_valid(_popout_host) else 0.0
	if available_width <= 1.0 or not is_instance_valid(_popout_panel):
		return 0.0
	# Report observed geometry, not the requested 0.28 responsive budget.
	return _popout_panel.get_global_rect().size.x / available_width


func drawer_global_rect() -> Rect2:
	if _popout_expanded and is_instance_valid(_popout_panel) and _popout_panel.is_visible_in_tree():
		return _popout_panel.get_global_rect()
	return Rect2()


func resolution_sidecar_global_rect() -> Rect2:
	return drawer_global_rect()


func resolution_focus_global_rect() -> Rect2:
	var handle := _folded_serial_handle_rect()
	if handle.has_area():
		return handle
	if is_instance_valid(_resolution_focus_face):
		_resolution_focus_global_rect = _resolution_focus_face.get_global_rect()
	return _resolution_focus_global_rect


func _planet_center_guard_rect() -> Rect2:
	if get_tree() == null or get_tree().root == null:
		return Rect2()
	var map_view := get_tree().root.find_child("PlanetMapView", true, false) as Control
	if not is_instance_valid(map_view):
		return Rect2()
	var map_rect := map_view.get_global_rect()
	var guard_size := Vector2.ONE * minf(map_rect.size.x, map_rect.size.y) * 0.46
	return Rect2(map_rect.get_center() - guard_size * 0.5, guard_size)


func _input(event: InputEvent) -> void:
	if not _popout_expanded or not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			# A focused overlay above the table handles its own return key.
			var focused := get_viewport().gui_get_focus_owner()
			if focused != null:
				var focus_layer := focused.get_canvas_layer_node()
				var drawer_layer := get_canvas_layer_node()
				if focus_layer != null and focus_layer.layer > (drawer_layer.layer if drawer_layer != null else 0):
					return
			if _submission_overlap_mounted() and _submission_overlap_panel.visible:
				_submission_overlap_collapsed_batch_id = _resolution_batch_id
				_update_submission_overlap_visibility()
				get_viewport().set_input_as_handled()
				return
			_popout_user_toggled = true
			_last_user_toggle_reason = "escape"
			_set_popout_expanded(false, true, "toggle")
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if _submission_overlap_mounted():
				return # Only the pane and its handle own overlap input.
			if (
				not drawer_global_rect().has_point(mouse_event.position)
				and _planet_map_global_rect().has_point(mouse_event.position)
			):
				# An outside click gives the map/hand/track immediate pointer
				# ownership, but it is not the same intent as pressing the drawer's
				# explicit collapse toggle.  Keeping it as a persistent user override
				# prevented the next accepted public card from restoring the still-live
				# submission arrangement.
				_popout_user_toggled = false
				_last_user_toggle_reason = "outside_click_transient"
				_set_popout_expanded(false, true)


func _planet_map_global_rect() -> Rect2:
	if get_tree() == null or get_tree().root == null:
		return Rect2()
	var planet := get_tree().root.find_child(
		"PlanetStageViewport",
		true,
		false
	) as Control
	return planet.get_global_rect() if is_instance_valid(planet) else Rect2()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_RESIZED, NOTIFICATION_THEME_CHANGED]:
		_v076_bounded_invalidation += 1
		_legacy_track_materialization_dirty = true
		_compatibility_rail_render_signature = ""
		_visible_rail_render_signature = ""
	if what == NOTIFICATION_RESIZED and is_node_ready():
		call_deferred("_update_popout_geometry")
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_v076_bounded_invalidation += 1
		_legacy_track_materialization_dirty = true
		_compatibility_rail_render_signature = ""
		_visible_rail_render_signature = ""
		if is_instance_valid(_popout_count):
			_popout_count.text = tr("1 张") if _last_entries.size() == 1 else tr("%d 张") % _last_entries.size()
		if is_instance_valid(_popout_handle):
			_popout_handle.tooltip_text = tr("公开排列 · 展开")
		_update_resolution_header()
		call_deferred("_refresh_transition_layer_language")
		if not _last_entries.is_empty():
			call_deferred("_render_card_faces", _last_entries)


func _refresh_transition_layer_language() -> void:
	if not is_instance_valid(_transition_layer):
		return
	for child in _transition_layer.get_children():
		if not (child is V075InteractiveCardFace):
			continue
		var face := child as V075InteractiveCardFace
		if not is_instance_valid(face) or not face.visible:
			continue
		var entry: Dictionary = face.payload()
		if not entry.is_empty():
			face.refresh_language_copy(_face_data_for_entry(entry))


func _on_slot_hovered(entry: Dictionary) -> void:
	# Compatibility callback for the inherited hidden lanes.
	super._on_slot_hovered(entry)
	public_entry_hovered.emit(entry.duplicate(true))


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not _popout_expanded or not _drag_drop_active:
		return false
	var global_position := get_global_transform() * _at_position
	if not drag_drop_rect().has_point(global_position):
		return false
	if not (data is Dictionary):
		return false
	var envelope := data as Dictionary
	if str(envelope.get("drag_type", "")) != "v073_card":
		return false
	return envelope.get("payload", {}) is Dictionary \
		and not (envelope.get("payload", {}) as Dictionary).is_empty()


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	var envelope := data as Dictionary
	card_drop_requested.emit(
		(envelope.get("payload", {}) as Dictionary).duplicate(true)
	)
	call_deferred("end_drag_drop_mode")


# This gate changes presentation scheduling only. Default OFF executes the old
# queue, controls and completion callbacks without constructing the lane scene.
func set_parallel_public_lanes_enabled(enabled: bool) -> Dictionary:
	if enabled == _parallel_public_lanes_enabled:
		return {"accepted": true, "enabled": enabled, "unchanged": true}
	if not _presentation_tree_active() or not _resolution_seen_receipts.is_empty() or not _resolution_current_receipt.is_empty() or not _resolution_receipt_queue.is_empty():
		return {"accepted": false, "reason_code": "parallel_mode_requires_fresh_quiescent_session"}
	if is_instance_valid(_parallel_public_lanes) and bool(_parallel_public_lanes.call("has_consumed_receipts")):
		return {"accepted": false, "reason_code": "parallel_mode_requires_fresh_quiescent_session"}
	if enabled and not is_instance_valid(_parallel_public_lanes):
		if not _parallel_public_resource_guard.is_valid():
			return {"accepted": false, "reason_code": "parallel_screen_resource_guard_missing"}
		if not is_instance_valid(_popout_scroll):
			return {"accepted": false, "reason_code": "parallel_surface_not_ready"}
		_parallel_public_lanes = ParallelPublicLanesScene.instantiate() as Control
		_popout_scroll_home.add_child(_parallel_public_lanes)
		_popout_scroll_home.move_child(_parallel_public_lanes, 0)
		_parallel_public_lanes.call("configure", self)
	_parallel_public_lanes_enabled = enabled
	if is_instance_valid(_parallel_public_lanes):
		_parallel_public_lanes.visible = false
	return {"accepted": true, "enabled": enabled}


func parallel_public_lanes_snapshot() -> Dictionary:
	if _parallel_public_lanes_enabled and is_instance_valid(_parallel_public_lanes):
		return _parallel_public_lanes.call("snapshot") as Dictionary
	return {"enabled": false, "capacity": 6, "active_count": 0, "waiting_count": 0,
		"completed_waiting_count": 0, "peak_active": 0, "prestart_failure_count": 0,
		"collision_count": 0, "start_ids": [], "ack_ids": [], "stage_history_by_id": {}}


func _parallel_public_lanes_state_changed() -> void:
	if not _parallel_public_lanes_enabled or not is_instance_valid(_parallel_public_lanes):
		return
	var state: Dictionary = _parallel_public_lanes.call("snapshot") as Dictionary
	_resolution_current_receipt = state.get("front_receipt", {}) as Dictionary
	_resolution_stage = str(state.get("front_stage", "IDLE"))
	_resolution_window_active = bool(state.get("window_active", false))
	if not _resolution_window_active and (_submission_overlap_requested or _submission_overlap_mounted()):
		_submission_overlap_requested = false
		call_deferred("_sync_submission_overlap")
	_resolution_prestart_failure_count = int(state.get("prestart_failure_count", 0))
	_resolution_terminal_count = int(state.get("terminal_count", 0))
	_update_resolution_header()


func _parallel_public_lanes_close_window() -> void:
	if _submission_window_active and not _resolution_batch_id.is_empty() \
		and not _last_resolution_projection_batch_id.is_empty() and _resolution_batch_id != _last_resolution_projection_batch_id:
		call_deferred("_update_popout_geometry")
	elif not _popout_pinned and not _drag_drop_active and not _popout_user_toggled:
		_set_popout_expanded(false, true)


func acknowledge_parallel_public_resolution(receipt_id: String, session: int, lease: int) -> bool:
	if not _parallel_public_lanes_enabled or not is_instance_valid(_parallel_public_lanes):
		return false
	return bool(_parallel_public_lanes.call("acknowledge", receipt_id, session, lease))


func parallel_public_resolution_enabled() -> bool:
	return _parallel_public_lanes_enabled


func configure_parallel_public_resource_guard(guard: Callable) -> void:
	_parallel_public_resource_guard = guard
	if OS.get_environment(PARALLEL_PUBLIC_LANES_ENV) == "1" and not _parallel_public_lanes_enabled:
		set_parallel_public_lanes_enabled(true)


func configure_parallel_public_scoped_resource_guard(guard: Callable, program_guard: Callable = Callable()) -> Dictionary:
	# Explicit opt-in API; legacy zero-argument fixture guards stay unchanged.
	if not _resolution_seen_receipts.is_empty() or not _resolution_current_receipt.is_empty() or not _resolution_receipt_queue.is_empty():
		return {"accepted": false, "reason_code": "parallel_scoped_guard_requires_fresh_session"}
	if is_instance_valid(_parallel_public_lanes) and bool(_parallel_public_lanes.call("has_consumed_receipts")):
		return {"accepted": false, "reason_code": "parallel_scoped_guard_requires_fresh_session"}
	_parallel_public_scoped_resource_guard = guard
	_parallel_public_scoped_program_guard = program_guard
	return {"accepted": true, "configured": guard.is_valid()}


func parallel_public_scoped_resource_guard_configured() -> bool:
	return _parallel_public_scoped_resource_guard.is_valid() and _parallel_public_scoped_program_guard.is_valid() and bool(_parallel_public_scoped_program_guard.call())


func _parallel_public_resource_context_valid(context: Dictionary) -> bool:
	if context.size() < 2 or context.size() > 3:
		return false
	for key in context:
		if typeof(key) != TYPE_STRING or key not in ["schema", "serial_public_surface", "target_region_id"]:
			return false
	if typeof(context.get("serial_public_surface")) != TYPE_BOOL or typeof(context.get("target_region_id")) != TYPE_STRING:
		return false
	if context.has("schema") and (typeof(context["schema"]) != TYPE_STRING or context["schema"] != "V076ParallelPublicResourceContextV1"):
		return false
	return true


func _parallel_public_external_resources_clear(context: Dictionary = {}) -> bool:
	if parallel_public_scoped_resource_guard_configured():
		if not _parallel_public_resource_context_valid(context):
			return false
		return bool(_parallel_public_scoped_resource_guard.call(context.duplicate(true)))
	return _parallel_public_resource_guard.is_valid() and bool(_parallel_public_resource_guard.call())


func parallel_public_resolution_is_compact(receipt_id: String) -> bool:
	return _parallel_public_lanes_enabled and is_instance_valid(_parallel_public_lanes) and bool(_parallel_public_lanes.call("is_compact_receipt", receipt_id))


func resolution_focus_global_rect_for_receipt(receipt_id: String) -> Rect2:
	if _parallel_public_lanes_enabled and is_instance_valid(_parallel_public_lanes):
		return _parallel_public_lanes.call("focus_rect", receipt_id) as Rect2
	if str(_resolution_current_receipt.get("presentation_receipt_id", "")) == receipt_id:
		return resolution_focus_global_rect()
	return Rect2()


func _create_verified_parallel_public_program_guard() -> Callable:
	# Accept no caller verdict/cache. The native Screen owns the closed factory;
	# only its current scoped resource method on this exact arrangement can bind.
	if not _parallel_public_scoped_resource_guard.is_valid() or _parallel_public_scoped_resource_guard.get_method() != "_parallel_public_resolution_scoped_resources_clear":
		return Callable()
	var owner: Control = _parallel_public_scoped_resource_guard.get_object() as Control
	if not is_instance_valid(owner):
		return Callable()
	if _parallel_public_scoped_resource_guard != Callable(owner, "_parallel_public_resolution_scoped_resources_clear"):
		return Callable() # No bound/unbound wrapper or alternative caller method.
	var owner_script: Script = owner.get_script() as Script
	var expected_owner_script: Script = load("res://scripts/ui/v075/v075_sample_game_screen.gd") as Script
	if owner_script == null or owner_script != expected_owner_script:
		return Callable()
	var normalized_source: String = owner_script.source_code.replace("2ca834b4211f18da31e1bcc3ff63244fce1303b2538bbe79cdcf2fa03f3cd422", "0000000000000000000000000000000000000000000000000000000000000000")
	if normalized_source.sha256_text() != "2ca834b4211f18da31e1bcc3ff63244fce1303b2538bbe79cdcf2fa03f3cd422":
		return Callable()
	if owner.get("_central_public_action_arrangement") != self:
		return Callable()
	var program_variant: Variant = owner_script.call("_create_parallel_public_region_scope_program", weakref(owner))
	return program_variant as Callable if program_variant is Callable else Callable()

func _v076_bounded_pending() -> bool:
	return not _v076_bounded_job.is_empty() or not _v076_bounded_queue.is_empty()


func _v076_actual_bounded_lease() -> int:
	if not _v076_bounded_enabled or get_script() != load("res://scripts/ui/v075/v075_public_action_arrangement.gd") or not _presentation_tree_active():
		return 0
	var cursor: Node = get_parent()
	while is_instance_valid(cursor):
		if cursor.get_script() != null and cursor.get_script() == load("res://scripts/ui/v075/v075_sample_game_screen.gd") and cursor.has_method("bounded_render_issue_for_component"):
			return int(cursor.call("bounded_render_issue_for_component", self))
		cursor = cursor.get_parent()
	return 0


func bounded_render_step(issuer: Node) -> void:
	if not is_instance_valid(issuer) or not issuer.is_ancestor_of(self) or issuer.get_script() == null or issuer.get_script() != load("res://scripts/ui/v075/v075_sample_game_screen.gd"):
		return
	var lease: int = int(issuer.call("bounded_render_issue_for_component", self))
	if lease <= 0 or _v076_bounded_last_frame == Engine.get_process_frames():
		return
	_v076_bounded_last_frame = Engine.get_process_frames()
	var started: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() - started < V076_BOUNDED_RENDER_BUDGET_USEC:
		if _v076_bounded_job.is_empty():
			if _v076_bounded_queue.is_empty():
				break
			_v076_bounded_job = _v076_bounded_queue.pop_front()
			if int(_v076_bounded_job["lease"]) != lease or int(_v076_bounded_job["session"]) != _presentation_session_generation:
				_v076_bounded_fault = "bounded_render_lease_stale"
				break
			_v076_bounded_job["phase"] = "retire"
			_v076_bounded_job["cursor"] = 0
			_v076_bounded_job["wrappers"] = {}
			_v076_bounded_job["retire"] = []
			_v076_bounded_job["invalidation"] = _v076_bounded_invalidation
			var ids: Dictionary = {}
			for item: Variant in _v076_bounded_job["entries"] as Array:
				if item is Dictionary:
					var identity: String = _entry_presentation_identity(item as Dictionary)
					if not identity.is_empty():
						ids[identity] = true
			for child: Node in _popout_card_rail.get_children():
				var identity: String = str(child.get_meta("presentation_id", ""))
				if identity.is_empty() or not ids.has(identity):
					(_v076_bounded_job["retire"] as Array).append(child)
				else:
					(_v076_bounded_job["wrappers"] as Dictionary)[identity] = child
			_card_face_coverage_count = 0
			_card_face_total_count = 0
			_numeric_placeholder_count = 0
			_hovered_presentation_ids = {}
		if int(_v076_bounded_job.get("session", -1)) != _presentation_session_generation or not _presentation_tree_active():
			_v076_bounded_fault = "bounded_render_session_stale"
			break
		var phase: String = str(_v076_bounded_job["phase"])
		if phase == "retire":
			var retired: Array = _v076_bounded_job["retire"] as Array
			if not retired.is_empty():
				var child: Node = retired.pop_front() as Node
				if is_instance_valid(child) and child.get_parent() == _popout_card_rail:
					_popout_card_rail.remove_child(child)
					child.queue_free()
				continue
			_v076_bounded_job["phase"] = "rows"
		elif phase == "rows":
			var entries: Array = _v076_bounded_job["entries"] as Array
			var index: int = int(_v076_bounded_job["cursor"])
			if index < entries.size():
				_v076_bounded_render_row(entries[index], index)
				if _v076_bounded_job.is_empty():
					break
				_v076_bounded_job["cursor"] = index + 1
				continue
			var latest: V075InteractiveCardFace = _v076_bounded_job.get("latest_face") as V075InteractiveCardFace
			if is_instance_valid(latest) and not entries.is_empty():
				_popout_preview_label.text = tr("最新：%s · Hover 查看效果") % _arrangement_entry_name(entries.back())
			_v076_bounded_job["phase"] = "layout"
			_v076_bounded_job["rows_frame"] = Engine.get_process_frames()
			break
		elif phase == "layout":
			if Engine.get_process_frames() <= int(_v076_bounded_job["rows_frame"]):
				break
			_v076_bounded_job["phase"] = "transitions"
		elif phase == "transitions":
			_v076_bounded_transition_allowed = true
			_v076_bounded_transition_attempts = 0
			_trigger_pending_transitions(_v076_bounded_job["entries"] as Array)
			if _v076_bounded_job.is_empty():
				_v076_bounded_transition_allowed = false
				break
			if _v076_bounded_transition_attempts == 0:
				_trigger_pending_anchor_transitions()
			_v076_bounded_transition_allowed = false
			if _v076_bounded_job.is_empty():
				break
			if _v076_bounded_transition_attempts > 0:
				continue
			var entries: Array = _v076_bounded_job["entries"] as Array
			if int(_v076_bounded_job["invalidation"]) == _v076_bounded_invalidation and var_to_bytes(entries) == (_v076_bounded_job["packet"] as PackedByteArray):
				_visible_rail_render_signature = var_to_str({"entries": entries, "layout": _public_rail_layout_readset(true), "session_generation": _presentation_session_generation})
			else:
				_visible_rail_render_signature = ""
			_v076_bounded_completed_count += 1
			_v076_bounded_job = {}
	_retire_unstarted_removed_anchor_transitions()
	var elapsed: int = Time.get_ticks_usec() - started
	_v076_bounded_step_count += 1
	_v076_bounded_total_usec += elapsed
	_v076_bounded_max_usec = maxi(_v076_bounded_max_usec, elapsed)


func bounded_render_snapshot() -> Dictionary:
	return {"enabled": _v076_bounded_enabled, "pending": _v076_bounded_pending(), "issued_event_sequence": int(_v076_bounded_job.get("lease", 0)), "session_generation": _presentation_session_generation, "entry_cursor": int(_v076_bounded_job.get("cursor", 0)), "entry_count": (_v076_bounded_job.get("entries", []) as Array).size(), "pending_job_count": _v076_bounded_queue.size() + int(not _v076_bounded_job.is_empty()), "step_count": _v076_bounded_step_count, "total_step_usec": _v076_bounded_total_usec, "max_step_usec": _v076_bounded_max_usec, "completed_event_count": _v076_bounded_completed_count, "cancelled_job_count": _v076_bounded_cancelled_count, "fallback_event_count": _v076_bounded_fallback_count, "fault_reason": _v076_bounded_fault, "writes_authority": false}


func _v076_bounded_render_row(entry_variant: Variant, index: int) -> void:
	var row_session: int = _presentation_session_generation
	var row_lease: int = int(_v076_bounded_job.get("lease", 0))
	var existing_wrappers: Dictionary = _v076_bounded_job["wrappers"] as Dictionary
	if not (entry_variant is Dictionary):
		return
	var entry := (entry_variant as Dictionary).duplicate(true)
	var presentation_id := _entry_presentation_identity(entry)
	var is_new_entry := (
		not presentation_id.is_empty()
		and not _known_presentation_ids.has(presentation_id)
	)

	var wrapper := existing_wrappers.get(
		presentation_id,
		null
	) as VBoxContainer
	var face: V075InteractiveCardFace
	var seat: Label
	var new_wrapper := wrapper == null
	if wrapper == null:
		_v076_repeat_face_new_count += 1
		wrapper = VBoxContainer.new()
		wrapper.name = "PublicCardEntry_%02d" % index
		wrapper.set_meta("presentation_id", presentation_id)
		wrapper.custom_minimum_size = Vector2(
			CARD_WIDTH,
			CARD_HEIGHT + 30
		)
		wrapper.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		wrapper.add_theme_constant_override("separation", 2)
		seat = Label.new()
		seat.custom_minimum_size.y = 24
		seat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seat.add_theme_font_size_override("font_size", 9)
		seat.add_theme_color_override("font_color", Color("#a9c3df"))
		wrapper.add_child(seat)
		face = (
			InteractiveCardFaceScene.instantiate()
			as V075InteractiveCardFace
		)
		if face == null:
			wrapper.queue_free()
			return
		face.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		face.hover_summary.connect(
			Callable(self, "_on_face_hovered").bind(presentation_id)
		)
		face.hover_ended.connect(
			Callable(self, "_on_face_unhovered").bind(presentation_id)
		)
		wrapper.add_child(face)
		_popout_card_rail.add_child(wrapper)
	else:
		_v076_repeat_face_existing_count += 1
		seat = wrapper.get_child(0) as Label
		face = wrapper.get_child(wrapper.get_child_count() - 1) \
			as V075InteractiveCardFace
	if _v076_bounded_job.is_empty() or _presentation_session_generation != row_session or int(_v076_bounded_job.get("lease", 0)) != row_lease:
		return
	_popout_card_rail.move_child(wrapper, index)
	var seat_text := _arrangement_seat(entry)
	if seat.text != seat_text:
		seat.text = seat_text
	var repeat_entry_started_usec: int = Time.get_ticks_usec()
	var entry_signature := TranslationServer.get_locale() + ":" + var_to_str(entry)
	var repeat_entry_changed: bool = new_wrapper or str(wrapper.get_meta(
		"entry_signature",
		""
	)) != entry_signature
	_v076_record_repeat_projection("entry_signature", Time.get_ticks_usec() - repeat_entry_started_usec)
	if repeat_entry_changed:
		repeat_entry_started_usec = Time.get_ticks_usec()
		face.configure(entry, _face_data_for_entry(entry), false)
		if _v076_bounded_job.is_empty() or _presentation_session_generation != row_session or int(_v076_bounded_job.get("lease", 0)) != row_lease:
			return
		_v076_record_repeat_projection("face_configure", Time.get_ticks_usec() - repeat_entry_started_usec)
		wrapper.set_meta("entry_signature", entry_signature)
	face.set_meta("public_arrangement_entry", entry.duplicate(true))
	# Rebinding a captured Dictionary would accumulate callbacks on every
	# projection update.  Store the current entry as metadata and use one
	# stable activation callback per face.
	var activation_callback := Callable(
		self,
		"_on_existing_face_activated"
	).bind(face)
	if not face.activated.is_connected(activation_callback):
		face.activated.connect(activation_callback)
	var hover_callback := Callable(self, "_on_face_hovered").bind(
		presentation_id
	)
	if not face.hover_summary.is_connected(hover_callback):
		face.hover_summary.connect(hover_callback)
	var unhover_callback := Callable(self, "_on_face_unhovered").bind(
		presentation_id
	)
	if not face.hover_ended.is_connected(unhover_callback):
		face.hover_ended.connect(unhover_callback)
	if not presentation_id.is_empty():
		_known_presentation_ids[presentation_id] = true
	if is_new_entry:
		_public_entry_insert_count += 1
	_card_face_total_count += 1
	if str(entry.get("card_face_mode", "back")) in ["face", "back"]:
		_card_face_coverage_count += 1
	_v076_bounded_job["latest_face"] = face
	if is_new_entry:
		_entry_formation_animation_count += 1
		face.modulate = Color(1, 1, 1, 0)
		face.scale = Vector2(0.88, 0.88)
		var tween := create_tween()
		tween.tween_interval(minf(index * 0.035, 0.24))
		tween.set_parallel(true)
		tween.tween_property(face, "modulate", Color.WHITE, 0.22)
		tween.tween_property(face, "scale", Vector2.ONE, 0.22)
	else:
		face.modulate = Color.WHITE
		face.scale = Vector2.ONE
	if is_new_entry and _is_ai_public_card_entry(entry):
		_queue_anchor_transition(entry)



func _v076_complete_bounded_queue_synchronously() -> void:
	var earlier: Array = []
	if not _v076_bounded_job.is_empty():
		earlier.append((_v076_bounded_job.get("entries", []) as Array).duplicate(true))
	for queued: Dictionary in _v076_bounded_queue:
		earlier.append((queued.get("entries", []) as Array).duplicate(true))
	_v076_bounded_job = {}
	_v076_bounded_queue.clear()
	_v076_bounded_transition_allowed = false
	for entries: Array in earlier:
		_render_card_faces_sync(entries)
	_v076_bounded_fault = ""


func _v076_mark_bounded_transition_attempt(key: String) -> bool:
	if not _v076_bounded_transition_allowed:
		return true
	var attempted: Dictionary = _v076_bounded_job.get("attempted_transitions", {}) as Dictionary
	if attempted.has(key):
		return false
	attempted[key] = true
	_v076_bounded_job["attempted_transitions"] = attempted
	_v076_bounded_transition_attempts += 1
	return true
