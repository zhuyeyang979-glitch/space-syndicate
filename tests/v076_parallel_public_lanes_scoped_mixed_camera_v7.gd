extends "res://tests/v076_parallel_public_lanes_scoped_scene_contract_v7.gd"

# Actual Screen/Arrangement/Map presentation-only fixtures. Real 920ms stages
# and original 2.55s link expiry; no fake finish, ACK, clock jump or authority.
const MIXED_REPORT_ENV := "V076_PARALLEL_SCOPED_MIXED_CAMERA_REPORT_PATH"
const MIXED_MARKER := "V076_PARALLEL_SCOPED_MIXED_CAMERA_V7"
var _mixed_summary: Dictionary = {}

func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 12000
	_report_path = OS.get_environment(MIXED_REPORT_ENV).replace("\\", "/")
	_expect(_report_path.begins_with("E:/") and _report_path.ends_with(".json"), "explicit E report path")
	_expect(OS.get_environment(EXPERIMENT_ENV) != "1", "process default OFF; explicit fresh fixture opt-in")
	for path_variant in SOURCE_BINDINGS:
		var path: String = str(path_variant)
		_expect(FileAccess.get_sha256(path).to_upper() == SOURCE_BINDINGS[path], "source binding " + path)
	if not _failures.is_empty():
		_finish()
		return
	root.content_scale_size = Vector2i(1600, 960)
	root.size = Vector2i(1600, 960)
	var screen: Control = ScreenScene.instantiate() as Control
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	var arrangement: Control = screen.get("_central_public_action_arrangement") as Control
	var map_view: Control = screen.call("_combat_map_view") as Control
	_expect(is_instance_valid(arrangement) and is_instance_valid(map_view), "actual authored controls")
	if not is_instance_valid(arrangement) or not is_instance_valid(map_view):
		screen.queue_free()
		await process_frame
		_finish()
		return
	_expect(screen.get("_flow") == null and screen.get("_v075_flow") == null, "no Flow or authority")
	var start_overlay: Control = screen.get("_start_overlay") as Control
	if is_instance_valid(start_overlay):
		start_overlay.hide()
	# Two public render anchors, only this isolated unbound Map's display data.
	# No authority imports, natural events, facility-model writes or OS input.
	var center: Vector2 = map_view.get("_view_center_m") as Vector2
	var public_districts: Array = [
		{"region_id": "region.scope.0", "id": "region.scope.0", "name": "Scope 0", "center": center + Vector2(-70.0, 0.0)},
		{"region_id": "region.scope.1", "id": "region.scope.1", "name": "Scope 1", "center": center + Vector2(70.0, 0.0)},
	]
	map_view.set("districts", public_districts)
	await process_frame
	for id in ["region.scope.0", "region.scope.1"]:
		var anchor: Dictionary = map_view.call("region_global_screen_anchor", id) as Dictionary
		_expect(int(anchor.get("region_index", -1)) >= 0, "actual Map public anchor " + id)
	var registration: Dictionary = arrangement.call("configure_parallel_public_scoped_resource_guard",
		Callable(screen, "_parallel_public_resolution_scoped_resources_clear"),
		screen.get("_parallel_public_region_scope_program")) as Dictionary
	_expect(bool(registration.get("accepted", false)), "fresh native scoped registration")
	_expect(bool(arrangement.call("parallel_public_scoped_resource_guard_configured")), "actual Native Screen Map Marker source qualification")
	var enable: Dictionary = arrangement.call("set_parallel_public_lanes_enabled", true) as Dictionary
	_expect(bool(enable.get("accepted", false)), "fresh explicit lanes opt-in")
	if not _failures.is_empty():
		screen.queue_free()
		await process_frame
		_finish()
		return
	var ctx: Dictionary = {"label": "actual_mixed_camera", "started_ids": [], "finished_ids": [],
		"start_edges": [], "finish_edges": [], "expected_ids": [], "timeline": []}
	arrangement.connect("resolution_presentation_started", Callable(self, "_on_started").bind(ctx))
	arrangement.connect("resolution_presentation_finished", Callable(self, "_on_finished").bind(ctx))
	var global_receipt: Dictionary = _public_military_aftermath("mixed_global", 0, "region.scope.0")
	global_receipt["reason_code"] = "fizzled"
	global_receipt["outcome_id"] = "fizzled"
	var reader_receipt: Dictionary = _mixed_fizzle("mixed_reader", 1, "region.scope.1")
	var fallback_receipt: Dictionary = _mixed_fizzle("mixed_fallback", 2, "region.scope.0")
	var all_receipts: Array[Dictionary] = [global_receipt, reader_receipt, fallback_receipt]
	var original_bytes: PackedByteArray = var_to_bytes(all_receipts)
	var g_id: String = str(global_receipt["receipt_id"])
	var r_id: String = str(reader_receipt["receipt_id"])
	var f_id: String = str(fallback_receipt["receipt_id"])
	ctx["expected_ids"] = [g_id, r_id, f_id]
	for receipt in [global_receipt, reader_receipt]:
		var admitted: Dictionary = arrangement.call("consume_public_resolution_receipt", receipt.duplicate(true)) as Dictionary
		_expect(bool(admitted.get("accepted", false)) and bool(admitted.get("queued", false)), "original public FIFO admission " + str(receipt["receipt_id"]))
	var post_ack_global_seen: bool = false
	var post_ack_region_seen: bool = false
	var reader_started: bool = false
	var fallback_admitted: bool = false
	var violation: bool = false
	var last_signature: String = ""
	while Time.get_ticks_msec() < _deadline_msec:
		var snap: Dictionary = _snapshot(arrangement)
		var starts: Array = _ids(snap, "start_ids")
		var acks: Array = _ids(snap, "ack_ids")
		var links: Dictionary = screen.get("_resolution_screen_links") as Dictionary
		var global_live: bool = links.has("resolution_effect:" + g_id)
		var region_live: bool = links.has("resolution_effect:" + r_id)
		if global_live:
			var global_link: Dictionary = links["resolution_effect:" + g_id] as Dictionary
			if str(global_link.get("camera_scope", "")) != "global":
				violation = true
		if global_live and acks.has(g_id):
			post_ack_global_seen = true
			if starts.has(r_id):
				violation = true
		if starts.has(r_id) and not reader_started:
			reader_started = true
			_expect(not global_live, "reader starts only after real global link release")
			_expect(bool(arrangement.call("parallel_public_resolution_is_compact", r_id)), "reader holds initial qualified region lease")
			# Invalidate current qualification, without resetting or changing old lease.
			arrangement.set("_parallel_public_scoped_resource_guard", Callable())
			_expect(not bool(arrangement.call("parallel_public_scoped_resource_guard_configured")), "reflective guard clear invalidates fresh qualification")
			_expect(bool(arrangement.call("parallel_public_resolution_is_compact", r_id)), "held reader lease survives guard invalidation")
			var fallback: Dictionary = arrangement.call("consume_public_resolution_receipt", fallback_receipt.duplicate(true)) as Dictionary
			fallback_admitted = bool(fallback.get("accepted", false)) and bool(fallback.get("queued", false))
			_expect(fallback_admitted, "new ordinary receipt safely enters legacy camera FIFO")
		if region_live:
			var region_link: Dictionary = links["resolution_effect:" + r_id] as Dictionary
			if str(region_link.get("camera_scope", "")) != "region":
				violation = true
		if region_live and acks.has(r_id):
			post_ack_region_seen = true
			if starts.has(f_id):
				violation = true
		if starts.has(f_id) and (global_live or region_live):
			violation = true
		var row: Dictionary = {"elapsed_msec": Time.get_ticks_msec() - _started_msec,
			"process_frame": Engine.get_process_frames(), "start_ids": starts, "ack_ids": acks,
			"global_live": global_live, "region_live": region_live,
			"active_count": snap.get("active_count", -1), "waiting_count": snap.get("waiting_count", -1)}
		var signature: String = JSON.stringify([starts, acks, global_live, region_live, snap.get("active_count", -1)])
		if signature != last_signature and (ctx["timeline"] as Array).size() < 64:
			(ctx["timeline"] as Array).append(row)
			last_signature = signature
		var drain: Dictionary = arrangement.call("presentation_drain_snapshot") as Dictionary
		if (ctx["finished_ids"] as Array).size() == 3 and int(snap.get("active_count", -1)) == 0 \
				and int(snap.get("waiting_count", -1)) == 0 and links.is_empty() \
				and not bool(drain.get("resolution_window_active", true)):
			break
		await process_frame
	var final: Dictionary = _snapshot(arrangement)
	_expect(post_ack_global_seen, "real global link remained live after real face ACK")
	_expect(post_ack_region_seen, "real held region link remained live after real face ACK")
	_expect(reader_started and fallback_admitted, "reader and fallback phases actually exercised")
	_expect(not violation, "mixed camera/region exclusion maintained through AFTER_ACK real link release")
	_expect(ctx["started_ids"] == ctx["expected_ids"], "all three exact original IDs start FIFO")
	_expect(ctx["finished_ids"] == ctx["expected_ids"], "all three real Tween finish/Screen ACK FIFO")
	_expect(_ids(final, "ack_ids") == ctx["expected_ids"], "module exact completion frontier ACK IDs")
	_expect(int(final.get("active_count", -1)) == 0 and int(final.get("waiting_count", -1)) == 0, "bounded module fully drained")
	_expect((screen.get("_resolution_screen_links") as Dictionary).is_empty(), "real original transient links fully expired")
	_expect(var_to_bytes(all_receipts) == original_bytes, "complete typed input fixtures unchanged")
	_expect(_callback_evidence_safe(ctx), "all original callback evidence presentation-only")
	var bridge: Dictionary = screen.call("card_table_presentation_debug_snapshot") as Dictionary
	_expect(int(bridge.get("rejection_count", -1)) == 0 and int(bridge.get("finish_missing_count", -1)) == 0, "actual Screen callbacks no reject or missing finish")
	var director: Node = screen.get("_presentation_animation_director") as Node
	var director_snapshot: Dictionary = director.call("animation_debug_snapshot") as Dictionary
	_expect(int(director_snapshot.get("queued_cue_count", -1)) == 0, "actual Director empty after real finish")
	_mixed_summary = {"context": ctx, "final_snapshot": final, "actual_bridge": bridge,
		"director": director_snapshot, "public_render_anchor_fixture_only": public_districts.size(),
		"post_ack_global_seen": post_ack_global_seen, "post_ack_region_seen": post_ack_region_seen}
	screen.queue_free()
	await process_frame
	_finish()

func _mixed_fizzle(label: String, index: int, region: String) -> Dictionary:
	var receipt: Dictionary = _fixture(label, index, region, "factory")
	for key in ["facility_type", "industry_id", "facility_action_mode", "card_definition_id"]:
		receipt.erase(key)
	receipt["action_domain"] = "commodity"
	receipt["reason_code"] = "fizzled"
	receipt["outcome_id"] = "fizzled"
	receipt["public_effect_label"] = "Public mixed lease fizzle"
	return receipt

func _finish() -> void:
	var status: String = "PASS" if _failures.is_empty() else "FAIL"
	var report: Dictionary = {"schema": "V076ParallelScopedMixedCameraV7", "status": status,
		"elapsed_msec": Time.get_ticks_msec() - _started_msec, "checks": _checks,
		"failures": _failures, "source_bindings": SOURCE_BINDINGS, "case": _mixed_summary,
		"scope": {"real_920ms_stage_code_unchanged": true, "real_2_55s_link_expiry": true,
			"authority_or_OS_input": false, "no_fake_finish_ACK_clock": true,
			"Main_natural_Final30s_FPS_visual_acceptance": "NOT_COVERED",
			"real_Map_facility_after_ACK_lifetime": "NOT_COVERED",
			"two_region_parallel_throughput": "NOT_COVERED_BY_THIS_MIXED_SINGLE_FIFO_TEST"}}
	if _report_path.begins_with("E:/") and _report_path.ends_with(".json"):
		DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
		var file: FileAccess = FileAccess.open(_report_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
		else:
			_failures.append("report write failed")
			status = "FAIL"
	print("%s|status=%s|checks=%d|failures=%d|elapsed_msec=%d" % [MIXED_MARKER, status,
		_checks.size(), _failures.size(), Time.get_ticks_msec() - _started_msec])
	for failure in _failures:
		printerr("FAIL: " + failure)
	quit(0 if _failures.is_empty() else 1)
