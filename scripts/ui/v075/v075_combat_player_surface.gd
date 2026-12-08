extends Control
class_name V075CombatPlayerSurface

signal private_target_selection_requested(request: Dictionary)
signal military_mission_selected(option: Dictionary)
signal responsive_minimum_resolved(preferred_height: float)
signal combat_observatory_animation_finished(
	receipt_id: String,
	evidence: Dictionary
)
signal combat_flank_occupancy_changed(active: bool)

const AttackStageScene := preload("res://scenes/ui/v076/V076CombatAttackStage.tscn")
const ObservatoryFocusPolicy := preload("res://scripts/ui/v076/v076_combat_window_focus_policy.gd")

const CATALOG := preload(
	"res://resources/presentation/alpha01_card_illustration_catalog.tres"
)
const ResponsiveAcceptanceAudit := preload(
	"res://scripts/ui/v075/v075_responsive_acceptance_audit.gd"
)
const CapabilityCatalog := preload(
	"res://scripts/v075/combat/v075_combat_capability_catalog.gd"
)
const COLOR_LABELS := {
	"life": "生命",
	"energy": "能源",
	"industry": "工业",
	"technology": "科技",
	"commerce": "商业",
	"shipping": "航运",
}
const COLOR_VALUES := {
	"life": Color("#76d89b"),
	"energy": Color("#f3cd68"),
	"industry": Color("#f08a74"),
	"technology": Color("#7fb6ff"),
	"commerce": Color("#d993ef"),
	"shipping": Color("#67d8d5"),
}
const RANK_LABELS := ["", "I", "II", "III", "IV"]
const PRESENTATION_HISTORY_LIMIT := 4
const COMBAT_OBSERVATORY_WINDOW_LIMIT := 6
const COMBAT_OBSERVATORY_MINIMUM_CONCURRENT_VIEWS := 3
const COMBAT_OBSERVATORY_EVIDENCE_LIMIT := 64
const COMBAT_OBSERVATORY_WINDOW_SIZE := Vector2(300.0, 248.0)
const COMBAT_OBSERVATORY_DEFAULT_DURATION_MS := 520
const COMBAT_OBSERVATORY_MINIMUM_DURATION_MS := 140
const COMBAT_OBSERVATORY_MAXIMUM_DURATION_MS := 2200
const COMBAT_OBSERVATORY_TERMINAL_PHASES := [
	"victory_pending",
	"victory_resolved",
	"final_settlement",
	"terminal",
]
const PRIVATE_TWO_COLUMN_MIN_CONTENT_WIDTH := 620.0
const LAYOUT_EPSILON := 0.5

@onready var _public_panel: PanelContainer = %PublicMonsterPanel
@onready var _name_label: Label = %MonsterName
@onready var _rank_label: Label = %MonsterRank
@onready var _status_label: Label = %MonsterStatus
@onready var _preferred_icon: TextureRect = %PreferredColorIcon
@onready var _preferred_label: Label = %PreferredColorLabel
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _hp_label: Label = %HpLabel
@onready var _armor_label: Label = %ArmorLabel
@onready var _region_label: Label = %RegionLabel
@onready var _target_label: Label = %TargetLabel
@onready var _path_label: Label = %PathLabel
@onready var _unlocked_label: Label = %UnlockedSkillCount
@onready var _batch_used_badge: Label = %BatchUsedBadge
@onready var _info_grid: GridContainer = (
	$Rows/PublicMonsterPanel/Margin/Rows/InfoRow
)
@onready var _private_grid: GridContainer = %PrivateGrid
@onready var _rows: VBoxContainer = $Rows
@onready var _skill_dock: V075MonsterPrivateSkillDock = %SkillDock
@onready var _military_panel: V075MilitaryMissionPanel = %MilitaryPanel
@onready var _presentation_strip: PanelContainer = %PresentationStrip
@onready var _cue_icon: TextureRect = %CueIcon
@onready var _presentation_label: Label = %PresentationLabel
@onready var _cue_asset_label: Label = %CueAssetLabel
@onready var _cue_progress: ProgressBar = %CueProgress
@onready var _combat_observatory: PanelContainer = %CombatObservatory
@onready var _observatory_status: Label = %ObservatoryStatus
@onready var _observatory_previous_button: Button = %PreviousObservatoryWindow
@onready var _observatory_next_button: Button = %NextObservatoryWindow
@onready var _observatory_scroll: ScrollContainer = %ObservatoryWindowScroll
@onready var _observatory_window_rail: HBoxContainer = %ObservatoryWindowRail
@onready var _observatory_empty_label: Label = %ObservatoryEmptyLabel

var _projection: Dictionary = {}
var _selected_public_monster: Dictionary = {}
var _layout_mode := "COMPACT"
var _viewer_is_owner := false
var _viewer_can_submit_military := false
var _private_skill_pending := false
var _last_cue: Dictionary = {}
var _presentation_history: Array[String] = []
var _presentation_cue_fingerprints: Dictionary = {}
var _presentation_cue_applied_count := 0
var _presentation_cue_duplicate_count := 0
var _presentation_cue_collision_count := 0
var _presentation_cue_rejected_count := 0
var _presentation_animation_count := 0
var _presentation_tween: Tween
var _combat_observatory_windows: Dictionary = {}
# UI intent is retained in each receipt record; application modals only mask Window visibility.
var _combat_observatory_application_modals: Array[Control] = []
var _combat_observatory_application_modal_visible := false
var _target_picker: Control
var _combat_observatory_order: Array[String] = []
var _combat_observatory_tweens: Dictionary = {}
var _battle_flank_retry_scheduled := false
var _combat_observatory_finished_ids: Dictionary = {}
var _combat_observatory_evidence: Array[Dictionary] = []
var _active_combat_observatory_receipt_id := ""
var _last_closed_combat_observatory_receipt_id := ""
var _combat_observatory_window_create_count := 0
var _combat_observatory_window_evict_count := 0
var _combat_observatory_expand_count := 0
var _combat_observatory_collapse_count := 0
var _combat_observatory_pin_count := 0
var _combat_observatory_unpin_count := 0
var _combat_observatory_switch_count := 0
var _combat_observatory_close_count := 0
var _combat_observatory_reopen_count := 0
var _combat_observatory_popout_count := 0
var _combat_observatory_auto_popout_count := 0
var _combat_observatory_dock_count := 0
var _observatory_reopen_button: MenuButton
var _observatory_shell_previous_button: Button
var _observatory_shell_next_button: Button
var _observatory_shell_popout_button: Button
var _observatory_shell_reopen_button: Button
var _observatory_shell_close_button: Button
var _combat_observatory_duplicate_count := 0
var _combat_observatory_collision_count := 0
var _combat_observatory_privacy_rejection_count := 0
var _combat_observatory_terminal_rejection_count := 0
var _combat_observatory_identity_rejection_count := 0
var _combat_observatory_animation_start_count := 0
var _combat_observatory_animation_finish_count := 0
var _combat_observatory_finish_duplicate_count := 0
var _combat_observatory_rect_evidence_count := 0
var _combat_observatory_source_anchor_count := 0
var _combat_observatory_target_anchor_count := 0
var _combat_observatory_missing_anchor_count := 0
var _combat_observatory_instant_mode_rejection_count := 0
var _combat_observatory_overflow_count := 0
var _combat_observatory_terminal_phase := ""
var _layout_settle_scheduled := false
var _last_resolved_preferred_height := -1.0
var _presentation_reduced_motion := false
var _presentation_screen_shake_enabled := true
var _presentation_policy_apply_count := 0
var _combat_flank_occupied := false


func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_route_observatory_wheel(mouse, get_window())


func _route_observatory_wheel(mouse: InputEventMouseButton, origin: Window) -> void:
	var viewport := get_viewport()
	var from_popup := origin != viewport
	var point := mouse.position
	if from_popup:
		point = Vector2(origin.position) + origin.get_final_transform() * point
	# Embedded windows receive wheels by focus, which can differ from the visible target.
	var windows := viewport.get_embedded_subwindows()
	for index in range(windows.size() - 1, -1, -1):
		var popup := windows[index]
		if not popup.visible or not ObservatoryFocusPolicy.decorated_frame(popup).has_point(point):
			continue
		if not popup.has_meta(&"combat_observatory_receipt"):
			return
		var id := str(popup.get_meta(&"combat_observatory_receipt"))
		var entry: Dictionary = _combat_observatory_windows.get(id, {})
		var stage := entry.get("attack_stage") as V076CombatAttackStage
		if entry.get("popup_window") != popup or not is_instance_valid(stage):
			return
		var arena := stage.get_node("%Arena") as Control
		if _combat_observatory_visible_control_rect(arena).has_point(point):
			stage.zoom_artwork(mouse)
			origin.set_input_as_handled()
		elif origin != popup:
			# Chrome covers the planet too. Keep native scrolling within its owner.
			origin.set_input_as_handled()
		return
	if from_popup:
		var hovered := viewport.gui_get_hovered_control()
		while is_instance_valid(hovered):
			if hovered is SpaceSyndicatePlanetMapView:
				(hovered as SpaceSyndicatePlanetMapView).apply_wheel_from_battle_window(mouse, point)
				origin.set_input_as_handled()
				return
			# City marker rows normally pass wheel events to their map through the GUI.
			if hovered is ScrollContainer or (hovered.mouse_filter == Control.MOUSE_FILTER_STOP and not hovered.mouse_force_pass_scroll_events):
				return
			hovered = hovered.get_parent_control()


func _ready() -> void:
	_apply_styles()
	_presentation_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_presentation_label.max_lines_visible = PRESENTATION_HISTORY_LIMIT
	_skill_dock.private_target_selection_requested.connect(
		_on_private_target_selection_requested
	)
	_military_panel.mission_selected.connect(
		_on_military_mission_selected
	)
	_observatory_previous_button.pressed.connect(
		_switch_combat_observatory_window.bind(-1)
	)
	_observatory_next_button.pressed.connect(
		_switch_combat_observatory_window.bind(1)
	)
	_bind_combat_observatory_shell_navigation()
	_build_combat_observatory_reopen_control()
	resized.connect(_resolve_layout)
	_resolve_layout()
	_refresh_combat_observatory_header()
	if _projection.is_empty():
		_render_empty()
	_bind_combat_observatory_application_modals()


func _bind_combat_observatory_shell_navigation() -> void:
	# The combat surface scrolls inside the fixed DIRECT ACTION shell. Mirror
	# navigation into that fixed header so retained windows remain selectable
	# even when a tall receipt or automatic popout obscures the inner header.
	var ancestor := get_parent()
	while is_instance_valid(ancestor):
		var controls := ancestor.get_node_or_null(
			"RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay/Margin/Rows/WindowControls"
		) as Control
		if is_instance_valid(controls):
			_observatory_shell_previous_button = controls.get_node_or_null("PreviousCombatWindow") as Button
			_observatory_shell_next_button = controls.get_node_or_null("NextCombatWindow") as Button
			_observatory_shell_popout_button = controls.get_node_or_null("PopOutCombatWindow") as Button
			_observatory_shell_reopen_button = controls.get_node_or_null("ReopenCombatWindow") as Button
			_observatory_shell_close_button = controls.get_node_or_null("CloseCombatWindow") as Button
			if is_instance_valid(_observatory_shell_previous_button):
				_observatory_shell_previous_button.pressed.connect(
					_switch_combat_observatory_window.bind(-1)
				)
			if is_instance_valid(_observatory_shell_next_button):
				_observatory_shell_next_button.pressed.connect(
					_switch_combat_observatory_window.bind(1)
				)
			if is_instance_valid(_observatory_shell_popout_button):
				_observatory_shell_popout_button.pressed.connect(
					_toggle_active_combat_observatory_popout
				)
			if is_instance_valid(_observatory_shell_reopen_button):
				_observatory_shell_reopen_button.pressed.connect(
					_reopen_last_closed_combat_observatory_window
				)
			if is_instance_valid(_observatory_shell_close_button):
				_observatory_shell_close_button.pressed.connect(
					_close_active_combat_observatory_window
				)
			return
		ancestor = ancestor.get_parent()


func _toggle_active_combat_observatory_popout() -> void:
	if not _active_combat_observatory_receipt_id.is_empty():
		_toggle_combat_observatory_popout(_active_combat_observatory_receipt_id)


func _close_active_combat_observatory_window() -> void:
	if not _active_combat_observatory_receipt_id.is_empty():
		close_combat_observatory_window(_active_combat_observatory_receipt_id)


func _reopen_last_closed_combat_observatory_window() -> void:
	var receipt_id := _last_closed_combat_observatory_receipt_id
	if receipt_id.is_empty() or not _combat_observatory_windows.has(receipt_id):
		for index in range(_combat_observatory_order.size() - 1, -1, -1):
			var candidate_id := _combat_observatory_order[index]
			var candidate := _combat_observatory_windows.get(candidate_id, {}) as Dictionary
			if bool(candidate.get("hidden", false)):
				receipt_id = candidate_id
				break
	if not receipt_id.is_empty():
		reopen_combat_observatory_window(receipt_id)


func set_presentation_motion_policy(
	reduced_motion: bool,
	screen_shake_enabled: bool = true
) -> void:
	_presentation_reduced_motion = reduced_motion
	_presentation_screen_shake_enabled = screen_shake_enabled
	_presentation_policy_apply_count += 1


func presentation_motion_policy_snapshot() -> Dictionary:
	return {
		"schema": "V076CombatPresentationMotionPolicyV1",
		"motion_mode": (
			"REDUCED_MOTION"
			if _presentation_reduced_motion
			else "FULL_MOTION"
		),
		"reduced_motion": _presentation_reduced_motion,
		"screen_shake_enabled": (
			_presentation_screen_shake_enabled
			and not _presentation_reduced_motion
		),
		"apply_count": _presentation_policy_apply_count,
		"production_ui_instant_test_mode_reachable": false,
	}


func apply_projection(
	projection: Dictionary,
	preferred_source_instance_id := ""
) -> void:
	_projection = projection.duplicate(true)
	var projected_phase := str(projection.get(
		"phase",
		projection.get("combat_phase", "")
	))
	if projected_phase in COMBAT_OBSERVATORY_TERMINAL_PHASES:
		set_terminal_phase(projected_phase)
	_selected_public_monster = _select_public_monster(
		projection.get("public_monsters", []) as Array,
		preferred_source_instance_id
	)
	_render_public_monster()
	_render_private_surfaces()
	_resolve_layout()
	call_deferred("_resolve_layout")


func preferred_content_height() -> float:
	if not is_instance_valid(_rows):
		return 410.0
	var content_height := _rows.get_combined_minimum_size().y + 20.0
	return maxf(410.0, content_height)


func show_presentation_cue(
	cue: Dictionary,
	animation_cue: Dictionary = {}
) -> Dictionary:
	var cue_id := str(cue.get("presentation_receipt_id", "")).strip_edges()
	if cue_id.is_empty():
		_presentation_cue_rejected_count += 1
		_combat_observatory_identity_rejection_count += 1
		return _presentation_cue_result(
			false,
			"presentation_cue_identity_missing"
		)
	if not _combat_observatory_terminal_phase.is_empty():
		_presentation_cue_rejected_count += 1
		_combat_observatory_terminal_rejection_count += 1
		return _presentation_cue_result(
			false,
			"post_terminal_combat_observatory_cue_rejected"
		)
	if (
		(cue.has("audience_scope") and str(cue.get(
			"audience_scope",
			""
		)) != "PUBLIC")
		or (cue.has("presentation_only") and not bool(cue.get(
			"presentation_only",
			false
		)))
		or _count_private_skill_keys(cue) > 0
	):
		_presentation_cue_rejected_count += 1
		_combat_observatory_privacy_rejection_count += 1
		return _presentation_cue_result(
			false,
			"presentation_cue_private_field_rejected"
		)
	if not animation_cue.is_empty():
		var animation_receipt_id := str(animation_cue.get(
			"receipt_id",
			""
		)).strip_edges()
		if animation_receipt_id != cue_id:
			_presentation_cue_rejected_count += 1
			_combat_observatory_identity_rejection_count += 1
			return _presentation_cue_result(
				false,
				"combat_observatory_animation_identity_mismatch"
			)
		if (
			(animation_cue.has("privacy_class") and str(
				animation_cue.get("privacy_class", "")
			) != "PUBLIC")
			or _count_private_skill_keys(animation_cue) > 0
		):
			_presentation_cue_rejected_count += 1
			_combat_observatory_privacy_rejection_count += 1
			return _presentation_cue_result(
				false,
				"combat_observatory_animation_private"
			)
		if bool(animation_cue.get("instant_test_mode", false)):
			_presentation_cue_rejected_count += 1
			_combat_observatory_instant_mode_rejection_count += 1
			return _presentation_cue_result(
				false,
				"combat_observatory_instant_mode_not_production_reachable"
			)
	# Observer correlation is transport-only metadata. It must not become a
	# second Presentation identity dialect at the local animation surface.
	var semantic_cue := cue.duplicate(true)
	semantic_cue.erase("observer_correlation_id")
	semantic_cue.erase("observer_correlation_fingerprint")
	var fingerprint := _canonical_cue_json(semantic_cue).sha256_text()
	if _presentation_cue_fingerprints.has(cue_id):
		if str(_presentation_cue_fingerprints.get(cue_id, "")) == fingerprint:
			_presentation_cue_duplicate_count += 1
			_combat_observatory_duplicate_count += 1
			return _presentation_cue_result(
				false,
				"presentation_cue_duplicate"
			)
		_presentation_cue_collision_count += 1
		_combat_observatory_collision_count += 1
		return _presentation_cue_result(
			false,
			"presentation_cue_identity_collision"
		)
	var window := _create_combat_observatory_window(
		cue_id,
		cue,
		animation_cue,
		fingerprint
	)
	if window == null:
		_presentation_cue_rejected_count += 1
		return _presentation_cue_result(
			false,
			"combat_observatory_window_unavailable"
		)
	_presentation_cue_fingerprints[cue_id] = fingerprint
	_presentation_cue_applied_count += 1
	_last_cue = cue.duplicate(true)
	var payload := cue.get("public_payload", {}) as Dictionary
	var summary := str(payload.get("public_summary", ""))
	if summary.is_empty():
		summary = _cue_summary(str(cue.get("event_kind", "")), payload)
	if not summary.is_empty():
		_presentation_history.push_front(summary)
		while _presentation_history.size() > PRESENTATION_HISTORY_LIMIT:
			_presentation_history.pop_back()
	_presentation_label.text = "\n".join(_presentation_history)
	var asset_keys := cue.get("asset_keys", []) as Array
	_cue_asset_label.text = _presentation_asset_caption(asset_keys)
	_cue_icon.texture = _first_cue_texture(asset_keys)
	_cue_icon.modulate = _cue_color(str(cue.get("event_kind", "")))
	_cue_icon.visible = _cue_icon.texture != null
	_cue_progress.value = 0.0
	if _presentation_tween != null and _presentation_tween.is_valid():
		_presentation_tween.kill()
	_presentation_tween = create_tween()
	_presentation_tween.set_trans(Tween.TRANS_SINE)
	_presentation_tween.set_ease(Tween.EASE_OUT)
	_presentation_tween.tween_property(
		_cue_progress,
		"value",
		100.0,
		0.16 if _presentation_reduced_motion else 0.34
	)
	_presentation_animation_count += 1
	_presentation_strip.visible = not _presentation_history.is_empty()
	_combat_observatory.visible = true
	_observatory_empty_label.visible = false
	var current := _combat_observatory_windows.get(_active_combat_observatory_receipt_id, {}) as Dictionary
	# Prioritize monster_trample_resolved (3) > monster attacks/skills (2) > military assaults (1)
	# within the same settlement batch so trample's 4-beat showcase is never preempted by artillery.
	var incoming_kind := str(cue.get("event_kind", ""))
	var current_kind := str(current.get("event_kind", ""))
	var incoming_priority := _observatory_event_priority(incoming_kind)
	var current_priority := _observatory_event_priority(current_kind)
	var current_pending := bool(current.get("animation_pending", false))
	var keep_higher_or_equal_monster := current_pending and current_priority >= 2 and current_priority >= incoming_priority
	if not keep_higher_or_equal_monster and (incoming_priority > current_priority or _is_attack_observatory_event(incoming_kind) or current.is_empty() or not (current_pending and _is_attack_observatory_event(current_kind))):
		select_combat_observatory_window(cue_id, true)
	call_deferred("_start_combat_observatory_animation", cue_id)
	_refresh_combat_observatory_header()
	_schedule_layout_settle()
	var result := _presentation_cue_result(true, "none")
	result["combat_window_created"] = true
	result["combat_window_count"] = _combat_observatory_windows.size()
	result["animation_pending"] = true
	return result


func reset_presentation_cues() -> void:
	_clear_combat_observatory_windows(false, "new_match_reset")
	_presentation_cue_fingerprints.clear()
	_presentation_cue_applied_count = 0
	_presentation_cue_duplicate_count = 0
	_presentation_cue_collision_count = 0
	_presentation_cue_rejected_count = 0
	_presentation_animation_count = 0
	_last_cue = {}
	_presentation_history.clear()
	_presentation_label.text = ""
	_cue_asset_label.text = ""
	_cue_icon.texture = null
	_cue_icon.visible = false
	_cue_progress.value = 0.0
	if _presentation_tween != null and _presentation_tween.is_valid():
		_presentation_tween.kill()
	_presentation_strip.visible = false
	_combat_observatory_finished_ids.clear()
	_combat_observatory_evidence.clear()
	_active_combat_observatory_receipt_id = ""
	_last_closed_combat_observatory_receipt_id = ""
	_combat_observatory_window_create_count = 0
	_combat_observatory_window_evict_count = 0
	_combat_observatory_expand_count = 0
	_combat_observatory_collapse_count = 0
	_combat_observatory_pin_count = 0
	_combat_observatory_unpin_count = 0
	_combat_observatory_switch_count = 0
	_combat_observatory_close_count = 0
	_combat_observatory_reopen_count = 0
	_combat_observatory_popout_count = 0
	_combat_observatory_auto_popout_count = 0
	_combat_observatory_dock_count = 0
	_combat_observatory_duplicate_count = 0
	_combat_observatory_collision_count = 0
	_combat_observatory_privacy_rejection_count = 0
	_combat_observatory_terminal_rejection_count = 0
	_combat_observatory_identity_rejection_count = 0
	_combat_observatory_animation_start_count = 0
	_combat_observatory_animation_finish_count = 0
	_combat_observatory_finish_duplicate_count = 0
	_combat_observatory_rect_evidence_count = 0
	_combat_observatory_source_anchor_count = 0
	_combat_observatory_target_anchor_count = 0
	_combat_observatory_missing_anchor_count = 0
	_combat_observatory_instant_mode_rejection_count = 0
	_combat_observatory_overflow_count = 0
	_combat_observatory_terminal_phase = ""
	_combat_observatory.visible = false
	_observatory_empty_label.visible = true
	_refresh_combat_observatory_header()
	_schedule_layout_settle()


func set_terminal_phase(phase: String) -> bool:
	if phase not in COMBAT_OBSERVATORY_TERMINAL_PHASES:
		return false
	if _combat_observatory_terminal_phase.is_empty():
		_combat_observatory_terminal_phase = phase
	_refresh_combat_observatory_header()
	return _combat_observatory_terminal_phase == phase


func select_combat_observatory_window(receipt_id: String, automatic_focus: bool = false) -> bool:
	if not _combat_observatory_windows.has(receipt_id):
		return false
	# New receipts still animate, but background arrival never replaces a view
	# whose existing Window owns the player's input.
	if automatic_focus and receipt_id != _active_combat_observatory_receipt_id and _automatic_observatory_selection_blocked():
		return false
	# Selecting a retained receipt restores its existing view; never enqueue or replay.
	var selected_record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if not automatic_focus:
		selected_record["user_presentation_choice"] = true
		_combat_observatory_windows[receipt_id] = selected_record
	if bool(selected_record.get("hidden", false)):
		selected_record["hidden"] = false
		var selected_panel := selected_record.get("panel", null) as Control
		if is_instance_valid(selected_panel):
			selected_panel.show()
		_combat_observatory_windows[receipt_id] = selected_record
		_combat_observatory_reopen_count += 1
		_schedule_layout_settle()
	var selected_popup := selected_record.get("popup_window", null) as Window
	if bool(selected_record.get("popped_out", false)) and is_instance_valid(selected_popup):
		if automatic_focus:
			_show_observatory_popup_without_focus(selected_popup)
		else:
			_show_observatory_popup(selected_popup)
	if _active_combat_observatory_receipt_id != receipt_id:
		_active_combat_observatory_receipt_id = receipt_id
		_combat_observatory_switch_count += 1
	for window_id in _combat_observatory_order:
		_apply_combat_observatory_window_style(window_id)
	call_deferred("_ensure_combat_observatory_window_visible", receipt_id, automatic_focus)
	_refresh_combat_observatory_header()
	return true


# Closing is a view operation. Pending Tweens and the existing exact-once
# completion path keep running; neither close nor reopen writes gameplay state.
func close_combat_observatory_window(receipt_id: String) -> bool:
	if not _combat_observatory_windows.has(receipt_id):
		return false
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if bool(record.get("hidden", false)):
		return true
	var panel := record.get("panel", null) as Control
	if not is_instance_valid(panel):
		return false
	record["hidden"] = true
	_last_closed_combat_observatory_receipt_id = receipt_id
	_combat_observatory_windows[receipt_id] = record
	panel.hide()
	var popup := record.get("popup_window", null) as Window
	if is_instance_valid(popup):
		popup.hide()
	_combat_observatory_close_count += 1
	if _active_combat_observatory_receipt_id == receipt_id:
		_active_combat_observatory_receipt_id = ""
		for index in range(_combat_observatory_order.size() - 1, -1, -1):
			var candidate_id := _combat_observatory_order[index]
			var candidate := _combat_observatory_windows.get(candidate_id, {}) as Dictionary
			if not bool(candidate.get("hidden", false)):
				select_combat_observatory_window(candidate_id, true)
				break
	_refresh_combat_observatory_header()
	_schedule_layout_settle()
	_sync_combat_flank_occupancy()
	return true


# View relocation only: move the existing panel and its live AttackStage.
# No receipt replay, new tween, gameplay command, HP calculation, or rule write.
func pop_out_combat_observatory_window(
	receipt_id: String,
	automatic_for_visibility: bool = false
) -> bool:
	if not _combat_observatory_windows.has(receipt_id):
		return false
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var panel := record.get("panel", null) as PanelContainer
	if not is_instance_valid(panel):
		return false
	var popup := record.get("popup_window", null) as Window
	if bool(record.get("popped_out", false)):
		# A repeated passive request does not select the already visible receipt.
		if automatic_for_visibility:
			return is_instance_valid(popup) and popup.visible and not bool(record.get("hidden", false))
		return select_combat_observatory_window(receipt_id)
	var creates_popup := not is_instance_valid(popup)
	if automatic_for_visibility and not creates_popup and bool(record.get("user_presentation_choice", false)):
		return false
	if creates_popup:
		# Embedded windows share the main viewport and remain in runtime captures.
		get_viewport().gui_embed_subwindows = true
		popup = Window.new()
		popup.name = "CombatPopOut_%s" % receipt_id.sha256_text().left(12)
		popup.visible = false
		popup.set_meta(&"combat_observatory_receipt", receipt_id)
		popup.exclusive = false
		popup.unresizable = false
		# The complete public stage and controls must fit, including theme minima.
		var panel_minimum := panel.get_combined_minimum_size()
		var compact_summary := automatic_for_visibility and not bool(record.get("expanded", true))
		var minimum_height := maxi(48, ceili(panel_minimum.y)) if compact_summary else 300
		popup.min_size = Vector2i(320, minimum_height)
		popup.size = Vector2i(
			maxi(320, ceili(panel_minimum.x)),
			minimum_height if compact_summary else maxi(380, ceili(panel_minimum.y))
		)
		popup.title = _observatory_popup_caption(record, bool(record.get("automatic_summary_collapsed", false)))
		popup.close_requested.connect(close_combat_observatory_window.bind(receipt_id))
		add_child(popup)
		var viewport_size := get_viewport_rect().size
		var cascade := posmod(_combat_observatory_order.find(receipt_id), 4) * 24
		# Embedded Window decorations previously covered Header pacing controls.
		# Preserve that live input strip; this only chooses initial geometry.
		var header_bottom := 100.0
		var ancestor := get_parent()
		while is_instance_valid(ancestor):
			var header := ancestor.get_node_or_null("RootMargin/Shell/Header") as Control
			if is_instance_valid(header) and header.get_viewport() == get_viewport():
				header_bottom = header.get_global_rect().end.y
			var controls := ancestor.get_node_or_null(
				"RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay/Margin/Rows/WindowControls"
			) as Control
			if not is_instance_valid(controls) and is_instance_valid(_observatory_shell_next_button):
				controls = _observatory_shell_next_button.get_parent() as Control
			if is_instance_valid(controls) and controls.get_viewport() == get_viewport():
				header_bottom = maxf(header_bottom, controls.get_global_rect().end.y)
			if is_instance_valid(header) and is_instance_valid(controls):
				break
			ancestor = ancestor.get_parent()
		popup.position = _combat_popout_initial_position(viewport_size, popup.size, cascade, header_bottom)
	if automatic_for_visibility:
		var automatic_summary := bool(record.get("automatic_summary_collapsed", false)) and not bool(record.get("expanded", true)) and not bool(record.get("pinned", false)) and not bool(record.get("user_presentation_choice", false)) and not bool(record.get("manual_expansion_requested", false))
		var position: Variant = _automatic_combat_popup_position(popup, popup.position, automatic_summary)
		if position == null and creates_popup and bool(record.get("expanded", true)):
			# Keep the live stage and put the public description one click away.
			_set_compact_battle_layout(record, true)
			popup.min_size.y = ceili(panel.get_combined_minimum_size().y)
			popup.size.y = popup.min_size.y
			position = _automatic_combat_popup_position(popup, popup.position, false, {}, true)
			if position == null and bool(record.get("animation_pending", false)) and _opens_short_combat_window(record):
				position = _fit_live_battle_around_results(popup)
			if position == null:
				_set_compact_battle_layout(record, false)
		if position == null:
			if creates_popup:
				popup.free()
			if bool(record.get("expanded", true)):
				record["automatic_visibility_docked"] = true
				_combat_observatory_windows[receipt_id] = record
			return false
		popup.position = position as Vector2i
		record["last_automatic_popup_bounds"] = Rect2i(popup.position, popup.size)
		record["automatic_visibility_docked"] = false
	panel.reparent(popup, false)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	record["popup_window"] = popup
	record["popped_out"] = true
	var popout_button := record.get("popout_button", null) as Button
	if is_instance_valid(popout_button):
		popout_button.text = "收回"
		_set_observatory_tooltip(popout_button, "将同一战斗窗口收回侧栏；保留当前演出")
	_combat_observatory_windows[receipt_id] = record
	# A retained docked panel can be expanded while its old Window still has
	# the size of a folded result. Refit only when the open contents are clipped.
	var minimum := panel.get_combined_minimum_size()
	var needs_expanded_size := not creates_popup and not automatic_for_visibility and (
		popup.size.x < ceili(minimum.x) or popup.size.y < ceili(minimum.y)
	)
	if not bool(record.get("expanded", true)) or needs_expanded_size:
		call_deferred("_sync_combat_observatory_popup_geometry", receipt_id)
	if automatic_for_visibility:
		_combat_observatory_auto_popout_count += 1
	else:
		_combat_observatory_popout_count += 1
	if automatic_for_visibility:
		# Visibility never grants input focus to an automatically opened view.
		_show_observatory_popup_without_focus(popup)
		call_deferred("_ensure_combat_observatory_window_visible", receipt_id, true)
	else:
		select_combat_observatory_window(receipt_id, automatic_for_visibility)
	_refresh_combat_observatory_header()
	_schedule_layout_settle()
	_sync_combat_flank_occupancy()
	return true


func dock_combat_observatory_window(receipt_id: String) -> bool:
	return _dock_combat_observatory_window(receipt_id, true)


func _dock_combat_observatory_window(receipt_id: String, player_requested: bool) -> bool:
	if not _combat_observatory_windows.has(receipt_id) or not is_instance_valid(_observatory_window_rail):
		return false
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if not bool(record.get("popped_out", false)):
		return true
	var panel := record.get("panel", null) as PanelContainer
	var popup := record.get("popup_window", null) as Window
	if not is_instance_valid(panel):
		return false
	if is_instance_valid(popup):
		popup.hide()
	panel.reparent(_observatory_window_rail, false)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel.size = panel.custom_minimum_size
	# Restore receipt order even when several earlier windows remain popped out.
	var insertion_index := int(is_instance_valid(_observatory_empty_label) and _observatory_empty_label.get_parent() == _observatory_window_rail)
	for candidate_id in _combat_observatory_order:
		if candidate_id == receipt_id:
			break
		var candidate := _combat_observatory_windows.get(candidate_id, {}) as Dictionary
		var candidate_panel := candidate.get("panel", null) as Control
		if is_instance_valid(candidate_panel) and candidate_panel.get_parent() == _observatory_window_rail:
			insertion_index += 1
	_observatory_window_rail.move_child(panel, clampi(insertion_index, 0, _observatory_window_rail.get_child_count() - 1))
	record["popped_out"] = false
	var popout_button := record.get("popout_button", null) as Button
	if is_instance_valid(popout_button):
		popout_button.text = "弹出"
		_set_observatory_tooltip(popout_button, "弹出可拖动、缩放的战斗窗口；保留当前演出")
	panel.visible = not bool(record.get("hidden", false))
	_combat_observatory_windows[receipt_id] = record
	if player_requested:
		_combat_observatory_dock_count += 1
		if not bool(record.get("hidden", false)):
			select_combat_observatory_window(receipt_id)
	_refresh_combat_observatory_header()
	_schedule_layout_settle()
	_sync_combat_flank_occupancy()
	return true


func _sync_combat_flank_occupancy() -> void:
	var occupied := false
	for entry_v in _combat_observatory_windows.values():
		if not (entry_v is Dictionary):
			continue
		var entry := entry_v as Dictionary
		if not bool(entry.get("popped_out", false)) or bool(entry.get("hidden", false)):
			continue
		var popup := entry.get("popup_window") as Window
		if is_instance_valid(popup) and popup.visible:
			occupied = true
			break
	if occupied != _combat_flank_occupied:
		_combat_flank_occupied = occupied
		combat_flank_occupancy_changed.emit(occupied)


static func _combat_popout_initial_position(viewport_size: Vector2, popup_size: Vector2i, cascade: int, header_bottom: float) -> Vector2i:
	# Current embedded chrome extends 32 px above its client rectangle. Keep
	# another 8 px clear of the actual Header; no authority or receipt changes.
	var minimum_client_top := int(ceilf(header_bottom)) + 40
	return Vector2i(
		maxi(12, int(viewport_size.x) - popup_size.x - 16),
		maxi(minimum_client_top, mini(minimum_client_top + cascade, int(viewport_size.y) - popup_size.y - 12))
	)


func _automatic_combat_popup_position(popup: Window, preferred: Vector2i, compact_summary := false, movable_summaries: Dictionary = {}, short_stage := false) -> Variant:
	var shell: Control
	var ancestor := get_parent()
	while is_instance_valid(ancestor):
		var candidate := ancestor.get_node_or_null("RootMargin/Shell") as Control
		if is_instance_valid(candidate) and candidate.get_viewport() == get_viewport():
			shell = candidate
			break
		ancestor = ancestor.get_parent()
	if not is_instance_valid(shell):
		return preferred # Standalone combat surfaces keep their own placement.

	var header := _combat_observatory_visible_control_rect(shell.get_node("Header") as Control)
	var track := _combat_observatory_visible_control_rect(shell.get_node("TrackPanel") as Control)
	var dock := _combat_observatory_visible_control_rect(shell.get_node("DockPanel") as Control)
	if not header.has_area() or not track.has_area() or not dock.has_area():
		return null
	var controls := shell.get_node_or_null(
		"TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay/Margin/Rows/WindowControls"
	) as Control
	if not is_instance_valid(controls) and is_instance_valid(_observatory_shell_next_button):
		controls = _observatory_shell_next_button.get_parent() as Control
	var window_controls := _combat_observatory_visible_control_rect(controls)
	var public_history := Rect2()
	var planet := Rect2()
	if compact_summary:
		public_history = _combat_observatory_visible_control_rect(shell.get_node_or_null("TableArea/V075RightSidebar/PublicActionFeedPanel") as Control)
		planet = _combat_observatory_visible_control_rect(shell.get_node_or_null("TableArea/PlanetBoard/PlanetRows/PlanetStageViewport") as Control)
	var roster := _combat_observatory_visible_control_rect(shell.get_node_or_null("TableArea/RosterPanel") as Control)
	var board := shell.get_node_or_null("TableArea/PlanetBoard/PlanetRows/PlanetStageViewport/MapHost/PlanetMapView") as Control
	var globe := Rect2()
	if is_instance_valid(board) and board.is_visible_in_tree():
		var transform := board.get_global_transform_with_canvas()
		var center: Vector2 = transform * (board.call("_globe_center") as Vector2)
		var radius: float = board.call("_globe_radius")
		var radii := radius * Vector2(transform.x.length(), transform.y.length())
		globe = Rect2(center - radii, radii * 2.0)
	var occupied: Array[Rect2] = []
	var viewport := get_viewport_rect()
	for entry: Dictionary in _combat_observatory_windows.values():
		var other := entry.get("popup_window") as Window
		if not is_instance_valid(other) or other == popup or not other.is_embedded() or movable_summaries.has(other):
			continue
		if not entry.get("popped_out", false) or entry.get("hidden", false) or (not other.visible and not _combat_popup_is_masked(other)):
			continue
		var bounds := _combat_popup_frame(other)
		if not compact_summary and bool(entry.get("expanded", true)):
			# Expanded battles occupy separate columns even when their heights differ.
			bounds.position.y = viewport.position.y
			bounds.size.y = viewport.size.y
		occupied.append(bounds.grow(4.0))
	if roster.has_area():
		occupied.append(roster)
	if globe.has_area():
		occupied.append(globe)
	var resize_margin := maxi(0, popup.get_theme_constant("resize_margin"))
	var title_margin := maxi(0, popup.get_theme_constant("title_height")) + resize_margin
	var side_track := track.size.y > track.size.x and track.end.x < viewport.get_center().x
	var top_edge := header.end.y if side_track else maxf(header.end.y, track.end.y)
	var top := ceili(top_edge + title_margin + 8.0)
	var bottom := floori(dock.position.y - popup.size.y - resize_margin - 8.0)
	var left_edge := maxf(viewport.position.x, track.end.x) if side_track else viewport.position.x
	var left := ceili(left_edge + maxf(12.0, resize_margin))
	var right := floori(viewport.end.x - popup.size.x - maxf(16.0, resize_margin))
	if short_stage:
		var navigation := ancestor.find_child("InformationPanelDock", true, false) as Control
		var navigation_rect := _combat_observatory_visible_control_rect(navigation)
		var target_rect := _combat_observatory_visible_control_rect(shell.get_node_or_null("TargetPanel") as Control)
		if navigation_rect.has_area():
			var below_nav_top := ceili(navigation_rect.end.y + title_margin)
			if below_nav_top <= bottom:
				top = maxi(top, below_nav_top)
		if target_rect.has_area():
			var above_target_bottom := floori(target_rect.position.y - popup.size.y - resize_margin)
			if above_target_bottom >= top:
				bottom = mini(bottom, above_target_bottom)
		if top > bottom:
			top = ceili(top_edge + title_margin + 2.0)
			bottom = floori(dock.position.y - popup.size.y - resize_margin)
	if top > bottom or left > right:
		return null
	var preferred_x := clampi(preferred.x, left, right)
	var preferred_y := clampi(preferred.y, top, bottom)
	var candidates_y: Array[int] = [preferred_y, top, bottom]
	if public_history.has_area():
		candidates_y.append(clampi(floori(public_history.position.y - popup.size.y - resize_margin - 8.0), top, bottom))
		candidates_y.append(clampi(ceili(public_history.end.y + title_margin + 8.0), top, bottom))
	for x in [preferred_x, right, left]:
		for y in candidates_y:
			var position := Vector2i(x, y)
			var bounds := Rect2(Vector2(position), Vector2(popup.size)).grow_individual(
				resize_margin, title_margin, resize_margin, resize_margin
			)
			if occupied.any(func(area: Rect2) -> bool: return bounds.intersects(area)):
				continue
			if public_history.has_area() and bounds.intersects(public_history.grow(4.0)):
				continue
			if planet.has_area() and bounds.has_point(planet.get_center()):
				continue
			if viewport.encloses(bounds) and (
				not window_controls.has_area() or not bounds.intersects(window_controls.grow(8.0))
			):
				return position
	return null


func _combat_popup_frame(popup: Window) -> Rect2:
	return ObservatoryFocusPolicy.decorated_frame(popup)


func _place_first_expanded_result(popup: Window) -> bool:
	var position: Variant = _automatic_combat_popup_position(popup, popup.position)
	if position != null:
		popup.position = position as Vector2i
		return true
	# A player's chosen result takes priority over untouched automatic summaries.
	var movable := _movable_combat_results(popup, false)
	if movable.is_empty():
		return false
	position = _automatic_combat_popup_position(popup, popup.position, false, movable)
	if position == null:
		return false
	popup.position = position as Vector2i
	var expanded_frame := _combat_popup_frame(popup).grow(4.0)
	for other: Window in movable:
		if expanded_frame.intersects(_combat_popup_frame(other)):
			_sync_combat_observatory_popup_geometry(movable[other])
	return true


func _fit_live_battle_around_results(popup: Window) -> Variant:
	if _hand_gesture_owns_main_input() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return null
	# Move folded results first. Only yield an expanded result if both live
	# battles cannot otherwise use separate columns.
	for include_expanded: bool in [false, true]:
		var movable := _movable_combat_results(popup, include_expanded)
		if movable.is_empty():
			continue
		var position: Variant = _automatic_combat_popup_position(popup, popup.position, false, movable, true)
		if position == null:
			continue
		popup.position = position as Vector2i
		var frame := _combat_popup_frame(popup).grow(4.0)
		for other: Window in movable:
			var receipt_id: String = movable[other]
			var record := _combat_observatory_windows[receipt_id] as Dictionary
			var occupied := _combat_popup_frame(other)
			# Expanded stages reserve their column including space above and below.
			if record.get("expanded", true):
				if frame.position.x < occupied.end.x and occupied.position.x < frame.end.x:
					call_deferred("_collapse_completed_automatic_attack_window", receipt_id, true)
			elif frame.intersects(occupied):
				call_deferred("_sync_combat_observatory_popup_geometry", receipt_id)
		return position
	return null


func _movable_combat_results(popup: Window, include_expanded: bool) -> Dictionary:
	var movable := {}
	for entry: Dictionary in _combat_observatory_windows.values():
		var other := entry.get("popup_window") as Window
		if not is_instance_valid(other) or other == popup or not other.visible or not other.is_embedded():
			continue
		if entry.get("animation_pending", false) or entry.get("pinned", false) or entry.get("hidden", false) \
				or entry.get("manual_expansion_requested", false) or entry.get("user_presentation_choice", false) \
				or entry.get("last_automatic_popup_bounds") != Rect2i(other.position, other.size) \
				or ObservatoryFocusPolicy.focused_popup_owns_selection(entry):
			continue
		if entry.get("expanded", true):
			if not include_expanded or not entry.get("auto_popout_for_visibility", false) \
					or entry["receipt_id"] == _active_combat_observatory_receipt_id:
				continue
		elif not entry.get("automatic_summary_collapsed", false):
			continue
		movable[other] = entry["receipt_id"]
	return movable


func _toggle_combat_observatory_popout(receipt_id: String) -> void:
	if not _combat_observatory_windows.has(receipt_id):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if bool(record.get("popped_out", false)):
		dock_combat_observatory_window(receipt_id)
	else:
		pop_out_combat_observatory_window(receipt_id)


func _combat_observatory_popout_window_count() -> int:
	var count := 0
	for record_variant in _combat_observatory_windows.values():
		count += int(bool((record_variant as Dictionary).get("popped_out", false)))
	return count


func reopen_combat_observatory_window(receipt_id: String) -> bool:
	return select_combat_observatory_window(receipt_id)


func _build_combat_observatory_reopen_control() -> void:
	if is_instance_valid(_observatory_reopen_button):
		return
	var header := _observatory_next_button.get_parent() as HBoxContainer
	if not is_instance_valid(header):
		return
	_observatory_reopen_button = MenuButton.new()
	_observatory_reopen_button.name = "ReopenObservatoryWindow"
	_observatory_reopen_button.custom_minimum_size = Vector2(82.0, 26.0)
	_observatory_reopen_button.text = "重新打开"
	_observatory_reopen_button.tooltip_text = "恢复已关闭的战斗窗口；不会重播或重复结算"
	_observatory_reopen_button.get_popup().id_pressed.connect(
		_on_combat_observatory_reopen_item
	)
	header.add_child(_observatory_reopen_button)


func _refresh_combat_observatory_reopen_control() -> void:
	if not is_instance_valid(_observatory_reopen_button):
		return
	var popup := _observatory_reopen_button.get_popup()
	popup.clear()
	for receipt_id in _combat_observatory_order:
		var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
		if not bool(record.get("hidden", false)):
			continue
		var summary := str(record.get("summary", "")).strip_edges()
		var title := _combat_observatory_event_title(str(record.get("event_kind", "")))
		var item_index := popup.item_count
		popup.add_item("%s · %s" % [title, summary.left(42)], item_index)
		popup.set_item_metadata(item_index, receipt_id)
	_observatory_reopen_button.disabled = popup.item_count == 0
	_observatory_reopen_button.visible = popup.item_count > 0


func _on_combat_observatory_reopen_item(item_id: int) -> void:
	if not is_instance_valid(_observatory_reopen_button):
		return
	var popup := _observatory_reopen_button.get_popup()
	var item_index := popup.get_item_index(item_id)
	if item_index < 0:
		return
	reopen_combat_observatory_window(str(popup.get_item_metadata(item_index)))


func _combat_observatory_hidden_window_count() -> int:
	var count := 0
	for record_variant in _combat_observatory_windows.values():
		count += int(bool((record_variant as Dictionary).get("hidden", false)))
	return count


func set_combat_observatory_window_expanded(
	receipt_id: String,
	expanded: bool
) -> bool:
	if not _combat_observatory_windows.has(receipt_id):
		return false
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if bool(record.get("expanded", true)) == expanded:
		return true
	var panel := record.get("panel", null) as PanelContainer
	var body := record.get("body", null) as Control
	var expand_button := record.get("expand_button", null) as Button
	if panel == null or body == null or expand_button == null:
		return false
	var popup := record.get("popup_window", null) as Window
	if not expanded and bool(record.get("popped_out", false)) and is_instance_valid(popup):
		record["expanded_popup_size"] = popup.size
		record["expanded_popup_position"] = popup.position
	record["expanded"] = expanded
	expand_button.set_pressed_no_signal(expanded)
	body.visible = expanded
	(record.skip_button as Button).visible = expanded and _opens_short_combat_window(record)
	if record.get("compact_battle_layout", false):
		var details := record.get("details_button") as Button
		details.visible = expanded
		details.set_pressed_no_signal(false)
		_show_compact_battle_details(record, false)
	panel.custom_minimum_size = Vector2(
		COMBAT_OBSERVATORY_WINDOW_SIZE.x,
		COMBAT_OBSERVATORY_WINDOW_SIZE.y if expanded else 48.0
	)
	expand_button.text = "收起" if expanded else "展开"
	if expanded:
		_combat_observatory_expand_count += 1
	else:
		_combat_observatory_collapse_count += 1
	_combat_observatory_windows[receipt_id] = record
	call_deferred("_sync_combat_observatory_popup_geometry", receipt_id)
	_refresh_combat_observatory_header()
	_schedule_layout_settle()
	return true


func _combat_popup_geometry_was_adjusted(record: Dictionary, popup: Window) -> bool:
	return is_instance_valid(popup) and popup.visible and record.has("last_automatic_popup_bounds") and record["last_automatic_popup_bounds"] != Rect2i(popup.position, popup.size)


func _collapse_completed_automatic_military_window(receipt_id: String) -> void:
	_collapse_completed_automatic_attack_window(receipt_id, true)


# A clipped automatic attack keeps its running stage in the sidebar. Once it
# settles, an untouched result can fit as a compact Window without the body.
func _collapse_completed_automatic_attack_window(receipt_id: String, allow_expanded_popup: bool = false) -> void:
	if not _combat_observatory_windows.has(receipt_id):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var docked_for_layout := bool(record.get("automatic_visibility_docked", false))
	var expanded_popup := allow_expanded_popup and bool(record.get("auto_popout_for_visibility", false))
	if (
		(not expanded_popup and not docked_for_layout)
		or bool(record.get("animation_pending", false))
		or bool(record.get("hidden", false))
		or bool(record.get("pinned", false))
		or bool(record.get("manual_expansion_requested", false))
		or bool(record.get("user_presentation_choice", false))
		or not bool(record.get("expanded", true))
		or ObservatoryFocusPolicy.focused_popup_owns_selection(record)
	):
		return
	var stage_evidence := (record.get("evidence", {}) as Dictionary).get("attack_stage", {}) as Dictionary
	var outcome := str(stage_evidence.get("outcome_label", "")).strip_edges()
	var popup := record.get("popup_window", null) as Window
	if _combat_popup_geometry_was_adjusted(record, popup):
		return
	if is_instance_valid(popup) and not outcome.is_empty():
		popup.title = _observatory_popup_caption(record, true)
	record["automatic_summary_collapsed"] = true
	_combat_observatory_windows[receipt_id] = record
	set_combat_observatory_window_expanded(receipt_id, false)
	if docked_for_layout:
		call_deferred("_show_completed_summary_from_dock", receipt_id, outcome)

	if expanded_popup and not _combat_observatory_tweens.is_empty() and not _battle_flank_retry_scheduled:
		_battle_flank_retry_scheduled = true
		_show_waiting_battles_on_free_flanks.call_deferred()


# A folded result can make room for a battle that already started in the rail.
# Reparent its existing stage after the collapsed popup has settled.
func _show_waiting_battles_on_free_flanks() -> void:
	_battle_flank_retry_scheduled = false
	if not is_inside_tree() or _combat_observatory_application_modal_visible:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _hand_gesture_owns_main_input():
		return
	var prioritized_waiting := _combat_observatory_order.duplicate()
	prioritized_waiting.sort_custom(func(a: String, b: String) -> bool:
		var pa := _observatory_event_priority(str((_combat_observatory_windows.get(a, {}) as Dictionary).get("event_kind", "")))
		var pb := _observatory_event_priority(str((_combat_observatory_windows.get(b, {}) as Dictionary).get("event_kind", "")))
		if pa != pb:
			return pa > pb
		return _combat_observatory_order.find(a) < _combat_observatory_order.find(b)
	)
	for receipt_id in prioritized_waiting:
		if not _combat_observatory_tweens.has(receipt_id):
			continue
		var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
		if (
			not record.get("automatic_visibility_docked", false)
			or not record.get("animation_pending", false)
			or not record.get("expanded", true)
			or record.get("popped_out", false)
			or record.get("hidden", false)
			or record.get("pinned", false)
			or record.get("user_presentation_choice", false)
			or record.get("manual_expansion_requested", false)
			or not _opens_short_combat_window(record)
		):
			continue
		if pop_out_combat_observatory_window(receipt_id, true):
			record = _combat_observatory_windows[receipt_id]
			record["auto_popout_for_visibility"] = true


func _show_completed_summary_from_dock(receipt_id: String, outcome: String) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if (
		not is_inside_tree()
		or receipt_id != _active_combat_observatory_receipt_id
		or _combat_observatory_application_modal_visible
		or _automatic_observatory_selection_blocked()
	):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if (
		not bool(record.get("automatic_visibility_docked", false))
		or not bool(record.get("automatic_summary_collapsed", false))
		or bool(record.get("expanded", true))
		or bool(record.get("hidden", false))
		or bool(record.get("pinned", false))
		or bool(record.get("manual_expansion_requested", false))
		or bool(record.get("user_presentation_choice", false))
	):
		return
	if not pop_out_combat_observatory_window(receipt_id, true):
		return
	var popup := (_combat_observatory_windows[receipt_id] as Dictionary).get("popup_window") as Window
	if is_instance_valid(popup) and not outcome.is_empty():
		popup.title = _observatory_popup_caption(record, true)


# A collapsed body must shrink the real embedded Window, not just its panel.
# Expanded geometry is retained so explicit expansion restores the player's view.
func _sync_combat_observatory_popup_geometry(receipt_id: String) -> void:
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var popup := record.get("popup_window", null) as Window
	var panel := record.get("panel", null) as PanelContainer
	if not bool(record.get("popped_out", false)) or not is_instance_valid(popup) or not is_instance_valid(panel):
		return
	var minimum := panel.get_combined_minimum_size()
	if bool(record.get("expanded", true)):
		var retained_size: Vector2i = record.get("expanded_popup_size", popup.size)
		var short_stage := bool(record.get("compact_battle_layout", false))
		var height_floor := ceili(minimum.y) if short_stage else 380
		popup.min_size = Vector2i(320, height_floor if short_stage else 300)
		popup.size = Vector2i(maxi(retained_size.x, ceili(minimum.x)), maxi(height_floor, maxi(retained_size.y, ceili(minimum.y))))
		if record.has("expanded_popup_position"):
			popup.position = record.get("expanded_popup_position")
		elif bool(record.get("automatic_summary_collapsed", false)) and bool(record.get("manual_expansion_requested", false)):
			if not record.get("player_adjusted_summary_geometry", false) and _place_first_expanded_result(popup):
				return
			# Preserve a player's position, or fit the client if the table has no free flank.
			var viewport := get_viewport_rect()
			var inset := maxi(0, popup.get_theme_constant("resize_margin")) + 8
			var title_inset := maxi(0, popup.get_theme_constant("title_height")) + inset
			var top_left := Vector2i(ceili(viewport.position.x) + inset, ceili(viewport.position.y) + title_inset)
			var bottom_right := Vector2i(floori(viewport.end.x) - inset, floori(viewport.end.y) - inset) - popup.size
			popup.position = popup.position.clamp(top_left, bottom_right.max(top_left))
		return
	if bool(record.get("automatic_summary_collapsed", false)) and not bool(record.get("manual_expansion_requested", false)) and not bool(record.get("user_presentation_choice", false)) and not bool(record.get("pinned", false)) and _combat_popup_geometry_was_adjusted(record, popup):
		return
	popup.min_size = Vector2i(320, maxi(48, int(ceilf(minimum.y))))
	popup.size = Vector2i(maxi(popup.size.x, int(ceilf(minimum.x))), popup.min_size.y)
	if not bool(record.get("automatic_summary_collapsed", false)):
		return
	if bool(record.get("user_presentation_choice", false)) or bool(record.get("manual_expansion_requested", false)) or bool(record.get("pinned", false)) or ObservatoryFocusPolicy.focused_popup_owns_selection(record):
		# Folding a player-controlled result keeps its current anchor and reachable Expand control.
		return
	var track_bottom := 258.0
	var ancestor := get_parent()
	while is_instance_valid(ancestor):
		var track := ancestor.get_node_or_null("RootMargin/Shell/TrackPanel") as Control
		if is_instance_valid(track) and track.get_viewport() == get_viewport():
			track_bottom = track.get_global_rect().end.y
			break
		ancestor = ancestor.get_parent()
	var cascade := posmod(_combat_observatory_order.find(receipt_id), 4) * 24
	var preferred := _combat_popout_initial_position(get_viewport_rect().size, popup.size, cascade, track_bottom)
	var position: Variant = _automatic_combat_popup_position(popup, preferred, true)
	if position == null:
		_dock_combat_observatory_window(receipt_id, false)
	else:
		popup.position = position as Vector2i
		record["last_automatic_popup_bounds"] = Rect2i(popup.position, popup.size)
		_combat_observatory_windows[receipt_id] = record


func set_combat_observatory_window_pinned(
	receipt_id: String,
	pinned: bool
) -> bool:
	if not _combat_observatory_windows.has(receipt_id):
		return false
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if bool(record.get("pinned", false)) == pinned:
		return true
	var pin_button := record.get("pin_button", null) as Button
	if pin_button == null:
		return false
	record["pinned"] = pinned
	pin_button.set_pressed_no_signal(pinned)
	# Keep the header width stable when toggled; otherwise the pinned caption
	# can push Close outside the retained popup's initial client rectangle.
	pin_button.text = "固定"
	_set_observatory_tooltip(pin_button, "取消固定此战斗窗口" if pinned else "固定此战斗窗口，优先保留观测")
	if pinned:
		_combat_observatory_pin_count += 1
	else:
		_combat_observatory_unpin_count += 1
	_combat_observatory_windows[receipt_id] = record
	_apply_combat_observatory_window_style(receipt_id)
	_refresh_combat_observatory_header()
	return true


func _switch_combat_observatory_window(direction: int) -> void:
	if _combat_observatory_order.is_empty():
		return
	var current_index := _combat_observatory_order.find(
		_active_combat_observatory_receipt_id
	)
	if current_index < 0:
		current_index = 0
	var next_index := posmod(
		current_index + (-1 if direction < 0 else 1),
		_combat_observatory_order.size()
	)
	select_combat_observatory_window(
		_combat_observatory_order[next_index]
	)


func _on_combat_observatory_window_selected(receipt_id: String) -> void:
	select_combat_observatory_window(receipt_id)


func _on_combat_observatory_window_expanded(
	expanded: bool,
	receipt_id: String
) -> void:
	if expanded and _combat_observatory_windows.has(receipt_id):
		var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
		if record.get("automatic_summary_collapsed", false) and not record.has("expanded_popup_position"):
			var popup := record.get("popup_window") as Window
			record["player_adjusted_summary_geometry"] = _combat_popup_geometry_was_adjusted(record, popup)
		record["manual_expansion_requested"] = true
		_combat_observatory_windows[receipt_id] = record
	set_combat_observatory_window_expanded(receipt_id, expanded)


func _on_combat_observatory_window_pinned(
	pinned: bool,
	receipt_id: String
) -> void:
	set_combat_observatory_window_pinned(receipt_id, pinned)


func _create_combat_observatory_window(
	receipt_id: String,
	cue: Dictionary,
	animation_cue: Dictionary,
	fingerprint: String
) -> PanelContainer:
	if (
		not is_instance_valid(_observatory_window_rail)
	):
		return null
	_evict_oldest_unpinned_combat_observatory_window()
	var event_kind := str(cue.get("event_kind", ""))
	var payload := cue.get("public_payload", {}) as Dictionary
	var animation_projection := animation_cue.get("projection", {}) as Dictionary
	var summary := str(payload.get("public_summary", "")).strip_edges()
	if summary.is_empty():
		summary = _cue_summary(event_kind, payload)
	if summary.is_empty():
		summary = "公开战斗效果已结算"
	var panel := PanelContainer.new()
	panel.name = "CombatObservatoryWindow_%s" % receipt_id.sha256_text().left(12)
	panel.custom_minimum_size = COMBAT_OBSERVATORY_WINDOW_SIZE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_set_observatory_tooltip(panel, _combat_observatory_event_title(event_kind))
	panel.set_meta("presentation_receipt_id", receipt_id)
	panel.set_meta("presentation_only", true)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 7)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 7)
	margin.add_theme_constant_override("margin_bottom", 6)
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	margin.add_child(rows)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	var select_button := Button.new()
	select_button.name = "SelectWindow"
	select_button.custom_minimum_size = Vector2(88.0, 25.0)
	select_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	select_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	select_button.text = _combat_observatory_event_title(event_kind)
	_set_observatory_tooltip(select_button, "切换到此公开战斗观测窗")
	select_button.pressed.connect(
		_on_combat_observatory_window_selected.bind(receipt_id)
	)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 4)
	rows.add_child(title_row)
	title_row.add_child(select_button)
	var skip := Button.new()
	skip.name = "SkipBattle"
	skip.text = "跳过动画"
	skip.disabled = true
	_set_observatory_tooltip(skip, "立即显示这场战斗的结果。")
	skip.pressed.connect(_skip_battle_animation.bind(receipt_id))
	title_row.add_child(skip)
	var details := Button.new()
	details.name = "BattleDetails"
	details.text = "战斗详情"
	details.toggle_mode = true
	details.hide()
	title_row.add_child(details)
	details.toggled.connect(_on_compact_battle_details.bind(receipt_id))
	rows.add_child(header)
	var pin_button := Button.new()
	pin_button.name = "PinWindow"
	pin_button.custom_minimum_size = Vector2(48.0, 25.0)
	pin_button.toggle_mode = true
	pin_button.text = "固定"
	_set_observatory_tooltip(pin_button, "固定后自动清理会优先保留此窗口")
	pin_button.toggled.connect(
		_on_combat_observatory_window_pinned.bind(receipt_id)
	)
	header.add_child(pin_button)
	var expand_button := Button.new()
	expand_button.name = "ExpandWindow"
	expand_button.custom_minimum_size = Vector2(48.0, 25.0)
	expand_button.toggle_mode = true
	expand_button.button_pressed = true
	expand_button.text = "收起"
	_set_observatory_tooltip(expand_button, "展开或收起只读公开细节")
	expand_button.toggled.connect(
		_on_combat_observatory_window_expanded.bind(receipt_id)
	)
	header.add_child(expand_button)
	var close_button := Button.new()
	close_button.name = "CloseWindow"
	close_button.custom_minimum_size = Vector2(28.0, 25.0)
	close_button.text = "×"
	_set_observatory_tooltip(close_button, "关闭窗口；可从重新打开菜单恢复，战斗照常结算")
	close_button.pressed.connect(close_combat_observatory_window.bind(receipt_id))
	var popout_button := Button.new()
	popout_button.name = "PopOutWindow"
	popout_button.custom_minimum_size = Vector2(44.0, 25.0)
	popout_button.text = "弹出"
	_set_observatory_tooltip(popout_button, "弹出可拖动、缩放的战斗窗口；保留当前演出")
	popout_button.pressed.connect(_toggle_combat_observatory_popout.bind(receipt_id))
	header.add_child(popout_button)
	header.add_child(close_button)
	var body := VBoxContainer.new()
	body.name = "PublicDetails"
	body.add_theme_constant_override("separation", 3)
	rows.add_child(body)
	var summary_label := Label.new()
	summary_label.name = "PublicSummary"
	summary_label.text = summary
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.max_lines_visible = 2
	summary_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	summary_label.add_theme_color_override("font_color", Color("#d7e6ee"))
	summary_label.add_theme_font_size_override("font_size", 11)
	body.add_child(summary_label)
	var route_label := Label.new()
	route_label.name = "PublicTarget"
	route_label.text = _combat_observatory_public_target(
		payload,
		animation_projection
	)
	route_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	route_label.add_theme_color_override("font_color", Color("#7fb8ca"))
	route_label.add_theme_font_size_override("font_size", 10)
	body.add_child(route_label)
	var attack_stage := AttackStageScene.instantiate()
	attack_stage.name = "AttackStage"
	attack_stage.embedded_wheel.connect(_route_observatory_wheel)
	attack_stage.configure_public_monsters(_projection.get("public_monsters", []) as Array)
	body.add_child(attack_stage)
	var progress := ProgressBar.new()
	progress.name = "AnimationProgress"
	progress.custom_minimum_size = Vector2(0.0, 6.0)
	progress.show_percentage = false
	progress.value = 0.0
	body.add_child(progress)
	_observatory_window_rail.add_child(panel)
	var record := {
		"receipt_id": receipt_id,
		"fingerprint": fingerprint,
		"event_kind": event_kind,
		"summary": summary,
		"animation_cue": animation_cue.duplicate(true),
		"animation_projection": animation_projection.duplicate(true),
		"public_payload": payload.duplicate(true),
		"stage_payload": _combat_attack_stage_payload(
			event_kind,
			payload,
			animation_projection
		),
		"attack_stage": attack_stage,
		"panel": panel,
		"body": body,
		"select_button": select_button,
		"skip_button": skip,
		"details_button": details,
		"window_controls": header,
		"pin_button": pin_button,
		"expand_button": expand_button,
		"progress": progress,
		"expanded": true,
		"manual_expansion_requested": false,
		"user_presentation_choice": false,
		"automatic_summary_collapsed": false,
		"pinned": false,
		"hidden": false,
		"popped_out": false,
		"popup_window": null,
		"popout_button": popout_button,
		"animation_pending": true,
		"start_attempt_count": 0,
		"evidence": {},
	}
	_combat_observatory_windows[receipt_id] = record
	skip.visible = _opens_short_combat_window(record)
	_combat_observatory_order.append(receipt_id)
	select_button.resized.connect(_refresh_observatory_select_copy.bind(record))
	_combat_observatory_window_create_count += 1
	_apply_combat_observatory_window_style(receipt_id)
	return panel


func _set_compact_battle_layout(record: Dictionary, compact: bool) -> void:
	record["compact_battle_layout"] = compact
	var details := record.get("details_button") as Button
	details.visible = compact and bool(record.get("expanded", true))
	details.set_pressed_no_signal(false)
	var title_row := details.get_parent() as HBoxContainer
	var rows := title_row.get_parent() as VBoxContainer
	var margin := rows.get_parent() as MarginContainer
	rows.add_theme_constant_override("separation", 0 if compact else 5)
	margin.add_theme_constant_override("margin_top", 0 if compact else 6)
	margin.add_theme_constant_override("margin_bottom", 0 if compact else 6)
	_show_compact_battle_details(record, false)


func _on_compact_battle_details(show_details: bool, receipt_id: String) -> void:
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if not record.get("compact_battle_layout", false):
		return
	select_combat_observatory_window(receipt_id)
	_show_compact_battle_details(record, show_details)


func _show_compact_battle_details(record: Dictionary, show_details: bool) -> void:
	var body := record.get("body") as VBoxContainer
	var compact := bool(record.get("compact_battle_layout", false))
	(body.get_node("PublicSummary") as Label).visible = not compact or show_details
	(body.get_node("PublicTarget") as Label).visible = not compact or show_details
	(record.get("attack_stage") as Control).visible = not show_details
	(record.get("progress") as Control).visible = not compact
	(record.get("window_controls") as Control).visible = not compact or show_details or not bool(record.get("expanded", true))
	(record.get("details_button") as Button).text = "返回" if show_details else "战斗详情"


func _evict_oldest_unpinned_combat_observatory_window() -> void:
	if _combat_observatory_windows.size() < COMBAT_OBSERVATORY_WINDOW_LIMIT:
		return
	var candidate_id := ""
	for receipt_id in _combat_observatory_order:
		var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
		if not bool(record.get("pinned", false)) and not (bool(record.get("animation_pending", false)) and _is_attack_observatory_event(str(record.get("event_kind", "")))):
			candidate_id = receipt_id
			break
	if candidate_id.is_empty():
		# All visible windows are explicitly pinned. Keep them and allow a bounded
		# visual overflow instead of dropping an authorized public receipt.
		_combat_observatory_overflow_count += 1
		return
	_remove_combat_observatory_window(candidate_id, true)
	_combat_observatory_window_evict_count += 1


func _remove_combat_observatory_window(
	receipt_id: String,
	emit_completion: bool
) -> void:
	if not _combat_observatory_windows.has(receipt_id):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if _combat_observatory_tweens.has(receipt_id):
		var tween := _combat_observatory_tweens.get(receipt_id) as Tween
		if tween != null and tween.is_valid():
			tween.kill()
		_combat_observatory_tweens.erase(receipt_id)
	if emit_completion and bool(record.get("animation_pending", false)):
		_complete_combat_observatory_animation(receipt_id, "window_evicted")
		record = _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var panel := record.get("panel", null) as Control
	if panel != null and is_instance_valid(panel):
		panel.queue_free()
	var popup := record.get("popup_window", null) as Window
	if is_instance_valid(popup):
		popup.queue_free()
	_combat_observatory_windows.erase(receipt_id)
	_combat_observatory_order.erase(receipt_id)
	if _active_combat_observatory_receipt_id == receipt_id:
		_active_combat_observatory_receipt_id = (
			_combat_observatory_order.back()
			if not _combat_observatory_order.is_empty()
			else ""
		)
	_refresh_combat_observatory_header()


func _start_combat_observatory_animation(receipt_id: String) -> void:
	if not _combat_observatory_windows.has(receipt_id):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if (
		not bool(record.get("animation_pending", false))
		or _combat_observatory_tweens.has(receipt_id)
	):
		return
	var panel := record.get("panel", null) as PanelContainer
	if panel == null or not is_instance_valid(panel):
		return
	# Relocate before any attempt/evidence/start count or Tween is created.
	# Reparent the same stage, then allow its Window layout to settle once.
	if _auto_pop_out_clipped_attack(receipt_id):
		call_deferred("_start_combat_observatory_animation", receipt_id)
		return
	var panel_rect := _combat_observatory_control_rect(panel)
	if not panel_rect.has_area():
		var attempts := int(record.get("start_attempt_count", 0)) + 1
		record["start_attempt_count"] = attempts
		_combat_observatory_windows[receipt_id] = record
		if attempts < 4:
			call_deferred("_start_combat_observatory_animation", receipt_id)
			return
	var animation_cue := record.get("animation_cue", {}) as Dictionary
	var source_info := _combat_observatory_anchor_info(
		animation_cue,
		"source_anchor",
		_presentation_strip,
		"presentation_strip"
	)
	var target_info := _combat_observatory_anchor_info(
		animation_cue,
		"target_anchor",
		panel,
		"observatory_window"
	)
	var source_rect := source_info.get("rect", Rect2()) as Rect2
	var target_rect := target_info.get("rect", Rect2()) as Rect2
	if not source_rect.has_area():
		source_rect = panel_rect
	if not target_rect.has_area():
		target_rect = panel_rect
	# The receipt stage animates public actors; the container stays stable.
	panel.scale = Vector2.ONE
	panel.modulate = Color.WHITE
	var start_rect := panel_rect
	var duration_ms := clampi(
		int(animation_cue.get(
			"duration_ms",
			COMBAT_OBSERVATORY_DEFAULT_DURATION_MS
		)),
		COMBAT_OBSERVATORY_MINIMUM_DURATION_MS,
		COMBAT_OBSERVATORY_MAXIMUM_DURATION_MS
	)
	var evidence := {
		"schema": "V076CombatObservatoryRectEvidenceV1",
		"presentation_only": true,
		"public_only": true,
		"receipt_id": receipt_id,
		"cue_id": str(animation_cue.get(
			"cue_id",
			record.get("event_kind", "")
		)),
		"event_kind": str(record.get("event_kind", "")),
		"start_rect": start_rect,
		"mid_rect": Rect2(),
		"end_rect": Rect2(),
		"source_anchor_rect": source_rect,
		"target_anchor_rect": target_rect,
		"source_anchor_origin": str(source_info.get("origin", "missing")),
		"target_anchor_origin": str(target_info.get("origin", "missing")),
		"window_rect": start_rect,
		"duration_ms": duration_ms,
		"visual_motion_mode": "actors_attack_impact_result",
		"auto_popout_for_visibility": bool(record.get("auto_popout_for_visibility", false)),
		"start_visible_rect": _combat_observatory_visible_control_rect(panel),
		"start_stage_visible_rect": _combat_observatory_visible_control_rect(record.get("attack_stage", null) as Control),
		"motion_mode": (
			"REDUCED_MOTION"
			if _presentation_reduced_motion
			else "FULL_MOTION"
		),
		"effective_screen_shake_profile": (
			"none"
			if _presentation_reduced_motion
				or not _presentation_screen_shake_enabled
			else str(animation_cue.get(
				"effective_screen_shake_profile",
				"none"
			))
		),
		"completion_reason": "pending",
		"gameplay_mutation_count": 0,
		"rng_draw_delta": 0,
		"authority_sequence_delta": 0,
		"deck_order_mutation_count": 0,
		"card_zone_mutation_count": 0,
		"facility_state_mutation_count": 0,
	}
	record["evidence"] = evidence
	record["animation_pending"] = true
	_combat_observatory_windows[receipt_id] = record
	_combat_observatory_animation_start_count += 1
	var progress := record.get("progress", null) as ProgressBar
	if progress != null:
		progress.value = 0.0
	var stage := record.get("attack_stage", null) as Control
	var tween: Tween
	if stage != null and is_instance_valid(stage):
		var stage_payload := (record.get("stage_payload", {}) as Dictionary).duplicate()
		stage_payload["presentation_receipt_id"] = receipt_id
		tween = stage.play(
			str(record.get("event_kind", "")),
			stage_payload,
			duration_ms,
			_presentation_reduced_motion
		)
	else:
		tween = create_tween()
		tween.tween_interval(float(duration_ms) / 1000.0)
	tween.tween_callback(
		Callable(self, "_capture_combat_observatory_mid_rect").bind(receipt_id)
	)
	tween.tween_callback(
		Callable(self, "_complete_combat_observatory_animation").bind(
			receipt_id, "tween_completed"
		)
	)
	_combat_observatory_tweens[receipt_id] = tween
	(record.skip_button as Button).disabled = not is_instance_valid(stage) or not _opens_short_combat_window(record)
	_refresh_combat_observatory_header()


func _skip_battle_animation(receipt_id: String) -> void:
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	if not _combat_observatory_tweens.has(receipt_id) or not _opens_short_combat_window(record):
		return
	var stage := record.get("attack_stage") as V076CombatAttackStage
	if is_instance_valid(stage) and stage.finish_now("skip_to_end"):
		select_combat_observatory_window(receipt_id)
		_complete_combat_observatory_animation(receipt_id, "skip_to_end")


func _capture_combat_observatory_mid_rect(receipt_id: String) -> void:
	if not _combat_observatory_windows.has(receipt_id):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var panel := record.get("panel", null) as Control
	var evidence := record.get("evidence", {}) as Dictionary
	if panel != null and is_instance_valid(panel):
		evidence["mid_rect"] = _combat_observatory_control_rect(panel)
	record["evidence"] = evidence
	_combat_observatory_windows[receipt_id] = record


func _complete_combat_observatory_animation(
	receipt_id: String,
	completion_reason: String
) -> void:
	if _combat_observatory_finished_ids.has(receipt_id):
		_combat_observatory_finish_duplicate_count += 1
		return
	if not _combat_observatory_windows.has(receipt_id):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var panel := record.get("panel", null) as PanelContainer
	(record.skip_button as Button).disabled = true
	var evidence := (record.get("evidence", {}) as Dictionary).duplicate(true)
	if panel != null and is_instance_valid(panel):
		# A completion callback may also be reached by bounded eviction.  Restore
		# the stable rail scale before recording the terminal screen-space Rect.
		panel.scale = Vector2.ONE
		panel.modulate = Color.WHITE
		var current_rect := _combat_observatory_control_rect(panel)
		if not (evidence.get("mid_rect", Rect2()) as Rect2).has_area():
			evidence["mid_rect"] = current_rect
		evidence["end_rect"] = current_rect
		evidence["window_rect"] = current_rect
	var progress := record.get("progress", null) as ProgressBar
	if progress != null and is_instance_valid(progress):
		progress.value = 100.0
	var stage := record.get("attack_stage", null) as Control
	if stage != null and is_instance_valid(stage):
		evidence["attack_stage"] = stage.presentation_snapshot()
	evidence["completion_reason"] = completion_reason
	evidence["completed_msec"] = Time.get_ticks_msec()
	var start_rect := evidence.get("start_rect", Rect2()) as Rect2
	var mid_rect := evidence.get("mid_rect", Rect2()) as Rect2
	var end_rect := evidence.get("end_rect", Rect2()) as Rect2
	var source_rect := evidence.get("source_anchor_rect", Rect2()) as Rect2
	var target_rect := evidence.get("target_anchor_rect", Rect2()) as Rect2
	var rects_complete := (
		start_rect.has_area()
		and mid_rect.has_area()
		and end_rect.has_area()
	)
	evidence["rects_complete"] = rects_complete
	evidence["source_anchor_present"] = source_rect.has_area()
	evidence["target_anchor_present"] = target_rect.has_area()
	if rects_complete:
		_combat_observatory_rect_evidence_count += 1
	if source_rect.has_area():
		_combat_observatory_source_anchor_count += 1
	if target_rect.has_area():
		_combat_observatory_target_anchor_count += 1
	if not source_rect.has_area() or not target_rect.has_area():
		_combat_observatory_missing_anchor_count += 1
	record["evidence"] = evidence
	record["animation_pending"] = false
	_combat_observatory_windows[receipt_id] = record
	_combat_observatory_tweens.erase(receipt_id)
	_combat_observatory_finished_ids[receipt_id] = str(record.get(
		"fingerprint",
		""
	))
	_combat_observatory_animation_finish_count += 1
	_combat_observatory_evidence.append(evidence.duplicate(true))
	while _combat_observatory_evidence.size() > COMBAT_OBSERVATORY_EVIDENCE_LIMIT:
		_combat_observatory_evidence.pop_front()
	_refresh_combat_observatory_header()
	combat_observatory_animation_finished.emit(
		receipt_id,
		evidence.duplicate(true)
	)
	if completion_reason == "tween_completed":
		if str(record.get("event_kind", "")) in ["military_region_assault", "military_monster_assault"]:
			call_deferred("_collapse_completed_automatic_military_window", receipt_id)
		elif bool(record.get("automatic_visibility_docked", false)):
			call_deferred("_collapse_completed_automatic_attack_window", receipt_id)


func _clear_combat_observatory_windows(
	emit_completion: bool,
	completion_reason: String
) -> void:
	for receipt_id in _combat_observatory_order.duplicate():
		_remove_combat_observatory_window(
			receipt_id,
			emit_completion
		)
	for tween_variant in _combat_observatory_tweens.values():
		var tween := tween_variant as Tween
		if tween != null and tween.is_valid():
			tween.kill()
	_combat_observatory_tweens.clear()
	_combat_observatory_windows.clear()
	_combat_observatory_order.clear()
	_active_combat_observatory_receipt_id = ""
	_last_closed_combat_observatory_receipt_id = ""
	if is_instance_valid(_observatory_window_rail):
		for child in _observatory_window_rail.get_children().duplicate():
			if child != _observatory_empty_label:
				child.queue_free()
	if is_instance_valid(_observatory_empty_label):
		_observatory_empty_label.visible = true
	if is_instance_valid(_combat_observatory):
		_combat_observatory.visible = false
	# The reason is accepted to keep reset/eviction evidence call sites explicit.
	# Reset intentionally emits no finish receipt because the Screen clears its
	# Director queue at the same new-match boundary.
	if completion_reason.is_empty():
		return


func _combat_observatory_anchor_info(
	animation_cue: Dictionary,
	field_name: String,
	fallback_control: Control,
	fallback_origin: String
) -> Dictionary:
	var projection := animation_cue.get("projection", {}) as Dictionary
	var value: Variant = projection.get(
		field_name,
		animation_cue.get(field_name, null)
	)
	var rect := _combat_observatory_anchor_rect(value)
	if rect.has_area():
		return {
			"rect": rect,
			"origin": "director_projection.%s" % field_name,
		}
	if fallback_control != null and is_instance_valid(fallback_control):
		rect = fallback_control.get_global_rect()
		if rect.has_area():
			return {"rect": rect, "origin": fallback_origin}
	return {"rect": Rect2(), "origin": "missing"}


func _combat_observatory_anchor_rect(value: Variant) -> Rect2:
	if value is Rect2:
		return value as Rect2
	if value is Vector2:
		return Rect2((value as Vector2) - Vector2(4.0, 4.0), Vector2(8.0, 8.0))
	if value is Dictionary:
		var source := value as Dictionary
		for rect_field in ["global_rect", "rect", "control_rect"]:
			var rect_value: Variant = source.get(rect_field, null)
			if rect_value is Rect2:
				return rect_value as Rect2
		var position_value: Variant = source.get(
			"global_position",
			source.get("position", null)
		)
		var size_value: Variant = source.get("size", Vector2(8.0, 8.0))
		if position_value is Vector2 and size_value is Vector2:
			return Rect2(position_value as Vector2, size_value as Vector2)
	return Rect2()


func _observatory_event_priority(event_kind: String) -> int:
	if event_kind == "monster_trample_resolved":
		return 3
	if event_kind in ["monster_basic_attack", "monster_private_skill_resolved"]:
		return 2
	if event_kind in ["military_region_assault", "military_monster_assault"]:
		return 1
	return 0


func _is_host_game_screen_visible() -> bool:
	if not is_inside_tree() or _combat_observatory_application_modal_visible:
		return false
	var vp := get_viewport()
	if vp == null or vp.get_visible_rect().size.x < 640.0:
		return false
	var node: Node = get_parent()
	var top_control: Control = null
	while is_instance_valid(node) and not (node is Window):
		if node is Control:
			top_control = node as Control
			if str(node.name) == "V075GameScreen" or str(node.name) == "V075SampleGameScreen":
				return top_control.is_visible_in_tree()
		node = node.get_parent()
	return is_instance_valid(top_control) and top_control.is_visible_in_tree()


func _yield_lower_priority_auto_popup_for(receipt_id: String) -> bool:
	var incoming := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var incoming_priority := _observatory_event_priority(str(incoming.get("event_kind", "")))
	if incoming_priority <= 1:
		return false
	var victim_id := ""
	var victim_priority := incoming_priority
	for cand_id in _combat_observatory_order:
		if cand_id == receipt_id:
			continue
		var cand := _combat_observatory_windows.get(cand_id, {}) as Dictionary
		if (
			not bool(cand.get("popped_out", false))
			or not bool(cand.get("auto_popout_for_visibility", false))
			or bool(cand.get("pinned", false))
			or bool(cand.get("user_presentation_choice", false))
			or bool(cand.get("manual_expansion_requested", false))
		):
			continue
		var cand_priority := _observatory_event_priority(str(cand.get("event_kind", "")))
		if cand_priority < victim_priority:
			victim_priority = cand_priority
			victim_id = cand_id
	if victim_id.is_empty():
		return false
	if not _dock_combat_observatory_window(victim_id, false):
		return false
	var victim := _combat_observatory_windows.get(victim_id, {}) as Dictionary
	victim["automatic_visibility_docked"] = true
	_combat_observatory_windows[victim_id] = victim
	return true


# A second live attack can use the other side of the board without taking
# selection or focus from the current battle. When the Combat & Skills drawer is
# closed in PlanetFirstLayout, active short combat windows (with trample highest
# priority) still auto-pop out cleanly so players see the full 4-beat action.
func _auto_pop_out_clipped_attack(receipt_id: String) -> bool:
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var event_kind := str(record.get("event_kind", ""))
	if receipt_id != _active_combat_observatory_receipt_id:
		var selected := _combat_observatory_windows.get(_active_combat_observatory_receipt_id, {}) as Dictionary
		if not selected.get("animation_pending", false) or not _opens_short_combat_window(selected):
			return false
		if record.get("user_presentation_choice", false) or _hand_gesture_owns_main_input():
			return false
	if (
		not _opens_short_combat_window(record)
		or _combat_observatory_application_modal_visible
		or bool(record.get("popped_out", false))
		or bool(record.get("hidden", false))
		or not bool(record.get("expanded", true))
		or bool(record.get("automatic_visibility_docked", false))
	):
		return false
	var panel := record.get("panel", null) as Control
	var stage := record.get("attack_stage", null) as Control
	if not is_instance_valid(panel) or not is_instance_valid(stage):
		return false
	var drawer_hidden := _is_host_game_screen_visible() and not panel.is_visible_in_tree()
	var panel_visible := Rect2()
	if not drawer_hidden:
		var panel_rect := _combat_observatory_control_rect(panel)
		var stage_rect := _combat_observatory_control_rect(stage)
		if not panel_rect.has_area() or not stage_rect.has_area():
			return false
		panel_visible = _combat_observatory_visible_control_rect(panel)
		var stage_visible := _combat_observatory_visible_control_rect(stage)
		if panel_visible.grow(0.5).encloses(panel_rect) and stage_visible.grow(0.5).encloses(stage_rect):
			return false
	# If a signature monster_trample_resolved arrives while a lower-priority artillery
	# auto-popup holds the primary flank, yield that lower-priority popup cleanly first.
	if event_kind == "monster_trample_resolved":
		_yield_lower_priority_auto_popup_for(receipt_id)
	var popped := pop_out_combat_observatory_window(receipt_id, true)
	if not popped and _observatory_event_priority(event_kind) >= 2:
		if _yield_lower_priority_auto_popup_for(receipt_id):
			popped = pop_out_combat_observatory_window(receipt_id, true)
	if not popped:
		return false
	record = _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	record["auto_popout_for_visibility"] = true
	record["docked_visible_rect_before_popout"] = panel_visible
	_combat_observatory_windows[receipt_id] = record
	return true


func _combat_observatory_visible_control_rect(control: Control) -> Rect2:
	if not is_instance_valid(control) or not control.is_visible_in_tree():
		return Rect2()
	var visible := _combat_observatory_control_rect(control).intersection(get_viewport_rect())
	var ancestor := control.get_parent()
	while ancestor != null:
		if ancestor is Window:
			var window := ancestor as Window
			if window != get_viewport() and window.is_embedded():
				visible = visible.intersection(Rect2(Vector2(window.position), Vector2(window.size)))
			# Embedded pop-out pixels do not inherit the old sidebar's clipping.
			break
		if ancestor is Control and (ancestor as Control).clip_contents:
			visible = visible.intersection(_combat_observatory_control_rect(ancestor as Control))
		ancestor = ancestor.get_parent()
	return visible


func _combat_observatory_control_rect(control: Control) -> Rect2:
	if control == null or not is_instance_valid(control):
		return Rect2()
	# get_global_rect() is intentionally not used here: it can omit scale or
	# rotation on a Control.  The evidence contract needs the actual transformed
	# screen-space bounds for the animated panel at every phase.
	var transform := control.get_global_transform_with_canvas()
	# Embedded child-window coordinates need their viewport offset in root captures.
	var viewport_offset := Vector2.ZERO
	var owning_window := control.get_viewport() as Window
	if is_instance_valid(owning_window) and owning_window != get_viewport() and owning_window.is_embedded():
		viewport_offset = Vector2(owning_window.position)
	var corners: Array[Vector2] = [
		transform * Vector2.ZERO,
		transform * Vector2(control.size.x, 0.0),
		transform * control.size,
		transform * Vector2(0.0, control.size.y),
	]
	var minimum := corners[0]
	var maximum := corners[0]
	for corner in corners:
		minimum = Vector2(
			minf(minimum.x, corner.x),
			minf(minimum.y, corner.y)
		)
		maximum = Vector2(
			maxf(maximum.x, corner.x),
			maxf(maximum.y, corner.y)
		)
	return Rect2(minimum + viewport_offset, maximum - minimum)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		for record: Dictionary in _combat_observatory_windows.values():
			var panel := record.get("panel") as Control
			if is_instance_valid(panel):
				for control in [panel] + panel.find_children("*", "Button", true, false):
					if control.has_meta(&"observatory_tooltip_source"):
						control.tooltip_text = tr(str(control.get_meta(&"observatory_tooltip_source")))
				var details_box := panel.find_child("PublicDetails", true, false) as Control
				if is_instance_valid(details_box):
					var sum_lbl := details_box.get_node_or_null("PublicSummary") as Label
					if is_instance_valid(sum_lbl):
						sum_lbl.text = _cue_summary(str(record.get("event_kind", "")), record.get("public_payload", {}) as Dictionary)
					var tgt_lbl := details_box.get_node_or_null("PublicTarget") as Label
					if is_instance_valid(tgt_lbl):
						tgt_lbl.text = _combat_observatory_public_target(
							record.get("public_payload", {}) as Dictionary,
							record.get("animation_projection", {}) as Dictionary
						)
			var stage := record.get("attack_stage") as V076CombatAttackStage
			if is_instance_valid(stage) and stage.has_method("refresh_language"):
				stage.refresh_language()
			var popup := record.get("popup_window") as Window
			if is_instance_valid(popup):
				popup.title = _observatory_popup_caption(record, bool(record.get("automatic_summary_collapsed", false)))
			_refresh_observatory_select_copy(record)
		_refresh_combat_observatory_header()


func _refresh_observatory_select_copy(record: Dictionary) -> void:
	var button := record.get("select_button") as Button
	if not is_instance_valid(button):
		return
	var full_name := _combat_observatory_event_title(str(record.get("event_kind", "")))
	var hint := tr("切换到此公开战斗观测窗")
	var caption := full_name
	var accessible := ""
	if bool(record.get("popped_out", false)) and not bool(record.get("expanded", true)):
		var insets := 0.0
		for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			insets = maxf(insets, button.get_theme_stylebox(style).get_minimum_size().x)
		var font := button.get_theme_font(&"font")
		var full_width := font.get_string_size(tr(full_name), HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size(&"font_size")).x
		if ceilf(full_width) > floorf(button.size.x - insets):
			caption = "选择"
		var title := _observatory_popup_caption(record, bool(record.get("automatic_summary_collapsed", false)))
		hint += "\n" + title
		accessible = "%s · %s" % [tr("选择"), title]
	if button.text != caption:
		button.text = caption
	if button.tooltip_text != hint:
		button.tooltip_text = hint
	if button.accessibility_name != accessible:
		button.accessibility_name = accessible


func _set_observatory_tooltip(control: Control, source: String) -> void:
	control.set_meta(&"observatory_tooltip_source", source)
	control.tooltip_text = tr(source)


func _observatory_popup_caption(record: Dictionary, settled: bool) -> String:
	var title := tr(_combat_observatory_event_title(str(record.get("event_kind", ""))))
	if not settled:
		return title
	var stage := record.get("attack_stage") as V076CombatAttackStage
	var outcome := stage.localized_settled_outcome() if is_instance_valid(stage) else ""
	return "%s - %s" % [title, outcome if not outcome.is_empty() else tr("已结算")]


func _combat_observatory_event_title(event_kind: String) -> String:
	return {
		"monster_deployed": "怪兽部署",
		"monster_refreshed": "怪兽恢复",
		"monster_upgraded": "怪兽升级",
		"monster_replaced": "怪兽替换",
		"monster_moved": "怪兽移动",
		"monster_trample_resolved": "怪兽践踏",
		"monster_basic_attack": "怪兽攻击",
		"monster_private_skill_resolved": "怪兽技能",
		"monster_damaged": "怪兽受击",
		"monster_downed": "怪兽倒地",
		"monster_destroyed": "怪兽摧毁",
		"monster_withdrawn": "怪兽撤回",
		"military_region_assault": "军队攻区",
		"military_monster_assault": "军队攻怪",
		"military_withdrawn": "军队撤离",
		"facility_combat_damaged": "设施受损",
		"armor_absorbed": "护甲吸收",
	}.get(event_kind, "公开战斗") as String


func _combat_observatory_public_target(
	payload: Dictionary,
	animation_projection: Dictionary = {}
) -> String:
	var display_label := _combat_observatory_region_name(
		animation_projection.get("target_region_label", "")
	)
	if not display_label.is_empty():
		return tr("公开目标 · %s", &"battle_window") % display_label
	for field_name in [
		"target_region_id",
		"destination_region_id",
		"region_id",
	]:
		var fallback := _combat_observatory_region_fallback(
			str(payload.get(field_name, ""))
		)
		if not fallback.is_empty():
			return tr("公开目标 · %s", &"battle_window") % fallback
	return tr("公开目标", &"battle_window")


func _combat_observatory_region_fallback(region_id: String) -> String:
	var clean_id := region_id.strip_edges()
	if not clean_id.begins_with("region."):
		return ""
	var suffix := clean_id.trim_prefix("region.")
	if suffix.is_empty() or not suffix.is_valid_int() or int(suffix) < 0:
		return ""
	return tr("区域 %s", &"battle_window") % suffix


func _combat_observatory_region_name(value: Variant) -> String:
	var clean := ""
	for character in str(value).strip_edges():
		var code := character.unicode_at(0)
		if code >= 32 and code != 127:
			clean += character
	var label := clean.left(120)
	for prefix: String in ["Region ", "区域 "]:
		if label.begins_with(prefix):
			var suffix := label.trim_prefix(prefix)
			if suffix.is_valid_int():
				var number := suffix.to_int()
				if number > 0 and suffix in [str(number), "%02d" % number]:
					return tr("区域 %s", &"battle_window") % suffix
	return label


func _apply_combat_observatory_window_style(receipt_id: String) -> void:
	if not _combat_observatory_windows.has(receipt_id):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var panel := record.get("panel", null) as PanelContainer
	if panel == null or not is_instance_valid(panel):
		return
	var active := receipt_id == _active_combat_observatory_receipt_id
	var pinned := bool(record.get("pinned", false))
	var accent := _cue_color(str(record.get("event_kind", "")))
	var style := StyleBoxFlat.new()
	style.bg_color = (
		Color(0.07, 0.13, 0.17, 0.99)
		if active
		else Color(0.035, 0.065, 0.09, 0.98)
	)
	style.border_color = Color("#f0c76b") if pinned else accent
	style.set_border_width_all(2 if active or pinned else 1)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)


func _automatic_observatory_selection_blocked() -> bool:
	if not _combat_observatory_windows.has(_active_combat_observatory_receipt_id):
		return false
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _hand_gesture_owns_main_input():
		return true
	return ObservatoryFocusPolicy.focused_popup_owns_selection(
		_combat_observatory_windows.get(_active_combat_observatory_receipt_id, {}) as Dictionary
	)

func _hand_gesture_owns_main_input() -> bool:
	# Read the existing GameScreen gesture bridge; do not bind or replay input.
	var ancestor := get_parent()
	while is_instance_valid(ancestor):
		if ancestor.has_method("_hand_payload_at_position") and ancestor.has_method("_reset_manual_drag"):
			var payload: Variant = ancestor.get("_manual_drag_payload")
			return payload is Dictionary and not (payload as Dictionary).is_empty() and (
				bool(ancestor.get("_manual_drag_active"))
				or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			)
		ancestor = ancestor.get_parent()
	return false


func register_application_modal(modal: Control) -> bool:
	# Reuse the application-modal visibility mask; no receipt or window intent changes.
	if not is_instance_valid(modal):
		return false
	if _combat_observatory_application_modals.has(modal):
		return true
	_combat_observatory_application_modals.append(modal)
	modal.visibility_changed.connect(_sync_combat_observatory_application_modal_visibility)
	modal.tree_exiting.connect(_unregister_application_modal.bind(modal), CONNECT_ONE_SHOT)
	_sync_combat_observatory_application_modal_visibility()
	return true


func _unregister_application_modal(modal: Control) -> void:
	# A new game/Coordinator teardown must leave no freed modal in the mask.
	_combat_observatory_application_modals.erase(modal)
	if is_instance_valid(modal) and modal.visibility_changed.is_connected(_sync_combat_observatory_application_modal_visibility):
		modal.visibility_changed.disconnect(_sync_combat_observatory_application_modal_visibility)
	if is_inside_tree() and not is_queued_for_deletion():
		_sync_combat_observatory_application_modal_visibility()


func _bind_combat_observatory_application_modals() -> void:
	# Bind existing application UI, without calling any menu/gameplay callback.
	# Standalone observatory component scenes have no such modals.
	var ancestor := get_parent()
	while is_instance_valid(ancestor):
		var menu := ancestor.get_node_or_null(
			"OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
		) as Control
		if is_instance_valid(menu):
			_target_picker = ancestor.get_node_or_null(
				"PlaytestUtilityLayer/PlaytestSafeArea/V074TargetRailFloat/V074VirtualizedTargetRail"
			) as Control
			if is_instance_valid(_target_picker):
				_target_picker.visibility_changed.connect(_sync_combat_picker_visibility, CONNECT_DEFERRED)
				_target_picker.item_rect_changed.connect(_sync_combat_picker_visibility, CONNECT_DEFERRED)
			for modal_path in [
				"OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay",
				"OverlayLayer/StartOverlay",
				"OverlayLayer/RegionPopup",
				"OverlayLayer/SettlementOverlay",
				"V073PlaytestQuestionnaire/QuestionnaireRoot",
				"RootMargin/Shell/TableArea/PlanetBoard/PlanetFullscreenLayer/PlanetFullscreenOverlay",
			]:
				register_application_modal(
					ancestor.get_node_or_null(modal_path) as Control
				)
			return
		ancestor = ancestor.get_parent()


func _sync_combat_observatory_application_modal_visibility() -> void:
	var modal_visible := false
	for modal in _combat_observatory_application_modals:
		if is_instance_valid(modal) and modal.is_inside_tree() and modal.is_visible_in_tree():
			modal_visible = true
			break
	if modal_visible == _combat_observatory_application_modal_visible:
		return
	_combat_observatory_application_modal_visible = modal_visible
	_sync_combat_picker_visibility()


func _sync_combat_picker_visibility() -> void:
	for record: Dictionary in _combat_observatory_windows.values():
		var popup := record.get("popup_window") as Window
		if not is_instance_valid(popup) or not record.get("popped_out", false) or record.get("hidden", false):
			continue
		if _combat_popup_is_masked(popup):
			if popup.visible:
				popup.hide()
		elif not popup.visible:
			_show_observatory_popup_without_focus(popup)
	_sync_combat_flank_occupancy()


func _combat_popup_is_masked(popup: Window) -> bool:
	if _combat_observatory_application_modal_visible:
		return true
	if not is_instance_valid(_target_picker) or not _target_picker.is_visible_in_tree() or _target_picker.call("is_collapsed"):
		return false
	# Embedded windows receive clicks before the table's Control layers.
	return _combat_popup_frame(popup).intersects(_combat_observatory_visible_control_rect(_target_picker))


func _show_observatory_popup(popup: Window) -> void:
	if _combat_popup_is_masked(popup):
		popup.hide()
		return
	popup.show()


func _show_observatory_popup_without_focus(popup: Window) -> void:
	# Window.show can focus an embedded Window. Restore normal flags immediately;
	# a later explicit player choice still uses the original focus path.
	if _combat_observatory_application_modal_visible:
		popup.hide()
		return
	var was_unfocusable := popup.unfocusable
	popup.unfocusable = true
	_show_observatory_popup(popup)
	popup.unfocusable = was_unfocusable


func _focus_observatory_popup(popup: Window) -> void:
	if _combat_popup_is_masked(popup):
		return
	# Late receipt visibility must not cover or steal input from an active result
	# or confirmation Window. Retain every combat view and its running Tween.
	for sibling in get_viewport().get_embedded_subwindows():
		if sibling != popup and sibling.visible and sibling.exclusive:
			sibling.grab_focus()
			return
	popup.grab_focus()


func _ensure_combat_observatory_window_visible(receipt_id: String, automatic_focus: bool = false) -> void:
	if (
		not is_instance_valid(_observatory_scroll)
		or not _combat_observatory_windows.has(receipt_id)
		or receipt_id != _active_combat_observatory_receipt_id
	):
		return
	var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
	var popup := record.get("popup_window", null) as Window
	if bool(record.get("popped_out", false)) and is_instance_valid(popup):
		if not bool(record.get("hidden", false)):
			if automatic_focus:
				_show_observatory_popup_without_focus(popup)
			else:
				_show_observatory_popup(popup)
				_focus_observatory_popup(popup)
		return
	var panel := record.get("panel", null) as Control
	if panel != null and is_instance_valid(panel):
		_observatory_scroll.ensure_control_visible(panel)
		var ancestor := get_parent()
		while ancestor != null:
			if ancestor is ScrollContainer:
				(ancestor as ScrollContainer).ensure_control_visible(panel)
				break
			ancestor = ancestor.get_parent()


func _refresh_combat_observatory_header() -> void:
	if not is_instance_valid(_observatory_status):
		return
	var pinned_count := 0
	var expanded_count := 0
	var pending_count := 0
	for record_variant in _combat_observatory_windows.values():
		var record := record_variant as Dictionary
		_refresh_observatory_select_copy(record)
		pinned_count += int(bool(record.get("pinned", false)))
		expanded_count += int(bool(record.get("expanded", true)))
		pending_count += int(bool(record.get("animation_pending", false)))
	var window_count := _combat_observatory_windows.size()
	if not _combat_observatory_terminal_phase.is_empty():
		_observatory_status.text = tr("终局锁定 · %d 个只读窗口") % window_count
	elif window_count == 0:
		_observatory_status.text = tr("等待公开战斗回执")
	else:
		_observatory_status.text = tr("%d 个窗口 · %d 动画 · %d 固定 · %d 展开") % [
			window_count,
			pending_count,
			pinned_count,
			expanded_count,
		]
	_observatory_previous_button.disabled = window_count < 2
	_observatory_next_button.disabled = window_count < 2
	if is_instance_valid(_observatory_shell_previous_button):
		_observatory_shell_previous_button.disabled = window_count < 2
	if is_instance_valid(_observatory_shell_next_button):
		_observatory_shell_next_button.disabled = window_count < 2
	var active_record := _combat_observatory_windows.get(
		_active_combat_observatory_receipt_id,
		{}
	) as Dictionary
	if is_instance_valid(_observatory_shell_popout_button):
		_observatory_shell_popout_button.disabled = active_record.is_empty()
		_observatory_shell_popout_button.text = "↙" if bool(active_record.get("popped_out", false)) else "↗"
		_observatory_shell_popout_button.tooltip_text = (
			"收回当前战斗观测窗"
			if bool(active_record.get("popped_out", false))
			else "弹出当前战斗观测窗"
		)
	if is_instance_valid(_observatory_shell_close_button):
		_observatory_shell_close_button.disabled = active_record.is_empty()
	if is_instance_valid(_observatory_shell_reopen_button):
		_observatory_shell_reopen_button.disabled = _combat_observatory_hidden_window_count() == 0
	_observatory_empty_label.visible = window_count == 0
	_combat_observatory.visible = window_count > 0
	_refresh_combat_observatory_reopen_control()


func _combat_observatory_debug_windows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for receipt_id in _combat_observatory_order:
		var record := _combat_observatory_windows.get(receipt_id, {}) as Dictionary
		var panel := record.get("panel", null) as Control
		var evidence := record.get("evidence", {}) as Dictionary
		rows.append({
			"receipt_id": receipt_id,
			"event_kind": str(record.get("event_kind", "")),
			"expanded": bool(record.get("expanded", true)),
			"pinned": bool(record.get("pinned", false)),
			"hidden": bool(record.get("hidden", false)),
			"popped_out": bool(record.get("popped_out", false)),
			"active": receipt_id == _active_combat_observatory_receipt_id,
			"animation_pending": bool(record.get("animation_pending", false)),
			"window_rect": (
				_combat_observatory_control_rect(panel)
				if panel != null and is_instance_valid(panel)
				else Rect2()
			),
			"start_rect": evidence.get("start_rect", Rect2()),
			"mid_rect": evidence.get("mid_rect", Rect2()),
			"end_rect": evidence.get("end_rect", Rect2()),
			"source_anchor_rect": evidence.get("source_anchor_rect", Rect2()),
			"target_anchor_rect": evidence.get("target_anchor_rect", Rect2()),
			"rects_complete": bool(evidence.get("rects_complete", false)),
		})
	return rows


func debug_snapshot() -> Dictionary:
	var skill_debug := (
		_skill_dock.debug_snapshot()
		if is_instance_valid(_skill_dock)
		else {}
	)
	var military_debug := (
		_military_panel.debug_snapshot()
		if is_instance_valid(_military_panel)
		else {}
	)
	var pending_animation_count := 0
	var expanded_window_count := 0
	var collapsed_window_count := 0
	var pinned_window_count := 0
	for record_variant in _combat_observatory_windows.values():
		var record := record_variant as Dictionary
		pending_animation_count += int(bool(record.get(
			"animation_pending",
			false
		)))
		pinned_window_count += int(bool(record.get("pinned", false)))
		if bool(record.get("expanded", true)):
			expanded_window_count += 1
		else:
			collapsed_window_count += 1
	var combat_window_count := _combat_observatory_windows.size()
	return {
		"schema": "V075CombatPlayerSurfaceDebugV1",
		"layout_mode": _layout_mode,
		"private_grid_columns": (
			_private_grid.columns
			if is_instance_valid(_private_grid)
			else 0
		),
		"viewer_is_owner": _viewer_is_owner,
		"viewer_can_submit_military": _viewer_can_submit_military,
		"private_skill_submission_pending": (
			_private_skill_pending
		),
		"selected_source_instance_id": str(
			_selected_public_monster.get("source_instance_id", "")
		),
		"public_monster_visible": _public_panel.visible,
		"public_preferred_color_visible":
			not _preferred_label.text.is_empty(),
		"public_projected_path_visible":
			not _path_label.text.is_empty(),
		"public_unlocked_skill_count_visible":
			not _unlocked_label.text.is_empty(),
		"owner_skill_dock": skill_debug,
		"military_panel": military_debug,
		"public_skill_card_disclosure_count":
			_public_skill_disclosure_count(),
		"military_guard_ui_count": int(
			military_debug.get("guard_ui_count", 0)
		),
		"military_task_button_count": int(
			military_debug.get("task_button_count", 0)
		),
		"military_task_kinds": (
			military_debug.get("task_kinds", []) as Array
		).duplicate(),
		"military_option_identity_count": int(
			military_debug.get("option_identity_count", 0)
		),
		"military_bound_action_ui_count": int(
			military_debug.get("bound_action_ui_count", 0)
		),
		"special_support_placeholder_count": 0,
		"presentation_cue_identity_count":
			_presentation_cue_fingerprints.size(),
		"presentation_cue_applied_count":
			_presentation_cue_applied_count,
		"presentation_cue_duplicate_count":
			_presentation_cue_duplicate_count,
		"presentation_cue_collision_count":
			_presentation_cue_collision_count,
		"presentation_cue_rejected_count":
			_presentation_cue_rejected_count,
		"presentation_animation_count": _presentation_animation_count,
		"presentation_asset_key_visible": not _cue_asset_label.text.is_empty(),
		"presentation_event_kind_visible": not str(
			_last_cue.get("event_kind", "")
		).is_empty(),
		"last_presentation_cue_id": str(
			_last_cue.get("presentation_receipt_id", "")
		),
		"presentation_history_count": _presentation_history.size(),
		"presentation_history": _presentation_history.duplicate(),
		"combat_window_count": combat_window_count,
		"combat_application_modal_visible": _combat_observatory_application_modal_visible,
		"combat_application_modal_control_count": _combat_observatory_application_modals.size(),
		"concurrent_combat_view_count": combat_window_count,
		"minimum_concurrent_combat_view_capacity": (
			COMBAT_OBSERVATORY_MINIMUM_CONCURRENT_VIEWS
		),
		"combat_window_capacity": COMBAT_OBSERVATORY_WINDOW_LIMIT,
		"combat_window_create_count": _combat_observatory_window_create_count,
		"combat_window_evict_count": _combat_observatory_window_evict_count,
		"combat_window_overflow_count": _combat_observatory_overflow_count,
		"combat_window_active_count": int(
			not _active_combat_observatory_receipt_id.is_empty()
		),
		"combat_window_pending_count": pending_animation_count,
		"combat_window_finished_count": (
			_combat_observatory_animation_finish_count
		),
		"combat_window_expanded_count": expanded_window_count,
		"combat_window_collapsed_count": collapsed_window_count,
		"combat_window_pinned_count": pinned_window_count,
		"combat_window_expand_action_count": _combat_observatory_expand_count,
		"combat_window_collapse_action_count": _combat_observatory_collapse_count,
		"combat_window_pin_action_count": _combat_observatory_pin_count,
		"combat_window_unpin_action_count": _combat_observatory_unpin_count,
		"combat_window_switch_count": _combat_observatory_switch_count,
		"combat_window_close_action_count": _combat_observatory_close_count,
		"combat_window_reopen_action_count": _combat_observatory_reopen_count,
		"combat_window_hidden_count": _combat_observatory_hidden_window_count(),
		"combat_window_popout_action_count": _combat_observatory_popout_count,
		"combat_window_auto_popout_count": _combat_observatory_auto_popout_count,
		"combat_window_dock_action_count": _combat_observatory_dock_count,
		"combat_window_popped_out_count": _combat_observatory_popout_window_count(),
		"active_combat_window_receipt_id": (
			_active_combat_observatory_receipt_id
		),
		"combat_window_duplicate_count": _combat_observatory_duplicate_count,
		"combat_window_collision_count": _combat_observatory_collision_count,
		"combat_window_privacy_rejection_count": (
			_combat_observatory_privacy_rejection_count
		),
		"combat_window_terminal_rejection_count": (
			_combat_observatory_terminal_rejection_count
		),
		"combat_window_identity_rejection_count": (
			_combat_observatory_identity_rejection_count
		),
		"combat_window_finish_duplicate_count": (
			_combat_observatory_finish_duplicate_count
		),
		"combat_window_animation_started_count": (
			_combat_observatory_animation_start_count
		),
		"combat_window_animation_finished_count": (
			_combat_observatory_animation_finish_count
		),
		"rect_evidence_count": _combat_observatory_rect_evidence_count,
		"source_anchor_evidence_count": _combat_observatory_source_anchor_count,
		"target_anchor_evidence_count": _combat_observatory_target_anchor_count,
		"missing_anchor_evidence_count": _combat_observatory_missing_anchor_count,
		"combat_window_privacy_violation_count": 0,
		"combat_window_exact_once_green": (
			_combat_observatory_collision_count == 0
			and _combat_observatory_animation_finish_count
				== _combat_observatory_finished_ids.size()
		),
		"combat_window_terminal_phase": _combat_observatory_terminal_phase,
		"combat_window_post_terminal_active_count": 0,
		"combat_window_instant_mode_rejection_count": (
			_combat_observatory_instant_mode_rejection_count
		),
		"combat_window_production_instant_mode_reachable": false,
		"presentation_motion_policy": (
			presentation_motion_policy_snapshot()
		),
		"combat_windows": _combat_observatory_debug_windows(),
		"combat_window_rect_evidence": (
			_combat_observatory_evidence.duplicate(true)
		),
		"presentation_gameplay_mutation_count": 0,
		"presentation_rng_draw_delta": 0,
		"presentation_authority_sequence_delta": 0,
		"presentation_deck_order_mutation_count": 0,
		"presentation_card_zone_mutation_count": 0,
		"presentation_facility_state_mutation_count": 0,
	}


func debug_geometry_audit() -> Dictionary:
	var audit := ResponsiveAcceptanceAudit.audit_control_tree(self)
	audit["schema"] = "V075CombatSurfaceGeometryAuditV2"
	audit["private_grid_columns"] = _private_grid.columns
	audit["layout_mode"] = _layout_mode
	audit["rows_combined_minimum_height"] = (
		_rows.get_combined_minimum_size().y
	)
	audit["preferred_content_height"] = preferred_content_height()
	audit["surface_custom_minimum_height"] = custom_minimum_size.y
	return audit


func _select_public_monster(
	monsters: Array,
	preferred_source_instance_id: String
) -> Dictionary:
	if not preferred_source_instance_id.is_empty():
		for source_variant in monsters:
			if (
				source_variant is Dictionary
				and str(
					(source_variant as Dictionary).get(
						"source_instance_id",
						""
					)
				) == preferred_source_instance_id
			):
				return (source_variant as Dictionary).duplicate(true)
	for source_variant in monsters:
		if source_variant is Dictionary:
			return (source_variant as Dictionary).duplicate(true)
	return {}


func _render_public_monster() -> void:
	if _selected_public_monster.is_empty():
		_render_empty()
		return
	_public_panel.visible = true
	var rank := clampi(
		int(_selected_public_monster.get("rank", 1)),
		1,
		4
	)
	var status := str(
		_selected_public_monster.get("status", "active")
	)
	var color_id := str(
		_selected_public_monster.get(
			"preferred_industry_color",
			""
		)
	)
	var hp := maxi(0, int(_selected_public_monster.get("hp", 0)))
	var max_hp := maxi(
		1,
		int(_selected_public_monster.get("max_hp", 1))
	)
	_name_label.text = str(
		_selected_public_monster.get("display_name", "未命名怪兽")
	)
	_rank_label.text = "L%d · %s" % [rank, RANK_LABELS[rank]]
	_status_label.text = _status_text(status)
	_status_label.add_theme_color_override(
		"font_color",
		_status_color(status)
	)
	_preferred_icon.texture = CATALOG.resource_for_asset_key(
		StringName("icon.asset.%s" % color_id)
	) as Texture2D
	_preferred_icon.modulate = COLOR_VALUES.get(color_id, Color.WHITE)
	_preferred_icon.set_meta(
		"stable_asset_key",
		"icon.asset.%s" % color_id
	)
	_preferred_label.text = tr("偏好 · %s") % tr(str(
		COLOR_LABELS.get(color_id, color_id)
	))
	_hp_bar.max_value = max_hp
	_hp_bar.value = clampi(hp, 0, max_hp)
	_hp_label.text = "HP %d / %d" % [hp, max_hp]
	_armor_label.text = tr("护甲 %d") % maxi(
		0,
		int(_selected_public_monster.get("armor", 0))
	)
	_region_label.text = tr("当前 · %s") % tr(str(
		_selected_public_monster.get("region_id", "未知地区")
	))
	var tracked_region := str(
		_selected_public_monster.get("tracked_region_id", "")
	)
	var tracked_facility := str(
		_selected_public_monster.get("tracked_facility_id", "")
	)
	_target_label.text = (
		tr("追踪 · %s%s")
		% [
			tracked_region if not tracked_region.is_empty() else tr("待机"),
			" / %s" % tracked_facility
				if not tracked_facility.is_empty()
				else "",
		]
	)
	var path := (
		_selected_public_monster.get("projected_path", []) as Array
	)
	_path_label.text = (
		tr("路径 · %s") % "  >  ".join(_string_array(path))
		if not path.is_empty()
		else tr("路径 · 本批待机")
	)
	_unlocked_label.text = tr("已解锁 %d 招") % maxi(
		0,
		int(
			_selected_public_monster.get(
				"unlocked_skill_count",
				0
			)
		)
	)
	var batch_used := bool(
		_selected_public_monster.get(
			"batch_active_skill_used",
			false
		)
	)
	_batch_used_badge.text = (
		"本批已使用"
		if batch_used
		else "本批未使用"
	)
	_batch_used_badge.add_theme_color_override(
		"font_color",
		Color("#efbf70") if batch_used else Color("#aebed1")
	)


func set_private_skill_submission_pending(pending: bool) -> void:
	_private_skill_pending = pending
	if is_instance_valid(_skill_dock):
		_skill_dock.set_submission_pending(pending)


func _render_private_surfaces() -> void:
	var viewer_id := str(_projection.get("viewer_player_id", ""))
	var source_id := str(
		_selected_public_monster.get("source_instance_id", "")
	)
	var owner_id := str(
		_selected_public_monster.get("owner_player_id", "")
	)
	_viewer_is_owner = (
		not viewer_id.is_empty()
		and viewer_id == owner_id
		and _positive_int_field(
			_selected_public_monster,
			"source_generation"
		)
	)
	var skill_source := {}
	if _viewer_is_owner:
		for source_variant in _projection.get(
			"own_monster_skill_sources",
			[]
		) as Array:
			if (
				source_variant is Dictionary
				and str(
					(source_variant as Dictionary).get(
						"source_instance_id",
						""
					)
				) == source_id
				and str(
					(source_variant as Dictionary).get(
						"owner_player_id",
						""
					)
				) == viewer_id
				and _positive_int_field(
					source_variant as Dictionary,
					"source_generation"
				)
				and (source_variant as Dictionary).get("source_generation")
					== _selected_public_monster.get("source_generation")
			):
				skill_source = (
					source_variant as Dictionary
				).duplicate(true)
				break
	_skill_dock.set_submission_pending(_private_skill_pending)
	_skill_dock.configure(
		skill_source,
		_viewer_is_owner and not skill_source.is_empty(),
		bool(_projection.get("combat_requests_allowed", false))
	)
	var military_options: Array = []
	for option_variant in _projection.get(
		"military_task_options",
		[]
	) as Array:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		if str(option.get("owner_player_id", "")) != viewer_id:
			continue
		if str(option.get("action_domain", "military")) != "military":
			continue
		military_options.append(option.duplicate(true))
	_viewer_can_submit_military = not military_options.is_empty()
	_military_panel.configure(military_options, _viewer_can_submit_military)


func _render_empty() -> void:
	_public_panel.visible = false
	_viewer_is_owner = false
	_viewer_can_submit_military = false
	_skill_dock.clear_private_data()
	_military_panel.configure([], false)


func _resolve_layout() -> void:
	if not is_instance_valid(_private_grid):
		return
	var width := size.x
	var available_width := maxf(0.0, width - 20.0)
	var required_two_column_width := maxf(
		PRIVATE_TWO_COLUMN_MIN_CONTENT_WIDTH,
		_skill_dock.get_combined_minimum_size().x
		+ _military_panel.get_combined_minimum_size().x
		+ float(_private_grid.get_theme_constant("h_separation"))
	)
	var two_column := available_width >= required_two_column_width
	_layout_mode = "WIDE" if two_column else "COMPACT"
	var private_columns := 2 if two_column else 1
	# The three public-fact groups are a row at normal widths and a readable
	# vertical stack at the 480px acceptance viewport. No child is clipped.
	var info_columns := 1 if available_width < 520.0 else 3
	var column_count_changed := (
		_private_grid.columns != private_columns
		or _info_grid.columns != info_columns
	)
	_private_grid.columns = private_columns
	_info_grid.columns = info_columns
	if column_count_changed:
		_private_grid.queue_sort()
		_info_grid.queue_sort()
		_rows.queue_sort()
	_schedule_layout_settle()


func _schedule_layout_settle() -> void:
	if _layout_settle_scheduled:
		return
	_layout_settle_scheduled = true
	# GridContainer publishes its new combined minimum after the queued sort.
	# The outer production ScrollContainer must consume that settled value,
	# otherwise a one-column layout can be clipped at the previous height.
	call_deferred("_prepare_settled_layout_minimum")


func _prepare_settled_layout_minimum() -> void:
	_private_grid.update_minimum_size()
	_info_grid.update_minimum_size()
	_rows.update_minimum_size()
	_private_grid.queue_sort()
	_info_grid.queue_sort()
	_rows.queue_sort()
	call_deferred("_publish_settled_layout_minimum")


func _publish_settled_layout_minimum() -> void:
	_layout_settle_scheduled = false
	var resolved_height := preferred_content_height()
	if (
		_last_resolved_preferred_height >= 0.0
		and absf(resolved_height - _last_resolved_preferred_height)
			<= LAYOUT_EPSILON
	):
		return
	_last_resolved_preferred_height = resolved_height
	responsive_minimum_resolved.emit(resolved_height)


func _apply_styles() -> void:
	var public_style := StyleBoxFlat.new()
	public_style.bg_color = Color(0.035, 0.055, 0.09, 0.97)
	public_style.border_color = Color(0.26, 0.5, 0.66, 0.75)
	public_style.set_border_width_all(1)
	public_style.set_corner_radius_all(6)
	public_style.content_margin_left = 12.0
	public_style.content_margin_top = 10.0
	public_style.content_margin_right = 12.0
	public_style.content_margin_bottom = 10.0
	_public_panel.add_theme_stylebox_override("panel", public_style)
	_public_panel.set_meta("stable_asset_key", "ui.panel.primary")
	var strip_style := StyleBoxFlat.new()
	strip_style.bg_color = Color(0.07, 0.11, 0.14, 0.96)
	strip_style.border_color = Color(0.3, 0.73, 0.7, 0.65)
	strip_style.set_border_width_all(1)
	strip_style.set_corner_radius_all(4)
	strip_style.content_margin_left = 9.0
	strip_style.content_margin_top = 5.0
	strip_style.content_margin_right = 9.0
	strip_style.content_margin_bottom = 5.0
	_presentation_strip.add_theme_stylebox_override(
		"panel",
		strip_style
	)
	_presentation_strip.set_meta(
		"stable_asset_key",
		"ui.panel.popup"
	)
	var observatory_style := StyleBoxFlat.new()
	observatory_style.bg_color = Color(0.025, 0.05, 0.075, 0.985)
	observatory_style.border_color = Color(0.28, 0.69, 0.68, 0.72)
	observatory_style.set_border_width_all(1)
	observatory_style.set_corner_radius_all(6)
	_combat_observatory.add_theme_stylebox_override(
		"panel",
		observatory_style
	)
	_combat_observatory.set_meta(
		"stable_asset_key",
		"ui.panel.combat_observatory"
	)


func _status_text(status: String) -> String:
	return {
		"active": "活动",
		"downed": "倒地",
		"destroyed": "已摧毁",
		"withdrawn": "已撤回",
		"hungry": "饥饿追踪",
	}.get(status, status)


func _status_color(status: String) -> Color:
	return {
		"active": Color("#72dda7"),
		"hungry": Color("#efbf70"),
		"downed": Color("#e38a73"),
		"destroyed": Color("#bd6570"),
		"withdrawn": Color("#8896a7"),
	}.get(status, Color("#b7c4d2"))


func _cue_summary(
	event_kind: String,
	payload: Dictionary
) -> String:
	match event_kind:
		"monster_deployed":
			return tr("怪兽已部署", &"public_action_feed")
		"monster_refreshed":
			return tr("同族怪兽恢复 %d%% 最大生命") % int(
				payload.get("refresh_percent", 0)
			)
		"monster_upgraded":
			return tr("怪兽升级至 L%d") % int(
				payload.get("new_rank", payload.get("source_rank", 1))
			)
		"monster_replaced":
			return tr("旧怪兽撤回 · 新怪兽已部署")
		"monster_moved":
			return tr("怪兽沿公开路径移动")
		"monster_trample_resolved":
			var dealt := V075CombatPresentationConsumer.observed_damage(payload)
			if dealt == 0:
				return tr("未造成伤害")
			if dealt > 0:
				return tr("践踏 · %d 伤害", &"player_table") % dealt
			return tr("已通过", &"player_table")
		"monster_basic_attack":
			if payload.get("outcome") == "fizzled":
				return tr("目标失效")
			var dealt: Variant = payload.get("damage_amount")
			if dealt is int and dealt == 0:
				return tr("未造成伤害")
			if dealt is int and dealt > 0:
				return tr("基础攻击 · %d 伤害", &"player_table") % dealt
			return tr("攻击已结算", &"player_table")
		"monster_private_skill_resolved":
			return tr("怪兽释放技能 · 公开效果已结算")
		"monster_skill_cooldown_started":
			return tr("怪兽技能进入冷却")
		"monster_skill_ready":
			return tr("怪兽技能冷却完成")
		"monster_damaged":
			return tr("怪兽受到 %d 伤害", &"public_action_feed") % int(
				payload.get("damage_amount", 0)
			)
		"monster_downed":
			return tr("怪兽倒地")
		"monster_destroyed":
			return tr("怪兽被摧毁", &"public_action_feed")
		"monster_withdrawn":
			return tr("怪兽已撤回")
		"military_region_assault", "military_monster_assault":
			var dealt := V075CombatPresentationConsumer.observed_damage(payload)
			if payload.get("outcome") == "fizzled":
				return tr("目标失效")
			if dealt == 0:
				return tr("未造成伤害")
			if dealt > 0:
				if event_kind == "military_region_assault":
					return tr("地区突击 · 共 %d 伤害", &"battle_window") % dealt
				return tr("对怪突击 · %d 伤害", &"battle_window") % dealt
			return tr("攻击已结算", &"player_table")
		"military_withdrawn":
			return tr("军队任务完成 · 已撤离并弃置")
		"facility_combat_damaged":
			return tr("%s设施受损") % str(
				payload.get("facility_type", "")
			)
		"armor_absorbed":
			return tr("护甲吸收伤害", &"public_action_feed")
	return ""


func _first_cue_texture(asset_keys: Array) -> Texture2D:
	for key_variant in asset_keys:
		var resource := CATALOG.resource_for_asset_key(
			StringName(str(key_variant))
		)
		if resource is Texture2D:
			return resource as Texture2D
	var fallback := CATALOG.resource_for_asset_key(&"icon.board.target")
	return fallback as Texture2D if fallback is Texture2D else null


func _presentation_asset_caption(asset_keys: Array) -> String:
	if asset_keys.is_empty():
		return "效果"
	var captions: Array[String] = []
	for key_variant in asset_keys.slice(0, mini(2, asset_keys.size())):
		var key := str(key_variant)
		var suffix := key.rsplit(".", true, 1)[-1]
		captions.append(suffix.replace("_", " "))
	return " · ".join(captions)


func _cue_color(event_kind: String) -> Color:
	if event_kind.begins_with("military_"):
		return Color("#ef9a74")
	if event_kind == "facility_combat_damaged":
		return Color("#e4bd69")
	if event_kind == "monster_trample_resolved":
		return Color("#d9a36b")
	if event_kind == "monster_private_skill_resolved":
		return Color("#ba9bff")
	return Color("#74d9c6")


func _public_skill_disclosure_count() -> int:
	var count := 0
	for source_variant in _projection.get(
		"public_monsters",
		[]
	) as Array:
		count += _count_private_skill_keys(source_variant)
	return count


func _count_private_skill_keys(value: Variant) -> int:
	var count := 0
	if value is Dictionary:
		var dictionary := value as Dictionary
		for key_variant in dictionary.keys():
			var key := str(key_variant).to_lower()
			if (
				"skill_definition" in key
				or "asset_cost" in key
				or "cooldown" in key
				or "skill_card" in key
				or "future_skill" in key
				or "request_sequence" in key
				or "internal_order" in key
				or "private_target" in key
			):
				count += 1
			count += _count_private_skill_keys(
				dictionary.get(key_variant)
			)
	elif value is Array:
		for child_variant in value as Array:
			count += _count_private_skill_keys(child_variant)
	return count


func _presentation_cue_result(
	applied: bool,
	reason_code: String
) -> Dictionary:
	return {
		"applied": applied,
		"reason_code": reason_code,
		"applied_cue_count": _presentation_cue_applied_count,
		"duplicate_cue_count": _presentation_cue_duplicate_count,
		"collision_cue_count": _presentation_cue_collision_count,
		"rejected_cue_count": _presentation_cue_rejected_count,
		"combat_window_count": _combat_observatory_windows.size(),
		"concurrent_combat_view_count": _combat_observatory_windows.size(),
		"combat_window_duplicate_count": _combat_observatory_duplicate_count,
		"combat_window_collision_count": _combat_observatory_collision_count,
		"combat_window_privacy_rejection_count": (
			_combat_observatory_privacy_rejection_count
		),
		"combat_window_terminal_rejection_count": (
			_combat_observatory_terminal_rejection_count
		),
	}


func _canonical_cue_json(value: Variant) -> String:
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
					_canonical_cue_json(dictionary.get(key)),
				]
			)
		return "{%s}" % ",".join(fields)
	if value is Array:
		var items: Array[String] = []
		for item in value as Array:
			items.append(_canonical_cue_json(item))
		return "[%s]" % ",".join(items)
	return JSON.stringify(value)


func _string_array(values: Array) -> Array[String]:
	var result: Array[String] = []
	for value in values:
		result.append(str(value))
	return result


func _on_private_target_selection_requested(request: Dictionary) -> void:
	var canonical_request := _current_private_skill_request(request)
	if canonical_request.is_empty():
		return
	private_target_selection_requested.emit(canonical_request)


func _on_military_mission_selected(option: Dictionary) -> void:
	if (
		not _viewer_can_submit_military
		or option.is_empty()
		or str(option.get("owner_player_id", "")) != str(
			_projection.get("viewer_player_id", "")
		)
		or not CapabilityCatalog.is_military_mission_kind(option.get("task_kind"))
	):
		return
	var canonical_option := _current_military_option(option)
	if canonical_option.is_empty():
		return
	military_mission_selected.emit(canonical_option)


func _current_private_skill_request(candidate: Dictionary) -> Dictionary:
	if not _viewer_is_owner or candidate.is_empty():
		return {}
	var viewer_id := str(_projection.get("viewer_player_id", ""))
	var source_id := str(_selected_public_monster.get(
		"source_instance_id",
		""
	))
	var source_generation := int(_selected_public_monster.get(
		"source_generation",
		0
	))
	var skill_id := str(candidate.get("skill_definition_id", ""))
	if (
		viewer_id.is_empty()
		or source_id.is_empty()
		or not _positive_int_field(
			_selected_public_monster,
			"source_generation"
		)
		or str(candidate.get("source_instance_id", "")) != source_id
		or not _positive_int_field(candidate, "source_generation")
		or candidate.get("source_generation")
			!= _selected_public_monster.get("source_generation")
		or skill_id.is_empty()
	):
		return {}
	for source_variant in _projection.get(
		"own_monster_skill_sources",
		[]
	) as Array:
		if not (source_variant is Dictionary):
			continue
		var source := source_variant as Dictionary
		if (
			str(source.get("source_instance_id", "")) != source_id
			or str(source.get("owner_player_id", "")) != viewer_id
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
			var candidate_binding := candidate.get("target_binding", {}) as Dictionary
			var expected_contract := skill.get("target_contract", {}) as Dictionary
			var candidate_contract := candidate.get("target_contract", {}) as Dictionary
			if (
				expected_binding.is_empty()
				or not _same_flat_dictionary(
					candidate_binding,
					expected_binding
				)
				or not _same_flat_dictionary(
					candidate_contract,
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
	var viewer_id := str(_projection.get("viewer_player_id", ""))
	if (
		viewer_id.is_empty()
		or str(candidate.get("owner_player_id", "")) != viewer_id
		or str(candidate.get("action_domain", "")) != "military"
		or not _card_action_binding_valid(candidate, viewer_id)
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
	for option_variant in _projection.get("military_task_options", []) as Array:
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
		or left.get("candidate_fingerprint")
			!= right.get("candidate_fingerprint")
		or left.get("military_target_envelope")
			!= right.get("military_target_envelope")
		or left.get("target_binding") != right.get("target_binding")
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


# Freeze only already-public visual facts at cue creation, without changing the
# canonical receipt fingerprint or disclosing player/skill/card identities.
func _combat_attack_stage_payload(
	event_kind: String,
	payload: Dictionary,
	animation_projection: Dictionary = {}
) -> Dictionary:
	var result := payload.duplicate(true)
	var target_display_label := _combat_observatory_region_name(
		animation_projection.get("target_region_label", "")
	)
	if not target_display_label.is_empty():
		result["target_display_label"] = target_display_label
	var source_id := str(payload.get("source_instance_id", ""))
	var target_id := str(payload.get("target_monster_source_instance_id", ""))
	for variant in _projection.get("public_monsters", []) as Array:
		var row := variant as Dictionary
		var visual := {}
		for key in ["source_instance_id", "monster_family_id", "display_name", "rank", "hp", "max_hp", "armor", "status", "region_id", "preferred_industry_color"]:
			if row.has(key):
				visual[key] = row.get(key)
		var row_id := str(row.get("source_instance_id", ""))
		if not source_id.is_empty() and row_id == source_id:
			result["source_monster"] = visual.duplicate(true)
			if event_kind in ["monster_damaged", "monster_downed", "monster_destroyed", "armor_absorbed"]:
				result["target_monster"] = visual.duplicate(true)
				if not result.has("max_hp"):
					result["max_hp"] = int(visual.get("max_hp", 0))
		if not target_id.is_empty() and row_id == target_id:
			result["target_monster"] = visual.duplicate(true)
	return result


func _opens_short_combat_window(record: Dictionary) -> bool:
	var kind := str(record.get("event_kind", ""))
	if kind == "monster_private_skill_resolved":
		var payload := record.get("public_payload", {}) as Dictionary
		return str(payload.get("public_effect_id", "")) not in [
			"combat.effect.self_heal", "combat.effect.self_armor_gain"
		]
	return kind in ["monster_basic_attack", "monster_trample_resolved", "military_region_assault", "military_monster_assault"]


func _is_attack_observatory_event(event_kind: String) -> bool:
	return event_kind in ["monster_basic_attack", "monster_private_skill_resolved", "monster_trample_resolved", "military_region_assault", "military_monster_assault"]
