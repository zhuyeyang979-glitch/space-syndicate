extends SceneTree

# This driver runs unchanged against the pre-reuse renderer and the candidate.
# It replays one previously captured, authorized native Main DTO; it creates no
# live Owner, commands, RNG, mouse/key input or pixel capture. The recorded call
# is the actual production _refresh_track, with no substitute reference method.
const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const WARM_CALLS := 2
const SAMPLE_CALLS := 5
const SOURCE_PATH := "res://scripts/ui/v074/v074_sample_game_screen.gd"

var _failures: Array[String] = []
var _intent_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var input_path := OS.get_environment("V075_UI_PERF_INPUT")
	var report_path := OS.get_environment("V075_UI_PERF_REPORT")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--fixture="):
			input_path = argument.trim_prefix("--fixture=")
		if argument.begins_with("--report="):
			report_path = argument.trim_prefix("--report=")
	input_path = input_path.replace("\\", "/").simplify_path()
	report_path = report_path.replace("\\", "/").simplify_path()
	if not input_path.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or not input_path.ends_with(".var"):
		_failures.append("Input must be the explicit E evidence native .var file")
		await _finish(null, {}, report_path)
		return
	var file := FileAccess.open(input_path, FileAccess.READ)
	if file == null:
		_failures.append("Could not open captured native input")
		await _finish(null, {}, report_path)
		return
	var decoded: Variant = file.get_var(false)
	file.close()
	if not decoded is Dictionary:
		_failures.append("Captured native input must be pure Dictionary data")
		await _finish(null, {}, report_path)
		return
	var data := decoded as Dictionary
	var snapshot := data.get("snapshot", {}) as Dictionary
	if str(data.get("evidence_class", "")) != "CAPTURED_NATURAL_MAIN_UI_PROFILE_INPUT" or snapshot.is_empty():
		_failures.append("Native evidence lacks the original natural Main projection")
		await _finish(null, {}, report_path)
		return
	var dto_before_hash := _native_hash(snapshot)
	root.size = Vector2i(1600, 960)
	root.content_scale_size = Vector2i(1600, 960)
	var screen := ScreenScene.instantiate() as V075SampleGameScreen
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.set_process(false)
	screen.application_intent_requested.connect(_on_intent)
	# Normal composition method sets the compatible snapshot once. The subsequent
	# unchanged-input calls below isolate the track renderer, not the whole UI.
	screen.apply_snapshot(snapshot)
	await process_frame
	await process_frame
	var rail := screen.get("_track_rail") as HBoxContainer
	if rail == null or rail.get_child_count() != 10:
		_failures.append("Captured production renderer did not produce ten physical slots")
		await _finish(screen, {}, report_path)
		return
	var source_before_hash := FileAccess.get_sha256(SOURCE_PATH)
	for _warm in range(WARM_CALLS):
		screen.call("_refresh_track")
		await process_frame
		await process_frame
	var reference_model := _model(rail)
	var rows: Array[Dictionary] = []
	var total_usec := 0
	var created_total := 0
	var retired_total := 0
	for sample in range(SAMPLE_CALLS):
		var before_ids := _subtree_ids(rail)
		var before_children := _direct_ids(rail)
		var started_usec := Time.get_ticks_usec()
		screen.call("_refresh_track")
		var call_usec := Time.get_ticks_usec() - started_usec
		var after_ids := _subtree_ids(rail)
		var after_children := _direct_ids(rail)
		var created := _new_id_count(before_ids, after_ids)
		var retired := _new_id_count(after_ids, before_ids)
		var wait_started_usec := Time.get_ticks_usec()
		await process_frame
		await process_frame
		var frame_wait_usec := Time.get_ticks_usec() - wait_started_usec
		var observed_model := _model(rail)
		var model_equal := observed_model == reference_model
		if not model_equal:
			_failures.append("Sample %d changed the authorized rendered track model" % (sample + 1))
		rows.append({
			"sample": sample + 1, "refresh_track_usec": call_usec,
			"direct_children": rail.get_child_count(),
			"created_direct_children": _new_id_count(before_children, after_children),
			"retired_direct_children": _new_id_count(after_children, before_children),
			"created_subtree_nodes": created, "retired_subtree_nodes": retired,
			"rendered_model_equal": model_equal,
			"rendered_model_sha256": _native_hash(observed_model),
			"two_process_frame_wait_usec": frame_wait_usec,
			"latest_engine_process_msec": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		})
		total_usec += call_usec
		created_total += created
		retired_total += retired
	if _native_hash(snapshot) != dto_before_hash:
		_failures.append("Bench changed captured DTO data")
	if FileAccess.get_sha256(SOURCE_PATH) != source_before_hash:
		_failures.append("Renderer source changed during measured run")
	if _intent_count != 0:
		_failures.append("Read-only renderer replay emitted a gameplay intent")
	var sections := {}
	if screen.has_method("v076_projection_section_performance_snapshot"):
		sections = screen.call("v076_projection_section_performance_snapshot") as Dictionary
	await _finish(screen, {
		"schema": "V076CapturedTrackRendererPerformanceBenchV1",
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"evidence_class": "ISOLATED_REAL_TRACK_RENDERER_IDENTICAL_NATIVE_DTO_REPLAY",
		"source_path": SOURCE_PATH, "renderer_source_sha256": source_before_hash,
		"input_path": input_path, "input_file_sha256": FileAccess.get_sha256(input_path),
		"captured_dto_sha256": dto_before_hash,
		"captured_phase": str(snapshot.get("phase", "")),
		"captured_batch": int(snapshot.get("batch_number", 0)),
		"warm_calls": WARM_CALLS, "sample_calls": SAMPLE_CALLS,
		"refresh_track_total_usec": total_usec,
		"refresh_track_mean_usec": float(total_usec) / float(SAMPLE_CALLS),
		"created_subtree_nodes": created_total, "retired_subtree_nodes": retired_total,
		"rows": rows, "projection_sections": sections,
		"natural_gameplay": false, "human_green": false, "production_green": false,
		"pixel_capture_count": 0, "pointer_event_count": 0,
		"gameplay_intent_count": _intent_count, "runtime_authority_mutation_count": 0,
		"scope": "Actual synchronous _refresh_track on an immutable native captured DTO. Five sequential calls are all retained. Two-frame wait includes scheduling/rendering and is not claimed as CPU time. No live Owner/Flow getter is bound; this cannot establish army animation FPS or whole game improvement.",
	}, report_path)


func _model(rail: HBoxContainer) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for child_variant in rail.get_children():
		var child := child_variant as Control
		var row := {
			"slot_index": int(child.get_meta("track_local_slot_index", -1)),
			"vacancy": bool(child.get_meta("track_vacancy", false)),
		}
		if child is V074TrackCardButton:
			var card := child as V074TrackCardButton
			row["payload"] = card.payload()
			row["title"] = (card.get("_title") as Label).text
			row["meta"] = (card.get("_meta") as Label).text
			row["badge"] = (card.get("_badge") as Label).text
			row["tooltip"] = card.tooltip_text
			row["claimability_state"] = str(card.get_meta("claimability_state", ""))
		else:
			row["identity"] = str(child.get_meta("track_vacancy_identity", ""))
			row["accessibility_label"] = str(child.get_meta("accessibility_label", ""))
		rows.append(row)
	return rows


func _subtree_ids(node: Node) -> Dictionary:
	var result := {}
	for child in node.get_children():
		result[child.get_instance_id()] = true
		result.merge(_subtree_ids(child))
	return result


func _direct_ids(node: Node) -> Dictionary:
	var result := {}
	for child in node.get_children():
		result[child.get_instance_id()] = true
	return result


func _new_id_count(before: Dictionary, after: Dictionary) -> int:
	var count := 0
	for identity in after:
		if not before.has(identity):
			count += 1
	return count


func _native_hash(value: Variant) -> String:
	return var_to_bytes(value).hex_encode().sha256_text()


func _on_intent(_intent: Dictionary) -> void:
	_intent_count += 1


func _finish(screen: V075SampleGameScreen, report: Dictionary, path: String) -> void:
	if screen != null:
		screen.queue_free()
		await process_frame
		await process_frame
	report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	report["failures"] = _failures
	if not path.is_empty():
		if not path.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
			_failures.append("Report path must remain in explicit E evidence")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_failures.append("Could not write explicitly requested E report")
			else:
				output.store_string(JSON.stringify(report, "\t"))
				output.close()
	report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	print(JSON.stringify(report))
	quit(0 if _failures.is_empty() else 1)
