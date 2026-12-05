extends "res://tests/v076_natural_combat_animation_capture.gd"

const TRAMPLE_TIMEOUT_MS := 480000
const TRAMPLE_LATE_PROGRESS := 0.36
const TRAMPLE_EARLY_LIMIT := 0.27

var _trample_moves: Dictionary = {}
var _trample_hits: Dictionary = {}
var _draw_observations: Dictionary = {}

func _observe_gate(name: String) -> void:
	_draw_observations[name] = int(_draw_observations.get(name, 0)) + 1


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + TRAMPLE_TIMEOUT_MS
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/"):
		_fail("V076_COMBAT_CAPTURE_ROOT must be an absolute E: evidence directory")
		await _finish_trample({})
		return
	if DisplayServer.get_name() == "headless" or OS.get_environment("V076_COMBAT_NO_FRAME_READBACK") == "1":
		_fail("trample acceptance requires native GPU viewport readback")
		await _finish_trample({})
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) != OK:
		_fail("cannot create trample evidence directory")
		await _finish_trample({})
		return
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("production Main did not load")
		await _finish_trample({})
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	if _screen == null or _flow == null:
		_fail("production Screen or RuntimeComposition missing")
		await _finish_trample({})
		return
	_runtime = _flow.get_node_or_null("V075RuntimeOwner")
	_consumer = _flow.call("combat_presentation_consumer") as Node
	if _runtime == null or _consumer == null or not _consumer.has_signal("presentation_cue_ready"):
		_fail("production owner or public combat cue consumer missing")
		await _finish_trample({})
		return
	_flow.connect("receipt_ready", _on_application_receipt)
	_consumer.connect("presentation_cue_ready", _collect_trample_cue)
	if not await _start_from_normal_menu() or not await _wait_match_started(20000):
		_fail("normal UI did not start the expected eight-seat match")
		await _finish_trample({})
		return
	_next_drive_msec = Time.get_ticks_msec()
	var early: Dictionary = {}
	var early_image: Image
	var early_msec := 0
	var result: Dictionary = {}
	while Time.get_ticks_msec() < _deadline_msec and _failures.is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
		var sample: Dictionary = _find_trample_draw(early)
		if not sample.is_empty():
			var progress := float(sample["progress"])
			if early.is_empty() and progress <= TRAMPLE_EARLY_LIMIT:
				var first_pixels := root.get_texture().get_image()
				if first_pixels != null and not first_pixels.is_empty():
					early = sample
					early_image = first_pixels
					early_msec = Time.get_ticks_msec()
			elif not early.is_empty() and progress >= TRAMPLE_LATE_PROGRESS:
				# Two distinct drawn frames, same native view and exact public claim.
				if int(sample["drawn_frame"]) > int(early["drawn_frame"]):
					var later := root.get_texture().get_image()
					if later != null and not later.is_empty():
						if early_image.save_png(_capture_root.path_join("trample-early.png")) != OK or later.save_png(_capture_root.path_join("trample-late.png")) != OK:
							_fail("cannot save both actual trample frames")
						else:
							result = {"early": early, "late": sample}
						break
		elif not early.is_empty() and Time.get_ticks_msec() - early_msec > 6500:
			# Resync may temporarily hide or recreate the node. Pair only the same
			# verified world event and decreasing remaining life, not scene identity.
			early = {}
			early_image = null
		if early.is_empty() and str(_runtime.get("_phase")) == "settled":
			break
		# Do not steer the map, pause simulation, or add actions while taking the second frame.
		if early.is_empty() and Time.get_ticks_msec() >= _next_drive_msec:
			await _drive_normal_actions()
			_next_drive_msec = Time.get_ticks_msec() + 700
	await _finish_trample(result)


func _collect_trample_cue(cue: Dictionary) -> void:
	if cue.get("schema") != "V075CombatPresentationCueV1" or cue.get("audience_scope") != "PUBLIC" or cue.get("presentation_only") != true:
		return
	var receipt := str(cue.get("source_receipt_id", ""))
	var payload: Dictionary = cue.get("public_payload", {})
	if receipt.is_empty():
		return
	match str(cue.get("event_kind", "")):
		"monster_trample_resolved":
			var movement := str(payload.get("movement_id", ""))
			var linked: Variant = payload.get("facility_damage_receipt_ids")
			if not movement.is_empty() and linked is Array and not linked.is_empty():
				var by_receipt: Dictionary = _trample_moves.get_or_add(movement, {})
				if not by_receipt.has(receipt):
					by_receipt[receipt] = linked.duplicate()
		"facility_combat_damaged":
			var before: Variant = payload.get("damage_before")
			var after: Variant = payload.get("damage_after")
			var region := str(payload.get("region_id", ""))
			if before is int and after is int and int(before) >= 0 and int(after) > int(before) and not region.is_empty():
				_trample_hits[receipt] = {"region": region, "amount": int(after) - int(before)}


func _matching_trample_envelope(movement: String, ids: Array, source_receipt: String) -> Dictionary:
	var by_receipt: Dictionary = _trample_moves.get(movement, {})
	var match_envelope := {}
	for candidate in by_receipt:
		if not source_receipt.is_empty() and str(candidate) != source_receipt:
			continue
		var links: Array = by_receipt[candidate]
		var covers := true
		for linked_id: Variant in ids:
			if linked_id not in links:
				covers = false
				break
		if not covers:
			continue
		if not match_envelope.is_empty():
			return {}
		match_envelope = {"receipt": str(candidate), "ids": links}
	return match_envelope


func _find_trample_draw(prior: Dictionary) -> Dictionary:
	var map := _screen.call("_combat_map_view") as Control
	if not is_instance_valid(map) or not map.is_visible_in_tree():
		return {}
	var rows: Array = map.get("map_event_effects")
	var nodes: Array = map.get("_sceneized_map_event_effect_nodes")
	for row_value: Variant in rows:
		if not row_value is Dictionary:
			continue
		var row: Dictionary = row_value
		var movement := str(row.get("movement_id", ""))
		var region := str(row.get("region_id", ""))
		if row.get("v075_combat_presentation") != true or row.get("motion_family") != "monster_trample" or not _trample_moves.has(movement) or region.is_empty():
			continue
		if not prior.is_empty() and (movement != prior["movement"] or region != prior["region"]):
			continue
		var ids: Variant = row.get("source_receipt_ids")
		var world: Variant = row.get("position")
		if not ids is Array or ids.is_empty() or not world is Vector2:
			continue
		_observe_gate("authoritative_row_key")
		if not prior.is_empty() and (ids != prior["source_receipt_ids"] or world != prior["world_position"]):
			continue
		var envelope := _matching_trample_envelope(movement, ids, str(prior.get("trample_source_receipt", "")))
		if envelope.is_empty():
			continue
		_observe_gate("canonical_envelope_matches")
		var movement_ids: Array = envelope["ids"]
		var claimed := 0
		var seen := {}
		for item: Variant in ids:
			var receipt := str(item)
			if receipt not in movement_ids or seen.has(receipt) or not _trample_hits.has(receipt):
				claimed = 0
				break
			var fact: Dictionary = _trample_hits[receipt]
			if fact["region"] != region:
				claimed = 0
				break
			seen[receipt] = true
			claimed += int(fact["amount"])
		if claimed <= 0 or claimed != int(row.get("damage_amount", 0)):
			continue
		_observe_gate("damage_matches")
		var anchor: Dictionary = map.call("region_global_screen_anchor", region)
		if anchor.get("visible", false) == true:
			_observe_gate("region_front")
		for value: Variant in nodes:
			var effect := value as Control
			if not is_instance_valid(effect) or not effect.is_visible_in_tree() or not effect.has_meta("public_impact_world_position"):
				continue
			if effect.get_meta("public_impact_world_position") != world:
				continue
			_observe_gate("visible_on_matching_world_position")
			var state: Dictionary = effect.call("debug_snapshot")
			if state.get("motion_family") != "monster_trample" or state.get("effect_kind") != row.get("kind") or state.get("label") != row.get("label") or state.get("motion_mode") != "FULL_MOTION":
				continue
			_observe_gate("presentation_matches")
			var life := float(state.get("life", 0.0))
			var duration := float(state.get("duration", 0.0))
			if life <= 0.0 or duration <= 0.0 or (not prior.is_empty() and life >= float(prior["life"])):
				continue
			# Existing map already suppresses targets behind the globe. Also ensure
			# projected point lies on the actual Control/viewport before reading pixels.
			var position_value: Variant = state.get("screen_position")
			if not position_value is Vector2:
				continue
			var local_point: Vector2 = position_value
			var viewport_point := effect.get_global_transform_with_canvas() * local_point
			var map_point := map.get_global_transform_with_canvas().affine_inverse() * viewport_point
			if not root.get_visible_rect().has_point(viewport_point) or not Rect2(Vector2.ZERO, map.size).has_point(map_point):
				continue
			_observe_gate("viewport_draw_candidate")
			return {
				"movement": movement, "region": region, "trample_source_receipt": envelope["receipt"],
				"source_receipt_ids": ids.duplicate(), "damage": claimed, "position": viewport_point, "world_position": world,
				"render_instance": effect.get_instance_id(), "drawn_frame": Engine.get_frames_drawn(),
				"life": life, "progress": clampf(1.0 - life / duration, 0.0, 1.0),
			}
	return {}


func _finish_trample(result: Dictionary) -> void:
	if result.is_empty() and _failures.is_empty():
		_fail("no two visible native frames from one natural positive public facility trample")
	if _capture_root.is_absolute_path() and _capture_root.to_lower().begins_with("e:/") and DirAccess.dir_exists_absolute(_capture_root):
		_write_json_evidence(_capture_root.path_join("natural-trample-render.json"), _json_safe({
			"scene": MAIN_SCENE, "configuration": _normal_configuration, "proof": result,
			"failures": _failures, "public_movements": _trample_moves.size(), "positive_facility_cues": _trample_hits.size(),
			"draw_gates": _draw_observations,
			"fixture_receipt_count": 0, "direct_gameplay_command_count": 0,
			"direct_world_state_write_count": 0, "human_visual_acceptance": false,
		}))
	print("V076_NATURAL_TRAMPLE_DRAW|status=%s|movements=%d|positive_facility_cues=%d" % [
		"PASS" if _failures.is_empty() and not result.is_empty() else "FAIL", _trample_moves.size(), _trample_hits.size(),
	])
	if is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(4)
	quit(0 if _failures.is_empty() and not result.is_empty() else 1)
