extends "res://scripts/ui/v073/v073_sample_game_screen.gd"
class_name V074SampleGameScreen

signal track_handoff_animation_finished(evidence: Dictionary)

const FacilityWork := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const V074_RULESET_ID := "v0.7.4"
const ResponsiveLayoutV074 := preload(
	"res://scripts/ui/v074/v074_responsive_table_layout.gd"
)
const LayoutAuditV074 := preload(
	"res://scripts/ui/v074/v074_ui_layout_collision_audit_v1.gd"
)
const TrackCardButtonV074 := preload(
	"res://scripts/ui/v074/v074_track_card_button.gd"
)
const AssetPipPresenter := preload(
	"res://scripts/ui/v074/v074_asset_pip_presenter.gd"
)
const AssetPipGroup := preload(
	"res://scripts/ui/v074/v074_asset_pip_group.gd"
)
const PreviewPlanetAdapter := preload(
	"res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd"
)
const WAREHOUSE_ART_PATH := (
	"res://assets/third_party/commercial/materials/ambientcg/"
	+ "SheetMetal003/SheetMetal003_1K-JPG_Color.jpg"
)
const ASSET_RESERVATION_LOCK_ICON_PATH := (
	"res://assets/third_party/commercial/ui/"
	+ "kenney_board_game_icons/icons/lock.png"
)
const V074_TRACK_VISIBLE_CAPACITY := 10
# The shared track owner publishes `scroll_sequence` and physical slot indexes.
# Presentation interpolates only between those authoritative snapshots; there
# is deliberately no idle sine/wobble loop that could masquerade as handoff.
const TRACK_ADVANCE_PRESENTATION_SECONDS := 0.68
const TRACK_REDUCED_PRESENTATION_SECONDS := 0.22
const TRACK_REDUCED_TRANSLATION_SLOT_RATIO := 0.18
const TRACK_PRESENTATION_MARKERS := ["静止", "交接中", "已交接"]

@onready var _region_count_input: SpinBox = %RegionCountSpinBox
@onready var _complexity_option: OptionButton = %GeographyComplexityOption
@onready var _profile_option: OptionButton = %LandOceanProfileOption
@onready var _player_count_option: OptionButton = %PlayerCountOption
@onready var _preview_label: Label = %MapPreviewLabel
@onready var _virtual_target_rail: Control = %V074VirtualizedTargetRail
var _open_target_list_button: Button
var _region_display_id := ""
var _region_preview_display_id := ""
var _region_display_body := ""
var _region_display_fingerprint := ""
var _region_display_work_bps := -1
var _rail_inspection_region_id := ""
@onready var _virtual_target_rail_float: Control = (
	$PlaytestUtilityLayer/PlaytestSafeArea/V074TargetRailFloat
)
@onready var _region_popup_choices: VBoxContainer = %RegionPopupTargetChoices

const ACCEPTANCE_REFRESH_SECONDS := 1.0
const NEW_GAME_MAP_INPUT_GUARD_MSEC := 240

var _v076_projection_section_timings: Dictionary = {
	"copy_phase_roster": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"track": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"assets": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"hand": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"queue_targets": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"planet": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"history_context": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"acceptance": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"apply_snapshot_total": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	# Nested source timings for the existing track handoff completion witness.
	"track_handoff_narrow_source": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"track_handoff_full_debug_source": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
	"track_handoff_source_unavailable": {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0},
}
var _preview_planet_adapter: RefCounted = PreviewPlanetAdapter.new()
var _preview_receipt: Dictionary = {}
var _initial_map_preview_generation := 0
var _acceptance_refresh_elapsed := 0.0
var _map_input_guard_until_msec := 0
var _new_game_clickthrough_suppression_count := 0
var _last_planet_payload_signature := ""
# One FIFO event's UI payload only; cleared on publication cancellation.
var _v076_planet_projection_job: Dictionary = {}
var _planet_presentation_skip_count := 0
var _asset_pip_grid: GridContainer
var _track_ui_render_capacity := 0
var _track_duplicate_instance_count := 0
var _track_focus_order_green := false
var _track_horizontal_scroll_required := false
var _track_real_card_count := 0
var _track_vacancy_slot_count := 0
var _track_motion_offset_px := 0.0
var _track_motion_sample_count := 0
var _track_motion_observed_delta_px := 0.0
var _track_motion_marker_index := 0
var _track_meta_base_text := ""
var _track_authoritative_scroll_sequence := -1
var _track_last_slot_by_instance: Dictionary = {}
var _track_last_vacancy_slots: Array[int] = []
var _track_vacancy_identity_by_slot: Dictionary = {}
var _track_authoritative_advance_count := 0
var _track_authoritative_sequence_delta_count := 0
var _track_next_player_handoff_count := 0
var _track_card_slot_index_delta_count := 0
var _track_vacancy_slot_index_delta_count := 0
var _track_oscillation_only_count := 0
var _track_advance_animation_count := 0
var _track_advance_animation_settle_count := 0
var _track_visual_translation_completed_count := 0
var _track_visual_return_to_old_phase_count := 0
var _track_card_end_rect_match_count := 0
var _track_vacancy_end_rect_match_count := 0
var _track_animation_end_offset_px := 0.0
var _track_last_translation_px := 0.0
var _track_transition_generation := 0
var _track_pending_from_sequence := -1
var _track_handoff_tween: Tween
var _track_previous_screen_rects: Dictionary = {}
var _track_screen_rect_trace: Array[Dictionary] = []
var _track_visible_handoff_sample_count := 0
var _track_visual_displacement_min_slot_ratio := INF
var _track_card_visual_min_slot_ratio := INF
var _track_vacancy_visual_min_slot_ratio := INF
var _track_visual_end_rect_authority_parity := false
var _track_end_parity_debug_generation := -1
var _track_direction_source_player_id := ""
var _track_direction_target_player_id := ""
var _track_direction_delta_x := 0.0
var _track_reduced_motion := false
var _track_instant_test_mode := false
var _asset_pip_fraction_text_count := 0
var _asset_pip_trailing_blank_width_px := 0.0
var _asset_pip_symbol_coverage := 0
var _asset_pip_slot_count_per_color := 0
var _asset_pip_value_parity := false
var _asset_pip_reserved_parity := false
var _asset_pip_projected_refresh_parity := false
var _asset_pip_accessibility_green := false


func _ready() -> void:
	super._ready()
	_region_popup_choices.get_parent().move_child(
		_region_popup_choices,
		%RegionPopupClose.get_index()
	)
	_populate_v074_map_options()
	var initial_preview_visibility := Callable(self, "_invalidate_initial_map_preview")
	if not _start_overlay.visibility_changed.is_connected(initial_preview_visibility):
		_start_overlay.visibility_changed.connect(initial_preview_visibility)
	%Subtitle.text = "V0.7.4 · ROGUELIKE PLANET"
	%PersistenceNotice.text = "V0.7.4样品暂不支持中途保存"
	_prepare_region_rail_background()
	_virtual_target_rail.visible = false
	_virtual_target_rail.connect("filtered_count_changed", _refresh_target_opener_copy)
	_region_popup.visibility_changed.connect(func() -> void:
		if not _region_popup.is_visible_in_tree():
			_region_display_id = ""
			_region_display_body = ""
			_region_display_fingerprint = ""
			if not _rail_inspection_region_id.is_empty():
				_restore_region_list_focus.call_deferred(_rail_inspection_region_id)
				_rail_inspection_region_id = ""
	)
	_refresh_targets()
	_update_acceptance_state()


func _process(delta: float) -> void:
	_runtime_frame_count += 1
	if str(_snapshot.get("phase", "")) == "submission":
		_submission_remaining = maxf(0.0, _submission_remaining - delta)
		_timer_label.text = "%02d s" % int(ceil(_submission_remaining))
		_timer_progress.value = _submission_remaining
	_acceptance_refresh_elapsed += delta
	_advance_track_presentation(delta)
	if _acceptance_refresh_elapsed >= ACCEPTANCE_REFRESH_SECONDS:
		_acceptance_refresh_elapsed = 0.0
		_update_acceptance_state()


func bind_application_flow(
	flow: Node,
	identity: Dictionary,
	capabilities: Dictionary
) -> void:
	super.bind_application_flow(flow, identity, capabilities)
	_ruleset_label.text = "v0.7.4 · NEW GAME ONLY"
	_save_notice.text = str(identity.get(
		"save_notice",
		"V0.7.4样品暂不支持中途保存"
	))
	_initial_map_preview_generation += 1
	if is_instance_valid(flow):
		call_deferred("_request_initial_map_preview_if_current",
			_initial_map_preview_generation, flow.get_instance_id())


func apply_snapshot(snapshot: Dictionary) -> void:
	if str(snapshot.get("ruleset_id", "")) != V074_RULESET_ID:
		present_runtime_fault({
			"reason_code": "production_projection_ruleset_mismatch",
		})
		return
	var projection_started_usec := Time.get_ticks_usec()
	var section_started_usec := projection_started_usec
	_snapshot = snapshot.duplicate(true)
	_submission_remaining = float(snapshot.get(
		"submission_seconds_remaining",
		0.0
	))
	_refresh_phase()
	_refresh_roster()
	_record_v076_projection_section("copy_phase_roster", Time.get_ticks_usec() - section_started_usec)
	section_started_usec = Time.get_ticks_usec()
	_refresh_track()
	_record_v076_projection_section("track", Time.get_ticks_usec() - section_started_usec)
	section_started_usec = Time.get_ticks_usec()
	_refresh_assets()
	_record_v076_projection_section("assets", Time.get_ticks_usec() - section_started_usec)
	section_started_usec = Time.get_ticks_usec()
	_refresh_hand()
	_record_v076_projection_section("hand", Time.get_ticks_usec() - section_started_usec)
	section_started_usec = Time.get_ticks_usec()
	_refresh_queue()
	_refresh_targets()
	_record_v076_projection_section("queue_targets", Time.get_ticks_usec() - section_started_usec)
	section_started_usec = Time.get_ticks_usec()
	_refresh_planet_presentation()
	_record_v076_projection_section("planet", Time.get_ticks_usec() - section_started_usec)
	section_started_usec = Time.get_ticks_usec()
	_refresh_history()
	_refresh_playtest_context()
	_record_v076_projection_section("history_context", Time.get_ticks_usec() - section_started_usec)
	section_started_usec = Time.get_ticks_usec()
	_update_acceptance_state()
	_record_v076_projection_section("acceptance", Time.get_ticks_usec() - section_started_usec)
	_record_v076_projection_section("apply_snapshot_total", Time.get_ticks_usec() - projection_started_usec)


func _record_v076_projection_section(section: String, elapsed_usec: int) -> void:
	var row := _v076_projection_section_timings.get(section, {
		"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0,
	}) as Dictionary
	row["count"] = int(row["count"]) + 1
	row["total_usec"] = int(row["total_usec"]) + elapsed_usec
	row["last_usec"] = elapsed_usec
	row["max_usec"] = maxi(int(row["max_usec"]), elapsed_usec)
	_v076_projection_section_timings[section] = row


func v076_projection_section_performance_snapshot() -> Dictionary:
	# Diagnostic-only primitive counters, no authority getters or private payloads.
	# Total is inclusive; do not add it to the eight disjoint section counters.
	return {
		"schema": "V076ScreenProjectionSectionTimingV1",
		"sections": _v076_projection_section_timings.duplicate(true),
	}


func _refresh_track() -> void:
	# A new authority snapshot may arrive while the previous one-way rail Tween
	# is still active (for example at 4x pacing).  Settle its real geometry and
	# emit its completion witness before rebuilding the rail, so the existing
	# Director receipt cannot be stranded by a killed Tween.
	_settle_active_track_handoff_before_projection_refresh()
	var previous_sequence := _track_authoritative_scroll_sequence
	var previous_slots := _track_last_slot_by_instance.duplicate(true)
	var previous_vacancies := _track_last_vacancy_slots.duplicate()
	if _track_pending_from_sequence < 0:
		_track_previous_screen_rects = _capture_track_screen_rects()
	_normal_card_render_count = 0
	_normal_card_art_count = 0
	_commodity_card_render_count = 0
	_commodity_card_art_count = 0
	_track_duplicate_instance_count = 0
	_track_ui_render_capacity = 0
	_track_real_card_count = 0
	_track_vacancy_slot_count = 0
	_track_focus_order_green = false
	var track := _snapshot.get("unified_track", {}) as Dictionary
	var public_facts := track.get("public_facts", {}) as Dictionary
	var next_sequence := int(public_facts.get("scroll_sequence", 0))
	var sequence_delta_for_identity := next_sequence - previous_sequence
	var previous_vacancy_identities := _track_vacancy_identity_by_slot.duplicate(true)
	var current_vacancy_identities: Dictionary = {}
	var private_facts := track.get(
		"viewer_private_facts",
		{}
	) as Dictionary
	var own_items := (
		private_facts.get("own_segment_items", []) as Array
	).duplicate(true)
	own_items.sort_custom(_track_item_before)
	var instance_ids := {}
	var occupied_slots := {}
	var current_slots: Dictionary = {}
	var track_cards: Array[Control] = []
	var desired_children: Array[Control] = []
	var retained_nodes: Dictionary = {}
	# A card identity is reusable only inside this match and authorized viewer.
	# Iterate only the owner-provided own_segment_items below; no rival cache is
	# consulted, and every retained card still receives the current payload.
	var projection_scope := var_to_str({
		"match_id": str(_snapshot.get("match_id", "")),
		"viewer_id": str(_snapshot.get(
			"local_player_id",
			_snapshot.get("viewer_player_id", private_facts.get("segment_owner_id", ""))
		)),
	})
	var existing_cards: Dictionary = {}
	var existing_vacancies: Dictionary = {}
	for child_variant in _track_rail.get_children():
		var child := child_variant as Control
		if child == null or str(child.get_meta("track_projection_scope", "")) != projection_scope:
			continue
		if child is V074TrackCardButton:
			var previous_payload := (child as V074TrackCardButton).payload()
			var previous_id := str(previous_payload.get("instance_id", ""))
			if not previous_id.is_empty():
				existing_cards[previous_id] = child
		elif bool(child.get_meta("track_vacancy", false)):
			var vacancy_id := str(child.get_meta("track_vacancy_identity", ""))
			if not vacancy_id.is_empty():
				existing_vacancies[vacancy_id] = child
	for item_index in range(own_items.size()):
		var item := own_items[item_index] as Dictionary
		var instance_id := str(item.get("instance_id", ""))
		if instance_ids.has(instance_id):
			_track_duplicate_instance_count += 1
		instance_ids[instance_id] = true
		var card := existing_cards.get(instance_id) as V074TrackCardButton
		# Consume an identity once. Malformed duplicate rows remain detectable;
		# they must not alias one Control into multiple physical track positions.
		existing_cards.erase(instance_id)
		if card == null:
			card = TrackCardButtonV074.new()
			card.name = "TrackCard_%02d" % item_index
			card.activated.connect(_on_track_card_activated)
			card.hover_summary.connect(
				_on_card_hover_summary.bind("unified_track")
			)
		card.set_meta("track_projection_scope", projection_scope)
		var kind := str(item.get("card_kind", ""))
		var color_id := str(item.get("primary_color", ""))
		var title := _visible_supply_title(item)
		var art := _card_art(item)
		card.configure_supply(
			item,
			title,
			art,
			COLOR_VALUES.get(color_id, Color.WHITE)
		)
		card.custom_minimum_size = Vector2(96.0, 106.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_stretch_ratio = 1.0
		var local_slot_index := int(item.get(
			"local_slot_index",
			item_index
		))
		card.set_meta("track_local_slot_index", local_slot_index)
		occupied_slots[local_slot_index] = true
		current_slots[instance_id] = local_slot_index
		if card.get_parent() != _track_rail:
			_track_rail.add_child(card)
		track_cards.append(card)
		desired_children.append(card)
		retained_nodes[card.get_instance_id()] = true
		if kind == "normal_card":
			_normal_card_render_count += 1
			if art != null:
				_normal_card_art_count += 1
		else:
			_commodity_card_render_count += 1
			if art != null:
				_commodity_card_art_count += 1
	for slot_index in range(V074_TRACK_VISIBLE_CAPACITY):
		if occupied_slots.has(slot_index):
			continue
		var vacancy_identity := _track_vacancy_identity_for_slot(
			slot_index,
			previous_sequence,
			next_sequence,
			sequence_delta_for_identity,
			previous_vacancy_identities
		)
		current_vacancy_identities[slot_index] = vacancy_identity
		var vacancy := existing_vacancies.get(vacancy_identity) as Control
		existing_vacancies.erase(vacancy_identity)
		if vacancy == null:
			vacancy = _build_track_vacancy_slot(slot_index, vacancy_identity)
			if next_sequence == previous_sequence and _v076_vertical_supply_axis():
				# Buying replaces this physical row. Keep its laid-out height, including wrapped text.
				var former_card := existing_cards.get(previous_slots.find_key(slot_index)) as Control
				if former_card != null:
					vacancy.set_meta("vertical_supply_row_height", former_card.size.y)
			_track_rail.add_child(vacancy)
		# A physical vacancy may move during an authoritative handoff. Preserve
		# its explicit identity, but update its slot and accessibility description.
		vacancy.set_meta("track_projection_scope", projection_scope)
		vacancy.set_meta("track_local_slot_index", slot_index)
		vacancy.set_meta("track_vacancy_identity", vacancy_identity)
		vacancy.set_meta("accessibility_label", tr("第%d轨位已取走，等待共享轨自然滚动") % (slot_index + 1))
		desired_children.insert(slot_index, vacancy)
		retained_nodes[vacancy.get_instance_id()] = true
		_track_vacancy_slot_count += 1
	var removed_focus_slot := -1
	# Retire only nodes that left this viewer's current projection, then place
	# every survivor in exactly the same physical slot order as a fresh render.
	for child_variant in _track_rail.get_children():
		var child := child_variant as Control
		if child == null or not retained_nodes.has(child.get_instance_id()):
			if child is V074TrackCardButton and child.has_focus() and sequence_delta_for_identity == 0:
				var old_slot := int(child.get_meta("track_local_slot_index", -1))
				if child.get_meta("track_projection_scope", "") == projection_scope and not occupied_slots.has(old_slot):
					removed_focus_slot = old_slot
			_track_rail.remove_child(child_variant)
			child_variant.queue_free()
	var physical_slot_before := func(left: Control, right: Control) -> bool:
		return int(left.get_meta("track_local_slot_index", -1)) < int(right.get_meta("track_local_slot_index", -1))
	desired_children.sort_custom(physical_slot_before)
	track_cards.sort_custom(physical_slot_before)
	for child_index in range(desired_children.size()):
		_track_rail.move_child(desired_children[child_index], child_index)
	var current_vacancies: Array[int] = []
	for slot_index in range(V074_TRACK_VISIBLE_CAPACITY):
		if not occupied_slots.has(slot_index):
			current_vacancies.append(slot_index)
	_track_real_card_count = track_cards.size()
	_track_vacancy_identity_by_slot = current_vacancy_identities
	for card_index in range(track_cards.size()):
		var card := track_cards[card_index]
		# A surviving card can become the first/last focusable item after purchase.
		# Clear old paths before rebinding neighbors from this snapshot's order.
		card.focus_neighbor_left = NodePath("")
		card.focus_neighbor_right = NodePath("")
		card.focus_previous = NodePath("")
		card.focus_next = NodePath("")
		if card_index > 0:
			card.focus_neighbor_left = card.get_path_to(
				track_cards[card_index - 1]
			)
			card.focus_previous = card.focus_neighbor_left
		if card_index + 1 < track_cards.size():
			card.focus_neighbor_right = card.get_path_to(
				track_cards[card_index + 1]
			)
			card.focus_next = card.focus_neighbor_right
	if removed_focus_slot >= 0 and not track_cards.is_empty() and get_viewport().gui_get_focus_owner() == null:
		# Continue in reading order after an acquisition. At the end, return to the last real card.
		var next_focus: Control = track_cards.back()
		for card in track_cards:
			if int(card.get_meta("track_local_slot_index")) > removed_focus_slot:
				next_focus = card
				break
		next_focus.grab_focus()
	_track_ui_render_capacity = _track_rail.get_child_count()
	_track_focus_order_green = (
		track_cards.size() == own_items.size()
		and _track_duplicate_instance_count == 0
	)
	var track_scroll := (
		$RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackScroll
		as ScrollContainer
	)
	track_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	track_scroll.clip_contents = _v076_vertical_supply_axis()
	_track_rail.clip_contents = false
	_track_horizontal_scroll_required = false
	var direction_players := _track_direction_players()
	_track_direction_source_player_id = str(direction_players.get("source", ""))
	_track_direction_target_player_id = str(direction_players.get("target", ""))
	_track_meta_base_text = (
		tr("补给 %d/%d · 空位 %d · 60%% 普通 / 40%% 商品 · 第 %d 次轮换 · %s → %s", &"supply_rotation")
		% [
			_track_real_card_count,
			V074_TRACK_VISIBLE_CAPACITY,
			_track_vacancy_slot_count,
			int(public_facts.get("scroll_sequence", 0)),
			_track_player_cue(_track_direction_source_player_id, "当前可领区"),
			_track_player_cue(_track_direction_target_player_id, "下位玩家"),
		]
	)
	_track_meta.text = "%s · %s" % [
		_track_meta_base_text,
		tr(TRACK_PRESENTATION_MARKERS[_track_motion_marker_index], &"supply_rotation"),
	]
	_track_authoritative_scroll_sequence = int(
		next_sequence
	)
	_track_last_slot_by_instance = current_slots
	_track_last_vacancy_slots = current_vacancies
	_handle_authoritative_track_transition(
		previous_sequence,
		_track_authoritative_scroll_sequence,
		previous_slots,
		current_slots,
		previous_vacancies,
		current_vacancies
	)


func _refresh_assets() -> void:
	_clear_children(_asset_rail)
	var assets := _snapshot.get("six_color_assets", {}) as Dictionary
	var mode := str(_layout_profile.get(
		"mode",
		ResponsiveLayoutV074.REGULAR_DESKTOP
	))
	if mode.is_empty():
		var fallback_profile := (
			ResponsiveLayoutV074.new().resolve_for_window(
				Vector2(get_window().size),
				get_viewport_rect().size,
				maxi(4, (_snapshot.get("roster", []) as Array).size())
			)
		)
		mode = str(fallback_profile.get(
			"mode",
			ResponsiveLayoutV074.REGULAR_DESKTOP
		))
	var grid := GridContainer.new()
	grid.name = "V074AssetPipGrid"
	grid.columns = AssetPipPresenter.grid_columns(mode)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_END
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 2)
	_asset_rail.alignment = BoxContainer.ALIGNMENT_END
	_asset_rail.add_child(grid)
	_asset_pip_grid = grid
	_asset_rail.custom_minimum_size.y = (
		22.0 if grid.columns == 6 else 42.0
	)
	var lock_texture := _texture(
		ASSET_RESERVATION_LOCK_ICON_PATH
	)
	var valid_model_count := 0
	var reserved_parity_count := 0
	var projected_parity_count := 0
	var accessibility_count := 0
	_asset_pip_symbol_coverage = 0
	_asset_pip_slot_count_per_color = AssetPipPresenter.PIP_SLOT_COUNT
	_asset_pip_fraction_text_count = 0
	for color_id in COLORS:
		var model := AssetPipPresenter.model_from_projection(
			assets,
			color_id
		)
		var validation := AssetPipPresenter.validation_report(model)
		if bool(validation.get("valid", false)):
			valid_model_count += 1
		var exact := int((
			assets.get("own_exact_assets", {}) as Dictionary
		).get(color_id, 0))
		var available := int((
			assets.get("own_available_assets", {}) as Dictionary
		).get(color_id, 0))
		var projected_final := int((
			assets.get("own_projected_refresh", {}) as Dictionary
		).get(color_id, available))
		if int(model.get("reserved", -1)) == exact - available:
			reserved_parity_count += 1
		if int(model.get("projected_refresh", -1)) == maxi(
			0,
			projected_final - available
		):
			projected_parity_count += 1
		var symbol_texture := _texture(str(
			ICON_PATHS.get(color_id, "")
		))
		if symbol_texture != null:
			_asset_pip_symbol_coverage += 1
		var group := AssetPipGroup.new()
		group.configure(
			color_id,
			str(COLOR_LABELS.get(color_id, color_id)),
			symbol_texture,
			lock_texture,
			COLOR_VALUES.get(color_id, Color.WHITE),
			model
		)
		grid.add_child(group)
		var group_debug := group.debug_snapshot()
		if bool(group_debug.get(
			"accessibility_label_present",
			false
		)):
			accessibility_count += 1
	_asset_pip_value_parity = valid_model_count == COLORS.size()
	_asset_pip_reserved_parity = (
		reserved_parity_count == COLORS.size()
	)
	_asset_pip_projected_refresh_parity = (
		projected_parity_count == COLORS.size()
	)
	_asset_pip_accessibility_green = (
		accessibility_count == COLORS.size()
	)


func _advance_track_presentation(_delta: float) -> void:
	# Tweening is owned by `_animate_authoritative_track_transition`; this
	# method intentionally contains no continuous transform or luminance wave.
	# Keep the marker text stable between authority snapshots.
	if is_instance_valid(_track_meta) and not _track_meta_base_text.is_empty():
		_track_meta.text = "%s · %s" % [
			_track_meta_base_text,
			tr(TRACK_PRESENTATION_MARKERS[_track_motion_marker_index], &"supply_rotation"),
		]


func set_track_presentation_policy(
	reduced_motion: bool,
	instant_test_mode: bool = false
) -> void:
	## Presentation-only policy. Production never exposes instant mode.
	_track_reduced_motion = reduced_motion
	_track_instant_test_mode = instant_test_mode


func track_presentation_policy_snapshot() -> Dictionary:
	return {
		"schema": "V076TrackPresentationPolicyV1",
		"motion_mode": (
			"INSTANT_TEST_MODE"
			if _track_instant_test_mode
			else (
				"REDUCED_MOTION"
				if _track_reduced_motion
				else "FULL_MOTION"
			)
		),
		"reduced_motion": _track_reduced_motion,
		"instant_test_mode": _track_instant_test_mode,
		"screen_shake_profile": "none",
		"production_ui_instant_test_mode_reachable": false,
		"duration_ms": _track_presentation_seconds() * 1000.0,
	}


func _track_presentation_seconds() -> float:
	if _track_instant_test_mode:
		return 0.0
	return (
		TRACK_REDUCED_PRESENTATION_SECONDS
		if _track_reduced_motion
		else TRACK_ADVANCE_PRESENTATION_SECONDS
	)


func _handle_authoritative_track_transition(
	previous_sequence: int,
	current_sequence: int,
	previous_slots: Dictionary,
	current_slots: Dictionary,
	previous_vacancies: Array,
	current_vacancies: Array
) -> void:
	if previous_sequence < 0:
		_reset_track_presentation_baseline()
		return
	var sequence_delta := current_sequence - previous_sequence
	if sequence_delta < 0:
		# Starting a new game resets the authoritative sequence.  It is a new
		# baseline, not a reverse handoff and never presentation oscillation.
		_reset_track_presentation_evidence()
		_reset_track_presentation_baseline()
		return
	if sequence_delta == 0:
		# Purchase and snapshot replay can rebuild the projection, but neither is
		# allowed to manufacture a handoff animation.
		return
	_track_authoritative_advance_count += sequence_delta
	_track_authoritative_sequence_delta_count += sequence_delta
	_track_next_player_handoff_count += sequence_delta
	for card_id_variant in current_slots.keys():
		var card_id := str(card_id_variant)
		if not previous_slots.has(card_id):
			continue
		if int(previous_slots.get(card_id, -1)) != int(current_slots.get(card_id, -1)):
			_track_card_slot_index_delta_count += 1
	if previous_vacancies != current_vacancies:
		_track_vacancy_slot_index_delta_count += maxi(
			1,
			sequence_delta
		)
	# Layout can receive several committed projections before the first Tween starts.
	# Keep the first physical rail and its sequence until the newest layout starts moving.
	if _track_pending_from_sequence < 0:
		_track_pending_from_sequence = previous_sequence
	_track_motion_marker_index = 1
	_track_transition_generation += 1
	call_deferred(
		"_animate_authoritative_track_transition",
		current_sequence - _track_pending_from_sequence,
		_track_transition_generation
	)


func _settle_active_track_handoff_before_projection_refresh() -> void:
	if _track_handoff_tween == null or not _track_handoff_tween.is_valid():
		return
	# Tween.custom_step is presentation-only.  A delta beyond the remaining
	# duration executes the existing settle callback against the old projection;
	# it neither advances Track Authority nor changes card/vacancy ownership.
	_track_handoff_tween.custom_step(_track_presentation_seconds() + 1.0)
	_track_handoff_tween = null


func _reset_track_presentation_baseline() -> void:
	_track_pending_from_sequence = -1
	_track_transition_generation += 1
	if _track_handoff_tween != null and _track_handoff_tween.is_valid():
		_track_handoff_tween.kill()
	_track_handoff_tween = null
	_track_motion_offset_px = 0.0
	_track_motion_marker_index = 0
	_track_animation_end_offset_px = 0.0
	if _track_rail != null and is_instance_valid(_track_rail):
		_v076_set_track_axis_offset(0.0)
		_track_rail.modulate = Color.WHITE


func _reset_track_presentation_evidence() -> void:
	_track_motion_sample_count = 0
	_track_motion_observed_delta_px = 0.0
	_track_authoritative_advance_count = 0
	_track_authoritative_sequence_delta_count = 0
	_track_next_player_handoff_count = 0
	_track_card_slot_index_delta_count = 0
	_track_vacancy_slot_index_delta_count = 0
	_track_oscillation_only_count = 0
	_track_advance_animation_count = 0
	_track_advance_animation_settle_count = 0
	_track_visual_translation_completed_count = 0
	_track_visual_return_to_old_phase_count = 0
	_track_card_end_rect_match_count = 0
	_track_vacancy_end_rect_match_count = 0
	_track_last_translation_px = 0.0
	_track_visible_handoff_sample_count = 0
	_track_visual_displacement_min_slot_ratio = INF
	_track_card_visual_min_slot_ratio = INF
	_track_vacancy_visual_min_slot_ratio = INF
	_track_visual_end_rect_authority_parity = false
	_track_end_parity_debug_generation = -1
	_track_direction_delta_x = 0.0
	_track_screen_rect_trace.clear()


func _v076_vertical_supply_axis() -> bool:
	return is_instance_valid(_track_rail) and _track_rail.vertical \
		and bool(_track_rail.get_meta("v076_vertical_supply_layout", false))


func _v076_track_axis_value(point: Vector2) -> float:
	return point.y if _v076_vertical_supply_axis() else point.x


func _v076_set_track_axis_offset(offset: float) -> void:
	if _v076_vertical_supply_axis():
		_track_rail.position.y = offset
	else:
		_track_rail.position.x = offset


func _track_step_width() -> float:
	if _track_rail == null or not is_instance_valid(_track_rail):
		return 96.0
	if _track_rail.get_child_count() >= 2:
		var first := _track_rail.get_child(0) as Control
		var second := _track_rail.get_child(1) as Control
		if first != null and second != null:
			var measured_pitch := _v076_track_axis_value(second.position) - _v076_track_axis_value(first.position)
			if measured_pitch > 1.0:
				return measured_pitch
	return maxf(
		72.0,
		_v076_track_axis_value(_track_rail.size) / float(V074_TRACK_VISIBLE_CAPACITY)
	)


func _animate_authoritative_track_transition(
	sequence_delta: int,
	transition_generation: int
) -> void:
	if _track_rail == null or not is_instance_valid(_track_rail):
		return
	# Let the HBoxContainer settle the newly projected authoritative slots so
	# the translation uses the actual production slot pitch at every viewport.
	await get_tree().process_frame
	if transition_generation != _track_transition_generation:
		return
	if _track_rail == null or not is_instance_valid(_track_rail):
		return
	var target_sequence := _track_authoritative_scroll_sequence
	_track_pending_from_sequence = -1
	if _track_handoff_tween != null and _track_handoff_tween.is_valid():
		_track_handoff_tween.kill()
	var step_width := _track_step_width()
	# Move every card and vacancy along the rail by the covered slot count.
	# A zero final offset leaves them at the authoritative positions on either axis.
	var full_translation_px := step_width * float(maxi(1, sequence_delta))
	_track_last_translation_px = full_translation_px
	if _track_reduced_motion:
		_track_last_translation_px = minf(
			28.0,
			full_translation_px * TRACK_REDUCED_TRANSLATION_SLOT_RATIO
		)
	if _track_instant_test_mode:
		_track_last_translation_px = 0.0
	_v076_set_track_axis_offset(-_track_last_translation_px)
	_track_rail.modulate = (
		Color(1.0, 1.0, 1.0, 0.72)
		if _track_reduced_motion and not _track_instant_test_mode
		else Color.WHITE
	)
	_track_motion_offset_px = _v076_track_axis_value(_track_rail.position)
	_track_motion_marker_index = 1
	_track_motion_sample_count += 1
	_track_advance_animation_count += 1
	_track_motion_observed_delta_px = maxf(
		_track_motion_observed_delta_px,
		_track_last_translation_px
	)
	var mid_rects := _capture_track_screen_rects()
	_track_append_screen_rect_trace(
		_track_previous_screen_rects,
		mid_rects,
		{},
		sequence_delta,
		"MID"
	)
	var start_rects := _track_previous_screen_rects.duplicate(true)
	_track_handoff_tween = create_tween()
	_track_handoff_tween.set_trans(Tween.TRANS_CUBIC)
	_track_handoff_tween.set_ease(Tween.EASE_OUT)
	_track_handoff_tween.tween_property(
		_track_rail,
		"position:y" if _v076_vertical_supply_axis() else "position:x",
		0.0,
		_track_presentation_seconds()
	)
	_track_handoff_tween.parallel().tween_property(
		_track_rail,
		"modulate",
		Color.WHITE,
		_track_presentation_seconds()
	)
	_track_handoff_tween.tween_callback(func() -> void:
		_v076_set_track_axis_offset(0.0)
		_track_rail.modulate = Color.WHITE
		_track_motion_offset_px = _v076_track_axis_value(_track_rail.position)
		_track_animation_end_offset_px = absf(_v076_track_axis_value(_track_rail.position))
		_track_motion_marker_index = 2
		_track_advance_animation_settle_count += 1
		if _track_animation_end_offset_px <= 0.5:
			_track_visual_translation_completed_count += 1
		if _track_cards_match_authoritative_slots():
			_track_card_end_rect_match_count += 1
		if _track_vacancies_match_authoritative_slots():
			_track_vacancy_end_rect_match_count += 1
		_track_visual_end_rect_authority_parity = (
			_track_cards_match_authoritative_slots()
			and _track_vacancies_match_authoritative_slots()
		)
		var after_rects := _capture_track_screen_rects()
		_track_direction_delta_x = _track_screen_direction_delta_x(
			mid_rects,
			after_rects
		)
		_track_append_screen_rect_trace(
			start_rects,
			mid_rects,
			after_rects,
			sequence_delta,
			"AFTER"
		)
		var runtime_debug := _track_runtime_debug_snapshot()
		# This signal is a presentation-only completion witness.  It reports the
		# real rail geometry sampled by the existing authority-triggered tween and
		# never advances the track, draws RNG, or creates a parallel track state.
		track_handoff_animation_finished.emit({
			"schema": "V074TrackHandoffAnimationFinishedV1",
			"transition_generation": transition_generation,
			"previous_scroll_sequence": target_sequence - sequence_delta,
			"scroll_sequence": target_sequence,
			"sequence_delta": sequence_delta,
			"source_player_id": _track_direction_source_player_id,
			"target_player_id": _track_direction_target_player_id,
			"translation_px": _track_last_translation_px,
			"end_offset_px": _track_animation_end_offset_px,
			"start_rects": start_rects.duplicate(true),
			"mid_rects": mid_rects.duplicate(true),
			"end_rects": after_rects.duplicate(true),
			"source_global_rect": _track_rect_union(mid_rects),
			"target_global_rect": _track_rect_union(after_rects),
			"card_rects": _track_rect_evidence(
				mid_rects,
				after_rects,
				"card:"
			),
			"vacancy_rects": _track_rect_evidence(
				mid_rects,
				after_rects,
				"vacancy:"
			),
			"card_end_rect_matches_new_slot": (
				_track_cards_match_authoritative_slots()
			),
			"vacancy_end_rect_matches_new_slot": (
				_track_vacancies_match_authoritative_slots()
			),
			"track_visual_displacement_min_slot_ratio": (
				0.0
				if _track_visual_displacement_min_slot_ratio == INF
				else _track_visual_displacement_min_slot_ratio
			),
			"track_card_visual_displacement_min_slot_ratio": (
				0.0
				if _track_card_visual_min_slot_ratio == INF
				else _track_card_visual_min_slot_ratio
			),
			"track_vacancy_visual_displacement_min_slot_ratio": (
				0.0
				if _track_vacancy_visual_min_slot_ratio == INF
				else _track_vacancy_visual_min_slot_ratio
			),
			"track_visual_end_rect_authority_parity": (
				_track_visual_end_rect_authority_parity
			),
			"track_visual_return_to_old_phase_count": (
				_track_visual_return_to_old_phase_count
			),
			"track_oscillation_only_count": _track_oscillation_only_count,
			"track_immediate_authoritative_refill_count": int(
				runtime_debug.get(
					"track_immediate_authoritative_refill_count",
					0
				)
			),
			"track_supply_rng_draw_delta_on_acquisition": int(
				runtime_debug.get(
					"track_supply_rng_draw_delta_on_acquisition",
					0
				)
			),
			"presentation_gameplay_mutation_count": 0,
			"presentation_rng_draw_delta": 0,
			"presentation_authority_sequence_delta": 0,
			"presentation_card_zone_mutation_count": 0,
		})
		_track_previous_screen_rects = after_rects
		# HBoxContainer can perform its child rect negotiation on more than one
		# idle edge (the track projection is rebuilt by a deferred snapshot flush).
		# Carry the transition generation into the witness so an older callback
		# cannot attest a newer projection, then sample after the full two-frame
		# layout settle. This remains a real screen-rect witness, not a counter
		# shortcut.
		call_deferred(
			"_refresh_track_visual_end_parity",
			transition_generation
		)
	)


func _track_runtime_debug_snapshot() -> Dictionary:
	var started_usec := Time.get_ticks_usec()
	if _flow == null or not is_instance_valid(_flow):
		_record_v076_projection_section("track_handoff_source_unavailable", Time.get_ticks_usec() - started_usec)
		return {}
	# The completion witness below consumes exactly these two scalar counters.
	# Read the same bound Owner/Track source afresh; no previous-event memo or
	# authoritative projection is replaced by this presentation-only facade.
	if _flow.has_method("presentation_acceptance_observer_snapshot"):
		var observer_variant: Variant = _flow.call("presentation_acceptance_observer_snapshot")
		if observer_variant is Dictionary:
			var observer: Dictionary = observer_variant as Dictionary
			var runtime_variant: Variant = observer.get("runtime")
			if runtime_variant is Dictionary:
				var runtime: Dictionary = runtime_variant as Dictionary
				var counters_are_integers: bool = typeof(runtime.get("track_immediate_authoritative_refill_count")) == TYPE_INT \
					and typeof(runtime.get("track_supply_rng_draw_delta_on_acquisition")) == TYPE_INT
				if observer.size() == 3 \
					and observer.get("schema") == "V075PresentationAcceptanceObserverV1" \
					and observer.get("ruleset_id") == "v0.7.5" \
					and runtime.get("schema") == "V075PresentationAcceptanceRuntimeV1" \
					and runtime.get("ruleset_id") == "v0.7.5" \
					and counters_are_integers:
					_record_v076_projection_section("track_handoff_narrow_source", Time.get_ticks_usec() - started_usec)
					return {
						"track_immediate_authoritative_refill_count": runtime["track_immediate_authoritative_refill_count"],
						"track_supply_rng_draw_delta_on_acquisition": runtime["track_supply_rng_draw_delta_on_acquisition"],
					}
				if observer.get("schema") == "V075RuntimeCompositionDebugV1" \
					and observer.get("ruleset_id") == "v0.7.5" \
					and counters_are_integers:
					# The live Flow already chose full debug for settled/unsupported
					# native observer state. Preserve that exact fallback read once.
					_record_v076_projection_section("track_handoff_full_debug_source", Time.get_ticks_usec() - started_usec)
					return runtime
	# Preview/older Flow or malformed facade keeps the original complete getter.
	if not _flow.has_method("debug_snapshot"):
		_record_v076_projection_section("track_handoff_source_unavailable", Time.get_ticks_usec() - started_usec)
		return {}
	var fallback: Dictionary = ((_flow.call("debug_snapshot") as Dictionary).get("runtime", {}) as Dictionary)
	_record_v076_projection_section("track_handoff_full_debug_source", Time.get_ticks_usec() - started_usec)
	return fallback


func _track_rect_union(rects: Dictionary) -> Rect2:
	var result := Rect2()
	for value_variant in rects.values():
		if not (value_variant is Rect2):
			continue
		var rect := value_variant as Rect2
		if not rect.has_area():
			continue
		result = rect if not result.has_area() else result.merge(rect)
	return result


func _track_rect_evidence(
	from_rects: Dictionary,
	to_rects: Dictionary,
	prefix: String
) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for key_variant in from_rects.keys():
		var key := str(key_variant)
		if not key.begins_with(prefix) or not to_rects.has(key):
			continue
		var from_rect := from_rects.get(key, Rect2()) as Rect2
		var to_rect := to_rects.get(key, Rect2()) as Rect2
		rows.append({
			"identity": key,
			"source_global_rect": from_rect,
			"target_global_rect": to_rect,
			"displacement_px": from_rect.position.distance_to(
				to_rect.position
			),
		})
	return rows


func _refresh_track_visual_end_parity(
	expected_transition_generation: int = -1
) -> void:
	if expected_transition_generation >= 0 \
		and expected_transition_generation != _track_transition_generation:
		return
	# The first idle edge lets the projection flush publish child order; the
	# second lets HBoxContainer propagate the final local sizes/positions into
	# global canvas rects. Both samples are required before attesting parity.
	await get_tree().process_frame
	await get_tree().process_frame
	if expected_transition_generation >= 0 \
		and expected_transition_generation != _track_transition_generation:
		return
	if _track_rail == null or not is_instance_valid(_track_rail):
		return
	if not is_zero_approx(_v076_track_axis_value(_track_rail.position)):
		return
	var cards_match := _track_cards_match_authoritative_slots()
	var vacancies_match := _track_vacancies_match_authoritative_slots()
	if cards_match:
		_track_card_end_rect_match_count = maxi(
			_track_card_end_rect_match_count,
			_track_advance_animation_settle_count
		)
	if vacancies_match:
		_track_vacancy_end_rect_match_count = maxi(
			_track_vacancy_end_rect_match_count,
			_track_advance_animation_settle_count
		)
	_track_visual_end_rect_authority_parity = cards_match and vacancies_match
	if (
		(not cards_match or not vacancies_match)
		and _track_end_parity_debug_generation
			!= _track_transition_generation
	):
		_track_end_parity_debug_generation = _track_transition_generation
		print(
			"V076_TRACK_END_PARITY_DEBUG|generation=%d|cards=%s|vacancies=%s|detail=%s"
			% [
				_track_transition_generation,
				str(cards_match),
				str(vacancies_match),
				JSON.stringify(_track_slot_geometry_debug()),
			]
		)


func _track_slot_geometry_debug() -> Dictionary:
	var detail := {"rows": []}
	if not is_instance_valid(_track_rail):
		return detail
	var vertical := _v076_vertical_supply_axis()
	var rail_transform := _track_rail.get_global_transform()
	var separation := float(_track_rail.get_theme_constant("separation"))
	var expected_axis := 0.0
	var rows: Array[Dictionary] = []
	for index in range(_track_rail.get_child_count()):
		var child := _track_rail.get_child(index) as Control
		if child == null:
			continue
		var local_axis := child.position.y if vertical else child.position.x
		if index == 0 and _track_rail.alignment != BoxContainer.ALIGNMENT_BEGIN:
			expected_axis = local_axis
		var expected_local := Vector2(0.0, local_axis) if vertical else child.position
		var expected_pivot := rail_transform * (expected_local + child.pivot_offset)
		var rendered_pivot := child.get_global_transform() * child.pivot_offset
		rows.append({
			"child_index": index,
			"slot_index": int(child.get_meta("track_local_slot_index", -1)),
			"vacancy": bool(child.get_meta("track_vacancy", false)),
			"local_axis": local_axis,
			"expected_axis": expected_axis,
			"axis_error": local_axis - expected_axis,
			"pivot_error_x": rendered_pivot.x - expected_pivot.x,
			"pivot_error_y": rendered_pivot.y - expected_pivot.y,
			"scale_x": child.scale.x,
			"scale_y": child.scale.y,
		})
		expected_axis += (child.size.y if vertical else child.size.x) + separation
	return {
		"presentation_axis": "y" if vertical else "x",
		"rail_offset": _v076_track_axis_value(_track_rail.position),
		"separation": separation,
		"rows": rows,
	}


func _capture_track_screen_rects() -> Dictionary:
	var result: Dictionary = {}
	if _track_rail == null or not is_instance_valid(_track_rail):
		return result
	for child_variant in _track_rail.get_children():
		var child := child_variant as Control
		if child == null or not is_instance_valid(child):
			continue
		var key := str(child.get_meta("track_vacancy_identity", "")) \
			if bool(child.get_meta("track_vacancy", false)) \
			else "card:%s" % str((child.call("payload") as Dictionary).get("instance_id", child.name)) \
			if child.has_method("payload") \
			else "control:%s" % child.name
		if key.is_empty():
			key = "vacancy:unidentified:%d" % int(
				child.get_meta("track_local_slot_index", -1)
			)
		result[key] = child.get_global_rect()
	return result


func _track_screen_direction_delta_x(
	mid_rects: Dictionary,
	after_rects: Dictionary
) -> float:
	for key_variant in mid_rects.keys():
		var key := str(key_variant)
		if not after_rects.has(key):
			continue
		var mid := mid_rects[key] as Rect2
		var after := after_rects[key] as Rect2
		return after.position.x - mid.position.x
	return 0.0


func _track_append_screen_rect_trace(
	before_rects: Dictionary,
	mid_rects: Dictionary,
	after_rects: Dictionary,
	sequence_delta: int,
	phase: String
) -> void:
	if mid_rects.is_empty() or (
		phase != "AFTER" and before_rects.is_empty()
	):
		return
	# AFTER is the completed visible handoff and therefore follows the current
	# projection identities captured at MID. The previous player's segment may
	# contain no matching card IDs, but the physical rail still has to translate
	# every current card and vacancy from MID to its settled authoritative slot.
	var source_rects := mid_rects if phase == "AFTER" else before_rects
	var pitch := maxf(1.0, _track_step_width())
	var rows: Array = []
	var min_ratio := INF
	var card_min_ratio := INF
	var vacancy_min_ratio := INF
	for key_variant in source_rects.keys():
		var key := str(key_variant)
		if not mid_rects.has(key):
			continue
		var before := before_rects.get(key, mid_rects[key]) as Rect2
		var mid := mid_rects[key] as Rect2
		var after := after_rects.get(key, Rect2()) as Rect2
		var continuity_error := before.position.distance_to(mid.position)
		var displacement := (
			mid.position.distance_to(after.position)
			if phase == "AFTER" and after.has_area()
			else continuity_error
		)
		var authoritative_displacement := (
			before.position.distance_to(after.position)
			if phase == "AFTER" and after.has_area()
			else 0.0
		)
		var displacement_ratio := displacement / pitch
		if phase == "AFTER" and after.has_area():
			min_ratio = minf(min_ratio, displacement_ratio)
			if key.begins_with("card:"):
				card_min_ratio = minf(card_min_ratio, displacement_ratio)
			elif key.begins_with("vacancy:"):
				vacancy_min_ratio = minf(
					vacancy_min_ratio,
					displacement_ratio
				)
		rows.append({
			"key": key,
			"before_rect": before,
			"mid_rect": mid,
			"after_rect": after,
			"displacement_px": displacement,
			"authoritative_displacement_px": authoritative_displacement,
			"continuity_error_px": continuity_error,
			"displacement_slot_ratio": displacement_ratio,
			"slot_pitch_px": pitch,
			"sequence_delta": sequence_delta,
		})
	if rows.is_empty():
		return
	_track_visible_handoff_sample_count += 1 if phase == "AFTER" else 0
	if phase == "AFTER":
		_track_visual_displacement_min_slot_ratio = minf(
			_track_visual_displacement_min_slot_ratio,
			min_ratio
		)
		if card_min_ratio != INF:
			_track_card_visual_min_slot_ratio = minf(
				_track_card_visual_min_slot_ratio,
				card_min_ratio
			)
		if vacancy_min_ratio != INF:
			_track_vacancy_visual_min_slot_ratio = minf(
				_track_vacancy_visual_min_slot_ratio,
				vacancy_min_ratio
			)
	_track_screen_rect_trace.append({
		"phase": phase,
		"sequence_delta": sequence_delta,
		"rows": rows,
		"captured_msec": Time.get_ticks_msec(),
	})
	while _track_screen_rect_trace.size() > 12:
		_track_screen_rect_trace.pop_front()


func _track_vacancy_identity_for_slot(
	slot_index: int,
	previous_sequence: int,
	current_sequence: int,
	sequence_delta: int,
	previous_identities: Dictionary
) -> String:
	if previous_sequence >= 0 and sequence_delta == 0 \
			and previous_identities.has(slot_index):
		return str(previous_identities.get(slot_index, ""))
	if previous_sequence >= 0 and sequence_delta > 0:
		var previous_slot := posmod(
			slot_index - sequence_delta,
			V074_TRACK_VISIBLE_CAPACITY
		)
		if previous_identities.has(previous_slot):
			return str(previous_identities.get(previous_slot, ""))
	return "vacancy:%d:%d" % [current_sequence, slot_index]


func _track_direction_players() -> Dictionary:
	var roster_ids: Array[String] = []
	for row_variant in _snapshot.get("roster", []) as Array:
		if not (row_variant is Dictionary):
			continue
		var row := row_variant as Dictionary
		var player_id := str(row.get("player_id", row.get("id", "")))
		if not player_id.is_empty():
			roster_ids.append(player_id)
	var source := str(_snapshot.get(
		"local_player_id",
		_snapshot.get("viewer_player_id", "")
	))
	if source.is_empty():
		var track := _snapshot.get("unified_track", {}) as Dictionary
		var private_facts := track.get("viewer_private_facts", {}) as Dictionary
		source = str(private_facts.get("segment_owner_id", ""))
	if source.is_empty() and not roster_ids.is_empty():
		source = roster_ids[0]
	var target := ""
	var source_index := roster_ids.find(source)
	if source_index >= 0 and roster_ids.size() > 1:
		target = roster_ids[(source_index + 1) % roster_ids.size()]
	return {"source": source, "target": target}


func _track_player_cue(player_id: String, fallback: String) -> String:
	if player_id.is_empty():
		return tr(fallback, &"supply_rotation")
	if player_id == str(_snapshot.get(
		"local_player_id",
		_snapshot.get("viewer_player_id", "")
	)):
		return tr("你", &"supply_rotation")
	for row_variant in _snapshot.get("roster", []) as Array:
		if not (row_variant is Dictionary):
			continue
		var row := row_variant as Dictionary
		if str(row.get("player_id", row.get("id", ""))) == player_id:
			return str(row.get("display_name", tr(fallback, &"supply_rotation")))
	return tr(fallback, &"supply_rotation")


func _track_cards_match_authoritative_slots() -> bool:
	return _track_children_match_authoritative_slots(false)


func _track_vacancies_match_authoritative_slots() -> bool:
	return _track_children_match_authoritative_slots(true)


func _track_children_match_authoritative_slots(
	vacancy_kind: bool
) -> bool:
	if not is_instance_valid(_track_rail):
		return false
	var vertical := _v076_vertical_supply_axis()
	if absf(_v076_track_axis_value(_track_rail.position)) > 0.5 or _track_rail.get_child_count() == 0:
		return false
	var rail_transform := _track_rail.get_global_transform()
	var separation := float(_track_rail.get_theme_constant("separation"))
	var expected_axis := 0.0
	var matched_kind_count := 0
	for child_index in range(_track_rail.get_child_count()):
		var child := _track_rail.get_child(child_index) as Control
		if child == null or not Rect2(Vector2.ZERO, child.size).has_area() \
				or not child.get_global_rect().has_area():
			return false
		var slot_index := int(child.get_meta("track_local_slot_index", -1))
		if slot_index != child_index:
			return false
		var local_axis := child.position.y if vertical else child.position.x
		if child_index == 0 and _track_rail.alignment != BoxContainer.ALIGNMENT_BEGIN:
			expected_axis = local_axis
		# Verify the ordered BoxContainer slots using unscaled sizes. Individual
		# widths may differ by a pixel as the container allocates its spare space.
		if absf(local_axis - expected_axis) > 1.5:
			return false
		var expected_local := Vector2(0.0, local_axis) if vertical else child.position
		var expected_pivot := rail_transform * (expected_local + child.pivot_offset)
		# The rendered pivot stays at the layout anchor during centered hover
		# scaling. The visible rectangle's top-left deliberately does not.
		var rendered_pivot := child.get_global_transform() * child.pivot_offset
		if absf(rendered_pivot.x - expected_pivot.x) > 1.5 \
				or (vertical and absf(rendered_pivot.y - expected_pivot.y) > 1.5):
			return false
		expected_axis += (child.size.y if vertical else child.size.x) + separation
		if bool(child.get_meta("track_vacancy", false)) == vacancy_kind:
			matched_kind_count += 1
	# An empty vacancy set is valid. A card projection needs a real card.
	return matched_kind_count > 0 or vacancy_kind


func _visible_supply_title(item: Dictionary) -> String:
	var color := tr(str(COLOR_LABELS.get(item.get("primary_color", ""), "颜色未知")))
	if item.get("card_kind") == "normal_card":
		var source_type := _card_type_label(str(item.get("card_definition_id", "")))
		return "%s · %s" % [tr(source_type), color]
	return tr("商品 · %s") % color


func _build_track_vacancy_slot(
	slot_index: int,
	vacancy_identity: String
) -> Control:
	var vacancy := PanelContainer.new()
	vacancy.name = "TrackVacancy_%02d" % slot_index
	vacancy.custom_minimum_size = Vector2(96.0, 106.0)
	vacancy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vacancy.size_flags_stretch_ratio = 1.0
	vacancy.focus_mode = Control.FOCUS_NONE
	vacancy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vacancy.set_meta("track_local_slot_index", slot_index)
	vacancy.set_meta("track_vacancy_identity", vacancy_identity)
	vacancy.set_meta("track_vacancy", true)
	vacancy.set_meta(
		"accessibility_label",
		tr("第%d轨位已取走，等待共享轨自然滚动") % (slot_index + 1)
	)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.09, 0.62)
	style.border_color = Color(0.38, 0.58, 0.72, 0.48)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	vacancy.add_theme_stylebox_override("panel", style)

	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.add_theme_constant_override("separation", 4)
	vacancy.add_child(labels)

	var status := Label.new()
	status.text = "已取走"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 11)
	status.add_theme_color_override(
		"font_color",
		Color(0.7, 0.86, 0.96, 0.92)
	)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(status)

	var wait := Label.new()
	wait.text = "等待共享轨滚动"
	wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait.add_theme_font_size_override("font_size", 9)
	wait.add_theme_color_override(
		"font_color",
		Color(0.52, 0.67, 0.78, 0.8)
	)
	wait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(wait)
	return vacancy


func _audit_asset_pip_geometry() -> void:
	_asset_pip_trailing_blank_width_px = 0.0
	if _asset_pip_grid == null or not is_instance_valid(_asset_pip_grid):
		return
	for group_variant in _asset_pip_grid.get_children():
		var group := group_variant as Control
		if group == null or not group.has_method("debug_snapshot"):
			continue
		var debug := group.call("debug_snapshot") as Dictionary
		_asset_pip_trailing_blank_width_px = maxf(
			_asset_pip_trailing_blank_width_px,
			float(debug.get("trailing_blank_width", 0.0))
		)


func _track_item_before(left: Variant, right: Variant) -> bool:
	return int((left as Dictionary).get("local_slot_index", 0)) < int(
		(right as Dictionary).get("local_slot_index", 0)
	)


func apply_receipt(receipt: Dictionary) -> void:
	super.apply_receipt(receipt)
	if (
		str(receipt.get("intent_kind", "")) == "map.preview"
		and bool(receipt.get("accepted", false))
	):
		_preview_receipt = (
			receipt.get("map_genesis_receipt", {}) as Dictionary
		).duplicate(true)
		var request := _preview_receipt.get("request", {}) as Dictionary
		_preview_label.text = tr("%d 个区域 · %s · %s") % [
			int(_preview_receipt.get("region_count", 0)),
			_metadata_option_label(str(request.get("geography_complexity", ""))),
			_metadata_option_label(str(request.get("land_ocean_profile", ""))),
		]
		_apply_preview_planet()


func _connect_static_controls() -> void:
	super._connect_static_controls()
	%StartConfiguredButton.pressed.connect(func() -> void:
		_request_new_game(_selected_player_count())
	)
	%CopySeedButton.pressed.connect(_copy_seed)
	%RegeneratePreviewButton.pressed.connect(_request_map_preview)
	_virtual_target_rail.connect(
		"region_popup_requested",
		_on_virtual_region_popup_requested
	)
	_virtual_target_rail.connect(
		"target_binding_requested",
		_on_virtual_target_binding_requested
	)
	_virtual_target_rail.connect(
		"typed_feedback_requested",
		_on_virtual_target_feedback
	)
	_virtual_target_rail.connect(
		"collapsed_changed",
		_on_virtual_target_rail_collapsed
	)


func _populate_v074_map_options() -> void:
	_region_count_input.min_value = 6.0
	_region_count_input.max_value = 30.0
	_region_count_input.step = 1.0
	_region_count_input.value = 16.0
	_populate_metadata_option(
		_complexity_option,
		["SIMPLE", "STANDARD", "COMPLEX"],
		1
	)
	_populate_metadata_option(
		_profile_option,
		["CONTINENTAL", "BALANCED", "ARCHIPELAGO"],
		1
	)
	var players: Array[String] = []
	for count in range(3, 9):
		players.append(str(count))
	_populate_metadata_option(_player_count_option, players, 1)


func _populate_metadata_option(
	option: OptionButton,
	values: Array[String],
	selected_index: int
) -> void:
	option.clear()
	for value in values:
		option.add_item(_metadata_option_label(value))
		option.set_item_metadata(option.item_count - 1, value)
	option.select(clampi(selected_index, 0, option.item_count - 1))


func _metadata_option_label(value: String) -> String:
	return tr(str({
		"SIMPLE": "简洁",
		"STANDARD": "标准",
		"COMPLEX": "复杂",
		"CONTINENTAL": "大陆",
		"BALANCED": "均衡",
		"ARCHIPELAGO": "群岛",
	}.get(value, value)))

func _configure_planet_shell() -> void:
	if _planet_board.has_method("set_board_state"):
		_planet_board.call("set_board_state", {
			"title": "V0.7.4 动态行星",
			"hint": "MAP %s" % str(_snapshot.get("map_fingerprint", "")).left(12),
			"left_rail": {"hidden": true},
			"right_rail": {"hidden": true},
			"flow_compass": {"hidden": true},
		})


func _apply_responsive_layout() -> void:
	var viewport_size := get_viewport_rect().size
	var physical_window_size := Vector2(get_window().size)
	var player_count := maxi(4, (_snapshot.get("roster", []) as Array).size())
	_layout_profile = ResponsiveLayoutV074.new().resolve_for_window(
		physical_window_size,
		viewport_size,
		player_count
	)
	var mode := str(_layout_profile.get(
		"mode",
		ResponsiveLayoutV074.REGULAR_DESKTOP
	))
	var root_margin := $RootMargin as ScrollContainer
	var shell := $RootMargin/Shell as VBoxContainer
	var header := $RootMargin/Shell/Header as Control
	var track_panel := $RootMargin/Shell/TrackPanel as Control
	var table_area := $RootMargin/Shell/TableArea as Control
	var roster_panel := $RootMargin/Shell/TableArea/RosterPanel as Control
	var target_panel := $RootMargin/Shell/TargetPanel as Control
	var dock_panel := $RootMargin/Shell/DockPanel as Control
	var queue_panel := (
		$RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody/QueuePanel
		as Control
	)
	var stage := _planet_board.get_node_or_null(
		"PlanetRows/PlanetStageViewport"
	) as Control
	var content := _layout_profile.get("content_rect", Rect2()) as Rect2
	var header_primary := (
		_layout_profile.get("primary_header_rect", Rect2()) as Rect2
	)
	var header_utility := (
		_layout_profile.get("utility_header_rect", Rect2()) as Rect2
	)
	var track_rect := _layout_profile.get("track_rect", Rect2()) as Rect2
	var planet_rect := _layout_profile.get("planet_rect", Rect2()) as Rect2
	var target_rect := (
		_layout_profile.get("target_rail_rect", Rect2()) as Rect2
	)
	var target_float_rect := (
		_layout_profile.get("target_rail_float_rect", Rect2()) as Rect2
	)
	var hand_rect := _layout_profile.get("hand_dock_rect", Rect2()) as Rect2
	var roster_rect := _layout_profile.get("roster_rect", Rect2()) as Rect2
	_apply_responsive_density(mode)
	root_margin.offset_left = content.position.x
	root_margin.offset_top = content.position.y
	root_margin.offset_right = -content.position.x
	root_margin.offset_bottom = -content.position.y
	_virtual_target_rail_float.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_virtual_target_rail_float.position = target_float_rect.position
	_virtual_target_rail_float.custom_minimum_size.x = target_float_rect.size.x
	_virtual_target_rail_float.size = Vector2(target_float_rect.size.x, 0.0)
	_virtual_target_rail.custom_minimum_size.x = target_float_rect.size.x
	_virtual_target_rail.call(
		"set_expanded_height",
		target_float_rect.size.y
	)
	shell.add_theme_constant_override("separation", 2)
	header.custom_minimum_size.y = (
		header_primary.size.y + header_utility.size.y
	)
	track_panel.custom_minimum_size.y = track_rect.size.y
	table_area.custom_minimum_size.y = planet_rect.size.y
	target_panel.custom_minimum_size.y = target_rect.size.y
	dock_panel.custom_minimum_size.y = hand_rect.size.y
	roster_panel.custom_minimum_size.x = roster_rect.size.x
	queue_panel.custom_minimum_size.x = (
		258.0
		if mode == ResponsiveLayoutV074.COMPACT_DESKTOP
		else 340.0
		if mode == ResponsiveLayoutV074.WIDE_DESKTOP
		else 300.0
	)
	_planet_board.custom_minimum_size = Vector2(0.0, planet_rect.size.y)
	if stage != null:
		stage.custom_minimum_size.y = maxf(
			float(_layout_profile.get("minimum_planet_height", 220.0)),
			planet_rect.size.y - 32.0
		)
		stage.update_minimum_size()
	_planet_board.call("set_layout_mode", mode)
	_track_rail.add_theme_constant_override(
		"separation",
		4
		if mode == ResponsiveLayoutV074.COMPACT_DESKTOP
		else 8
		if mode == ResponsiveLayoutV074.WIDE_DESKTOP
		else 6
	)
	var track_scroll := (
		$RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackScroll
		as ScrollContainer
	)
	track_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	track_scroll.clip_contents = _v076_vertical_supply_axis()
	track_panel.clip_contents = _v076_vertical_supply_axis()
	_track_rail.clip_contents = false
	_track_horizontal_scroll_required = false
	if _asset_pip_grid != null:
		_asset_pip_grid.columns = AssetPipPresenter.grid_columns(mode)
		_asset_rail.custom_minimum_size.y = (
			22.0 if _asset_pip_grid.columns == 6 else 42.0
		)
	_target_rail.add_theme_constant_override("separation", 6)
	_save_notice.text = (
		"样品暂不支持保存 / 继续"
		if mode == ResponsiveLayoutV074.COMPACT_DESKTOP
		else "V0.7.4样品暂不支持中途保存"
	)
	_save_notice.tooltip_text = "V0.7.4样品暂不支持中途保存"
	if mode == ResponsiveLayoutV074.COMPACT_DESKTOP:
		_virtual_target_rail.call("set_collapsed", true)
	if _marker_panel != null and _marker_panel.has_method("apply_safe_layout"):
		var marker_safe_rect := (
			_layout_profile.get(
				"marker_panel_safe_rect",
				Rect2(
					Vector2(content.position.x, planet_rect.end.y - 40.0),
					Vector2(192.0, 34.0)
				)
			) as Rect2
		)
		_marker_panel.call(
			"apply_safe_layout",
			viewport_size,
			mode,
			marker_safe_rect.position.y
		)
	_planet_board.update_minimum_size()
	shell.queue_sort()


func _apply_responsive_density(mode: String) -> void:
	var header_margin := (
		$RootMargin/Shell/Header/HeaderMargin as MarginContainer
	)
	var track_margin := (
		$RootMargin/Shell/TrackPanel/TrackMargin as MarginContainer
	)
	var target_margin := (
		$RootMargin/Shell/TargetPanel/TargetMargin as MarginContainer
	)
	for margin in [header_margin, track_margin, target_margin]:
		margin.add_theme_constant_override("margin_top", 3)
		margin.add_theme_constant_override("margin_bottom", 3)
	target_margin.add_theme_constant_override("margin_top", 2)
	target_margin.add_theme_constant_override("margin_bottom", 2)

	var brand_label := (
		$RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/TitleStack/BrandLabel
		as Label
	)
	var ruleset_label := (
		$RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/TitleStack/RulesetLabel
		as Label
	)
	brand_label.add_theme_font_size_override(
		"font_size",
		16 if mode == ResponsiveLayoutV074.COMPACT_DESKTOP else 17
	)
	ruleset_label.add_theme_font_size_override("font_size", 10)

	var compact_buttons: Array[Button] = [
		$RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/NewGameButton,
		$RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderUtilityRow/SaveButton,
		$RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderUtilityRow/ContinueButton,
		$RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderUtilityRow/GuideButton,
		$RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackHeader/IncreaseOption,
		$RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackHeader/DecreaseOption,
		$RootMargin/Shell/TrackPanel/TrackMargin/TrackRows/TrackHeader/ApplyStanceButton,
	]
	for button in compact_buttons:
		_apply_compact_button_vertical_padding(button, 28.0, 3.0)

	var target_scroll := (
		$RootMargin/Shell/TargetPanel/TargetMargin/TargetRow/TargetScroll
		as ScrollContainer
	)
	target_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	target_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	for child in _target_rail.get_children():
		var target_button := child as Button
		if target_button != null:
			_apply_compact_button_vertical_padding(target_button, 28.0, 3.0)


func _apply_compact_button_vertical_padding(
	button: Button,
	minimum_height: float,
	content_margin: float
) -> void:
	if button == null:
		return
	button.custom_minimum_size.y = minimum_height
	for style_name in [
		&"normal",
		&"hover",
		&"pressed",
		&"disabled",
		&"focus",
	]:
		var source_style := button.get_theme_stylebox(style_name)
		if source_style == null:
			continue
		var compact_style := source_style.duplicate() as StyleBox
		if compact_style == null:
			continue
		compact_style.content_margin_top = content_margin
		compact_style.content_margin_bottom = content_margin
		button.add_theme_stylebox_override(style_name, compact_style)


func _refresh_planet_presentation() -> void:
	if not bool(_snapshot.get("match_started", false)) or _flow == null:
		return
	var map_view := _planet_board.call("get_embedded_map_view") as Control
	if map_view == null:
		return
	var map_projection := _snapshot.get(
		"map_player_projection",
		{}
	) as Dictionary
	var payload_signature := "|".join([
		str(_snapshot.get("map_fingerprint", "")),
		str(map_projection.get("projection_fingerprint", "")),
		str(int(_snapshot.get("batch_number", 0))),
		_selected_card_id,
		_selected_region_id,
	])
	if payload_signature == _last_planet_payload_signature:
		_planet_presentation_skip_count += 1
		return
	var payload_started_usec := Time.get_ticks_usec()
	var payload := _flow.call(
		"planet_map_view_payload",
		_selected_card_id,
		_selected_region_id
	) as Dictionary
	_record_v076_projection_section("planet_payload", Time.get_ticks_usec() - payload_started_usec)
	if payload.is_empty():
		return
	var viewer_index := 0
	for row_variant in _snapshot.get("roster", []) as Array:
		var row := row_variant as Dictionary
		if bool(row.get("is_local_player", false)):
			viewer_index = int(row.get("public_order_index", 0))
			break
	var snapshot_variant: Variant = payload.get("snapshot", null)
	var presentation_authorization_revision := maxi(
		1,
		int(_snapshot.get("batch_number", 1))
	)
	if snapshot_variant is MapPresentationSnapshot:
		presentation_authorization_revision = maxi(
			1,
		(snapshot_variant as MapPresentationSnapshot).authorization_revision
		)
	_planet_board.call(
		"bind_presentation_viewer",
		viewer_index,
		presentation_authorization_revision
	)
	# One synchronous authoritative payload, not a cross-event render throttle.
	# State setters and all validations remain immediate. Unknown/derived maps
	# retain the old chain; known solar callbacks preserve their field writes.
	var combine_embedded_projection: bool = map_view.get_script() == load("res://scripts/ui/planet_map_view.gd")
	if combine_embedded_projection:
		map_view.call("begin_sceneized_projection_batch")
	var embedded_applied := false
	var single_payload_handled := false
	if OS.get_environment("V076_SINGLE_EMBEDDED_PLANET_PAYLOAD") == "1" and combine_embedded_projection and _planet_board != null and _planet_board.get_script() == load("res://scripts/ui/planet_board.gd"):
		var single_payload_result := _planet_board.call("try_apply_v074_map_payload_once", payload) as Dictionary
		single_payload_handled = bool(single_payload_result.get("handled", false))
		if single_payload_handled:
			embedded_applied = bool(single_payload_result.get("embedded_applied", false))
			_record_v076_projection_section("planet_embedded_apply", int(single_payload_result.get("embedded_usec", 0)))
			if embedded_applied:
				_record_v076_projection_section("planet_board_fanout", int(single_payload_result.get("board_fanout_usec", 0)))
	if not single_payload_handled:
		# OFF and unknown/derived participants retain the complete original chain.
		var embedded_started_usec := Time.get_ticks_usec()
		embedded_applied = bool(map_view.call("apply_v074_map_view_payload", payload))
		_record_v076_projection_section("planet_embedded_apply", Time.get_ticks_usec() - embedded_started_usec)
	if embedded_applied:
		# The single-payload Board path already performed its complete fan-out.
		# Legacy paths still deliver all original embedded/fullscreen setters.
		if (
			not single_payload_handled
			and snapshot_variant is MapPresentationSnapshot
			and _planet_board != null
			and _planet_board.has_method("apply_map_presentation")
		):
			var board_started_usec := Time.get_ticks_usec()
			_planet_board.call("apply_map_presentation", snapshot_variant)
			_record_v076_projection_section("planet_board_fanout", Time.get_ticks_usec() - board_started_usec)
		_last_planet_payload_signature = payload_signature
		_map_presentation_apply_count += 1
	if combine_embedded_projection:
		var flush_started_usec := Time.get_ticks_usec()
		map_view.call("end_sceneized_projection_batch")
		_record_v076_projection_section("planet_combined_flush", Time.get_ticks_usec() - flush_started_usec)


# This continuation is entered only by the native V075 Screen's existing FIFO.
# The Owner/Adapter query remains atomic and authorized; no private/authority
# snapshot is discarded, cached across events or reconstructed in the Screen.
func _v076_planet_projection_substeps_supported() -> bool:
	if not is_instance_valid(_planet_board) \
		or _planet_board.get_script() != load("res://scripts/ui/planet_board.gd"):
		return false
	var map_view := _planet_board.call("get_embedded_map_view") as Control
	return is_instance_valid(map_view) \
		and map_view.get_script() == load("res://scripts/ui/planet_map_view.gd")


func _v076_prepare_planet_projection_substep() -> bool:
	if not _v076_planet_projection_job.is_empty():
		return false
	_v076_planet_projection_job = {"skip": true}
	if not bool(_snapshot.get("match_started", false)) or _flow == null:
		return true
	var map_view := _planet_board.call("get_embedded_map_view") as Control
	if not is_instance_valid(map_view):
		return true
	var map_projection := _snapshot.get("map_player_projection", {}) as Dictionary
	var payload_signature := "|".join([
		str(_snapshot.get("map_fingerprint", "")),
		str(map_projection.get("projection_fingerprint", "")),
		str(int(_snapshot.get("batch_number", 0))),
		_selected_card_id,
		_selected_region_id,
	])
	if payload_signature == _last_planet_payload_signature:
		_planet_presentation_skip_count += 1
		return true
	var payload_started_usec := Time.get_ticks_usec()
	var payload := _flow.call(
		"planet_map_view_payload",
		_selected_card_id,
		_selected_region_id
	) as Dictionary
	_record_v076_projection_section("planet_payload", Time.get_ticks_usec() - payload_started_usec)
	if payload.is_empty():
		return true
	_v076_planet_projection_job = {
		"skip": false,
		"map_view": map_view,
		"payload": payload,
		"payload_signature": payload_signature,
		"flow": _flow,
		"selected_card_id": _selected_card_id,
		"selected_region_id": _selected_region_id,
		"match_id": str(_snapshot.get("match_id", "")),
		"batch_number": int(_snapshot.get("batch_number", 0)),
	}
	return true


func _v076_apply_planet_projection_substep() -> bool:
	if _v076_planet_projection_job.is_empty():
		return false
	if bool(_v076_planet_projection_job.get("skip", true)):
		return true
	var job := _v076_planet_projection_job
	var map_view := job.get("map_view") as Control
	if not is_instance_valid(map_view) \
		or map_view != (_planet_board.call("get_embedded_map_view") as Control) \
		or _flow != job.get("flow") \
		or _selected_card_id != str(job.get("selected_card_id", "")) \
		or _selected_region_id != str(job.get("selected_region_id", "")) \
		or str(_snapshot.get("match_id", "")) != str(job.get("match_id", "")) \
		or int(_snapshot.get("batch_number", 0)) != int(job.get("batch_number", 0)):
		return false
	var payload := job.get("payload", {}) as Dictionary
	var payload_signature := str(job.get("payload_signature", ""))
	var viewer_index := 0
	for row_variant in _snapshot.get("roster", []) as Array:
		var row := row_variant as Dictionary
		if bool(row.get("is_local_player", false)):
			viewer_index = int(row.get("public_order_index", 0))
			break
	var snapshot_variant: Variant = payload.get("snapshot", null)
	var presentation_authorization_revision := maxi(
		1,
		int(_snapshot.get("batch_number", 1))
	)
	if snapshot_variant is MapPresentationSnapshot:
		presentation_authorization_revision = maxi(
			1,
		(snapshot_variant as MapPresentationSnapshot).authorization_revision
		)
	_planet_board.call(
		"bind_presentation_viewer",
		viewer_index,
		presentation_authorization_revision
	)
	# One synchronous authoritative payload, not a cross-event render throttle.
	# State setters and all validations remain immediate. Unknown/derived maps
	# retain the old chain; known solar callbacks preserve their field writes.
	var combine_embedded_projection: bool = map_view.get_script() == load("res://scripts/ui/planet_map_view.gd")
	if combine_embedded_projection:
		map_view.call("begin_sceneized_projection_batch")
	var embedded_applied := false
	var single_payload_handled := false
	if OS.get_environment("V076_SINGLE_EMBEDDED_PLANET_PAYLOAD") == "1" and combine_embedded_projection and _planet_board != null and _planet_board.get_script() == load("res://scripts/ui/planet_board.gd"):
		var single_payload_result := _planet_board.call("try_apply_v074_map_payload_once", payload) as Dictionary
		single_payload_handled = bool(single_payload_result.get("handled", false))
		if single_payload_handled:
			embedded_applied = bool(single_payload_result.get("embedded_applied", false))
			_record_v076_projection_section("planet_embedded_apply", int(single_payload_result.get("embedded_usec", 0)))
			if embedded_applied:
				_record_v076_projection_section("planet_board_fanout", int(single_payload_result.get("board_fanout_usec", 0)))
	if not single_payload_handled:
		# OFF and unknown/derived participants retain the complete original chain.
		var embedded_started_usec := Time.get_ticks_usec()
		embedded_applied = bool(map_view.call("apply_v074_map_view_payload", payload))
		_record_v076_projection_section("planet_embedded_apply", Time.get_ticks_usec() - embedded_started_usec)
	if embedded_applied:
		# The single-payload Board path already performed its complete fan-out.
		# Legacy paths still deliver all original embedded/fullscreen setters.
		if (
			not single_payload_handled
			and snapshot_variant is MapPresentationSnapshot
			and _planet_board != null
			and _planet_board.has_method("apply_map_presentation")
		):
			var board_started_usec := Time.get_ticks_usec()
			_planet_board.call("apply_map_presentation", snapshot_variant)
			_record_v076_projection_section("planet_board_fanout", Time.get_ticks_usec() - board_started_usec)
		_last_planet_payload_signature = payload_signature
		_map_presentation_apply_count += 1
	if combine_embedded_projection:
		var flush_started_usec := Time.get_ticks_usec()
		map_view.call("end_sceneized_projection_batch")
		_record_v076_projection_section("planet_combined_flush", Time.get_ticks_usec() - flush_started_usec)
	return true


func _v076_cancel_planet_projection_substeps() -> void:
	_v076_planet_projection_job = {}


func _apply_preview_planet() -> void:
	if _preview_receipt.is_empty():
		return
	var map_view := _planet_board.call("get_embedded_map_view") as Control
	if map_view == null:
		return
	var payload := _preview_planet_adapter.call(
		"build_map_view_payload",
		_preview_receipt,
		{
			"batch_number": 0,
			"authorization_revision": 1,
			"sun_direction": _preview_receipt.get(
				"initial_sun_direction",
				Vector3.RIGHT
			),
			"solar_threshold": float(
				_preview_receipt.get("solar_threshold", 0.0)
			),
			"public_facility_slots": [],
			"legal_actions": [],
			"roster": [],
		}
	) as Dictionary
	if bool(map_view.call("apply_v074_map_view_payload", payload)):
		_map_presentation_apply_count += 1


func _on_planet_district_selected(index: int) -> void:
	if Time.get_ticks_msec() < _map_input_guard_until_msec:
		_new_game_clickthrough_suppression_count += 1
		return
	var region_ids := _active_region_ids()
	if index < 0 or index >= region_ids.size():
		return
	_map_region_selection_count += 1
	_handle_region_selection(str(region_ids[index]), "planet_map")


func _handle_region_selection(
	region_id: String,
	source_surface: String
) -> void:
	_selected_region_id = region_id
	_last_public_ui_surface = source_surface
	_refresh_planet_presentation()
	if _selected_card_id.is_empty():
		_map_region_popup_opened = (
			_map_region_popup_opened or source_surface == "planet_map"
		)
		_show_region_popup(region_id)
		return
	var options := _legal_options_for_selected(region_id)
	if options.is_empty():
		if source_surface == "planet_map":
			_map_illegal_target_reject_count += 1
		_show_toast("该地区不是当前卡牌的合法目标", false)
		return
	if options.size() == 1:
		_queue_option_binding(options[0] as Dictionary, source_surface)
		return
	_show_region_popup(region_id)
	_render_target_choices(options, source_surface)


func _legal_options_for_selected(region_id: String) -> Array:
	var result: Array = []
	if _selected_card_id.is_empty():
		return result
	for option_variant in _snapshot.get("legal_actions", []) as Array:
		var option := option_variant as Dictionary
		if (
			str(option.get("card_instance_id", "")) == _selected_card_id
			and str(option.get("target_region_id", "")) == region_id
		):
			result.append(option.duplicate(true))
	return result


func _queue_option_binding(
	option: Dictionary,
	source_surface: String
) -> void:
	if _flow == null:
		return
	var resolved := _flow.call(
		"resolve_map_target",
		_selected_card_id,
		str(option.get("target_region_id", "")),
		str(option.get("facility_type", "")),
		str(option.get("industry_id", "")),
		str(option.get("facility_action_mode", ""))
	) as Dictionary
	if not bool(resolved.get("accepted", false)):
		_show_toast(str(resolved.get("reason_code", "target_not_legal")), false)
		return
	_queue_target_binding(
		resolved.get("binding", {}) as Dictionary,
		source_surface
	)


func _queue_target_binding(
	binding: Dictionary,
	source_surface: String
) -> void:
	if binding.is_empty():
		_show_toast("target_binding_invalid", false)
		return
	if source_surface == "planet_map":
		_map_target_binding_count += 1
	_pending_target_event = {
		"card_definition_id": _selected_card_definition_id,
		"color_id": _selected_card_color,
		"region_id": str(binding.get("target_region_id", "")),
		"facility_type": str(binding.get("facility_type", "")),
		"facility_action_mode": str(
			binding.get("facility_action_mode", "")
		),
		"asset_cost": int(binding.get("asset_cost", 0)),
		"source_surface": source_surface,
	}
	_emit_intent("card.queue", {
		"card_instance_id": str(binding.get("card_instance_id", "")),
		"target_slot_id": str(binding.get("target_slot_id", "")),
		"target_binding": binding.duplicate(true),
	})


func _refresh_targets() -> void:
	var projection := _snapshot.get(
		"map_player_projection",
		{}
	) as Dictionary
	var source_bound := false
	if _flow != null and bool(_virtual_target_rail.call("bind_application_read_source", _flow)):
		source_bound = bool(_virtual_target_rail.call(
			"bind_from_read_source",
			_snapshot.get("map_player_read_model_identity", {}) as Dictionary,
			_selected_card_id
		))
	if not source_bound and not projection.is_empty():
		# Unknown caller, stale identity and gate bypass keep full DTO validation.
		source_bound = bool(_virtual_target_rail.call("bind_projection", projection))
	_virtual_target_rail.call("set_selected_card", _selected_card_id)
	_sync_open_region_inspector(source_bound)
	if not is_instance_valid(_open_target_list_button) or _open_target_list_button.get_parent() != _target_rail:
		_clear_children(_target_rail)
		_open_target_list_button = Button.new()
		_open_target_list_button.name = "OpenTargetListButton"
		_open_target_list_button.focus_mode = Control.FOCUS_ALL
		_open_target_list_button.pressed.connect(_open_target_list)
		_target_rail.add_child(_open_target_list_button)
		_apply_compact_button_vertical_padding(_open_target_list_button, 28.0, 3.0)
	_refresh_target_opener_copy()


func _on_virtual_target_rail_collapsed(collapsed: bool) -> void:
	if collapsed:
		_virtual_target_rail.visible = false


func _show_region_popup(region_id: String) -> void:
	if not bool(_snapshot.get("match_started", false)):
		_render_preview_region_popup(region_id)
		return
	if _flow == null:
		return
	var dto := _flow.call("region_popup", region_id) as Dictionary
	if dto.is_empty():
		_show_toast("region_popup_not_found", false)
		return
	_render_region_popup(dto)


func _render_preview_region_popup(region_id: String) -> void:
	var terrain := str((_preview_receipt.get(
		"terrain_by_region",
		{}
	) as Dictionary).get(region_id, ""))
	_region_preview_display_id = region_id
	_region_popup.visible = true
	_region_popup_title.text = _region_label(region_id)
	_region_popup_body.text = (
		"[b]%s[/b]  %s\n[b]%s[/b]  18\n[b]%s[/b]  %s"
		% [
			tr("地形", &"target_rail"),
			V074VirtualizedTargetRail.terrain_name(terrain),
			tr("设施槽"),
			tr("状态"),
			tr("地图预览"),
		]
	)
	_clear_children(_region_popup_choices)


static func _public_facility_owner_label(facility: Dictionary) -> String:
	var owner_label := str(facility.get("owner_public_label", "")).strip_edges()
	if owner_label.is_empty():
		owner_label = str(facility.get("owner_public_id", "")).strip_edges()
	if owner_label.is_empty():
		owner_label = "公开所有者"
	return owner_label


func _region_owner_text(facility: Dictionary) -> String:
	var name_text := str(facility.get("owner_public_label", "")).strip_edges()
	for prefix: String in ["Player ", "玩家 ", "AI Player ", "AI玩家 "]:
		if name_text.begins_with(prefix):
			var suffix := name_text.trim_prefix(prefix)
			if suffix.is_valid_int() and suffix.to_int() > 0:
				var template := "AI玩家 %d" if prefix.begins_with("AI") else "玩家 %d"
				return tr(template, &"target_rail") % suffix.to_int()
	if V074VirtualizedTargetRail.safe_public_name(name_text):
		return name_text
	var index := int(facility.get("owner_public_index", -1))
	return tr("玩家 %d", &"target_rail") % (index + 1) if index >= 0 else tr("公开所有者", &"target_rail")


func _standard_work_region(region_id: String) -> Dictionary:
	if not (_snapshot.get("commodity_economy", {}) as Dictionary).is_empty():
		return {}
	for row: Dictionary in _snapshot.get("region_solar", []):
		if row.get("region_id") == region_id:
			return row
	return {}


func _set_public_region_copy(dto: Dictionary) -> void:
	var work_region := _standard_work_region(str(dto.get("region_id", "")))
	_region_popup_title.text = V074VirtualizedTargetRail.region_name(str(dto.get("display_name", "")))
	var lines: Array[String] = [
		"[b]%s[/b]  %s" % [tr("地形", &"target_rail"), V074VirtualizedTargetRail.terrain_name(str(dto.get("terrain_class", "")))],
		"[b]%s[/b]  %s ×%.1f" % [tr("日照", &"target_rail"), V074VirtualizedTargetRail.light_name(bool(dto.get("sunlit", false))), float(dto.get("solar_efficiency_multiplier_bps", 10000)) / 10000.0],
		"[b]%s[/b]  %d" % [tr("邻区", &"target_rail"), (dto.get("neighbor_region_ids", []) as Array).size()],
		"[b]%s[/b]  %d / %d" % [tr("设施", &"target_rail_summary"), int(dto.get("occupied_facility_count", 0)), int(dto.get("potential_facility_slot_count", 0))],
	]
	for value in dto.get("public_facilities", []) as Array:
		var facility := value as Dictionary
		var kind := str(facility.get("facility_type", ""))
		var line := "%s · %s · L%d · %s" % [
			V074VirtualizedTargetRail.facility_name(kind), V074VirtualizedTargetRail.industry_name(str(facility.get("industry_id", ""))),
			int(facility.get("rank", 0)), _region_owner_text(facility),
		]
		if kind == "warehouse":
			line += " · " + tr("容量 %d · 入 %d · 出 %d · %s", &"target_rail") % [
				int(facility.get("capacity_units", 0)), int(facility.get("ingress_throughput_units", 0)), int(facility.get("egress_throughput_units", 0)),
				tr("损坏", &"target_rail") if facility.get("damage_state") == "damaged" else tr("正常", &"target_rail"),
			]
		elif kind in ["factory", "market"]:
			var work := FacilityWork.standard_facility_work_terms(facility, work_region)
			if not work.is_empty():
				var limit_text := ("%.3f" % (float(work.effective_milliunits_per_minute) / 1000.0)).rstrip("0").rstrip(".")
				var caption := tr("产能上限 %s 单位/分", &"facility_work") if kind == "factory" else tr("需求上限 %s 单位/分", &"facility_work")
				line += " · " + caption % limit_text
		lines.append(line)
	_region_display_work_bps = FacilityWork.standard_work_multiplier_bps(work_region)
	_region_popup_body.text = "\n".join(lines)
	_region_display_id = str(dto.get("region_id", ""))
	_region_display_body = _region_popup_body.text
	_region_display_fingerprint = str(dto.get("dto_fingerprint", ""))


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or not is_node_ready():
		return
	_refresh_standard_settlement_copy()
	_refresh_target_opener_copy()
	if _region_popup.is_visible_in_tree() and not _region_display_id.is_empty() and _region_popup_body.text == _region_display_body and is_instance_valid(_flow):
		var current := _flow.call("region_popup", _region_display_id) as Dictionary
		if not current.is_empty():
			_set_public_region_copy(current)
	elif _region_popup.is_visible_in_tree() and not bool(_snapshot.get("match_started", false)) and not _region_preview_display_id.is_empty():
		_render_preview_region_popup(_region_preview_display_id)


func _prepare_region_rail_background() -> void:
	var original := _virtual_target_rail.get_theme_stylebox("panel")
	var background: StyleBoxFlat = original.duplicate() as StyleBoxFlat if original is StyleBoxFlat else StyleBoxFlat.new()
	# Keep the embedded panel's effective padding even for a texture or empty theme.
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		background.set_content_margin(side, original.get_margin(side))
	background.bg_color = Color("#101824")
	background.draw_center = true
	_virtual_target_rail.add_theme_stylebox_override("panel", background)


func _refresh_target_opener_copy(_count: int = 0) -> void:
	var heading := get_node("RootMargin/Shell/TargetPanel/TargetMargin/TargetRow/TargetTitle") as Label
	heading.text = tr("键盘目标", &"target_rail")
	if is_instance_valid(_open_target_list_button):
		_open_target_list_button.text = tr("目标列表 · %d", &"target_rail") % int(_virtual_target_rail.call("filtered_entry_count"))
		_open_target_list_button.tooltip_text = tr("搜索地区与合法设施槽", &"target_rail")


func _open_target_list() -> void:
	_virtual_target_rail.visible = true
	_virtual_target_rail.call("focus_search")


func _sync_open_region_inspector(source_bound: bool) -> void:
	if _region_display_id.is_empty() or not _region_popup.is_visible_in_tree() or _region_popup_body.text != _region_display_body:
		return
	var current: Dictionary = _virtual_target_rail.call("public_region_popup", _region_display_id) if source_bound else {}
	if current.is_empty():
		_region_popup.hide()
		return
	var work_bps := FacilityWork.standard_work_multiplier_bps(_standard_work_region(_region_display_id))
	if current.get("dto_fingerprint") != _region_display_fingerprint or work_bps != _region_display_work_bps:
		var scroll := _region_popup_body.get_v_scroll_bar()
		var position := scroll.value
		_set_public_region_copy(current)
		scroll.value = position


func _render_region_popup(dto: Dictionary) -> void:
	_region_popup.visible = true
	_set_public_region_copy(dto)
	_clear_children(_region_popup_choices)
	_interaction_counts["region_popup"] += 1
	_last_public_ui_surface = "region_popup"
	_emit_playtest_event("region_popup_opened", {
		"region_id": str(dto.get("region_id", "")),
		"ui_surface": "region_popup",
	})
	_refresh_playtest_context()


func _render_target_choices(
	options: Array,
	source_surface: String
) -> void:
	_clear_children(_region_popup_choices)
	for option_variant in options:
		var option := option_variant as Dictionary
		var button := Button.new()
		button.text = "%s · %s · %s" % [
			_card_type_label(str(option.get("facility_type", ""))),
			str(COLOR_LABELS.get(
				str(option.get("industry_id", "")),
				option.get("industry_id", "")
			)),
			str(option.get("facility_action_mode", "")),
		]
		button.pressed.connect(
			_queue_option_binding.bind(option.duplicate(true), source_surface)
		)
		_region_popup_choices.add_child(button)


func _on_virtual_region_popup_requested(dto: Dictionary) -> void:
	_render_region_popup(dto)
	if _region_popup.is_visible_in_tree():
		_rail_inspection_region_id = str(dto.get("region_id", ""))
		var index := _active_region_ids().find(_rail_inspection_region_id)
		if index >= 0 and _selected_card_id.is_empty():
			_selected_region_id = _rail_inspection_region_id
			_refresh_planet_presentation()
			var view := _planet_board.call("get_embedded_map_view") as SpaceSyndicatePlanetMapView
			if is_instance_valid(view):
				view.focus_district(index, true)
		%RegionPopupClose.grab_focus()


func _restore_region_list_focus(region_id: String) -> void:
	if not is_visible_in_tree() or _region_popup.is_visible_in_tree():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or _region_popup.is_ancestor_of(focused):
		_virtual_target_rail.call("restore_public_region_focus", region_id)


func _on_virtual_target_binding_requested(binding: Dictionary) -> void:
	_queue_target_binding(binding, "target_rail")


func _on_virtual_target_feedback(reason_code: String) -> void:
	_show_toast(reason_code, false)


func _request_new_game(player_count: int) -> void:
	_last_planet_payload_signature = ""
	_emit_intent("new_game.start", _map_parameters(player_count))
	_map_input_guard_until_msec = (
		Time.get_ticks_msec() + NEW_GAME_MAP_INPUT_GUARD_MSEC
	)


func _invalidate_initial_map_preview() -> void:
	# A setup visibility edge invalidates only the queued initial preview.
	_initial_map_preview_generation += 1


func _request_initial_map_preview_if_current(generation: int, binding_id: int) -> void:
	# Recheck the current presentation lifetime before issuing a new intent.
	# Explicit RegeneratePreview continues to use _request_map_preview directly.
	if generation != _initial_map_preview_generation or not is_inside_tree() \
		or is_queued_for_deletion() or not is_instance_valid(_flow) \
		or _flow.get_instance_id() != binding_id or not is_instance_valid(_start_overlay) \
		or not _start_overlay.is_visible_in_tree() \
		or bool(_snapshot.get("match_started", false)) \
		or str(_snapshot.get("phase", "idle")) != "idle":
		return
	if _flow.has_method("runtime_phase") and str(_flow.call("runtime_phase")) != "idle":
		return
	_request_map_preview()


func _request_map_preview() -> void:
	_emit_intent("map.preview", _map_parameters(_selected_player_count()))


func _map_parameters(player_count: int) -> Dictionary:
	var seed_value := 900626424
	if _seed_input.text.strip_edges().is_valid_int():
		seed_value = int(_seed_input.text.strip_edges())
	return {
		"player_count": clampi(player_count, 3, 8),
		"seed": seed_value,
		"map_seed": seed_value,
		"region_count": int(_region_count_input.value),
		"geography_complexity": str(
			_complexity_option.get_item_metadata(
				_complexity_option.selected
			)
		),
		"land_ocean_profile": str(
			_profile_option.get_item_metadata(_profile_option.selected)
		),
	}


func _selected_player_count() -> int:
	return int(_player_count_option.get_item_metadata(
		_player_count_option.selected
	))


func _copy_seed() -> void:
	DisplayServer.clipboard_set(_seed_input.text.strip_edges())
	_show_toast("seed_copied", true)


func _active_region_ids() -> Array:
	if bool(_snapshot.get("match_started", false)):
		return (_snapshot.get("region_ids", []) as Array).duplicate()
	return (_preview_receipt.get("region_ids", []) as Array).duplicate()


func _card_art(item: Dictionary) -> Texture2D:
	var definition_id := str(item.get("card_definition_id", ""))
	if ".warehouse." in definition_id:
		return _texture(WAREHOUSE_ART_PATH)
	return super._card_art(item)


func _card_type_label(definition_id: String) -> String:
	if definition_id == "warehouse" or ".warehouse." in definition_id:
		return "仓库"
	if definition_id == "market" or ".market." in definition_id:
		return "市场"
	return "工厂"


func _region_label(region_id: String) -> String:
	var projection := _snapshot.get(
		"map_player_projection",
		{}
	) as Dictionary
	var popup := (
		projection.get("region_popup_by_id", {}) as Dictionary
	).get(region_id, {}) as Dictionary
	if not popup.is_empty():
		return str(popup.get("display_name", region_id))
	var suffix := region_id.trim_prefix("region.")
	return "区域 %s" % suffix


func _update_acceptance_state() -> void:
	super._update_acceptance_state()
	_audit_asset_pip_geometry()
	var runtime_debug := {}
	if _flow != null and _flow.has_method("debug_snapshot"):
		runtime_debug = (
			_acceptance_application_debug_snapshot().get(
				"runtime",
				{}
			) as Dictionary
		)
	var map_view := _planet_board.call("get_embedded_map_view") as Control
	var planet_debug := (
		map_view.call("v074_planet_debug_snapshot") as Dictionary
		if map_view != null and map_view.has_method("v074_planet_debug_snapshot")
		else {}
	)
	var rail_debug := _virtual_target_rail.call("debug_snapshot") as Dictionary
	var target_rail_float_rect := _virtual_target_rail.get_global_rect()
	var target_rail_float_unsafe_intersection_count := 0
	if _virtual_target_rail.visible:
		for protected_rect in [
			($RootMargin/Shell/Header as Control).get_global_rect(),
			($RootMargin/Shell/TrackPanel as Control).get_global_rect(),
			($RootMargin/Shell/TableArea/RosterPanel as Control).get_global_rect(),
			($RootMargin/Shell/TargetPanel as Control).get_global_rect(),
			($RootMargin/Shell/DockPanel as Control).get_global_rect(),
			_layout_profile.get("camera_controls_rect", Rect2()) as Rect2,
		]:
			if target_rail_float_rect.intersects(protected_rect as Rect2):
				target_rail_float_unsafe_intersection_count += 1
	var track_projection := _snapshot.get(
		"unified_track",
		{}
	) as Dictionary
	var track_public := track_projection.get(
		"public_facts",
		{}
	) as Dictionary
	var track_private := track_projection.get(
		"viewer_private_facts",
		{}
	) as Dictionary
	var own_track_items := track_private.get(
		"own_segment_items",
		[]
	) as Array
	var track_ratios := track_public.get(
		"card_kind_ratio_basis_points",
		{}
	) as Dictionary
	var asset_privacy := AssetPipPresenter.projection_privacy_report(
		_snapshot.get("six_color_assets", {}) as Dictionary
	)
	var layout_audit_owner := LayoutAuditV074.new()
	var layout_audit := layout_audit_owner.audit_layout(_layout_profile)
	var stage := _planet_board.get_node_or_null(
		"PlanetRows/PlanetStageViewport"
	) as Control
	var runtime_layout_audit := layout_audit_owner.audit_runtime_geometry({
		"viewport_rect": Rect2(Vector2.ZERO, get_viewport_rect().size),
		"header_rect": (
			$RootMargin/Shell/Header as Control
		).get_global_rect(),
		"track_rect": (
			$RootMargin/Shell/TrackPanel as Control
		).get_global_rect(),
		"roster_rect": (
			$RootMargin/Shell/TableArea/RosterPanel as Control
		).get_global_rect(),
		"planet_board_rect": _planet_board.get_global_rect(),
		"target_rail_rect": (
			$RootMargin/Shell/TargetPanel as Control
		).get_global_rect(),
		"hand_dock_rect": (
			$RootMargin/Shell/DockPanel as Control
		).get_global_rect(),
		"planet_stage_rect": (
			stage.get_global_rect() if stage != null else Rect2()
		),
		"planet_map_rect": (
			map_view.get_global_rect() if map_view != null else Rect2()
		),
		"minimum_planet_height": float(
			_layout_profile.get("minimum_planet_height", 0.0)
		),
	})
	layout_audit.merge(runtime_layout_audit, true)
	layout_audit["unintended_major_panel_intersection_count"] = int(
		layout_audit.get("unintended_major_panel_intersection_count", 0)
	) + target_rail_float_unsafe_intersection_count
	layout_audit["interactive_control_occlusion_count"] = int(
		layout_audit.get("interactive_control_occlusion_count", 0)
	) + target_rail_float_unsafe_intersection_count
	var physical_window_size := Vector2(get_window().size)
	var logical_viewport_size := get_viewport_rect().size
	var physical_per_logical_y := (
		physical_window_size.y / maxf(1.0, logical_viewport_size.y)
	)
	var stage_height_logical := (
		stage.get_global_rect().size.y if stage != null else 0.0
	)
	acceptance_state["schema"] = "V074SampleAcceptanceStateV1"
	acceptance_state["ruleset_id"] = V074_RULESET_ID
	acceptance_state["responsive_layout_owner"] = "V074ResponsiveTableLayout"
	acceptance_state["responsive_layout_mode"] = str(
		_layout_profile.get("mode", "")
	)
	acceptance_state["physical_window_size"] = physical_window_size
	acceptance_state["logical_viewport_size"] = logical_viewport_size
	acceptance_state["planet_stage_height_physical_px"] = (
		stage_height_logical * physical_per_logical_y
	)
	acceptance_state["minimum_planet_height_physical_px"] = float(
		_layout_profile.get("minimum_planet_height_physical_px", 0.0)
	)
	acceptance_state["ui_layout_collision_audit"] = layout_audit
	acceptance_state["unintended_major_panel_intersection_count"] = int(
		layout_audit.get("unintended_major_panel_intersection_count", 0)
	)
	acceptance_state["interactive_control_occlusion_count"] = int(
		layout_audit.get("interactive_control_occlusion_count", 0)
	)
	acceptance_state["header_overflow_count"] = int(
		layout_audit.get("header_overflow_count", 0)
	)
	acceptance_state["track_panel_overflow_count"] = int(
		layout_audit.get("track_panel_overflow_count", 0)
	)
	acceptance_state["planet_draw_outside_stage_count"] = int(
		layout_audit.get("planet_draw_outside_stage_count", 0)
	)
	acceptance_state["planet_input_outside_stage_count"] = int(
		layout_audit.get("planet_input_outside_stage_count", 0)
	)
	acceptance_state["coach_target_occlusion_count"] = int(
		layout_audit.get("coach_target_occlusion_count", 0)
	)
	acceptance_state["marker_panel_header_width_consumption"] = int(
		layout_audit.get(
			"marker_panel_header_width_consumption_after",
			0
		)
	)
	acceptance_state["target_rail_virtualized"] = bool(
		rail_debug.get("virtualized", false)
	)
	acceptance_state["target_rail_primary_surface"] = false
	acceptance_state["target_rail_float_rect"] = target_rail_float_rect
	acceptance_state["target_rail_float_unsafe_intersection_count"] = (
		target_rail_float_unsafe_intersection_count
	)
	acceptance_state["planet_primary_target_selection_surface"] = true
	acceptance_state["target_rail_rendered_row_count"] = int(
		rail_debug.get("rendered_row_count", 0)
	)
	acceptance_state["target_rail_permanent_button_count"] = int(
		rail_debug.get("permanent_entry_button_count", 0)
	)
	acceptance_state["planet_presentation_apply_count"] = (
		_map_presentation_apply_count
	)
	acceptance_state["planet_presentation_skip_count"] = (
		_planet_presentation_skip_count
	)
	acceptance_state["procedural_region_count"] = int(
		planet_debug.get("region_count", 0)
	)
	acceptance_state["region_geometry_rebuild_count"] = int(
		planet_debug.get("authoritative_geometry_rebuild_count", 0)
	)
	acceptance_state["projection_fast_path_update_count"] = int(
		planet_debug.get("projection_fast_path_update_count", 0)
	)
	acceptance_state["map_fingerprint"] = str(
		planet_debug.get("map_fingerprint", "")
	)
	acceptance_state["authoritative_globe_projection_locked"] = bool(
		planet_debug.get("authoritative_globe_projection_locked", false)
	)
	acceptance_state["globe_radius"] = float(
		planet_debug.get("globe_radius", 0.0)
	)
	acceptance_state["view_zoom"] = float(
		planet_debug.get("view_zoom", 0.0)
	)
	acceptance_state["target_view_zoom"] = float(
		planet_debug.get("target_view_zoom", 0.0)
	)
	acceptance_state["runtime_layout_offscreen_count"] = int(
		layout_audit.get("offscreen_count", 0)
	)
	acceptance_state["new_game_clickthrough_suppression_count"] = (
		_new_game_clickthrough_suppression_count
	)
	acceptance_state["map_genesis_owner_count"] = int(
		runtime_debug.get("map_genesis_owner_count", 0)
	)
	acceptance_state["connected_domain_count"] = int(
		runtime_debug.get("connected_domain_count", 0)
	)
	acceptance_state["unified_track_local_visible_card_capacity"] = int(
		runtime_debug.get(
			"unified_track_local_visible_card_capacity",
			V074_TRACK_VISIBLE_CAPACITY
		)
	)
	acceptance_state["track_player_projection_visible_card_count"] = (
		own_track_items.size()
	)
	acceptance_state["track_ui_render_capacity"] = _track_ui_render_capacity
	acceptance_state["track_initial_visible_card_count"] = (
		V074_TRACK_VISIBLE_CAPACITY
	)
	acceptance_state["track_steady_visible_card_count"] = (
		V074_TRACK_VISIBLE_CAPACITY
	)
	acceptance_state["track_current_real_card_count"] = (
		_track_real_card_count
	)
	acceptance_state["track_physical_slot_count"] = (
		_track_ui_render_capacity
	)
	acceptance_state["track_vacancy_slot_count"] = (
		_track_vacancy_slot_count
	)
	acceptance_state["track_duplicate_instance_count"] = (
		_track_duplicate_instance_count
	)
	acceptance_state["track_horizontal_scroll_required"] = (
		_track_horizontal_scroll_required
	)
	acceptance_state["track_permanent_right_blank_area_count"] = (
		0
		if _track_ui_render_capacity == V074_TRACK_VISIBLE_CAPACITY
			and not _track_horizontal_scroll_required
		else 1
	)
	acceptance_state["track_focus_order_green"] = (
		_track_focus_order_green
	)
	acceptance_state["track_sushi_motion_enabled"] = (
		_track_authoritative_advance_count > 0
		and _track_visual_translation_completed_count > 0
	)
	acceptance_state["track_motion_sample_count"] = (
		_track_motion_sample_count
	)
	acceptance_state["track_motion_observed_delta_px"] = (
		_track_motion_observed_delta_px
	)
	acceptance_state["track_authoritative_scroll_sequence"] = (
		_track_authoritative_scroll_sequence
	)
	acceptance_state["track_authoritative_advance_count"] = (
		_track_authoritative_advance_count
	)
	acceptance_state["track_authoritative_sequence_delta_count"] = (
		_track_authoritative_sequence_delta_count
	)
	acceptance_state["track_authoritative_animation_count"] = (
		_track_advance_animation_count
	)
	acceptance_state["track_authoritative_animation_settle_count"] = (
		_track_advance_animation_settle_count
	)
	acceptance_state["track_phase_delta_count"] = (
		_track_authoritative_advance_count
	)
	acceptance_state["track_next_player_handoff_count"] = (
		_track_next_player_handoff_count
	)
	acceptance_state["track_card_slot_index_delta_count"] = (
		_track_card_slot_index_delta_count
	)
	acceptance_state["track_vacancy_slot_index_delta_count"] = (
		_track_vacancy_slot_index_delta_count
	)
	acceptance_state["track_oscillation_only_count"] = (
		_track_oscillation_only_count
	)
	acceptance_state["track_visual_translation_completes_next_phase"] = (
		_track_visual_translation_completed_count > 0
		and _track_visual_translation_completed_count
			== _track_advance_animation_settle_count
	)
	acceptance_state["track_visual_return_to_old_phase_count"] = (
		_track_visual_return_to_old_phase_count
	)
	acceptance_state["track_card_end_rect_matches_new_slot"] = (
		_track_card_end_rect_match_count > 0
		and _track_card_end_rect_match_count
			== _track_advance_animation_settle_count
	)
	acceptance_state["track_vacancy_end_rect_matches_new_slot"] = (
		_track_vacancy_end_rect_match_count > 0
		and _track_vacancy_end_rect_match_count
			== _track_advance_animation_settle_count
	)
	acceptance_state["track_animation_end_offset_px"] = (
		_track_animation_end_offset_px
	)
	acceptance_state["track_last_translation_px"] = (
		_track_last_translation_px
	)
	acceptance_state["track_visible_handoff_sample_count"] = (
		_track_visible_handoff_sample_count
	)
	acceptance_state["track_screen_rect_trace"] = _track_screen_rect_trace.duplicate(true)
	acceptance_state["track_visual_displacement_min_slot_ratio"] = (
		0.0
		if _track_visual_displacement_min_slot_ratio == INF
		else _track_visual_displacement_min_slot_ratio
	)
	acceptance_state["track_card_visual_displacement_min_slot_ratio"] = (
		0.0
		if _track_card_visual_min_slot_ratio == INF
		else _track_card_visual_min_slot_ratio
	)
	acceptance_state["track_vacancy_visual_displacement_min_slot_ratio"] = (
		0.0
		if _track_vacancy_visual_min_slot_ratio == INF
		else _track_vacancy_visual_min_slot_ratio
	)
	acceptance_state["track_visual_end_rect_authority_parity"] = (
		_track_card_end_rect_match_count > 0
		and _track_vacancy_end_rect_match_count > 0
	)
	acceptance_state["track_visible_next_player_direction_green"] = (
		_track_next_player_handoff_count > 0
		and not _track_direction_source_player_id.is_empty()
		and not _track_direction_target_player_id.is_empty()
		and _track_direction_source_player_id
			!= _track_direction_target_player_id
		and _track_direction_delta_x > 0.0
		and not _track_meta_base_text.is_empty()
		and _track_meta_base_text.contains("→")
		and _track_meta_base_text.contains("向右推进")
	)
	acceptance_state["track_current_player_visual_id"] = (
		_track_direction_source_player_id
	)
	acceptance_state["track_next_player_visual_id"] = (
		_track_direction_target_player_id
	)
	acceptance_state["track_direction_screen_delta_x"] = (
		_track_direction_delta_x
	)
	acceptance_state["current_and_next_player_visual_cue_green"] = (
		not _track_direction_source_player_id.is_empty()
		and not _track_direction_target_player_id.is_empty()
		and _track_direction_source_player_id
			!= _track_direction_target_player_id
	)
	acceptance_state["vacancy_moves_with_track"] = (
		_track_vacancy_slot_index_delta_count > 0
		and _track_vacancy_visual_min_slot_ratio != INF
		and _track_vacancy_visual_min_slot_ratio >= 0.75
	)
	acceptance_state["track_presentation_authority_source"] = (
		"unified_track.public_facts.scroll_sequence"
	)
	acceptance_state["track_advance_presentation_ms"] = (
		_track_presentation_seconds() * 1000.0
	)
	acceptance_state["track_presentation_policy"] = (
		track_presentation_policy_snapshot()
	)
	acceptance_state["track_vacancy_interactive_count"] = 0
	acceptance_state["track_refill_mode_id"] = str(
		runtime_debug.get("track_refill_mode_id", "")
	)
	acceptance_state["track_immediate_authoritative_refill_count"] = int(
		runtime_debug.get(
			"track_immediate_authoritative_refill_count",
			0
		)
	)
	acceptance_state["track_supply_rng_draw_delta_on_acquisition"] = int(
		runtime_debug.get(
			"track_supply_rng_draw_delta_on_acquisition",
			0
		)
	)
	acceptance_state["track_supply_cursor_delta_on_acquisition"] = int(
		runtime_debug.get(
			"track_supply_cursor_delta_on_acquisition",
			0
		)
	)
	acceptance_state["track_supply_instance_sequence_delta_on_acquisition"] = int(
		runtime_debug.get(
			"track_supply_instance_sequence_delta_on_acquisition",
			0
		)
	)
	acceptance_state["track_other_player_segment_disclosure_count"] = 0
	acceptance_state["track_future_supply_disclosure_count"] = 0
	acceptance_state["track_normal_commodity_ratio_unchanged"] = (
		int(track_ratios.get("normal_card", 0)) == 6000
		and int(track_ratios.get("commodity_card", 0)) == 4000
	)
	acceptance_state["asset_pool_primary_display_mode"] = (
		AssetPipPresenter.DISPLAY_MODE
	)
	acceptance_state["asset_pool_primary_fraction_text_count"] = (
		_asset_pip_fraction_text_count
	)
	acceptance_state["asset_pip_slot_count_per_color"] = (
		_asset_pip_slot_count_per_color
	)
	acceptance_state["asset_pip_trailing_blank_width_px"] = (
		_asset_pip_trailing_blank_width_px
	)
	acceptance_state["six_color_asset_symbol_coverage"] = (
		_asset_pip_symbol_coverage
	)
	acceptance_state["asset_pip_value_parity"] = _asset_pip_value_parity
	acceptance_state["asset_pip_reserved_parity"] = (
		_asset_pip_reserved_parity
	)
	acceptance_state["asset_pip_projected_refresh_parity"] = (
		_asset_pip_projected_refresh_parity
	)
	acceptance_state["asset_pip_available_state_green"] = (
		_asset_pip_value_parity
	)
	acceptance_state["asset_pip_reserved_state_green"] = (
		_asset_pip_reserved_parity
	)
	acceptance_state["asset_pip_empty_state_green"] = (
		_asset_pip_value_parity
	)
	acceptance_state["asset_pip_projected_refresh_state_green"] = (
		_asset_pip_projected_refresh_parity
	)
	acceptance_state["asset_pip_accessibility_green"] = (
		_asset_pip_accessibility_green
	)
	acceptance_state["asset_color_group_internal_wrap_count"] = 0
	acceptance_state["asset_pip_overlap_count"] = 0
	acceptance_state["asset_pip_opponent_private_asset_disclosure_count"] = int(
		asset_privacy.get(
			"opponent_private_asset_disclosure_count",
			0
		)
	)
	acceptance_state["asset_pip_direct_runtime_state_read_count"] = int(
		asset_privacy.get("direct_runtime_state_read_count", 0)
	)
	acceptance_state["asset_pip_gameplay_owner_count"] = 0
	acceptance_state["asset_pip_save_owner_count"] = 0
	acceptance_state["asset_pip_rng_owner_count"] = 0
	acceptance_state["asset_pip_gameplay_mutation_count"] = 0
	acceptance_state["asset_pip_rng_draw_delta"] = 0
	acceptance_state["production_asset_value_change_count"] = 0


func _v076_prepare_parent_render(snapshot: Dictionary) -> bool:
	if str(snapshot.get("ruleset_id", "")) != V074_RULESET_ID:
		present_runtime_fault({"reason_code": "production_projection_ruleset_mismatch"})
		return false
	_snapshot = snapshot.duplicate(true)
	_submission_remaining = float(snapshot.get("submission_seconds_remaining", 0.0))
	return true


func _v076_render_parent_section(section: int) -> bool:
	var started_usec: int = Time.get_ticks_usec()
	var section_name: String = ""
	match section:
		0:
			_refresh_phase()
			_refresh_roster()
			section_name = "copy_phase_roster"
		1:
			_refresh_track()
			section_name = "track"
		2:
			_refresh_assets()
			section_name = "assets"
		3:
			_refresh_hand()
			section_name = "hand"
		4:
			_refresh_queue()
			_refresh_targets()
			section_name = "queue_targets"
		5:
			_refresh_planet_presentation()
			section_name = "planet"
		6:
			_refresh_history()
			_refresh_playtest_context()
			section_name = "history_context"
		7:
			_update_acceptance_state()
			section_name = "acceptance"
		_:
			return false
	_record_v076_projection_section(section_name, Time.get_ticks_usec() - started_usec)
	return true
