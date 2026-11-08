extends SceneTree

const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const WARM_PAIRS := 2
const MEASURED_PAIRS := 5

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var input_path := OS.get_environment("V075_UI_PERF_INPUT")
	var input := FileAccess.open(input_path, FileAccess.READ)
	if input == null:
		printerr("V075_UI_PERF_INPUT must name a captured native Screen snapshot")
		quit(1)
		return
	var data_variant: Variant = input.get_var(false)
	input.close()
	if not data_variant is Dictionary:
		printerr("Captured UI input is not a Dictionary")
		quit(1)
		return
	var data := data_variant as Dictionary
	var snapshot := data.get("snapshot", {}) as Dictionary
	if snapshot.is_empty() or str(data.get("evidence_class", "")) != "CAPTURED_NATURAL_MAIN_UI_PROFILE_INPUT":
		printerr("Captured UI input has no original natural Main snapshot")
		quit(1)
		return
	var input_fingerprint := _native_fingerprint(snapshot)
	var screen := ScreenScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	# Actual ScreenScene receives the untouched captured DTO. No RuntimeOwner,
	# commands, pointer input, authority time, or RNG is created by this bench.
	# The viewer identifier is the existing Screen default used by normal Main.
	if str(snapshot.get("viewer_id", "player.local")) != str(screen.get("_viewer_player_id")):
		_failures.append("Captured viewer differs from the actual Screen default")
	var warm_reset_count := 0
	for _warm in range(WARM_PAIRS):
		warm_reset_count += _reset_owned_card_input_flags(screen)
		screen.call("apply_snapshot", snapshot)
		await process_frame
		screen.call("apply_snapshot", snapshot)
		await process_frame
	var rows: Array[Dictionary] = []
	var reference_total_usec := 0
	var candidate_total_usec := 0
	for pair_index in range(MEASURED_PAIRS):
		# Tree traversal and fixture-only flag resets are deliberately outside
		# the measured apply_snapshot call in the old-configuration reference.
		var reset_count := _reset_owned_card_input_flags(screen)
		var reference_started_usec := Time.get_ticks_usec()
		screen.call("apply_snapshot", snapshot)
		var reference_usec := Time.get_ticks_usec() - reference_started_usec
		await process_frame
		var reference_model := _visible_model(screen)
		var reference_flags := _wrapper_flags(screen)
		var reference_snapshot_fingerprint := _native_fingerprint(screen.get("_v075_snapshot") as Dictionary)
		var candidate_started_usec := Time.get_ticks_usec()
		screen.call("apply_snapshot", snapshot)
		var candidate_usec := Time.get_ticks_usec() - candidate_started_usec
		await process_frame
		var candidate_model := _visible_model(screen)
		var candidate_flags := _wrapper_flags(screen)
		var candidate_snapshot_fingerprint := _native_fingerprint(screen.get("_v075_snapshot") as Dictionary)
		var visual_equal := reference_model == candidate_model
		var flags_equal := reference_flags == candidate_flags
		var authority_input_equal := input_fingerprint == _native_fingerprint(snapshot) \
			and reference_snapshot_fingerprint == input_fingerprint \
			and candidate_snapshot_fingerprint == input_fingerprint
		if reset_count <= 0:
			_failures.append("Pair %d contained no configured InteractiveCardFace to compare" % pair_index)
		if not visual_equal:
			_failures.append("Pair %d changed the actual visible Screen model" % pair_index)
		if not flags_equal:
			_failures.append("Pair %d changed Screen wrapper semantic flags" % pair_index)
		if not authority_input_equal:
			_failures.append("Pair %d changed the captured authority-derived DTO" % pair_index)
		rows.append({
			"pair": pair_index + 1,
			"reference_usec": reference_usec,
			"candidate_usec": candidate_usec,
			"reference_forced_card_reconfigure_count": reset_count,
			"visual_model_equal": visual_equal,
			"visual_model_reference_sha256": _native_fingerprint(reference_model),
			"visual_model_candidate_sha256": _native_fingerprint(candidate_model),
			"visual_model_differences": _model_differences(reference_model, candidate_model),
			"wrapper_flags_equal": flags_equal,
			"wrapper_flags": candidate_flags,
			"authority_input_equal": authority_input_equal,
			"captured_dto_sha256": input_fingerprint,
		})
		reference_total_usec += reference_usec
		candidate_total_usec += candidate_usec
		await process_frame
	var report := {
		"schema": "V075CapturedScreenCardReconfigurePerformanceBenchV1",
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"evidence_class": "ISOLATED_REAL_SCREEN_IDENTICAL_NATIVE_INPUT_REPLAY_PERFORMANCE",
		"natural_gameplay": false,
		"pointer_event_count": 0,
		"real_screen_scene": "res://scenes/ui/v075/V075SampleGameScreen.tscn",
		"input_path": input_path,
		"input_sha256": FileAccess.get_sha256(input_path),
		"captured_phase": str(snapshot.get("phase", "")),
		"captured_batch": int(snapshot.get("batch_number", 0)),
		"warm_pairs": WARM_PAIRS,
		"warm_reset_count": warm_reset_count,
		"measured_pairs": MEASURED_PAIRS,
		"model_sampling_point": "One process_frame after each timed synchronous apply_snapshot; reference and candidate use the same sampling edge. Waiting and model collection are outside apply timings.",
		"reference_total_usec": reference_total_usec,
		"candidate_total_usec": candidate_total_usec,
		"saved_usec": reference_total_usec - candidate_total_usec,
		"candidate_over_reference": float(candidate_total_usec) / float(maxi(1, reference_total_usec)),
		"rows": rows,
		"failures": _failures,
		"scope": "Synchronous repeated identical Screen.apply_snapshot only. No live Owner/Flow debug or planet payload producer is bound. Model digests are UI data/control evidence, not pixel screenshots. This does not measure FPS or establish natural animation performance acceptance.",
	}
	var output_path := OS.get_environment("V075_UI_PERF_REPORT")
	if not output_path.is_empty():
		var output := FileAccess.open(output_path, FileAccess.WRITE)
		if output == null:
			printerr("V075_UI_PERF_REPORT could not be opened")
			quit(1)
			return
		output.store_string(JSON.stringify(report, "\t"))
		output.close()
	screen.queue_free()
	await process_frame
	print(JSON.stringify(report))
	quit(0 if _failures.is_empty() else 1)


func _reset_owned_card_input_flags(node: Node) -> int:
	var count := 0
	if node is V075InteractiveCardFace:
		if bool(node.get("_has_configured_inputs")):
			count = 1
		node.set("_has_configured_inputs", false)
	for child in node.get_children():
		count += _reset_owned_card_input_flags(child)
	return count


func _native_fingerprint(value: Variant) -> String:
	# Native DTO byte hashing is an isolated fixture equality witness. It does
	# not replace any production authority, canonical hash, or privacy check.
	return var_to_bytes(value).hex_encode().sha256_text()


func _visible_model(screen: Node) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	_collect_visible_model(screen, "root", rows)
	return rows


func _model_differences(reference: Array[Dictionary], candidate: Array[Dictionary]) -> Array[Dictionary]:
	var differences: Array[Dictionary] = []
	for index in range(maxi(reference.size(), candidate.size())):
		var before: Variant = reference[index] if index < reference.size() else null
		var after: Variant = candidate[index] if index < candidate.size() else null
		if before != after:
			differences.append({"row_index": index, "reference": before, "candidate": after})
	return differences


func _collect_visible_model(node: Node, structural_path: String, rows: Array[Dictionary]) -> void:
	if node is Control:
		var control := node as Control
		var row := {"structural_path": structural_path, "class": node.get_class(), "visible": control.is_visible_in_tree()}
		if node is Label:
			row["text"] = (node as Label).text
		elif node is RichTextLabel:
			row["text"] = (node as RichTextLabel).text
		elif node is Button:
			row["text"] = (node as Button).text
			row["disabled"] = (node as Button).disabled
			row["pressed"] = (node as Button).button_pressed
		if node is V075InteractiveCardFace:
			var card := node as V075InteractiveCardFace
			row["payload"] = card.payload()
			row["presentation_data"] = card.presentation_data()
			row["selected"] = bool(card.debug_snapshot().get("selected", false))
			row["hovered"] = bool(card.debug_snapshot().get("hovered", false))
			row["draggable"] = bool(card.debug_snapshot().get("draggable", false))
		rows.append(row)
	var index := 0
	for child in node.get_children():
		_collect_visible_model(child, "%s/%d" % [structural_path, index], rows)
		index += 1


func _wrapper_flags(screen: Node) -> Dictionary:
	var debug := screen.call("combat_debug_snapshot") as Dictionary
	var flags := {}
	for key in ["ruleset_id", "viewer_player_id_present", "presentation_source_mode", "presentation_shared_identity_green", "production_ui_instant_test_mode_reachable", "private_skill_intent_count", "military_intent_count", "terminal_phase", "surface_visible", "overlay_visible", "overlay_collapsed", "layout_mode", "combat_animation_supported_event_count", "combat_animation_rejection_count", "combat_animation_terminal_rejection_count", "combat_animation_privacy_rejection_count", "presentation_gameplay_mutation_count", "presentation_rng_draw_delta", "gameplay_mutation_count", "rng_draw_delta", "selected_region_id"]:
		if debug.has(key):
			flags[key] = debug[key]
	var snapshot := screen.get("_v075_snapshot") as Dictionary
	flags["phase"] = str(snapshot.get("phase", ""))
	flags["match_id"] = str(snapshot.get("match_id", ""))
	flags["ruleset_from_input"] = str(snapshot.get("ruleset_id", ""))
	return flags
