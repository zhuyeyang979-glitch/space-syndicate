extends SceneTree

# A fresh development presentation-scope regression, not a formal replay,
# natural gameplay proof, visual acceptance, or frame-rate benchmark.
const ArrangementScene := preload("res://scenes/ui/v075/V075PublicActionArrangement.tscn")
const InteractiveFace := preload("res://scripts/ui/v075/v075_interactive_card_face.gd")
const EXPECTED_PROGRAMS := {
	"res://scripts/ui/v075/v075_public_action_arrangement.gd": "4ef730282503c36f5447ddbdd112bacd98b22550d505b6241c018ee30bbc35af",
	"res://scenes/ui/v075/V075PublicActionArrangement.tscn": "cf3cda326ee2533ba248e9c51f03b83877035fe26b8cc318856dcd25ac2a3fba",
	"res://scripts/ui/v075/v075_interactive_card_face.gd": "b6db353073501d18ba2a7867fc4c3c9b8830c0ecd376b86f7396b4db63d65b1e",
	"res://scenes/ui/v075/V075InteractiveCardFace.tscn": "7702d4f20d207aa3d1880f3b2e123b51ed3db5dbbaa2cb504b0a18df56f7dc35",
	"res://scripts/ui/card_resolution_track.gd": "a836a1224d7ea8dd41a174a052a1a672a02959b3f5abe5501b71faf1cb0a264b",
	"res://scenes/ui/CardResolutionTrack.tscn": "bb37cdc5a3793d787628345b9a30c30e8f9229f5f394f94feffeb4ac0a1e10bd",
}
const CANARY := "GHOST_POOL_PRIVATE_CANARY_NOT_PUBLIC"
const WAIT_MSEC := 8000
const GEOMETRY_EPSILON_PX := 0.03

var _checks := 0
var _failures: Array[String] = []
var _cases: Array[Dictionary] = []
var _expected_by_id: Dictionary = {}
var _events: Dictionary = {}
var _weak_ghosts: Dictionary = {}
var _source_before: Dictionary = {}
var _source_after: Dictionary = {}
var _start_wall_msec := 0
var _maximum_observed_pool_size := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_start_wall_msec = Time.get_ticks_msec()
	root.size = Vector2i(1280, 800)
	_source_before = _read_program_hashes()
	_expect(_source_before == EXPECTED_PROGRAMS, "selected actual scene and native source bindings")
	if _source_before != EXPECTED_PROGRAMS:
		_finish()
		return
	var scene: Control = ArrangementScene.instantiate() as Control
	root.add_child(scene)
	await process_frame
	await process_frame
	_expect(scene.get_script() == load("res://scripts/ui/v075/v075_public_action_arrangement.gd"), "production Arrangement script instance")
	_expect(scene.has_method("_v076_take_anonymous_transition_ghost"), "selected candidate available")
	if not scene.has_method("_v076_take_anonymous_transition_ghost"):
		scene.queue_free()
		await process_frame
		_finish()
		return
	_watch_scene(scene)
	scene.call("set_source_anchor_rects", {"ai_seat_01": Rect2(18.0, 18.0, 140.0, 190.0)})

	# Both batches consume the complete inherited sanitize path, then naturally
	# finish real Tweens/signals. No direct finish calls or Tween seeks.
	var cold := _anonymous_rows("cold", 4)
	_apply_rows(scene, cold, 1, true)
	_assert_sanitized_public_projection(scene, cold, "cold")
	await _await_finished(_row_ids(cold), "cold", true)
	_assert_pairs(_row_ids(cold), "cold", false)
	var cold_pool_ids := _assert_pool_private_boundary(scene, "after_cold")
	_expect(cold_pool_ids.size() == 4, "cold completed real anonymous ghosts retained")
	var cold_stats := _pool_stats(scene)
	_expect(int(cold_stats.get("anonymous_ghost_pool_hit_count", -1)) == 0, "cold native instantiation has no cache hits")
	_cases.append({"case": "cold_batch", "stats": cold_stats, "ids": _row_ids(cold)})

	var warm := _anonymous_rows("warm", 4)
	_apply_rows(scene, warm, 2, true)
	_assert_sanitized_public_projection(scene, warm, "warm")
	await _await_finished(_row_ids(warm), "warm", true)
	_assert_pairs(_row_ids(warm), "warm", false)
	_expect(int(scene.get("_transition_failure_count")) == 0, "both cold and warm real batches have no source or target transition failure")
	for transition_id: String in _row_ids(warm):
		_expect(cold_pool_ids.has(int((_events.get(transition_id, {}) as Dictionary).get("ghost_instance_id", -1))), transition_id + " uses an actual previously completed anonymous node")
	var warm_pool_ids := _assert_pool_private_boundary(scene, "after_warm")
	var warm_stats := _pool_stats(scene)
	_expect(int(warm_stats.get("anonymous_ghost_pool_hit_count", -1)) >= 4, "second real batch has warm reuse hits")
	_expect(int(warm_stats.get("anonymous_ghost_pool_new_count", -1)) == int(cold_stats.get("anonymous_ghost_pool_new_count", -2)), "warm complete transitions allocate no new ghosts")
	_cases.append({"case": "warm_batch", "stats": warm_stats, "ids": _row_ids(warm)})

	# Repeated public projection still sanitizes but cannot replay animations.
	var events_before := _event_counts(_row_ids(warm))
	_apply_rows(scene, warm, 2, true)
	for _frame in range(3):
		await process_frame
	_expect(_event_counts(_row_ids(warm)) == events_before, "same public projection has no duplicate start or finish")
	_assert_sanitized_public_projection(scene, warm, "warm_duplicate")
	_assert_pool_private_boundary(scene, "after_duplicate")

	# Known own face may borrow an anonymous node, but fresh authorized content
	# replaces old public metadata, and its original queue_free path remains.
	var own := _own_row("known")
	var own_identity := str(own.presentation_correlation_id)
	_expected_by_id[own_identity] = own.duplicate(true)
	scene.call("register_card_source_transition", str(own.card_instance_id), {}, Rect2(26.0, 28.0, 140.0, 190.0), own_identity)
	_apply_rows(scene, [own], 3, false)
	await _await_finished([own_identity], "own_known_face", true)
	_assert_pairs([own_identity], "own_known_face", false)
	_expect(warm_pool_ids.has(int((_events.get(own_identity, {}) as Dictionary).get("ghost_instance_id", -1))), "known own face borrows an actually warm anonymous node")
	var own_ref: WeakRef = _weak_ghosts.get(own_identity) as WeakRef
	_expect(own_ref != null and own_ref.get_ref() == null, "known own finished ghost follows original free path")
	var own_face := _rail_face(scene, own_identity)
	_expect(is_instance_valid(own_face) and (own_face.call("payload") as Dictionary) == own, "current known rail preserves exact authorized own identity")
	if is_instance_valid(own_face):
		var data := own_face.call("presentation_data") as Dictionary
		_expect(not str(data.get("full_effect", "")).is_empty() and str(data.get("kind", "")) != "public_projection", "known face has current authorized definition rather than old anonymous data")
	_assert_pool_private_boundary(scene, "after_known_face")
	_cases.append({"case": "known_face_fresh_and_free", "stats": _pool_stats(scene), "ghost_freed": own_ref != null and own_ref.get_ref() == null})

	# Deliberately larger presentation-only fixture: 45 rows does not represent
	# legal game actions or change their limit. All 45 still naturally animate;
	# only retained cache memory must stay at 40.
	var stress := _anonymous_rows("cap_stress", 45)
	_apply_rows(scene, stress, 4, true)
	await _await_finished(_row_ids(stress), "cap_stress", false)
	_assert_pairs(_row_ids(stress), "cap_stress", false)
	_expect(int(scene.get("_transition_failure_count")) == 0, "capacity stress completes with no source or target transition failure")
	var capped_ids := _assert_pool_private_boundary(scene, "after_cap_stress")
	_expect(capped_ids.size() == 40, "45 completed presentation transitions retain at most and actually exactly 40 anonymous ghosts")
	var living_stress_count := 0
	for transition_id: String in _row_ids(stress):
		var reference: WeakRef = _weak_ghosts.get(transition_id) as WeakRef
		if reference != null and is_instance_valid(reference.get_ref()):
			living_stress_count += 1
	_expect(living_stress_count == 40, "overflow completed ghosts really free instead of leaking hidden nodes")
	_cases.append({"case": "bounded_cache_stress", "fixture_rows": 45, "not_legal_gameplay_actions": true, "living_ghosts": living_stress_count, "stats": _pool_stats(scene)})

	# Native reset retires the entire pool and its public metadata. Reuse is
	# within a session only, not a card/visibility credential for a future match.
	var pooled_refs: Array[WeakRef] = []
	for node_variant: Variant in scene.get("_v076_anonymous_ghost_pool") as Array:
		pooled_refs.append(weakref(node_variant))
	scene.call("reset_for_new_game", "scope_reset")
	await _settle_frames()
	_expect(_pool_stats(scene).get("anonymous_ghost_pool_size") == 0, "native reset clears cache")
	for reference: WeakRef in pooled_refs:
		_expect(reference.get_ref() == null, "native reset actually frees retired anonymous ghost")
	_cases.append({"case": "native_reset", "retired_pool_count": pooled_refs.size(), "stats": _pool_stats(scene)})

	# Real warm nodes lent to prestart work must not survive a generation reset.
	scene.call("set_source_anchor_rects", {"ai_seat_01": Rect2(18.0, 18.0, 140.0, 190.0)})
	var refill := _anonymous_rows("refill", 3)
	_apply_rows(scene, refill, 5, false)
	await _await_finished(_row_ids(refill), "refill", true)
	var prestart := _anonymous_rows("prestart_reset", 3)
	_apply_rows(scene, prestart, 6, false)
	scene.call("reset_for_new_game", "prestart_reset")
	for _frame in range(5):
		await process_frame
	for transition_id: String in _row_ids(prestart):
		_expect(not _events.has(transition_id), "prestart reset has neither stale start nor fabricated finish " + transition_id)
	_assert_no_active_or_pending(scene, "prestart reset")
	_expect((scene.get("_transition_layer") as Node).get_child_count() == 0, "prestart reset frees all rented but not-started ghosts")
	_cases.append({"case": "prestart_reset", "stats": _pool_stats(scene)})

	# Reset synchronously from the first natural finish. Remaining started
	# leases receive the original cancellation finish exactly once. The first
	# just-finished node must not be cached into the reset session.
	scene.call("set_source_anchor_rects", {"ai_seat_01": Rect2(18.0, 18.0, 140.0, 190.0)})
	var reentrant := _anonymous_rows("reentrant_finish", 4)
	var reentrant_ids := _row_ids(reentrant)
	var armed := {"value": true, "reset_count": 0}
	var reset_observer: Callable = func(transition_id: String, _evidence: Dictionary) -> void:
		if bool(armed.value) and reentrant_ids.has(transition_id):
			armed.value = false
			armed.reset_count = int(armed.reset_count) + 1
			scene.call("reset_for_new_game", "reentrant_finish")
	scene.connect("card_transition_finished", reset_observer)
	_apply_rows(scene, reentrant, 7, false)
	await _await_finished(reentrant_ids, "reentrant_finish", false)
	scene.disconnect("card_transition_finished", reset_observer)
	_assert_pairs(reentrant_ids, "reentrant_finish", true)
	var reentrant_cancelled := 0
	for transition_id: String in reentrant_ids:
		if str(((_events.get(transition_id, {}) as Dictionary).get("finish", {}) as Dictionary).get("terminal_status", "")).begins_with("CANCELLED_"):
			reentrant_cancelled += 1
	_expect(reentrant_cancelled > 0, "reentrant finish reset really cancels other live started Tweens")
	_expect(armed.reset_count == 1, "finish observer performs one real synchronous native reset")
	_assert_no_active_or_pending(scene, "reentrant finish reset")
	_expect(_pool_stats(scene).get("anonymous_ghost_pool_size") == 0, "reentrant reset cannot retain previous-generation finish ghost")
	for transition_id: String in reentrant_ids:
		var reference: WeakRef = _weak_ghosts.get(transition_id) as WeakRef
		_expect(reference != null and reference.get_ref() == null, "reentrant finish really retires ghost " + transition_id)
	_cases.append({"case": "reentrant_finish_reset", "reset_count": armed.reset_count, "events": _event_counts(reentrant_ids), "stats": _pool_stats(scene)})

	# Actual scene exit while both Tweens are running emits cancellation finish
	# through the existing lifecycle, never a synthetic driver finish.
	scene.call("set_source_anchor_rects", {"ai_seat_01": Rect2(18.0, 18.0, 140.0, 190.0)})
	var exit_rows := _anonymous_rows("scene_exit", 2)
	var exit_ids := _row_ids(exit_rows)
	_apply_rows(scene, exit_rows, 8, false)
	await _await_started(exit_ids, "scene_exit")
	_expect((scene.get("_active_transition_records") as Dictionary).size() == exit_ids.size(), "scene exit occurs while both real animation leases are active")
	scene.queue_free()
	for _frame in range(6):
		await process_frame
	_assert_pairs(exit_ids, "scene_exit", true)
	for transition_id: String in exit_ids:
		_expect(str(((_events.get(transition_id, {}) as Dictionary).get("finish", {}) as Dictionary).get("terminal_status", "")).begins_with("CANCELLED_"), "scene exit emits actual cancellation finish " + transition_id)
	_expect(not is_instance_valid(scene), "actual production Arrangement scene exits")
	for transition_id: String in exit_ids:
		var reference: WeakRef = _weak_ghosts.get(transition_id) as WeakRef
		_expect(reference != null and reference.get_ref() == null, "scene exit leaves no live animation ghost " + transition_id)
	_cases.append({"case": "actual_scene_exit", "events": _event_counts(exit_ids)})
	_source_after = _read_program_hashes()
	_expect(_source_after == _source_before, "selected programs unchanged during actual scene regression")
	_finish()


func _watch_scene(scene: Control) -> void:
	scene.connect("card_transition_started", func(transition_id: String, evidence: Dictionary) -> void:
		var expected: Dictionary = _expected_by_id.get(transition_id, {}) as Dictionary
		var record: Dictionary = (scene.get("_active_transition_records") as Dictionary).get(transition_id, {}) as Dictionary
		var ghost: Control = record.get("ghost") as Control
		var prior: Dictionary = _events.get(transition_id, {}) as Dictionary
		_expect(prior.is_empty(), "one actual start signal " + transition_id)
		_expect(evidence.get("entry") == expected, "start receives independently expected sanitized public DTO " + transition_id)
		_expect(is_instance_valid(ghost) and ghost.get_script() == InteractiveFace, "actual native ghost at start " + transition_id)
		_expect((evidence.get("source_rect", Rect2()) as Rect2).has_area() and (evidence.get("target_rect", Rect2()) as Rect2).has_area(), "actual source and target anchors have area " + transition_id)
		_expect(evidence.get("presentation_only") == true and evidence.get("gameplay_mutation_count") == 0 and evidence.get("rng_draw_delta") == 0 and evidence.get("authority_sequence_delta") == 0, "original start contains no rule mutation " + transition_id)
		if not is_instance_valid(ghost):
			return
		_expect((ghost.call("payload") as Dictionary) == expected, "fresh ghost payload replaces previous DTO " + transition_id)
		var own: bool = str(expected.get("card_face_mode", "back")) == "face"
		_expect(evidence.get("from_ai_seat") == (not own), "original AI anchor or own source transition branch " + transition_id)
		_expect(not _has_private_leak(ghost.call("presentation_data"), not own), "fresh ghost presentation data has no hidden canary " + transition_id)
		_weak_ghosts[transition_id] = weakref(ghost)
		_events[transition_id] = {"start_count": 1, "finish_count": 0, "start": evidence.duplicate(true), "ghost_instance_id": ghost.get_instance_id(), "initial_position": ghost.position, "mid": {}, "finish": {}, "start_frame": Engine.get_process_frames()}
	)
	scene.connect("card_transition_finished", func(transition_id: String, evidence: Dictionary) -> void:
		_expect(_events.has(transition_id), "finish has actual preceding start " + transition_id)
		if not _events.has(transition_id):
			return
		var record: Dictionary = _events[transition_id] as Dictionary
		record["finish_count"] = int(record.get("finish_count", 0)) + 1
		record["finish"] = evidence.duplicate(true)
		record["finish_frame"] = Engine.get_process_frames()
		var reference: WeakRef = _weak_ghosts.get(transition_id) as WeakRef
		var ghost: Control = reference.get_ref() as Control if reference != null else null
		record["actual_ghost_finish_rect"] = ghost.get_global_rect() if is_instance_valid(ghost) else Rect2()
		_expect(int(record.finish_count) == 1, "one actual finish signal " + transition_id)
		_expect((evidence.get("end_rect", Rect2()) as Rect2).has_area(), "actual finish endpoint has area " + transition_id)
		_expect(evidence.get("presentation_only") == true and evidence.get("gameplay_mutation_count") == 0 and evidence.get("rng_draw_delta") == 0 and evidence.get("authority_sequence_delta") == 0, "original finish contains no rule mutation " + transition_id)
	)


func _anonymous_rows(prefix: String, count: int) -> Array:
	var rows: Array = []
	for index in range(count):
		var identity := "ghost.scope.%s.%02d" % [prefix, index]
		var row := {"id": identity, "presentation_correlation_id": identity, "source_receipt": "queue." + identity, "source_anchor": "ai_seat_01", "card_face_mode": "back", "projection_role": "public_pending_card", "public_batch_entry": true, "public_card_face_projection": true, "authority_zone": "pending_public_submission", "lane": "pending", "kind": "pending", "label": "Anonymous action", "owner_hint": "Anonymous", "seat_label": "AI 1", "state": "QUEUED", "detail": "Public action awaits settlement", "summary": "Public action", "public_note": prefix + ".current"}
		rows.append(row)
		_expected_by_id[identity] = row.duplicate(true)
	return rows


func _own_row(prefix: String) -> Dictionary:
	var identity := "ghost.scope.own." + prefix
	return {"id": identity, "presentation_correlation_id": identity, "source_receipt": "queue." + identity, "card_instance_id": "card.ghost.scope.local." + prefix, "card_definition_id": "facility.factory.life.rank_1", "viewer_owned": true, "card_face_mode": "face", "projection_role": "public_pending_card", "public_batch_entry": true, "public_card_face_projection": true, "authority_zone": "pending_public_submission", "lane": "pending", "kind": "pending", "label": "Factory", "owner_hint": "You", "seat_label": "You", "state": "QUEUED", "detail": "Current authorized own factory", "summary": "Current own public action", "target_type": "region"}


func _apply_rows(scene: Control, clean_rows: Array, batch: int, add_private_canaries: bool) -> void:
	var submitted: Array = clean_rows.duplicate(true)
	if add_private_canaries:
		for row: Dictionary in submitted:
			row["private_owner"] = CANARY
			row["private_hand"] = [{"card_instance_id": CANARY, "card_definition_id": CANARY}]
			row["hidden_notes"] = {"hidden_owner_id": CANARY, "private_target": CANARY}
	scene.call("apply_public_arrangement", submitted, "Submission", "Current public projection", "Only public actions are shown", {"phase": "submission", "batch_id": "ghost.scope.batch.%d" % batch, "revision": batch})


func _assert_sanitized_public_projection(scene: Control, expected_rows: Array, label: String) -> void:
	var state: Dictionary = scene.get("_track_state") as Dictionary
	_expect(state.get("entries", []) == expected_rows, label + " complete production sanitizer removes only private canaries")
	_expect((scene.get("_last_entries") as Array) == expected_rows, label + " actual retained public entries equal independent clean DTO")
	_expect(not _has_private_leak(state, false), label + " retained full sanitized state has no private canary")
	for row: Dictionary in expected_rows:
		var face := _rail_face(scene, str(row.presentation_correlation_id))
		_expect(is_instance_valid(face), label + " real target rail face exists")
		if is_instance_valid(face):
			_expect(face.call("payload") == row, label + " target face has exact current public payload")
			_expect(not _has_private_leak(face.call("presentation_data"), str(row.get("card_face_mode", "back")) != "face"), label + " target face data has no private remnants")


func _row_ids(rows: Array) -> Array[String]:
	var result: Array[String] = []
	for row: Dictionary in rows:
		result.append(str(row.presentation_correlation_id))
	return result


func _await_started(ids: Array[String], label: String) -> void:
	var deadline := Time.get_ticks_msec() + WAIT_MSEC
	while Time.get_ticks_msec() < deadline:
		var all_started := true
		for identity: String in ids:
			all_started = all_started and _events.has(identity)
		if all_started:
			return
		await process_frame
	_expect(false, label + " actual starts before bounded timeout")


func _await_finished(ids: Array[String], label: String, require_mid: bool) -> void:
	var deadline := Time.get_ticks_msec() + WAIT_MSEC
	var all_finished := false
	while Time.get_ticks_msec() < deadline:
		_capture_actual_midframes(ids)
		all_finished = true
		for identity: String in ids:
			all_finished = all_finished and int((_events.get(identity, {}) as Dictionary).get("finish_count", 0)) == 1
		if all_finished:
			break
		await process_frame
	_expect(all_finished, label + " natural animation completion before bounded timeout")
	if require_mid:
		var moved_count := 0
		for identity: String in ids:
			if not ((_events.get(identity, {}) as Dictionary).get("mid", {}) as Dictionary).is_empty():
				moved_count += 1
		_expect(moved_count > 0, label + " actual intermediate Tween displacement and fade observed")
	await _settle_frames()


func _capture_actual_midframes(ids: Array[String]) -> void:
	for identity: String in ids:
		if not _events.has(identity):
			continue
		var record: Dictionary = _events[identity] as Dictionary
		if int(record.get("finish_count", 0)) != 0 or not (record.get("mid", {}) as Dictionary).is_empty():
			continue
		var reference: WeakRef = _weak_ghosts.get(identity) as WeakRef
		var ghost: Control = reference.get_ref() as Control if reference != null else null
		if not is_instance_valid(ghost):
			continue
		var displacement := ghost.position.distance_to(record.get("initial_position", ghost.position) as Vector2)
		if displacement > 0.05 and ghost.modulate.a > 0.03 and ghost.modulate.a < 0.97:
			record["mid"] = {"frame": Engine.get_process_frames(), "rect": ghost.get_global_rect(), "alpha": ghost.modulate.a, "displacement_px": displacement, "visible": ghost.is_visible_in_tree(), "payload": ghost.call("payload"), "data": ghost.call("presentation_data")}


func _assert_pairs(ids: Array[String], label: String, allow_cancelled: bool) -> void:
	for identity: String in ids:
		var record: Dictionary = _events.get(identity, {}) as Dictionary
		_expect(record.get("start_count") == 1 and record.get("finish_count") == 1, label + " exactly paired actual signals " + identity)
		var start: Dictionary = record.get("start", {}) as Dictionary
		var finish: Dictionary = record.get("finish", {}) as Dictionary
		var terminal := str(finish.get("terminal_status", ""))
		if not terminal.is_empty():
			_expect(allow_cancelled and terminal.begins_with("CANCELLED_"), label + " original cancellation status " + identity)
		else:
			_expect(_rect_close(finish.get("end_rect", Rect2()) as Rect2, start.get("target_rect", Rect2()) as Rect2), label + " original finished endpoint matches actual start target " + identity)
			_expect(_rect_close(record.get("actual_ghost_finish_rect", Rect2()) as Rect2, start.get("target_rect", Rect2()) as Rect2), label + " live Tween ghost actually reaches target " + identity)
		_expect(int(record.get("finish_frame", 0)) > int(record.get("start_frame", 0)), label + " animation spans actual process frames " + identity)
		var mid: Dictionary = record.get("mid", {}) as Dictionary
		if not mid.is_empty():
			_expect(mid.get("payload") == _expected_by_id.get(identity), label + " moving ghost keeps current exact public DTO " + identity)


func _assert_pool_private_boundary(scene: Control, label: String) -> Array[int]:
	var result: Array[int] = []
	var pool: Array = scene.get("_v076_anonymous_ghost_pool") as Array
	_maximum_observed_pool_size = maxi(_maximum_observed_pool_size, pool.size())
	_expect(pool.size() <= 40, label + " bounded retained cache")
	for ghost_variant: Variant in pool:
		var ghost: Control = ghost_variant as Control
		_expect(is_instance_valid(ghost), label + " actual retained ghost alive")
		if not is_instance_valid(ghost):
			continue
		_expect(ghost.get_parent() == scene.get("_transition_layer") and ghost.get_script() == InteractiveFace, label + " cache owns native node in existing scene surface")
		_expect(not ghost.visible and not ghost.is_visible_in_tree(), label + " completed cache ghost is actually hidden")
		_expect(ghost.mouse_filter == Control.MOUSE_FILTER_IGNORE and not ghost.has_focus(), label + " cached ghost has no input or focus")
		_expect(not _has_private_leak(ghost.call("payload"), true), label + " retained payload has no instance definition or private remnants")
		_expect(not _has_private_leak(ghost.call("presentation_data"), true), label + " retained anonymous data and tooltip have no private remnants")
		_expect(not ghost.tooltip_text.contains(CANARY), label + " cached native tooltip has no canary")
		result.append(ghost.get_instance_id())
	_expect(result.size() == pool.size(), label + " no dangling cached node refs")
	_expect(result.size() == _unique_count(result), label + " no duplicate retained native node")
	_expect(int(_pool_stats(scene).get("anonymous_ghost_pool_size", -1)) == pool.size(), label + " primitive cache readout matches actual nodes")
	return result


func _has_private_leak(value: Variant, anonymous: bool) -> bool:
	if value is String:
		return (value as String).contains(CANARY)
	if value is Dictionary:
		for key: Variant in value as Dictionary:
			var token := str(key).to_lower()
			if token.begins_with("private_") or token.begins_with("hidden_") or token in ["owner_secret", "secret_owner", "opponent_hand", "opponent_cash"]:
				return true
			if anonymous and token in ["card_instance_id", "card_definition_id", "instance_id", "definition_id"]:
				return true
			if _has_private_leak((value as Dictionary)[key], anonymous):
				return true
	if value is Array:
		for item: Variant in value as Array:
			if _has_private_leak(item, anonymous):
				return true
	return false


func _rail_face(scene: Control, identity: String) -> Control:
	var rail: Node = scene.get("_popout_card_rail") as Node
	for wrapper: Node in rail.get_children():
		if str(wrapper.get_meta("presentation_id", "")) == identity and wrapper.get_child_count() > 0:
			return wrapper.get_child(wrapper.get_child_count() - 1) as Control
	return null


func _pool_stats(scene: Control) -> Dictionary:
	var all: Dictionary = scene.call("repeat_projection_performance_snapshot") as Dictionary
	return {"anonymous_ghost_pool_size": all.get("anonymous_ghost_pool_size", -1), "anonymous_ghost_pool_hit_count": all.get("anonymous_ghost_pool_hit_count", -1), "anonymous_ghost_pool_new_count": all.get("anonymous_ghost_pool_new_count", -1)}


func _assert_no_active_or_pending(scene: Control, label: String) -> void:
	for field: String in ["_active_transition_records", "_pending_source_transitions", "_inflight_source_transition_card_ids", "_pending_anchor_transitions", "_inflight_anchor_transition_ids"]:
		_expect((scene.get(field) as Dictionary).is_empty(), label + " no stale live or pending transition " + field)
	_expect((scene.call("arrangement_debug_snapshot") as Dictionary).get("card_transition_failure_count", -1) == 0, label + " source and target lease has no transition failure")


func _event_counts(ids: Array[String]) -> Dictionary:
	var result: Dictionary = {}
	for identity: String in ids:
		var record: Dictionary = _events.get(identity, {}) as Dictionary
		result[identity] = {"starts": record.get("start_count", 0), "finishes": record.get("finish_count", 0)}
	return result


func _unique_count(values: Array[int]) -> int:
	var unique: Dictionary = {}
	for value: int in values:
		unique[value] = true
	return unique.size()


func _rect_close(left: Rect2, right: Rect2) -> bool:
	return left.position.distance_to(right.position) <= GEOMETRY_EPSILON_PX and left.size.distance_to(right.size) <= GEOMETRY_EPSILON_PX


func _settle_frames() -> void:
	await process_frame
	await process_frame


func _read_program_hashes() -> Dictionary:
	var hashes: Dictionary = {}
	for path: String in EXPECTED_PROGRAMS:
		hashes[path] = FileAccess.get_sha256(path)
	return hashes


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)


func _finish() -> void:
	var event_summary: Dictionary = {}
	for identity: String in _events:
		var record: Dictionary = _events[identity] as Dictionary
		var start: Dictionary = record.get("start", {}) as Dictionary
		var finish: Dictionary = record.get("finish", {}) as Dictionary
		var mid: Dictionary = record.get("mid", {}) as Dictionary
		event_summary[identity] = {"starts": record.get("start_count", 0), "finishes": record.get("finish_count", 0), "ghost_instance_id": record.get("ghost_instance_id", -1), "start_frame": record.get("start_frame", -1), "finish_frame": record.get("finish_frame", -1), "source_rect": str(start.get("source_rect", Rect2())), "target_rect": str(start.get("target_rect", Rect2())), "end_rect": str(finish.get("end_rect", Rect2())), "terminal_status": finish.get("terminal_status", "FINISHED"), "actual_mid_observed": not mid.is_empty(), "mid_alpha": mid.get("alpha", -1.0), "mid_displacement_px": mid.get("displacement_px", -1.0)}
	var result := {"schema": "V076AnonymousGhostPoolNativeSceneScopeV1", "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "evidence_class": "development_component_fixture_with_actual_native_scene_tweens_signals", "natural_gameplay": false, "human_green": false, "visual_acceptance": false, "fps_acceptance": false, "authoritative_gameplay_injected": false, "actual_production_scene": "res://scenes/ui/v075/V075PublicActionArrangement.tscn", "pixel_capture_count": 0, "elapsed_wall_msec": Time.get_ticks_msec() - _start_wall_msec, "maximum_observed_pool_size": _maximum_observed_pool_size, "source_before": _source_before, "source_after": _source_after, "cases": _cases, "actual_transition_events": event_summary}
	var capture_root := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-root="):
			capture_root = argument.trim_prefix("--capture-root=").replace("\\", "/")
	if not capture_root.is_empty():
		if capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") and not capture_root.contains(".."):
			var file: FileAccess = FileAccess.open(capture_root.path_join("anonymous-ghost-pool-scene-result.json"), FileAccess.WRITE)
			if file != null:
				file.store_string(JSON.stringify(result, "\t"))
				file.close()
			else:
				_expect(false, "guarded E evidence report writable")
		else:
			_expect(false, "explicit report path remains in guarded E evidence root")
	print("V076_ANONYMOUS_GHOST_POOL_SCENE_SCOPE|status=%s|checks=%d|failures=%s|cases=%d|actual_signalled_transitions=%d|visual_acceptance=false|fps_acceptance=false" % ["PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures), _cases.size(), _events.size()])
	if capture_root.is_empty():
		print("V076_ANONYMOUS_GHOST_POOL_SCENE_SCOPE_RESULT|" + JSON.stringify(result))
	quit(0 if _failures.is_empty() else 1)
