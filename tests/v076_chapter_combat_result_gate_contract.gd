extends SceneTree

## COMPONENT SUPPLEMENT ONLY: isolated Coordinator + primitive Surface fixtures.
## Real SceneTreeTimer and Godot signals are used; no authority, chapter progress,
## gameplay receipts, pixel capture, OS input, or scripts/main.gd are accessed.
const GATE_SCRIPT := "res://scripts/v076/chapter/v076_chapter_combat_result_gate_candidate.gd"
const MAIN_SCENE := "res://scenes/candidates/V076CombatFeedbackMain.tscn"
const CHAPTER_FOUR := "chapter.04.first_military_assault"
const CHAPTER_ONE := "chapter.01.first_starter_facility"
const REPORT_ENV := "V076_CHAPTER_RESULT_GATE_COMPONENT_REPORT"

class FakeFlow:
    extends Node
    var multiplier := 4
    var issued_kinds: Array[String] = []
    var submitted: Array[Dictionary] = []

    func pacing_snapshot() -> Dictionary:
        return {"multiplier": multiplier}

    func issue_intent(kind: String, parameters: Dictionary) -> Dictionary:
        issued_kinds.append(kind)
        return {"intent_kind": kind, "parameters": parameters.duplicate(true)}

    func submit_intent(intent: Dictionary) -> Dictionary:
        submitted.append(intent.duplicate(true))
        if str(intent.get("intent_kind", "")) == "ui.pacing.set":
            multiplier = int((intent.get("parameters", {}) as Dictionary).get("multiplier", multiplier))
        return {"accepted": true, "component_fixture": true}


class PrimitiveSurface:
    extends Node
    signal combat_observatory_animation_finished(receipt_id: String, evidence: Dictionary)
    var pending: Array[String] = []

    func chapter_result_pending_attack_ids() -> Array[String]:
        return pending.duplicate()

    func finish(receipt_id: String) -> void:
        pending.erase(receipt_id)
        combat_observatory_animation_finished.emit(receipt_id, {"presentation_only": true, "component_fixture": true})

    func repeat_finish(receipt_id: String) -> void:
        combat_observatory_animation_finished.emit(receipt_id, {"presentation_only": true, "component_fixture": true})


class GateFixture:
    extends "res://scripts/v076/chapter/v076_chapter_combat_result_gate_candidate.gd"
    var primitive_surface: Node
    var popup_times: Array[int] = []

    func _ready() -> void:
        # Keep production gating methods unchanged. Only bypass the original
        # authority/progress/bootstrap wiring and build its actual result UI.
        _build_ui()

    func _combat_result_surface() -> Node:
        return primitive_surface

    func _ensure_result_window() -> void:
        super._ensure_result_window()
        if not _result_window.visibility_changed.is_connected(_observe_visibility):
            _result_window.visibility_changed.connect(_observe_visibility)

    func _observe_visibility() -> void:
        if _result_window.visible:
            popup_times.append(Time.get_ticks_msec())


var failures: Array[String] = []
var checks := 0
var cases: Array[Dictionary] = []


func _init() -> void:
    call_deferred("_run")


func _run() -> void:
    get_root().size = Vector2i(1280, 800)
    get_root().gui_embed_subwindows = true
    _main_assembly()
    await _wait_for_all_receipts_and_hold()
    await _immediate_results()
    await _cancellation_free_and_timeout()
    _finish()


func _main_assembly() -> void:
    var scene := load(MAIN_SCENE) as PackedScene
    _expect(scene != null, "candidate Main loads")
    if scene == null:
        return
    # Composition only; do not attach Main or bootstrap a match.
    var main := scene.instantiate()
    var coordinator := main.get_node_or_null("V076ChapterCoordinator")
    _expect(coordinator != null, "candidate Main retains original chapter coordinator node")
    if coordinator != null:
        _expect(coordinator.get_script().resource_path == GATE_SCRIPT, "candidate Main actually selects result gate")
    main.free()


func _new_fixture(case_name: String, ids: Array[String], chapter_id: String = CHAPTER_FOUR) -> Dictionary:
    var host := Control.new()
    host.name = "ComponentGate_" + case_name
    host.size = Vector2(1280.0, 800.0)
    get_root().add_child(host)
    var flow := FakeFlow.new()
    flow.name = "ComponentFakeFlow"
    host.add_child(flow)
    var surface := PrimitiveSurface.new()
    surface.name = "ComponentPrimitiveSurface"
    surface.pending.assign(ids)
    host.add_child(surface)
    var coordinator := GateFixture.new()
    coordinator.name = "ComponentChapterCoordinator"
    coordinator.primitive_surface = surface
    coordinator._flow = flow
    coordinator._screen = host
    coordinator._active_id = chapter_id
    coordinator._status = "playing"
    host.add_child(coordinator)
    await process_frame
    return {"host": host, "flow": flow, "surface": surface, "coordinator": coordinator}


func _gate(row: Dictionary) -> Dictionary:
    return (row.get("coordinator") as Node).call("presentation_gate_snapshot") as Dictionary


func _pause_count(flow: FakeFlow) -> int:
    var count := 0
    for intent in flow.submitted:
        if str(intent.get("intent_kind", "")) == "ui.pacing.set" \
            and int((intent.get("parameters", {}) as Dictionary).get("multiplier", -1)) == 0:
            count += 1
    return count


func _wait_visible(row: Dictionary, seconds: float) -> bool:
    var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
    while Time.get_ticks_msec() < deadline:
        if bool(_gate(row).get("result_visible", false)):
            return true
        await create_timer(0.01, true, false, true).timeout
    return bool(_gate(row).get("result_visible", false))


func _wait_for_all_receipts_and_hold() -> void:
    var row := await _new_fixture("finish_hold", ["component.attack.1", "component.attack.2"])
    var coordinator := row.get("coordinator") as GateFixture
    var surface := row.get("surface") as PrimitiveSurface
    var flow := row.get("flow") as FakeFlow
    coordinator.call("_show_result", "组件目标已经完成", "completed")
    var immediate := _gate(row)
    _expect(flow.multiplier == 0 and _pause_count(flow) == 1, "typed pause submitted exactly once before awaiting animation")
    _expect(flow.issued_kinds == ["ui.pacing.set"], "pause uses unchanged typed pacing intent")
    _expect(coordinator._saved_pace == 4, "pre-pause speed preserved")
    _expect(str(immediate.get("status")) == "completed" and coordinator._result_text.text == "组件目标已经完成", "status and text update synchronously")
    _expect(not bool(immediate.get("result_visible", true)) and int(immediate.get("popup_count", -1)) == 0, "completion modal initially waits")
    _expect((immediate.get("pending_receipt_ids", []) as Array).size() == 2, "both current attack identities retained")
    _expect(is_equal_approx(float(immediate.get("result_hold_seconds", 0.0)), 0.55), "configured post-finish hold is 0.55 seconds")
    _expect(bool(immediate.get("pause_before_presentation", false)), "snapshot marks immediate pause")
    await create_timer(0.12, true, false, true).timeout
    _expect(not bool(_gate(row).get("result_visible", true)), "unfinished battle keeps modal hidden")
    surface.finish("component.attack.1")
    surface.repeat_finish("component.attack.1")
    await process_frame
    _expect((_gate(row).get("pending_receipt_ids", []) as Array) == ["component.attack.2"], "first receipt and duplicate cannot release second pending attack")
    _expect(int(_gate(row).get("popup_count", -1)) == 0, "partial completion never opens modal")
    var finish_msec := Time.get_ticks_msec()
    surface.finish("component.attack.2")
    _expect((_gate(row).get("pending_receipt_ids", []) as Array).is_empty(), "last receipt removes pending identities immediately")
    _expect(not bool(_gate(row).get("result_visible", true)), "last finish starts a real hold instead of an immediate popup")
    _expect(await _wait_visible(row, 1.8), "finish releases modal after bounded hold")
    var finished := _gate(row)
    _expect(not coordinator.popup_times.is_empty(), "real embedded Window visibility transition observed")
    if not coordinator.popup_times.is_empty():
        _expect(coordinator.popup_times[0] - finish_msec >= 520, "real timer preserves at least 0.52 seconds of final result reading")
    _expect(int(finished.get("popup_count", -1)) == 1 and int(finished.get("fallback_count", -1)) == 0, "normal signal path opens once without fallback")
    _expect(_pause_count(flow) == 1, "showing completed modal does not pause again")
    surface.repeat_finish("component.attack.2")
    surface.repeat_finish("component.attack.1")
    await create_timer(0.15, true, false, true).timeout
    _expect(int(_gate(row).get("popup_count", -1)) == 1 and coordinator.popup_times.size() == 1, "repeated finish signals cannot reopen modal")
    cases.append({"case": "all_receipts_then_real_hold", "initial": immediate, "terminal": _gate(row), "popup_times": coordinator.popup_times.duplicate()})
    (row.get("host") as Node).queue_free()
    await process_frame


func _immediate_results() -> void:
    for setup in [
        ["exit_confirmation", CHAPTER_FOUR, "exit_confirmation"],
        ["non_military_completion", CHAPTER_ONE, "completed"],
    ]:
        var row := await _new_fixture(str(setup[0]), ["component.pending.ignored"], str(setup[1]))
        var coordinator := row.get("coordinator") as GateFixture
        var flow := row.get("flow") as FakeFlow
        coordinator.call("_show_result", "即时结果组件", str(setup[2]))
        var result := _gate(row)
        _expect(bool(result.get("result_visible", false)), str(setup[0]) + ": modal is immediate despite pending combat")
        _expect(int(result.get("popup_count", -1)) == 1 and int(result.get("gated_result_count", -1)) == 0, str(setup[0]) + ": no completed-military gate")
        _expect(str(result.get("status")) == str(setup[2]) and _pause_count(flow) == 1, str(setup[0]) + ": synchronous status and one pause retained")
        cases.append({"case": setup[0], "terminal": result})
        (row.get("host") as Node).queue_free()
        await process_frame


func _cancellation_free_and_timeout() -> void:
    # Run timer-only cases concurrently so the five-second safety boundary is
    # tested once. No sleeping, fake timer, gameplay authority, or scene reload.
    var waiting_cancel := await _new_fixture("continue_waiting", ["component.continue.waiting"])
    var hold_cancel := await _new_fixture("continue_hold", ["component.continue.hold"])
    var reset_cancel := await _new_fixture("reset_waiting", ["component.reset.waiting"])
    var free_case := await _new_fixture("free_waiting", ["component.free.waiting"])
    var fallback := await _new_fixture("bounded_fallback", ["component.never.finishes"])
    for row in [waiting_cancel, hold_cancel, reset_cancel, free_case, fallback]:
        (row.get("coordinator") as Node).call("_show_result", "已完成组件", "completed")
    var free_coordinator := free_case.get("coordinator") as GateFixture
    var free_surface := free_case.get("surface") as PrimitiveSurface
    var free_popup_times := free_coordinator.popup_times
    (waiting_cancel.get("coordinator") as Node).call("_continue")
    (hold_cancel.get("surface") as PrimitiveSurface).finish("component.continue.hold")
    (hold_cancel.get("coordinator") as Node).call("_continue")
    (reset_cancel.get("coordinator") as Node).call("_reset_objective_session")
    free_coordinator.queue_free()
    await process_frame
    _expect(not is_instance_valid(free_coordinator), "Coordinator deletion actually occurs")
    _expect(free_surface.combat_observatory_animation_finished.get_connections().is_empty(), "exit_tree disconnects receipt callback")
    free_surface.finish("component.free.waiting")
    (waiting_cancel.get("surface") as PrimitiveSurface).finish("component.continue.waiting")
    (reset_cancel.get("surface") as PrimitiveSurface).finish("component.reset.waiting")
    # Keep the full timeout boundary real. After it, canceled coroutines must
    # remain canceled, and the intentionally unresolved case must release.
    await create_timer(5.30, true, false, true).timeout
    for row in [waiting_cancel, hold_cancel, reset_cancel]:
        var snapshot := _gate(row)
        _expect(int(snapshot.get("popup_count", -1)) == 0 and not bool(snapshot.get("result_visible", true)), "cancel/reset suppresses hold and five-second late popup")
        _expect((snapshot.get("pending_receipt_ids", []) as Array).is_empty(), "cancel clears only visual pending identities")
        _expect(int(snapshot.get("fallback_count", -1)) == 0, "canceled generation does not activate fallback")
        cases.append({"case": (row.get("host") as Node).name, "terminal": snapshot})
    for row in [waiting_cancel, hold_cancel]:
        var flow := row.get("flow") as FakeFlow
        _expect(flow.multiplier == 4 and flow.submitted.size() == 2 and _pause_count(flow) == 1, "continue restores saved pace once without repeated pause")
    _expect(free_popup_times.is_empty(), "freed node causes no late real Window popup")
    var fallback_snapshot := _gate(fallback)
    _expect(bool(fallback_snapshot.get("result_visible", false)), "unresolved visual owner cannot permanently trap player")
    _expect(int(fallback_snapshot.get("fallback_count", -1)) == 1 and int(fallback_snapshot.get("popup_count", -1)) == 1, "five-second fallback opens once")
    _expect(_pause_count(fallback.get("flow") as FakeFlow) == 1, "fallback does not resubmit pause")
    (fallback.get("surface") as PrimitiveSurface).finish("component.never.finishes")
    await process_frame
    _expect(int(_gate(fallback).get("popup_count", -1)) == 1, "late finish after fallback cannot reopen modal")
    cases.append({"case": "five_second_fallback", "terminal": _gate(fallback)})
    cases.append({"case": "freed_node", "popup_times": free_popup_times.duplicate(), "signal_connection_count": free_surface.combat_observatory_animation_finished.get_connections().size()})
    for row in [waiting_cancel, hold_cancel, reset_cancel, free_case, fallback]:
        (row.get("host") as Node).queue_free()
    await process_frame


func _expect(condition: bool, message: String) -> void:
    checks += 1
    if not condition:
        failures.append(message)
        push_error(message)


func _finish() -> void:
    var report := {
        "schema": "V076ChapterResultGateComponentSupplementV1",
        "checks": checks, "failures": failures, "cases": cases,
        "component_fixture": true, "real_scene_tree_timers": true, "real_godot_signals": true,
        "authority_connected": false, "native_progress_persistence_checked": false,
        "natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false,
        "normal_foreground_focus_unverified": true,
    }
    var evidence_path := OS.get_environment(REPORT_ENV)
    if not evidence_path.is_empty():
        var file := FileAccess.open(evidence_path, FileAccess.WRITE)
        if file != null:
            file.store_string(JSON.stringify(report, "\t"))
            file.close()
    print("V076_CHAPTER_RESULT_GATE_COMPONENT|status=%s|checks=%d|failures=%d|natural_gameplay=false" % ["PASS" if failures.is_empty() else "FAIL", checks, failures.size()])
    quit(0 if failures.is_empty() else 1)
