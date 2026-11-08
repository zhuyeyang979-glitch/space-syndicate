extends SceneTree

const Bench := preload("res://scripts/tools/v075/v075_combat_runtime_owner_bench.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const CardDefinitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const CapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const ProjectionAdapter := preload("res://scripts/v075/player/v075_combat_projection_adapter.gd")

class CountedCandidate:
    extends "res://scripts/v075/runtime/v075_combat_runtime_owner.gd"
    var public_monsters_calls := 0
    func public_monsters() -> Array:
        public_monsters_calls += 1
        return super.public_monsters()

class CountedReference:
    extends "res://tests/support/v076_combat_request_reuse_reference.gd"
    var public_monsters_calls := 0
    func public_monsters() -> Array:
        public_monsters_calls += 1
        return super.public_monsters()

var _checks := 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []
var _deployment_rows: Array[Dictionary] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var empty_reference := CountedReference.new()
    var empty_candidate := CountedCandidate.new()
    _expect(empty_reference.public_monsters() == empty_candidate.public_monsters(), "uninitialized empty public roster remains equivalent")
    _expect(empty_reference.projection_authority_for_viewer("player.unknown") == empty_candidate.projection_authority_for_viewer("player.unknown"), "uninitialized empty viewer authority remains equivalent")
    _expect(empty_reference.debug_snapshot() == empty_candidate.debug_snapshot(), "uninitialized real debug report remains equivalent")
    empty_reference.free()
    empty_candidate.free()
    var fixture := Bench.new()
    var reference := CountedReference.new()
    var candidate := CountedCandidate.new()
    var player_ids := ["player.alpha", "player.beta", "player.gamma"]
    var semantics := {"player.alpha": CapacityPort.build_semantic("player.alpha", 1)}
    for owner in [reference, candidate]:
        var initialized := owner.initialize(player_ids, fixture.call("_map_receipt"), semantics) as Dictionary
        _expect(bool(initialized.get("accepted", false)), "existing native fixture initializes")
        var asset_state := AssetCore.create_state("batch.owner.001", player_ids, player_ids, {"player.alpha": fixture.call("_all_six", 6), "player.beta": fixture.call("_all_six", 6), "player.gamma": fixture.call("_all_six", 6)}, {}, 0, 1000)
        var started := owner.begin_batch("batch.owner.001", 0, asset_state, fixture.call("_facilities")) as Dictionary
        _expect(bool(started.get("accepted", false)), "existing native fixture begins batch")
        var native_monster_state := owner.get("_monster_state") as Dictionary
        var native_semantics := native_monster_state.get("character_capacity_semantics", {}) as Dictionary
        _expect(CapacityPort.effective_capacity(native_semantics.get("player.alpha", {}) as Dictionary) == 2, "native capacity semantic really grants alpha two control slots")
        for deployment in [["player.alpha", "card.monster.alpha.001", "spore_tide_emperor", "life", "region.000"], ["player.alpha", "card.monster.alpha.002", "meteor_sentinel", "energy", "region.001"], ["player.beta", "card.monster.beta.001", "spore_tide_emperor", "life", "region.002"]]:
            var deployed := fixture.call("_deploy", owner, deployment[0], deployment[1], deployment[2], deployment[3], deployment[4]) as Dictionary
            _deployment_rows.append({"owner_version": "reference" if owner == reference else "candidate", "probe_kind": "actual_native_deployment", "player": deployment[0], "card": deployment[1], "family": deployment[2], "color": deployment[3], "region": deployment[4], "accepted": bool(deployed.get("accepted", false)), "reason_code": str(deployed.get("reason_code", ""))})
            _expect(bool(deployed.get("accepted", false)), "existing native deployment succeeds: %s; actual reason=%s" % [deployment[1], str(deployed.get("reason_code", ""))])
            if deployment[1] == "card.monster.alpha.001":
                var duplicate_probe := owner.preview_monster_card_action({"request_id": "request.fixture.duplicate.family", "card_instance_id": "card.monster.alpha.duplicate.probe", "card_definition_id": CardDefinitions.standard_definition_id("monster.spore_tide_emperor", "life", 1), "owner_player_id": "player.alpha", "monster_card_mode": "DEPLOY_NEW", "target_region_id": "region.001", "target_source_instance_id": ""}) as Dictionary
                _deployment_rows.append({"owner_version": "reference" if owner == reference else "candidate", "probe_kind": "read_only_duplicate_family_preview", "accepted": bool(duplicate_probe.get("accepted", false)), "reason_code": str(duplicate_probe.get("reason_code", ""))})
                _expect(not bool(duplicate_probe.get("accepted", true)) and str(duplicate_probe.get("reason_code", "")) == "monster_deploy_same_family_exists", "existing rule rejects same owned family even with a free capacity slot; actual reason=%s" % str(duplicate_probe.get("reason_code", "")))
    var authority_before := var_to_bytes(candidate.call("_checkpoint_state"))
    _expect(authority_before == var_to_bytes(reference.call("_checkpoint_state")), "fixture authority starts byte-identical")
    _expect(candidate.public_monsters().size() == 3, "fixture has three actual Source Core monsters")
    for viewer_variant in player_ids:
        var viewer := str(viewer_variant)
        _compare_for_viewer(reference, candidate, viewer)
    var unknown_reference := reference.projection_authority_for_viewer("player.unknown")
    var unknown_candidate := candidate.projection_authority_for_viewer("player.unknown")
    _expect(unknown_reference == unknown_candidate and var_to_bytes(unknown_reference) == var_to_bytes(unknown_candidate), "unknown viewer preserves original native authority bytes")
    _expect(((unknown_candidate.get("private_skill_zones_by_player", {}) as Dictionary).get("player.unknown", []) as Array).is_empty(), "unknown viewer receives no private source")
    var own_before := candidate.projection_authority_for_viewer("player.alpha")
    var own_zone := (own_before.get("private_skill_zones_by_player", {}) as Dictionary).get("player.alpha", []) as Array
    _expect(own_zone.size() == 2, "capacity semantics creates two owned sources to exercise repeated lookup")
    var public_rows := own_before.get("public_monsters", []) as Array
    var order_before := _ids(public_rows)
    var sorted_ids := order_before.duplicate()
    sorted_ids.sort()
    _expect(order_before == sorted_ids, "public source order remains sorted by identity")
    if not public_rows.is_empty():
        (public_rows[0] as Dictionary)["hp"] = -999
    var fresh := candidate.projection_authority_for_viewer("player.alpha")
    _expect(_ids(fresh.get("public_monsters", []) as Array) == order_before, "no persistent identity cache survives returned-row mutation")
    _expect(fresh == reference.projection_authority_for_viewer("player.alpha"), "later request is unaffected by mutated prior return")
    var candidate_skill_state := candidate.get("_skill_state") as Dictionary
    var reference_skill_state := reference.get("_skill_state") as Dictionary
    var bad_candidate := candidate_skill_state.duplicate(true)
    var bad_reference := reference_skill_state.duplicate(true)
    bad_candidate["state_fingerprint"] = "corrupted"
    bad_reference["state_fingerprint"] = "corrupted"
    candidate.set("_skill_state", bad_candidate)
    reference.set("_skill_state", bad_reference)
    _expect(candidate.projection_authority_for_viewer("player.alpha") == reference.projection_authority_for_viewer("player.alpha"), "corrupt native skill state preserves original projection failure behavior")
    _expect(candidate.debug_snapshot() == reference.debug_snapshot(), "corrupt native skill state preserves exact real debug report")
    candidate.set("_skill_state", candidate_skill_state)
    reference.set("_skill_state", reference_skill_state)
    _expect(var_to_bytes(candidate.call("_checkpoint_state")) == authority_before, "all read-only requests and restored corruption leave native authority unchanged")
    _expect(candidate.debug_snapshot() == reference.debug_snapshot(), "full real debug remains byte-value equivalent after restore")
    _expect(candidate.call("_checkpoint_state", false) == reference.call("_checkpoint_state"), "borrowed boolean-audit view has exactly the same native values")
    var detached := candidate.call("_checkpoint_state") as Dictionary
    (detached.get("player_ids", []) as Array).append("player.detached.mutation")
    (detached.get("monster_card_mode_counts", {}) as Dictionary)["test-only-detached-key"] = 123
    _expect(var_to_bytes(candidate.call("_checkpoint_state")) == authority_before, "default capture path still detaches containers from authority")
    var marker_object := Node.new()
    var candidate_plans := candidate.get("_processed_autonomy_plans") as Dictionary
    var reference_plans := reference.get("_processed_autonomy_plans") as Dictionary
    var candidate_bad_plans := candidate_plans.duplicate(true)
    var reference_bad_plans := reference_plans.duplicate(true)
    candidate_bad_plans["nonpure-marker"] = marker_object
    reference_bad_plans["nonpure-marker"] = marker_object
    candidate.set("_processed_autonomy_plans", candidate_bad_plans)
    reference.set("_processed_autonomy_plans", reference_bad_plans)
    var candidate_nonpure_debug := candidate.debug_snapshot()
    var reference_nonpure_debug := reference.debug_snapshot()
    _expect(candidate_nonpure_debug == reference_nonpure_debug and not bool(candidate_nonpure_debug.get("checkpoint_pure_data", true)), "borrowed purity audit still detects an actual native Object")
    candidate.set("_processed_autonomy_plans", candidate_plans)
    reference.set("_processed_autonomy_plans", reference_plans)
    marker_object.free()
    var report := {"schema": "V076CombatProjectionRequestReuseTestV1", "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "natural_gameplay": false, "production_green": false, "human_green": false, "evidence_class": "EXISTING_NATIVE_CORE_FACTORY_REQUEST_EQUIVALENCE", "scope": "Existing Core initialization, character-capacity semantics and deployment APIs. This fixture is not the natural Army timing input or visual acceptance.", "pairs": _rows, "deployment_results": _deployment_rows, "fixture_revision": "distinct_owned_families_after_035", "native_authority_unchanged": var_to_bytes(candidate.call("_checkpoint_state")) == authority_before}
    var output_path := OS.get_environment("V076_COMBAT_REQUEST_REUSE_REPORT")
    if not output_path.is_empty():
        var output := FileAccess.open(output_path, FileAccess.WRITE)
        if output == null:
            _failures.append("cannot write specified E report")
            report["status"] = "FAIL"
        else:
            output.store_string(JSON.stringify(report, "\t"))
            output.close()
    print("V076_COMBAT_PROJECTION_REQUEST_REUSE|status=%s|checks=%d|failures=%d" % [report["status"], _checks, _failures.size()])
    reference.free()
    candidate.free()
    fixture.free()
    quit(0 if _failures.is_empty() else 1)

func _compare_for_viewer(reference: Node, candidate: Node, viewer: String) -> void:
    var before_state := var_to_bytes(candidate.call("_checkpoint_state"))
    var reference_calls_before := int(reference.get("public_monsters_calls"))
    var candidate_calls_before := int(candidate.get("public_monsters_calls"))
    var reference_started := Time.get_ticks_usec()
    var reference_authority := reference.call("projection_authority_for_viewer", viewer, {}) as Dictionary
    var reference_usec := Time.get_ticks_usec() - reference_started
    var candidate_started := Time.get_ticks_usec()
    var candidate_authority := candidate.call("projection_authority_for_viewer", viewer, {}) as Dictionary
    var candidate_usec := Time.get_ticks_usec() - candidate_started
    var reference_calls := int(reference.get("public_monsters_calls")) - reference_calls_before
    var candidate_calls := int(candidate.get("public_monsters_calls")) - candidate_calls_before
    _expect(reference_authority == candidate_authority and var_to_bytes(reference_authority) == var_to_bytes(candidate_authority), "full authority output and native bytes unchanged: %s" % viewer)
    var zones := candidate_authority.get("private_skill_zones_by_player", {}) as Dictionary
    var own := zones.get(viewer, []) as Array
    _expect(candidate_calls == 0 and reference_calls == 1 + own.size(), "bundled request directly assembles its validated public roster, baseline rebuilds per owned source: %s" % viewer)
    _expect(zones.size() == 1 and zones.has(viewer), "only current viewer private zone exists: %s" % viewer)
    for source_variant in own:
        _expect(str((source_variant as Dictionary).get("owner_player_id", "")) == viewer, "no enemy private source disclosed: %s" % viewer)
    var reference_adapter := ProjectionAdapter.new()
    var candidate_adapter := ProjectionAdapter.new()
    var reference_projection := reference_adapter.project_for_viewer(reference_authority, viewer)
    var candidate_projection := candidate_adapter.project_for_viewer(candidate_authority, viewer)
    _expect(reference_projection == candidate_projection, "viewer adapter output unchanged: %s" % viewer)
    _expect(bool(candidate_adapter.privacy_report(candidate_projection).get("valid", false)), "actual projection privacy remains clean: %s" % viewer)
    _expect(candidate.call("owner_private_skill_zone", viewer) == reference.call("owner_private_skill_zone", viewer), "standalone private zone remains equivalent: %s" % viewer)
    _expect(candidate.call("owner_private_skill_zone_for_public_facts", viewer, []) == reference.call("owner_private_skill_zone_for_public_facts", viewer, []), "public-facts private API remains equivalent: %s" % viewer)
    reference_calls_before = int(reference.get("public_monsters_calls"))
    candidate_calls_before = int(candidate.get("public_monsters_calls"))
    reference_started = Time.get_ticks_usec()
    var reference_debug := reference.call("debug_snapshot") as Dictionary
    var reference_debug_usec := Time.get_ticks_usec() - reference_started
    candidate_started = Time.get_ticks_usec()
    var candidate_debug := candidate.call("debug_snapshot") as Dictionary
    var candidate_debug_usec := Time.get_ticks_usec() - candidate_started
    _expect(reference_debug == candidate_debug and var_to_bytes(reference_debug) == var_to_bytes(candidate_debug), "all real debug values remain identical: %s" % viewer)
    _expect(int(reference.get("public_monsters_calls")) - reference_calls_before == 1 and int(candidate.get("public_monsters_calls")) - candidate_calls_before == 0, "debug shares its own already-validated skill public data")
    _expect(var_to_bytes(candidate.call("_checkpoint_state")) == before_state, "request does not mutate native authority: %s" % viewer)
    _rows.append({"viewer": viewer, "owned_sources": own.size(), "reference_public_roster_calls": reference_calls, "candidate_public_roster_calls": candidate_calls, "reference_projection_usec": reference_usec, "candidate_projection_usec": candidate_usec, "reference_debug_usec": reference_debug_usec, "candidate_debug_usec": candidate_debug_usec, "timing_warning": "Single paired native factory getter calls; not natural Army speed or visual proof."})

func _ids(rows: Array) -> Array[String]:
    var result: Array[String] = []
    for row_variant in rows:
        result.append(str((row_variant as Dictionary).get("source_instance_id", "")))
    return result

func _expect(condition: bool, message: String) -> void:
    _checks += 1
    if not condition:
        _failures.append(message)
        push_error(message)