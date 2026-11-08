extends "res://tests/v076_natural_native_whole_run_save_close_candidate.gd"

var _reader_source_revision_proof: Dictionary = {}

# Fresh process: real Load GUI, live authority equality, original queued lock and
# one full sixth settlement. Never call _sn_drive: it would duplicate saved choices.
func _run() -> void:
    _wr_mode = "reader"
    if not await _wr_boot():
        await _wr_finish()
        return
    _sn_new_phase()
    if not _wr_read_capture_manifest():
        await _wr_finish()
        return
    if not _chapter_expect(_loop_phase() == "idle" and str(_runtime.get("_phase")) == "idle", "fresh inherited Main is idle before actual Load GUI"):
        await _wr_finish()
        return
    var file_proof: Dictionary = _wr_file_proof(_wr_operation)
    var wanted_file: Dictionary = _wr_expected.get("save_file", {}) as Dictionary
    if not _chapter_expect(file_proof.get("accepted") == true and file_proof.get("path") == wanted_file.get("path") and file_proof.get("sha256") == wanted_file.get("sha256"), "fresh process reads same original Task E save, without copying/resetting profile"):
        await _wr_finish()
        return
    var button: Button = _wr_button("LoadCandidateButton")
    if button == null or not _loop_control_live(button) or not await _loop_click(button, "whole_native_normal_LoadCandidateButton") or not await _wr_wait_operation("restored"):
        _goods_fail("actual fresh Load GUI could not restore")
        await _wr_finish()
        return
    if not _loop_bind_main():
        await _wr_finish()
        return
    if not await _reader_verify_original_setup_display():
        await _wr_finish()
        return
    if not await _sn_ready(_sn_phase_deadline):
        await _wr_finish()
        return
    _goods_core_instance = _goods_core().get_instance_id() if is_instance_valid(_goods_core()) else -1
    _goods_session = str(_runtime.get("_v076_commodity_session"))
    # Harness IDs identify actual restored own facts only; no gameplay state setter.
    _pressure_warehouse_id = str(_wr_expected.get("warehouse_id", ""))
    _goods_region = str(_wr_expected.get("warehouse_region_id", ""))
    var restored: Dictionary = _wr_projection()
    _wr_boundary = restored.duplicate(true)
    var current_operation: Dictionary = _wr_operation_snapshot()
    if not _wr_compare_own_projection(restored) or not _chapter_expect(current_operation.get("match_id") == _wr_expected.get("match_id") and int(current_operation.get("batch_index", -1)) == 6 and current_operation.get("source_fingerprint") == _wr_operation.get("source_fingerprint") and current_operation.get("save_file_fingerprint") == _wr_operation.get("save_file_fingerprint"), "actual GUI restored same match/batch/source/file identity"):
        await _wr_finish()
        return
    _wr_operation = current_operation
    if not _wr_live_against_saved("fresh_process_after_LoadGUI"):
        await _wr_finish()
        return
    # These are historical proof flags verified in Capture + matching imported
    # live Native state, not new purchase/claim attempts or gameplay injections.
    _sn_pair_passed = _wr_expected.get("historical_real_pair_passed") == true
    _sn_sale_passed = _wr_expected.get("historical_real_sale_passed") == true and _sn_matching_sales_exist()
    _sn_paid_built = _wr_expected.get("historical_real_paid_warehouse") == true and _wr_restored_warehouse_exists()
    _sn_refresh_required = bool(_wr_expected.get("saved_require_income", false))
    _r8_allow_terminal = true
    if not _chapter_expect(_sn_pair_passed and _sn_sale_passed and _sn_paid_built and _goods_batches.is_empty(), "paid/matching historical proof remains live; Reader has not replayed prior five batches"):
        await _wr_finish()
        return
    _sn_record("actual_fresh_process_restored_prelock_batch6")
    _r8_record_warehouse("actual_reader_prelock_stock")
    # Original pointer Lock -> full asset reservation -> original Speed4x -> full
    # batch -> original GDP refresh. No original actions are requeued.
    _sn_new_phase() # The resumed settlement is its own original bounded phase.
    if not await _goods_lock_and_resolve("restored_original_nonempty_batch6", _sn_refresh_required):
        await _wr_finish()
        return
    if not _chapter_expect(_goods_batches.size() == 1 and int(_goods_batches[0].get("batch", -1)) == 6 and (_goods_batches[0].get("full_ordered_receipt_pairing", {}) as Dictionary).get("complete") == true, "only resumed actual sixth full queue settles once in original order"):
        await _wr_finish()
        return
    _r8_record_warehouse("actual_reader_full_batch6")
    if str(_runtime.get("_phase")) != "settled" and not await _loop_wait_for_submission():
        await _wr_finish()
        return
    if str(_runtime.get("_phase")) != "settled":
        _goods_fail("same unchanged sixth macro did not reach expected full-round standard terminal; no extra batch/target override")
        await _wr_finish()
        return
    _wr_scope_pass = await _r8_terminal_and_restart()
    _wr_restart_scene = str(_application.scene_file_path) if is_instance_valid(_application) else ""
    _wr_scope_pass = _chapter_expect(_wr_scope_pass and _r8_terminal_pass and _r8_restart_pass and _wr_restart_scene == "res://scenes/main.tscn", "same resumed run reaches standard terminal and normal NewRun returns actual original Legacy Main") and _wr_scope_pass
    await _wr_finish()

func _wr_read_capture_manifest() -> bool:
    var path: String = _loop_argument("--whole-run-capture-manifest", "").replace("\\", "/")
    var sha: String = _loop_argument("--whole-run-capture-manifest-sha256", "").to_upper()
    if not path.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or not path.ends_with("/manifest.json") or sha.length() != 64 or not sha.is_valid_hex_number(false) or not FileAccess.file_exists(path) or FileAccess.get_sha256(path).to_upper() != sha:
        return _goods_fail("exact immutable original Capture E manifest path/SHA required")
    var file: FileAccess = FileAccess.open(path, FileAccess.READ)
    if file == null or file.get_length() < 1 or file.get_length() > SN_FILE_LIMIT:
        return _goods_fail("Capture manifest bounded read invalid")
    var bytes: PackedByteArray = file.get_buffer(file.get_length())
    file.close()
    var text: String = bytes.get_string_from_utf8()
    var data: Variant = JSON.parse_string(text)
    if text.to_utf8_buffer() != bytes or not data is Dictionary:
        return _goods_fail("Capture manifest full UTF8/schema invalid")
    var manifest: Dictionary = data as Dictionary
    if manifest.get("schema") != "V076WholeRunNaturalSaveResumeV1" or manifest.get("mode") != "capture" or manifest.get("status") != "PASS" or manifest.get("scope_PASS") != true or manifest.get("intentional_driver_stop_after_save") != true or int(manifest.get("actual_new_full_batches_this_process", -1)) != 5 or not _reader_capture_QA_equivalent(manifest) or manifest.get("terminal") == true:
        return _goods_fail("Capture did not prove scoped SaveClose after five prior batches with same QA closure")
    _wr_expected = (manifest.get("actual_save_expected_own_projection", {}) as Dictionary).duplicate(true)
    _wr_operation = (manifest.get("operation", {}) as Dictionary).duplicate(true)
    _wr_capture_pid = int(manifest.get("process_id", -1))
    _wr_capture_reference = {"path": path, "bytes": bytes.size(), "sha256": sha,
        "capture_process_id": _wr_capture_pid, "reader_process_id": OS.get_process_id(), "ordinary_evidence_raw_save_imported": false}
    _wr_capture_reference["receiver_only_QA_revision"] = _reader_source_revision_proof.duplicate(true)
    if not _chapter_expect(_wr_capture_pid > 0 and _wr_capture_pid != OS.get_process_id() and int(_wr_expected.get("saved_prior_batches", -1)) == 5 and int(_wr_expected.get("batch", -1)) == 6 and _wr_expected.get("human_unlocked") == true and _wr_operation.get("status") == "saved", "actual Reader process differs and Capture boundary is sixth batch before human lock"):
        return false
    return true

func _wr_compare_own_projection(actual: Dictionary) -> bool:
    var different: Array[String] = []
    for key in ["schema", "match_id", "session_id", "local_player_id", "phase", "human_unlocked", "all_AI_locked", "some_AI_queued", "warehouse_id", "warehouse_region_id", "own_queue_fingerprint", "own_native_fingerprint", "own_asset_fingerprint", "own_DBG_fingerprint"]:
        if actual.get(key) != _wr_expected.get(key):
            different.append(str(key))
    for key in ["batch", "world_tick", "runtime_current_tick", "own_queue_count", "warehouse_available_quanta", "warehouse_received_quanta", "warehouse_sold_quanta", "own_cash", "effective_multiplier"]:
        if int(actual.get(key, -1)) != int(_wr_expected.get(key, -2)):
            different.append(str(key))
    var GDP: Dictionary = actual.get("own_completed_GDP_milli", {}) as Dictionary
    var expected_GDP: Dictionary = _wr_expected.get("own_completed_GDP_milli", {}) as Dictionary
    if GDP.size() != expected_GDP.size():
        different.append("own_completed_GDP_keys")
    for key in expected_GDP:
        if int(GDP.get(key, -1)) != int(expected_GDP[key]):
            different.append("own_completed_GDP_value")
    _wr_comparisons.append({"stage": "own_visible_restore", "accepted": different.is_empty(), "different_own_fields": different,
        "batch": actual.get("batch"), "world_tick": actual.get("world_tick"), "warehouse_available_quanta": actual.get("warehouse_available_quanta"),
        "own_queue_count": actual.get("own_queue_count"), "own_fingerprint_fields_equal": different.is_empty(), "rival_details_exported": false})
    return _chapter_expect(different.is_empty() and int(actual.get("own_queue_count", 0)) > 0 and int(actual.get("warehouse_available_quanta", 0)) > 0, "actual imported own queue/stock/GDP/cash/assets/DBG and independent clocks match saved live boundary")

func _wr_restored_warehouse_exists() -> bool:
    for value in _loop_owned_facilities():
        var facility: Dictionary = value as Dictionary
        if facility.get("facility_id") == _pressure_warehouse_id and facility.get("facility_type") == "warehouse" and facility.get("region_id") == _goods_region:
            return true
    return false


# The player/runtime116 manifest and original .save are unchanged. Only this QA
# receiver differs from Capture317. Both immutable QA lists must close exactly;
# no production, Capture, parent, extra path or arbitrary old Reader can drift.
func _reader_capture_QA_equivalent(manifest: Dictionary) -> bool:
    if manifest.get("whole_QA_bindings_sha256") == _wr_closure_sha:
        return true
    var path: String = _loop_argument("--whole-run-capture-QA-path", "").replace("\\", "/")
    var digest: String = _loop_argument("--whole-run-capture-QA-sha256", "").to_upper()
    if digest != "9F51AC6B5446CF504D7499113D74DDC2E00BAABFF4A0F8B41808526348A0A3FF" or str(manifest.get("whole_QA_bindings_sha256", "")).to_upper() != digest:
        return false
    if not path.to_lower().begins_with("e:/spacesyndicatedata/development/") or not FileAccess.file_exists(path) or FileAccess.get_sha256(path).to_upper() != digest:
        return false
    var file: FileAccess = FileAccess.open(path, FileAccess.READ)
    if file == null or file.get_length() < 1 or file.get_length() > 131072:
        return false
    var bytes: PackedByteArray = file.get_buffer(file.get_length())
    file.close()
    var text: String = bytes.get_string_from_utf8()
    var parsed: Variant = JSON.parse_string(text)
    if text.to_utf8_buffer() != bytes or not parsed is Array or parsed.size() != 141:
        return false
    var current: Dictionary = _wr_read_bindings(_wr_closure_path, _wr_closure_sha, 141)
    if current.get("accepted") != true:
        return false
    var index: Dictionary = current.index
    var seen: Dictionary = {}
    var changed: Array[String] = []
    for row in parsed:
        if not row is Dictionary or row.size() != 2 or typeof(row.get("path")) != TYPE_STRING or typeof(row.get("sha256")) != TYPE_STRING:
            return false
        var relative: String = row.path
        var old_sha: String = row.sha256.to_upper()
        if not index.has(relative) or seen.has(relative) or old_sha.length() != 64 or not old_sha.is_valid_hex_number(false):
            return false
        seen[relative] = true
        if old_sha != index[relative]:
            if relative != WR_READER_PATH or old_sha != "68A53C9A742512212C07DD7AB1EAA1511B9F7CCFA0ACBC24BB5C954CCB84BE82":
                return false
            changed.append(relative)
    if seen.size() != index.size() or changed != [WR_READER_PATH]:
        return false
    _reader_source_revision_proof = {
        "capture_QA_path": path, "capture_QA_sha256": digest,
        "receiver_QA_sha256": _wr_closure_sha, "count": 141,
        "unchanged_other_paths": 140, "changed_only": changed,
        "receiver_actual_sha256": index[WR_READER_PATH],
        "player_runtime_source_fingerprint_unchanged": true,
        "authority_or_Capture_driver_changes": false,
    }
    return true

# Restore publishes its own complete snapshot. It intentionally does not replay
# a new-game receipt or fake Loading.first_playable telemetry. Keep the original
# readiness gate for terminal/NewRun and check real restored gates here.
func _sn_ready(deadline: int, control_name: String = "") -> bool:
    var operation: Dictionary = _wr_operation_snapshot()
    if operation.get("status") != "restored" or _application.scene_file_path != WR_MAIN_SCENE or str(_runtime.get("_v076_commodity_session")) != str(_wr_expected.get("session_id", "")) or str(_runtime.get("_match_id")) != str(_wr_expected.get("match_id", "")) or str(_runtime.get("_phase")) == "settled":
        return await super._sn_ready(deadline, control_name)
    var last: Dictionary = {}
    while Time.get_ticks_msec() < deadline and Time.get_ticks_msec() < _deadline_msec:
        if str(_runtime.get("_phase")) == "settled":
            return await super._sn_ready(deadline, control_name)
        operation = _wr_operation_snapshot()
        var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
        var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
        var loading: Control = _application.find_child("V075NewGameLoadingOverlay", true, false) as Control
        var timing: Dictionary = loading.call("debug_snapshot") as Dictionary if loading != null else {}
        var menu: Node = _application.get_node("CommercialMenuLifecycleApplicationFlowController")
        var coach: Control = _application.find_child("CoachRoot", true, false) as Control
        var control: Button = _visible_button(control_name) if not control_name.is_empty() else null
        var controls: bool = control_name.is_empty() or _loop_control_live(control)
        var identity: bool = operation.get("whole_run_resume") == true and operation.get("match_id") == _wr_expected.get("match_id") and int(operation.get("current_tick", -1)) == int(_wr_expected.get("runtime_current_tick", -2)) and operation.get("save_file_fingerprint") == _wr_operation.get("save_file_fingerprint") and operation.get("source_fingerprint") == _wr_operation.get("source_fingerprint")
        var ready: bool = pending.get("consumer_pending") != true and int(pending.get("buffered_input_count", 0)) == 0 and publication.get("pending") != true and not bool(_screen.get("_v076_publication_controls_pending"))
        var setup: Control = _screen.get_node_or_null("%StartOverlay") as Control
        var uncovered: bool = setup != null and not setup.is_visible_in_tree() and loading != null and not loading.is_visible_in_tree() and timing.get("active") == false and timing.get("presentation_fixture_active") == false and not bool(menu.call("is_menu_visible")) and (coach == null or not coach.is_visible_in_tree()) and _screen.is_visible_in_tree()
        last = {"phase": _loop_phase(), "batch": _loop_batch(), "identity": identity, "ready": ready, "uncovered": uncovered, "control_live": controls}
        if str(_runtime.get("_phase")) == "failed" or not str(pending.get("fault_reason", "")).is_empty() or not str(publication.get("fault_reason", "")).is_empty() or not str(timing.get("last_failure_reason", "")).is_empty():
            return _goods_fail("restored actual Main readiness fault:" + JSON.stringify(last))
        if identity and ready and uncovered and controls and _loop_phase() in ["submission", "resolving", "maintenance"]:
            return true
        await process_frame
    return _goods_fail("restored actual Main readiness expired:" + JSON.stringify(last))
# Read-only product gate: Load itself must have closed the original setup modal.
# The Reader never clicks it or repairs presentation on the product's behalf.
func _reader_verify_original_setup_display() -> bool:
    var overlay: Control = _screen.get_node_or_null("%StartOverlay") as Control
    var close: Button = _screen.get_node_or_null("%StartOverlayClose") as Button
    var hidden: bool = overlay != null and not overlay.visible and not overlay.is_visible_in_tree()
    _wr_comparisons.append({"stage": "restored_original_start_setup_display",
        "setup_hidden_by_product": hidden, "close_button_exists": close != null,
        "QA_closed_or_mutated_setup": false, "private_state_exported": false})
    return _chapter_expect(hidden and close != null,
        "actual Load product closes original setup display without a QA repair gesture")