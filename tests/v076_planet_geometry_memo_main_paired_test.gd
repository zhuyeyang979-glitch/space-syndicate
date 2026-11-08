extends "res://tests/v076_natural_combat_animation_capture.gd"

# Main opens only by normal pointer/PopupMenu; no world/card/resource injection.
# Paired adapter geometry variants below are labelled separate component data,
# never written into live Main authority/presentation. No pixel readback or video.
const GEO_ADAPTER := preload("res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd")
const GEO_REFERENCE := preload("res://tests/fixtures/v074_planet_geometry_before_memo_reference.gd")
const GEO_MAP_SCENE := preload("res://scenes/ui/PlanetMapView.tscn")
const SNAPSHOT_FIELDS := ["revision", "viewer_index", "authorization_revision", "districts", "width_m", "height_m", "selected_district", "palette", "movement_trails", "action_callouts", "map_event_effects", "unit_markers", "city_markers", "route_markers", "selected_trade_product", "selected_map_layer_focus", "solar_presentation", "weather_forecast", "weather_overlay", "motion_mode", "presentation_seed", "geometry_fingerprint"]
const GEO_DERIVED_CURRENT := preload("res://tests/fixtures/v076_geometry_memo_derived_current.gd")
const GEO_DERIVED_REFERENCE := preload("res://tests/fixtures/v076_geometry_memo_derived_reference.gd")
class CallbackReceipt:
	extends RefCounted
	var calls: int = 0
	var base: Dictionary = {}
	var projection: Dictionary = {}
	var reentrant_adapter: RefCounted
	var inner_payloads: Array = []
	func to_dictionary() -> Dictionary:
		calls += 1
		if reentrant_adapter != null:
			inner_payloads.append(reentrant_adapter.call("build_map_view_payload", base, projection))
		var value := base.duplicate(true)
		if calls % 2 == 0:
			value["map_id"] = str(value.get("map_id", "")) + ".callback.second"
		return value

var _geo_checks := 0
var _geo_timings: Array = []
var _geo_failures: Array[String] = []


func _run() -> void:
	OS.set_environment("V076_PLANET_STATIC_GEOMETRY_MEMO", "1")
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 90000
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	_application = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	if not _geo_require(_screen != null and _flow != null, "real Main Screen/Composition loaded"):
		_geo_finish()
		return
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node
	_surface = _screen.find_child("CombatSurface", true, false) as Control
	if not _geo_require(_runtime != null, "actual RuntimeOwner loaded"):
		_geo_finish()
		return
	if not _geo_require(await _start_from_normal_menu(), "normal pointer and PopupMenu New Game route"):
		_geo_finish()
		return
	if not _geo_require(await _wait_match_started(20000), "actual match started"):
		_geo_finish()
		return
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		_geo_expect(await _click_button(skip, "geometry_main_coach_skip"), "actual coach control receives pointer")
		await _frames(4)
	var live_adapter := _runtime.get("_planet_presentation_adapter") as RefCounted
	_geo_expect(live_adapter != null and live_adapter.has_method("_geometry_memo_context"), "Main uses selected actual presentation adapter")
	var live_map := _screen.call("_presentation_planet_map_view") as Control
	_geo_expect(live_map != null and live_map.is_visible_in_tree(), "real embedded map is visible")
	if not _geo_failures.is_empty():
		_geo_finish()
		return
	var live_hits_before: int = int(live_adapter.get("_geometry_cache_hits"))
	await _geo_pointer_selection(live_map)
	_geo_expect(int(live_adapter.get("_geometry_cache_hits")) > live_hits_before, "actual Main live map selection reaches qualified geometry memo")
	var receipt := (_runtime.get("_map_genesis_receipt") as Dictionary).duplicate(true)
	var projection := (_runtime.call("player_snapshot", _runtime.call("local_player_id")) as Dictionary).duplicate(true)
	projection["sun_direction"] = _runtime.get("_current_sun_direction")
	projection["solar_threshold"] = float(receipt.get("solar_threshold", 0.0))
	_geo_expect(not receipt.is_empty() and not projection.is_empty(), "paired inputs read actual current authority without altering it")
	if not _geo_failures.is_empty():
		_geo_finish()
		return
	await _geo_pair_contract(receipt, projection)
	_geo_finish()


func _save_still(_filename: String) -> void:
	# Reused normal-menu helper's still hook is intentionally disabled: 0 pixels.
	pass


func _geo_pointer_selection(map_view: Control) -> void:
	var regions := map_view.get("districts") as Array
	var selected := false
	for region_variant in regions:
		var region := region_variant as Dictionary
		var anchor := map_view.call("region_global_screen_anchor", str(region.get("region_id", ""))) as Dictionary
		var point: Variant = anchor.get("global_position")
		if anchor.get("visible") != true or not point is Vector2 \
				or not map_view.get_global_rect().has_point(point) or not root.get_visible_rect().has_point(point):
			continue
		var local_point: Vector2 = map_view.get_global_transform_with_canvas().affine_inverse() * (point as Vector2)
		var index := int(map_view.call("get_district_at_control_position", local_point))
		if index < 0 or index >= regions.size():
			continue
		var expected_region := str((regions[index] as Dictionary).get("region_id", ""))
		_push_mouse_motion(point, Vector2.ZERO)
		await process_frame
		_push_mouse_button(point, true)
		await process_frame
		_push_mouse_button(point, false)
		await _frames(3)
		selected = str(_screen.get("_selected_region_id")) == expected_region
		if selected:
			break
	_geo_expect(selected, "actual normal pointer map selection agrees with fresh authoritative hit test")


func _geo_pair_contract(receipt: Dictionary, projection: Dictionary) -> void:
	var old := GEO_REFERENCE.new()
	var current := GEO_ADAPTER.new()
	var first := _geo_pair(old, current, receipt, projection, "cold identical actual geometry")
	if first.is_empty():
		return
	var old_surface := old.build_authoritative_surface(receipt, projection)
	var fresh_surface := current.build_authoritative_surface(receipt, projection)
	_geo_expect(_geo_same(old_surface, fresh_surface), "full authority surface native bytes equal on warmed hit")
	var hits_before := int(current.get("_geometry_cache_hits"))
	var old_usec := 0
	var current_usec := 0
	for index in range(8):
		var changing := projection.duplicate(true)
		changing["sun_direction"] = Vector3(cos(float(index) * 0.17), 0.15, sin(float(index) * 0.17)).normalized()
		changing["authorization_revision"] = int(projection.get("authorization_revision", 1)) + index + 1
		var began := Time.get_ticks_usec()
		var before := old.build_map_view_payload(receipt, changing)
		old_usec += Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		var after := current.build_map_view_payload(receipt, changing)
		current_usec += Time.get_ticks_usec() - began
		_geo_expect(_geo_same(_geo_payload(before), _geo_payload(after)), "solar/auth event %d full typed payload equals reference" % index)
	_geo_expect(int(current.get("_geometry_cache_hits")) >= hits_before + 8, "same static geometry actually hits despite fresh solar/auth changes")
	_geo_timings.append({"kind": "paired_full_adapter_warm_calls", "calls": 8, "reference_total_usec": old_usec, "candidate_total_usec": current_usec, "candidate_hits": int(current.get("_geometry_cache_hits")) - hits_before, "pixel_readbacks": 0, "component_pair": true})
	var surface_old_usec := 0
	var surface_current_usec := 0
	for index in range(6):
		var changing := projection.duplicate(true)
		changing["sun_direction"] = Vector3(cos(float(index) * 0.23), 0.2, sin(float(index) * 0.23)).normalized()
		var began := Time.get_ticks_usec()
		var before := old.build_authoritative_surface(receipt, changing)
		surface_old_usec += Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		var after := current.build_authoritative_surface(receipt, changing)
		surface_current_usec += Time.get_ticks_usec() - began
		_geo_expect(_geo_same(before, after), "warm direct surface %d stays native-exact" % index)
	_geo_timings.append({"kind": "paired_geometry_surface_warm_calls", "calls": 6, "reference_total_usec": surface_old_usec, "candidate_total_usec": surface_current_usec, "pixel_readbacks": 0, "component_pair": true})
	var fallback_solar_projection := projection.duplicate(true)
	fallback_solar_projection.erase("sun_direction")
	fallback_solar_projection.erase("solar_geometry")
	fallback_solar_projection.erase("solar_threshold")
	var changed_receipt_solar := receipt.duplicate(true)
	changed_receipt_solar.erase("sun_direction")
	changed_receipt_solar["initial_sun_direction"] = Vector3(0.3, 0.5, -0.2).normalized()
	changed_receipt_solar["solar_threshold"] = 0.31
	var receipt_solar_hits := int(current.get("_geometry_cache_hits"))
	_geo_pair(old, current, changed_receipt_solar, fallback_solar_projection, "receipt solar fallback remains fresh while static geometry hits")
	_geo_expect(int(current.get("_geometry_cache_hits")) == receipt_solar_hits + 1, "all three excluded top-level solar fields really share only geometry")
	var invalid_sun := projection.duplicate(true)
	invalid_sun["sun_direction"] = Vector3.ZERO
	_geo_pair(old, current, receipt, invalid_sun, "invalid fresh sun stays invalid on warmed geometry")
	var regions := receipt.get("region_ids", []) as Array
	if not _geo_require(regions.size() >= 2, "actual map has two distinct component regions"):
		return
	var varied := projection.duplicate(true)
	varied["public_facility_slots"] = [{"slot_id": "component.geometry.slot", "facility_id": "component.geometry.factory", "region_id": regions[0], "facility_type": "factory", "industry_id": "life", "occupancy": "occupied", "rank": 1, "damage_points": 0, "damage_revision": 0, "slot_generation": 1, "owner_public_id": "component.public.owner"}]
	varied["monster_public_facts"] = [{"region_id": regions[0], "display_name": "component.public.unit", "public_status": "component"}]
	varied["legal_actions"] = [{"card_instance_id": "component.card", "target_region_id": regions[0]}]
	var initial_marks := _geo_pair(old, current, receipt, varied, "component public facility/unit/legal-target initial", "component.card", str(regions[0]))
	varied.public_facility_slots[0].damage_points = 2
	varied.public_facility_slots[0].damage_revision = 1
	varied.monster_public_facts[0].region_id = regions[1]
	varied.legal_actions[0].target_region_id = regions[1]
	var changed_marks := _geo_pair(old, current, receipt, varied, "component HP/unit movement/legal targets remain fresh", "component.card", str(regions[1]))
	if not initial_marks.is_empty() and not changed_marks.is_empty():
		var initial_snapshot: Object = initial_marks.snapshot
		var changed_snapshot: Object = changed_marks.snapshot
		_geo_expect(not _geo_same(initial_snapshot.get("city_markers"), changed_snapshot.get("city_markers")), "facility damage markers genuinely change on geometry hit")
		_geo_expect(not _geo_same(initial_snapshot.get("unit_markers"), changed_snapshot.get("unit_markers")), "unit position genuinely changes on geometry hit")
		_geo_expect(not _geo_same(initial_snapshot.get("districts"), changed_snapshot.get("districts")), "selection and legal flags genuinely change on geometry hit")
	var unknown := receipt.duplicate(true)
	unknown["unused_unknown_object"] = RefCounted.new()
	var misses := int(current.get("_geometry_cache_misses"))
	_geo_pair(old, current, unknown, projection, "unknown Object delegates original behavior rather than memo")
	_geo_expect(int(current.get("_geometry_cache_misses")) == misses + 1, "unknown object takes uncached body")
	# Godot sanitizes invalid String.chr constructors before the gate; test raw
	# scalar rejection boundaries directly instead of manufacturing encode errors.
	for scalar in [-1, 0, 0xd800, 0xdbff, 0xdc00, 0xdfff, 0x110000]:
		_geo_expect(not bool(current.call("_geometry_memo_unicode_scalar_allowed", scalar)), "unsafe native string scalar %d cannot be admitted" % scalar)
	for text in ["", "汉字", "😀", "repeat", "a\n"]:
		_geo_expect(bool(current.call("_geometry_memo_native_value_safe", {text: [text, StringName(text), PackedStringArray([text])]}, 0, [300000, 16 * 1024 * 1024], {})), "String keys/StringName/PackedStringArray use fresh valid scalar gate")
	var typed_empty_objects: Array[Node] = []
	var typed_empty_dictionary: Dictionary[String, Node] = {}
	for typed_variant in [typed_empty_objects, typed_empty_dictionary]:
		var typed_receipt := receipt.duplicate(true)
		typed_receipt["unused_typed_objects"] = typed_variant
		misses = int(current.get("_geometry_cache_misses"))
		_geo_pair(old, current, typed_receipt, projection, "empty Object-typed metadata falls back to original surface body")
		_geo_expect(int(current.get("_geometry_cache_misses")) == misses + 1, "typed Object containers cannot be admitted to native memo")
	var deep := receipt.duplicate(true)
	var branch: Dictionary = {}
	var cursor := branch
	for index in range(55):
		var child: Dictionary = {}
		cursor["child"] = child
		cursor = child
	deep["unused_deep_branch"] = branch
	misses = int(current.get("_geometry_cache_misses"))
	_geo_pair(old, current, deep, projection, "deep shape delegates original behavior")
	_geo_expect(int(current.get("_geometry_cache_misses")) == misses + 1, "deep branch is not memo eligible")
	var other := receipt.duplicate(true)
	other["map_id"] = str(other.get("map_id", "")) + ".component.other"
	other["map_fingerprint"] = "c".repeat(64)
	misses = int(current.get("_geometry_cache_misses"))
	_geo_pair(old, current, other, projection, "different genesis identity full surface changes")
	_geo_expect(int(current.get("_geometry_cache_misses")) == misses + 1, "different genesis misses even with same region count")
	var same_fp_changed_content := receipt.duplicate(true)
	var memberships := (same_fp_changed_content.get("region_microcell_membership", {}) as Dictionary).duplicate(true)
	if not memberships.is_empty():
		var first_membership: Variant = memberships.get(regions[0])
		if first_membership is Array and not first_membership.is_empty():
			first_membership.pop_back()
			same_fp_changed_content["region_microcell_membership"] = memberships
			current.build_map_view_payload(receipt, projection)
			misses = int(current.get("_geometry_cache_misses"))
			_geo_pair(old, current, same_fp_changed_content, projection, "same fingerprint but changed exact membership cannot hit stale geometry")
			_geo_expect(int(current.get("_geometry_cache_misses")) == misses + 1, "full native geometry key defeats unchanged-fingerprint content mutation")
	var latest := current.build_map_view_payload(receipt, projection)
	var mutate := current.build_authoritative_surface(receipt, projection)
	mutate["region_ids"] = []
	_geo_expect(not (current.build_authoritative_surface(receipt, projection).get("region_ids", []) as Array).is_empty(), "returned geometry is detached from memo entry")
	await _geo_hit_test_pair(old.build_map_view_payload(receipt, projection), latest)
	_geo_callback_contract(receipt, projection)




func _geo_callback_contract(receipt: Dictionary, projection: Dictionary) -> void:
	for reentrant in [false, true]:
		var old := GEO_REFERENCE.new()
		var current := GEO_ADAPTER.new()
		var before := CallbackReceipt.new()
		var after := CallbackReceipt.new()
		for wrapper in [before, after]:
			wrapper.base = receipt.duplicate(true)
			wrapper.projection = projection.duplicate(true)
		if reentrant:
			before.reentrant_adapter = old
			after.reentrant_adapter = current
		for index in range(2):
			var expected := old.build_map_view_payload(before, projection)
			var actual := current.build_map_view_payload(after, projection)
			_geo_expect(before.calls == 2 * (index + 1) and after.calls == before.calls, "Object callbacks remain twice per payload, reentrant=%s" % str(reentrant))
			_geo_expect(_geo_same(_geo_payload(expected), _geo_payload(actual)), "Object alternating/reentrant full output retains original semantics")
			_geo_expect(str(actual.authoritative_surface.get("map_id", "")).ends_with(".callback.second"), "second Object receipt remains original surface source")
			_geo_expect(_geo_same(old.last_authoritative_surface(), current.last_authoritative_surface()), "outer callback preserves last surface")
		if reentrant:
			_geo_expect(before.inner_payloads.size() == 4 and after.inner_payloads.size() == 4, "all reentrant calls observed")
			for index in range(before.inner_payloads.size()):
				_geo_expect(_geo_same(_geo_payload(before.inner_payloads[index]), _geo_payload(after.inner_payloads[index])), "reentrant inner payload native exact")
	var old_derived := GEO_DERIVED_REFERENCE.new()
	var current_derived := GEO_DERIVED_CURRENT.new()
	for index in range(2):
		_geo_expect(_geo_same(_geo_payload(old_derived.build_map_view_payload(receipt, projection)), _geo_payload(current_derived.build_map_view_payload(receipt, projection))), "derived original callback output exact")
	_geo_expect(current_derived.normalization_calls == 4 and current_derived.surface_calls == 2 and old_derived.normalization_calls == 4 and old_derived.surface_calls == 2, "derived virtual dispatch counts unchanged")
	_geo_expect(current_derived.context_calls == 0 and int(current_derived.get("_geometry_cache_hits")) == 0, "derived rejects memo before overridden context dispatch")
	var current := GEO_ADAPTER.new()
	current.build_map_view_payload(receipt, projection)
	var hits_before: int = int(current.get("_geometry_cache_hits"))
	var native: Script = current.get_script()
	var original_source: String = native.source_code
	native.source_code = original_source + "\n# isolated.geometry.source-change\n"
	var source_changed := current.build_map_view_payload(receipt, projection)
	native.source_code = original_source
	_geo_expect(int(current.get("_geometry_cache_hits")) == hits_before, "unsupported source change takes original surface path")
	_geo_expect(_geo_same(_geo_payload(source_changed), _geo_payload(GEO_REFERENCE.new().build_map_view_payload(receipt, projection))), "source fallback full output exact")
	current.build_map_view_payload(receipt, projection)
	_geo_expect(int(current.get("_geometry_cache_hits")) == hits_before + 1, "restored source uses original valid bounded memo")

func _geo_pair(old: RefCounted, current: RefCounted, receipt: Dictionary, projection: Dictionary, label: String, card_id: String = "", region_id: String = "") -> Dictionary:
	var before := old.call("build_map_view_payload", receipt, projection, card_id, region_id) as Dictionary
	var after := current.call("build_map_view_payload", receipt, projection, card_id, region_id) as Dictionary
	_geo_expect(_geo_same(_geo_payload(before), _geo_payload(after)), label)
	return after


func _geo_payload(payload: Dictionary) -> Dictionary:
	if payload.is_empty():
		return {}
	var snapshot: Object = payload.get("snapshot")
	if snapshot == null:
		return {}
	var fields: Dictionary = {}
	for key in SNAPSHOT_FIELDS:
		fields[key] = snapshot.get(key)
	return {"snapshot": fields, "authoritative_surface": payload.get("authoritative_surface", {})}


func _geo_hit_test_pair(before: Dictionary, after: Dictionary) -> void:
	if before.is_empty() or after.is_empty():
		_geo_expect(false, "component map pair payload available")
		return
	var left := GEO_MAP_SCENE.instantiate() as Control
	var right := GEO_MAP_SCENE.instantiate() as Control
	for view in [left, right]:
		view.position = Vector2(-4000, -4000)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.hide()
		root.add_child(view)
	await _frames(2)
	for viewport in [Vector2(1600, 960), Vector2(1280, 800)]:
		left.size = viewport
		right.size = viewport
		_geo_expect(bool(left.call("apply_v074_map_view_payload", before)) and bool(right.call("apply_v074_map_view_payload", after)), "both isolated production map scenes accept full paired payload")
		await _frames(2)
		var parity := true
		for x in [0.2, 0.35, 0.5, 0.65, 0.8]:
			for y in [0.2, 0.35, 0.5, 0.65, 0.8]:
				var point := Vector2(viewport.x * x, viewport.y * y)
				parity = parity and int(left.call("get_district_at_control_position", point)) == int(right.call("get_district_at_control_position", point))
		_geo_expect(parity, "unchanged viewport/input hit transforms match reference at %dx%d" % [viewport.x, viewport.y])
	left.queue_free()
	right.queue_free()
	await _frames(2)


func _geo_same(left: Variant, right: Variant) -> bool:
	return var_to_bytes(left) == var_to_bytes(right)


func _geo_require(condition: bool, message: String) -> bool:
	_geo_expect(condition, message)
	return condition


func _geo_expect(condition: bool, message: String) -> void:
	_geo_checks += 1
	if not condition:
		_geo_failures.append(message)
		push_error(message)


func _geo_finish() -> void:
	print("V076_PLANET_GEOMETRY_MEMO_MAIN_PAIRED|status=%s|checks=%d|failures=%s|timings=%s|main_started_by_normal_pointer=%s|paired_variants_component=true|natural_gameplay=false|pixel_readbacks=0|visual_acceptance=false|human_green=false" % ["PASS" if _geo_failures.is_empty() and _failures.is_empty() else "FAIL", _geo_checks, JSON.stringify(_geo_failures + _failures), JSON.stringify(_geo_timings), str(_screen != null and bool((_screen.get("_snapshot") as Dictionary).get("match_started", false)))])
	if is_instance_valid(_application):
		_application.queue_free()
	quit(0 if _geo_failures.is_empty() and _failures.is_empty() else 1)
