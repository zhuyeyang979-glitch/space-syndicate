extends SceneTree

## COMPONENT SUPPLEMENT ONLY. This driver deliberately supplies public fixture
## cues to isolated presentation scenes. It is not natural gameplay, visual QA,
## a frame-rate pass, or proof of purchase/payment/withdrawal correctness.
## Root must install this draft via actual MCP and run the storage-gated entry.
const STAGE_SCENE := "res://scenes/candidates/V076CombatZeroDamageStage.tscn"
const STAGE_SCRIPT := "res://scripts/presentation/candidates/v076_combat_zero_damage_stage.gd"
const SURFACE_SCENE := "res://scenes/ui/v075/V075CombatPlayerSurface.tscn"
const SURFACE_SCRIPT := "res://scripts/ui/v076/v076_combat_feedback_surface_candidate.gd"
const MAIN_SCENE := "res://scenes/candidates/V076CombatFeedbackMain.tscn"
const SURFACE_PATH := "V075GameScreen/RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay/Margin/Rows/SurfaceHost/CombatSurface"
const V3_MANIFEST := "res://data/v076/native_run_candidate_sources_ui_v3.json"
const V3_MANIFEST_SHA := "21d837e97de70a5e1ba1694dcd2232713bcd21f069a1f666c738281d70319554"
const PRIVATE_CANARY := "PRIVATE_OWNER_CANARY_20261005"

var failures: Array[String] = []
var checks := 0
var case_evidence: Array[Dictionary] = []


func _init() -> void:
    call_deferred("_run")


func _run() -> void:
    get_root().size = Vector2i(1280, 800)
    _verify_v3_and_main_assembly()
    var script := load(STAGE_SCRIPT) as Script
    if script == null:
        _expect(false, "candidate Stage script loads")
        _finish()
        return
    _classification_contract(script)
    await _stage_visual_contract()
    await _inherited_nonattack_contract()
    await _military_target_status_contract()
    await _surface_lifetime_contract()
    _finish()


func _verify_v3_and_main_assembly() -> void:
    _expect(FileAccess.get_sha256(V3_MANIFEST).to_lower() == V3_MANIFEST_SHA, "V3 source manifest bytes unchanged")
    var source_rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(V3_MANIFEST))
    _expect(source_rows is Array and source_rows.size() == 116, "V3 still binds exactly 116 sources")
    if source_rows is Array:
        for row_variant in source_rows:
            var row: Dictionary = row_variant
            var relative := str(row.get("path", "")).replace("\\", "/")
            var res_path := relative if relative.begins_with("res://") else "res://" + relative
            _expect(FileAccess.get_sha256(res_path).to_lower() == str(row.get("sha256", "")).to_lower(), "V3 source unchanged: " + relative)
    var packed := load(MAIN_SCENE) as PackedScene
    _expect(packed != null, "candidate Main loads")
    if packed == null:
        return
    # Do not attach Main to SceneTree: this inspects composition without starting
    # application bootstrap, creating a match, or importing authority state.
    var main := packed.instantiate()
    var surface := main.get_node_or_null(SURFACE_PATH)
    _expect(surface != null, "candidate Main retains original Surface path")
    if surface != null:
        _expect(surface.get_script().resource_path == SURFACE_SCRIPT, "candidate Main actually selects candidate Surface script")
    main.free()


func _classification_contract(script: Script) -> void:
    var rows := [
        ["resolved zero", "monster_private_skill_resolved", {"outcome": "resolved", "damage_amount": 0}, "zero_damage"],
        ["aftermath zero", "monster_damaged", {"damage_amount": 0}, "zero_damage"],
        ["armor zero", "armor_absorbed", {"damage_amount": 0}, "zero_damage"],
        ["resolved positive", "monster_private_skill_resolved", {"outcome": "resolved", "damage_amount": 7}, "original"],
        ["aftermath positive", "facility_combat_damaged", {"damage_amount": 3}, "original"],
        ["allocation positive", "monster_trample_resolved", {"allocated_damage": 3}, "allocation_only"],
        ["allocation zero", "monster_trample_resolved", {"allocated_damage": 0}, "allocation_only"],
        ["positive cast intent", "monster_basic_attack", {"damage_amount": 7}, "attack_strength_only"],
        ["zero cast intent", "monster_basic_attack", {"damage_amount": 0}, "unreported"],
        ["region budget", "military_region_assault", {"region_damage_budget": 9}, "budget_only"],
        ["budget plus allocations", "monster_trample_resolved", {"region_damage_budget": 9, "allocated_damage": 3}, "budget_only"],
        ["actual zero outranks budget", "military_region_assault", {"outcome": "resolved", "damage_amount": 0, "region_damage_budget": 9}, "zero_damage"],
        ["missing amount with HP transition", "monster_damaged", {"hp_before": 12, "hp_after": 9, "max_hp": 12}, "unreported"],
        ["invalid numeric strings", "monster_damaged", {"damage_amount": "7"}, "unreported"],
        ["fizzle", "monster_private_skill_resolved", {"outcome": "fizzled", "damage_amount": 0}, "original"],
        ["support", "monster_private_skill_resolved", {"outcome": "resolved", "public_effect_id": "combat.effect.self_heal", "damage_amount": 0}, "original"],
        ["deployment", "monster_deployed", {"damage_amount": 0}, "original"],
    ]
    for row in rows:
        _expect(str(script.call("classify_public_result", row[1], row[2])) == str(row[3]), "classification: " + str(row[0]))


func _stage_visual_contract() -> void:
    var cases := [
        {"name": "resolved_zero", "event": "monster_private_skill_resolved", "payload": {"outcome": "resolved", "damage_amount": 0, "hp_before": 12, "hp_after": 12, "max_hp": 12}, "kind": "zero_damage", "damage": false},
        {"name": "armor_zero", "event": "armor_absorbed", "payload": {"damage_amount": 0, "armor_absorbed": 4}, "kind": "zero_damage", "damage": false},
        {"name": "resolved_positive", "event": "monster_private_skill_resolved", "payload": {"outcome": "resolved", "damage_amount": 7, "hp_before": 12, "hp_after": 5, "max_hp": 12}, "kind": "original", "damage": true},
        {"name": "positive_intent", "event": "monster_basic_attack", "payload": {"damage_amount": 7}, "kind": "attack_strength_only", "damage": false},
        {"name": "allocation_only", "event": "monster_trample_resolved", "payload": {"allocated_damage": 9}, "kind": "allocation_only", "damage": false},
        {"name": "allocation_zero", "event": "monster_trample_resolved", "payload": {"allocated_damage": 0}, "kind": "allocation_only", "damage": false},
        {"name": "budget_only", "event": "military_region_assault", "payload": {"region_damage_budget": 9}, "kind": "budget_only", "damage": false},
        {"name": "unknown_amount", "event": "monster_damaged", "payload": {"hp_before": 12, "hp_after": 9, "max_hp": 12}, "kind": "unreported", "damage": false},
        {"name": "fizzle", "event": "monster_private_skill_resolved", "payload": {"outcome": "fizzled", "damage_amount": 0}, "kind": "original", "damage": false},
    ]
    for row in cases:
        await _sample_stage_case(row)
    var stage := _new_stage()
    var original_payload := _public_payload({"outcome": "resolved", "damage_amount": 0}, "manual_finish")
    stage.call("play", "monster_private_skill_resolved", original_payload, 800, false)
    await process_frame
    _expect(bool(stage.call("finish_now", "component_skip")), "Stage finish_now first call succeeds")
    var first: Dictionary = stage.call("presentation_snapshot")
    _expect(not bool(stage.call("finish_now", "component_skip_again")), "Stage finish_now repeated call is a no-op")
    var second: Dictionary = stage.call("presentation_snapshot")
    _expect(first == second, "Stage repeated finish does not append phases or change outcome")
    # Stage finish_now kills its Tween; it owns no Surface/Director callback.
    # This case must never be reported as a Surface receipt completion test.
    stage.queue_free()
    await process_frame


func _new_stage() -> Control:
    var packed := load(STAGE_SCENE) as PackedScene
    var stage := packed.instantiate() as Control
    stage.set_anchors_preset(Control.PRESET_TOP_LEFT)
    stage.size = Vector2(320.0, 224.0)
    get_root().add_child(stage)
    return stage


func _public_payload(extra: Dictionary, receipt: String) -> Dictionary:
    var payload := {
        "presentation_receipt_id": "component." + receipt,
        "source_instance_id": "component.public.source",
        "target_monster_source_instance_id": "component.public.target",
        "public_effect_id": "combat.effect.single_monster_damage",
        "owner_id": PRIVATE_CANARY,
        "source_monster": {
            "source_instance_id": "component.public.source",
            "display_name": "公开攻击者",
            "hp": 12, "max_hp": 12, "owner_id": PRIVATE_CANARY,
        },
        "target_monster": {
            "source_instance_id": "component.public.target",
            "display_name": "公开目标",
            "hp": 12, "max_hp": 12, "owner_id": PRIVATE_CANARY,
        },
    }
    payload.merge(extra, true)
    return payload


func _sample_stage_case(row: Dictionary) -> void:
    var stage := _new_stage()
    await process_frame
    var payload := _public_payload(row.get("payload", {}) as Dictionary, str(row.get("name")))
    var payload_before := payload.duplicate(true)
    var finish_count := [0]
    var tween: Tween = stage.call("play", str(row.get("event")), payload, 800, false)
    tween.finished.connect(func(): finish_count[0] = int(finish_count[0]) + 1)
    var max_flash := 0.0
    var max_impact := 0.0
    var max_recoil := 0.0
    var shown_numbers: Array[String] = []
    var visible_text := ""
    var deadline := Time.get_ticks_msec() + 4000
    while Time.get_ticks_msec() < deadline:
        await process_frame
        max_flash = maxf(max_flash, float(stage.get("_flash")))
        max_impact = maxf(max_impact, float(stage.get("_impact")))
        var home: Vector2 = stage.get("_target_home")
        var actor := stage.get_node_or_null("%TargetActor") as Control
        max_recoil = maxf(max_recoil, actor.position.distance_to(home))
        var number := stage.get_node_or_null("%DamageNumber") as Label
        if number.visible and not shown_numbers.has(number.text):
            shown_numbers.append(number.text)
        visible_text += "\n" + _label_text(stage)
        if bool((stage.call("presentation_snapshot") as Dictionary).get("finished", false)):
            break
    # Tween.finished is emitted after the final callback; allow its delivery.
    await process_frame
    var snapshot: Dictionary = stage.call("presentation_snapshot")
    _expect(bool(snapshot.get("finished", false)), str(row.get("name")) + ": Stage reaches terminal state")
    _expect(int(finish_count[0]) == 1, str(row.get("name")) + ": natural Tween completion callback exactly once")
    _expect(not bool(stage.call("finish_now", "after_natural_completion")), str(row.get("name")) + ": completed Stage skip is a no-op")
    _expect(str(snapshot.get("public_result_feedback_kind", "")) == str(row.get("kind")), str(row.get("name")) + ": expected semantic branch")
    _expect(not bool(snapshot.get("damage_inferred_from_hp", true)), "HP never infers damage amount")
    _expect(not bool(snapshot.get("region_budget_displayed_as_damage", true)), "budget never claimed as damage")
    _expect(payload == payload_before, "presentation does not mutate caller payload")
    _expect(PRIVATE_CANARY not in JSON.stringify(snapshot) and PRIVATE_CANARY not in visible_text, "owner canary not present in Stage evidence or labels")
    if not bool(row.get("damage", false)):
        _expect(is_zero_approx(max_flash), str(row.get("name")) + ": no false damage flash")
        _expect(is_zero_approx(max_impact), str(row.get("name")) + ": no false damage impact")
        _expect(is_zero_approx(max_recoil), str(row.get("name")) + ": no false damage recoil")
        _expect(shown_numbers.is_empty(), str(row.get("name")) + ": no damage number (including minus zero)")
        if str(row.get("kind")) in ["zero_damage", "allocation_only", "budget_only", "unreported", "attack_strength_only"]:
            _expect("命中" not in visible_text, str(row.get("name")) + ": no invented hit label")
    else:
        _expect(max_flash > 0.0 and max_impact > 0.0 and max_recoil > 0.0, "positive committed damage retains hit motion")
        _expect(not shown_numbers.is_empty(), "positive committed damage retains a number")
        _expect((snapshot.get("hp_transition", {}) as Dictionary).get("after", -1) == 5, "positive committed HP after displayed verbatim")
    if str(row.get("kind")) == "budget_only":
        _expect("预算" in str(snapshot.get("outcome_label", "")), "regional number is visibly described as budget")
    if str(row.get("name")) == "unknown_amount":
        _expect(bool(snapshot.get("hp_transition_authoritative", false)), "unknown amount may still show explicit authoritative HP change")
    case_evidence.append({
        "case": row.get("name"), "snapshot": snapshot,
        "peak_flash": max_flash, "peak_impact": max_impact, "peak_recoil_px": max_recoil,
        "visible_numbers": shown_numbers, "tween_finished_count": int(finish_count[0]),
    })
    stage.queue_free()
    await process_frame


func _inherited_nonattack_contract() -> void:
    # Compare both complete scenes on already-supported public paths. Do not
    # reinterpret heal/armor/deployment amounts as new gameplay behavior.
    for row in [
        ["support_heal", "monster_private_skill_resolved", {"outcome": "resolved", "public_effect_id": "combat.effect.self_heal", "damage_amount": 2, "hp_before": 6, "hp_after": 8, "max_hp": 12}],
        ["deployment", "monster_deployed", {"status": "active"}],
    ]:
        var terminal: Array[Dictionary] = []
        for scene_path in ["res://scenes/ui/v076/V076CombatAttackStage.tscn", STAGE_SCENE]:
            var packed := load(scene_path) as PackedScene
            var stage := packed.instantiate() as Control
            stage.set_anchors_preset(Control.PRESET_TOP_LEFT)
            stage.size = Vector2(320.0, 224.0)
            get_root().add_child(stage)
            await process_frame
            stage.call("play", str(row[1]), _public_payload(row[2], str(row[0])), 800, false)
            var deadline := Time.get_ticks_msec() + 4000
            while Time.get_ticks_msec() < deadline:
                await process_frame
                if bool((stage.call("presentation_snapshot") as Dictionary).get("finished", false)):
                    break
            var snapshot: Dictionary = stage.call("presentation_snapshot")
            _expect(bool(snapshot.get("finished", false)), str(row[0]) + ": inherited path completes")
            terminal.append(snapshot)
            stage.queue_free()
            await process_frame
        for key in ["outcome_label", "source_label", "target_label", "hp_transition", "duration_ms"]:
            _expect(terminal[0].get(key) == terminal[1].get(key), str(row[0]) + ": original " + key + " preserved")
        _expect(str(terminal[1].get("public_result_feedback_kind", "")) == "original", str(row[0]) + ": remains original supported path")


func _surface_lifetime_contract() -> void:
    var packed := load(SURFACE_SCENE) as PackedScene
    var surface := packed.instantiate() as Control
    surface.set_script(load(SURFACE_SCRIPT))
    surface.set_anchors_preset(Control.PRESET_TOP_LEFT)
    surface.size = Vector2(560.0, 780.0)
    get_root().add_child(surface)
    await process_frame
    var completions: Array[String] = []
    surface.connect("combat_observatory_animation_finished", func(receipt_id: String, _evidence: Dictionary): completions.append(receipt_id))
    var receipt_id := "component.surface.zero"
    var cue := {
        "presentation_receipt_id": receipt_id,
        "event_kind": "monster_private_skill_resolved",
        "audience_scope": "PUBLIC", "presentation_only": true,
        "public_payload": _public_payload({"outcome": "resolved", "damage_amount": 0}, "surface.zero"),
    }
    var applied: Dictionary = surface.call("show_presentation_cue", cue, {"receipt_id": receipt_id, "privacy_class": "PUBLIC", "duration_ms": 800})
    _expect(bool(applied.get("applied", false)), "component Surface public cue accepted")
    var deadline := Time.get_ticks_msec() + 2000
    while Time.get_ticks_msec() < deadline and int((surface.call("debug_snapshot") as Dictionary).get("combat_window_animation_started_count", 0)) == 0:
        await process_frame
    var records: Dictionary = surface.get("_combat_observatory_windows")
    _expect(records.has(receipt_id), "component Surface retained receipt record")
    var stage := (records.get(receipt_id, {}) as Dictionary).get("attack_stage", null) as Control
    _expect(stage != null and stage.get_script().resource_path == STAGE_SCRIPT, "Surface creates selected candidate Stage")
    if stage == null:
        surface.queue_free()
        await process_frame
        return
    var stage_id := stage.get_instance_id()
    _expect(bool(surface.call("close_combat_observatory_window", receipt_id)), "close live view succeeds")
    _expect(bool(surface.call("reopen_combat_observatory_window", receipt_id)), "reopen live view succeeds")
    deadline = Time.get_ticks_msec() + 4000
    while Time.get_ticks_msec() < deadline and completions.is_empty():
        await process_frame
    _expect(completions == [receipt_id], "Surface receipt completion exactly once through close/reopen")
    var finished: Dictionary = surface.call("debug_snapshot")
    var before_stage: Dictionary = stage.call("presentation_snapshot")
    _expect(bool(surface.call("close_combat_observatory_window", receipt_id)), "close terminal view succeeds")
    _expect(bool(surface.call("reopen_combat_observatory_window", receipt_id)), "reopen terminal view succeeds")
    await process_frame
    var after: Dictionary = surface.call("debug_snapshot")
    var after_records: Dictionary = surface.get("_combat_observatory_windows")
    var after_stage := (after_records.get(receipt_id, {}) as Dictionary).get("attack_stage", null) as Control
    _expect(after_stage.get_instance_id() == stage_id, "reopen retains exact Stage object")
    _expect(before_stage == after_stage.call("presentation_snapshot"), "terminal reopen does not replay Stage")
    for key in ["combat_window_create_count", "combat_window_animation_started_count", "combat_window_animation_finished_count"]:
        _expect(finished.get(key) == after.get(key), "terminal view operations leave " + key + " unchanged")
    _expect(completions == [receipt_id], "terminal reopen adds no completion")
    var duplicate: Dictionary = surface.call("show_presentation_cue", cue, {"receipt_id": receipt_id, "privacy_class": "PUBLIC", "duration_ms": 800})
    _expect(not bool(duplicate.get("applied", true)) and str(duplicate.get("reason_code")) == "presentation_cue_duplicate", "same receipt cannot replay on redelivery")
    var private_cue := cue.duplicate(true)
    private_cue["presentation_receipt_id"] = "component.surface.private.rejected"
    private_cue["public_payload"]["private_skill_card"] = PRIVATE_CANARY
    var rejected: Dictionary = surface.call("show_presentation_cue", private_cue)
    _expect(not bool(rejected.get("applied", true)) and str(rejected.get("reason_code")) == "presentation_cue_private_field_rejected", "Surface rejects private skill fields before Stage")
    _expect(PRIVATE_CANARY not in JSON.stringify(after_stage.call("presentation_snapshot")), "owner field not leaked through candidate Stage evidence")
    surface.queue_free()
    await process_frame


func _label_text(node: Node) -> String:
    var result := (node as Label).text if node is Label else ""
    for child in node.get_children():
        result += "\n" + _label_text(child)
    return result


func _expect(condition: bool, message: String) -> void:
    checks += 1
    if not condition:
        failures.append(message)
        push_error(message)


func _finish() -> void:
    var report := {
        "schema": "V076CombatFeedbackComponentSupplementV1",
        "checks": checks, "failures": failures, "cases": case_evidence,
        "natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false,
        "no_authority_or_command_port_connected": true,
        "purchase_payment_withdrawal_correctness_requires_natural_gameplay": true,
        "normal_foreground_focus_unverified": true,
    }
    var evidence_path := OS.get_environment("V076_COMBAT_FEEDBACK_COMPONENT_REPORT")
    if not evidence_path.is_empty():
        var file := FileAccess.open(evidence_path, FileAccess.WRITE)
        if file != null:
            file.store_string(JSON.stringify(report, "\t"))
            file.close()
    print("V076_COMBAT_FEEDBACK_COMPONENT|status=%s|checks=%d|failures=%d|natural_gameplay=false" % ["PASS" if failures.is_empty() else "FAIL", checks, failures.size()])
    quit(0 if failures.is_empty() else 1)


func _military_target_status_contract() -> void:
    for row in [
        [{"outcome": "resolved", "status": "withdrawn", "damage_amount": 5}, "设施总伤害 5"],
        [{"outcome": "resolved", "status": "withdrawn", "damage_amount": 0}, "未造成设施伤害"],
        [{"outcome": "resolved", "status": "withdrawn"}, "设施伤害未公开"],
        [{"outcome": "resolved", "status": "withdrawn", "damage_amount": 5, "damage_after": 3}, "损伤 3"],
    ]:
        var stage := _new_stage()
        var payload: Dictionary = row[0]
        stage.call("play", "military_region_assault", payload, 400, true)
        var deadline := Time.get_ticks_msec() + 3000
        while not bool((stage.call("presentation_snapshot") as Dictionary).get("finished", false)) and Time.get_ticks_msec() < deadline:
            await process_frame
        var state := stage.get_node("%TargetState") as Label
        _expect(state.text == str(row[1]), "military source withdrawal never substitutes target facility result")
        _expect("撤回" not in state.text, "target region cannot be labelled as withdrawn")
        case_evidence.append({"case": "military_target_status_ownership", "expected": row[1], "actual": state.text})
        stage.queue_free()
        await process_frame