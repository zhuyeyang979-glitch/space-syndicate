extends SceneTree
# Independent-process Native section readback. Does not implement game Continue.
const ModuleScene = preload("res://scenes/runtime/V076NativeCommoditySectionSaveCandidate.tscn")
const Codec = preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const Store = preload("res://scripts/v076/economy/v076_native_commodity_section_file_store.gd")
const WIRE = preload("res://scripts/v076/economy/v076_commodity_wire.gd")
var _checks := 0
var _failures: Array[String] = []
var _args: Dictionary = {}

func _init() -> void:
    call_deferred("_run")

func _arg(name: String) -> String:
    return str(_args.get(name, ""))

func _expect(condition: bool, description: String) -> bool:
    _checks += 1
    if not condition:
        _failures.append(description)
    return condition

func _run() -> void:
    for argument in OS.get_cmdline_user_args():
        var split_at: int = argument.find("=")
        if argument.begins_with("--native-section-") and split_at > 0:
            _args[argument.substr(0, split_at)] = argument.substr(split_at + 1)
    var output := _arg("--native-section-readback-output-root").replace("\\", "/")
    var config_path := _arg("--native-section-config-path").replace("\\", "/")
    var config_sha := _arg("--native-section-config-sha256")
    var source_path := _arg("--native-section-authority-bindings-path").replace("\\", "/")
    var source_sha := _arg("--native-section-authority-source-fingerprint")
    var section_fp := _arg("--native-section-expected-fingerprint")
    if not _expect(output.to_lower().begins_with("e:/spacesyndicatedata/evidence/") and not output.contains(".."), "E evidence output required") \
        or not _expect(config_path.to_lower().begins_with("e:/spacesyndicatedata/evidence/") and not config_path.contains("..") and config_sha.length() == 64, "bounded trusted configuration artifact required") \
        or not _expect(source_path.to_lower().begins_with("e:/spacesyndicatedata/development/") and not source_path.contains("..") and source_sha.length() == 64, "saved authority source vector required"):
        _finish(output, {})
        return
    if not _expect(FileAccess.get_sha256(config_path).to_upper() == config_sha.to_upper(), "actual trusted config SHA") \
        or not _expect(FileAccess.get_sha256(source_path).to_upper() == source_sha.to_upper(), "actual saved authority closure SHA"):
        _finish(output, {})
        return
    var bindings: Variant = JSON.parse_string(FileAccess.get_file_as_string(source_path))
    if not _expect(bindings is Array and bindings.size() == 114, "exact Main/module114 closure"):
        _finish(output, {})
        return
    var seen := {}
    var source_ok := true
    for value in bindings:
        if not value is Dictionary or value.size() != 2 or not value.get("path") is String or not value.get("sha256") is String:
            source_ok = false
            break
        var relative: String = value.path
        if relative.is_empty() or relative.contains("..") or relative.contains(":") or seen.has(relative) \
            or FileAccess.get_sha256("res://" + relative).to_upper() != str(value.sha256).to_upper():
            source_ok = false
            break
        seen[relative] = true
    if not _expect(source_ok, "saved Main/module114 bytes unchanged"):
        _finish(output, {})
        return
    var serialized := FileAccess.get_file_as_string(config_path)
    var decoded := Codec.deserialize(serialized, config_sha.to_lower())
    if not _expect(decoded.get("valid") == true and decoded.get("value") is Dictionary, "strict trusted config decode"):
        _finish(output, {})
        return
    var config: Dictionary = decoded.value
    var saved_bytes_before := FileAccess.get_file_as_bytes(Store.SAVE_PATH)
    var saved_sha_before := FileAccess.get_sha256(Store.SAVE_PATH)
    var module_a: Node = ModuleScene.instantiate()
    var module_b: Node = ModuleScene.instantiate()
    root.add_child(module_a)
    root.add_child(module_b)
    var restored_a: Dictionary = module_a.call("restore_section", config, source_sha)
    var restored_b: Dictionary = module_b.call("restore_section", config, source_sha)
    if not _expect(restored_a.get("accepted") == true and restored_b.get("accepted") == true, "two independent fresh modules import actual saved Native Core") \
        or not _expect(restored_a.get("whole_run_resume") == false and restored_a.get("save_continue_enabled") == false, "whole game Save/Continue remains unavailable"):
        _finish(output, {"restore_a": restored_a, "restore_b": restored_b})
        return
    var a: RefCounted = module_a.call("get_restored_core")
    var b: RefCounted = module_b.call("get_restored_core")
    _expect(a.get_instance_id() != b.get_instance_id(), "distinct fresh Core instances")
    var section_a: Dictionary = a.call("_state_dto")
    var sid: String = section_a.session_id
    var export_a: Dictionary = a.call("export_save_section", sid)
    var export_b: Dictionary = b.call("export_save_section", sid)
    _expect(export_a.get("accepted") == true and export_a.get("fingerprint") == section_fp, "actual file section matches prior Main snapshot commitment")
    _expect(var_to_bytes(export_a.get("section")) == var_to_bytes(export_b.get("section")), "complete Native state and inventory identical across new instances")
    var before_bytes := var_to_bytes(export_a.get("section"))
    var old_checkpoint := {"schema": "v076.commodity_isolated_checkpoint.v2", "session_id": sid,
        "config_fingerprint": export_a.section.config_fingerprint, "state": export_a.section.state, "inventory": export_a.section.inventory}
    var guard: Dictionary = a.call("restore_checkpoint", sid, old_checkpoint)
    _expect(guard.get("accepted") == false and guard.get("reason_code") == "checkpoint_not_issued_by_this_session_instance", "old rollback guard remains enforced after fresh import")
    var tick: int = section_a.current_tick
    var world: int = section_a.world_tick
    var revision: int = section_a.facts_revision
    var replay: Dictionary = a.call("advance_world", sid, tick, world, revision)
    _expect(replay.get("accepted") == true and replay.get("replayed") == true, "saved original world tick replays")
    _expect(var_to_bytes(a.call("export_save_section", sid).get("section")) == before_bytes, "replay does not change stock/GDP/receipts/locks")
    var next_a: Dictionary = a.call("advance_world", sid, tick + 1, world + 1, revision)
    var next_b: Dictionary = b.call("advance_world", sid, tick + 1, world + 1, revision)
    _expect(next_a.get("accepted") == true and next_b.get("accepted") == true and next_a.get("replayed") == false and next_b.get("replayed") == false and next_a.get("advanced_world_ticks") == 1 and next_b.get("advanced_world_ticks") == 1, "isolated next economic tick accepted once")
    _expect(var_to_bytes(next_a) == var_to_bytes(next_b), "next tick result and receipt ordering identical")
    _expect(var_to_bytes(a.call("export_save_section", sid).get("section")) == var_to_bytes(b.call("export_save_section", sid).get("section")), "next complete stock/GDP/remainder/receipt state identical")
    var advanced_a: Dictionary = a.call("export_save_section", sid).section.state
    var advanced_b: Dictionary = b.call("export_save_section", sid).section.state
    _expect(advanced_a.current_tick == tick + 1 and advanced_b.current_tick == tick + 1 and advanced_a.world_tick == world + 1 and advanced_b.world_tick == world + 1, "both restored clocks advance exactly one")
    var before_rejected_restore := var_to_bytes(a.call("export_save_section", sid).get("section"))
    var public: Dictionary = a.call("public_snapshot", sid)
    _expect(public.size() == 5 and public.get("reason_code") == "economy_public_clock_only" and not public.has("stocks") and not public.has("inventory"), "public view stays clock only")
    var wrong_source := source_sha.substr(0, 63) + ("0" if source_sha.right(1) != "0" else "1")
    var failed_source: Dictionary = module_a.call("restore_section", config, wrong_source)
    _expect(failed_source.get("accepted") == false and module_a.call("get_restored_core") == a, "failed source restore retains original module Core")
    _expect(var_to_bytes(a.call("export_save_section", sid).get("section")) == before_rejected_restore, "failed source import preserves complete Core state")
    var wrong_config := config.duplicate(true)
    wrong_config.gdp_window_ticks = int(wrong_config.gdp_window_ticks) + 1
    var failed_config: Dictionary = module_a.call("restore_section", wrong_config, source_sha)
    _expect(failed_config.get("accepted") == false and module_a.call("get_restored_core") == a, "failed config restore retains original module Core")
    _expect(var_to_bytes(a.call("export_save_section", sid).get("section")) == before_rejected_restore, "failed config import preserves complete Core state")
    var saved_unchanged: bool = FileAccess.get_sha256(Store.SAVE_PATH) == saved_sha_before and FileAccess.get_file_as_bytes(Store.SAVE_PATH) == saved_bytes_before
    _expect(saved_unchanged, "saved file exact bytes and SHA unchanged in independent process")
    var profile := ProjectSettings.globalize_path("user://").replace("\\", "/")
    _expect(profile.begins_with("E:/SpaceSyndicateData/profiles/"), "actual reopened profile on E")
    _finish(output, {"scope": "actual_Main_Native_section_independent_process_readback", "whole_run_resume": false,
        "save_continue_enabled": false, "external_cash_asset_DBG_domains_restored": false, "profile": profile,
        "world_tick": world, "saved_current_tick": tick, "two_fresh_core_instances": true,
        "source_closure_count": bindings.size(), "saved_file_mutated": not saved_unchanged, "saved_file_before_sha256": saved_sha_before, "saved_file_after_sha256": FileAccess.get_sha256(Store.SAVE_PATH), "performance_verified": false})

func _finish(output: String, evidence: Dictionary) -> void:
    var result := {"schema": "V076NativeSectionIndependentProcessReadbackV1",
        "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks,
        "failures": _failures, "evidence": evidence, "whole_run_resume": false}
    if output.to_lower().begins_with("e:/spacesyndicatedata/evidence/") and not output.contains(".."):
        var file := FileAccess.open(output.path_join("native-section-independent-process.json"), FileAccess.WRITE)
        if file != null:
            file.store_string(JSON.stringify(result))
            file.close()
        else:
            _failures.append("output unavailable")
    print("V076_NATIVE_SECTION_INDEPENDENT_PROCESS|status=%s|checks=%d|failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
    quit(0 if _failures.is_empty() else 1)
