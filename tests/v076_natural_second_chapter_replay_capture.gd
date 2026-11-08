extends "res://tests/v076_natural_second_chapter_warehouse_resume_capture.gd"

# Leaf-only natural replay of the current revision-three commodity/warehouse
# lesson. Ancestors and production rules remain unchanged.
const ReplayIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const REPLAY_THIRD_ID := "chapter.03.twin_monster_families"
var _replay_initial_progress: Dictionary = {}
var _replay_execution: Dictionary = {}
var _replay_current_identity: Dictionary = {}
var _replay_full_completions: Array[Dictionary] = []
var _replay_archived_rows: Array[Dictionary] = []
var _replay_all_purchases: Array[Dictionary] = []
var _replay_all_lifecycle: Array[Dictionary] = []
var _replay_progress_rows: Array[Dictionary] = []
var _replay_archived_stages: Dictionary = {}
var _replay_retry_verified := false
var _replay_goal_verified := false
var _replay_standard_verified := false
var _replay_third_unlock: Dictionary = {}
var _replay_free_start: Dictionary = {}
var _replay_batches_total := 0
var _replay_maximum_per_goal := 12
var _replay_post_goal_world_batch := -1
var _replay_post_goal_nonempty_batches := 0


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 600000
	_loop_phase_budget_ms = 90000
	_loop_mode = "one_batch"
	_loop_strategy = "economy"
	_loop_players = 4
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	_replay_execution = _replay_actual_execution()
	_replay_maximum_per_goal = clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12)
	if _loop_argument("--loop-wall-seconds", "600") != "600" or _loop_argument("--loop-phase-seconds", "90") != "90":
		_fail("second replay preserves the shared 600-second and 90-second phase budgets")
		await _finish()
		return
	var size_argument := _loop_argument("--loop-window", "1600x960")
	if size_argument == "1280x800":
		_chapter_visual_size = Vector2i(1280, 800)
	elif size_argument != "1600x960":
		_fail("second replay supports only 1600x960 or 1280x800")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("second replay requires fresh guarded E evidence and Hidden headed Main")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("second replay E evidence directory cannot be created")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main cannot load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu():
		await _finish()
		return
	_chapter_baseline_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	_replay_initial_progress = _chapter_baseline_progress.duplicate(true)
	var initial_results := _replay_initial_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(bool(ChapterProgress.validation_report(_replay_initial_progress).get("valid", false)) and initial_results.size() == 1 and initial_results.has(FIRST_ID) and not initial_results.has(SECOND_ID) and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1, "fresh E profile restores only the actual naturally completed first chapter; no synthetic unlock or resources") or not _replay_check_disk("second_prerequisite_actual_disk_load"):
		await _finish()
		return
	if not await _chapter_start_selected() or not await _chapter_drive_goal(1):
		await _finish()
		return
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var first_results := _chapter_first_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(first_results.size() == 2 and first_results.has(SECOND_ID) and first_results.get(FIRST_ID) == initial_results.get(FIRST_ID) and int(_chapter_first_progress.get("revision", -1)) == int(_replay_initial_progress.get("revision", -1)) + 1, "first real second goal preserves exact C1 and saves one new revision") or not _replay_check_disk("second_first_natural_goal_saved"):
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("retry", "second_retry_fresh_main"):
		await _finish()
		return
	# Only the harness comparison baseline changes: the production save is
	# already real, and subsequent pre-goal observations must preserve it.
	_chapter_baseline_progress = _chapter_first_progress.duplicate(true)
	if not await _chapter_start_selected():
		await _finish()
		return
	_replay_retry_verified = true
	if not await _chapter_drive_goal(2):
		await _finish()
		return
	var second_progress := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(second_progress == _chapter_first_progress and (second_progress.get("completed_by_chapter", {}) as Dictionary).get(FIRST_ID) == initial_results.get(FIRST_ID), "second whole natural goal keeps the exact existing C1/C2 results and revision") or not _replay_check_disk("second_second_natural_goal_saved"):
		await _finish()
		return
	if not _replay_check_distinct_attempts():
		await _finish()
		return
	_replay_goal_verified = true
	# Existing warehouse ancestor performs real Continue, transfer/UI/label
	# observations and normal EndPractice. Its original <=12 world-batch bound
	# and observation deadlines are unchanged and belong to the second world.
	if not await _chapter_click_result_and_rebind("chapters", "completed_selector_reloaded"):
		await _finish()
		return
	_replay_archive_test_state(2, "second_goal_existing_warehouse_continue")
	_second_reloaded_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(_second_reloaded_progress == _chapter_first_progress and _warehouse_resume_done and _warehouse_basic_verified and _warehouse_visible_label_verified, "real warehouse continuation and fresh selector readback preserve the completed goal") or not _replay_check_disk("second_completed_selector_disk_reloaded"):
		await _finish()
		return
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var view: Dictionary = selector.call("public_view_snapshot")
	var second_row := _second_row(view, SECOND_ID)
	var third_row := _second_row(view, REPLAY_THIRD_ID)
	var third_start := selector.call("get_chapter_start_button", REPLAY_THIRD_ID) as Button
	var third_access := ChapterProgress.chapter_access(_second_reloaded_progress, REPLAY_THIRD_ID)
	_replay_third_unlock = {"actual_second_row": second_row, "actual_third_row": third_row, "actual_third_access": third_access, "actual_third_button_exists": third_start != null, "actual_third_button_disabled": third_start.disabled if third_start != null else null, "progress_fingerprint": _second_reloaded_progress.get("progress_fingerprint")}
	if not _chapter_expect(bool(second_row.get("completed", false)) and bool(second_row.get("unlocked", false)) and bool(third_row.get("unlocked", false)) and bool(third_access.get("available", false)) and third_start != null and not third_start.disabled, "actual completed C2 unlocks the real chapter-three selection action without starting or injecting it"):
		await _finish()
		return
	await _chapter_capture_still("second_replay_completed_selector")
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_second_replay_selector_close"):
		_fail("normal chapter close did not restore the free root menu")
		await _finish()
		return
	await _frames(4)
	var receipt_start := _loop_receipts.size()
	var pointer_start := _input_trace.size()
	var started := await _loop_start_normal_game(false)
	var starts: Array[Dictionary] = []
	for row in _loop_receipts.slice(receipt_start):
		if str(row.get("intent_kind", "")) == "new_game.start":
			starts.append(row.duplicate(true))
	_replay_free_start = {"normal_new_run_menu_gesture": true, "helper_restarted_argument": false, "accepted": started, "application_receipt_start_inclusive": receipt_start, "application_receipt_end_exclusive": _loop_receipts.size(), "pointer_start_inclusive": pointer_start, "pointer_end_exclusive": _input_trace.size(), "actual_new_game_start_receipts": starts, "normal_configuration": _normal_configuration.duplicate(true)}
	if not started or not await _loop_set_speed("PauseButton", 0):
		_fail("real independent free NewRun/setup did not start")
		await _finish()
		return
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	_replay_free_start["actual_runtime_setup"] = setup
	_replay_free_start["actual_owner_phase"] = _loop_phase()
	_replay_free_start["actual_chapter_coordinator_status"] = _chapter_snapshot().get("status")
	_replay_standard_verified = _chapter_expect(str(setup.get("chapter_id", "")).is_empty() and str(setup.get("match_victory_policy", "")) == "unchanged_runtime_default" and not bool(setup.get("standard_match_rules_changed", true)) and str(_chapter_snapshot().get("active_chapter_id", "")).is_empty() and _loop_phase() == "submission", "actual free NewRun clears chapter setup and retains the standard victory policy")
	_chapter_final_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(_chapter_final_progress == _chapter_first_progress, "free NewRun does not mutate the real chapter progress") or not _replay_check_disk("second_free_new_run_preserves_disk_progress"):
		await _finish()
		return
	if _failures.is_empty():
		_chapter_status = "PASS"
	await _finish()


func _chapter_bind_main() -> bool:
	if not super._chapter_bind_main():
		return false
	if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready") or not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("production local lifecycle/setup read API is absent")
		return false
	if not _flow.is_connected("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle):
		_flow.connect("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle)
	return true


func _replay_reset_second_state() -> void:
	# Harness-only bookkeeping. Never alter Main, Owner, decks, resources,
	# supply, goals, save state, bindings or native authority.
	_second_restore_policy()
	for name in ["_second_purchase", "_second_policy_holds", "_second_completion", "_second_resolution_evidence", "_second_paid_changes", "_second_reloaded_progress", "_goods_sale_proof", "_goods_refresh_proof", "_goods_reset_proof", "_goods_reset_genesis", "_warehouse_extra_offer", "_warehouse_extra_queue", "_warehouse_extra_consumption", "_warehouse_fresh_genesis", "_warehouse_fact", "_warehouse_current_native", "_warehouse_continue_proof", "_warehouse_exit_proof", "_warehouse_seen_transfers", "_warehouse_last_view", "_warehouse_baseline", "_warehouse_ui_final_proof", "_warehouse_visible_label_proof"]:
		(get(name) as Dictionary).clear()
	for name in ["_second_lifecycle", "_second_decisions", "_goods_claims", "_goods_queues", "_goods_selection_proofs", "_goods_batches", "_goods_timeline", "_goods_supply", "_goods_native_consumes", "_goods_ai_proof", "_goods_start_diagnostics", "_goods_goal_diagnostics", "_goods_track_pointer_diagnostics", "_extra_claims", "_warehouse_observations", "_warehouse_transfer_samples", "_loop_purchases"]:
		(get(name) as Array).clear()
	for name in ["_second_color", "_second_card_id", "_goods_product", "_goods_color", "_goods_region", "_goods_session", "_warehouse_id"]:
		set(name, "")
	for name in ["_second_draw_batch", "_second_hand_visible_batch"]:
		set(name, -1)
	for name in ["_second_batches", "_goods_core_instance", "_warehouse_ingress_bound_checks", "_warehouse_capacity_checks", "_warehouse_gdp_checks", "_warehouse_peak_available"]:
		set(name, 0)
	for name in ["_goods_verified", "_goods_observe_reset_genesis", "_warehouse_extra_attempted", "_warehouse_pressure_covered", "_warehouse_ingress_binding_observed", "_warehouse_basic_verified", "_warehouse_resume_done", "_warehouse_fresh_verified", "_warehouse_report_written", "_warehouse_ui_projection_verified", "_warehouse_visible_label_verified", "_warehouse_ui_blocker_captured"]:
		set(name, false)
	_goods_running = true
	_warehouse_pressure_reason = "third_same_sku_not_observed_in_batch_3"
	_loop_attempts.clear()
	_loop_roles = {"factory": 0, "market": 0, "warehouse": 0, "monster": 0, "military": 0, "resource_acquisition": 0}
	_loop_factory_color = ""


func _chapter_start_selected() -> bool:
	_replay_reset_second_state()
	var pointer_start := _input_trace.size()
	var receipt_start := _loop_receipts.size()
	var lifecycle_start := _replay_all_lifecycle.size()
	var purchase_start := _replay_all_purchases.size()
	_replay_current_identity = {"attempt": _replay_full_completions.size() + 1, "pointer_start_inclusive": pointer_start, "application_receipt_start_inclusive": receipt_start, "lifecycle_start_inclusive": lifecycle_start, "purchase_start_inclusive": purchase_start, "reset_second_harness_before_normal_start": {"sole_purchase_empty": _second_purchase.is_empty(), "owned_instance_empty": _second_card_id.is_empty(), "draw_batch": _second_draw_batch, "lifecycle_count": _second_lifecycle.size(), "current_completion_empty": _second_completion.is_empty(), "goal_batch_count": _second_batches, "current_goods_claim_count": _goods_claims.size(), "current_native_consume_count": _goods_native_consumes.size(), "current_warehouse_id_empty": _warehouse_id.is_empty()}}
	if not await super._chapter_start_selected():
		return false
	_replay_current_identity.merge({"main_instance_id": _application.get_instance_id(), "coordinator_instance_id": _chapter_coordinator.get_instance_id(), "runtime_instance_id": _runtime.get_instance_id(), "flow_instance_id": _flow.get_instance_id(), "match_id": str(_runtime.get("_match_id")), "play_start_inclusive": _chapter_play_start, "resolution_start_inclusive": _chapter_resolution_start, "baseline_progress_fingerprint": _chapter_baseline_progress.get("progress_fingerprint")}, true)
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	return _chapter_expect(_second_purchase.is_empty() and _second_batches == 0 and _goods_claims.is_empty() and _goods_queues.is_empty() and _goods_native_consumes.is_empty() and _goods_running and not _goods_verified and str(setup.get("chapter_id", "")) == SECOND_ID and str(_runtime.get("_v076_commodity_policy")) == GoodsProfile.PROFILE_ID, "each actual C2 start resets only harness records and has a fresh current commodity-policy world")


func _warehouse_resume_and_observe() -> bool:
	var observed := await super._warehouse_resume_and_observe()
	_replay_post_goal_world_batch = _loop_batch()
	_replay_post_goal_nonempty_batches = 1 if not _warehouse_extra_queue.is_empty() and not _warehouse_extra_consumption.is_empty() else 0
	return observed


func _second_on_lifecycle(receipt: Dictionary) -> void:
	var before := _second_lifecycle.size()
	super._second_on_lifecycle(receipt)
	for row in _second_lifecycle.slice(before):
		var recorded: Dictionary = (row as Dictionary).duplicate(true)
		recorded["attempt"] = int(_replay_current_identity.get("attempt", 0))
		recorded["actual_flow_instance_id"] = _flow.get_instance_id() if is_instance_valid(_flow) else 0
		_replay_all_lifecycle.append(recorded)


func _loop_try_purchase(batch: int) -> bool:
	var before := _loop_purchases.size()
	var processed := await super._loop_try_purchase(batch)
	for row in _loop_purchases.slice(before):
		var recorded: Dictionary = (row as Dictionary).duplicate(true)
		recorded["attempt"] = int(_replay_current_identity.get("attempt", 0))
		_replay_all_purchases.append(recorded)
	return processed


func _chapter_drive_goal(attempt: int) -> bool:
	var purchase_count_before := _replay_all_purchases.size()
	# Goods ancestor invokes Second._loop_try_purchase via super, so its
	# successful purchase may bypass this leaf override. Archive its one actual
	# current purchase only after the complete current chain returns.
	if not await super._chapter_drive_goal(attempt):
		return false
	if _replay_all_purchases.size() == purchase_count_before and not _second_purchase.is_empty():
		var purchase := _second_purchase.duplicate(true)
		purchase["attempt"] = attempt
		_replay_all_purchases.append(purchase)
	if not _chapter_expect(_goods_verified and _goods_claims.size() == 2 and _goods_native_consumes.size() == 2 and not _goods_sale_proof.is_empty() and not _goods_refresh_proof.is_empty() and not _goods_ai_proof.is_empty() and _second_batches <= _replay_maximum_per_goal and _loop_batch() <= WAREHOUSE_BATCH_CAP, "each whole goal includes its own real commodity production/demand, sale GDP, asset refresh and paid facility within the original twelve-batch bound"):
		return false
	var identity := _replay_current_identity.duplicate(true)
	identity.merge({"attempt": attempt, "chapter_id": SECOND_ID, "nonempty_batches": _second_batches, "world_batch_at_goal": _loop_batch(), "purchase_end_exclusive": _replay_all_purchases.size(), "lifecycle_end_exclusive": _replay_all_lifecycle.size(), "pointer_end_exclusive": _input_trace.size(), "application_receipt_end_exclusive": _loop_receipts.size(), "play_end_exclusive": _loop_plays.size(), "resolution_end_exclusive": _loop_resolutions.size(), "actual_goods_core_instance_id": _goods_core_instance, "actual_goods_session_id": _goods_session, "owned_card_instance_id": _second_card_id, "definition_id": _second_purchase.get("definition_id"), "track_source_instance_id": _second_purchase.get("source_instance_id"), "bought_batch": _second_purchase.get("batch"), "actual_draw_batch": _second_draw_batch, "actual_hand_visible_batch": _second_hand_visible_batch, "primary_color": _second_color, "full_native_completion_index": _replay_full_completions.size(), "completion": {"full_document_location": "actual_full_native_completions", "full_document_index": _replay_full_completions.size(), "result_fingerprint": _second_completion.get("result_fingerprint"), "actual_native_completion_canonical_sha256": ReplayIdentity.canonical_sha256(_second_completion)}}, true)
	_replay_full_completions.append(_second_completion.duplicate(true))
	_replay_batches_total += _second_batches
	_chapter_attempts[_chapter_attempts.size() - 1] = identity
	_replay_archive_test_state(attempt, "full_natural_goal")
	return true


func _replay_check_distinct_attempts() -> bool:
	if not _chapter_expect(_chapter_attempts.size() == 2 and _replay_full_completions.size() == 2, "two complete native C2 goals were independently observed"):
		return false
	var first := _chapter_attempts[0]
	var second := _chapter_attempts[1]
	var distinct := true
	for field in ["main_instance_id", "coordinator_instance_id", "runtime_instance_id", "flow_instance_id", "actual_goods_core_instance_id"]:
		# RefCounted ObjectIDs can have the high bit set in a signed GDScript int.
		# Both IDs came from the actual is_instance_valid core.get_instance_id().
		var left_id := int(first.get(field, 0))
		var right_id := int(second.get(field, 0))
		var valid_ids := left_id != 0 and right_id != 0
		if field != "actual_goods_core_instance_id":
			valid_ids = valid_ids and left_id > 0 and right_id > 0
		distinct = distinct and valid_ids and left_id != right_id
	for scope in ["pointer", "application_receipt", "play", "resolution", "lifecycle", "purchase"]:
		distinct = distinct and int(second.get(scope + "_start_inclusive", -1)) >= int(first.get(scope + "_end_exclusive", 0)) and int(second.get(scope + "_end_exclusive", -1)) > int(second.get(scope + "_start_inclusive", 0))
	return _chapter_expect(distinct, "two actual Main/Coordinator/Runtime/Flow/economy instances and disjoint real input/acquire/draw/receipt slices prevent reuse; fixed-seed card IDs may match")


func _replay_check_disk(stage: String) -> bool:
	if not _chapter_check_saved_progress(stage):
		return false
	var snapshot := _chapter_snapshot()
	var progress := (snapshot.get("progress", {}) as Dictionary).duplicate(true)
	var path := str(snapshot.get("save_path", "")).replace("\\", "/")
	_replay_progress_rows.append({"stage": stage, "actual_progress": progress, "save_path": path, "save_bytes": FileAccess.get_file_as_bytes(path).size(), "save_sha256": FileAccess.get_sha256(path)})
	return true


func _replay_archive_test_state(attempt: int, stage: String) -> void:
	var key := str(attempt) + ":" + stage
	if _replay_archived_stages.has(key):
		return
	_replay_archived_stages[key] = true
	# Preserve complete test-owned witnesses without copying authority back.
	# Arrays use one row per element so a bounded report can split losslessly.
	for property in get_property_list():
		var field := str(property.get("name", ""))
		if not (field.begins_with("_second_") or field.begins_with("_goods_") or field.begins_with("_warehouse_") or field == "_extra_claims"):
			continue
		var value: Variant = get(field)
		if value is Array:
			var rows := value as Array
			if rows.is_empty():
				_replay_archived_rows.append({"attempt": attempt, "stage": stage, "field": field, "array_size": 0, "empty_array": true})
			for index in range(rows.size()):
				_replay_archived_rows.append({"attempt": attempt, "stage": stage, "field": field, "array_size": rows.size(), "array_index": index, "value": _json_safe(rows[index])})
		elif value is Dictionary or typeof(value) in [TYPE_STRING, TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
			_replay_archived_rows.append({"attempt": attempt, "stage": stage, "field": field, "value": _json_safe(value)})


func _replay_actual_execution() -> Dictionary:
	var flags: Dictionary = {}
	for name in ["SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", "V076_PARALLEL_PUBLIC_LANES_EXPERIMENT", "SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING", "SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE", "V076_MAP_MOTION_CPU_PROFILE", "V076_KERNEL_COMPLETE_SUCCESS_VALIDATION", "V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER", "V076_NATIVE_REGISTRATION_REUSE", "V076_MONSTER_MODE_SAME_CALL_STATE_READ", "V076_PLANET_STATIC_GEOMETRY_MEMO", "V076_MONSTER_SINGLE_CARD_PREBIND_BATCH", "V076_KERNEL_COMMAND_HASH_CHAIN_REUSE", "V076_NATIVE_PREPARE_LOCAL_READS", "V076_NATIVE_PREPARE_LOCAL_FULL_HASH", "V076_BOUNDED_PUBLIC_RAIL_RENDER", "V076_SINGLE_EMBEDDED_PLANET_PAYLOAD", "V076_EXPANDED_PLAYFIELD_LAYOUT"]:
		flags[name] = OS.get_environment(name)
	var sources: Dictionary = {}
	for path in ["res://tests/v076_natural_second_chapter_replay_capture.gd", "res://tests/v076_natural_second_chapter_warehouse_resume_capture.gd", "res://tests/v076_natural_second_chapter_commodity_chain_capture.gd", "res://tests/v076_natural_second_chapter_capture.gd", "res://tests/v076_natural_first_chapter_capture.gd", "res://tests/v076_natural_loop_playability_capture.gd", MAIN_SCENE, "res://scripts/v076/chapter/v076_chapter_catalog.gd", "res://scripts/v076/chapter/v076_chapter_coordinator.gd", "res://tools/launch_local_playtest.ps1", "res://Launch Local Playtest.cmd"]:
		sources[path] = FileAccess.get_sha256(path)
	return {"actual_process_environment_flags": flags, "actual_supporting_source_sha256": sources, "actual_user_arguments": OS.get_cmdline_user_args(), "display_server": DisplayServer.get_name(), "flags_observed_only_default_launcher_comparison_is_external": true}


func _replay_progress_summary(progress: Dictionary) -> Dictionary:
	return {"revision": progress.get("revision"), "completed_chapter_ids": (progress.get("completed_by_chapter", {}) as Dictionary).keys(), "progress_fingerprint": progress.get("progress_fingerprint"), "actual_native_state_canonical_sha256": ReplayIdentity.canonical_sha256(progress)}


func _replay_sidecar_document(field: String, rows: Array, start: int, part: int) -> Dictionary:
	var parsed: Variant = JSON.parse_string(JSON.stringify({"rows": _json_safe(rows)}))
	return {"schema": "V076NaturalSecondReplayEvidenceSidecarV1", "field": field, "part": part, "row_start_inclusive": start, "row_end_exclusive": start + rows.size(), "row_count": rows.size(), "rows": _json_safe(rows), "complete_original_array": true, "actual_rows_canonical_sha256": ReplayIdentity.canonical_sha256(parsed), "canonical_hash_scope": "actual_saved_JSON_parse_string_number_domain", "driver_source_sha256": FileAccess.get_sha256("res://tests/v076_natural_second_chapter_replay_capture.gd")}


func _replay_write_sidecars(field: String, all_rows: Array) -> Dictionary:
	var parts: Array[Dictionary] = []
	var start := 0
	var part := 0
	while start < all_rows.size():
		var rows: Array = []
		var document: Dictionary = {}
		var encoded := ""
		var next := start
		var bounded_payload_bytes := 4096 # Conservative metadata allowance; cap unchanged.
		while next < all_rows.size():
			var row_bytes := JSON.stringify(_json_safe(all_rows[next])).to_utf8_buffer().size() + 1
			if bounded_payload_bytes + row_bytes > MAX_REPORT_BYTES:
				break
			rows.append(all_rows[next])
			bounded_payload_bytes += row_bytes
			next += 1
		if not rows.is_empty():
			document = _replay_sidecar_document(field, rows, start, part)
			encoded = JSON.stringify(document) + "\n"
		if rows.is_empty() or encoded.is_empty() or encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
			_fail("one complete second replay evidence row exceeds the unchanged 192 KiB cap: " + field)
			return {}
		var path := _capture_root.path_join("evidence-" + field + "-%03d.json" % part)
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite second replay sidecar: " + path)
			return {}
		var output := FileAccess.open(path, FileAccess.WRITE)
		if output == null:
			_fail("second replay sidecar cannot be saved: " + path)
			return {}
		output.store_string(encoded)
		output.close()
		var file_sha := FileAccess.get_sha256(path)
		if file_sha != encoded.sha256_text() or FileAccess.get_file_as_string(path) != encoded:
			_fail("second replay sidecar full byte readback mismatch: " + path)
			return {}
		var parsed_document: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var parsed_rows := (parsed_document as Dictionary).get("rows", []) as Array
		if parsed_rows.size() != rows.size() or ReplayIdentity.canonical_sha256({"rows": parsed_rows}) != document.get("actual_rows_canonical_sha256"):
			_fail("second replay sidecar stored JSON canonical or row count mismatch: " + path)
			return {}
		parts.append({"path": path, "part": part, "row_start_inclusive": start, "row_end_exclusive": next, "row_count": rows.size(), "encoded_bytes": encoded.to_utf8_buffer().size(), "maximum_report_bytes": MAX_REPORT_BYTES, "file_sha256": file_sha, "actual_document_canonical_sha256": ReplayIdentity.canonical_sha256(parsed_document), "actual_rows_canonical_sha256": document.get("actual_rows_canonical_sha256"), "canonical_hash_scope": "actual_saved_JSON_parse_string_number_domain", "full_byte_readback_verified": true})
		start = next
		part += 1
	return {"schema": "V076NaturalSecondReplayEvidenceArrayReferenceV1", "field": field, "row_count": all_rows.size(), "complete_original_array": true, "parts": parts}


func _replay_full_pointer_payload() -> Dictionary:
	var encoded := JSON.stringify(_json_safe(_input_trace))
	var bytes := encoded.to_utf8_buffer()
	var compressed := bytes.compress(FileAccess.COMPRESSION_ZSTD)
	var physical_hash := HashingContext.new()
	physical_hash.start(HashingContext.HASH_SHA256)
	physical_hash.update(compressed)
	var compressed_sha := physical_hash.finish().hex_encode()
	var decoded := compressed.decompress(bytes.size(), FileAccess.COMPRESSION_ZSTD)
	if decoded != bytes:
		_fail("inline complete second replay pointer data failed lossless byte roundtrip")
		return {}
	var parsed: Variant = JSON.parse_string(decoded.get_string_from_utf8())
	if not parsed is Array or (parsed as Array).size() != _input_trace.size():
		_fail("inline complete second replay pointer data failed JSON row roundtrip")
		return {}
	return {"schema": "V076CompleteInlinePointerTraceZstdV1", "encoding": "zstd_base64_utf8_json", "uncompressed_utf8_bytes": bytes.size(), "compressed_bytes": compressed.size(), "compressed_sha256": compressed_sha, "row_count": _input_trace.size(), "uncompressed_utf8_sha256": encoded.sha256_text(), "stored_JSON_rows_canonical_sha256": ReplayIdentity.canonical_sha256({"rows": parsed}), "payload": Marshalls.raw_to_base64(compressed), "complete_original_array": true, "full_decoded_byte_readback_verified": true}


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	if not _capture_root.is_empty():
		_replay_archive_test_state(int(_replay_current_identity.get("attempt", 0)), "final_or_failure_current_test_state")
	var references: Dictionary = {}
	if not _capture_root.is_empty():
		var arrays := {"actual_test_owned_evidence": _replay_archived_rows, "actual_purchases": _replay_all_purchases, "actual_owner_private_card_lifecycle": _replay_all_lifecycle, "actual_progress_disk_readbacks": _replay_progress_rows, "actual_application_receipts": _loop_receipts, "actual_public_resolution_receipts": _loop_resolutions, "actual_accepted_plays": _loop_plays}
		for field in arrays:
			var ref := _replay_write_sidecars(str(field), arrays[field] as Array)
			if ref.is_empty():
				_chapter_status = "FAIL"
				break
			references[field] = ref
	var manifest := {"schema": "V076NaturalSecondChapterReplayCaptureV1", "status": _chapter_status, "chapter_id": SECOND_ID, "main_scene": MAIN_SCENE, "scope": "two_whole_current_commodity_warehouse_paid_goals_normal_retry_actual_warehouse_continue_disk_unlock3_and_standard_newrun", "evidence_class": "PRODUCTION_MAIN_SECOND_CHAPTER_REAL_GOAL_REPLAY_NORMAL_POINTER_AUTOMATION", "window_size": _chapter_visual_size, "process_id": OS.get_process_id(), "actual_execution": _replay_execution, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_wall_seconds": 600, "maximum_phase_seconds": 90, "maximum_nonempty_batches_per_goal": _replay_maximum_per_goal, "maximum_nonempty_goal_batches_total": 2 * _replay_maximum_per_goal, "resolved_nonempty_goal_batches_total": _replay_batches_total, "post_goal_warehouse_world_batch_cap": WAREHOUSE_BATCH_CAP, "post_goal_warehouse_scope": "existing second-world Continue; optional extra-production batch and at most original world batch12; not a third goal or extra per-goal allowance", "actual_post_goal_world_batch": _replay_post_goal_world_batch, "actual_post_goal_warehouse_nonempty_batches": _replay_post_goal_nonempty_batches, "attempts": _chapter_attempts, "actual_full_native_completions": _replay_full_completions, "retry_genesis_verified": _replay_retry_verified, "natural_goal_replay_verified": _replay_goal_verified, "standard_mode_reset_verified": _replay_standard_verified, "prerequisite_actual_loaded_progress_summary": _replay_progress_summary(_replay_initial_progress), "saved_progress_after_goal_summary": _replay_progress_summary(_chapter_first_progress), "fresh_main_reloads": _chapter_reloads, "actual_third_chapter_unlock": _replay_third_unlock, "free_new_run_evidence": _replay_free_start, "actual_warehouse_continue": _warehouse_continue_proof, "actual_warehouse_exit": _warehouse_exit_proof, "warehouse_basic_buffer_verified": _warehouse_basic_verified, "warehouse_visible_label_verified": _warehouse_visible_label_verified, "timeline": _chapter_timeline, "auxiliary_arrays_externalized": true, "auxiliary_sidecars": references, "auxiliary_sidecar_policy": "complete original witness rows, ordered lossless parts; every file <=192KiB and stored JSON-domain canonical/byte readback verified; two full native completions and all pointer rows remain inline", "normal_pointer_input_trace": _input_trace, "small_viewport_stills": _chapter_stills, "maximum_report_bytes": MAX_REPORT_BYTES, "maximum_PNG_count": 4, "natural_gameplay_automation": true, "normal_pointer_navigation_automation": true, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "OS_input_count": 0, "video_count": 0, "human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false, "failures": _failures, "limitations": ["current commodity/sale/warehouse candidate path is inherited; plain slot-GDP helper is not used", "fixed-seed native receipt/card IDs can repeat across distinct worlds; actual instances/event slices distinguish replays", "stock/warehouse continuation witnesses are not a counterfactual or pressure-coverage claim", "static PNG and automation are not FPS, human fun, release or production acceptance"]}
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		var full_pointer := _replay_full_pointer_payload()
		var readable: Array[Dictionary] = []
		for row in _input_trace:
			readable.append({"purpose": row.get("purpose"), "route": row.get("route"), "mouse_down": row.get("mouse_down"), "mouse_up": row.get("mouse_up"), "pressed": row.get("pressed"), "ok": row.get("ok"), "wall_msec": row.get("wall_msec"), "full_inline_row_index": readable.size()})
		manifest["normal_pointer_input_trace"] = readable
		manifest["complete_pointer_trace_inline"] = full_pointer
		manifest["pointer_trace_encoding_reason"] = "complete raw inline trace exceeded unchanged main-report cap; every detail remains in byte-roundtrip-verified inline compressed payload"
		encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if not _failures.is_empty():
		_chapter_status = "FAIL"
		manifest["status"] = _chapter_status
		encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("complete second replay main report exceeds unchanged 192 KiB cap")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite second replay manifest")
			_chapter_status = "FAIL"
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("second replay manifest cannot be saved")
				_chapter_status = "FAIL"
			else:
				file.store_string(encoded)
				file.close()
				if FileAccess.get_sha256(path) != encoded.sha256_text() or FileAccess.get_file_as_string(path) != encoded:
					_fail("second replay manifest full byte readback mismatch")
					_chapter_status = "FAIL"
				if manifest.has("complete_pointer_trace_inline"):
					var stored := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
					var payload := stored.get("complete_pointer_trace_inline", {}) as Dictionary
					var packed_bytes := Marshalls.base64_to_raw(str(payload.get("payload", "")))
					var decoded := packed_bytes.decompress(int(payload.get("uncompressed_utf8_bytes", 0)), FileAccess.COMPRESSION_ZSTD)
					var physical_hash := HashingContext.new()
					physical_hash.start(HashingContext.HASH_SHA256)
					physical_hash.update(packed_bytes)
					var parsed_rows: Variant = JSON.parse_string(decoded.get_string_from_utf8())
					if physical_hash.finish().hex_encode() != str(payload.get("compressed_sha256", "")) or decoded.get_string_from_utf8().sha256_text() != str(payload.get("uncompressed_utf8_sha256", "")) or not parsed_rows is Array or (parsed_rows as Array).size() != int(payload.get("row_count", -1)) or ReplayIdentity.canonical_sha256({"rows": parsed_rows}) != str(payload.get("stored_JSON_rows_canonical_sha256", "")):
						_fail("actual stored inline pointer decode/physical SHA/canonical/row readback mismatch")
						_chapter_status = "FAIL"
	print("V076_NATURAL_SECOND_REPLAY|status=%s|passed=%d|checks=%d|failures=%d|whole_goals=%d|goal_nonempty_batches=%d|retry=%s|goal_replay=%s|standard_reset=%s|bytes=%d|root=%s" % [_chapter_status, _chapter_passed_checks, _chapter_checks, _failures.size(), _replay_full_completions.size(), _replay_batches_total, str(_replay_retry_verified), str(_replay_goal_verified), str(_replay_standard_verified), encoded.to_utf8_buffer().size(), _capture_root])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)
