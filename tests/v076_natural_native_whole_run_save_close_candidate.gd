extends "res://tests/v076_natural_standard_native_goods_slice_capture_r8.gd"

# E proposal: Root owns MCP promotion and guarded GUI runs. Inherits formal Main.
# Stop before sixth human lock is scoped SaveClose, not the parent R8 terminal PASS.
const WR_MAIN_SCENE := "res://scenes/candidates/V076NativeEconomicSaveMain.tscn"
const WR_PLAYER_MANIFEST := "res://data/v076/native_run_candidate_sources.json"
const WR_R8_PATH := "tests/v076_natural_standard_native_goods_slice_capture_r8.gd"
const WR_R8_SHA := "E86B30B7AB800F6D348F4CEBDE1AAFD344BE12A0CF5293090091F99999CCAA71"
const WR_CAPTURE_PATH := "tests/v076_natural_native_whole_run_save_close_candidate.gd"
const WR_READER_PATH := "tests/v076_natural_native_whole_run_restore_settlement_candidate.gd"
const WR_STORE := preload("res://scripts/v076/save/v076_native_run_file_store_candidate.gd")
const WR_SOURCE_GUARD := preload("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
var _wr_mode := "capture"
var _wr_closure_path := ""
var _wr_closure_sha := ""
var _wr_saved_stop := false
var _wr_scope_pass := false
var _wr_expected: Dictionary = {}
var _wr_operation: Dictionary = {}
var _wr_comparisons: Array[Dictionary] = []
var _wr_boundary: Dictionary = {}
var _wr_capture_reference: Dictionary = {}
var _wr_restart_scene := ""
var _wr_capture_pid := 0

func _run() -> void:
    _wr_mode = "capture"
    if not await _wr_boot():
        await _wr_finish()
        return
    _sn_new_phase()
    if not await _sn_start_normal_candidate() or not _sn_check_genesis():
        await _wr_finish()
        return
    _sn_record("actual_whole_candidate_genesis")
    var completed: bool = await _sn_drive()
    if completed:
        _goods_fail("capture must stop after actual save before sixth human lock")
    _wr_scope_pass = _wr_saved_stop and _failures.is_empty()
    await _wr_finish()

func _wr_boot() -> bool:
    _started_msec = Time.get_ticks_msec()
    _deadline_msec = _started_msec + 600000
    _loop_phase_budget_ms = 90000
    _loop_mode = "one_batch"
    _loop_strategy = "economy"
    _sn_player_text = _loop_argument("--standard-players", "6")
    _sn_seed_text = _loop_argument("--standard-seed", "900626764")
    if _sn_player_text != "6" or _sn_seed_text != "900626764":
        return _goods_fail("existing6p seed900626764 required; no target/seed search")
    _loop_players = 6
    _sn_seed = 900626764
    _loop_max_batches = clampi(int(_loop_argument("--loop-max-batches", "12")), 6, 12)
    _no_frame_readback = true
    _loop_save_still_images = false
    _accept_new_captures = false
    _goods_product = SN_PRODUCT
    _goods_color = "industry"
    _second_color = "industry"
    _pressure_with_warehouse = true
    _sn_menu_route = _loop_argument("--standard-menu-action", "new_run_commodity_candidate")
    _sn_epoch = _loop_argument("--standard-source-epoch", "")
    _sn_bindings_path = _loop_argument("--standard-source-bindings-path", "").replace("\\", "/")
    _sn_bindings_sha = _loop_argument("--standard-source-bindings-sha256", "").to_upper()
    _wr_closure_path = _loop_argument("--whole-run-source-bindings-path", "").replace("\\", "/")
    _wr_closure_sha = _loop_argument("--whole-run-source-bindings-sha256", "").to_upper()
    _capture_root = OS.get_environment("V076_STANDARD_NATIVE_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
    if _capture_root.is_empty():
        _capture_root = OS.get_environment("V076_LOOP_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
    var window: String = _loop_argument("--loop-window", "1280x800")
    if window == "1280x800":
        _chapter_visual_size = Vector2i(1280, 800)
    elif window == "1600x960":
        _chapter_visual_size = Vector2i(1600, 960)
    else:
        return _goods_fail("original1280x800/1600x960 only")
    if _loop_argument("--loop-wall-seconds", "600") != "600" or _loop_argument("--loop-phase-seconds", "90") != "90":
        return _goods_fail("unchanged90s phase600s global budgets required")
    if DisplayServer.get_name() == "headless" or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
        _capture_root = ""
        return _goods_fail("headed Hidden-capable guarded fresh E evidence required")
    if _sn_menu_route != "new_run_commodity_candidate":
        return _goods_fail("actual candidate commodity NewRun required")
    if FileAccess.file_exists(_capture_root.path_join("manifest.json")):
        _capture_root = ""
        return _goods_fail("refuse overwriting prior whole-run evidence")
    if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS] or not _sn_source_gate("before"):
        return false
    var userdata: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
    if not userdata.to_lower().begins_with("e:/spacesyndicatedata/profiles/"):
        return _goods_fail("same isolated Task E profile required; no profile copies")
    root.size = _chapter_visual_size
    root.content_scale_size = _chapter_visual_size
    var packed: PackedScene = load(WR_MAIN_SCENE) as PackedScene
    if packed == null:
        return _goods_fail("inherited formal candidate Main cannot load")
    _application = packed.instantiate()
    root.add_child(_application)
    current_scene = _application
    await _frames(12)
    if not _loop_bind_main() or _wr_controller() == null:
        return _goods_fail("candidate Main composition/controller absent")
    if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready"):
        return _goods_fail("real acquire/draw lifecycle absent")
    if not _flow.is_connected("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle):
        _flow.connect("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle)
    return _chapter_expect(_application.scene_file_path == WR_MAIN_SCENE, "candidate inherits primary Main, not independent fixture")

func _sn_source_gate(stage: String) -> bool:
    # Frozen108 identity and actual QA closure are distinct from player SourceFP.
    if not _sn_epoch.begins_with("standard-native-") or _sn_bindings_sha.length() != 64 or _wr_closure_sha.length() != 64:
        return _goods_fail("original108 and fresh whole closure SHAs required")
    var baseline: Dictionary = _wr_read_bindings(_sn_bindings_path, _sn_bindings_sha, 108)
    var closure: Dictionary = _wr_read_bindings(_wr_closure_path, _wr_closure_sha, -1)
    if baseline.get("accepted") != true or closure.get("accepted") != true:
        return _goods_fail("source gate invalid:" + str(baseline.get("reason", "")) + ":" + str(closure.get("reason", "")))
    var old_rows: Dictionary = baseline["index"]
    var rows: Dictionary = closure["index"]
    var missing: Array[String] = []
    if old_rows.get(WR_R8_PATH) != WR_R8_SHA or old_rows.get(R4_PARENT_PATH) != R4_PARENT_SHA:
        missing.append("exact_R8_R3_parent_identity")
    for path in old_rows:
        if rows.get(path) != old_rows[path]:
            missing.append("old108_subset:" + str(path))
    var self_path: String = str(get_script().resource_path).trim_prefix("res://")
    var required: Array = SN_PARENTS + [WR_R8_PATH, R4_PARENT_PATH, WR_CAPTURE_PATH, WR_READER_PATH,
        WR_MAIN_SCENE.trim_prefix("res://"), WR_PLAYER_MANIFEST.trim_prefix("res://"),
        "scenes/candidates/V076NativeRunSaveCandidate.tscn",
        "scripts/v076/save/v076_native_run_file_store_candidate.gd",
        "scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd",
        "scripts/v076/save/v076_native_economic_run_owner_candidate.gd",
        "scripts/v076/save/v076_native_economic_combat_save_candidate.gd",
        "scripts/v076/save/v076_native_run_save_candidate_controller.gd",
        "scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd",
        "tools/launch_native_save_candidate.ps1", "Launch Native Save Candidate.cmd", self_path]
    for path in required:
        if not rows.has(path):
            missing.append("missing_required:" + str(path))
    var player: Dictionary = WR_SOURCE_GUARD.inspect_manifest(WR_PLAYER_MANIFEST)
    if player.get("accepted") != true:
        missing.append("player_manifest:" + str(player.get("reason_code", "")))
    var player_rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(WR_PLAYER_MANIFEST))
    if not player_rows is Array:
        missing.append("player_manifest_not_array")
    else:
        for value in player_rows as Array:
            var row: Dictionary = value as Dictionary
            var path: String = str(row.get("path", ""))
            if path.begins_with("tests/"):
                missing.append("test_in_player_manifest:" + path)
            if rows.get(path) != str(row.get("sha256", "")).to_upper():
                missing.append("player_source_not_in_QA:" + path)
    var report: Dictionary = {"schema": "V076WholeRunNaturalSourceGateV1", "stage": stage,
        "old108_sha256": _sn_bindings_sha, "old108_count": old_rows.size(), "whole_QA_sha256": _wr_closure_sha,
        "whole_QA_count": rows.size(), "actual_leaf": self_path,
        "player_source_fingerprint": player.get("source_fingerprint", ""), "player_driver_independent": true,
        "original108_unchanged": missing.is_empty(), "mismatches": missing, "bindings": closure["observed"]}
    var reference: Dictionary = _sn_write_artifact("source-" + stage + ".json", report, 65536)
    _sn_source_refs.append(reference)
    return _chapter_expect(missing.is_empty() and reference.get("readback_equal") == true, "frozen108 and actual whole closure match: " + stage)

func _wr_read_bindings(path: String, expected_sha: String, expected_count: int) -> Dictionary:
    if not path.to_lower().begins_with("e:/spacesyndicatedata/development/") or expected_sha.length() != 64 or not expected_sha.is_valid_hex_number(false):
        return {"accepted": false, "reason": "binding_path_SHA_invalid"}
    if not FileAccess.file_exists(path) or FileAccess.get_sha256(path).to_upper() != expected_sha:
        return {"accepted": false, "reason": "binding_file_SHA_mismatch"}
    var file: FileAccess = FileAccess.open(path, FileAccess.READ)
    if file == null or file.get_length() < 1 or file.get_length() > 131072:
        return {"accepted": false, "reason": "binding_file_finite_cap"}
    var text: String = file.get_as_text()
    file.close()
    var data: Variant = JSON.parse_string(text)
    if not data is Array or (expected_count >= 0 and (data as Array).size() != expected_count) or (data as Array).size() > 256:
        return {"accepted": false, "reason": "binding_count_invalid"}
    var index: Dictionary = {}
    var observed: Array[Dictionary] = []
    for value in data as Array:
        if not value is Dictionary:
            return {"accepted": false, "reason": "binding_non_dictionary"}
        var row: Dictionary = value as Dictionary
        if row.size() != 2 or typeof(row.get("path")) != TYPE_STRING or typeof(row.get("sha256")) != TYPE_STRING:
            return {"accepted": false, "reason": "binding_closed_schema_invalid"}
        var relative: String = str(row["path"])
        var digest: String = str(row["sha256"]).to_upper()
        if relative.is_empty() or relative.begins_with("/") or relative.contains("..") or relative.contains(":") or relative.contains("\\") or index.has(relative) or digest.length() != 64 or not digest.is_valid_hex_number(false):
            return {"accepted": false, "reason": "binding_path_duplicate_or_SHA_invalid"}
        var actual: String = FileAccess.get_sha256("res://" + relative).to_upper()
        if actual != digest:
            return {"accepted": false, "reason": "actual_source_mismatch:" + relative}
        index[relative] = digest
        observed.append({"path": relative, "expected_sha256": digest, "actual_sha256": actual, "matched": true})
    return {"accepted": true, "index": index, "observed": observed}

func _goods_lock_and_resolve(purpose: String, require_income: bool) -> bool:
    if _wr_mode != "capture" or _loop_batch() != 6:
        return await super._goods_lock_and_resolve(purpose, require_income)
    if _wr_saved_stop:
        return _goods_fail("duplicate sixth-batch SaveClose hook")
    if not _chapter_expect(_sn_paid_built and _goods_batches.size() == 5 and _loop_phase() == "submission", "save follows actual five legal settled batches and paid warehouse"):
        return false
    if not await _wr_observe_prelock_stock_and_AI():
        return false
    _wr_boundary = _wr_projection()
    if not _chapter_expect(_wr_boundary.get("human_unlocked") == true and int(_wr_boundary.get("own_queue_count", 0)) > 0, "original sixth legal human queue remains unlocked before save"):
        return false
    var button: Button = _wr_button("SaveCandidateButton")
    if button == null or not _loop_control_live(button) or not await _loop_click(button, "whole_native_normal_SaveCandidateButton"):
        return _goods_fail("actual Save GUI pointer dispatch unavailable")
    if not await _wr_wait_operation("saved"):
        return false
    # Save can earn one further real Tick: expected is actual post-save state.
    _wr_expected = _wr_projection()
    _wr_operation = _wr_operation_snapshot()
    _wr_capture_pid = OS.get_process_id()
    var saved_file: Dictionary = _wr_file_proof(_wr_operation)
    if not _chapter_expect(saved_file.get("accepted") == true and _wr_expected.get("human_unlocked") == true and _loop_batch() == 6 and int(_wr_expected.get("warehouse_available_quanta", 0)) > 0, "saved real file preserves positive stock and unlocked sixth batch"):
        return false
    _wr_expected["save_file"] = saved_file
    _wr_expected["historical_real_pair_passed"] = _sn_pair_passed
    _wr_expected["historical_real_sale_passed"] = _sn_sale_passed
    _wr_expected["historical_real_paid_warehouse"] = _sn_paid_built
    _wr_expected["saved_prior_batches"] = _goods_batches.size()
    _wr_expected["saved_require_income"] = require_income
    _wr_expected["capture_process_id"] = _wr_capture_pid
    if not _wr_live_against_saved("after_save"):
        return false
    _r8_record_warehouse("actual_save_prelock_positive_stock")
    _wr_saved_stop = true
    # False intentionally stops only test strategy; gameplay state is not changed.
    return false

func _wr_observe_prelock_stock_and_AI() -> bool:
    if not _sn_remaining("whole_save_prelock_observation") or not await _pressure_wait_published():
        return false
    var start: int = int(_pressure_view().get("world_tick", -1))
    if not await _loop_set_speed("Speed1xButton", 1):
        return false
    var observed := false
    while _sn_remaining("whole_save_prelock_real_tick"):
        if _loop_phase() != "submission" or str(_runtime.get("_phase")) != "submission":
            return _goods_fail("phase changed before Save; no AI delay/phase override")
        var current: Dictionary = _wr_projection()
        if int(current.get("world_tick", -1)) > start and int(current.get("warehouse_available_quanta", 0)) > 0 and current.get("all_AI_locked") == true and current.get("some_AI_queued") == true and current.get("human_unlocked") == true:
            observed = true
            break
        await process_frame
    if not observed or not await _loop_set_speed("PauseButton", 0) or not await _sn_ready(_sn_phase_deadline):
        return false
    var paused: Dictionary = _wr_projection()
    return _chapter_expect(int(paused.get("world_tick", -1)) > start and int(paused.get("warehouse_available_quanta", 0)) > 0 and paused.get("all_AI_locked") == true and paused.get("human_unlocked") == true, "normal Speed1x earns stock; natural AI locks and human unlocked state retained")

func _wr_controller() -> Node:
    return _application.get_node_or_null("NativeRunSaveCandidate") if is_instance_valid(_application) else null

func _wr_button(name: String) -> Button:
    var controller: Node = _wr_controller()
    return controller.find_child(name, true, false) as Button if controller != null else null

func _wr_operation_snapshot() -> Dictionary:
    var controller: Node = _wr_controller()
    var value: Variant = controller.call("candidate_operation_snapshot") if controller != null and controller.has_method("candidate_operation_snapshot") else {}
    return value as Dictionary if value is Dictionary else {}

func _wr_wait_operation(wanted: String) -> bool:
    while _sn_remaining("whole_GUI_" + wanted):
        var operation: Dictionary = _wr_operation_snapshot()
        if operation.get("schema") != "V076NativeRunSaveOperationV1":
            return _goods_fail("operation read-only schema absent")
        if operation.get("status") == "failed":
            return _goods_fail("actual candidate GUI " + wanted + " failed:" + str(operation.get("reason_code", "")))
        if operation.get("status") == wanted:
            if not await _sn_ready(_sn_phase_deadline):
                return false
            var pause: Dictionary = _flow.call("candidate_pause_snapshot") as Dictionary
            return _chapter_expect(pause.get("save_paused") == true and int((_screen.get("_pacing_state") as Dictionary).get("effective_multiplier", -1)) == 0, "actual GUI finishes paused without timer/state injection:" + wanted)
        await process_frame
    return false

func _wr_projection() -> Dictionary:
    if not is_instance_valid(_runtime) or not is_instance_valid(_goods_core()):
        return {}
    var actor: String = str(_runtime.call("local_player_id"))
    var native: Dictionary = _goods_private(actor)
    var queued: Dictionary = _runtime.get("_queued_by_player") as Dictionary
    var locked: Dictionary = _runtime.get("_locked_by_player") as Dictionary
    var players: Array = _runtime.get("_player_ids") as Array
    var own_queue: Array = queued.get(actor, []) as Array
    var all_ai_locked := true
    var some_ai_queued := false
    # Nonlocal booleans are used solely for boundary QA, never choice/target strategy.
    for id_value in players:
        var id: String = str(id_value)
        if id == actor:
            continue
        all_ai_locked = all_ai_locked and bool(locked.get(id, false))
        some_ai_queued = some_ai_queued or not (queued.get(id, []) as Array).is_empty()
    var stock: int = 0
    var received: int = 0
    var sold: int = 0
    for value in native.get("stocks", []) as Array:
        var row: Dictionary = value as Dictionary
        if row.get("facility_id") == _pressure_warehouse_id and row.get("product_id") == SN_PRODUCT:
            stock += int(row.get("available_quanta", 0))
            received += int(row.get("received_quanta", 0))
            sold += int(row.get("sold_quanta", 0))
    var asset_player: Dictionary = ((_runtime.get("_asset_state") as Dictionary).get("players", {}) as Dictionary).get(actor, {}) as Dictionary
    var personal: Dictionary = ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
    var pace: Dictionary = _screen.get("_pacing_state") as Dictionary
    var kernel: Node = _flow.get("_v076_kernel") as Node
    return {"schema": "V076WholeRunOwnProjectionV1", "match_id": str(_runtime.get("_match_id")),
        "session_id": str(_runtime.get("_v076_commodity_session")), "local_player_id": actor,
        "batch": _loop_batch(), "phase": str(_runtime.get("_phase")), "world_tick": int(native.get("world_tick", -1)),
        "runtime_current_tick": int(kernel.call("current_tick")) if is_instance_valid(kernel) else -1, "human_unlocked": not bool(locked.get(actor, false)),
        "own_queue_count": own_queue.size(), "own_queue_fingerprint": _wr_variant_fp(own_queue),
        "all_AI_locked": all_ai_locked, "some_AI_queued": some_ai_queued, "AI_details_exported": false,
        "warehouse_id": _pressure_warehouse_id, "warehouse_region_id": _goods_region,
        "warehouse_available_quanta": stock, "warehouse_received_quanta": received, "warehouse_sold_quanta": sold,
        "own_native_fingerprint": _wr_variant_fp(native), "own_asset_fingerprint": _wr_variant_fp(asset_player),
        "own_DBG_fingerprint": _wr_variant_fp(personal), "own_cash": _goods_cash_remaining(actor),
        "own_completed_GDP_milli": (native.get("completed_gdp_milli", {}) as Dictionary).duplicate(true),
        "effective_multiplier": int(pace.get("effective_multiplier", -1))}

func _wr_variant_fp(value: Variant) -> String:
    var context := HashingContext.new()
    if context.start(HashingContext.HASH_SHA256) != OK or context.update(var_to_bytes(value)) != OK:
        return ""
    return context.finish().hex_encode()

func _wr_file_proof(operation: Dictionary) -> Dictionary:
    var path: String = ProjectSettings.globalize_path(WR_STORE.SAVE_PATH).replace("\\", "/")
    if not path.to_lower().begins_with("e:/spacesyndicatedata/profiles/") or not FileAccess.file_exists(path):
        return {"accepted": false, "reason": "Task_E_saved_file_absent"}
    var file: FileAccess = FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {"accepted": false, "reason": "saved_file_unreadable"}
    var count: int = file.get_length()
    file.close()
    var sha: String = FileAccess.get_sha256(path).to_lower()
    var accepted: bool = count > 0 and count <= WR_STORE.MAX_FILE_BYTES and count == int(operation.get("bytes", -1)) and sha == str(operation.get("save_file_fingerprint", "")).to_lower()
    return {"accepted": accepted, "path": path, "bytes": count, "sha256": sha,
        "bundle_fingerprint": operation.get("bundle_fingerprint", ""), "source_fingerprint": operation.get("source_fingerprint", ""),
        "authority_secret_file_content_exported": false}

func _wr_live_against_saved(stage: String) -> bool:
    var operation: Dictionary = _wr_operation_snapshot()
    var source: String = str(operation.get("source_fingerprint", ""))
    var store: RefCounted = WR_STORE.new()
    var read: Dictionary = store.call("candidate_read_run", source) as Dictionary
    if read.get("accepted") != true or not read.get("bundle") is Dictionary:
        return _goods_fail("bounded authority-only expected Store read failed:" + stage)
    var saved: Dictionary = read["bundle"]
    var core: Object = _goods_core()
    var issued_before: Dictionary = (core.get("_issued_checkpoint_fingerprints") as Dictionary).duplicate(true)
    var projection_before: Dictionary = _wr_projection()
    # QA capture only, not restore/gameplay mutation. Normal capture can issue
    # checkpoint capability-cache entries; record this nonfinancial side effect.
    var captured: Dictionary = _flow.call("candidate_capture_run", source) as Dictionary
    var issued_after: Dictionary = core.get("_issued_checkpoint_fingerprints") as Dictionary
    var only_cache_additions: bool = issued_after.size() >= issued_before.size() and issued_after.size() <= issued_before.size() + 1
    for key in issued_before:
        only_cache_additions = only_cache_additions and issued_after.get(key) == issued_before[key]
    if captured.get("accepted") != true or not captured.get("bundle") is Dictionary:
        return _goods_fail("paused actual-live capture rejected:" + str(captured.get("reason_code", "")))
    var live: Dictionary = captured["bundle"]
    var wanted_owner: Dictionary = saved.get("owner_state", {}) as Dictionary
    var actual_owner: Dictionary = live.get("owner_state", {}) as Dictionary
    var comparisons: Array[Dictionary] = []
    var different: Array[String] = []
    for key in wanted_owner:
        var equal: bool = actual_owner.has(key) and wanted_owner[key] == actual_owner[key]
        var byte_equal: bool = equal and var_to_bytes(wanted_owner[key]) == var_to_bytes(actual_owner[key])
        comparisons.append({"domain": str(key), "typed_equal": equal, "typed_bytes_equal": byte_equal,
            "saved_fingerprint": _wr_variant_fp(wanted_owner[key]), "live_fingerprint": _wr_variant_fp(actual_owner.get(key)),
            "saved_top_field_count": wanted_owner[key].size() if wanted_owner[key] is Dictionary or wanted_owner[key] is Array else 1,
            "live_top_field_count": actual_owner[key].size() if actual_owner.get(key) is Dictionary or actual_owner.get(key) is Array else 1})
        if not equal:
            different.append(str(key))
    var owner_equal: bool = wanted_owner.size() == 20 and wanted_owner == actual_owner and different.is_empty()
    var kernel_equal: bool = saved.get("kernel_snapshot") == live.get("kernel_snapshot") and saved.get("kernel_snapshot_sha256") == live.get("kernel_snapshot_sha256")
    var financial_unchanged: bool = projection_before == _wr_projection()
    var flow_expected: Dictionary = saved.get("flow_state", {}) as Dictionary
    var flow_actual: Dictionary = live.get("flow_state", {}) as Dictionary
    var flow_different: Array[String] = []
    for key in flow_expected:
        if not flow_actual.has(key) or flow_expected[key] != flow_actual[key]:
            flow_different.append(str(key))
    var proof: Dictionary = {"stage": stage, "accepted": owner_equal and kernel_equal and flow_expected == flow_actual and saved.get("genesis_parameters") == live.get("genesis_parameters") and financial_unchanged and only_cache_additions,
        "live_owner_all20_typed_equal": owner_equal, "live_kernel_typed_equal": kernel_equal,
        "live_owner_fingerprint": _wr_variant_fp(actual_owner), "saved_owner_fingerprint": _wr_variant_fp(wanted_owner),
        "live_kernel_fingerprint": _wr_variant_fp(live.get("kernel_snapshot")), "saved_kernel_fingerprint": _wr_variant_fp(saved.get("kernel_snapshot")),
        "domains": comparisons, "different_owner_domains": different,
        "flow_state_typed_equal": flow_expected == flow_actual, "different_flow_fields": flow_different,
        "genesis_parameters_equal": saved.get("genesis_parameters") == live.get("genesis_parameters"),
        "financial_time_own_queue_and_DBG_unchanged_by_QA_capture": financial_unchanged,
        "checkpoint_capability_cache_additions_only": only_cache_additions,
        "checkpoint_cache_count_before": issued_before.size(), "checkpoint_cache_count_after": issued_after.size(),
        "all_raw_authority_state_exported": false, "rival_private_ids_exported": false,
        "authority_expected_read_scope": "Store in memory only; no raw bundle in ordinary evidence"}
    _wr_comparisons.append(proof)
    return _chapter_expect(bool(proof["accepted"]), "paused live20 owner domains/kernel match saved state; no financial mutation:" + stage)

func _wr_finish() -> void:
    if _sn_finalizing:
        return
    _sn_finalizing = true
    var references: Dictionary = {}
    if not _capture_root.is_empty():
        if _sn_source_refs.size() == 1:
            _sn_source_gate("after")
        references["inputs"] = _sn_write_artifact("normal-inputs.json", _input_trace)
        references["receipts"] = _sn_write_artifact("local-receipts.json", _loop_receipts)
        var own: Dictionary = {"schema": "V076WholeRunNaturalOwnEvidenceV1", "mode": _wr_mode,
            "readings": _sn_readings, "actual_own_supply": _goods_supply, "actual_acquisitions": _goods_claims,
            "actual_warehouse_purchase": _second_purchase, "actual_effective_facility_choices": _sn_strategy_decisions,
            "actual_owner_private_lifecycle": _second_lifecycle, "actual_install_queues": _goods_queues,
            "actual_selection_proofs": _goods_selection_proofs, "actual_paid_resolution": _second_resolution_evidence,
            "actual_native_consumptions": _goods_native_consumes, "actual_GDP_lock_refresh": _goods_refresh_proof,
            "actual_batches_this_process": _goods_batches, "actual_plays": _loop_plays,
            "physical_samples": _pressure_samples, "warehouse_observations": _r8_warehouse_observations,
            "actual_old_terminal": _r8_old_terminal, "actual_new_legacy_genesis": _r8_new_genesis,
            "actual_live_saved_comparisons": _wr_comparisons}
        references["own_readings"] = _sn_write_artifact("own-readings.json", own)
        _wr_scope_pass = _wr_scope_pass and _failures.is_empty()
        var manifest: Dictionary = {"schema": "V076WholeRunNaturalSaveResumeV1", "mode": _wr_mode,
            "status": "PASS" if _wr_scope_pass else "FAIL", "scope_PASS": _wr_scope_pass,
            "scope": "realGUI_save_close_prelock" if _wr_mode == "capture" else "fresh_process_realGUI_restore_next_full_settlement",
            "source_epoch": _sn_epoch, "whole_QA_bindings_sha256": _wr_closure_sha, "source_before_after": _sn_source_refs,
            "process_id": OS.get_process_id(), "capture_reference": _wr_capture_reference,
            "operation": _wr_operation, "actual_save_expected_own_projection": _wr_expected,
            "pre_save_boundary": _wr_boundary, "actual_live_saved_comparisons": _wr_comparisons,
            "prior_saved_batches": 5 if _wr_mode == "reader" else _goods_batches.size(),
            "actual_new_full_batches_this_process": _goods_batches.size(), "normal_inputs_receipts_and_own_evidence": references,
            "intentional_driver_stop_after_save": _wr_saved_stop, "candidate_Main_path": WR_MAIN_SCENE,
            "terminal": _r8_terminal_pass, "normal_legacy_restart": _r8_restart_pass, "actual_restart_scene": _wr_restart_scene,
            "candidate_restart_retention_implemented": false, "wall_msec": Time.get_ticks_msec() - _started_msec,
            "checks": _chapter_checks, "passed_checks": _chapter_passed_checks,
            "phase_seconds": 90, "global_seconds": 600, "maximum_decoded_own_bytes": SN_TOTAL_LIMIT,
            "rival_raw_authority_exported": false, "runtime_state_injection_count": 0, "direct_gameplay_command_count": 0,
            "QA_paused_capture_calls": _wr_comparisons.size(), "QA_capture_checkpoint_cache_side_effect_declared": true,
            "frame_readback_count": 0, "FPS_acceptance": false, "visual_acceptance": false,
            "human_fun_proven": false, "warehouse_profit_proven": false, "full_commercial_candidate": false,
            "whole_run_cross_process_qualified": _wr_mode == "reader" and _wr_scope_pass,
            "limits": ["declared Native economic candidate only; not general campaign/combat save",
                "Capture five prior batches and Reader one resumed sixth batch are distinct actual processes",
                "paid acquisition proven in Capture; Reader does not invent another purchase",
                "normal NewRun returns original scenes/main.tscn Legacy default",
                "performance, visual, fun and commercial acceptance remain unproven"], "failures": _failures}
        var text: String = JSON.stringify(manifest)
        var bytes: PackedByteArray = text.to_utf8_buffer()
        if bytes.size() > SN_FILE_LIMIT or bytes.size() + _sn_artifact_bytes > SN_TOTAL_LIMIT:
            _goods_fail("whole manifest exceeds unchanged192KiB/1MiB cap")
            _wr_scope_pass = false
        else:
            var path: String = _capture_root.path_join("manifest.json")
            var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
            if file == null:
                _goods_fail("whole manifest E write failed")
                _wr_scope_pass = false
            else:
                file.store_buffer(bytes)
                file.close()
                if FileAccess.get_file_as_bytes(path) != bytes:
                    _goods_fail("whole manifest byte readback failed")
                    _wr_scope_pass = false
                print("WHOLE_NATIVE_MANIFEST|path=%s|sha256=%s|bytes=%d" % [path, FileAccess.get_sha256(path), bytes.size()])
    else:
        _wr_scope_pass = false
    print("WHOLE_NATIVE_SAVE_RESUME|mode=%s|status=%s|saved_stop=%s|new_batches=%d|terminal=%s|restart=%s|checks=%d|passed=%d|failures=%d|source_epoch=%s" % [_wr_mode, "PASS" if _wr_scope_pass and _failures.is_empty() else "FAIL", _wr_saved_stop, _goods_batches.size(), _r8_terminal_pass, _r8_restart_pass, _chapter_checks, _chapter_passed_checks, _failures.size(), _sn_epoch])
    await _frames(2)
    quit(0 if _wr_scope_pass and _failures.is_empty() else 1)

# R2 test-only lifetime adapter. A committed purchase can legitimately retire
# its original Control before the inherited R8 diagnostic call. Do not replay it.
# Variant is deliberately wider than the parent's Control; Root --check-only
# must qualify contravariant override support in the actual Godot4.7 engine.
func _r4_witness(stage: String, card: Variant, source: Dictionary) -> void:
    var safe: Control = card if is_instance_valid(card) else null
    super._r4_witness(stage, safe, source)
