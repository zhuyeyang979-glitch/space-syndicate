extends "res://tests/v076_natural_standard_native_goods_slice_capture_r8.gd"

# Isolated actual formal Main economy section IO; NOT whole-run Save/Continue.
# Preserve exact R8 driver, rules, terminal/menu restart, 90s/600s and five original artifact caps.
const NS_PARENT_PATH := "tests/v076_natural_standard_native_goods_slice_capture_r8.gd"
const NS_PARENT_SHA := "E86B30B7AB800F6D348F4CEBDE1AAFD344BE12A0CF5293090091F99999CCAA71"
const NS_CODEC = preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const NS_STORE = preload("res://scripts/v076/economy/v076_native_commodity_section_file_store.gd")
const NS_SCENE_PATH := "res://scenes/runtime/V076NativeCommoditySectionSaveCandidate.tscn"
const NS_MODULE_PATHS := [
    "scripts/v076/economy/v076_native_commodity_save_section_candidate.gd",
    "scripts/v076/economy/v076_native_commodity_section_file_store.gd",
    "scripts/v076/economy/v076_native_commodity_section_save_owner.gd",
    "scenes/runtime/V076NativeCommoditySectionSaveCandidate.tscn",
    "scripts/v076/simulation/v076_authority_state_codec.gd",
]
var _ns_attempted := false
var _ns_pass := false
var _ns_proof: Dictionary = {}
var _ns_module_gates: Array[Dictionary] = []
var _ns_source_fp := ""
var _ns_config_ref: Dictionary = {}

func _sn_source_gate(stage: String) -> bool:
    var parent_rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(_sn_bindings_path))
    if not parent_rows is Array or (parent_rows as Array).size() != 108:
        return _goods_fail("original R8 strict108 source contract required")
    var bound_parent := false
    var bound_r3 := false
    for row in parent_rows as Array:
        if row is Dictionary:
            bound_parent = bound_parent or (row.get("path") == NS_PARENT_PATH and row.get("sha256") == NS_PARENT_SHA)
            bound_r3 = bound_r3 or (row.get("path") == R4_PARENT_PATH and row.get("sha256") == R4_PARENT_SHA)
    if not bound_parent or not bound_r3:
        return _goods_fail("original exact R8/R3 parent hashes missing")
    # R3's dynamic get_script().resource_path would point to this new leaf. Preserve
    # the original108 contract with its original R8 leaf, and separately verify this
    # actual new leaf and all module dependencies in the complete closure below.
    if not _ns_parent_gate(stage):
        return false
    return _ns_module_gate(stage, parent_rows as Array)

func _ns_module_gate(stage: String, parent_rows: Array) -> bool:
    var path: String = _loop_argument("--native-section-bindings-path", "").replace("\\", "/")
    var expected: String = _loop_argument("--native-section-bindings-sha256", "").to_upper()
    if not path.to_lower().begins_with("e:/spacesyndicatedata/development/") or expected.length() != 64 \
            or not FileAccess.file_exists(path) or FileAccess.get_sha256(path).to_upper() != expected:
        return _goods_fail("separate complete native module source closure file/SHA required")
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not parsed is Array:
        return _goods_fail("native module source closure must be an array")
    var required: Dictionary = {}
    for row in parent_rows:
        required[str(row.path)] = str(row.sha256).to_upper()
    var extras: Array = NS_MODULE_PATHS.duplicate()
    extras.append(str(get_script().resource_path).trim_prefix("res://"))
    for extra in extras:
        if not required.has(extra):
            required[extra] = ""
    if (parsed as Array).size() != required.size():
        return _goods_fail("native closure must contain exactly original108 plus new dependencies and actual leaf")
    var seen: Dictionary = {}
    var observed: Array[Dictionary] = []
    for value in parsed as Array:
        if not value is Dictionary or (value as Dictionary).size() != 2 \
                or typeof(value.get("path")) != TYPE_STRING or typeof(value.get("sha256")) != TYPE_STRING:
            return _goods_fail("native source row schema invalid")
        var relative: String = str(value.path)
        var sha: String = str(value.sha256).to_upper()
        if not required.has(relative) or seen.has(relative) or relative.contains("..") \
                or relative.contains(":") or sha.length() != 64:
            return _goods_fail("native source row path/duplicate/SHA invalid")
        if required[relative] != "" and required[relative] != sha:
            return _goods_fail("native closure disagrees with immutable parent108: " + relative)
        var actual: String = FileAccess.get_sha256("res://" + relative).to_upper()
        if actual != sha:
            return _goods_fail("native actual source SHA mismatch: " + relative)
        seen[relative] = true
        observed.append({"path": relative, "expected_sha256": sha, "actual_sha256": actual, "matched": true})
    _ns_source_fp = expected
    _ns_module_gates.append({"stage": stage, "count": observed.size(), "bindings_path": path,
        "bindings_sha256": expected, "actual_leaf": str(get_script().resource_path), "bindings": observed,
        "scope": "new module/driver closure; original108 source scope separately preserved"})
    return _chapter_expect(seen.size() == required.size(), "native complete module source closure matches actual files: " + stage)

func _sn_drive() -> bool:
    var original_pass: bool = await super._sn_drive()
    if not _ns_attempted:
        _goods_fail("no actual paid warehouse positive-stock boundary reached for Native section save")
    if not _ns_pass and _failures.is_empty():
        _goods_fail("isolated actual Main Native section save/restore did not pass")
    var passed: bool = original_pass and _ns_pass and _r8_terminal_pass and _r8_restart_pass and _failures.is_empty()
    print("MAIN_NATIVE_SECTION_SAVE|status=%s|section_only=true|wholeRunSave=false|normalContinue=false|terminal=%s|restart=%s" % ["PASS" if passed else "FAIL", _r8_terminal_pass, _r8_restart_pass])
    return passed

func _r8_record_warehouse(stage: String) -> void:
    super._r8_record_warehouse(stage)
    if _ns_attempted or not _sn_paid_built or stage != "actual_full_batch_warehouse_counterexample":
        return
    var view: Dictionary = _pressure_view()
    var available := 0
    for value in view.get("stocks", []) as Array:
        if value is Dictionary and value.get("facility_id") == _pressure_warehouse_id and value.get("product_id") == SN_PRODUCT:
            available += int(value.get("available_quanta", 0))
    if available <= 0:
        return # batch5/Core480 is genuinely empty; batch6/Core498 held750 in250.
    _ns_attempted = true
    _ns_pass = _ns_capture_and_compare(stage, available)

func _sn_write_artifact(name: String, value: Variant, limit: int = SN_FILE_LIMIT) -> Dictionary:
    if name == "own-readings.json" and value is Dictionary:
        var extended: Dictionary = (value as Dictionary).duplicate(true)
        extended["isolated_native_section_restore"] = {"attempted": _ns_attempted, "passed": _ns_pass,
            "proof": _ns_proof, "config_ref": _ns_config_ref, "module_source_gates": _ns_module_gates,
            "scope": "native_commodity_core_only", "whole_run_save": false, "normal_menu_continue": false,
            "outside_domains_not_saved": ["cash", "asset_reservations", "DBG", "track", "map", "combat", "kernel", "terminal", "AI"],
            "full_authority_rows_exported_to_ordinary_report": false}
        return super._sn_write_artifact(name, extended, limit)
    return super._sn_write_artifact(name, value, limit)

func _ns_capture_and_compare(stage: String, warehouse_available: int) -> bool:
    var original: RefCounted = _goods_core() as RefCounted
    var sid: String = str(_runtime.get("_v076_commodity_session"))
    var actor: String = str(_runtime.call("local_player_id"))
    var original_state: Dictionary = original.call("_state_dto") as Dictionary
    var original_inventory: Dictionary = (original.get("_inventory") as RefCounted).call("capture_state") as Dictionary
    var original_private: Dictionary = original.call("private_snapshot", sid, actor) as Dictionary
    var original_public: Dictionary = original.call("public_snapshot", sid) as Dictionary
    var original_external: PackedByteArray = _ns_outside_state_bytes()
    var issued_before: Dictionary = (original.get("_issued_checkpoint_fingerprints") as Dictionary).duplicate(true)
    var trusted_config: Dictionary = (original.get("_config") as RefCounted).call("to_dto") as Dictionary
    if not _ns_write_public_config(trusted_config):
        return false
    var packed: PackedScene = load(NS_SCENE_PATH) as PackedScene
    if not _chapter_expect(packed != null and is_instance_valid(_application), "actual Main Native section scene loads"):
        return false
    var saver: Node = packed.instantiate()
    _application.add_child(saver)
    var saved: Dictionary = saver.call("capture_and_save", original, sid, trusted_config, _ns_source_fp) as Dictionary
    if not _chapter_expect(_ns_result(saved, false), "actual populated original NativeCore saves through isolated section Scene attached to Main"):
        saver.free()
        return false
    var save_path: String = ProjectSettings.globalize_path(NS_STORE.SAVE_PATH).replace("\\", "/")
    var file_bytes: int = FileAccess.get_file_as_bytes(NS_STORE.SAVE_PATH).size()
    var file_sha: String = FileAccess.get_sha256(NS_STORE.SAVE_PATH)
    if not _chapter_expect(save_path.to_lower().begins_with("e:/spacesyndicatedata/profiles/") \
            and file_bytes > 0 and file_bytes <= NS_STORE.MAX_FILE_BYTES and file_sha.length() == 64,
            "authority-secret section persisted only in isolated E profile with exact file SHA"):
        saver.free()
        return false
    saver.free() # Read from file using different fresh Nodes and fresh Core objects.
    var loader_a: Node = packed.instantiate()
    var loader_b: Node = packed.instantiate()
    _application.add_child(loader_a)
    _application.add_child(loader_b)
    var restored_a: Dictionary = loader_a.call("restore_section", trusted_config, _ns_source_fp) as Dictionary
    var restored_b: Dictionary = loader_b.call("restore_section", trusted_config, _ns_source_fp) as Dictionary
    var a: RefCounted = loader_a.call("get_restored_core") as RefCounted
    var b: RefCounted = loader_b.call("get_restored_core") as RefCounted
    if not _chapter_expect(_ns_result(restored_a, true) and _ns_result(restored_b, true) and a != null and b != null \
            and a.get_instance_id() != b.get_instance_id() and a.get_instance_id() != original.get_instance_id() \
            and b.get_instance_id() != original.get_instance_id(), "file restores into two fresh scene/Core instances"):
        loader_a.free()
        loader_b.free()
        return false
    var section_a: Dictionary = a.call("export_save_section", sid) as Dictionary
    var section_b: Dictionary = b.call("export_save_section", sid) as Dictionary
    var section: Dictionary = section_a.get("section", {}) as Dictionary
    var full_equal: bool = section_a.get("accepted") == true and section_b.get("accepted") == true \
        and var_to_bytes(section_a) == var_to_bytes(section_b) \
        and var_to_bytes(section.get("state")) == var_to_bytes(original_state) and var_to_bytes(section.get("inventory")) == var_to_bytes(original_inventory)
    var private_a: Dictionary = a.call("private_snapshot", sid, actor) as Dictionary
    var private_b: Dictionary = b.call("private_snapshot", sid, actor) as Dictionary
    var public_a: Dictionary = a.call("public_snapshot", sid) as Dictionary
    var public_b: Dictionary = b.call("public_snapshot", sid) as Dictionary
    var semantic_equal: bool = section_a.get("fingerprint") == saved.get("core_wire_section_fingerprint") \
        and NS_CODEC.fingerprint(section) == saved.get("file_codec_section_fingerprint") \
        and restored_a.get("core_wire_section_fingerprint") == saved.get("core_wire_section_fingerprint") \
        and restored_b.get("file_codec_section_fingerprint") == saved.get("file_codec_section_fingerprint")
    var comparison_pass: bool = _chapter_expect(full_equal and semantic_equal,
        "complete ordered Native state/inventory/receipts/installations/locks/last-clock restore byte-content-equivalent")
    comparison_pass = _chapter_expect(private_a == original_private and private_b == original_private \
        and public_a == original_public and public_b == original_public and _ns_private_is_own(private_a, actor),
        "restored own DTO exact and public clock projection unchanged, no rival rows exposed") and comparison_pass
    var invalid_view: Dictionary = a.call("private_snapshot", sid, "player.native-section-no-such-owner") as Dictionary
    comparison_pass = _chapter_expect(invalid_view.get("accepted") == false and not invalid_view.has("stocks") \
        and not invalid_view.has("inventory"), "unknown viewer cannot read restored private economy") and comparison_pass
    # Advance only detached clones. Neither this call nor replay is sent to the active Owner/Core.
    var current_tick: int = int(original_state.get("current_tick", -1))
    var world_tick: int = int(original_state.get("world_tick", -1))
    var facts_revision: int = int(original_state.get("facts_revision", -1))
    var replay_a: Dictionary = a.call("advance_world", sid, current_tick, world_tick, facts_revision) as Dictionary
    var replay_b: Dictionary = b.call("advance_world", sid, current_tick, world_tick, facts_revision) as Dictionary
    var replay_equal: bool = replay_a.get("accepted") == true and replay_a.get("replayed") == true \
        and replay_a == replay_b and a.call("export_save_section", sid) == section_a \
        and b.call("export_save_section", sid) == section_b
    comparison_pass = _chapter_expect(replay_equal, "same-clock replay on restored clones adds no sales/transfers or inventory settlement") and comparison_pass
    var next_a: Dictionary = a.call("advance_world", sid, current_tick + 1, world_tick + 1, facts_revision) as Dictionary
    var next_b: Dictionary = b.call("advance_world", sid, current_tick + 1, world_tick + 1, facts_revision) as Dictionary
    var next_equal: bool = next_a.get("accepted") == true and next_a.get("replayed") == false \
        and next_a.get("advanced_world_ticks") == 1 and next_a == next_b \
        and a.call("export_save_section", sid) == b.call("export_save_section", sid)
    comparison_pass = _chapter_expect(next_equal, "two restored clones continue one economy tick identically under same frozen facts") and comparison_pass
    var issued_after: Dictionary = original.get("_issued_checkpoint_fingerprints") as Dictionary
    var issued_additions_only: bool = issued_after.size() >= issued_before.size() and issued_after.size() <= issued_before.size() + 1
    for key in issued_before:
        issued_additions_only = issued_additions_only and issued_after.get(key) == issued_before[key]
    var original_unchanged: bool = original.call("_state_dto") == original_state \
        and (original.get("_inventory") as RefCounted).call("capture_state") == original_inventory \
        and _ns_outside_state_bytes() == original_external and issued_additions_only
    comparison_pass = _chapter_expect(original_unchanged, "original financial/game state and time unchanged; documented issued-checkpoint cache may add one fingerprint") and comparison_pass
    comparison_pass = _chapter_expect(FileAccess.get_sha256(NS_STORE.SAVE_PATH) == file_sha \
        and FileAccess.get_file_as_bytes(NS_STORE.SAVE_PATH).size() == file_bytes,
        "restoration/replay/clone advancement do not overwrite the saved section") and comparison_pass
    _ns_proof = {"stage": stage, "batch": _loop_batch(), "saved_actual_Main_instance_id": _application.get_instance_id(),
        "original_core_instance_id": original.get_instance_id(), "restored_a_instance_id": a.get_instance_id(),
        "restored_b_instance_id": b.get_instance_id(), "session_id": sid, "world_tick": world_tick, "current_tick": current_tick,
        "warehouse_available_quanta": warehouse_available, "own_completed_gdp_milli": original_private.get("completed_gdp_milli"),
        "paid_warehouse_verified_by_original_R8_receipts": _sn_paid_built, "paid_asset_ledger_in_section": false,
        "full_state_inventory_equal": full_equal, "ordered_receipts_locks_and_rates_equal": full_equal,
        "own_and_public_projection_equal": private_a == original_private and public_a == original_public,
        "replay_exact_once": replay_equal, "next_tick_same_facts_equal": next_equal,
        "original_state_time_unchanged": original_unchanged, "capture_issued_cache_additions_only": issued_additions_only,
        "save_file_path": save_path, "save_file_bytes": file_bytes, "save_file_sha256": file_sha,
        "source_fingerprint": _ns_source_fp, "core_wire_section_fingerprint": saved.get("core_wire_section_fingerprint"),
        "file_codec_section_fingerprint": saved.get("file_codec_section_fingerprint"),
        "config_ref": _ns_config_ref, "own_counts": _ns_own_counts(original_private),
        "expected_state_semantic_fingerprint": NS_CODEC.fingerprint(original_state),
        "expected_inventory_semantic_fingerprint": NS_CODEC.fingerprint(original_inventory),
        "scope": "NativeCore section only; detached clone continuation, never whole-game resume",
        "whole_run_save": false, "normal_menu_Continue": false, "cross_process_readback": "separate Root reader pending"}
    loader_a.free()
    loader_b.free()
    return comparison_pass

func _ns_result(value: Dictionary, restored: bool) -> bool:
    return value.get("accepted") == true and value.get("scope") == "native_commodity_core_only" \
        and value.get("privacy_scope") == "authority_secret" and value.get("whole_run_resume") == false \
        and value.get("save_continue_enabled") == false and value.get("restored_core_replaced") == restored \
        and value.get("source_fingerprint") == _ns_source_fp

func _ns_write_public_config(config: Dictionary) -> bool:
    var serialized: Dictionary = NS_CODEC.serialize(config)
    if not _chapter_expect(serialized.get("valid") == true, "original Core configuration is public pure canonical authority data"):
        return false
    var text: String = str(serialized.get("serialized", ""))
    var bytes: PackedByteArray = text.to_utf8_buffer()
    var path: String = _capture_root.path_join("native-section-config.json")
    if not _chapter_expect(not bytes.is_empty() and bytes.size() <= 16384 and not FileAccess.file_exists(path),
        "one new public configuration artifact bounded16KiB, no overwrite"):
        return false
    var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return _goods_fail("Native public configuration E artifact write unavailable")
    file.store_buffer(bytes)
    file.close()
    var reread: PackedByteArray = FileAccess.get_file_as_bytes(path)
    var decoded: Dictionary = NS_CODEC.deserialize(reread.get_string_from_utf8(), str(serialized.get("sha256")))
    var equal: bool = reread == bytes and decoded.get("valid") == true and decoded.get("value") == config
    _ns_config_ref = {"path": path, "bytes": bytes.size(), "sha256": FileAccess.get_sha256(path),
        "codec_semantic_fingerprint": serialized.get("sha256"), "complete_readback_equal": equal,
        "contains_private_core_state": false, "artifact_lane": "isolated module config; original R8 five-file caps unchanged"}
    return _chapter_expect(equal, "public profile config byte-exact E reread and canonical typed decode")

func _ns_outside_state_bytes() -> PackedByteArray:
    # In-memory equality only. No outside-domain/private rows enter the report/file.
    var cash_states: Dictionary = {}
    var deck_states: Dictionary = {}
    for actor in _runtime.get("_player_ids") as Array:
        var cash: RefCounted = (_runtime.get("_cash_by_player") as Dictionary).get(actor) as RefCounted
        var deck: RefCounted = (_runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted
        if cash == null or deck == null:
            _goods_fail("actual outside-domain participants missing during immutable capture comparison")
            return PackedByteArray()
        cash_states[actor] = cash.call("capture_checkpoint_v1")
        deck_states[actor] = deck.call("to_save_state")
        if (deck_states[actor] as Dictionary).is_empty():
            _goods_fail("actual DBG snapshot unavailable during immutable capture comparison")
            return PackedByteArray()
    var track: RefCounted = _runtime.get("_track_core") as RefCounted
    if track == null:
        _goods_fail("actual track missing during immutable capture comparison")
        return PackedByteArray()
    return var_to_bytes({"phase": _runtime.get("_phase"), "batch": _runtime.get("_batch_number"),
        "asset_state": _runtime.get("_asset_state"), "asset_balances": _runtime.get("_asset_balances"),
        "facility_state": _runtime.get("_facility_state"), "world_tick": _runtime.get("_v076_commodity_world_tick"),
        "cash_states": cash_states, "DBG_states": deck_states, "track_state": track.call("save_state_v1"),
        "local_receipt_count": _loop_receipts.size()})

func _ns_private_is_own(view: Dictionary, actor: String) -> bool:
    if view.get("accepted") != true or view.get("owner_id") != actor:
        return false
    for field in ["installations", "stocks", "warehouse_buffers", "warehouse_rates", "transfer_receipts"]:
        for row in view.get(field, []) as Array:
            if not row is Dictionary or row.get("owner_id") != actor:
                return false
    for row in view.get("sale_receipts", []) as Array:
        if not row is Dictionary or row.get("seller_owner_id") != actor \
                or row.has("buyer_owner_id") or row.has("demand_facility_id") or row.has("route_id"):
            return false
    return true

func _ns_own_counts(view: Dictionary) -> Dictionary:
    var result: Dictionary = {}
    for field in ["installations", "stocks", "warehouse_buffers", "warehouse_rates", "transfer_receipts", "sale_receipts", "locks"]:
        result[field] = (view.get(field, []) as Array).size()
    return result

func _ns_parent_gate(stage: String) -> bool:
    if not _sn_epoch.begins_with("standard-native-") or not _sn_bindings_path.to_lower().begins_with("e:/spacesyndicatedata/development/") or _sn_bindings_sha.length() != 64:
        return _goods_fail("fresh standard-native epoch/exact E bindings SHA required; no old1172/warehouse pins")
    if not FileAccess.file_exists(_sn_bindings_path) or FileAccess.get_sha256(_sn_bindings_path).to_upper() != _sn_bindings_sha:
        return _goods_fail("actual new bindings file absent/SHA mismatch")
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_sn_bindings_path))
    if not data is Array or (data as Array).size() < 107:
        return _goods_fail("full current production plus six parents and this leaf bindings required")
    var seen: Dictionary = {}
    var observed: Array[Dictionary] = []
    var mismatches: Array[String] = []
    for value in data as Array:
        if not value is Dictionary:
            return _goods_fail("binding row must be closed path/sha256 dictionary")
        var row: Dictionary = value as Dictionary
        if row.size() != 2 or typeof(row.get("path")) != TYPE_STRING or typeof(row.get("sha256")) != TYPE_STRING:
            return _goods_fail("binding row schema invalid")
        var relative: String = str(row.path).trim_prefix("res://")
        var expected: String = str(row.sha256).to_upper()
        if relative.is_empty() or relative.contains("..") or relative.contains(":") or seen.has(relative) or expected.length() != 64:
            return _goods_fail("binding path/duplicate/SHA invalid")
        var actual: String = FileAccess.get_sha256("res://" + relative).to_upper()
        seen[relative] = true
        observed.append({"path": relative, "expected_sha256": expected, "actual_sha256": actual, "matched": actual == expected})
        if actual != expected:
            mismatches.append(relative)
    var self_path: String = NS_PARENT_PATH
    for required in SN_PARENTS + ["scenes/main.tscn", self_path,
            "scripts/v075_runtime/v075_application_flow.gd", "scripts/v075_runtime/v075_runtime_owner.gd",
            "scripts/v076/economy/v076_standard_commodity_candidate_contract.gd",
            "scripts/v076/economy/v076_commodity_chain_candidate_profile.gd",
            "scripts/v076/economy/v076_commodity_runtime_core.gd",
            "scripts/ui/v075/v075_sample_game_screen.gd", "scripts/ui/v076/v076_candidate_commodity_player_text.gd", "scenes/ui/v075/V075SampleGameScreen.tscn"]:
        if not seen.has(required):
            mismatches.append("missing_required:" + str(required))
    var report: Dictionary = {"schema": "V076StandardNativeSourceGateV1", "epoch": _sn_epoch, "stage": stage,
        "bindings_sha256": _sn_bindings_sha, "count": observed.size(), "self_path": self_path,
        "mismatches": mismatches, "bindings": observed}
    var reference: Dictionary = _sn_write_artifact("source-" + stage + ".json", report, 65536)
    _sn_source_refs.append(reference)
    return _chapter_expect(mismatches.is_empty() and bool(reference.get("readback_equal", false)), "new full source before/after bindings match actual leaf: " + stage)


