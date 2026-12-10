@tool
extends PanelContainer
class_name SpaceSyndicatePlanetCityMarker

signal facility_presentation_finished(
	receipt_id: String,
	evidence: Dictionary
)

signal facility_lifecycle_trace_edge(receipt_id: String, edge: Dictionary)

const PlayerIdentityVisuals := preload("res://scripts/ui/v076/v076_player_identity_visuals.gd")

const COMPACT_SIZE := Vector2(40.0, 40.0)
const DETAIL_SIZE := Vector2(92.0, 54.0)
const FACILITY_VISUAL_MODEL_KINDS := {
	"factory": "industrial_factory_silhouette",
	"market": "market_canopy_counter_silhouette",
	"warehouse": "warehouse_crate_bay_silhouette",
	"city": "city_core_silhouette",
}

@onready var tag_label: Label = %CityMarkerTagLabel
@onready var detail_rows: VBoxContainer = %CityMarkerDetailRows
@onready var level_label: Label = %CityMarkerLevelLabel
@onready var product_label: Label = %CityMarkerProductLabel

var _compact := true
var _facility_type := "city"
var _marker_id := ""
var _region_id := ""
var _facility_id := ""
var _slot_id := ""
var _visual_signature := ""
var _damage_points := 0
var _last_tag_text := "C"
var _last_level := 1
var _last_products_raw: Array = []
var _configured_public_owner := ""
var _configured_owner_withheld := false
var _public_marker_index := -1
var _owner_public_id := ""
var _owner_anonymous := true
var _owner_visual: Dictionary = {}
var _lifecycle_state := "PRESENTED"
var _commit_animation_count := 0
var _commit_animation_started_msec := -1
var _commit_animation_start_scale := Vector2.ONE
var _projection_tween: Tween
var _facility_presentation_tween: Tween
var _facility_presentation_active: Dictionary = {}
var _facility_presentation_queue: Array[Dictionary] = []
var _facility_presentation_fingerprints: Dictionary = {}
var _facility_presentation_finished_ids: Dictionary = {}
var _facility_presentation_evidence: Array[Dictionary] = []
var _facility_presentation_started_count := 0
var _facility_presentation_finished_count := 0
var _facility_presentation_duplicate_count := 0
var _facility_presentation_collision_count := 0
var _facility_presentation_rejection_count := 0
var _facility_presentation_sequence := 0
var _facility_lifecycle_trace_enabled: bool = false
var _reduced_motion := false
var _instant_test_mode := false
var _screen_shake_enabled := true
var _facility_presentation_cue_counts := {
	"FACILITY_BUILD": 0,
	"FACILITY_UPGRADE": 0,
	"FACILITY_REPAIR": 0,
}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	set_meta("mcp_sceneized_component", "PlanetCityMarker")
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not _visual_signature.is_empty():
		_apply_localized_tooltip()


func _localized_product_token(raw_token: String) -> String:
	var key := raw_token.strip_edges().to_lower()
	match key:
		"life":
			return tr("生命")
		"energy":
			return tr("能源")
		"industry":
			return tr("工业")
		"technology", "tech":
			return tr("科技")
		"commerce":
			return tr("商业")
		"shipping":
			return tr("航运")
	return tr(raw_token)


func _matches_public_marker(row: Variant) -> bool:
	if not row is Dictionary or row.get("region_id", "") != _region_id:
		return false
	if not _slot_id.is_empty() and row.get("slot_id", "") != _slot_id:
		return false
	if not _facility_id.is_empty() and row.get("facility_id", "") != _facility_id:
		return false
	if not _slot_id.is_empty() or not _facility_id.is_empty():
		return true
	return not _marker_id.is_empty() and row.get("marker_id", "") == _marker_id


func _current_public_marker(rows: Array) -> Dictionary:
	if _public_marker_index >= 0 and _public_marker_index < rows.size() and _matches_public_marker(rows[_public_marker_index]):
		return rows[_public_marker_index]
	for index in rows.size():
		if _matches_public_marker(rows[index]):
			_public_marker_index = index
			return rows[index]
	_public_marker_index = -1
	return {}


func _resolve_public_owner_from_map() -> void:
	var owner_id := _configured_public_owner
	var withheld := _configured_owner_withheld
	var roster: Dictionary = {}
	var view := _parent_map_view()
	if view != null:
		var public_seats: Variant = view.get_meta("v076_public_owner_visuals", {})
		if public_seats is Dictionary:
			roster = public_seats
		var rows: Variant = view.get("city_markers")
		var row := _current_public_marker(rows) if rows is Array else {}
		if not row.is_empty():
			var published_id := str(row.get("owner_public_id", "")).strip_edges()
			withheld = withheld or row.get("anonymous") == true or row.get("owner_hidden") == true
			if not owner_id.is_empty() and owner_id != published_id:
				withheld = true
			owner_id = published_id
	_owner_visual = PlayerIdentityVisuals.resolve_public_owner(owner_id, roster, withheld)
	_owner_anonymous = bool(_owner_visual.get("is_anonymous", true))
	_owner_public_id = "" if _owner_anonymous else owner_id


func _parent_map_view() -> Control:
	var cursor: Node = get_parent()
	while cursor != null:
		if cursor is Control and cursor.has_method("set_map"):
			return cursor as Control
		cursor = cursor.get_parent()
	return null


func refresh_public_owner_visuals() -> void:
	_resolve_public_owner_from_map()
	_apply_localized_tooltip()
	queue_redraw()


func _apply_localized_tooltip() -> void:
	var type_key: String = str({"factory": "工厂", "market": "市场", "warehouse": "仓库"}.get(_facility_type, "城市"))
	var type_label: String = tr(type_key)
	var damage_label: String = tr("· 受损 %d", &"table_region") % _damage_points if _damage_points > 0 else tr("· 状态正常", &"table_region")
	var localized_products := PackedStringArray()
	for item in _last_products_raw:
		localized_products.append(_localized_product_token(str(item)))
	var prod_text := " / ".join(localized_products)
	var owner_line := ""
	if not _owner_anonymous:
		var alias := tr("你") if _owner_visual.is_local_player else str(_owner_visual.display_alias).strip_edges()
		var caption := "%s %s" % [_owner_visual.code, alias] if V074VirtualizedTargetRail.safe_public_name(alias) else str(_owner_visual.code)
		owner_line = "\n" + (tr("归属：%s", &"table_region") % caption)
	else:
		owner_line = "\n" + tr("归属：匿名", &"table_region")
	tooltip_text = "%s · %s · L%d %s\n%s%s" % [type_label, _last_tag_text, _last_level, damage_label, prod_text, owner_line]
	if product_label != null:
		product_label.text = _short_text(prod_text, 10)


func set_facility_lifecycle_trace_enabled(enabled: bool) -> void:
	_facility_lifecycle_trace_enabled = enabled


func _emit_facility_lifecycle_trace_edge(
	receipt_id: String,
	edge_name: String,
	playback_evidence: Dictionary = {}
) -> void:
	if not _facility_lifecycle_trace_enabled:
		return
	var active_receipt_id: String = str(
		_facility_presentation_active.get("receipt_id", "")
	)
	var queue_count: int = _facility_presentation_queue.size()
	var prefix_count: int = mini(queue_count, 16)
	var queue_receipt_ids: Array[String] = []
	for queue_index: int in range(prefix_count):
		var prefix_presentation: Dictionary = _facility_presentation_queue[queue_index]
		queue_receipt_ids.append(str(prefix_presentation.get("receipt_id", "")))
	var queue_position: int = -1
	var blocking_receipt_id: String = ""
	var preceding_receipt_id: String = active_receipt_id
	var scan_position: int = 0
	for queued_presentation: Dictionary in _facility_presentation_queue:
		var queued_receipt_id: String = str(queued_presentation.get("receipt_id", ""))
		if queued_receipt_id == receipt_id:
			queue_position = scan_position
			blocking_receipt_id = preceding_receipt_id
			break
		preceding_receipt_id = queued_receipt_id
		scan_position += 1
	var edge: Dictionary = {
		"edge_name": edge_name,
		"observed_msec": Time.get_ticks_msec(),
		"receipt_id": receipt_id,
		"marker_instance_id": get_instance_id(),
		"marker_id": _marker_id,
		"facility_id": _facility_id,
		"slot_id": _slot_id,
		"region_id": _region_id,
		"marker_started_msec": int(playback_evidence.get("started_msec", -1)),
		"marker_completed_msec": int(playback_evidence.get("completed_msec", -1)),
		"playback_marker_id": str(playback_evidence.get("marker_id", "")),
		"playback_facility_id": str(playback_evidence.get("facility_id", "")),
		"playback_slot_id": str(playback_evidence.get("slot_id", "")),
		"playback_region_id": str(playback_evidence.get("region_id", "")),
		"active_receipt_id": active_receipt_id,
		"queue_receipt_ids": queue_receipt_ids,
		"queue_count": queue_count,
		"queue_omitted_count": queue_count - prefix_count,
		"queue_position": queue_position,
		"blocking_receipt_id": blocking_receipt_id,
	}
	facility_lifecycle_trace_edge.emit(receipt_id, edge)


func set_presentation_motion_policy(
	reduced_motion: bool,
	screen_shake_enabled: bool = true,
	instant_test_mode: bool = false
) -> void:
	_reduced_motion = reduced_motion
	_screen_shake_enabled = screen_shake_enabled
	_instant_test_mode = instant_test_mode


func presentation_motion_policy_snapshot() -> Dictionary:
	return {
		"schema": "V076FacilityMarkerMotionPolicyV1",
		"motion_mode": _motion_mode(),
		"reduced_motion": _reduced_motion,
		"instant_test_mode": _instant_test_mode,
		"screen_shake_enabled": (
			_screen_shake_enabled
			and not _reduced_motion
			and not _instant_test_mode
		),
		"production_ui_instant_test_mode_reachable": false,
	}


func configure(data: Dictionary) -> void:
	var next_type := str(data.get("facility_type", "city")).to_lower()
	var next_marker_id := str(data.get("marker_id", data.get("facility_id", data.get("slot_id", ""))))
	var next_damage := int(data.get("damage_points", 0))
	var next_signature := "%s|%s|%s|%s|%s|%s" % [
		next_marker_id,
		next_type,
		int(data.get("level", 1)),
		next_damage,
		int(data.get("damage_revision", 0)),
		bool(data.get("active", true)),
	]
	var lifecycle_changed := not _visual_signature.is_empty() and next_signature != _visual_signature
	var prior_damage := _damage_points
	_compact = bool(data.get("compact", true))
	_facility_type = next_type
	_marker_id = next_marker_id
	_region_id = str(data.get("region_id", ""))
	_facility_id = str(data.get("facility_id", ""))
	_slot_id = str(data.get("slot_id", ""))
	_damage_points = next_damage
	if _facility_presentation_active.is_empty():
		_lifecycle_state = "DAMAGED" if next_damage > 0 else "PRESENTED"
	var marker_size := COMPACT_SIZE if _compact else DETAIL_SIZE
	custom_minimum_size = marker_size
	size = marker_size
	position = _as_vector2(data.get("screen_position", Vector2.ZERO)) - marker_size * 0.5
	var stable_name := next_marker_id if not next_marker_id.is_empty() else str(data.get("tag", "city"))
	name = "PlanetCityMarker_%s" % stable_name.replace("/", "_").replace(":", "_")
	var tag_text := str(data.get("tag", "C"))
	var level := maxi(1, int(data.get("level", 1)))
	_last_tag_text = tag_text
	_last_level = level
	var raw_prods: Variant = data.get("products", [])
	_last_products_raw = (raw_prods as Array).duplicate(true) if raw_prods is Array else []
	if tag_label != null:
		tag_label.text = tag_text.left(2)
		# The code-native silhouette is the primary facility identity.  Keep the
		# letter only as a secondary detail-mode badge; at overview scale it used
		# to cover nearly the entire factory/market/warehouse outline.
		tag_label.visible = not _compact or _facility_type == "city"
	if detail_rows != null:
		detail_rows.visible = not _compact
	if level_label != null:
		level_label.text = "L%d" % level
	_configured_public_owner = str(data.get("owner_public_id", "")).strip_edges()
	_configured_owner_withheld = data.get("anonymous") == true or data.get("owner_hidden") == true
	_resolve_public_owner_from_map()
	_apply_localized_tooltip()
	_refresh_style(Color(str(data.get("accent", "#38bdf8"))), bool(data.get("active", true)))
	_visual_signature = next_signature
	queue_redraw()
	if lifecycle_changed and is_inside_tree():
		if _projection_tween != null and _projection_tween.is_valid():
			_projection_tween.kill()
		scale = (
			Vector2.ONE
			if _instant_test_mode
			else (
				Vector2(0.96, 0.96)
				if _reduced_motion
				else Vector2(0.82, 0.82)
			)
		)
		# Projection refreshes can arrive again while the globe is settling.  Keep
		# the marker above its own human-visible alpha contract throughout this
		# read-only lifecycle tween instead of briefly dimming a committed facility
		# below the 0.85 visibility floor.
		modulate = Color(1, 1, 1, 0.88)
		_projection_tween = create_tween()
		_projection_tween.set_parallel(true)
		var projection_duration := _motion_duration(0.42, 0.16)
		_projection_tween.tween_property(
			self, "scale", Vector2.ONE, projection_duration
		)
		_projection_tween.tween_property(
			self, "modulate", Color.WHITE, projection_duration
		)
	elif prior_damage > 0 and next_damage <= 0 and is_inside_tree():
		if _projection_tween != null and _projection_tween.is_valid():
			_projection_tween.kill()
		modulate = Color("#a7f3d0")
		_projection_tween = create_tween()
		_projection_tween.tween_property(
			self,
			"modulate",
			Color.WHITE,
			_motion_duration(0.42, 0.16)
		)


func update_projection(
	screen_position: Variant,
	compact_mode: bool,
	marker_data: Dictionary = {}
) -> bool:
	if compact_mode != _compact:
		return false
	if not marker_data.is_empty():
		var next_signature := "%s|%s|%s|%s|%s|%s" % [
			str(marker_data.get("marker_id", marker_data.get("facility_id", marker_data.get("slot_id", "")))),
			str(marker_data.get("facility_type", "city")).to_lower(),
			int(marker_data.get("level", 1)),
			int(marker_data.get("damage_points", 0)),
			int(marker_data.get("damage_revision", 0)),
			bool(marker_data.get("active", true)),
		]
		if next_signature != _visual_signature:
			# Geometry belongs to this Control, never the shared public marker DTO.
			var visual_data := marker_data.duplicate(true)
			visual_data["screen_position"] = _as_vector2(screen_position)
			configure(visual_data)
			return true
	var marker_size := size
	if marker_size.x <= 0.0 or marker_size.y <= 0.0:
		marker_size = custom_minimum_size
	position = _as_vector2(screen_position) - marker_size * 0.5
	return true


func has_pending_facility_presentation() -> bool:
	return (
		not _facility_presentation_active.is_empty()
		or not _facility_presentation_queue.is_empty()
	)


func play_commit_animation() -> void:
	"""Presentation-only build cue for an already-authoritative marker."""
	_facility_presentation_sequence += 1
	play_facility_presentation(
		"FACILITY_BUILD",
		"legacy.marker.commit.%d" % _facility_presentation_sequence
	)


func play_facility_presentation(cue_id: String, receipt_id: String) -> Dictionary:
	"""Queue a typed visual cue for an already-authoritative facility marker."""
	var normalized_cue := cue_id.strip_edges().to_upper()
	var normalized_receipt := receipt_id.strip_edges()
	if (
		normalized_receipt.is_empty()
		or not _facility_presentation_cue_counts.has(normalized_cue)
	):
		_facility_presentation_rejection_count += 1
		return {
			"accepted": false,
			"reason_code": "facility_presentation_contract_invalid",
		}
	var fingerprint := "|".join([
		normalized_receipt,
		normalized_cue,
		_marker_id,
		_slot_id,
		_region_id,
	]).sha256_text()
	if _facility_presentation_fingerprints.has(normalized_receipt):
		if str(_facility_presentation_fingerprints.get(
			normalized_receipt,
			""
		)) == fingerprint:
			_facility_presentation_duplicate_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_presentation_duplicate",
				"duplicate": true,
			}
		_facility_presentation_collision_count += 1
		return {
			"accepted": false,
			"reason_code": "facility_presentation_identity_collision",
			"collision": true,
		}
	_facility_presentation_fingerprints[normalized_receipt] = fingerprint
	_facility_presentation_queue.append({
		"receipt_id": normalized_receipt,
		"cue_id": normalized_cue,
		"fingerprint": fingerprint,
	})
	if _facility_lifecycle_trace_enabled:
		_emit_facility_lifecycle_trace_edge(normalized_receipt, "marker_enqueue")
	if _facility_presentation_active.is_empty():
		_start_next_facility_presentation()
	return {
		"accepted": true,
		"reason_code": "none",
		"receipt_id": normalized_receipt,
		"cue_id": normalized_cue,
		"queued": true,
	}


func _start_next_facility_presentation() -> void:
	if (
		not _facility_presentation_active.is_empty()
		or _facility_presentation_queue.is_empty()
	):
		return
	var presentation := _facility_presentation_queue.pop_front() as Dictionary
	var receipt_id := str(presentation.get("receipt_id", ""))
	var cue_id := str(presentation.get("cue_id", ""))
	if receipt_id.is_empty() or not _facility_presentation_cue_counts.has(cue_id):
		_facility_presentation_rejection_count += 1
		call_deferred("_start_next_facility_presentation")
		return
	if _projection_tween != null and _projection_tween.is_valid():
		_projection_tween.kill()
	if _facility_presentation_tween != null \
			and _facility_presentation_tween.is_valid():
		_facility_presentation_tween.kill()
	pivot_offset = size * 0.5
	scale = Vector2.ONE
	modulate = Color.WHITE
	var state := {
		"FACILITY_BUILD": "BUILDING",
		"FACILITY_UPGRADE": "UPGRADING",
		"FACILITY_REPAIR": "REPAIRING",
	}.get(cue_id, "PRESENTING") as String
	var start_scale := {
		"FACILITY_BUILD": Vector2(0.62, 0.62),
		"FACILITY_UPGRADE": Vector2(0.90, 0.90),
		"FACILITY_REPAIR": Vector2(0.70, 0.70),
	}.get(cue_id, Vector2.ONE) as Vector2
	var mid_scale := {
		"FACILITY_BUILD": Vector2(0.88, 0.88),
		"FACILITY_UPGRADE": Vector2(1.12, 1.12),
		"FACILITY_REPAIR": Vector2(0.92, 0.92),
	}.get(cue_id, Vector2.ONE) as Vector2
	var start_modulate := {
		"FACILITY_BUILD": Color(1.0, 1.0, 1.0, 0.0),
		"FACILITY_UPGRADE": Color(1.0, 0.86, 0.38, 0.78),
		"FACILITY_REPAIR": Color(0.42, 1.0, 0.70, 0.62),
	}.get(cue_id, Color.WHITE) as Color
	var mid_modulate := {
		"FACILITY_BUILD": Color(1.0, 1.0, 1.0, 0.82),
		"FACILITY_UPGRADE": Color(1.0, 0.94, 0.62, 1.0),
		"FACILITY_REPAIR": Color(0.68, 1.0, 0.82, 0.92),
	}.get(cue_id, Color.WHITE) as Color
	if _reduced_motion:
		start_scale = Vector2(0.96, 0.96)
		mid_scale = Vector2(0.99, 0.99)
		start_modulate.a = maxf(0.72, start_modulate.a)
		mid_modulate.a = maxf(0.90, mid_modulate.a)
	if _instant_test_mode:
		start_scale = Vector2.ONE
		mid_scale = Vector2.ONE
		start_modulate = Color.WHITE
		mid_modulate = Color.WHITE
	_lifecycle_state = state
	_commit_animation_started_msec = Time.get_ticks_msec()
	_commit_animation_start_scale = start_scale
	if cue_id == "FACILITY_BUILD":
		_commit_animation_count += 1
	_facility_presentation_cue_counts[cue_id] = int(
		_facility_presentation_cue_counts.get(cue_id, 0)
	) + 1
	_facility_presentation_started_count += 1
	visible = true
	scale = start_scale
	modulate = start_modulate
	var evidence := {
		"schema": "V076FacilityMarkerPresentationEvidenceV1",
		"presentation_only": true,
		"public_only": true,
		"receipt_id": receipt_id,
		"cue_id": cue_id,
		"facility_action_mode": _facility_mode_for_cue(cue_id),
		"marker_id": _marker_id,
		"facility_id": _facility_id,
		"slot_id": _slot_id,
		"region_id": _region_id,
		"facility_type": _facility_type,
		"start_rect": _transformed_global_rect(),
		"mid_rect": Rect2(),
		"end_rect": Rect2(),
		"started_msec": _commit_animation_started_msec,
		"motion_mode": _motion_mode(),
		"gameplay_mutation_count": 0,
		"rng_draw_delta": 0,
		"authority_sequence_delta": 0,
		"facility_state_mutation_count": 0,
	}
	presentation["evidence"] = evidence
	_facility_presentation_active = presentation
	var duration := _motion_duration(0.52, 0.18)
	_facility_presentation_tween = create_tween()
	_facility_presentation_tween.set_trans(Tween.TRANS_BACK)
	_facility_presentation_tween.set_ease(Tween.EASE_OUT)
	_facility_presentation_tween.tween_property(
		self,
		"scale",
		mid_scale,
		duration * 0.48
	)
	_facility_presentation_tween.parallel().tween_property(
		self,
		"modulate",
		mid_modulate,
		duration * 0.48
	)
	_facility_presentation_tween.tween_callback(
		Callable(self, "_capture_facility_presentation_mid_rect").bind(
			receipt_id
		)
	)
	_facility_presentation_tween.tween_property(
		self,
		"scale",
		Vector2.ONE,
		duration * 0.52
	)
	_facility_presentation_tween.parallel().tween_property(
		self,
		"modulate",
		Color.WHITE,
		duration * 0.52
	)
	_facility_presentation_tween.tween_callback(
		Callable(self, "_complete_facility_presentation").bind(receipt_id)
	)
	queue_redraw()
	if _facility_lifecycle_trace_enabled:
		_emit_facility_lifecycle_trace_edge(receipt_id, "marker_start", evidence)


func _capture_facility_presentation_mid_rect(receipt_id: String) -> void:
	if str(_facility_presentation_active.get("receipt_id", "")) != receipt_id:
		return
	var evidence := (
		_facility_presentation_active.get("evidence", {}) as Dictionary
	).duplicate(true)
	evidence["mid_rect"] = _transformed_global_rect()
	_facility_presentation_active["evidence"] = evidence


func _complete_facility_presentation(receipt_id: String) -> void:
	if _facility_presentation_finished_ids.has(receipt_id):
		_facility_presentation_duplicate_count += 1
		return
	if str(_facility_presentation_active.get("receipt_id", "")) != receipt_id:
		return
	scale = Vector2.ONE
	modulate = Color.WHITE
	_lifecycle_state = "PRESENTED"
	var evidence := (
		_facility_presentation_active.get("evidence", {}) as Dictionary
	).duplicate(true)
	var end_rect := _transformed_global_rect()
	if not (evidence.get("mid_rect", Rect2()) as Rect2).has_area():
		evidence["mid_rect"] = end_rect
	evidence["end_rect"] = end_rect
	evidence["completed_msec"] = Time.get_ticks_msec()
	evidence["rects_complete"] = (
		(evidence.get("start_rect", Rect2()) as Rect2).has_area()
		and (evidence.get("mid_rect", Rect2()) as Rect2).has_area()
		and end_rect.has_area()
	)
	_facility_presentation_finished_ids[receipt_id] = str(
		_facility_presentation_active.get("fingerprint", "")
	)
	_facility_presentation_finished_count += 1
	_facility_presentation_evidence.append(evidence.duplicate(true))
	while _facility_presentation_evidence.size() > 32:
		_facility_presentation_evidence.pop_front()
	_facility_presentation_active = {}
	_facility_presentation_tween = null
	queue_redraw()
	if _facility_lifecycle_trace_enabled:
		_emit_facility_lifecycle_trace_edge(receipt_id, "marker_finish", evidence)
	facility_presentation_finished.emit(receipt_id, evidence.duplicate(true))
	call_deferred("_start_next_facility_presentation")


func _facility_mode_for_cue(cue_id: String) -> String:
	return {
		"FACILITY_BUILD": "BUILD_NEW",
		"FACILITY_UPGRADE": "UPGRADE_OWN",
		"FACILITY_REPAIR": "REPAIR_OWN",
	}.get(cue_id, "") as String


func _transformed_global_rect() -> Rect2:
	var transform := get_global_transform_with_canvas()
	var corners: Array[Vector2] = [
		transform * Vector2.ZERO,
		transform * Vector2(size.x, 0.0),
		transform * size,
		transform * Vector2(0.0, size.y),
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
	return Rect2(minimum, maximum - minimum)


func debug_snapshot() -> Dictionary:
	var rect := _transformed_global_rect()
	var viewport_rect := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var alpha := modulate.a * self_modulate.a
	var minimum_px := 24.0 if _compact else 36.0
	var silhouette_primitive_count := int({
		"factory": 4,
		"market": 4,
		"warehouse": 4,
	}.get(_facility_type, 1))
	var geometry_visible := (
		is_visible_in_tree()
		and rect.has_area()
		and rect.intersects(viewport_rect)
		and minf(rect.size.x, rect.size.y) >= minimum_px
		and alpha >= 0.85
		and not clip_contents
	)
	return {
		"kind": "facility",
		"facility_type": _facility_type,
		"marker_id": _marker_id,
		"region_id": _region_id,
		"facility_id": _facility_id,
		"slot_id": _slot_id,
		"shape_kind": _facility_type,
		"visual_model_kind": str(FACILITY_VISUAL_MODEL_KINDS.get(
			_facility_type,
			"city_core_silhouette"
		)),
		"primary_visual_letter_only": false,
		"primary_visual_silhouette": true,
		"silhouette_primitive_count": silhouette_primitive_count,
		"tag_label_visible": tag_label.visible if tag_label != null else false,
		"damage_points": _damage_points,
		"lifecycle_state": _lifecycle_state,
		"commit_animation_count": _commit_animation_count,
		"commit_animation_active": _lifecycle_state == "BUILDING",
		"commit_animation_started_msec": _commit_animation_started_msec,
		"commit_animation_start_scale": _commit_animation_start_scale,
		"facility_presentation_active_receipt_id": str(
			_facility_presentation_active.get("receipt_id", "")
		),
		"facility_presentation_pending_count": (
			_facility_presentation_queue.size()
		),
		"facility_presentation_started_count": (
			_facility_presentation_started_count
		),
		"facility_presentation_finished_count": (
			_facility_presentation_finished_count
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
		"facility_presentation_cue_counts": (
			_facility_presentation_cue_counts.duplicate(true)
		),
		"facility_presentation_evidence": (
			_facility_presentation_evidence.duplicate(true)
		),
		"presentation_motion_policy": (
			presentation_motion_policy_snapshot()
		),
		"presentation_gameplay_mutation_count": 0,
		"presentation_rng_draw_delta": 0,
		"presentation_authority_sequence_delta": 0,
		"presentation_facility_state_mutation_count": 0,
		"tag": tag_label.text if tag_label != null else "",
		"compact": _compact,
		"detail_visible": detail_rows.visible if detail_rows != null else false,
		"global_rect": rect,
		"viewport_rect": viewport_rect,
		"alpha": alpha,
		"clip_contents": clip_contents,
		"minimum_visual_px": minimum_px,
		"inside_viewport": rect.intersects(viewport_rect),
		"human_visible": geometry_visible,
		"owner_visual_mode": "anonymous_neutral" if _owner_anonymous else "public_owned",
		"owner_anonymous": _owner_anonymous,
		"owner_emblem": str(_owner_visual.get("emblem", PlayerIdentityVisuals.NEUTRAL_EMBLEM)),
		"owner_color_hex": str(_owner_visual.get("color_hex", PlayerIdentityVisuals.NEUTRAL_COLOR_HEX)),
		"owner_public_id": _owner_public_id,
		"tooltip_text": tooltip_text,
	}


func _motion_mode() -> String:
	if _instant_test_mode:
		return "INSTANT_TEST_MODE"
	return "REDUCED_MOTION" if _reduced_motion else "FULL_MOTION"


func _motion_duration(full_seconds: float, reduced_seconds: float) -> float:
	if _instant_test_mode:
		return 0.0
	return reduced_seconds if _reduced_motion else full_seconds


func _draw() -> void:
	# Tactile tabletop standee piece: grounded contact shadow + chamfered brass plinth
	# + unmistakable architectural silhouette + level pips. Zero authority ownership.
	var center := Vector2(size.x * 0.5, size.y * 0.54) if _compact else Vector2(22.0, size.y * 0.55)
	var brass := Color("#e5b55a")
	var ivory := Color("#fff3d6")
	# 1. Grounded contact shadow & chamfered tabletop plinth base
	# Publicly-owned facilities carry player color trim + geometric emblem contour;
	# anonymous facilities stay strictly neutral slate-brass.
	var owner_col: Color = _owner_visual.get("color", PlayerIdentityVisuals.NEUTRAL_COLOR) as Color if not _owner_anonymous else PlayerIdentityVisuals.NEUTRAL_COLOR
	var plinth_rim := owner_col if not _owner_anonymous else Color("#8b9db0")
	var plinth_fill := Color("#101e30", 0.96).lerp(owner_col, 0.24 if not _owner_anonymous else 0.04)
	_draw_ellipse(center + Vector2(0.0, 9.5), 15.8, 5.4, Color(0.01, 0.03, 0.08, 0.72))
	_draw_ellipse(center + Vector2(0.0, 7.2), 13.6, 4.6, plinth_fill)
	_draw_ellipse_outline(center + Vector2(0.0, 7.2), 13.6, 4.6, plinth_rim, 2.1 if not _owner_anonymous else 1.4)
	# 2. Architectural standee body
	match _facility_type:
		"factory":
			var body := Color("#d96b38")
			var dark := Color("#8c3b1c")
			draw_rect(Rect2(center + Vector2(-7.0, -16.0), Vector2(4.2, 12.0)), dark, true)
			draw_rect(Rect2(center + Vector2(-7.0, -16.0), Vector2(4.2, 12.0)), ivory.darkened(0.18), false, 1.0)
			draw_rect(Rect2(center + Vector2(0.5, -20.0), Vector2(4.5, 16.0)), body.lightened(0.06), true)
			draw_rect(Rect2(center + Vector2(0.5, -20.0), Vector2(4.5, 16.0)), ivory, false, 1.0)
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-10.0, -5.0), center + Vector2(-3.0, -9.0),
				center + Vector2(4.0, -5.0), center + Vector2(10.0, -8.0),
				center + Vector2(10.0, 6.5), center + Vector2(-10.0, 6.5),
			]), body)
			draw_polyline(PackedVector2Array([
				center + Vector2(-10.0, 6.5), center + Vector2(-10.0, -5.0),
				center + Vector2(-3.0, -9.0), center + Vector2(4.0, -5.0),
				center + Vector2(10.0, -8.0), center + Vector2(10.0, 6.5),
			]), ivory, 1.3, true)
			draw_rect(Rect2(center + Vector2(-5.0, -1.0), Vector2(10.0, 4.5)), Color("#ffe8a3"), true)
		"market":
			var gold := Color("#eab949")
			var pavilion := Color("#1a3452")
			# Golden domed trading pavilion
			var dome := PackedVector2Array()
			for step in range(13):
				var ang := PI + PI * float(step) / 12.0
				dome.append(center + Vector2(cos(ang) * 11.0, -6.5 + sin(ang) * 9.5))
			draw_colored_polygon(dome, gold)
			draw_polyline(dome, ivory, 1.3, true)
			draw_line(center + Vector2(0.0, -16.0), center + Vector2(0.0, -21.0), ivory, 1.8, true)
			draw_circle(center + Vector2(0.0, -21.5), 2.0, Color("#fff5cf"))
			draw_rect(Rect2(center + Vector2(-9.5, -6.5), Vector2(19.0, 13.0)), pavilion, true)
			draw_rect(Rect2(center + Vector2(-9.5, -6.5), Vector2(19.0, 13.0)), gold.lightened(0.2), false, 1.4)
			draw_line(center + Vector2(-4.0, -6.5), center + Vector2(-4.0, 6.5), gold.lightened(0.24), 1.6, true)
			draw_line(center + Vector2(4.0, -6.5), center + Vector2(4.0, 6.5), gold.lightened(0.24), 1.6, true)
			draw_rect(Rect2(center + Vector2(-2.2, -1.5), Vector2(4.4, 7.5)), Color("#ffe8a3", 0.92), true)
		"warehouse":
			var steel := Color("#3d9cb8")
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-11.0, -6.0), center + Vector2(0.0, -13.0),
				center + Vector2(11.0, -6.0), center + Vector2(11.0, 6.5),
				center + Vector2(-11.0, 6.5),
			]), steel.darkened(0.28))
			draw_polyline(PackedVector2Array([
				center + Vector2(-11.0, 6.5), center + Vector2(-11.0, -6.0),
				center + Vector2(0.0, -13.0), center + Vector2(11.0, -6.0),
				center + Vector2(11.0, 6.5),
			]), Color("#b6e8f6"), 1.5, true)
			draw_line(center + Vector2(-7.0, -2.0), center + Vector2(7.0, -2.0), brass, 1.6, true)
			draw_line(center + Vector2(-7.0, 2.5), center + Vector2(7.0, 2.5), Color("#9fdff2"), 1.6, true)
		_:
			draw_circle(center + Vector2(0.0, -3.0), 8.5, Color("#56c6d8"))
			draw_arc(center + Vector2(0.0, -3.0), 8.5, 0.0, TAU, 24, ivory, 1.4, true)
	# 3. Brass level pips along plinth front
	var pips := clampi(_last_level, 1, 3)
	for p in range(pips):
		var px := center.x + (float(p) - float(pips - 1) * 0.5) * 5.2
		draw_circle(Vector2(px, center.y + 8.6), 1.8, Color("#ffe8a3"))
	# 3b. Distinct geometric owner emblem badge for publicly-owned buildings (never color alone!)
	# Anonymous facilities stay strictly neutral with zero faction emblem or color.
	if not _owner_anonymous:
		PlayerIdentityVisuals.draw_emblem_badge(self, center + Vector2(12.5, -13.5), 6.2, _owner_visual)
	# 4. Crisp damage fracture cue when damaged
	if _damage_points > 0:
		draw_arc(center + Vector2(0.0, -2.0), 13.5, 0.0, TAU, 28, Color("#f06449", 0.88), 2.0, true)
		draw_line(center + Vector2(-8.0, -11.0), center + Vector2(8.0, 5.0), Color("#ff7b61"), 2.2, true)
		draw_line(center + Vector2(8.0, -11.0), center + Vector2(-8.0, 5.0), Color("#ff7b61"), 2.2, true)


func _draw_ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(20):
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw_ellipse_outline(c: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in range(21):
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, width, true)


func _refresh_style(accent: Color, active: bool) -> void:
	if _compact:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0c182a", 0.90) if active else Color("#142032", 0.84)
	style.border_color = Color("#e5b55a").lerp(accent, 0.35) if active else Color("#4a627a", 0.72)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 42.0
	style.content_margin_right = 6.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	add_theme_stylebox_override("panel", style)


func _as_vector2(value: Variant) -> Vector2:
	if value is Vector2:
		return value as Vector2
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	if value is Dictionary:
		var dict := value as Dictionary
		return Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)))
	return Vector2.ZERO


func _joined_strings(value: Variant) -> String:
	var result := PackedStringArray()
	if value is Array:
		for item in value:
			result.append(str(item))
	return " / ".join(result)


func _short_text(value: String, max_chars: int) -> String:
	if value.length() <= max_chars:
		return value
	return value.substr(0, maxi(0, max_chars - 3)) + "..."
