extends "res://scripts/map_view.gd"
class_name SpaceSyndicatePlanetMapView

const _V076_SAME_CHAIN_OWN_MAP_SOURCE_DIGEST := "f75b572ca19840c4512423d63f2c914c0c5f446b8f2f39bb9a86f93b0b2781eb"

signal goods_flow_count_changed(count: int)

signal facility_presentation_finished(
	receipt_id: String,
	evidence: Dictionary
)

const PlanetDistrictNodeScene := preload("res://scenes/ui/map/PlanetDistrictNode.tscn")
const PlanetDistrictPolygonScene := preload("res://scenes/ui/map/PlanetDistrictPolygon.tscn")
const PlanetSelectionRingScene := preload("res://scenes/ui/map/PlanetSelectionRing.tscn")
const PlanetCityMarkerScene := preload("res://scenes/ui/map/PlanetCityMarker.tscn")
const PlanetMonsterTokenScene := preload("res://scenes/ui/map/PlanetMonsterToken.tscn")
const PlanetRouteMarkerScene := preload("res://scenes/ui/map/PlanetRouteMarker.tscn")
const PlanetRouteSegmentScene := preload("res://scenes/ui/map/PlanetRouteSegment.tscn")
const PlanetMovementTrailScene := preload("res://scenes/ui/map/PlanetMovementTrail.tscn")
const PlanetMapEventEffectScene := preload("res://scenes/ui/map/PlanetMapEventEffect.tscn")
const PlanetActionCalloutScene := preload("res://scenes/ui/map/PlanetActionCallout.tscn")
const PlanetMapRenderModelScript := preload("res://scripts/ui/map/planet_map_render_model.gd")

@onready var backdrop_layer: Control = get_node_or_null("BackdropLayer") as Control
@onready var orbit_layer: Control = get_node_or_null("OrbitLayer") as Control
@onready var district_layer: Control = get_node_or_null("DistrictLayer") as Control
@onready var weather_layer: Control = get_node_or_null("WeatherLayer") as Control
@onready var route_layer: Control = get_node_or_null("RouteLayer") as Control
@onready var monster_layer: Control = get_node_or_null("MonsterLayer") as Control
@onready var selection_layer: Control = get_node_or_null("SelectionLayer") as Control
@onready var effect_layer: Control = get_node_or_null("EffectLayer") as Control
@onready var callout_layer: Control = get_node_or_null("CalloutLayer") as Control
@onready var debug_overlay_layer: Control = get_node_or_null("DebugOverlayLayer") as Control
@onready var globe_backdrop: Control = get_node_or_null("BackdropLayer/PlanetGlobeBackdrop") as Control
@onready var orbit_guide: Control = get_node_or_null("OrbitLayer/PlanetOrbitGuide") as Control
@onready var focus_range_overlay: Control = get_node_or_null("SelectionLayer/PlanetFocusRangeOverlay") as Control
@onready var scale_hint: Control = get_node_or_null("DebugOverlayLayer/PlanetMapScaleHint") as Control
@onready var solar_camera_controller: Control = get_node_or_null("PlanetSolarCameraController") as Control
@onready var optional_route_presentation_service := get_node_or_null("%OptionalRoutePresentationRuntimeService") as OptionalRoutePresentationRuntimeService

const PERFORMANCE_SAMPLE_LIMIT := 600
const V074_GLOBE_RADIUS_MIN_RATIO := 0.43
const V074_GLOBE_RADIUS_MAX_RATIO := 0.485
const FACILITY_PRESENTATION_CUES := {
	"BUILD_NEW": "FACILITY_BUILD",
	"UPGRADE_OWN": "FACILITY_UPGRADE",
	"REPAIR_OWN": "FACILITY_REPAIR",
}
const FACILITY_PRESENTATION_TYPES := [
	"factory",
	"market",
	"warehouse",
]
const EDITABLE_LAYER_NAMES := [
	"BackdropLayer",
	"OrbitLayer",
	"DistrictLayer",
	"WeatherLayer",
	"RouteLayer",
	"MonsterLayer",
	"SelectionLayer",
	"EffectLayer",
	"CalloutLayer",
	"DebugOverlayLayer",
]

var _public_resolution_camera_receipt := ""
var _selection_before_public_camera := -1
var preview_note := "Waiting for map data"
@export var sceneized_visual_cutover_enabled := true
@export var legacy_draw_fallback_enabled := false
var legacy_draw_fallback_used := false
var _sceneized_district_polygon_nodes: Array[Node] = []
var _sceneized_district_nodes: Array[Node] = []
var _sceneized_route_segment_nodes: Array[Node] = []
var _sceneized_movement_trail_nodes: Array[Node] = []
var _sceneized_city_marker_nodes: Array[Node] = []
var _sceneized_city_marker_nodes_by_id: Dictionary = {}
var _sceneized_monster_token_nodes: Array[Node] = []
var _sceneized_route_marker_nodes: Array[Node] = []
var _route_markers_compact := false
var _sceneized_selection_nodes: Array[Node] = []
var _sceneized_map_event_effect_nodes: Array[Node] = []
var _sceneized_action_callout_nodes: Array[Node] = []
var _sceneized_sync_queued := false
var _sceneized_dynamic_sync_queued := false
var _v076_hidden_sceneized_dirty := false
var _v076_hidden_sceneized_deferral_count := 0
var _v076_fullscreen_hydration_count := 0
var _v076_fullscreen_hydrating := false
var _sceneized_projection_signature := ""
var _sceneized_projection_batch_depth := 0
var _v076_same_chain_solar_flush_deferral_count := 0
var _v076_static_district_reuse_full_hit_count := 0
var _v076_static_district_reused_node_count := 0
var _v076_static_district_reuse_fallback_count := 0
var _sceneized_projection_update_pending := false
var _render_model: RefCounted = PlanetMapRenderModelScript.new()
var _optional_route_public_snapshot: Dictionary = {
	"available": false,
	"public_revision": -1,
	"selected_commodity_id": "",
	"rows": [],
}
var _optional_route_world_effective_seconds := -1.0
var _optional_route_source_explicit := false
var _optional_route_geometry_by_route_id: Dictionary = {}
var _last_legacy_trade_product := ""
var _presentation_seed := 1
var _geometry_fingerprint := ""
var _public_solar_snapshot: Dictionary = {}
var _geometry_rebuild_count := 0
var _projection_update_count := 0
var _last_frame_tick_us := 0
var _idle_frame_samples: Array[float] = []
var _interaction_frame_samples: Array[float] = []
var _idle_sample_cursor := 0
var _interaction_sample_cursor := 0
var _v074_authoritative_surface: Dictionary = {}
var _v074_hit_test_cells: Array = []
var _v074_region_index_by_id: Dictionary = {}
var _v074_surface_apply_count := 0
var _v074_hit_test_count := 0
var _v074_geometry_rebuild_count := 0
var _v074_lod_projection_update_count := 0
var _v074_last_lod := "far"
var _projection_fast_path_update_count := 0
var _pending_facility_commit_animations: Dictionary = {}
var _facility_presentation_active: Dictionary = {}
var _facility_presentation_finished: Dictionary = {}
var _facility_presentation_rejected: Dictionary = {}
var _facility_presentation_fingerprints: Dictionary = {}
var _facility_presentation_evidence: Array[Dictionary] = []
var _facility_presentation_request_count := 0
var _facility_presentation_accepted_count := 0
var _facility_presentation_started_count := 0
var _facility_presentation_finished_count := 0
var _facility_presentation_duplicate_count := 0
var _facility_presentation_collision_count := 0
var _facility_presentation_rejection_count := 0
var _facility_presentation_destination_parity_failure_count := 0
var _facility_presentation_cue_counts := {
	"FACILITY_BUILD": 0,
	"FACILITY_UPGRADE": 0,
	"FACILITY_REPAIR": 0,
}
# Opt-in public presentation diagnosis, never gameplay or completion authority.
const FACILITY_LIFECYCLE_TRACE_EDGE_LIMIT: int = 4096
const FACILITY_LIFECYCLE_TRACE_PER_RECEIPT_LIMIT: int = 48
const FACILITY_LIFECYCLE_TRACE_RECEIPT_LIMIT: int = 512
const FACILITY_LIFECYCLE_TRACE_MARKER_LIMIT: int = 512
const FACILITY_LIFECYCLE_TRACE_QUEUE_PREFIX: int = 16
var _facility_lifecycle_trace_enabled: bool = false
var _facility_lifecycle_trace_receipts: Dictionary = {}
var _facility_lifecycle_trace_receipt_order: Array[String] = []
var _facility_lifecycle_trace_markers: Dictionary = {}
var _facility_lifecycle_trace_count: int = 0
var _facility_lifecycle_trace_sequence: int = 0
var _facility_lifecycle_trace_generation: int = 0
var _facility_lifecycle_trace_dropped_edges: int = 0
var _facility_lifecycle_trace_evicted_receipts: int = 0
var _facility_lifecycle_trace_dropped_markers: int = 0
var _facility_lifecycle_trace_empty_id_edges: int = 0

var _presentation_reduced_motion := false
var _presentation_screen_shake_enabled := true
var _presentation_instant_test_mode := false
var _presentation_policy_apply_count := 0


# Preserve the ordinary map listeners and camera path when a focused embedded
# battle received a wheel whose pointer is over this map.
func apply_wheel_from_battle_window(mouse: InputEventMouseButton, root_point: Vector2) -> void:
	var local_event := mouse.duplicate() as InputEventMouseButton
	local_event.position = get_global_transform_with_canvas().affine_inverse() * root_point
	local_event.global_position = root_point
	gui_input.emit(local_event)
	super._gui_input(local_event)


func _ready() -> void:
	_facility_lifecycle_trace_enabled = OS.get_environment("V076_FACILITY_LIFECYCLE_TRACE") == "1"
	super._ready()
	add_to_group("optional_route_presentation_views")
	_configure_editable_layers()
	if solar_camera_controller != null and solar_camera_controller.has_method("bind_map_view"):
		solar_camera_controller.call("bind_map_view", self)
	set_meta("mcp_sceneized_component", "PlanetMapView")
	_queue_sceneized_sync()


func set_presentation_motion_policy(
	reduced_motion: bool,
	screen_shake_enabled: bool = true,
	instant_test_mode: bool = false
) -> void:
	_presentation_reduced_motion = reduced_motion
	_presentation_screen_shake_enabled = screen_shake_enabled
	_presentation_instant_test_mode = instant_test_mode
	_presentation_policy_apply_count += 1
	for node_variant in _sceneized_city_marker_nodes:
		_apply_motion_policy_to_sceneized_node(node_variant as Node)
	for node_variant in _sceneized_map_event_effect_nodes:
		_apply_motion_policy_to_sceneized_node(node_variant as Node)


func presentation_motion_policy_snapshot() -> Dictionary:
	return {
		"schema": "V076PlanetMapMotionPolicyV1",
		"motion_mode": (
			"INSTANT_TEST_MODE"
			if _presentation_instant_test_mode
			else (
				"REDUCED_MOTION"
				if _presentation_reduced_motion
				else "FULL_MOTION"
			)
		),
		"reduced_motion": _presentation_reduced_motion,
		"instant_test_mode": _presentation_instant_test_mode,
		"screen_shake_enabled": (
			_presentation_screen_shake_enabled
			and not _presentation_reduced_motion
			and not _presentation_instant_test_mode
		),
		"apply_count": _presentation_policy_apply_count,
		"production_ui_instant_test_mode_reachable": false,
	}


func _apply_motion_policy_to_sceneized_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_method("set_presentation_motion_policy"):
		node.call(
			"set_presentation_motion_policy",
			_presentation_reduced_motion,
			_presentation_screen_shake_enabled,
			_presentation_instant_test_mode
		)


func request_facility_commit_presentation(
	facility_id: String,
	slot_id: String = "",
	facility_type: String = "",
	mode: String = "",
	receipt_id: String = "",
	target_region_id: String = ""
) -> Dictionary:
	"""Queue one receipt-owned facility cue without mutating authority."""
	_facility_presentation_request_count += 1
	var normalized_facility_id := facility_id.strip_edges()
	var normalized_slot_id := slot_id.strip_edges()
	var normalized_type := facility_type.strip_edges().to_lower()
	var requested_mode := mode.strip_edges().to_upper()
	var legacy_build_compatibility := requested_mode.is_empty()
	var normalized_mode := "BUILD_NEW" if legacy_build_compatibility else requested_mode
	var normalized_receipt_id := receipt_id.strip_edges()
	var normalized_region_id := target_region_id.strip_edges()
	if (
		(normalized_facility_id.is_empty() and normalized_slot_id.is_empty())
		or not FACILITY_PRESENTATION_TYPES.has(normalized_type)
		or not FACILITY_PRESENTATION_CUES.has(normalized_mode)
		or (not legacy_build_compatibility and normalized_receipt_id.is_empty())
	):
		_facility_presentation_rejection_count += 1
		if _facility_lifecycle_trace_enabled:
			_facility_lifecycle_trace_map_edge(normalized_receipt_id, "map_request_rejected", {
				"facility_id": normalized_facility_id, "slot_id": normalized_slot_id,
				"facility_type": normalized_type, "facility_action_mode": normalized_mode,
				"target_region_id": normalized_region_id,
			}, null, {"reason_code": "facility_presentation_contract_invalid"})
		return {
			"accepted": false,
			"reason_code": "facility_presentation_contract_invalid",
			"legacy_build_compatibility": legacy_build_compatibility,
		}
	var payload_identity := "|".join([
		normalized_facility_id,
		normalized_slot_id,
		normalized_type,
		normalized_mode,
		normalized_region_id,
	])
	if normalized_receipt_id.is_empty():
		normalized_receipt_id = "legacy.facility.commit.%s" % (
			payload_identity.sha256_text().substr(0, 24)
		)
	var fingerprint := "|".join([
		normalized_receipt_id,
		payload_identity,
	]).sha256_text()
	if _facility_presentation_fingerprints.has(normalized_receipt_id):
		if str(_facility_presentation_fingerprints.get(
			normalized_receipt_id,
			""
		)) == fingerprint:
			_facility_presentation_duplicate_count += 1
			if _facility_lifecycle_trace_enabled:
				_facility_lifecycle_trace_map_edge(normalized_receipt_id, "map_request_rejected", {}, null,
					{"reason_code": "facility_presentation_duplicate"})
			return {
				"accepted": false,
				"reason_code": "facility_presentation_duplicate",
				"duplicate": true,
				"receipt_id": normalized_receipt_id,
				"fingerprint": fingerprint,
				"state": _facility_presentation_state_for_receipt(
					normalized_receipt_id
				),
			}
		_facility_presentation_collision_count += 1
		if _facility_lifecycle_trace_enabled:
			_facility_lifecycle_trace_map_edge(normalized_receipt_id, "map_request_rejected", {}, null,
				{"reason_code": "facility_presentation_identity_collision"})
		return {
			"accepted": false,
			"reason_code": "facility_presentation_identity_collision",
			"collision": true,
			"receipt_id": normalized_receipt_id,
		}
	var cue_id := str(FACILITY_PRESENTATION_CUES.get(normalized_mode, ""))
	var request := {
		"schema": "V076FacilityMapPresentationRequestV1",
		"receipt_id": normalized_receipt_id,
		"fingerprint": fingerprint,
		"facility_id": normalized_facility_id,
		"slot_id": normalized_slot_id,
		"facility_type": normalized_type,
		"facility_action_mode": normalized_mode,
		"cue_id": cue_id,
		"target_region_id": normalized_region_id,
		"legacy_build_compatibility": legacy_build_compatibility,
		"queued_msec": Time.get_ticks_msec(),
	}
	_facility_presentation_fingerprints[normalized_receipt_id] = fingerprint
	_pending_facility_commit_animations[normalized_receipt_id] = request
	_facility_presentation_accepted_count += 1
	if _facility_lifecycle_trace_enabled:
		_facility_lifecycle_trace_map_edge(normalized_receipt_id, "map_queued_accepted", request)
	_queue_sceneized_dynamic_sync()
	return {
		"accepted": true,
		"reason_code": "none",
		"receipt_id": normalized_receipt_id,
		"fingerprint": fingerprint,
		"facility_action_mode": normalized_mode,
		"cue_id": cue_id,
		"queued": true,
		"legacy_build_compatibility": legacy_build_compatibility,
	}


func _globe_blend() -> float:
	if not _v074_authoritative_surface.is_empty():
		return 1.0
	return super._globe_blend()


func _globe_radius() -> float:
	if _v074_authoritative_surface.is_empty():
		return super._globe_radius()
	var zoom_span := maxf(0.001, MAX_VIEW_ZOOM - MIN_VIEW_ZOOM)
	var zoom_weight := clampf(
		(_view_zoom - MIN_VIEW_ZOOM) / zoom_span,
		0.0,
		1.0
	)
	return minf(size.x, size.y) * lerpf(
		V074_GLOBE_RADIUS_MIN_RATIO,
		V074_GLOBE_RADIUS_MAX_RATIO,
		zoom_weight
	)


func _draw() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_draw()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_draw()
	_v076_record_motion_cpu("planet_draw_cpu", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_draw() -> void:
	legacy_draw_fallback_used = false
	if districts.is_empty():
		_draw_sceneized_placeholder()
		return
	if sceneized_visual_cutover_enabled:
		return
	if legacy_draw_fallback_enabled:
		_draw_legacy_map_underlay_without_sceneized_surfaces()


func _process(delta: float) -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_original_process(delta)
		return
	var started_usec := Time.get_ticks_usec()
	var section_started_usec := started_usec
	super._process(delta)
	_v076_record_motion_cpu("planet_base_process", Time.get_ticks_usec() - section_started_usec)
	_record_frame_timing()
	section_started_usec = Time.get_ticks_usec()
	var next_projection_signature := _current_sceneized_projection_signature()
	_v076_record_motion_cpu("planet_projection_signature", Time.get_ticks_usec() - section_started_usec)
	if next_projection_signature != _sceneized_projection_signature:
		_sceneized_projection_signature = next_projection_signature
		_update_sceneized_projection_nodes()
	_v076_record_motion_cpu("planet_process_total", Time.get_ticks_usec() - started_usec)


func _v076_cpu_original_process(delta: float) -> void:
	super._process(delta)
	_record_frame_timing()
	var next_projection_signature := _current_sceneized_projection_signature()
	if next_projection_signature != _sceneized_projection_signature:
		_sceneized_projection_signature = next_projection_signature
		_update_sceneized_projection_nodes()


func _record_frame_timing() -> void:
	var now_us := Time.get_ticks_usec()
	if _last_frame_tick_us > 0:
		var frame_ms := float(now_us - _last_frame_tick_us) / 1000.0
		if frame_ms > 0.0 and frame_ms < 1000.0:
			var interacting := _dragging or _interaction_detail_timer > 0.0 or _focus_rotation_active()
			if interacting:
				_interaction_sample_cursor = _push_frame_sample(
					_interaction_frame_samples,
					_interaction_sample_cursor,
					frame_ms
				)
			else:
				_idle_sample_cursor = _push_frame_sample(
					_idle_frame_samples,
					_idle_sample_cursor,
					frame_ms
				)
	_last_frame_tick_us = now_us


func _push_frame_sample(samples: Array[float], cursor: int, value: float) -> int:
	if samples.size() < PERFORMANCE_SAMPLE_LIMIT:
		samples.append(value)
		return samples.size() % PERFORMANCE_SAMPLE_LIMIT
	samples[cursor] = value
	return (cursor + 1) % PERFORMANCE_SAMPLE_LIMIT


func _frame_p95(samples: Array[float]) -> float:
	if samples.is_empty():
		return 0.0
	var ordered := samples.duplicate()
	ordered.sort()
	var index := clampi(ceili(float(ordered.size()) * 0.95) - 1, 0, ordered.size() - 1)
	return float(ordered[index])


func editable_layer_names() -> Array[String]:
	var result: Array[String] = []
	for layer_name in EDITABLE_LAYER_NAMES:
		result.append(str(layer_name))
	return result


func set_preview_note(note: String) -> void:
	if preview_note == note:
		return
	preview_note = note
	queue_redraw()
	_queue_sceneized_sync()


func set_map(
	new_districts: Array,
	width_m: float,
	height_m: float,
	selected: int,
	colors: Array,
	trails: Array = [],
	callouts: Array = [],
	event_effects: Array = [],
	monster_markers: Array = [],
	new_city_markers: Array = [],
	new_trade_route_markers: Array = [],
	new_trade_product: String = "",
	new_visual_layer_focus: String = "all"
) -> void:
	if not _public_resolution_camera_receipt.is_empty():
		_selection_before_public_camera = selected
	_last_legacy_trade_product = new_trade_product
	var visible_route_markers := _compose_optional_route_markers(new_districts)
	var visible_trade_product := _optional_route_selected_product()
	var previous_map_signature := _map_signature
	var previous_visual_signature := _visual_payload_signature
	var previous_structural_signature := _sceneized_structural_payload_signature(
		districts,
		selected_district,
		city_markers,
		trade_route_markers,
		trade_product,
		visual_layer_focus
	)
	super.set_map(
		new_districts,
		width_m,
		height_m,
		selected,
		colors,
		trails,
		callouts,
		event_effects,
		monster_markers,
		new_city_markers,
		visible_route_markers,
		visible_trade_product,
		new_visual_layer_focus
	)
	if previous_map_signature != _map_signature:
		_geometry_rebuild_count += 1
	if previous_map_signature == _map_signature and previous_visual_signature == _visual_payload_signature:
		return
	var structural_signature := _sceneized_structural_payload_signature(
		districts,
		selected_district,
		city_markers,
		trade_route_markers,
		trade_product,
		visual_layer_focus
	)
	if previous_map_signature != _map_signature or previous_structural_signature != structural_signature:
		_sceneized_projection_signature = _current_sceneized_projection_signature()
		_queue_sceneized_sync()
	else:
		_queue_sceneized_dynamic_sync()


func apply_v074_map_view_payload(payload: Dictionary) -> bool:
	var snapshot_variant: Variant = payload.get("snapshot", null)
	var surface_variant: Variant = payload.get("authoritative_surface", {})
	if not (snapshot_variant is Object) or not (surface_variant is Dictionary):
		return false
	if not set_v074_authoritative_surface(surface_variant as Dictionary):
		return false
	var snapshot := snapshot_variant as Object
	var snapshot_districts: Variant = snapshot.get("districts")
	var snapshot_palette: Variant = snapshot.get("palette")
	if not (snapshot_districts is Array) or not (snapshot_palette is Array):
		return false
	begin_sceneized_projection_batch()
	set_map(
		snapshot_districts as Array,
		float(snapshot.get("width_m")),
		float(snapshot.get("height_m")),
		int(snapshot.get("selected_district")),
		snapshot_palette as Array,
		snapshot.get("movement_trails") as Array,
		snapshot.get("action_callouts") as Array,
		snapshot.get("map_event_effects") as Array,
		snapshot.get("unit_markers") as Array,
		snapshot.get("city_markers") as Array,
		snapshot.get("route_markers") as Array,
		str(snapshot.get("selected_trade_product")),
		str(snapshot.get("selected_map_layer_focus"))
	)
	set_presentation_identity(
		int(snapshot.get("presentation_seed")),
		str(snapshot.get("geometry_fingerprint"))
	)
	var solar_variant: Variant = snapshot.get("solar_presentation")
	if solar_variant is Dictionary:
		set_solar_presentation_snapshot(solar_variant as Dictionary)
	set_preview_note("V0.7.4 authoritative planet")
	end_sceneized_projection_batch()
	return true


func set_v074_authoritative_surface(surface: Dictionary) -> bool:
	if str(surface.get("schema", "")) != "V074AuthoritativePlanetSurfaceV1":
		return false
	if str(surface.get("ruleset_id", "")) != "v0.7.4":
		return false
	var region_ids := surface.get("region_ids", []) as Array
	var boundaries := surface.get("region_boundary_lods_spherical", {}) as Dictionary
	if region_ids.is_empty() or boundaries.size() != region_ids.size():
		return false
	var next_fingerprint := str(surface.get("map_fingerprint", ""))
	var geometry_changed := next_fingerprint != str(_v074_authoritative_surface.get("map_fingerprint", ""))
	_v074_authoritative_surface = surface.duplicate(true)
	_v074_surface_apply_count += 1
	if geometry_changed:
		_v074_hit_test_cells = (surface.get("hit_test_cells", []) as Array).duplicate(true)
		_v074_region_index_by_id.clear()
		for index in range(region_ids.size()):
			_v074_region_index_by_id[str(region_ids[index])] = index
		_v074_geometry_rebuild_count += 1
	set_meta("v074_authoritative_planet_surface", true)
	_queue_sceneized_sync()
	return true


func v074_authoritative_surface_snapshot() -> Dictionary:
	return _v074_authoritative_surface.duplicate(true)


func v074_planet_debug_snapshot() -> Dictionary:
	return {
		"schema": "V074PlanetMapViewDebugV1",
		"authoritative_surface_connected": not _v074_authoritative_surface.is_empty(),
		"map_fingerprint": str(_v074_authoritative_surface.get("map_fingerprint", "")),
		"region_count": (_v074_authoritative_surface.get("region_ids", []) as Array).size(),
		"hit_test_cell_count": _v074_hit_test_cells.size(),
		"surface_apply_count": _v074_surface_apply_count,
		"authoritative_geometry_rebuild_count": _v074_geometry_rebuild_count,
		"lod_projection_update_count": _v074_lod_projection_update_count,
		"projection_fast_path_update_count": (
			_projection_fast_path_update_count
		),
		"active_boundary_lod": _v074_last_lod,
		"hit_test_count": _v074_hit_test_count,
		"camera_gameplay_mutation_count": 0,
		"camera_rng_draw_delta": 0,
		"authoritative_globe_projection_locked": (
			not _v074_authoritative_surface.is_empty()
		),
		"globe_radius": _globe_radius(),
		"view_zoom": _view_zoom,
		"target_view_zoom": _target_view_zoom,
		"presentation_generated_geometry_count": int(_v074_authoritative_surface.get("presentation_generated_geometry_count", 0)),
		"presentation_generated_terrain_count": int(_v074_authoritative_surface.get("presentation_generated_terrain_count", 0)),
	}


func _district_for_click_position(control_position: Vector2) -> int:
	if Rect2(Vector2.ZERO, size).has_point(control_position):
		var point := get_global_transform() * control_position
		# A label may sit outside its polygon. Read the visible badges in draw order.
		var count := mini(districts.size(), _sceneized_district_nodes.size())
		for index in range(count - 1, -1, -1):
			var label := _sceneized_district_nodes[index] as Control
			if not is_instance_valid(label) or not label.is_visible_in_tree():
				continue
			var local_point := label.get_global_transform().affine_inverse() * point
			if Rect2(Vector2.ZERO, label.size).has_point(local_point):
				return index
	return super._district_for_click_position(control_position)


func get_district_at_control_position(control_position: Vector2) -> int:
	if not _v074_authoritative_surface.is_empty():
		return _v074_authoritative_district_at_control_position(control_position)
	return super.get_district_at_control_position(control_position)


func _v074_authoritative_district_at_control_position(control_position: Vector2) -> int:
	if control_position.x < 0.0 or control_position.y < 0.0 or control_position.x > size.x or control_position.y > size.y:
		return -1
	_sync_projection_metrics_for_query()
	if _globe_blend() > 0.62 and control_position.distance_to(_globe_center()) > _globe_radius():
		return -1
	var world_position := _screen_to_globe_world(control_position) if _globe_blend() > 0.08 else _screen_to_world(control_position)
	var unit := _sphere_unit(world_position).normalized()
	if unit.length_squared() < 0.9:
		return -1
	_v074_hit_test_count += 1
	var best_index := -1
	var best_dot := -INF
	for cell_variant in _v074_hit_test_cells:
		if not (cell_variant is Dictionary):
			continue
		var cell := cell_variant as Dictionary
		var cell_unit := _v074_as_vector3(cell.get("unit_sphere", Vector3.ZERO)).normalized()
		var alignment := unit.dot(cell_unit)
		if alignment > best_dot:
			best_dot = alignment
			best_index = int(cell.get("region_index", -1))
	if best_index >= 0 and best_index < districts.size():
		return best_index
	var boundaries := _v074_authoritative_surface.get("region_boundary_lods_spherical", {}) as Dictionary
	var region_ids := _v074_authoritative_surface.get("region_ids", []) as Array
	for index in range(region_ids.size()):
		var lods := boundaries.get(str(region_ids[index]), {}) as Dictionary
		if _v074_spherical_polygon_contains(unit, lods.get("near", [])):
			return index
	return -1


func _district_sceneized_polygon_points(entry: Dictionary) -> PackedVector2Array:
	var lods_variant: Variant = entry.get("boundary_lods_spherical", null)
	if not (lods_variant is Dictionary):
		return _sceneized_polygon_points(entry.get("polygon", []))
	var lod_name := _v074_boundary_lod_name()
	var lods := lods_variant as Dictionary
	var boundary: Variant = lods.get(lod_name, lods.get("near", []))
	var world_polygon: Array = []
	if boundary is Array or boundary is PackedVector3Array:
		for point_variant in boundary:
			var unit := _v074_as_vector3(point_variant).normalized()
			if unit.length_squared() > 0.9:
				world_polygon.append(_world_from_sphere_unit(unit))
	_v074_last_lod = lod_name
	_v074_lod_projection_update_count += 1
	if _globe_blend() <= 0.001:
		return _v074_local_unwrapped_polygon(
			entry.get("center", Vector2.ZERO),
			world_polygon
		)
	return _sceneized_polygon_points(world_polygon)


func _v074_local_unwrapped_polygon(
	center_variant: Variant,
	world_polygon: Array
) -> PackedVector2Array:
	if not (center_variant is Vector2) or world_polygon.size() < 3:
		return _screen_polygon(world_polygon)
	var center := center_variant as Vector2
	var center_screen := _world_to_screen(center)
	var result := PackedVector2Array()
	for point_variant in world_polygon:
		if not (point_variant is Vector2):
			continue
		var point := point_variant as Vector2
		result.append(center_screen + _surface_delta(center, point) * _scale)
	return result


func _v074_boundary_lod_name() -> String:
	if _view_zoom >= 1.42 or _globe_blend() < 0.32:
		return "near"
	if _view_zoom >= 0.94 or _globe_blend() < 0.78:
		return "medium"
	return "far"


func _v074_spherical_polygon_contains(point: Vector3, boundary_variant: Variant) -> bool:
	if not (boundary_variant is Array or boundary_variant is PackedVector3Array):
		return false
	var boundary_size := int(boundary_variant.size())
	if boundary_size < 3:
		return false
	var winding := 0.0
	for index in range(boundary_size):
		var a := _v074_as_vector3(boundary_variant[index]).normalized()
		var b := _v074_as_vector3(boundary_variant[(index + 1) % boundary_size]).normalized()
		var tangent_a := (a - point * point.dot(a)).normalized()
		var tangent_b := (b - point * point.dot(b)).normalized()
		if tangent_a.length_squared() < 0.9 or tangent_b.length_squared() < 0.9:
			continue
		winding += atan2(point.dot(tangent_a.cross(tangent_b)), tangent_a.dot(tangent_b))
	return absf(winding) > PI


func _v074_as_vector3(value: Variant) -> Vector3:
	if value is Vector3:
		return value as Vector3
	if value is Array and (value as Array).size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	if value is Dictionary:
		var source := value as Dictionary
		return Vector3(float(source.get("x", 0.0)), float(source.get("y", 0.0)), float(source.get("z", 0.0)))
	return Vector3.ZERO


func set_optional_route_selection(product_id: String) -> bool:
	if optional_route_presentation_service == null:
		return false
	var selected := false
	if product_id.strip_edges().is_empty():
		if optional_route_presentation_service.has_method("hide_routes"):
			optional_route_presentation_service.call("hide_routes")
	else:
		selected = bool(optional_route_presentation_service.call("select_product", product_id)) if optional_route_presentation_service.has_method("select_product") else false
	_apply_optional_route_presentation()
	return selected


func set_optional_route_panorama() -> void:
	if optional_route_presentation_service != null:
		optional_route_presentation_service.call("select_all_products")
		_apply_optional_route_presentation()


func hide_optional_route_presentation() -> void:
	set_optional_route_selection("")


func reset_optional_route_presentation_for_new_run() -> void:
	_optional_route_public_snapshot = {
		"available": false,
		"public_revision": -1,
		"selected_commodity_id": "",
		"rows": [],
	}
	_optional_route_world_effective_seconds = -1.0
	_optional_route_source_explicit = false
	_optional_route_geometry_by_route_id = {}
	if optional_route_presentation_service != null and optional_route_presentation_service.has_method("reset_for_new_run"):
		optional_route_presentation_service.call("reset_for_new_run")
	_apply_optional_route_presentation()


func set_optional_route_public_snapshot(snapshot: Dictionary, world_effective_seconds := -1.0) -> void:
	_optional_route_public_snapshot = snapshot.duplicate(true)
	_optional_route_world_effective_seconds = world_effective_seconds
	_optional_route_source_explicit = true
	_apply_optional_route_presentation()


func set_optional_route_public_summaries(summaries: Array, world_effective_seconds := -1.0) -> void:
	var public_revision := 0
	for summary_variant in summaries:
		if summary_variant is Dictionary:
			public_revision = maxi(public_revision, int((summary_variant as Dictionary).get("public_revision", 0)))
	set_optional_route_public_snapshot({
		"available": true,
		"public_revision": public_revision,
		"selected_commodity_id": "",
		"rows": summaries,
	}, world_effective_seconds)


func clear_optional_route_public_snapshot() -> void:
	_optional_route_public_snapshot = {
		"available": false,
		"public_revision": -1,
		"selected_commodity_id": "",
		"rows": [],
	}
	_optional_route_world_effective_seconds = -1.0
	_optional_route_source_explicit = false
	_apply_optional_route_presentation()


func clear_optional_route_public_summaries() -> void:
	clear_optional_route_public_snapshot()


func set_optional_route_public_geometry(geometry_by_route_id: Dictionary) -> void:
	_optional_route_geometry_by_route_id = geometry_by_route_id.duplicate(true)
	_apply_optional_route_presentation()


func optional_route_presentation_snapshot() -> Dictionary:
	var local_state: Dictionary = {}
	var service_debug: Dictionary = {}
	if optional_route_presentation_service != null:
		if optional_route_presentation_service.has_method("local_state_snapshot"):
			local_state = optional_route_presentation_service.call("local_state_snapshot") as Dictionary
		if optional_route_presentation_service.has_method("debug_snapshot"):
			service_debug = optional_route_presentation_service.call("debug_snapshot") as Dictionary
	return {
		"local_state": local_state.duplicate(true),
		"service": service_debug.duplicate(true),
		"visible_route_count": trade_route_markers.size(),
		"visible_product_id": trade_product,
		"legacy_input_product_id": _last_legacy_trade_product,
		"explicit_public_source": _optional_route_source_explicit,
	}


func has_goods_flow_report() -> bool:
	return optional_route_presentation_service != null and optional_route_presentation_service.has_selected_flow_report()


func _compose_optional_route_markers(district_source: Array = districts) -> Array:
	if optional_route_presentation_service == null or not optional_route_presentation_service.has_method("compose_visible_snapshot"):
		return []
	var had_report := has_goods_flow_report()
	var value: Variant = optional_route_presentation_service.call(
		"compose_visible_snapshot",
		_optional_route_public_snapshot,
		_optional_route_world_effective_seconds
	)
	var markers := _materialize_optional_route_geometry((value as Array).duplicate(true), district_source) if value is Array else []
	if markers.size() != trade_route_markers.size() or had_report != has_goods_flow_report():
		goods_flow_count_changed.emit(markers.size())
	return markers


func _materialize_optional_route_geometry(markers: Array, district_source: Array = districts) -> Array:
	var result: Array = []
	for marker_variant in markers:
		if not (marker_variant is Dictionary):
			continue
		var marker := (marker_variant as Dictionary).duplicate(true)
		var points := _route_points(marker.get("points", []))
		if points.size() < 2:
			var flow_kind := str(marker.get("flow_kind", ""))
			if flow_kind == "ambient_consumption":
				points = _ambient_region_points(
					str(marker.get("from_region_id", "")),
					str(marker.get("to_region_id", "")),
					district_source
				)
			else:
				var route_id := str(marker.get("route_id", ""))
				points = _optional_route_geometry_points(
					_optional_route_geometry_by_route_id.get(route_id, []),
					district_source
				)
		if points.size() < 2:
			continue
		if str(marker.get("flow_kind", "")) == "ambient_consumption" and points.size() != 2:
			continue
		marker["points"] = points
		result.append(marker)
	return result


func _optional_route_geometry_points(value: Variant, district_source: Array) -> Array[Vector2]:
	if value is Array:
		return _route_points(value)
	if not (value is Dictionary):
		return []
	var source := value as Dictionary
	var points: Array[Vector2] = []
	var ordered_region_ids: Array = source.get("ordered_region_ids", []) if source.get("ordered_region_ids", []) is Array else []
	for region_id_variant in ordered_region_ids:
		var center: Variant = _region_center_for_public_id(str(region_id_variant), district_source)
		if center is Vector2:
			points.append(center as Vector2)
		else:
			return []
	return points


func _ambient_region_points(from_region_id: String, to_region_id: String, district_source: Array = districts) -> Array[Vector2]:
	var from_position: Variant = _region_center_for_public_id(from_region_id, district_source)
	var to_position: Variant = _region_center_for_public_id(to_region_id, district_source)
	if from_position == null or to_position == null:
		return []
	var points: Array[Vector2] = []
	points.append(from_position as Vector2)
	points.append(to_position as Vector2)
	return points


func _region_center_for_public_id(region_id: String, district_source: Array = districts) -> Variant:
	if region_id.is_empty():
		return null
	for index in range(district_source.size()):
		if not (district_source[index] is Dictionary):
			continue
		var district := district_source[index] as Dictionary
		var candidate_id := ""
		for key in ["region_id", "district_id", "id"]:
			candidate_id = str(district.get(key, "")).strip_edges()
			if not candidate_id.is_empty():
				break
		if candidate_id != region_id:
			continue
		var center_variant: Variant = district.get("center", null)
		if center_variant is Vector2:
			return center_variant
	return null


func _optional_route_selected_product() -> String:
	if optional_route_presentation_service == null:
		return ""
	return str(optional_route_presentation_service.get("selected_trade_product_id")) if bool(optional_route_presentation_service.get("route_view_enabled")) else ""


func _apply_optional_route_presentation() -> void:
	var visible_route_markers := _compose_optional_route_markers()
	var visible_trade_product := _optional_route_selected_product()
	super.set_map(
		districts,
		map_width_m,
		map_height_m,
		selected_district,
		palette,
		movement_trails,
		action_callouts,
		map_event_effects,
		auto_monster_markers,
		city_markers,
		visible_route_markers,
		visible_trade_product,
		visual_layer_focus
	)
	_sceneized_projection_signature = _current_sceneized_projection_signature()
	_queue_sceneized_sync()


func set_presentation_identity(presentation_seed: int, geometry_fingerprint: String) -> void:
	_presentation_seed = presentation_seed
	_geometry_fingerprint = geometry_fingerprint
	_update_sceneized_projection_nodes()


func planet_surface_presentation_snapshot() -> Dictionary:
	var center_lon_lat := _world_to_lon_lat(_view_center_m)
	var solar_regions: Array = []
	for district_variant in districts:
		var district := district_variant as Dictionary
		solar_regions.append({
			"region_id": str(district.get("region_id", "")),
			"sunlit": bool(district.get("sunlit", false)),
			"facility_efficiency_multiplier": float(district.get("facility_efficiency_multiplier", 1.0)),
		})
	var authoritative_sun: Variant = _public_solar_snapshot.get(
		"sun_direction",
		_v074_authoritative_surface.get("sun_direction", Vector3.RIGHT)
	)
	return {
		"camera_lon_rad": center_lon_lat.x,
		"camera_lat_rad": center_lon_lat.y,
		"sun_turn_ppm": int(_public_solar_snapshot.get("sun_turn_ppm", 0)),
		"sun_direction": _v074_as_vector3(authoritative_sun).normalized(),
		"presentation_seed": _presentation_seed,
		"geometry_fingerprint": _geometry_fingerprint,
		"solar_regions": solar_regions,
		"terrain_surface_samples": _v074_authoritative_surface.get("terrain_surface_samples", []),
		"terrain_by_region": _v074_authoritative_surface.get("terrain_by_region", {}),
		"geography_complexity": str(_v074_authoritative_surface.get("geography_complexity", "STANDARD")),
		"land_ocean_profile": str(_v074_authoritative_surface.get("land_ocean_profile", "BALANCED")),
		"authoritative_surface_connected": not _v074_authoritative_surface.is_empty(),
	}


func reset_to_planet_overview() -> void:
	super.reset_to_planet_overview()
	_sceneized_projection_signature = _current_sceneized_projection_signature()
	call_deferred("_update_sceneized_projection_nodes")


func focus_district(index: int, keep_zoom: bool = true) -> void:
	super.focus_district(index, keep_zoom)
	_sceneized_projection_signature = _current_sceneized_projection_signature()
	call_deferred("_update_sceneized_projection_nodes")


func focus_public_resolution_district(index: int, receipt_id: String) -> void:
	if index < 0 or index >= districts.size():
		return
	# Several consecutive public visits may share the same player selection.
	if _public_resolution_camera_receipt.is_empty():
		_selection_before_public_camera = selected_district
	focus_district(index, true)
	_public_resolution_camera_receipt = receipt_id


func reset_public_resolution_camera() -> void:
	if not _public_resolution_camera_receipt.is_empty():
		_cancel_focus_rotation()
		_mark_interaction_detail_dirty()
		queue_redraw()
	_selection_before_public_camera = -1


func release_public_resolution_camera(batch_id: String) -> void:
	if batch_id.is_empty() or not _public_resolution_camera_receipt.begins_with("receipt." + batch_id + ".anonymous."):
		return
	_public_resolution_camera_receipt = ""
	if _focus_rotation_active():
		_cancel_focus_rotation()
	# A public visit temporarily selected its district for the open reveal.
	# Restore the player's selection without refocusing; a subsequent refresh
	# of the same hand/region can now update its overlay in place.
	selected_district = _selection_before_public_camera
	_sceneized_projection_signature = _current_sceneized_projection_signature()
	call_deferred("_update_sceneized_projection_nodes")
	_mark_interaction_detail_dirty()
	queue_redraw()


func _start_focus_rotation(target_center_m: Vector2, district_index: int) -> void:
	_public_resolution_camera_receipt = ""
	super._start_focus_rotation(target_center_m, district_index)


func _cancel_focus_rotation() -> void:
	_public_resolution_camera_receipt = ""
	super._cancel_focus_rotation()


func _notify_camera_presentation_interaction(kind: String) -> void:
	_public_resolution_camera_receipt = ""
	super._notify_camera_presentation_interaction(kind)


func region_global_screen_anchor(region_id: String) -> Dictionary:
	"""Return one live presentation anchor without exposing map authority."""
	if region_id.is_empty():
		return {}
	for index in range(districts.size()):
		var district := districts[index] as Dictionary
		if str(district.get("region_id", district.get("id", ""))) != region_id:
			continue
		if _sceneized_projection_batch_depth > 0:
			_sync_projection_metrics_for_query()
		var projection := _sceneized_world_projection(
			district.get("center", Vector2.ZERO)
		)
		var local_position := projection.get("position", Vector2.ZERO) as Vector2
		return {
			"region_id": region_id,
			"region_index": index,
			"visible": bool(projection.get("visible", true)),
			"local_position": local_position,
			"global_position": get_global_transform_with_canvas() * local_position,
		}
	return {}


func zoom_to_local_projection() -> void:
	super.zoom_to_local_projection()
	_sceneized_projection_signature = _current_sceneized_projection_signature()
	call_deferred("_update_sceneized_projection_nodes")


func set_solar_presentation_snapshot(snapshot: Dictionary) -> bool:
	_public_solar_snapshot = snapshot.duplicate(true)
	_update_sceneized_projection_nodes()
	if solar_camera_controller == null or not solar_camera_controller.has_method("apply_public_solar_snapshot"):
		return false
	# Outside the explicit same-payload outer chain, preserve the original
	# geometry-before-callback edge. Only the exact verified public callback
	# below can observe immediate fields while node construction waits for end.
	if _v076_can_defer_same_chain_solar_flush():
		_v076_same_chain_solar_flush_deferral_count += 1
	else:
		_flush_sceneized_projection_batch_pending()
	return bool(solar_camera_controller.call("apply_public_solar_snapshot", snapshot))


func set_weather_overlay_view_model(view_model: Dictionary) -> bool:
	if weather_layer == null or not weather_layer.has_method("set_overlay_view_model"):
		return false
	var applied := bool(weather_layer.call("set_overlay_view_model", view_model))
	_sync_weather_overlay_layout()
	return applied


func set_weather_overlay_motion_mode(mode: String) -> void:
	if weather_layer != null and weather_layer.has_method("set_motion_mode"):
		weather_layer.call("set_motion_mode", mode)


func focus_weather_region(region_index: int) -> bool:
	if region_index < 0 or region_index >= districts.size():
		return false
	focus_district(region_index, true)
	district_selected.emit(region_index)
	grab_focus()
	return true


func weather_overlay_debug_snapshot() -> Dictionary:
	if weather_layer == null or not weather_layer.has_method("debug_snapshot"):
		return {}
	var snapshot_variant: Variant = weather_layer.call("debug_snapshot")
	return (snapshot_variant as Dictionary).duplicate(true) if snapshot_variant is Dictionary else {}


func set_solar_camera_motion_mode(mode: String) -> void:
	if solar_camera_controller != null and solar_camera_controller.has_method("set_motion_mode"):
		solar_camera_controller.call("set_motion_mode", mode)


func request_solar_camera_return() -> void:
	if solar_camera_controller != null and solar_camera_controller.has_method("request_return_to_sun"):
		solar_camera_controller.call("request_return_to_sun")


func solar_camera_debug_snapshot() -> Dictionary:
	if solar_camera_controller == null or not solar_camera_controller.has_method("debug_snapshot"):
		return {}
	var snapshot_variant: Variant = solar_camera_controller.call("debug_snapshot")
	return (snapshot_variant as Dictionary).duplicate(true) if snapshot_variant is Dictionary else {}


func get_sceneization_debug_snapshot() -> Dictionary:
	var present_layers: Array[String] = []
	for layer_name in EDITABLE_LAYER_NAMES:
		if get_node_or_null(NodePath(layer_name)) != null:
			present_layers.append(str(layer_name))
	var snapshot := {
		"component": "PlanetMapView",
		"extends_runtime_map_view": true,
		"district_count": districts.size(),
		"selected_district": selected_district,
		"has_map_data": not districts.is_empty(),
		"editable_layers": present_layers,
		"preview_note": preview_note,
		"presentation_seed": _presentation_seed,
		"geometry_fingerprint": _geometry_fingerprint,
		"geometry_rebuild_count": _geometry_rebuild_count,
		"projection_update_count": _projection_update_count,
		"planet_interaction_frame_p95_ms": _frame_p95(_interaction_frame_samples),
		"planet_idle_frame_p95_ms": _frame_p95(_idle_frame_samples),
		"interaction_frame_sample_count": _interaction_frame_samples.size(),
		"idle_frame_sample_count": _idle_frame_samples.size(),
		"runtime_focus_kind": str(get_meta("runtime_focus_kind", "")),
	}
	snapshot["solar_camera"] = solar_camera_debug_snapshot()
	snapshot["weather_overlay"] = weather_overlay_debug_snapshot()
	snapshot["optional_route_presentation"] = optional_route_presentation_snapshot()
	snapshot["v074_authoritative_planet"] = v074_planet_debug_snapshot()
	snapshot.merge(get_sceneized_child_snapshot(), true)
	return snapshot


func get_sceneized_child_snapshot() -> Dictionary:
	var facility_marker_debug: Array[Dictionary] = []
	for node_variant in _sceneized_city_marker_nodes:
		var node := node_variant as Control
		if not is_instance_valid(node) or not node.has_method("debug_snapshot"):
			continue
		facility_marker_debug.append(node.call("debug_snapshot") as Dictionary)
	return {
		"globe_backdrop_sceneized": _underlay_component_sceneized(globe_backdrop, "PlanetGlobeBackdrop"),
		"orbit_guide_sceneized": _underlay_component_sceneized(orbit_guide, "PlanetOrbitGuide"),
		"focus_range_overlay_sceneized": _underlay_component_sceneized(focus_range_overlay, "PlanetFocusRangeOverlay"),
		"scale_hint_sceneized": _underlay_component_sceneized(scale_hint, "PlanetMapScaleHint"),
		"sceneized_visual_cutover_enabled": sceneized_visual_cutover_enabled,
		"legacy_draw_fallback_enabled": legacy_draw_fallback_enabled,
		"legacy_draw_fallback_used": legacy_draw_fallback_used,
		"district_polygon_count": _live_node_count(_sceneized_district_polygon_nodes),
		"district_node_count": _live_node_count(_sceneized_district_nodes),
		"district_label_intersection_count": _district_label_intersection_count(),
		"route_segment_count": _live_node_count(_sceneized_route_segment_nodes),
		"movement_trail_count": _live_node_count(_sceneized_movement_trail_nodes),
		"city_marker_count": _live_node_count(_sceneized_city_marker_nodes),
		"facility_marker_debug": facility_marker_debug,
		"facility_presentation_request_count": (
			_facility_presentation_request_count
		),
		"facility_presentation_accepted_count": (
			_facility_presentation_accepted_count
		),
		"facility_presentation_pending_count": (
			_pending_facility_commit_animations.size()
		),
		"facility_presentation_active_count": (
			_facility_presentation_active.size()
		),
		"facility_presentation_started_count": (
			_facility_presentation_started_count
		),
		"facility_presentation_finished_count": (
			_facility_presentation_finished_count
		),
		"facility_presentation_finished_registry_count": (
			_facility_presentation_finished.size()
		),
		"facility_presentation_rejected_registry_count": (
			_facility_presentation_rejected.size()
		),
		"facility_presentation_duplicate_count": (
			_facility_presentation_duplicate_count
		),
		"facility_presentation_collision_count": (
			_facility_presentation_collision_count
		),
		"facility_presentation_rejection_count": (
			_facility_presentation_rejection_count
		),
		"facility_presentation_destination_parity_failure_count": (
			_facility_presentation_destination_parity_failure_count
		),
		"facility_presentation_cue_counts": (
			_facility_presentation_cue_counts.duplicate(true)
		),
		"facility_presentation_evidence": (
			_facility_presentation_evidence.duplicate(true)
		),
		"facility_presentation_gameplay_mutation_count": 0,
		"facility_presentation_rng_draw_delta": 0,
		"facility_presentation_authority_sequence_delta": 0,
		"facility_presentation_facility_state_mutation_count": 0,
		"presentation_motion_policy": presentation_motion_policy_snapshot(),
		"monster_token_count": _live_node_count(_sceneized_monster_token_nodes),
		"route_marker_count": _live_node_count(_sceneized_route_marker_nodes),
		"selection_marker_count": _live_node_count(_sceneized_selection_nodes),
		"map_event_effect_count": _live_node_count(_sceneized_map_event_effect_nodes),
		"action_callout_count": _live_node_count(_sceneized_action_callout_nodes),
		"selected_marker_visible": _live_node_count(_sceneized_selection_nodes) > 0,
		"draw_backed_surfaces": _draw_backed_surfaces(),
		"remaining_draw_backed_surfaces": _remaining_draw_backed_surfaces(),
		"sceneized_layers": {
			"globe_backdrop": "PlanetGlobeBackdrop",
			"orbit_guide": "PlanetOrbitGuide",
			"focus_range_overlay": "PlanetFocusRangeOverlay",
			"scale_hint": "PlanetMapScaleHint",
			"district_polygons": "PlanetDistrictPolygon",
			"districts": "PlanetDistrictNode",
			"route_segments": "PlanetRouteSegment",
			"movement_trails": "PlanetMovementTrail",
			"cities": "PlanetCityMarker",
			"monsters": "PlanetMonsterToken",
			"routes": "PlanetRouteMarker",
			"selection": "PlanetSelectionRing",
			"event_effects": "PlanetMapEventEffect",
			"action_callouts": "PlanetActionCallout",
		},
	}


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_queue_sceneized_sync()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		prepare_bounded_fullscreen_open()


# Only the Board's exact native fullscreen target may defer hidden scene nodes.
# All source snapshots, setters, authorization, solar and targeting fields remain
# synchronous. Embedded/derived/unbound maps and active receipt consumers retain
# the original chain. A hidden view has no visual event to display.
func _v076_native_fullscreen_board() -> Node:
	if get_script() != load("res://scripts/ui/planet_map_view.gd") 			or str(get_meta("v076_map_presentation_role", "")) != "fullscreen":
		return null
	var board_id := int(get_meta("v076_map_presentation_board_id", 0))
	var board := instance_from_id(board_id) as Node
	if not is_instance_valid(board) 			or board.get_script() != load("res://scripts/ui/planet_board.gd") 			or board.get("_fullscreen_map_target") != self 			or board.get("fullscreen_map_view") != self:
		return null
	return board


func _v076_defer_hidden_sceneized_work() -> bool:
	if _v076_fullscreen_hydrating or not is_inside_tree() 			or is_visible_in_tree():
		return false
	var board := _v076_native_fullscreen_board()
	if board == null:
		return false
	var overlay := board.get("fullscreen_overlay") as Control
	if not is_instance_valid(overlay) or overlay.is_visible_in_tree():
		return false
	# Do not delay any accepted facility cue's real completion consumer.
	if not _pending_facility_commit_animations.is_empty() 			or not _facility_presentation_active.is_empty():
		return false
	_v076_hidden_sceneized_dirty = true
	_v076_hidden_sceneized_deferral_count += 1
	return true


# The normal Board button invokes this synchronously before showing the overlay.
# Thus no stale/part-built region can receive input. The visibility notification
# also protects an existing programmatic show; no authority or payload is fetched.
func prepare_bounded_fullscreen_open() -> void:
	if _v076_fullscreen_hydrating or _v076_native_fullscreen_board() == null:
		return
	if not _v076_hidden_sceneized_dirty 			and not _sceneized_sync_queued and not _sceneized_dynamic_sync_queued:
		return
	_v076_fullscreen_hydrating = true
	_sync_sceneized_map_children()
	_v076_hidden_sceneized_dirty = false
	_v076_fullscreen_hydration_count += 1
	_v076_fullscreen_hydrating = false


# Primitive diagnostics are read only at explicit acceptance boundaries.
func bounded_ui_refresh_debug_snapshot() -> Dictionary:
	return {
		"enabled": true,
		"fullscreen_role": _v076_native_fullscreen_board() != null,
		"visible": is_visible_in_tree(),
		"dirty": _v076_hidden_sceneized_dirty,
		"hidden_deferral_count": _v076_hidden_sceneized_deferral_count,
		"fullscreen_hydration_count": _v076_fullscreen_hydration_count,
		"full_sync_queued": _sceneized_sync_queued,
		"dynamic_sync_queued": _sceneized_dynamic_sync_queued,
		"district_node_count": _live_node_count(_sceneized_district_nodes),
		"district_polygon_count": _live_node_count(_sceneized_district_polygon_nodes),
		"authority_reads": 0,
		"authority_writes": 0,
	}

func _queue_sceneized_sync() -> void:
	if _v076_defer_hidden_sceneized_work():
		return
	if _sceneized_sync_queued:
		return
	_sceneized_sync_queued = true
	call_deferred("_sync_sceneized_map_children")


func _queue_sceneized_dynamic_sync() -> void:
	if _v076_defer_hidden_sceneized_work():
		return
	if _sceneized_sync_queued or _sceneized_dynamic_sync_queued:
		return
	_sceneized_dynamic_sync_queued = true
	call_deferred("_sync_sceneized_dynamic_children")


# Scope only one synchronous payload/setter chain; state setters stay immediate.
func begin_sceneized_projection_batch() -> void:
	_sceneized_projection_batch_depth += 1


func end_sceneized_projection_batch() -> void:
	if _sceneized_projection_batch_depth <= 0:
		return
	_sceneized_projection_batch_depth -= 1
	if _sceneized_projection_batch_depth > 0:
		return
	_flush_sceneized_projection_batch_pending()


func _flush_sceneized_projection_batch_pending() -> void:
	if not _sceneized_projection_update_pending:
		return
	# Clear before calling: a reentrant request cannot be lost behind this flush.
	_sceneized_projection_update_pending = false
	_update_sceneized_projection_nodes_immediate()


func _update_sceneized_projection_nodes() -> void:
	if not is_inside_tree() or districts.is_empty():
		return
	if _sceneized_projection_batch_depth > 0:
		_sceneized_projection_update_pending = true
		return
	_update_sceneized_projection_nodes_immediate()


func _update_sceneized_projection_nodes_immediate() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_update_sceneized_projection_nodes_immediate()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_update_sceneized_projection_nodes_immediate()
	_v076_record_motion_cpu("planet_projection_nodes_immediate", Time.get_ticks_usec() - started_usec)

func _v076_cpu_body_update_sceneized_projection_nodes_immediate() -> void:
	if _v076_defer_hidden_sceneized_work():
		return
	if not is_inside_tree() or districts.is_empty():
		return
	if _sceneized_district_polygon_nodes.size() != districts.size() \
			or _sceneized_district_nodes.size() != districts.size() \
			or _sceneized_city_marker_nodes.size() != city_markers.size():
		_queue_sceneized_sync()
		return
	_sync_projection_metrics_for_query()
	_sync_underlay_components()
	var compact_nonselected := _sceneized_nonselected_labels_compact()
	var city_compact := not _should_draw_table_token_labels()
	var city_positions := _city_marker_screen_positions(city_compact)
	var label_positions := _district_label_positions(compact_nonselected, city_positions, city_compact)
	for index in range(districts.size()):
		var entry := districts[index] as Dictionary
		var center_projection := _sceneized_world_projection(entry.get("center", Vector2.ZERO))
		var points := _district_sceneized_polygon_points(entry)
		var polygon_node := _sceneized_district_polygon_nodes[index] as Control
		if polygon_node != null and is_instance_valid(polygon_node):
			if polygon_node.has_method("update_projection"):
				polygon_node.call("update_projection", points)
				_projection_fast_path_update_count += 1
			else:
				polygon_node.call("configure", {
					"index": index,
					"name": str(entry.get("name", "District")),
					"screen_points": points,
					"selected": index == selected_district,
					"sunlit": bool(entry.get("sunlit", false)),
					"legal_target": bool(entry.get("legal_target", true)),
					"efficiency_multiplier": float(entry.get("facility_efficiency_multiplier", 1.0)),
					"accent": _palette_hex(index),
				})
			polygon_node.visible = bool(center_projection.get("visible", true)) and points.size() >= 3
		var district_node := _sceneized_district_nodes[index] as Control
		if district_node != null and is_instance_valid(district_node):
			var label_position := label_positions.get(
				index,
				center_projection.get("position", Vector2.ZERO)
			) as Vector2
			var compact_label := (
				compact_nonselected and index != selected_district
			)
			var used_fast_path := false
			if district_node.has_method("update_projection"):
				used_fast_path = bool(district_node.call(
					"update_projection",
					label_position,
					compact_label
				))
			if used_fast_path:
				_projection_fast_path_update_count += 1
			else:
				district_node.call("configure", {
					"index": index,
					"name": str(entry.get("name", "District")),
					"terrain": str(entry.get("terrain", "surface")),
					"hp": int(entry.get("hp", 0)),
					"panic": int(entry.get("panic", 0)),
					"products": entry.get("products", []),
					"screen_position": label_position,
					"selected": index == selected_district,
					"compact": compact_label,
					"sunlit": bool(entry.get("sunlit", false)),
					"legal_target": bool(entry.get("legal_target", true)),
					"accent": _palette_hex(index),
				})
			district_node.visible = bool(center_projection.get("visible", true))
	for index in range(city_markers.size()):
		var marker := city_markers[index] as Dictionary
		var projection := _sceneized_world_projection(marker.get("position", Vector2.ZERO))
		var city_node := _sceneized_city_marker_nodes[index] as Control
		if city_node != null and is_instance_valid(city_node):
			var city_position := city_positions.get(
				index,
				projection.get("position", Vector2.ZERO)
			) as Vector2
			var used_fast_path := false
			if city_node.has_method("update_projection"):
				used_fast_path = bool(city_node.call(
					"update_projection",
					city_position,
					city_compact,
					marker
				))
			if used_fast_path:
				_projection_fast_path_update_count += 1
			else:
				city_node.call("configure", {
					"screen_position": city_position,
					"tag": str(marker.get("tag", "C")),
					"level": int(marker.get("level", 1)),
					"products": marker.get("products", []),
					"accent": _color_to_hex(marker.get("tag_color", Color("#38bdf8"))),
					"active": bool(marker.get("active", true)),
					"asset_key": str(marker.get("asset_key", "")),
					"marker_id": str(marker.get("marker_id", marker.get("facility_id", marker.get("slot_id", "")))),
					"region_id": str(marker.get("region_id", "")),
					"facility_id": str(marker.get("facility_id", "")),
					"slot_id": str(marker.get("slot_id", "")),
					"facility_type": str(marker.get("facility_type", "city")),
					"shape_kind": str(marker.get("shape_kind", marker.get("facility_type", "city"))),
					"damage_points": int(marker.get("damage_points", 0)),
					"damage_revision": int(marker.get("damage_revision", 0)),
					"compact": city_compact,
				})
			city_node.visible = bool(projection.get("visible", true))
	if selected_district >= 0 and selected_district < districts.size():
		if _sceneized_selection_nodes.size() != 1:
			_queue_sceneized_sync()
			return
		var selected_entry := districts[selected_district] as Dictionary
		var selected_projection := _sceneized_world_projection(selected_entry.get("center", Vector2.ZERO))
		var selection_node := _sceneized_selection_nodes[0] as Control
		if selection_node != null and is_instance_valid(selection_node):
			selection_node.call("configure", {
				"index": selected_district,
				"name": str(selected_entry.get("name", "Selected region")),
				"detail": "当前焦点｜%s" % _terrain_display_label(str(selected_entry.get("terrain", "地表区"))),
				"screen_position": selected_projection.get("position", Vector2.ZERO),
				"accent": "#facc15",
			})
			selection_node.visible = bool(selected_projection.get("visible", true))
	elif not _sceneized_selection_nodes.is_empty():
		_queue_sceneized_sync()
		return
	_update_trade_route_projection()
	_update_public_impact_positions()
	_update_ground_visit_positions()
	_sync_weather_overlay_layout()
	_projection_update_count += 1


func _sync_sceneized_map_children() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_sync_sceneized_map_children()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_sync_sceneized_map_children()
	_v076_record_motion_cpu("planet_sceneized_full_sync", Time.get_ticks_usec() - started_usec)


func _v076_cpu_body_sync_sceneized_map_children() -> void:
	_sceneized_sync_queued = false
	_sceneized_dynamic_sync_queued = false
	if _v076_defer_hidden_sceneized_work():
		return
	if not is_inside_tree():
		return
	_configure_editable_layers()
	_sync_projection_metrics_for_query()
	_sync_underlay_components()
	var reuse_static_districts := _v076_can_reuse_static_district_nodes()
	var polygon_pool: Array[Node] = []
	var district_pool: Array[Node] = []
	if reuse_static_districts:
		polygon_pool = _sceneized_district_polygon_nodes.duplicate()
		district_pool = _sceneized_district_nodes.duplicate()
		var retained: Array[Node] = []
		retained.append_array(polygon_pool)
		retained.append_array(district_pool)
		_clear_sceneized_map_children(retained)
		_sync_district_polygons(polygon_pool)
		_v076_static_district_reuse_full_hit_count += 1
	else:
		if OS.get_environment("V076_STATIC_DISTRICT_NODE_REUSE") == "1":
			_v076_static_district_reuse_fallback_count += 1
		_clear_sceneized_map_children()
		_sync_district_polygons()
	_sync_weather_overlay_layout()
	_sync_route_segments()
	_sync_movement_trails()
	_sync_route_markers()
	if reuse_static_districts:
		_sync_district_nodes(district_pool)
	else:
		_sync_district_nodes()
	_sync_city_markers()
	_sync_monster_tokens()
	_sync_selection_marker()
	_update_trade_route_projection()
	_sync_map_event_effects()
	_sync_action_callouts()
	_sceneized_projection_signature = _current_sceneized_projection_signature()


func _sync_sceneized_dynamic_children() -> void:
	if not _v076_motion_cpu_profile_enabled:
		_v076_cpu_body_sync_sceneized_dynamic_children()
		return
	var started_usec := Time.get_ticks_usec()
	_v076_cpu_body_sync_sceneized_dynamic_children()
	_v076_record_motion_cpu("planet_sceneized_dynamic_sync", Time.get_ticks_usec() - started_usec)


func _v076_cpu_body_sync_sceneized_dynamic_children() -> void:
	if not _sceneized_dynamic_sync_queued:
		return
	_sceneized_dynamic_sync_queued = false
	if _v076_defer_hidden_sceneized_work():
		return
	if not is_inside_tree():
		return
	_sync_projection_metrics_for_query()
	_clear_sceneized_node_list(_sceneized_movement_trail_nodes)
	_clear_sceneized_node_list(_sceneized_monster_token_nodes)
	_clear_sceneized_node_list(_sceneized_map_event_effect_nodes)
	_clear_sceneized_node_list(_sceneized_action_callout_nodes)
	# Facility commit cues are queued through the existing map projection owner;
	# refresh the existing marker consumer on this dynamic edge so the pending
	# presentation request reaches the actual marker Control.
	_sync_city_markers()
	_sync_movement_trails()
	_sync_monster_tokens()
	_sync_map_event_effects()
	_sync_action_callouts()


func render_model_debug_payload() -> Dictionary:
	return _build_render_model_payload()


func _sync_district_polygons(reused_nodes: Array[Node] = []) -> void:
	_sceneized_district_polygon_nodes.clear()
	if district_layer == null:
		return
	for index in range(districts.size()):
		var entry: Dictionary = districts[index]
		var points := _district_sceneized_polygon_points(entry)
		var center_projection := _sceneized_world_projection(entry.get("center", Vector2.ZERO))
		var node: Control
		if not reused_nodes.is_empty():
			node = reused_nodes[index] as Control
			district_layer.move_child(node, -1)
			_v076_static_district_reused_node_count += 1
		else:
			node = PlanetDistrictPolygonScene.instantiate() as Control
			if node == null:
				continue
			node.set_meta("sceneized_planet_map_child", true)
			node.set_meta("sceneized_planet_map_kind", "district_polygon")
			district_layer.add_child(node)
		node.call("configure", {
			"index": index,
			"name": str(entry.get("name", "District")),
			"screen_points": points,
			"selected": index == selected_district,
			"sunlit": bool(entry.get("sunlit", false)),
			"legal_target": bool(entry.get("legal_target", true)),
			"efficiency_multiplier": float(entry.get("facility_efficiency_multiplier", 1.0)),
			"accent": _palette_hex(index),
		})
		node.visible = bool(center_projection.get("visible", true)) and points.size() >= 3
		_sceneized_district_polygon_nodes.append(node)


func _sync_district_nodes(reused_nodes: Array[Node] = []) -> void:
	_sceneized_district_nodes.clear()
	if district_layer == null:
		return
	var compact_nonselected := _sceneized_nonselected_labels_compact()
	var city_compact := not _should_draw_table_token_labels()
	var city_positions := _city_marker_screen_positions(city_compact)
	var label_positions := _district_label_positions(compact_nonselected, city_positions, city_compact)
	for index in range(districts.size()):
		var entry: Dictionary = districts[index]
		var center_projection := _sceneized_world_projection(entry.get("center", Vector2.ZERO))
		var node: Control
		if not reused_nodes.is_empty():
			node = reused_nodes[index] as Control
			district_layer.move_child(node, -1)
			_v076_static_district_reused_node_count += 1
		else:
			node = PlanetDistrictNodeScene.instantiate() as Control
			if node == null:
				continue
			node.set_meta("sceneized_planet_map_child", true)
			node.set_meta("sceneized_planet_map_kind", "district")
			district_layer.add_child(node)
		node.call("configure", {
			"index": index,
			"name": str(entry.get("name", "District")),
			"terrain": str(entry.get("terrain", "surface")),
			"hp": int(entry.get("hp", 0)),
			"max_hp": int(entry.get("max_hp", 0)),
			"panic": int(entry.get("panic", 0)),
			"region_integrity_status": str(entry.get("region_integrity_status", "legacy")),
			"region_integrity_basis_points": entry.get("region_integrity_basis_points"),
			"retained_destroyed_slot_count": int(entry.get("retained_destroyed_slot_count", 0)),
			"facility_efficiency_multiplier": float(entry.get("facility_efficiency_multiplier", 1.0)),
			"solar_efficiency_multiplier_bps": int(entry.get("solar_efficiency_multiplier_bps", 10000)),
			"products": entry.get("products", []),
			"screen_position": label_positions.get(index, center_projection.get("position", Vector2.ZERO)),
			"selected": index == selected_district,
			"compact": compact_nonselected and index != selected_district,
			"sunlit": bool(entry.get("sunlit", false)),
			"legal_target": bool(entry.get("legal_target", true)),
			"accent": _palette_hex(index),
		})
		node.visible = bool(center_projection.get("visible", true))
		if node.has_signal("district_pressed"):
			var pressed := Callable(self, "_on_sceneized_district_pressed")
			if reused_nodes.is_empty() or not node.is_connected("district_pressed", pressed):
				node.connect("district_pressed", pressed)
		if node.has_signal("district_double_pressed"):
			var double_pressed := Callable(self, "_on_sceneized_district_double_pressed")
			if reused_nodes.is_empty() or not node.is_connected("district_double_pressed", double_pressed):
				node.connect("district_double_pressed", double_pressed)
		_sceneized_district_nodes.append(node)


# Default-OFF allocation reuse only. Every row still computes its projection
# and receives the complete original configure payload and visibility update.
func _v076_can_reuse_static_district_nodes() -> bool:
	if OS.get_environment("V076_STATIC_DISTRICT_NODE_REUSE") != "1":
		return false
	if not Thread.is_main_thread() or get_script() != load("res://scripts/ui/planet_map_view.gd"):
		return false
	var own_script := get_script() as Script
	var own_source: String = own_script.source_code
	if own_source.count(_V076_SAME_CHAIN_OWN_MAP_SOURCE_DIGEST) != 1 or own_source.replace(_V076_SAME_CHAIN_OWN_MAP_SOURCE_DIGEST, "0".repeat(64)).sha256_text() != _V076_SAME_CHAIN_OWN_MAP_SOURCE_DIGEST:
		return false
	var base := own_script.get_base_script()
	if base == null or base.source_code.sha256_text() != "98419c35ec7a3f5b50ff306befc9ce6df8168ca7816443c0ce3f1950752b6969":
		return false
	var polygon_script: Script = load("res://scripts/ui/map/planet_district_polygon.gd") as Script
	var district_script: Script = load("res://scripts/ui/map/planet_district_node.gd") as Script
	if polygon_script == null or polygon_script.source_code.sha256_text() != "44aca41beffb7701c3bff7912949d810492eee9816dee13ff73030e9d4d19455":
		return false
	if district_script == null or district_script.source_code.sha256_text() != "df907533864d385c0e69c1709924a3f3fa3ea69850edc2215d8080926bc0c06c":
		return false
	if FileAccess.get_file_as_string("res://scenes/ui/map/PlanetDistrictPolygon.tscn").sha256_text() != "009f41e23851392084c472ae630aaf3dae5a2fa6d4a3698a34c5b686e790aeca":
		return false
	if FileAccess.get_file_as_string("res://scenes/ui/map/PlanetDistrictNode.tscn").sha256_text() != "58dd92d0a3f94f648fc9eb750fc49736d6c955f50e8249008b73604023446349":
		return false
	if district_layer == null or not is_inside_tree() or districts.is_empty():
		return false
	if _sceneized_district_polygon_nodes.size() != districts.size() or _sceneized_district_nodes.size() != districts.size():
		return false
	var identities: Dictionary = {}
	for index: int in range(districts.size()):
		if not (districts[index] is Dictionary):
			return false
		var polygon := _sceneized_district_polygon_nodes[index] as Control
		var district := _sceneized_district_nodes[index] as Control
		if not _v076_static_district_node_ready(polygon, index, "district_polygon", polygon_script):
			return false
		if not _v076_static_district_node_ready(district, index, "district", district_script):
			return false
		for node: Control in [polygon, district]:
			if identities.has(node.get_instance_id()):
				return false
			identities[node.get_instance_id()] = true
	for child: Node in district_layer.get_children():
		if child.get_meta("sceneized_planet_map_kind", "") in ["district_polygon", "district"]:
			if not identities.has(child.get_instance_id()):
				return false
	return true


func _v076_static_district_node_ready(node: Control, index: int, kind: String, native: Script) -> bool:
	if node == null or not is_instance_valid(node) or node.is_queued_for_deletion() or node.get_parent() != district_layer:
		return false
	if not node.is_inside_tree() or node.get_script() != native or int(node.get("_region_index")) != index:
		return false
	if not bool(node.get_meta("sceneized_planet_map_child", false)) or str(node.get_meta("sceneized_planet_map_kind", "")) != kind:
		return false
	if not _v076_static_district_canvas_ready(node):
		return false
	var expected_connections: Dictionary = {}
	if kind == "district":
		if node.get_class() != "PanelContainer" or node.modulate not in [Color.WHITE, Color(0.62, 0.67, 0.74, 0.58)]:
			return false
		expected_connections = {
			"gui_input": Callable(node, "_on_gui_input"),
			"district_pressed": Callable(self, "_on_sceneized_district_pressed"),
			"district_double_pressed": Callable(self, "_on_sceneized_district_double_pressed"),
		}
		if node.get_child_count() != 1:
			return false
		var rows := node.get_child(0) as VBoxContainer
		if rows == null or str(rows.name) != "DistrictNodeRows" or rows.get_script() != null or rows.get_child_count() != 4:
			return false
		if not _v076_static_district_canvas_ready(rows) or rows.modulate != Color.WHITE or rows.get_theme_constant("separation") != 2:
			return false
		var label_names := ["DistrictNameLabel", "DistrictMetaLabel", "DistrictProductLabel", "DistrictStateLabel"]
		for label_index: int in range(4):
			var label := rows.get_child(label_index) as Label
			if label == null or str(label.name) != label_names[label_index] or label.get_script() != null or label.get_child_count() != 0:
				return false
			if not _v076_static_district_canvas_ready(label) or label.modulate != Color.WHITE:
				return false
			if node.get(["name_label", "meta_label", "product_label", "state_label"][label_index]) != label:
				return false
	else:
		if node.get_class() != "Control" or node.get_child_count() != 0 or node.modulate != Color.WHITE:
			return false
		if node.anchor_left != 0.0 or node.anchor_top != 0.0 or node.anchor_right != 1.0 or node.anchor_bottom != 1.0:
			return false
		if node.offset_left != 0.0 or node.offset_top != 0.0 or node.offset_right != 0.0 or node.offset_bottom != 0.0:
			return false
	for signal_row: Dictionary in node.get_signal_list():
		var signal_name: StringName = signal_row.get("name", &"")
		var connections := node.get_signal_connection_list(signal_name)
		if expected_connections.has(str(signal_name)):
			if connections.size() != 1 or connections[0].get("callable") != expected_connections[str(signal_name)] or int(connections[0].get("flags", 0)) != 0:
				return false
		elif not connections.is_empty():
			return false
	return true


func _v076_static_district_canvas_ready(node: Control) -> bool:
	if node.rotation != 0.0 or node.scale != Vector2.ONE or node.pivot_offset != Vector2.ZERO or node.self_modulate != Color.WHITE:
		return false
	if node.material != null or node.use_parent_material or node.top_level or node.z_index != 0 or not node.z_as_relative or node.show_behind_parent:
		return false
	if node.clip_contents or node.clip_children != 0 or node.mouse_filter != Control.MOUSE_FILTER_IGNORE or node.focus_mode != Control.FOCUS_NONE:
		return false
	if node.theme != null or not str(node.theme_type_variation).is_empty() or node.light_mask != 1 or node.visibility_layer != 1:
		return false
	return node.texture_filter == 0 and node.texture_repeat == 0


func _sceneized_nonselected_labels_compact() -> bool:
	if not _v074_authoritative_surface.is_empty():
		return true
	return _sceneized_overview_compact() or _map_detail_reduced() or size.y < 320.0


func _district_label_positions(compact_nonselected: bool, city_positions: Dictionary, city_compact: bool) -> Dictionary:
	var result := {}
	var occupied: Array[Rect2] = []
	if is_instance_valid(scale_hint) and scale_hint.is_visible_in_tree():
		var hint_to_map := get_global_transform().affine_inverse() * scale_hint.get_global_transform()
		occupied.append(hint_to_map * Rect2(Vector2.ZERO, scale_hint.size))
	# Keep built facilities legible during camera movement and in the settled view.
	# Labels already search for the nearest free space around their own region.
	var marker_size := SpaceSyndicatePlanetCityMarker.COMPACT_SIZE if city_compact else SpaceSyndicatePlanetCityMarker.DETAIL_SIZE
	for index: int in city_positions:
		var marker := city_markers[index] as Dictionary
		if marker.get("facility_type", "city") not in ["warehouse", "factory", "market"]:
			continue
		var center: Vector2 = city_positions[index]
		occupied.append(Rect2(center - marker_size * 0.5, marker_size))
	var ordered_indices: Array[int] = []
	if selected_district >= 0 and selected_district < districts.size():
		ordered_indices.append(selected_district)
	for index in range(districts.size()):
		if index != selected_district:
			ordered_indices.append(index)
	var globe_center := size * 0.5
	if has_method("_globe_center"):
		globe_center = call("_globe_center") as Vector2
	for index in ordered_indices:
		var projection := _sceneized_world_projection((districts[index] as Dictionary).get("center", Vector2.ZERO))
		if not bool(projection.get("visible", true)):
			continue
		var base := projection.get("position", Vector2.ZERO) as Vector2
		if index == selected_district:
			# Reserve the actual projected hit target before laying out labels.
			occupied.append(Rect2(base - Vector2(44, 44), Vector2(88, 88)))
		var label_size := _district_label_size(index, compact_nonselected)
		var chosen := _choose_map_label_center(base, label_size, globe_center, occupied)
		result[index] = chosen
		occupied.append(Rect2(chosen - label_size * 0.5, label_size).grow(4.0))
	return result


func _choose_map_label_center(base: Vector2, label_size: Vector2, globe_center: Vector2, occupied: Array[Rect2], prefer_near_edges := false) -> Vector2:
	var radial := (base - globe_center).normalized()
	if radial.length_squared() < 0.01:
		radial = Vector2.UP
	var tangent := Vector2(-radial.y, radial.x)
	var chosen := _clamp_overview_label_center(base, label_size)
	var best_overlap_area := INF
	var offsets: Array[Vector2] = []
	if prefer_near_edges:
		offsets = _route_caption_edge_offsets(base, label_size, occupied)
		if offsets.is_empty():
			return chosen
	offsets.append_array(_district_label_candidate_offsets(radial, tangent, label_size))
	for offset in offsets:
		var candidate := _clamp_overview_label_center(base + offset, label_size)
		var candidate_rect := Rect2(candidate - label_size * 0.5, label_size).grow(4.0)
		var overlap_area := 0.0
		for occupied_rect in occupied:
			if not candidate_rect.intersects(occupied_rect):
				continue
			var overlap := candidate_rect.intersection(occupied_rect)
			overlap_area += overlap.size.x * overlap.size.y
		if overlap_area < best_overlap_area:
			best_overlap_area = overlap_area
			chosen = candidate
		if overlap_area <= 0.01:
			break
	return chosen


func _route_caption_edge_offsets(base: Vector2, label_size: Vector2, occupied: Array[Rect2]) -> Array[Vector2]:
	var near: Array[Vector2] = []
	var half := label_size * 0.5
	var preferred := Rect2(_clamp_overview_label_center(base, label_size) - half, label_size)
	for obstacle in occupied:
		var clearance := obstacle.grow(5.0)
		if preferred.intersects(clearance):
			near.append(Vector2(clearance.position.x - half.x - base.x, 0))
			near.append(Vector2(clearance.end.x + half.x - base.x, 0))
			near.append(Vector2(0, clearance.position.y - half.y - base.y))
			near.append(Vector2(0, clearance.end.y + half.y - base.y))
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		if a.length_squared() == b.length_squared():
			return a < b
		return a.length_squared() < b.length_squared()
	)
	return near


func _district_label_size(index: int, compact_nonselected: bool) -> Vector2:
	if index == selected_district or not compact_nonselected:
		return Vector2(128.0, 106.0)
	return Vector2(92.0, 28.0)


func _district_label_candidate_offsets(radial: Vector2, tangent: Vector2, label_size: Vector2) -> Array[Vector2]:
	var offsets: Array[Vector2] = [Vector2.ZERO]
	var tangent_step := label_size.x + 14.0
	var radial_step := label_size.y + 14.0
	offsets.append_array([
		radial * radial_step,
		tangent * tangent_step,
		-tangent * tangent_step,
		-radial * radial_step,
	])
	for ring in range(1, 4):
		for radial_slot in range(-ring, ring + 1):
			for tangent_slot in range(-ring, ring + 1):
				if maxi(absi(radial_slot), absi(tangent_slot)) != ring:
					continue
				offsets.append(
					radial * float(radial_slot) * radial_step
					+ tangent * float(tangent_slot) * tangent_step
				)
	return offsets


func _district_label_intersection_count() -> int:
	var visible_labels: Array[Control] = []
	for node_variant in _sceneized_district_nodes:
		var node := node_variant as Control
		if node != null and is_instance_valid(node) and node.visible:
			visible_labels.append(node)
	var intersections := 0
	for first_index in range(visible_labels.size()):
		var first_rect := visible_labels[first_index].get_rect().grow(2.0)
		for second_index in range(first_index + 1, visible_labels.size()):
			if first_rect.intersects(visible_labels[second_index].get_rect().grow(2.0)):
				intersections += 1
	return intersections


func _overview_district_label_positions() -> Dictionary:
	var city_compact := not _should_draw_table_token_labels()
	return _district_label_positions(true, _city_marker_screen_positions(city_compact), city_compact)


func _city_marker_screen_positions(compact: bool) -> Dictionary:
	var result := {}
	var occupied: Array[Rect2] = []
	var marker_size := Vector2(40.0, 40.0) if compact else Vector2(92.0, 54.0)
	var step := 44.0 if compact else 98.0
	var offsets := [
		Vector2.ZERO,
		Vector2(step, 0.0),
		Vector2(-step, 0.0),
		Vector2(0.0, step),
		Vector2(0.0, -step),
		Vector2(step, step),
		Vector2(-step, step),
		Vector2(step, -step),
		Vector2(-step, -step),
		Vector2(step * 2.0, 0.0),
		Vector2(-step * 2.0, 0.0),
		Vector2(0.0, step * 2.0),
		Vector2(0.0, -step * 2.0),
	]
	for index in range(city_markers.size()):
		var marker := city_markers[index] as Dictionary
		var projection := _sceneized_world_projection(marker.get("position", Vector2.ZERO))
		if not bool(projection.get("visible", true)):
			continue
		var base := projection.get("position", Vector2.ZERO) as Vector2
		var chosen := _clamp_overview_label_center(base, marker_size)
		for offset in offsets:
			var candidate := _clamp_overview_label_center(base + offset, marker_size)
			var candidate_rect := Rect2(candidate - marker_size * 0.5, marker_size).grow(2.0)
			var overlaps_existing := false
			for occupied_rect in occupied:
				if candidate_rect.intersects(occupied_rect):
					overlaps_existing = true
					break
			if not overlaps_existing:
				chosen = candidate
				break
		result[index] = chosen
		occupied.append(Rect2(chosen - marker_size * 0.5, marker_size).grow(2.0))
	return result

func _clamp_overview_label_center(value: Vector2, label_size: Vector2) -> Vector2:
	var half := label_size * 0.5
	return Vector2(
		clampf(value.x, half.x + 6.0, maxf(half.x + 6.0, size.x - half.x - 6.0)),
		clampf(value.y, half.y + 6.0, maxf(half.y + 6.0, size.y - half.y - 6.0))
	)


func _sync_city_markers() -> void:
	if district_layer == null:
		return
	var city_compact := not _should_draw_table_token_labels()
	var city_positions := _city_marker_screen_positions(city_compact)
	var next_nodes: Array[Node] = []
	var next_by_id: Dictionary = {}
	var seen_ids: Dictionary = {}
	for index in range(city_markers.size()):
		var marker_variant: Variant = city_markers[index]
		if not (marker_variant is Dictionary):
			continue
		var marker: Dictionary = (marker_variant as Dictionary).duplicate(true)
		var projection := _sceneized_world_projection(marker.get("position", Vector2.ZERO))
		var marker_id := _city_marker_identity(marker, index)
		seen_ids[marker_id] = true
		var node := _sceneized_city_marker_nodes_by_id.get(marker_id, null) as Control
		if node == null or not is_instance_valid(node):
			node = PlanetCityMarkerScene.instantiate() as Control
			if node == null:
				continue
			node.set_meta("sceneized_planet_map_child", true)
			node.set_meta("sceneized_planet_map_kind", "city")
			district_layer.add_child(node)
		node.set_meta("facility_marker_id", marker_id)
		_connect_facility_marker_presentation_signal(node)
		if _facility_lifecycle_trace_enabled:
			_facility_lifecycle_trace_bind_marker(node)
		_apply_motion_policy_to_sceneized_node(node)
		node.call("configure", {
			"screen_position": city_positions.get(index, projection.get("position", Vector2.ZERO)),
			"tag": str(marker.get("tag", "C")),
			"level": int(marker.get("level", 1)),
			"products": marker.get("products", []),
			"accent": _color_to_hex(marker.get("tag_color", Color("#38bdf8"))),
			"active": bool(marker.get("active", true)),
			"asset_key": str(marker.get("asset_key", "")),
			"marker_id": marker_id,
			"region_id": str(marker.get("region_id", "")),
			"facility_id": str(marker.get("facility_id", "")),
			"slot_id": str(marker.get("slot_id", "")),
			"facility_type": str(marker.get("facility_type", "city")),
			"shape_kind": str(marker.get("shape_kind", marker.get("facility_type", "city"))),
			"damage_points": int(marker.get("damage_points", 0)),
			"damage_revision": int(marker.get("damage_revision", 0)),
			"compact": city_compact,
		})
		_dispatch_pending_facility_presentations_to_marker(
			node,
			marker,
			marker_id
		)
		node.visible = bool(projection.get("visible", true))
		next_nodes.append(node)
		next_by_id[marker_id] = node
	for old_id_variant in _sceneized_city_marker_nodes_by_id.keys().duplicate():
		var old_id := str(old_id_variant)
		if seen_ids.has(old_id):
			continue
		var old_node := _sceneized_city_marker_nodes_by_id.get(old_id, null) as Control
		if old_node != null and is_instance_valid(old_node):
			_retire_city_marker_after_presentations(old_node)
	_sceneized_city_marker_nodes = next_nodes
	_sceneized_city_marker_nodes_by_id = next_by_id


func _retire_city_marker_after_presentations(node: Control) -> void:
	if node == null or not is_instance_valid(node):
		return
	if bool(node.get_meta("facility_retirement_fade_started", false)):
		return
	if _facility_lifecycle_trace_enabled:
		_facility_lifecycle_trace_retirement_edge(node, "retire_requested")
	if not node.is_inside_tree():
		node.queue_free()
		return
	var callback: Callable = Callable(
		self, "_on_retiring_city_marker_presentation_finished"
	).bind(node)
	if (
		node.has_method("has_pending_facility_presentation")
		and bool(node.call("has_pending_facility_presentation"))
	):
		# Keep the live old marker and its real Tween visible until every
		# accepted cue finishes. It is already outside the current marker index.
		if (
			node.has_signal("facility_presentation_finished")
			and not node.is_connected("facility_presentation_finished", callback)
		):
			node.connect("facility_presentation_finished", callback)
		return
	if (
		node.has_signal("facility_presentation_finished")
		and node.is_connected("facility_presentation_finished", callback)
	):
		node.disconnect("facility_presentation_finished", callback)
	node.set_meta("facility_retirement_fade_started", true)
	if _facility_lifecycle_trace_enabled:
		_facility_lifecycle_trace_retirement_edge(node, "retire_fade_started")
	var fade: Tween = node.create_tween()
	var fade_duration: float = (
		0.0
		if _presentation_instant_test_mode
		else (0.08 if _presentation_reduced_motion else 0.18)
	)
	fade.tween_property(node, "modulate", Color(1, 1, 1, 0), fade_duration)
	fade.tween_callback(node.queue_free)


func _on_retiring_city_marker_presentation_finished(
	_receipt_id: String,
	_evidence: Dictionary,
	node: Control
) -> void:
	call_deferred("_retire_city_marker_after_presentations", node)


func _city_marker_identity(marker: Dictionary, index: int) -> String:
	# Facility upgrades and repairs keep the public slot stable even when the
	# public receipt cannot reliably carry a facility id.
	for key in ["slot_id", "facility_id", "marker_id"]:
		var value := str(marker.get(key, "")).strip_edges()
		if not value.is_empty():
			return value
	return "%s|%s|%s|%d" % [
		str(marker.get("region_id", "")),
		str(marker.get("facility_type", "city")),
		str(marker.get("industry_id", "")),
		index,
	]


func _connect_facility_marker_presentation_signal(node: Control) -> void:
	if node == null or not node.has_signal("facility_presentation_finished"):
		return
	var callback := Callable(
		self,
		"_on_facility_marker_presentation_finished"
	)
	if not node.is_connected("facility_presentation_finished", callback):
		node.connect("facility_presentation_finished", callback)


func _dispatch_pending_facility_presentations_to_marker(
	node: Control,
	marker: Dictionary,
	marker_id: String
) -> void:
	if node == null or not node.has_method("play_facility_presentation"):
		return
	for receipt_variant in (
		_pending_facility_commit_animations.keys().duplicate()
	):
		var receipt_id := str(receipt_variant)
		var request := _pending_facility_commit_animations.get(
			receipt_id,
			{}
		) as Dictionary
		if not _facility_presentation_request_matches_marker(request, marker):
			continue
		var parity := _facility_presentation_destination_parity(
			request,
			marker,
			marker_id
		)
		if not bool(parity.get("destination_authority_parity", false)):
			_reject_pending_facility_presentation(
				receipt_id,
				request,
				"facility_presentation_destination_mismatch",
				parity
			)
			continue
		if _facility_lifecycle_trace_enabled:
			_facility_lifecycle_trace_map_edge(receipt_id, "map_matched", request, node, parity)
		var marker_result_variant: Variant = node.call(
			"play_facility_presentation",
			str(request.get("cue_id", "")),
			receipt_id
		)
		var marker_result := (
			marker_result_variant as Dictionary
			if marker_result_variant is Dictionary
			else {}
		)
		if not bool(marker_result.get("accepted", false)):
			_reject_pending_facility_presentation(
				receipt_id,
				request,
				str(marker_result.get(
					"reason_code",
					"facility_marker_presentation_rejected"
				)),
				parity
			)
			continue
		var active := request.duplicate(true)
		active["marker_id"] = marker_id
		active["marker_instance_id"] = node.get_instance_id()
		active["marker_result"] = marker_result.duplicate(true)
		active["destination_parity"] = parity.duplicate(true)
		active["started_msec"] = Time.get_ticks_msec()
		_facility_presentation_active[receipt_id] = active
		_pending_facility_commit_animations.erase(receipt_id)
		_facility_presentation_started_count += 1
		if _facility_lifecycle_trace_enabled:
			_facility_lifecycle_trace_map_edge(receipt_id, "map_dispatched_accepted", request, node, {
				"map_dispatched_msec": int(active.get("started_msec", -1)),
				"marker_request_queued": bool(marker_result.get("queued", false)),
			})


func _facility_presentation_request_matches_marker(
	request: Dictionary,
	marker: Dictionary
) -> bool:
	if request.is_empty():
		return false
	var requested_slot := str(request.get("slot_id", "")).strip_edges()
	var marker_slot := str(marker.get("slot_id", "")).strip_edges()
	if not requested_slot.is_empty():
		return marker_slot == requested_slot
	var requested_facility := str(
		request.get("facility_id", "")
	).strip_edges()
	var marker_facility := str(marker.get("facility_id", "")).strip_edges()
	return not requested_facility.is_empty() \
		and marker_facility == requested_facility


func _facility_presentation_destination_parity(
	request: Dictionary,
	marker: Dictionary,
	marker_id: String
) -> Dictionary:
	var expected_slot := str(request.get("slot_id", "")).strip_edges()
	var actual_slot := str(marker.get("slot_id", "")).strip_edges()
	var expected_region := str(
		request.get("target_region_id", "")
	).strip_edges()
	var actual_region := str(marker.get("region_id", "")).strip_edges()
	var expected_type := str(
		request.get("facility_type", "")
	).strip_edges().to_lower()
	var actual_type := str(
		marker.get("facility_type", "")
	).strip_edges().to_lower()
	var slot_parity := expected_slot.is_empty() or expected_slot == actual_slot
	var region_parity := (
		expected_region.is_empty() or expected_region == actual_region
	)
	var type_parity := expected_type.is_empty() or expected_type == actual_type
	return {
		"expected_slot_id": expected_slot,
		"actual_slot_id": actual_slot,
		"slot_destination_parity": slot_parity,
		"expected_region_id": expected_region,
		"actual_region_id": actual_region,
		"region_destination_parity": region_parity,
		"expected_facility_type": expected_type,
		"actual_facility_type": actual_type,
		"facility_type_destination_parity": type_parity,
		"actual_facility_id": str(marker.get("facility_id", "")),
		"marker_id": marker_id,
		"marker_identity_prefers_slot": not actual_slot.is_empty(),
		"destination_authority_parity": (
			slot_parity and region_parity and type_parity
		),
	}


func _reject_pending_facility_presentation(
	receipt_id: String,
	request: Dictionary,
	reason_code: String,
	detail: Dictionary = {}
) -> void:
	var rejection := request.duplicate(true)
	rejection["reason_code"] = reason_code
	rejection["detail"] = detail.duplicate(true)
	rejection["rejected_msec"] = Time.get_ticks_msec()
	_facility_presentation_rejected[receipt_id] = rejection
	_pending_facility_commit_animations.erase(receipt_id)
	_facility_presentation_rejection_count += 1
	if reason_code == "facility_presentation_destination_mismatch":
		_facility_presentation_destination_parity_failure_count += 1
	if _facility_lifecycle_trace_enabled:
		_facility_lifecycle_trace_map_edge(receipt_id, "map_late_rejected", request, null, {
			"reason_code": reason_code, "rejected_msec": int(rejection.get("rejected_msec", -1)),
			"expected_slot_id": str(detail.get("expected_slot_id", "")),
			"actual_slot_id": str(detail.get("actual_slot_id", "")),
			"expected_region_id": str(detail.get("expected_region_id", "")),
			"actual_region_id": str(detail.get("actual_region_id", "")),
		})


func _on_facility_marker_presentation_finished(
	receipt_id: String,
	marker_evidence: Dictionary
) -> void:
	if _facility_presentation_finished.has(receipt_id):
		_facility_presentation_duplicate_count += 1
		if _facility_lifecycle_trace_enabled:
			_facility_lifecycle_trace_map_edge(receipt_id, "map_finish_ignored_duplicate")
		return
	var active := _facility_presentation_active.get(receipt_id, {}) as Dictionary
	if active.is_empty():
		_facility_presentation_rejection_count += 1
		if _facility_lifecycle_trace_enabled:
			_facility_lifecycle_trace_map_edge(receipt_id, "map_finish_rejected_no_active")
		return
	var parity := active.get("destination_parity", {}) as Dictionary
	var evidence := marker_evidence.duplicate(true)
	evidence["marker_evidence_schema"] = str(evidence.get("schema", ""))
	evidence["schema"] = "V076FacilityMapPresentationEvidenceV1"
	evidence["receipt_id"] = receipt_id
	evidence["fingerprint"] = str(active.get("fingerprint", ""))
	evidence["facility_action_mode"] = str(
		active.get("facility_action_mode", "")
	)
	evidence["cue_id"] = str(active.get("cue_id", ""))
	evidence["requested_facility_id"] = str(active.get("facility_id", ""))
	evidence["requested_slot_id"] = str(active.get("slot_id", ""))
	evidence["requested_facility_type"] = str(
		active.get("facility_type", "")
	)
	evidence["requested_target_region_id"] = str(
		active.get("target_region_id", "")
	)
	evidence.merge(parity, true)
	evidence["presentation_only"] = true
	evidence["public_only"] = true
	evidence["gameplay_mutation_count"] = 0
	evidence["rng_draw_delta"] = 0
	evidence["authority_sequence_delta"] = 0
	evidence["facility_state_mutation_count"] = 0
	evidence["map_completed_msec"] = Time.get_ticks_msec()
	_facility_presentation_active.erase(receipt_id)
	_facility_presentation_finished[receipt_id] = evidence.duplicate(true)
	_facility_presentation_finished_count += 1
	var cue_id := str(evidence.get("cue_id", ""))
	if _facility_presentation_cue_counts.has(cue_id):
		_facility_presentation_cue_counts[cue_id] = int(
			_facility_presentation_cue_counts.get(cue_id, 0)
		) + 1
	_facility_presentation_evidence.append(evidence.duplicate(true))
	while _facility_presentation_evidence.size() > 32:
		_facility_presentation_evidence.pop_front()
	if _facility_lifecycle_trace_enabled:
		_facility_lifecycle_trace_map_edge(receipt_id, "map_real_finished", active, null, {
			"marker_started_msec": int(evidence.get("started_msec", -1)),
			"marker_completed_msec": int(evidence.get("completed_msec", -1)),
			"map_completed_msec": int(evidence.get("map_completed_msec", -1)),
			"marker_instance_id": int(active.get("marker_instance_id", 0)),
		})
	facility_presentation_finished.emit(
		receipt_id,
		evidence.duplicate(true)
	)


func _facility_presentation_state_for_receipt(receipt_id: String) -> String:
	if _pending_facility_commit_animations.has(receipt_id):
		return "pending"
	if _facility_presentation_active.has(receipt_id):
		return "active"
	if _facility_presentation_finished.has(receipt_id):
		return "finished"
	if _facility_presentation_rejected.has(receipt_id):
		return "rejected"
	return "unknown"


func set_facility_lifecycle_trace_enabled(enabled: bool) -> void:
	_facility_lifecycle_trace_enabled = enabled
	for node_variant: Variant in _sceneized_city_marker_nodes:
		var node: Control = node_variant as Control
		if enabled:
			_facility_lifecycle_trace_bind_marker(node)
		elif is_instance_valid(node) and node.has_method("set_facility_lifecycle_trace_enabled"):
			node.call("set_facility_lifecycle_trace_enabled", false)
	for entry_variant: Variant in _facility_lifecycle_trace_markers.values():
		var entry: Dictionary = entry_variant as Dictionary
		var node_weak: WeakRef = entry.get("node_weak") as WeakRef
		var node: Control = node_weak.get_ref() as Control if node_weak != null else null
		if is_instance_valid(node) and node.has_method("set_facility_lifecycle_trace_enabled"):
			node.call("set_facility_lifecycle_trace_enabled", enabled)


func facility_lifecycle_trace_snapshot(max_rows: int = 2048) -> Dictionary:
	var rows: Array[Dictionary] = []
	var receipts: Array[Dictionary] = []
	var markers: Array[Dictionary] = []
	var export_limit: int = clampi(max_rows, 0, FACILITY_LIFECYCLE_TRACE_EDGE_LIMIT)
	for receipt_id: String in _facility_lifecycle_trace_receipt_order:
		var ledger: Dictionary = _facility_lifecycle_trace_receipts.get(receipt_id, {}) as Dictionary
		var edges: Array = ledger.get("edges", []) as Array
		for edge_variant: Variant in edges:
			rows.append((edge_variant as Dictionary).duplicate(true))
		var state: String = _facility_presentation_state_for_receipt(receipt_id)
		var live: Dictionary = {}
		match state:
			"pending": live = _pending_facility_commit_animations.get(receipt_id, {}) as Dictionary
			"active": live = _facility_presentation_active.get(receipt_id, {}) as Dictionary
			"rejected": live = _facility_presentation_rejected.get(receipt_id, {}) as Dictionary
			"finished": live = _facility_presentation_finished.get(receipt_id, {}) as Dictionary
		receipts.append({
			"receipt_id": receipt_id, "map_state": state,
			"request": (ledger.get("request", {}) as Dictionary).duplicate(true),
			"marker_instance_id": int(live.get("marker_instance_id", 0)),
			"map_dispatched_msec": int(live.get("started_msec", -1)) if state == "active" else -1,
			"rejected_msec": int(live.get("rejected_msec", -1)),
			"reason_code": str(live.get("reason_code", "")),
			"map_completed_msec": int(live.get("map_completed_msec", -1)),
			"retained_edge_count": edges.size(),
			"dropped_edge_count": int(ledger.get("dropped_edge_count", 0)),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("edge_sequence", 0)) < int(b.get("edge_sequence", 0))
	)
	var omitted: int = maxi(0, rows.size() - export_limit)
	if rows.size() > export_limit:
		rows.resize(export_limit)
	for instance_variant: Variant in _facility_lifecycle_trace_markers:
		markers.append(_facility_lifecycle_trace_marker_state(int(instance_variant)))
	return {
		"schema": "V076FacilityLifecycleBoundedTraceV1", "enabled": _facility_lifecycle_trace_enabled,
		"map_instance_id": get_instance_id(), "observed_msec": Time.get_ticks_msec(),
		"marker_generation_kind": "DIAGNOSTIC_INSTANCE_SEQUENCE_NOT_AUTHORITY",
		"edge_capacity": FACILITY_LIFECYCLE_TRACE_EDGE_LIMIT,
		"per_receipt_edge_capacity": FACILITY_LIFECYCLE_TRACE_PER_RECEIPT_LIMIT,
		"receipt_capacity": FACILITY_LIFECYCLE_TRACE_RECEIPT_LIMIT,
		"marker_capacity": FACILITY_LIFECYCLE_TRACE_MARKER_LIMIT,
		"queue_prefix_capacity": FACILITY_LIFECYCLE_TRACE_QUEUE_PREFIX,
		"retained_edge_count": _facility_lifecycle_trace_count,
		"dropped_edge_count": _facility_lifecycle_trace_dropped_edges,
		"evicted_receipt_count": _facility_lifecycle_trace_evicted_receipts,
		"dropped_marker_count": _facility_lifecycle_trace_dropped_markers,
		"empty_receipt_id_edge_count": _facility_lifecycle_trace_empty_id_edges,
		"export_omitted_edge_count": omitted, "rows": rows,
		"receipt_live_states": receipts, "marker_live_states": markers,
		"diagnostic_only": true, "authority_writes": false,
	}


func _facility_lifecycle_trace_bind_marker(node: Control) -> int:
	if not _facility_lifecycle_trace_enabled or not is_instance_valid(node):
		return 0
	var instance_id: int = node.get_instance_id()
	if not _facility_lifecycle_trace_markers.has(instance_id):
		if _facility_lifecycle_trace_markers.size() >= FACILITY_LIFECYCLE_TRACE_MARKER_LIMIT:
			_facility_lifecycle_trace_dropped_markers += 1
			return instance_id
		_facility_lifecycle_trace_generation += 1
		_facility_lifecycle_trace_markers[instance_id] = {
			"node_weak": weakref(node), "marker_generation": _facility_lifecycle_trace_generation,
			"marker_id": str(node.get_meta("facility_marker_id", "")),
			"receipt_ids": [], "retire_requested_msec": -1,
			"fade_started_msec": -1, "node_exit_msec": -1,
		}
		var exit_callback: Callable = Callable(self, "_on_facility_lifecycle_trace_marker_exit").bind(instance_id)
		if not node.tree_exiting.is_connected(exit_callback):
			node.tree_exiting.connect(exit_callback)
	if node.has_method("set_facility_lifecycle_trace_enabled"):
		node.call("set_facility_lifecycle_trace_enabled", true)
	if node.has_signal("facility_lifecycle_trace_edge"):
		var callback: Callable = Callable(self, "_on_facility_lifecycle_trace_marker_edge").bind(instance_id)
		if not node.is_connected("facility_lifecycle_trace_edge", callback):
			node.connect("facility_lifecycle_trace_edge", callback)
	return instance_id


func _facility_lifecycle_trace_marker_state(instance_id: int) -> Dictionary:
	var entry: Dictionary = _facility_lifecycle_trace_markers.get(instance_id, {}) as Dictionary
	var node_weak: WeakRef = entry.get("node_weak") as WeakRef
	var node: Control = node_weak.get_ref() as Control if node_weak != null else null
	var exists: bool = is_instance_valid(node)
	var marker_id: String = str(node.get_meta("facility_marker_id", "")) if exists else str(entry.get("marker_id", ""))
	var active_id: String = ""
	var queue_ids: Array[String] = []
	var queue_count: int = 0
	if exists:
		var active_variant: Variant = node.get("_facility_presentation_active")
		if active_variant is Dictionary:
			active_id = str((active_variant as Dictionary).get("receipt_id", ""))
		var queue_variant: Variant = node.get("_facility_presentation_queue")
		if queue_variant is Array:
			var queue: Array = queue_variant as Array
			queue_count = queue.size()
			for index: int in range(mini(queue_count, FACILITY_LIFECYCLE_TRACE_QUEUE_PREFIX)):
				if queue[index] is Dictionary:
					queue_ids.append(str((queue[index] as Dictionary).get("receipt_id", "")))
	return {
		"marker_instance_id": instance_id, "marker_generation": int(entry.get("marker_generation", 0)),
		"marker_id": marker_id, "marker_exists": exists,
		"marker_inside_tree": exists and node.is_inside_tree(),
		"current_marker_index_member": exists and _sceneized_city_marker_nodes_by_id.get(marker_id) == node,
		"retire_requested_msec": int(entry.get("retire_requested_msec", -1)),
		"fade_started_msec": int(entry.get("fade_started_msec", -1)),
		"node_exit_msec": int(entry.get("node_exit_msec", -1)),
		"retirement_state": ("EXITED_TREE" if int(entry.get("node_exit_msec", -1)) >= 0 else
			("FADING" if int(entry.get("fade_started_msec", -1)) >= 0 else
			("WAITING_FOR_PRESENTATIONS" if int(entry.get("retire_requested_msec", -1)) >= 0 else "NOT_REQUESTED"))),
		"active_receipt_id": active_id, "queue_receipt_ids": queue_ids,
		"queue_count": queue_count, "queue_omitted_count": maxi(0, queue_count - queue_ids.size()),
	}


func _facility_lifecycle_trace_map_edge(
	receipt_id: String, edge_name: String, request: Dictionary = {},
	node: Control = null, detail: Dictionary = {}
) -> void:
	if not _facility_lifecycle_trace_enabled:
		return
	var row: Dictionary = {"edge_name": edge_name, "edge_source": "Map"}
	var fields: Dictionary = {}
	for key: String in ["facility_id", "slot_id", "facility_type", "facility_action_mode", "cue_id", "target_region_id", "queued_msec"]:
		if request.has(key):
			fields[key] = request.get(key)
	row["request"] = fields
	var filtered_detail: Dictionary = {}
	for key: String in ["reason_code", "rejected_msec", "map_dispatched_msec", "marker_request_queued",
		"marker_started_msec", "marker_completed_msec", "map_completed_msec", "marker_instance_id",
		"expected_slot_id", "actual_slot_id", "expected_region_id", "actual_region_id",
		"expected_facility_type", "actual_facility_type", "actual_facility_id", "destination_authority_parity"]:
		var value: Variant = detail.get(key)
		if value is String or value is int or value is float or value is bool:
			filtered_detail[key] = value
	row["detail"] = filtered_detail
	if is_instance_valid(node):
		var instance_id: int = _facility_lifecycle_trace_bind_marker(node)
		var entry: Dictionary = _facility_lifecycle_trace_markers.get(instance_id, {}) as Dictionary
		var marker_receipts: Array = entry.get("receipt_ids", []) as Array
		if not marker_receipts.has(receipt_id) and marker_receipts.size() < FACILITY_LIFECYCLE_TRACE_RECEIPT_LIMIT:
			marker_receipts.append(receipt_id)
		row.merge(_facility_lifecycle_trace_marker_state(instance_id), true)
	_facility_lifecycle_trace_record(receipt_id, row)


func _on_facility_lifecycle_trace_marker_edge(receipt_id: String, edge: Dictionary, instance_id: int) -> void:
	if not _facility_lifecycle_trace_enabled:
		return
	var row: Dictionary = {"edge_source": "Marker"}
	for key: String in ["edge_name", "observed_msec", "marker_instance_id", "marker_id", "facility_id",
		"slot_id", "region_id", "active_receipt_id", "queue_count", "queue_omitted_count", "queue_position",
		"blocking_receipt_id", "marker_started_msec", "marker_completed_msec", "playback_marker_id",
		"playback_facility_id", "playback_slot_id", "playback_region_id"]:
		var value: Variant = edge.get(key)
		if value is String or value is int or value is float or value is bool:
			row[key] = value
	var prefix: Array[String] = []
	var queue_variant: Variant = edge.get("queue_receipt_ids", [])
	if queue_variant is Array:
		var queue: Array = queue_variant as Array
		for index: int in range(mini(queue.size(), FACILITY_LIFECYCLE_TRACE_QUEUE_PREFIX)):
			if queue[index] is String:
				prefix.append(queue[index])
	row["queue_receipt_ids"] = prefix
	var entry: Dictionary = _facility_lifecycle_trace_markers.get(instance_id, {}) as Dictionary
	row["marker_generation"] = int(entry.get("marker_generation", 0))
	_facility_lifecycle_trace_record(receipt_id, row)


func _facility_lifecycle_trace_retirement_edge(node: Control, edge_name: String) -> void:
	var instance_id: int = _facility_lifecycle_trace_bind_marker(node)
	var entry: Dictionary = _facility_lifecycle_trace_markers.get(instance_id, {}) as Dictionary
	if entry.is_empty():
		return
	var time_key: String = "retire_requested_msec" if edge_name == "retire_requested" else "fade_started_msec"
	if int(entry.get(time_key, -1)) >= 0:
		return
	entry[time_key] = Time.get_ticks_msec()
	for receipt_variant: Variant in entry.get("receipt_ids", []) as Array:
		var row: Dictionary = _facility_lifecycle_trace_marker_state(instance_id)
		row["edge_name"] = edge_name
		row["edge_source"] = "Map"
		_facility_lifecycle_trace_record(str(receipt_variant), row)


func _on_facility_lifecycle_trace_marker_exit(instance_id: int) -> void:
	if not _facility_lifecycle_trace_enabled:
		return
	var entry: Dictionary = _facility_lifecycle_trace_markers.get(instance_id, {}) as Dictionary
	entry["node_exit_msec"] = Time.get_ticks_msec()
	for receipt_variant: Variant in entry.get("receipt_ids", []) as Array:
		var row: Dictionary = _facility_lifecycle_trace_marker_state(instance_id)
		row["edge_name"] = "marker_node_exit"
		row["edge_source"] = "Map"
		_facility_lifecycle_trace_record(str(receipt_variant), row)


func _facility_lifecycle_trace_record(receipt_id: String, row: Dictionary) -> void:
	if not _facility_lifecycle_trace_enabled:
		return
	if receipt_id.is_empty():
		_facility_lifecycle_trace_empty_id_edges += 1
		return
	if not _facility_lifecycle_trace_receipts.has(receipt_id):
		if _facility_lifecycle_trace_receipt_order.size() >= FACILITY_LIFECYCLE_TRACE_RECEIPT_LIMIT:
			var evicted: String = _facility_lifecycle_trace_receipt_order.pop_front()
			var evicted_ledger: Dictionary = _facility_lifecycle_trace_receipts.get(evicted, {}) as Dictionary
			var evicted_edges: Array = evicted_ledger.get("edges", []) as Array
			_facility_lifecycle_trace_count -= evicted_edges.size()
			_facility_lifecycle_trace_dropped_edges += evicted_edges.size()
			_facility_lifecycle_trace_receipts.erase(evicted)
			_facility_lifecycle_trace_evicted_receipts += 1
		_facility_lifecycle_trace_receipt_order.append(receipt_id)
		_facility_lifecycle_trace_receipts[receipt_id] = {"edges": [], "request": {}, "dropped_edge_count": 0}
	var ledger: Dictionary = _facility_lifecycle_trace_receipts.get(receipt_id, {}) as Dictionary
	var edges: Array = ledger.get("edges", []) as Array
	if edges.size() >= FACILITY_LIFECYCLE_TRACE_PER_RECEIPT_LIMIT:
		edges.pop_front()
		ledger["dropped_edge_count"] = int(ledger.get("dropped_edge_count", 0)) + 1
		_facility_lifecycle_trace_dropped_edges += 1
		_facility_lifecycle_trace_count -= 1
	if _facility_lifecycle_trace_count >= FACILITY_LIFECYCLE_TRACE_EDGE_LIMIT:
		var oldest_id: String = ""
		var oldest_sequence: int = _facility_lifecycle_trace_sequence + 1
		for candidate_id: String in _facility_lifecycle_trace_receipt_order:
			var candidate: Dictionary = _facility_lifecycle_trace_receipts.get(candidate_id, {}) as Dictionary
			var candidate_edges: Array = candidate.get("edges", []) as Array
			if not candidate_edges.is_empty() and int((candidate_edges[0] as Dictionary).get("edge_sequence", 0)) < oldest_sequence:
				oldest_id = candidate_id
				oldest_sequence = int((candidate_edges[0] as Dictionary).get("edge_sequence", 0))
		if not oldest_id.is_empty():
			var oldest: Dictionary = _facility_lifecycle_trace_receipts.get(oldest_id, {}) as Dictionary
			var oldest_edges: Array = oldest.get("edges", []) as Array
			oldest_edges.pop_front()
			oldest["dropped_edge_count"] = int(oldest.get("dropped_edge_count", 0)) + 1
			_facility_lifecycle_trace_dropped_edges += 1
			_facility_lifecycle_trace_count -= 1
	_facility_lifecycle_trace_sequence += 1
	row["receipt_id"] = receipt_id
	row["map_instance_id"] = get_instance_id()
	row["edge_sequence"] = _facility_lifecycle_trace_sequence
	if not row.has("observed_msec"):
		row["observed_msec"] = Time.get_ticks_msec()
	row["map_state_at_edge"] = _facility_presentation_state_for_receipt(receipt_id)
	var request_variant: Variant = row.get("request", {})
	if request_variant is Dictionary and not (request_variant as Dictionary).is_empty():
		ledger["request"] = (request_variant as Dictionary).duplicate(true)
	edges.append(row)
	_facility_lifecycle_trace_count += 1


func _sync_monster_tokens() -> void:
	_sceneized_monster_token_nodes.clear()
	if monster_layer == null:
		return
	var overview_compact := _sceneized_overview_compact()
	for entry_variant in _monster_presentation_entries(overview_compact):
		var entry := entry_variant as Dictionary
		var marker := entry.get("marker", {}) as Dictionary
		var marker_position := entry.get("screen_position", Vector2.ZERO) as Vector2
		var node := PlanetMonsterTokenScene.instantiate() as Control
		if node == null:
			continue
		node.set_meta("sceneized_planet_map_child", true)
		node.set_meta("sceneized_planet_map_kind", "monster")
		monster_layer.add_child(node)
		node.call("configure", {
			"screen_position": marker_position,
			"name": str(marker.get("name", "Monster")),
			"label": str(marker.get("label", "")),
			"glyph": str(marker.get("glyph", "M")),
			"detail_label": str(marker.get("display_subtitle", "场上单位")),
			"accent": _color_to_hex(marker.get("color", Color("#ef4444"))),
			"secondary": _color_to_hex(marker.get("secondary", Color("#fde68a"))),
			"compact": overview_compact,
			"count": int(entry.get("count", 1)),
			"names": entry.get("names", []),
		})
		_sceneized_monster_token_nodes.append(node)


func _monster_presentation_entries(overview_compact: bool) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for marker_variant in auto_monster_markers:
		if not (marker_variant is Dictionary):
			continue
		var marker := (marker_variant as Dictionary).duplicate(true)
		var projection := _sceneized_world_projection(marker.get("position", Vector2.ZERO))
		if not bool(projection.get("visible", true)):
			continue
		var screen_position := projection.get("position", Vector2.ZERO) as Vector2
		var display_name := str(marker.get("name", "未知怪兽"))
		if not overview_compact:
			entries.append({"marker": marker, "screen_position": screen_position, "count": 1, "names": [display_name]})
			continue
		var grouped_index := -1
		for entry_index in range(entries.size()):
			var existing := entries[entry_index]
			if (existing.get("screen_position", Vector2.ZERO) as Vector2).distance_to(screen_position) <= 72.0:
				grouped_index = entry_index
				break
		if grouped_index < 0:
			entries.append({"marker": marker, "screen_position": screen_position, "count": 1, "names": [display_name]})
			continue
		var grouped := entries[grouped_index]
		var previous_count := int(grouped.get("count", 1))
		grouped["screen_position"] = ((grouped.get("screen_position", Vector2.ZERO) as Vector2) * float(previous_count) + screen_position) / float(previous_count + 1)
		grouped["count"] = previous_count + 1
		var names := grouped.get("names", []) as Array
		names.append(display_name)
		grouped["names"] = names
		entries[grouped_index] = grouped
	for entry_index in range(entries.size()):
		var entry := entries[entry_index]
		entry["screen_position"] = _compact_monster_token_position(entry.get("screen_position", Vector2.ZERO) as Vector2, entry_index)
		entries[entry_index] = entry
	return entries


func _sync_route_segments() -> void:
	_sceneized_route_segment_nodes.clear()
	if route_layer == null:
		return
	var segment_index := 0
	for route_index in range(trade_route_markers.size()):
		var route_variant: Variant = trade_route_markers[route_index]
		if not (route_variant is Dictionary):
			continue
		var route: Dictionary = (route_variant as Dictionary).duplicate(true)
		var points := _route_points(route.get("points", []))
		if points.size() < 2:
			continue
		for i in range(points.size() - 1):
			var node := PlanetRouteSegmentScene.instantiate() as SpaceSyndicatePlanetRouteSegment
			if node == null:
				continue
			node.route_index = route_index
			node.world_from = points[i]
			node.world_to = points[i + 1]
			node.set_meta("sceneized_planet_map_child", true)
			node.set_meta("sceneized_planet_map_kind", "route_segment")
			route_layer.add_child(node)
			node.call("configure", {
				"product": str(route.get("product", trade_product)),
				"disrupted": bool(route.get("disrupted", false)),
				"flow_kind": str(route.get("flow_kind", "market_sale")),
				"strength": str(route.get("strength", "weak")),
				"low_emphasis": bool(route.get("low_emphasis", false)),
				"capacity_limited": bool(route.get("capacity_limited", false)),
				"congested": bool(route.get("congested", false)),
				"transport_modes": route.get("transport_modes", []),
				"segment_index": segment_index,
				"accent": _route_accent_hex(str(route.get("product", trade_product))),
			})
			_sceneized_route_segment_nodes.append(node)
			segment_index += 1


func _sync_route_markers() -> void:
	_sceneized_route_marker_nodes.clear()
	if route_layer == null:
		return
	var groups := {}
	_route_markers_compact = _sceneized_overview_compact()
	for route_index in range(trade_route_markers.size()):
		if not (trade_route_markers[route_index] is Dictionary):
			continue
		var route: Dictionary = trade_route_markers[route_index]
		if not bool(route.get("show_marker", true)):
			continue
		var key := _overview_route_group_key(route) if _route_markers_compact else str(route_index)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(route_index)
	for members: Array in groups.values():
		var node := PlanetRouteMarkerScene.instantiate() as Control
		node.set_meta("sceneized_planet_map_child", true)
		node.set_meta("sceneized_planet_map_kind", "route")
		node.set_meta("route_indices", members)
		route_layer.add_child(node)
		_sceneized_route_marker_nodes.append(node)


func _update_trade_route_projection() -> void:
	if _sceneized_route_segment_nodes.is_empty() and _sceneized_route_marker_nodes.is_empty():
		return
	if _route_markers_compact != _sceneized_overview_compact():
		_clear_sceneized_node_list(_sceneized_route_marker_nodes)
		_sync_route_markers()
	var anchors := {}
	var longest := {}
	for node: SpaceSyndicatePlanetRouteSegment in _sceneized_route_segment_nodes:
		var leg := _sceneized_route_segment(node.world_from, node.world_to, false, true)
		node.visible = not leg.is_empty()
		if not node.visible:
			continue
		var start: Vector2 = leg.from_position
		var finish: Vector2 = leg.to_position
		node.set_screen_endpoints(start, finish)
		var length_squared := start.distance_squared_to(finish)
		if length_squared > float(longest.get(node.route_index, -1.0)):
			longest[node.route_index] = length_squared
			anchors[node.route_index] = (start + finish) * 0.5
	if anchors.is_empty():
		for node: Control in _sceneized_route_marker_nodes:
			node.hide()
		return
	var occupied := _route_caption_obstacles()
	for marker: SpaceSyndicatePlanetRouteMarker in _sceneized_route_marker_nodes:
		var first := -1
		var count := 0
		for route_index: int in marker.get_meta("route_indices"):
			if anchors.has(route_index):
				count += 1
				if first < 0:
					first = route_index
		marker.visible = first >= 0
		if not marker.visible:
			continue
		var anchor: Vector2 = anchors[first]
		if first != int(marker.get_meta("representative", -1)) or count != int(marker.get_meta("visible_route_count", 0)):
			marker.set_meta("representative", first)
			marker.set_meta("visible_route_count", count)
			var route: Dictionary = trade_route_markers[first]
			marker.call("configure", {
				"screen_position": anchor,
				"product": _route_product_display(route),
				"disrupted": bool(route.get("disrupted", false)),
				"flow_kind": str(route.get("flow_kind", "market_sale")),
				"strength": str(route.get("strength", "weak")),
				"capacity_limited": bool(route.get("capacity_limited", false)),
				"congested": bool(route.get("congested", false)),
				"transport_modes": route.get("transport_modes", []),
				"point_count": _route_points(route.get("points", [])).size(),
				"accent": _route_accent_hex(_route_product_display(route)),
				"compact": _route_markers_compact,
				"route_count": count,
			})
		var center := _choose_map_label_center(anchor, marker.size, _globe_center(), occupied, true)
		marker.place_caption(anchor, center)
		occupied.append(marker.get_rect().grow(4.0))


func _route_caption_obstacles() -> Array[Rect2]:
	var occupied: Array[Rect2] = []
	var to_map := get_global_transform().affine_inverse()
	for nodes: Array in [_sceneized_district_nodes, _sceneized_city_marker_nodes, _sceneized_selection_nodes]:
		for node: Control in nodes:
			if node.is_visible_in_tree():
				occupied.append(to_map * node.get_global_transform() * Rect2(Vector2.ZERO, node.size))
	if is_instance_valid(scale_hint) and scale_hint.is_visible_in_tree():
		occupied.append(to_map * scale_hint.get_global_transform() * Rect2(Vector2.ZERO, scale_hint.size))
	return occupied


func _sync_movement_trails() -> void:
	_sceneized_movement_trail_nodes.clear()
	if route_layer == null:
		return
	var trail_index := 0
	for trail_variant in movement_trails:
		if not (trail_variant is Dictionary):
			continue
		var trail: Dictionary = (trail_variant as Dictionary).duplicate(true)
		# Ground receipts disclose visited districts, not a polyline on this board.
		if trail.get("visits_only", false):
			continue
		var segment := _sceneized_route_segment(
			_as_vector2(trail.get("from", Vector2.ZERO)), _as_vector2(trail.get("to", Vector2.ZERO)),
			bool(trail.get("v075_combat_presentation", false))
		)
		if segment.is_empty():
			continue
		var node := PlanetMovementTrailScene.instantiate() as Control
		if node == null:
			continue
		node.set_meta("sceneized_planet_map_child", true)
		node.set_meta("sceneized_planet_map_kind", "movement_trail")
		route_layer.add_child(node)
		node.call("configure", {
			"from_position": segment.get("from_position", Vector2.ZERO),
			"to_position": segment.get("to_position", Vector2.ZERO),
			"label": str(trail.get("label", "")),
			"style": str(trail.get("style", "movement")),
			"life": float(trail.get("life", trail.get("duration", 1.0))),
			"duration": float(trail.get("duration", 1.0)),
			"trail_index": trail_index,
			"accent": _color_to_hex(trail.get("color", Color("#38bdf8"))),
		})
		_sceneized_movement_trail_nodes.append(node)
		trail_index += 1
	_sync_ground_visits()


func _sync_ground_visits() -> void:
	if effect_layer == null:
		return
	for item in action_callouts:
		if not item is Dictionary:
			continue
		var callout := item as Dictionary
		var path: Variant = callout.get("ground_region_visits")
		if not path is Array or path.is_empty():
			continue
		var steps_by_region := {}
		for index in path.size():
			var region := str(path[index])
			if not steps_by_region.has(region):
				steps_by_region[region] = []
			steps_by_region[region].append(index + 1)
		for region: String in steps_by_region:
			var center: Variant = _region_center_for_public_id(region)
			if not center is Vector2:
				continue
			var visit := PlanetMovementTrailScene.instantiate() as SpaceSyndicatePlanetMovementTrail
			effect_layer.add_child(visit)
			visit.set_meta("sceneized_planet_map_child", true)
			visit.set_meta("sceneized_planet_map_kind", "movement_trail")
			visit.configure_ground_visit(region, steps_by_region[region], str(callout.get("movement_id", "")), center, callout)
			visit.project_ground_visit(_map_event_screen_position(center))
			_sceneized_movement_trail_nodes.append(visit)


func _update_ground_visit_positions() -> void:
	for node in _sceneized_movement_trail_nodes:
		var visit := node as SpaceSyndicatePlanetMovementTrail
		if is_instance_valid(visit) and not visit.visit_region.is_empty():
			visit.project_ground_visit(_map_event_screen_position(visit.visit_world_position))


func _sync_selection_marker() -> void:
	_sceneized_selection_nodes.clear()
	if selection_layer == null:
		return
	if selected_district < 0 or selected_district >= districts.size():
		return
	var entry: Dictionary = districts[selected_district]
	var projection := _sceneized_world_projection(entry.get("center", Vector2.ZERO))
	var node := PlanetSelectionRingScene.instantiate() as Control
	if node == null:
		return
	node.set_meta("sceneized_planet_map_child", true)
	node.set_meta("sceneized_planet_map_kind", "selection")
	selection_layer.add_child(node)
	node.call("configure", {
		"index": selected_district,
		"name": str(entry.get("name", "Selected region")),
		"detail": "当前焦点｜%s" % _terrain_display_label(str(entry.get("terrain", "地表区"))),
		"screen_position": projection.get("position", Vector2.ZERO),
		"accent": "#facc15",
	})
	node.visible = bool(projection.get("visible", true))
	_sceneized_selection_nodes.append(node)


func _terrain_display_label(terrain_id: String) -> String:
	return str({
		"land": "陆地",
		"ocean": "海洋",
		"sea": "海洋",
		"coast": "海岸",
		"city": "城区",
	}.get(terrain_id.to_lower(), terrain_id))


# Impact positions are cached in control coordinates by their draw nodes.
# Reproject them with the camera without restarting their presentation timers.
func _update_public_impact_positions() -> void:
	for node in _sceneized_map_event_effect_nodes:
		if not is_instance_valid(node) or not node.has_meta("public_impact_world_position"):
			continue
		var projection := _map_event_screen_position(node.get_meta("public_impact_world_position"))
		node.call("update_projection", {
			"screen_position": projection.position,
			"visible": projection.visible,
		})


func _sync_map_event_effects() -> void:
	_sceneized_map_event_effect_nodes.clear()
	if effect_layer == null:
		return
	var effect_index := 0
	for effect_variant in map_event_effects:
		if not (effect_variant is Dictionary):
			continue
		var effect: Dictionary = (effect_variant as Dictionary).duplicate(true)
		var tracks_target := effect.has("position") and str(effect.get("motion_family", "")) in [
			"monster_trample", "military_region_assault", "military_monster_assault",
		]
		var payload := _sceneized_map_event_effect_payload(effect, effect_index, tracks_target)
		if payload.is_empty():
			continue
		var node := PlanetMapEventEffectScene.instantiate() as Control
		if node == null:
			continue
		node.set_meta("sceneized_planet_map_child", true)
		node.set_meta("sceneized_planet_map_kind", "event_effect")
		effect_layer.add_child(node)
		_apply_motion_policy_to_sceneized_node(node)
		node.call("configure", payload)
		if tracks_target:
			node.set_meta("public_impact_world_position", _as_vector2(effect.position))
			node.visible = bool(payload.target_visible)
		_sceneized_map_event_effect_nodes.append(node)
		effect_index += 1


func _sync_action_callouts() -> void:
	_sceneized_action_callout_nodes.clear()
	if callout_layer == null:
		return
	if action_callouts.is_empty():
		return
	var overview_compact := _sceneized_overview_compact()
	var panel_width: float = minf(196.0, size.x * 0.34) if overview_compact else minf(390.0, size.x * 0.52)
	var row_height := 32.0 if overview_compact else 52.0
	var visible_callout_count := 2 if overview_compact else 4
	var first_index: int = max(0, action_callouts.size() - visible_callout_count)
	# Leave the planet's camera buttons clear even when a notice occupies two lines.
	var panel_top := 56.0
	for i in range(action_callouts.size() - 1, first_index - 1, -1):
		var callout_variant: Variant = action_callouts[i]
		if not (callout_variant is Dictionary):
			continue
		var callout: Dictionary = (callout_variant as Dictionary).duplicate(true)
		var duration: float = maxf(0.01, float(callout.get("duration", 1.0)))
		var alpha: float = clampf(float(callout.get("life", duration)) / duration, 0.0, 1.0)
		var node := PlanetActionCalloutScene.instantiate() as Control
		if node == null:
			continue
		node.set_meta("sceneized_planet_map_child", true)
		node.set_meta("sceneized_planet_map_kind", "action_callout")
		callout_layer.add_child(node)
		var width := panel_width
		if overview_compact and callout.get("show_itinerary", false):
			width = minf(248.0, size.x * 0.4)
		node.call("configure", {
			"title": _action_callout_title(callout),
			"detail": str(callout.get("detail", "")),
			"accent": _color_to_hex(callout.get("color", callout.get("accent", Color("#facc15")))),
			"alpha": alpha,
			"panel_position": Vector2(maxf(12.0, size.x - width - 14.0), panel_top),
			"show_itinerary": callout.get("show_itinerary", false),
			"panel_size": Vector2(width, row_height),
			"callout_index": i,
			"compact": overview_compact,
		})
		_sceneized_action_callout_nodes.append(node)
		panel_top += maxf(node.size.y, node.get_combined_minimum_size().y) + 6.0


func _clear_sceneized_map_children(retained_nodes: Array[Node] = []) -> void:
	for layer in [district_layer, route_layer, monster_layer, selection_layer, effect_layer, callout_layer, debug_overlay_layer]:
		if layer == null:
			continue
		for child in layer.get_children():
			if child.get_meta("sceneized_planet_map_child", false) and child.get_meta("sceneized_planet_map_kind", "") != "city":
				if child in retained_nodes:
					continue
				layer.remove_child(child)
				child.queue_free()
	_sceneized_district_polygon_nodes.clear()
	_sceneized_district_nodes.clear()
	_sceneized_route_segment_nodes.clear()
	_sceneized_movement_trail_nodes.clear()
	_sceneized_monster_token_nodes.clear()
	_sceneized_route_marker_nodes.clear()
	_sceneized_selection_nodes.clear()
	_sceneized_map_event_effect_nodes.clear()
	_sceneized_action_callout_nodes.clear()


func _clear_sceneized_node_list(nodes: Array[Node]) -> void:
	for node in nodes:
		if node == null or not is_instance_valid(node):
			continue
		var parent := node.get_parent()
		if parent != null:
			parent.remove_child(node)
		node.queue_free()
	nodes.clear()


func _configure_editable_layers() -> void:
	backdrop_layer = get_node_or_null("BackdropLayer") as Control
	orbit_layer = get_node_or_null("OrbitLayer") as Control
	district_layer = get_node_or_null("DistrictLayer") as Control
	weather_layer = get_node_or_null("WeatherLayer") as Control
	route_layer = get_node_or_null("RouteLayer") as Control
	monster_layer = get_node_or_null("MonsterLayer") as Control
	selection_layer = get_node_or_null("SelectionLayer") as Control
	effect_layer = get_node_or_null("EffectLayer") as Control
	callout_layer = get_node_or_null("CalloutLayer") as Control
	debug_overlay_layer = get_node_or_null("DebugOverlayLayer") as Control
	globe_backdrop = get_node_or_null("BackdropLayer/PlanetGlobeBackdrop") as Control
	orbit_guide = get_node_or_null("OrbitLayer/PlanetOrbitGuide") as Control
	focus_range_overlay = get_node_or_null("SelectionLayer/PlanetFocusRangeOverlay") as Control
	scale_hint = get_node_or_null("DebugOverlayLayer/PlanetMapScaleHint") as Control
	for layer_name in EDITABLE_LAYER_NAMES:
		var layer := get_node_or_null(NodePath(layer_name)) as Control
		if layer == null:
			continue
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.set_meta("mcp_planet_map_layer", layer_name)


func _sync_weather_overlay_layout() -> void:
	if _v076_defer_hidden_sceneized_work():
		return
	if weather_layer == null or not weather_layer.has_method("set_region_layout") or size.x <= 1.0 or size.y <= 1.0:
		return
	var overview_compact := _sceneized_overview_compact()
	if weather_layer.has_method("set_compact_mode"):
		weather_layer.call("set_compact_mode", overview_compact)
	var overview_positions := _overview_weather_marker_positions() if overview_compact else {}
	var normalized_positions: Dictionary = {}
	for index in range(districts.size()):
		var position: Vector2 = overview_positions.get(index, get_district_control_position(index))
		normalized_positions[index] = Vector2(
			clampf(position.x / size.x, 0.0, 1.0),
			clampf(position.y / size.y, 0.0, 1.0)
		)
	weather_layer.call("set_region_layout", normalized_positions)


func _overview_weather_marker_positions() -> Dictionary:
	var label_positions := _overview_district_label_positions()
	var occupied: Array[Rect2] = []
	for index in range(districts.size()):
		var selected := index == selected_district
		var label_size := Vector2(128, 106) if selected else Vector2(92, 28)
		var label_center: Vector2 = label_positions.get(index, get_district_control_position(index))
		occupied.append(Rect2(label_center - label_size * 0.5, label_size).grow(5.0))
	var result := {}
	for index in range(districts.size()):
		var selected := index == selected_district
		var label_center: Vector2 = label_positions.get(index, get_district_control_position(index))
		var offsets: Array = [
			Vector2(88.0, 0.0), Vector2(-88.0, 0.0), Vector2(0.0, -76.0), Vector2(0.0, 76.0),
		] if selected else [
			Vector2(0.0, 52.0), Vector2(0.0, -52.0), Vector2(76.0, 0.0), Vector2(-76.0, 0.0),
		]
		var chosen := _clamp_weather_marker_center(label_center + offsets[0])
		for offset in offsets:
			var candidate := _clamp_weather_marker_center(label_center + offset)
			var candidate_rect := Rect2(candidate - Vector2(34, 34), Vector2(68, 68))
			var overlaps_existing := false
			for occupied_rect in occupied:
				if candidate_rect.intersects(occupied_rect):
					overlaps_existing = true
					break
			if not overlaps_existing:
				chosen = candidate
				break
		result[index] = chosen
		occupied.append(Rect2(chosen - Vector2(34, 34), Vector2(68, 68)))
	return result


func _clamp_weather_marker_center(value: Vector2) -> Vector2:
	return Vector2(
		clampf(value.x, 42.0, maxf(42.0, size.x - 42.0)),
		clampf(value.y, 34.0, maxf(34.0, size.y - 48.0))
	)


func _sync_underlay_components() -> void:
	var payload := _build_render_model_payload()
	if globe_backdrop != null and globe_backdrop.has_method("configure"):
		globe_backdrop.call("configure", payload)
	if orbit_guide != null and orbit_guide.has_method("configure"):
		orbit_guide.call("configure", payload)
	if focus_range_overlay != null and focus_range_overlay.has_method("configure"):
		focus_range_overlay.call("configure", payload)
	if scale_hint != null and scale_hint.has_method("configure"):
		scale_hint.call("configure", payload)


func _build_render_model_payload() -> Dictionary:
	if _render_model != null and _render_model.has_method("build_from_map_view"):
		var payload_variant: Variant = _render_model.call("build_from_map_view", self)
		if payload_variant is Dictionary:
			return (payload_variant as Dictionary).duplicate(true)
	return {}


func _remaining_draw_backed_surfaces() -> Array[String]:
	if _render_model != null and _render_model.has_method("remaining_draw_backed_surfaces"):
		var surfaces_variant: Variant = _render_model.call("remaining_draw_backed_surfaces")
		var result: Array[String] = []
		if surfaces_variant is Array:
			for surface in surfaces_variant:
				result.append(str(surface))
		return result
	return ["legacy_region_fill_fallback", "legacy_region_label_fallback"]


func _draw_backed_surfaces() -> Array[String]:
	var result: Array[String] = []
	if legacy_draw_fallback_enabled or legacy_draw_fallback_used or not sceneized_visual_cutover_enabled:
		result.append("legacy_map_underlay_fallback")
	return result


func _underlay_component_sceneized(node: Control, component_name: String) -> bool:
	return node != null and node.has_method("configure") and str(node.get_meta("mcp_sceneized_component", "")) == component_name


func _on_sceneized_district_pressed(index: int) -> void:
	if index < 0:
		return
	district_selected.emit(index)


func _on_sceneized_district_double_pressed(index: int) -> void:
	if index < 0:
		return
	district_selected.emit(index)
	district_double_clicked.emit(index)


func _sceneized_world_projection(value: Variant) -> Dictionary:
	var world_position := _as_vector2(value)
	if size.x <= 1.0 or size.y <= 1.0:
		return {"position": Vector2.ZERO, "visible": false, "z": -1.0}
	return _map_event_screen_position(world_position)


func _sceneized_world_to_control(value: Variant) -> Vector2:
	var world_position := _as_vector2(value)
	var projection := _sceneized_world_projection(world_position)
	return projection.get("position", _world_to_screen(world_position))


func _compact_monster_token_position(base_position: Vector2, token_index: int) -> Vector2:
	var center := size * 0.5
	if has_method("_globe_center"):
		center = call("_globe_center") as Vector2
	var radial := (base_position - center).normalized()
	if radial.length_squared() < 0.01:
		radial = Vector2.UP
	var tangent := Vector2(-radial.y, radial.x)
	var lane := float((token_index % 3) - 1)
	return base_position + radial * 34.0 + tangent * lane * 20.0


func _sceneized_route_segment(from_world: Vector2, to_world: Vector2, require_both_visible := false, clip_at_limb := false) -> Dictionary:
	if _is_globe_mode():
		var from_projected := _project_globe(from_world)
		var to_projected := _project_globe(to_world)
		var from_visible := bool(from_projected.get("visible", true))
		var to_visible := bool(to_projected.get("visible", true))
		if (not from_visible and not to_visible) or (require_both_visible and not (from_visible and to_visible)):
			return {}
		var start: Vector2 = from_projected.position
		var finish: Vector2 = to_projected.position
		if clip_at_limb and from_visible != to_visible:
			# The chord and its great-circle arc cross the camera plane in the same radial direction.
			var from_z: float = from_projected.z
			var to_z: float = to_projected.z
			var center := _globe_center()
			var radial := start.lerp(finish, clampf(from_z / (from_z - to_z), 0.0, 1.0)) - center
			if radial.is_zero_approx():
				return {}
			var limb := center + radial.normalized() * _globe_radius()
			if from_visible:
				finish = limb
			else:
				start = limb
		return {"from_position": start, "to_position": finish}
	return {
		"from_position": _world_to_screen(from_world),
		"to_position": _world_to_screen(to_world),
	}


func _sceneized_map_event_effect_payload(effect: Dictionary, effect_index: int, keep_hidden_target := false) -> Dictionary:
	var fallback_position := _as_vector2(effect.get("position", Vector2.ZERO))
	var kind := str(effect.get("kind", "impact"))
	var from_world := _as_vector2(effect.get("from", fallback_position))
	var to_world := _as_vector2(effect.get("to", fallback_position))
	var from_projected := _map_event_screen_position(from_world)
	var to_projected := _map_event_screen_position(to_world)
	var center_projected := _map_event_screen_position(fallback_position)
	var attack_effect := kind == "laser" or kind == "beam" or kind == "melee"
	if attack_effect and not bool(from_projected.get("visible", true)) and not bool(to_projected.get("visible", true)):
		return {}
	if not attack_effect and not keep_hidden_target and not bool(center_projected.get("visible", true)):
		return {}
	return {
		"kind": kind,
		"from_position": from_projected.get("position", Vector2.ZERO),
		"to_position": to_projected.get("position", center_projected.get("position", Vector2.ZERO)),
		"screen_position": center_projected.get("position", to_projected.get("position", Vector2.ZERO)),
		"target_visible": bool(center_projected.get("visible", true)),
		"label": str(effect.get("label", "")),
		"life": float(effect.get("life", effect.get("duration", 1.0))),
		"duration": float(effect.get("duration", 1.0)),
		"radius_px": maxf(12.0, float(effect.get("radius_m", 70.0)) * maxf(_scale, 0.1)),
		"motion_family": str(effect.get("motion_family", "")),
		"effect_layer": str(effect.get("effect_layer", "")),
		"card_style": str(effect.get("card_style", "")),
		"effect_index": effect_index,
		"accent": _color_to_hex(effect.get("color", Color("#fbbf24"))),
	}


func _action_callout_title(callout: Dictionary) -> String:
	if str(callout.get("title", "")) != "":
		return str(callout.get("title", ""))
	var actor := str(callout.get("actor", "Action"))
	var action := str(callout.get("action", ""))
	if action == "":
		return actor
	return "%s | %s" % [actor, action]


func _draw_legacy_map_underlay_without_sceneized_surfaces() -> void:
	legacy_draw_fallback_used = true
	var saved_trails := movement_trails
	var saved_callouts := action_callouts
	var saved_effects := map_event_effects
	movement_trails = []
	action_callouts = []
	map_event_effects = []
	super._draw()
	movement_trails = saved_trails
	action_callouts = saved_callouts
	map_event_effects = saved_effects


func _current_sceneized_projection_signature() -> String:
	var snapshot := get_projection_debug_snapshot() if has_method("get_projection_debug_snapshot") else {}
	var mode := str(snapshot.get("mode", ""))
	var center := _as_vector2(snapshot.get("view_center_m", Vector2.ZERO))
	return "|".join([
		str(int(size.x)),
		str(int(size.y)),
		str(districts.size()),
		str(selected_district),
		str(_rounded_float(float(snapshot.get("view_zoom", 0.0)), 100.0)),
		str(_rounded_float(float(snapshot.get("target_view_zoom", 0.0)), 100.0)),
		str(_rounded_float(float(snapshot.get("globe_blend", 0.0)), 100.0)),
		str(_rounded_float(center.x, 10.0)),
		str(_rounded_float(center.y, 10.0)),
		str(int(snapshot.get("focus_target_district", -1))),
		str(_rounded_float(float(snapshot.get("focus_beacon_alpha", 0.0)), 10.0)),
		mode,
		visual_layer_focus,
		str(sceneized_visual_cutover_enabled),
		str(legacy_draw_fallback_enabled),
	])


func _sceneized_structural_payload_signature(
	map_districts: Array,
	selected: int,
	map_city_markers: Array,
	map_route_markers: Array,
	map_trade_product: String,
	layer_focus: String
) -> String:
	return _build_visual_payload_signature(
		map_districts,
		selected,
		[],
		[],
		[],
		[],
		map_city_markers,
		map_route_markers,
		map_trade_product,
		layer_focus
	)


func _sceneized_overview_compact() -> bool:
	var snapshot := get_projection_debug_snapshot() if has_method("get_projection_debug_snapshot") else {}
	return str(snapshot.get("mode", "globe")) == "globe" or float(snapshot.get("globe_blend", 1.0)) > 0.62


func _overview_route_group_key(route: Dictionary) -> String:
	return "%s|%s" % [
		_route_product_display(route),
		"blocked" if bool(route.get("disrupted", false)) else "open",
	]


func _route_product_display(route: Dictionary) -> String:
	var product := str(route.get("product", trade_product)).strip_edges()
	return product if product != "" else "商路"


func _rounded_float(value: float, scale_value: float) -> float:
	if scale_value <= 0.0:
		return value
	return roundf(value * scale_value) / scale_value


func _sceneized_polygon_points(value: Variant) -> PackedVector2Array:
	var world_points := _route_points(value)
	if world_points.size() < 3:
		return PackedVector2Array()
	if _is_globe_mode():
		return _globe_projected_polygon(world_points)
	return _screen_polygon(world_points)


func _route_points(value: Variant) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if not (value is Array):
		return result
	for item in value:
		result.append(_as_vector2(item))
	return result


func _as_vector2(value: Variant) -> Vector2:
	if value is Vector2:
		return value as Vector2
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	if value is Dictionary:
		var dict := value as Dictionary
		return Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)))
	return Vector2.ZERO


func _palette_hex(index: int) -> String:
	if palette.is_empty():
		return "#38bdf8"
	var color_variant: Variant = palette[index % palette.size()]
	return _color_to_hex(color_variant)


func _route_accent_hex(product: String) -> String:
	match product:
		"ore", "工业商品":
			return "#94a3b8"
		"water", "航运商品":
			return "#38bdf8"
		"food", "生命商品":
			return "#22c55e"
		"fuel", "能源商品":
			return "#f97316"
		"data", "科技商品":
			return "#a855f7"
		"商贸商品":
			return "#c084fc"
	return "#facc15"


func _color_to_hex(value: Variant) -> String:
	if value is Color:
		return "#%s" % (value as Color).to_html(false)
	var text := str(value)
	if text.begins_with("#"):
		return text
	return "#%s" % text


func _live_node_count(nodes: Array[Node]) -> int:
	var count := 0
	for node in nodes:
		if is_instance_valid(node):
			count += 1
	return count


func _draw_sceneized_placeholder() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if rect.size.x <= 1.0 or rect.size.y <= 1.0:
		return
	var center := rect.size * 0.5
	var radius := maxf(24.0, minf(rect.size.x, rect.size.y) * 0.32)
	draw_rect(rect, Color("#020617"), true)
	var outer := Color("#0f766e")
	outer.a = 0.16
	draw_circle(center, radius * 1.18, outer)
	draw_circle(center, radius, Color("#082f49"))
	draw_arc(center, radius + 8.0, 0.0, TAU, 96, Color("#facc15"), 1.4, true)
	draw_arc(center, radius * 0.64, 0.0, TAU, 80, Color("#38bdf8", 0.32), 1.0, true)
	draw_arc(center, radius * 0.38, 0.0, TAU, 72, Color("#22c55e", 0.26), 1.0, true)
	for i in range(6):
		var angle := TAU * float(i) / 6.0 - PI * 0.18
		var pos := center + Vector2(cos(angle), sin(angle)) * radius * 0.56
		var color := Color("#38bdf8").lerp(Color("#f59e0b"), float(i) / 5.0)
		color.a = 0.66
		draw_circle(pos, maxf(5.0, radius * 0.045), color)
	var font := get_theme_default_font()
	draw_string(
		font,
		center + Vector2(-radius * 0.72, radius + 26.0),
		preview_note,
		HORIZONTAL_ALIGNMENT_CENTER,
		radius * 1.44,
		12,
		Color("#cbd5e1")
	)


func _v076_can_defer_same_chain_solar_flush() -> bool:
	if _sceneized_projection_batch_depth != 2:
		return false
	if get_script() != load("res://scripts/ui/planet_map_view.gd"):
		return false
	var own_source := (get_script() as Script).source_code
	if own_source.count(_V076_SAME_CHAIN_OWN_MAP_SOURCE_DIGEST) != 1:
		return false
	if own_source.replace(_V076_SAME_CHAIN_OWN_MAP_SOURCE_DIGEST, "0".repeat(64)).sha256_text() != _V076_SAME_CHAIN_OWN_MAP_SOURCE_DIGEST:
		return false
	if solar_camera_controller == null or not is_instance_valid(solar_camera_controller):
		return false
	var callback_script := solar_camera_controller.get_script() as Script
	if callback_script != preload("res://scripts/ui/map/planet_solar_camera_controller.gd"):
		return false
	if solar_camera_controller.get("_map_view") != self:
		return false
	# Fresh source reads, never cached authorization. The official callback
	# only writes solar/camera/button fields, and never queries projection nodes.
	if callback_script.source_code.sha256_text() != "75a583d3196e24adce968536da28ce64b7ff39d255b641f6e5c20938c98cc35d":
		return false
	var camera_base := (get_script() as Script).get_base_script()
	if camera_base == null or camera_base.source_code.sha256_text() != "98419c35ec7a3f5b50ff306befc9ce6df8168ca7816443c0ce3f1950752b6969":
		return false
	return true

# Development-only bounded CPU counters. No scene, authority, RNG, receipt,
# resource, pixel or private gameplay data is read by this instrumentation.
# Counts persist per Node; callers compare primitive snapshots at cue boundaries.
var _v076_motion_cpu_profile_enabled := OS.get_environment("V076_MAP_MOTION_CPU_PROFILE") == "1"
var _v076_motion_cpu_profile: Dictionary = {
	"planet_process_total": {"count": 0, "total_usec": 0, "max_usec": 0},
	"planet_base_process": {"count": 0, "total_usec": 0, "max_usec": 0},
	"planet_projection_signature": {"count": 0, "total_usec": 0, "max_usec": 0},
	"planet_projection_nodes_immediate": {"count": 0, "total_usec": 0, "max_usec": 0},
	"planet_draw_cpu": {"count": 0, "total_usec": 0, "max_usec": 0},
	"planet_sceneized_full_sync": {"count": 0, "total_usec": 0, "max_usec": 0},
	"planet_sceneized_dynamic_sync": {"count": 0, "total_usec": 0, "max_usec": 0},
}


func _v076_record_motion_cpu(section: String, elapsed_usec: int) -> void:
	var counter: Dictionary = _v076_motion_cpu_profile[section]
	counter["count"] = int(counter["count"]) + 1
	counter["total_usec"] = int(counter["total_usec"]) + elapsed_usec
	counter["max_usec"] = maxi(int(counter["max_usec"]), elapsed_usec)


func presentation_cpu_profile_snapshot() -> Dictionary:
	return {
		"schema": "V076PresentationMotionCpuPrimitiveProfileV1",
		"enabled": _v076_motion_cpu_profile_enabled,
		"diagnostic_only": true,
		"authority_reads": 0,
		"authority_writes": 0,
		"gpu_timing": false,
		"timings_may_nest_do_not_sum": true,
		"counters": _v076_motion_cpu_profile.duplicate(true),
	}
