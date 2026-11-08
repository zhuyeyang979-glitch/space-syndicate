extends SceneTree

const Candidate := preload("res://scripts/v076/save/v076_native_economic_combat_save_candidate.gd")
const CandidateScene := preload("res://scenes/candidates/V076EconomicCombatSaveCandidate.tscn")
const LegacyCodec := preload("res://scripts/v076/save/v076_candidate_legacy_authority_codec.gd")
const NativeCodec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const OldFixture := preload("res://scripts/tools/v075/v075_combat_runtime_owner_bench.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const Skill := preload("res://scripts/v075/monster/v075_monster_private_skill_core.gd")
const Asset := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
var _checks := 0
var _failures: Array[String] = []
var _fixture: Node
var _players: Array = ["player.alpha", "player.beta", "player.gamma"]

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    _fixture = OldFixture.new()
    var source := _fresh()
    for index in range(3):
        var receipt_id: String = "economic.receipt.%d" % index
        _expect(source.begin_public_receipt(receipt_id).get("accepted") == true, "original public receipt begins")
        _expect(source.complete_public_receipt(receipt_id, _asset(index), []).get("accepted") == true, "original public receipt completes")
        var plan: Dictionary = source.plan_autonomy([])
        _expect(plan.get("accepted") == true, "original empty autonomy plan is produced")
        var resolved: Dictionary = source.resolve_autonomy([])
        _expect(resolved.get("accepted") == true, "original empty autonomy plan commits once")
        _expect(source.begin_batch("batch.owner.%03d" % (index + 2), index + 1, _asset(index + 1), []).get("accepted") == true, "original later batch begins")
    _expect(source.get("_phase") == "batch_active", "saved current batch is genuine submission lifecycle")
    var before: Dictionary = source.candidate_capture_economic_state()
    _expect(before.get("accepted") == true, "full economic combat lifecycle captures")
    if before.get("accepted") != true:
        _finish()
        return
    var section: Dictionary = before["state"]
    var fp: String = before["section_fingerprint"]
    _expect((section["checkpoint_state"]["processed_autonomy_plans"] as Dictionary).size() == 3, "completed empty autonomy history is present")
    _expect((section["checkpoint_state"]["skill_state"]["atomic_receipt_ledger"] as Dictionary).size() == 3, "completed public atomic receipts are present")
    _expect(section["effect_counters"]["attempt_count"] == 3, "native effect attempt history is present")
    var original_section_bytes: PackedByteArray = var_to_bytes(section)
    _expect(LegacyCodec.validate(section).get("valid") == true, "candidate compatibility accepts original sealed authority contracts")
    _expect(NativeCodec.validate(section).get("valid") == false, "default Kernel codec still rejects legacy presentation metadata")
    _expect(LegacyCodec.fingerprint(section) == Wire.fingerprint(section), "compatibility fingerprints every original field without stripping saved data")
    _expect(var_to_bytes(section) == original_section_bytes, "validation view never changes original authority bytes")
    _expect(LegacyCodec.validate({"schema": "unknown.schema", "camera_reader_count": 0}).get("valid") == false, "no camera exception for an arbitrary schema or path")
    var outside_path: Dictionary = section.duplicate(true)
    outside_path["effect_counters"]["camera_reader_count"] = 0
    _expect(LegacyCodec.validate(outside_path).get("valid") == false, "camera exception does not escape the sealed topology path")
    var nonzero_camera: Dictionary = section.duplicate(true)
    nonzero_camera["checkpoint_state"]["topology_snapshot"]["camera_reader_count"] = 1
    _expect(LegacyCodec.validate(nonzero_camera).get("valid") == false, "nonzero camera reader guard rejects")
    _expect(var_to_bytes(section) == original_section_bytes, "negative validation views never mutate the saved original section")
    var receiver := _fresh()
    var imported: Dictionary = receiver.candidate_import_economic_state(section, fp)
    _expect(imported.get("accepted") == true, "fresh scene instance imports exact lifecycle")
    _expect(receiver.candidate_capture_economic_state().get("section_fingerprint") == fp, "cross-instance complete section matches")
    _expect(source.candidate_capture_economic_state().get("section_fingerprint") == fp, "capture and clone import never mutate source")
    var expected_error_cases := ["missing", "extra", "wrong_context", "wrong_fingerprint", "float", "ledger_missing", "private_atomic", "private_queue", "unknown_scope"]
    for kind in expected_error_cases:
        var invalid := section.duplicate(true)
        match kind:
            "missing": invalid["checkpoint_state"].erase("processed_autonomy_plans")
            "extra": invalid["checkpoint_state"]["unknown_authority"] = 1
            "wrong_context": invalid["checkpoint_state"]["lineage_id"] = "combat.other.context"
            "wrong_fingerprint": invalid["section_fingerprint"] = "0".repeat(64)
            "float": invalid["effect_counters"]["attempt_count"] = 3.0
            "ledger_missing": invalid["checkpoint_state"]["processed_autonomy_plans"] = {}
            "private_atomic":
                invalid["checkpoint_state"]["skill_state"]["atomic_transaction"] = {"inflight": true, "receipt_id": "private.inflight"}
                invalid["checkpoint_state"]["skill_state"]["atomic_receipt_ledger"]["private.inflight"] = "inflight"
                invalid["checkpoint_state"]["skill_state"] = Skill._reseal_state(invalid["checkpoint_state"]["skill_state"])
            "private_queue": invalid["checkpoint_state"]["skill_state"]["private_queue"] = ["unsupported.request"]
            "unknown_scope": invalid["scope"] = "whole_run"
        if kind != "wrong_fingerprint":
            _reseal(invalid)
        var fresh := _fresh()
        var fresh_before: String = fresh.candidate_capture_economic_state().get("section_fingerprint", "")
        var rejected: Dictionary = fresh.candidate_import_economic_state(invalid, invalid["section_fingerprint"])
        _expect(rejected.get("accepted") == false, "invalid import rejects " + kind)
        _expect(fresh.candidate_capture_economic_state().get("section_fingerprint") == fresh_before, "rejection changes no fresh authority " + kind)
        fresh.free()
    var imported_before: String = receiver.candidate_capture_economic_state().get("section_fingerprint", "")
    _expect(receiver.candidate_import_economic_state(section, fp).get("accepted") == false, "second import into committed candidate rejects")
    _expect(receiver.candidate_capture_economic_state().get("section_fingerprint") == imported_before, "second-import rejection changes no authority")
    var occupied := _fresh()
    _expect(occupied.plan_autonomy([]).get("accepted") == true, "occupied receiver plans its own lawful autonomy")
    _expect(occupied.resolve_autonomy([]).get("accepted") == true, "occupied receiver commits its own lawful autonomy")
    _expect(occupied.begin_batch("batch.owner.002", 1, _asset(1), []).get("accepted") == true, "occupied receiver naturally starts its next batch")
    var occupied_fp: String = occupied.candidate_capture_economic_state().get("section_fingerprint", "")
    _expect(occupied.candidate_import_economic_state(section, fp).get("accepted") == false, "receiver with real history rejects replacement")
    _expect(occupied.candidate_capture_economic_state().get("section_fingerprint") == occupied_fp, "occupied receiver remains untouched")
    _expect(source.plan_autonomy([]).get("accepted") == true and receiver.plan_autonomy([]).get("accepted") == true, "both restored lifecycle instances produce the next native autonomy plan")
    var source_result: Dictionary = source.resolve_autonomy([])
    var clone_result: Dictionary = receiver.resolve_autonomy([])
    _expect(source_result.get("accepted") == true and clone_result.get("accepted") == true, "next native economic lifecycle step executes in both instances")
    _expect(source.call("_checkpoint_state") == receiver.call("_checkpoint_state") and source.call("_candidate_effect_counters") == receiver.call("_candidate_effect_counters"), "continuation preserves complete native identity and counters")
    var source_replay: Dictionary = source.resolve_autonomy([])
    var clone_replay: Dictionary = receiver.resolve_autonomy([])
    _expect(source_replay.get("replayed") == true and clone_replay.get("replayed") == true, "same native autonomy repeats as exact-once replay")
    _expect(source.call("_checkpoint_state") == receiver.call("_checkpoint_state") and source.call("_candidate_effect_counters") == receiver.call("_candidate_effect_counters"), "replay history and native dedup remain identical")
    _expect(source.begin_batch("batch.owner.005", 4, _asset(4), []).get("accepted") == true and receiver.begin_batch("batch.owner.005", 4, _asset(4), []).get("accepted") == true, "both instances normally start the following batch")
    var continued_source: Dictionary = source.candidate_capture_economic_state()
    var continued_receiver: Dictionary = receiver.candidate_capture_economic_state()
    _expect(continued_source.get("accepted") == true and continued_receiver.get("accepted") == true and continued_source.get("section_fingerprint") == continued_receiver.get("section_fingerprint"), "continued safe-boundary captures preserve all dedup history")
    _expect(source.get("_effect_duplicate_commit_count") == 0 and receiver.get("_effect_duplicate_commit_count") == 0, "no duplicate authoritative commit")
    _expect(source.begin_public_receipt("economic.receipt.0").get("accepted") == false and receiver.begin_public_receipt("economic.receipt.0").get("accepted") == false, "completed public receipt cannot start again after import")
    # Original rollback is unchanged and cannot rollback a future checkpoint
    # into a new genesis receiver: import is a separate explicitly scoped API.
    var native_future: Dictionary = source.capture_checkpoint("candidate.original.rollback.guard")
    var rollback_fresh := _fresh()
    var rollback_before: Dictionary = rollback_fresh.presentation_authority_guard_snapshot()
    _expect(rollback_fresh.rollback_checkpoint(native_future).get("rolled_back") == false, "original future/prefix rollback guard still rejects fresh receiver")
    _expect(rollback_fresh.presentation_authority_guard_snapshot() == rollback_before, "original rollback rejection changes no authority")
    source.free()
    receiver.free()
    occupied.free()
    rollback_fresh.free()
    _finish()

func _fresh() -> Candidate:
    var owner: Candidate = CandidateScene.instantiate()
    root.add_child(owner)
    _expect(owner.initialize(_players, _fixture.call("_map_receipt")).get("accepted") == true, "candidate scene initializes through original public API")
    _expect(owner.begin_batch("batch.owner.001", 0, _asset(0), []).get("accepted") == true, "candidate scene receives original first batch")
    return owner

func _asset(index: int) -> Dictionary:
    return Asset.create_state("batch.owner.%03d" % (index + 1), _players, _players,
        {"player.alpha": _fixture.call("_all_six", 6), "player.beta": _fixture.call("_all_six", 6), "player.gamma": _fixture.call("_all_six", 6)}, {}, 0, 1000)

func _reseal(section: Dictionary) -> void:
    section.erase("section_fingerprint")
    section["section_fingerprint"] = Wire.fingerprint(section)

func _expect(condition: bool, description: String) -> void:
    _checks += 1
    if not condition:
        _failures.append(description)
        print("FAIL: " + description)

func _finish() -> void:
    if is_instance_valid(_fixture):
        _fixture.free()
    print("ECONOMIC_COMBAT_SAVE_COMPONENT_RESULT " + JSON.stringify({"checks": _checks,
        "passed": _checks - _failures.size(), "failures": _failures, "component_only": true,
        "whole_run_restore": false, "natural_gameplay": false}))
    quit(0 if _failures.is_empty() else 1)
