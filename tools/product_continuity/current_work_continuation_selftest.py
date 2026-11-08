"""Focused in-memory negatives through the existing Gate --resume entry.

No fixture clones, no source writes, no Godot launch. The old 139 remain separate.
"""
from __future__ import annotations
import copy
import contextlib
import importlib.util
import io
import json
from pathlib import Path
from unittest.mock import patch

import current_work_continuation as c
import version_continuity_gate as gate


def main():
    from types import SimpleNamespace

    root = gate.repo_root()
    live_data = gate.load_registry(root)
    work = lambda d: next(w for w in d["current_work_items"] if w["work_item_id"] == c.WORK_ID)
    projection = lambda d: work(d)["continuation"]
    ids = list(c.REQUIRED_DEPENDENCIES)
    failures, results, fixture_details = [], [], []

    def expect(name, condition):
        results.append({"case": name, "pass": bool(condition)})
        if not condition:
            failures.append(name)

    # These are the original real live requirements, not expected-HOLD passes.
    # A current HOLD therefore remains visible in both cases and the exit code.
    actual = gate.run_gate(root)
    expect("actual_default_gate_passes", actual["status"] == "PASS_STATIC")
    expect("actual_legal_pending_selected", actual["continuation"]["status"] == "READY"
           and actual["continuation"]["selected_task_id"] in {ids[1], ids[2], c.DEVELOPMENT_TASK})
    first, second = c.resolve_continuation(root, live_data), c.resolve_continuation(root, live_data)
    expect("actual_repeated_resume_no_completed_dispatch", first == second and
           first["selected_task_id"] not in first["completed_task_ids"] and first["executed_task_count"] == 0)

    # This private clone is not an approved workspace or a recovered d3cc map.
    # Legacy routing is tested without either finite component overlay or lane.
    data = copy.deepcopy(live_data)
    p = projection(data)
    p.pop("development_lane", None)
    p.pop("main_composition_successor", None)
    p["workspace"].pop("uid_inventory_successor", None)
    work(data).update(status="BLOCKED_EXTERNAL", priority="P0", next_task=ids[2])
    p.update(current_task_id=ids[1], next_task_id=ids[2])
    for index, task in enumerate(p["steps"]):
        task["status"] = "DONE" if index < 2 else "PENDING"
        task.pop("completion", None)

    # Real current source bytes keep the real completion drift check active.
    # Only two new, nonexistent-on-disk receipt paths have virtual file bytes.
    bound_target = "tools/v076/v076_batch013_dispatch_delta.py"
    source_paths = {bound_target} | {path for paths in c.COMPLETION_SOURCES.values() for path in paths}
    source_hashes = {path: c.digest(c._regular_source(root, "res://" + path).read_bytes())
                     for path in sorted(source_paths)}
    receipt_bytes = {}
    for index, task in enumerate(p["steps"][:2]):
        tid = task["task_id"]
        checks = []
        for script, minimum in c.COMPLETION_CHECKS[tid].items():
            report = {"status": "PASS", "case_count": minimum, "failure_count": 0,
                      "failures": [], "cases": [{"case": "synthetic-only-" + str(i), "pass": True}
                                                   for i in range(minimum)],
                      "fixture_scope": "SYNTHETIC_COMPLETION_PARSER_ONLY_NOT_EXECUTION"}
            stdout = c.canonical(report).decode("utf-8")
            if script == "tools/product_continuity/version_continuity_selftest.py":
                stdout += ("\nVERSION_CONTINUITY_SELFTEST|status=PASS|case_count=" + str(minimum)
                           + "|pass_count=" + str(minimum))
            checks.append({"args": [script], "exit_code": 0, "stderr": "", "stdout": stdout})
        receipt = {"task_id": tid, "status": "PASS", "evidence_kind": "LOCAL_TOOLING_ONLY",
                   "fixture_scope": "SYNTHETIC_COMPLETION_PARSER_ONLY_NOT_EXECUTION",
                   "source_sha256": {path: source_hashes[path] for path in c.COMPLETION_SOURCES[tid]},
                   "checks": checks}
        path = "tests/in_memory_continuation_fixture/receipt_" + str(index) + ".json"
        raw = c.canonical(receipt)
        receipt_bytes[path] = raw
        task["completion"] = {"path": path, "sha256": c.digest(raw)}
    bindings = dict(source_hashes)
    bindings.update({path: c.digest(raw) for path, raw in receipt_bytes.items()})
    p["workspace"]["bound_files"] = dict(sorted(bindings.items()))
    p["workspace"]["delta_paths"] = sorted(bindings)
    uid_bytes = {"tests/in_memory_continuation_fixture/a.gd.uid": b"uid://synthetic_a\n",
                 "tests/in_memory_continuation_fixture/z.gd.uid": b"uid://synthetic_z\n"}
    uid_rows = [{"path": path, "sha256": c.digest(raw), "size_bytes": len(raw)}
                for path, raw in sorted(uid_bytes.items())]
    uid_digest = c.digest(c.canonical({row["path"]: row["sha256"] for row in uid_rows}))
    p["workspace"]["uid_inventory_sha256"] = uid_digest
    live = {"branch": p["workspace"]["branch"], "clean_detached_checkout": False,
            "anchor_tree": p["workspace"]["anchor_tree_sha"], "delta_paths": sorted(bindings),
            "uid_inventory_sha256": uid_digest, "uid_inventory_rows": uid_rows}

    spec = importlib.util.spec_from_file_location("test_views", root / "docs/product/generate_product_continuity_views.py")
    views = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(views)
    original_read = Path.read_text
    original_source = c._regular_source
    original_completion = c.completion
    baseline_views = None
    entries = []

    def entry(d, state=None, stale_view=False, refs=None, label="fixture"):
        state = copy.deepcopy(live if state is None else state)
        virtual = dict(receipt_bytes)
        virtual.update(refs or {})
        virtual_reads = []

        def source(project, resource):
            path = resource.removeprefix("res://")
            if resource == "res://" + path and path in virtual:
                virtual_reads.append(path)
                return SimpleNamespace(read_bytes=lambda: virtual[path])
            return original_source(project, resource)

        with patch.object(c, "workspace_state", return_value=state), \
             patch.object(c, "_regular_source", side_effect=source), \
             patch.object(c, "completion", wraps=original_completion) as completed:
            resolved = c.resolve_continuation(root, d)
            derived = baseline_views if stale_view else views.rendered_views(d, root, resolved)
            if derived is None:
                raise AssertionError("stale-view fixture requires its positive baseline")

            def read(path, *args, **kwargs):
                if path.parent == root / "docs/product" and path.name in derived:
                    return derived[path.name]
                return original_read(path, *args, **kwargs)

            # Explicit simulated outer verification. The actual unmocked Gate is
            # reported separately. Real resolve/read_ref/completion/view checks run.
            with patch.object(gate, "load_registry", return_value=d), \
                 patch.object(gate, "audit_repository", return_value=actual["reachability"]), \
                 patch.object(gate, "validate_registry", return_value=[]), \
                 patch.object(Path, "read_text", autospec=True, side_effect=read):
                output = io.StringIO()
                with contextlib.redirect_stdout(output):
                    code = gate.main(["--project", str(root), "--resume"])
                result = json.loads(output.getvalue())
            entries.append({"label": label, "exit_code": code,
                            "resolver_status": resolved["status"],
                            "resolver_reasons": resolved["reasons"],
                            "cli_status": result["status"], "cli_reasons": result["reasons"],
                            "selected_task_id": result["selected_task_id"],
                            "completed_task_ids": result["completed_task_ids"],
                            "completion_calls": [call.args[1]["task_id"] for call in completed.call_args_list],
                            "virtual_receipt_reads": sorted(set(virtual_reads))})
            return code, result

    def ready(code, result, selected=ids[2], completed=None):
        completed = ids[:2] if completed is None else completed
        return (code == 0 and result["status"] == "READY" and result["reasons"] == []
                and result["selected_task_id"] == selected and result["completed_task_ids"] == completed
                and result["executed_task_count"] == 0 and result["read_only"] is True
                and result["production_green"] is False and result["human_green"] is False)

    baseline_code, baseline_result = entry(copy.deepcopy(data), label="fixture_baseline")
    baseline_ok = ready(baseline_code, baseline_result)
    baseline_views = views.rendered_views(data, root, baseline_result)

    def fixture_expect(name, condition):
        expect(name, baseline_ok and condition)

    def positive_control(name, prepare=None, state=None):
        control = copy.deepcopy(data)
        if prepare is not None:
            prepare(control)
        code, result = entry(control, state=state, label=name + ":positive_control")
        return ready(code, result), copy.deepcopy(entries[-1])

    def rejection(name, code, result, exact, control_ok, control_detail, view=False):
        detail = copy.deepcopy(entries[-1])
        resolver_expected = [] if view else [exact]
        ok = (control_ok and code != 0 and result["status"] == "HOLD"
              and result["selected_task_id"] is None and result["executed_task_count"] == 0
              and result["production_green"] is False and result["human_green"] is False
              and result["reasons"] == [exact] and detail["resolver_reasons"] == resolver_expected
              and detail["resolver_status"] == ("READY" if view else "HOLD"))
        fixture_details.append({"case": name, "positive_control_pass": control_ok,
                                "positive_control": control_detail, "expected_exact_first_reason": exact,
                                "mutation": detail, "pass": baseline_ok and ok,
                                "scope": "SYNTHETIC_CONTROLLED_FIXTURES_ONLY_NOT_LIVE_ADMISSION"})
        fixture_expect(name, ok)

    def negative(name, mutate, exact, state=None, control_state=None, prepare=None, stale_view=False):
        control_ok, control_detail = positive_control(name, prepare, control_state)
        d = copy.deepcopy(data)
        if prepare is not None:
            prepare(d)
        mutate(d)
        code, result = entry(d, state=state, stale_view=stale_view, label=name + ":mutation")
        rejection(name, code, result, exact, control_ok, control_detail, view=stale_view)

    # The original positive routing cases now use only the controlled legacy fixture.
    d = copy.deepcopy(data)
    p = projection(d)
    p["current_task_id"], p["next_task_id"] = ids[0], ids[1]
    work(d)["next_task"] = ids[1]
    p["steps"][1]["status"] = "PENDING"
    p["steps"][1].pop("completion", None)
    code, result = entry(d, label="completed_old_current_advances_to_legal_pending")
    fixture_expect("completed_old_current_advances_to_legal_pending", ready(code, result, ids[1], ids[:1]))
    code2, result2 = entry(d, label="repeat_old_current_does_not_redispatch_done")
    fixture_expect("repeat_old_current_does_not_redispatch_done", ready(code2, result2, ids[1], ids[:1]) and result2 == result)
    negative("unknown_next", lambda d: projection(d).__setitem__("next_task_id", "GENERATION9_RERUN"), "CONTINUATION_CURRENT_OR_NEXT_UNKNOWN")
    negative("invalidated_next", lambda d: projection(d)["steps"][2].__setitem__("status", "CANCELLED"), "CONTINUATION_TASK_NOT_PENDING:" + ids[2])
    negative("unknown_current", lambda d: projection(d).__setitem__("current_task_id", "old-unknown"), "CONTINUATION_CURRENT_OR_NEXT_UNKNOWN")

    def dependency_context(d):
        projection(d).update(current_task_id=ids[2], next_task_id=ids[3])
        work(d)["next_task"] = ids[3]

    def blocked_dep(d):
        projection(d)["steps"][1]["status"] = "PENDING"
        projection(d)["steps"][1].pop("completion", None)

    negative("next_dependency_not_completed", blocked_dep, "CONTINUATION_DEPENDENCY_NOT_DONE:" + ids[1], prepare=dependency_context)
    negative("legacy_next_conflicts", lambda d: work(d).__setitem__("next_task", "obtain governance decision or rewrite history"), "CONTINUATION_LEGACY_NEXT_CONFLICT")
    negative("history_claimed_active", lambda d: projection(d)["historical_sources"][0].__setitem__("disposition", "ACTIVE"), "CONTINUATION_SOURCE_CONFLICT")
    negative("historical_source_changed", lambda d: projection(d)["historical_sources"][0]["evidence"].__setitem__("sha256", "0" * 64), "CONTINUATION_EVIDENCE_DRIFT:" + projection(data)["historical_sources"][0]["evidence"]["path"])
    negative("mtime_policy_rejected", lambda d: projection(d).__setitem__("current_source_policy", "NEWEST_MTIME_WINS"), "CONTINUATION_SOURCE_POLICY_CONFLICT")
    negative("missing_projection", lambda d: work(d).pop("continuation"), "CONTINUATION_CURRENT_PROJECTION_MISSING")
    negative("effective_request_replaced", lambda d: projection(d).__setitem__("effective_request", projection(d)["historical_sources"][0]["evidence"]), "CONTINUATION_EFFECTIVE_REQUEST_CONFLICT")
    negative("action_prose_conflict", lambda d: projection(d)["steps"][2].__setitem__("action", "rerun Generation 9"), "CONTINUATION_ACTION_CONFLICT:" + ids[2])
    negative("wrong_owner", lambda d: work(d).__setitem__("owner_component_id", "made-up-owner"), "CONTINUATION_OWNER_MISMATCH")
    negative("stale_authorization", lambda d: projection(d)["authorization"].__setitem__("sha256", "0" * 64), "CONTINUATION_AUTHORIZATION_SUPERSEDED_OR_UNKNOWN")
    negative("wrong_branch", lambda d: projection(d)["workspace"].__setitem__("branch", "old-branch"), "CONTINUATION_WORKSPACE_IDENTITY_CONFLICT")
    negative("wrong_anchor_tree", lambda d: projection(d)["workspace"].__setitem__("anchor_tree_sha", "0" * 40), "CONTINUATION_ANCHOR_TREE_MISMATCH")
    negative("missing_untracked_bound_file", lambda d: projection(d)["workspace"]["bound_files"].pop(bound_target), "CONTINUATION_UNREVIEWED_WORKTREE_DELTA")
    negative("wrong_live_file_hash", lambda d: projection(d)["workspace"]["bound_files"].__setitem__(bound_target, "0" * 64), "CONTINUATION_EVIDENCE_DRIFT:" + bound_target)
    negative("uid_inventory_changed", lambda d: projection(d)["workspace"].__setitem__("uid_inventory_sha256", "0" * 64), "CONTINUATION_UNTRACKED_UID_DRIFT")
    changed = copy.deepcopy(live)
    changed["delta_paths"].append("scripts/unreviewed.gd")
    negative("same_head_new_uncommitted_path", lambda d: None, "CONTINUATION_UNREVIEWED_WORKTREE_DELTA", state=changed)
    negative("duplicate_task", lambda d: projection(d)["steps"].append(copy.deepcopy(projection(d)["steps"][0])), "CONTINUATION_TASK_ID_OR_STATUS_INVALID")
    negative("removed_task", lambda d: projection(d)["steps"].pop(), "CONTINUATION_TASK_SET_INCOMPLETE")
    negative("dependency_removed", lambda d: projection(d)["steps"][2].__setitem__("dependencies", []), "CONTINUATION_UNAPPROVED_TASK_OR_DEPENDENCIES:" + ids[2])
    negative("dependency_cycle", lambda d: projection(d)["steps"][1].__setitem__("dependencies", [ids[1]]), "CONTINUATION_UNAPPROVED_TASK_OR_DEPENDENCIES:" + ids[1])
    negative("done_without_evidence", lambda d: projection(d)["steps"][0].pop("completion"), "'completion'")
    negative("done_evidence_drift", lambda d: projection(d)["steps"][0]["completion"].__setitem__("sha256", "0" * 64), "CONTINUATION_EVIDENCE_DRIFT:" + projection(data)["steps"][0]["completion"]["path"])
    negative("done_marked_pending_but_completion_present", lambda d: projection(d)["steps"][0].__setitem__("status", "PENDING"), "CONTINUATION_COMPLETION_STATUS_CONFLICT:" + ids[0])
    negative("blocked_selected", lambda d: projection(d)["steps"][2]["blocking_items"].append("needs review"), "CONTINUATION_TASK_BLOCKED:" + ids[2])
    view_reason = "GENERATED_VIEW_STALE:SPACE_SYNDICATE_CURRENT_DEVELOPMENT_STATUS.md"
    negative("stale_generated_view_even_with_marker", lambda d: work(d).__setitem__("status", "IN_PROGRESS"), view_reason, stale_view=True)
    negative("stale_view_of_current_status", lambda d: work(d).__setitem__("priority", "P1"), view_reason, stale_view=True)

    def receipt_negative(name, mutate_receipt, exact):
        control_ok, control_detail = positive_control(name)
        d = copy.deepcopy(data)
        ref = projection(d)["steps"][0]["completion"]
        receipt = json.loads(receipt_bytes[ref["path"]])
        mutate_receipt(receipt)
        raw = c.canonical(receipt)
        ref["sha256"] = c.digest(raw)
        projection(d)["workspace"]["bound_files"][ref["path"]] = ref["sha256"]
        code, result = entry(d, refs={ref["path"]: raw}, label=name + ":mutation")
        rejection(name, code, result, exact, control_ok, control_detail)

    receipt_negative("completion_receipt_failed_check", lambda r: r["checks"][0].__setitem__("exit_code", 1), "CONTINUATION_COMPLETION_CHECK_FAILED:" + ids[0])

    def successor(d, next_id):
        projection(d)["next_task_id"] = next_id
        work(d)["next_task"] = next_id

    negative("next_self_reference", lambda d: successor(d, projection(d)["current_task_id"]), "CONTINUATION_NEXT_NOT_DIRECT_SUCCESSOR")
    negative("next_skips_required_steps", lambda d: successor(d, ids[-1]), "CONTINUATION_NEXT_NOT_DIRECT_SUCCESSOR")
    negative("early_complete_with_unfinished_steps", lambda d: successor(d, None), "CONTINUATION_NEXT_NOT_DIRECT_SUCCESSOR")
    negative("historical_source_removed", lambda d: projection(d)["historical_sources"].pop(), "CONTINUATION_HISTORICAL_SOURCE_SET_CONFLICT")
    negative("historical_projection_removed", lambda d: work(d).pop("historical_projection"), "'historical_projection'")
    negative("historical_projection_rewritten", lambda d: work(d)["historical_projection"]["value"].__setitem__("next_task", "rewritten"), "CONTINUATION_HISTORICAL_PROJECTION_CHANGED")
    negative("historical_milestone_rewritten", lambda d: d["commercial_presentation_milestone"]["historical_snapshot"]["value"].__setitem__("status", "GREEN"), "CONTINUATION_HISTORICAL_MILESTONE_CHANGED")
    detached = copy.deepcopy(live)
    detached.update(branch="", uid_inventory_sha256=c.digest(c.canonical({})), uid_inventory_rows=[], clean_detached_checkout=True)
    code, result = entry(copy.deepcopy(data), state=detached, label="clean_detached_ci_does_not_require_local_uid_files")
    fixture_expect("clean_detached_ci_does_not_require_local_uid_files", ready(code, result))
    dirty_detached = copy.deepcopy(detached)
    dirty_detached["clean_detached_checkout"] = False
    negative("dirty_detached_uid_loss_rejected", lambda d: None, "CONTINUATION_UNTRACKED_UID_DRIFT", state=dirty_detached, control_state=detached)
    receipt_negative("completion_trailing_fail_rejected", lambda r: r["checks"][0].__setitem__("stdout", r["checks"][0]["stdout"] + '\n{"status":"FAIL","failure_count":1}'), "CONTINUATION_COMPLETION_TRAILING_OUTPUT:" + ids[0])

    def mutate_report(receipt, key, value):
        output = receipt["checks"][0]["stdout"]
        parsed, end = json.JSONDecoder().raw_decode(output.lstrip())
        parsed[key] = value
        receipt["checks"][0]["stdout"] = json.dumps(parsed) + output.lstrip()[end:]

    receipt_negative("completion_nonempty_failures_rejected", lambda r: mutate_report(r, "failures", ["test failed"]), "CONTINUATION_COMPLETION_CHECK_UNPROVEN:" + ids[0])
    receipt_negative("completion_boolean_failure_count_rejected", lambda r: mutate_report(r, "failure_count", False), "CONTINUATION_COMPLETION_CHECK_UNPROVEN:" + ids[0])
    d = copy.deepcopy(data)
    next(item for item in d["current_work_items"] if item["work_item_id"] != c.WORK_ID)["next_task"] = "historical wording only"
    code, result = entry(d, label="explicit_historical_rows_not_dispatchable")
    fixture_expect("explicit_historical_rows_not_dispatchable", ready(code, result) and result["selected_task_id"] == baseline_result["selected_task_id"])
    try:
        c.workspace_state(root, "not-a-commit")
        rejected = False
    except ValueError:
        rejected = True
    expect("actual_invalid_anchor_rejected", rejected)
    expect("no_game_or_task_executed", first["executed_task_count"] == 0 and first["read_only"] is True)
    live_names = {"actual_default_gate_passes", "actual_legal_pending_selected"}
    live_failures = [name for name in failures if name in live_names]
    fixture_failures = [name for name in failures if name not in live_names]
    report = {"status": "PASS" if not failures else "FAIL", "case_count": len(results),
              "failure_count": len(failures), "failures": failures, "cases": results,
              "live_baseline_failures": live_failures, "fixture_failures": fixture_failures,
              "live_baseline_failure_preserved": (live_failures == ["actual_default_gate_passes", "actual_legal_pending_selected"]
                                                  and actual["status"] == "FAIL_STATIC"),
              "actual_gate": actual,
              "fixture_scope": "SYNTHETIC_CONTROLLED_FIXTURES_ONLY_NOT_LIVE_ADMISSION",
              "fixture_baseline": {"pass": baseline_ok, "result": baseline_result,
                                   "bound_file_count": len(bindings), "uid_count": len(uid_rows),
                                   "uid_digest": uid_digest, "historical_d3cc_recovered": False,
                                   "actual_workspace_approved": False},
              "fixture_mock_scope": ["workspace snapshot", "two isolated receipt file byte reads",
                                     "outer Registry validation simulated verified", "audit frozen from actual Gate",
                                     "derived-view disk reads", "completion wraps only for call observation"],
              "fixture_details": fixture_details, "fixture_entries": entries,
              "full_selftest_run": True, "production_green": False, "human_green": False,
              "required_gate_changed": False}
    print(json.dumps(report, ensure_ascii=True, indent=2))
    return bool(failures)


def main13_uid_overlay_integration_cases():
    """Real resolver routing with mocked component validators; no admission.

    The successor selftest separately exercises the real record validators.
    These cases prove ordering, key presence, summary handling and the intact
    dirty-worktree barrier. They never rewrite Registry or the live UID map.
    """
    from types import SimpleNamespace

    root = gate.repo_root()
    baseline = copy.deepcopy(gate.load_registry(root))
    work = lambda d: next(w for w in d["current_work_items"] if w["work_item_id"] == c.WORK_ID)
    projection = lambda d: work(d)["continuation"]
    original_workspace = copy.deepcopy(projection(baseline)["workspace"])
    projection(baseline).pop("main_composition_successor", None)
    projection(baseline).pop("development_lane", None)
    projection(baseline)["workspace"].pop("uid_inventory_successor", None)
    live = c.workspace_state(root, original_workspace["anchor_head_sha"])
    absent = object()
    rows = []

    def check(name, condition):
        rows.append({"case": name, "pass": bool(condition),
                     "evidence_kind": "MOCKED_COMPONENT_VALIDATORS_REAL_RESOLVER"})

    def binding(names, label):
        return {name: {"path": "fixture." + label + "." + name + ".json",
                       "sha256": "a" * 64} for name in names}

    main_binding = binding(("authorization", "boundary_successor", "source_successor"), "main13")
    uid_binding = binding(("authorization", "snapshot", "successor"), "uid")
    main_summary = {"scope": "MAIN13_CONTRACT_ONLY", "status": "VERIFIED_COMPONENT_ONLY",
                    "role_count": 13, "current_sources": {"fixture.audit.py": "b" * 64,
                    "fixture.selftest.py": "c" * 64}, "tool_source_count": 8,
                    "historical_full_code_mcp_status": "FAIL_UNPROVEN",
                    "production_green": False, "human_green": False}
    uid_summary = {"scope": "UID_CONTENT_ONLY", "status": "VERIFIED_COMPONENT_ONLY",
                   "uid_count": len(live["uid_inventory_rows"]),
                   "original_uid_inventory_sha256": original_workspace["uid_inventory_sha256"],
                   "effective_uid_inventory_sha256": live["uid_inventory_sha256"],
                   "historical_original_map_status": "UNPROVEN", "workspace_delta_approved": False,
                   "production_green": False, "human_green": False}
    original_uid = original_workspace["uid_inventory_sha256"]
    delta_error = "CONTINUATION_UNREVIEWED_WORKTREE_DELTA"
    uid_error = "CONTINUATION_UNTRACKED_UID_DRIFT"

    def run(main=absent, uid=absent, state=None, main_value=absent, uid_value=absent,
            main_error=None, uid_error_override=None):
        data = copy.deepcopy(baseline)
        current = projection(data)
        if main is not absent:
            current["main_composition_successor"] = copy.deepcopy(main)
        if uid is not absent:
            current["workspace"]["uid_inventory_successor"] = copy.deepcopy(uid)
        current_live = copy.deepcopy(live if state is None else state)
        calls = []

        def verify_main(project, value, project_reader, external_reader):
            calls.append(("main13", copy.deepcopy(value)))
            if main_error:
                raise ValueError(main_error)
            if value != main_binding:
                raise ValueError("FIXTURE_MAIN13_BINDING_REJECTED")
            return copy.deepcopy(main_summary if main_value is absent else main_value)

        def verify_uid(project, workspace, observed, value, project_reader, external_reader):
            calls.append(("uid", copy.deepcopy(value)))
            if uid_error_override:
                raise ValueError(uid_error_override)
            if value != uid_binding:
                raise ValueError("FIXTURE_UID_BINDING_REJECTED")
            if (workspace["uid_inventory_sha256"] != original_uid
                    or observed["uid_inventory_sha256"] != live["uid_inventory_sha256"]
                    or observed.get("uid_inventory_rows") != live["uid_inventory_rows"]):
                raise ValueError("FIXTURE_UID_FRESH_ROWS_REJECTED")
            return copy.deepcopy(uid_summary if uid_value is absent else uid_value)

        with patch.object(c, "workspace_state", return_value=current_live), \
             patch.object(c.successor, "verify_main13_contract_successor", side_effect=verify_main), \
             patch.object(c.successor, "verify_uid_inventory_successor", side_effect=verify_uid), \
             patch.object(c, "completion", side_effect=AssertionError("fixture forbids completion")) as completed, \
             patch.object(c, "apply_development_lane", side_effect=AssertionError("fixture forbids lane selection")) as lane:
            result = c.resolve_continuation(root, data)
        return result, calls, completed.call_count, lane.call_count, current

    def held(result, reason):
        return (result["status"] == "HOLD" and result["selected_task_id"] is None
                and result["executed_task_count"] == 0 and result["completed_task_ids"] == []
                and result["production_green"] is False and result["human_green"] is False
                and result["reasons"] == [reason])

    check("fixture_has_approved_original_uid_guard",
          original_uid == "d3cc942e74a3a7988aa51e43e8b409438a962d3e4c02723663554bf4bc80ea60")
    check("fixture_has_current_uid_drift", live["uid_inventory_sha256"] != original_uid)
    check("fixture_preserves_existing_dirty_delta_hold",
          set(live["delta_paths"]) != set(original_workspace["delta_paths"]))
    check("fresh_rows_reconstruct_same_uid_digest",
          live["uid_inventory_sha256"] == c.digest(c.canonical(
              {row["path"]: row["sha256"] for row in live["uid_inventory_rows"]})))
    check("fresh_rows_have_exact_shape_and_sorted_paths",
          all(set(row) == {"path", "sha256", "size_bytes"}
              and type(row["size_bytes"]) is int for row in live["uid_inventory_rows"])
          and [row["path"] for row in live["uid_inventory_rows"]]
          == sorted(row["path"] for row in live["uid_inventory_rows"]))

    result, calls, done, lane, current = run()
    check("absent_overlays_preserve_original_uid_hold", held(result, uid_error) and not calls)
    result, calls, done, lane, current = run(main=main_binding)
    check("main_component_visible_before_uid_hold",
          held(result, uid_error) and result.get("main_composition_status") == "PASS_CURRENT_CONTRACT_ONLY"
          and result.get("main_composition_successor_summary") == main_summary
          and [call[0] for call in calls] == ["main13"])
    result, calls, done, lane, current = run(uid=uid_binding)
    check("uid_overlay_is_independent_and_only_passes_subguard",
          held(result, delta_error) and result.get("uid_inventory_successor_summary") == uid_summary
          and "main_composition_status" not in result and [call[0] for call in calls] == ["uid"])
    result, calls, done, lane, current = run(main=main_binding, uid=uid_binding)
    check("valid_both_overlays_still_hold_original_dirty_delta", held(result, delta_error))
    check("main_component_validation_precedes_uid_validation",
          [call[0] for call in calls] == ["main13", "uid"])
    check("valid_components_never_complete_or_select_lane", done == 0 and lane == 0)
    check("original_uid_and_nonuid_bindings_are_not_replaced",
          current["workspace"]["uid_inventory_sha256"] == original_workspace["uid_inventory_sha256"]
          and current["workspace"]["delta_paths"] == original_workspace["delta_paths"]
          and current["workspace"]["bound_files"] == original_workspace["bound_files"])

    result, calls, done, lane, current = run(main=None, uid=uid_binding)
    check("explicit_null_main_is_validated_not_ignored",
          held(result, "FIXTURE_MAIN13_BINDING_REJECTED")
          and calls == [("main13", None)] and done == 0 and lane == 0)
    result, calls, done, lane, current = run(main=main_binding, uid=None)
    check("explicit_null_uid_is_validated_not_ignored",
          held(result, "FIXTURE_UID_BINDING_REJECTED")
          and calls[-1] == ("uid", None) and done == 0 and lane == 0)
    for label, main_bad in (("missing_ref", {k: v for k, v in main_binding.items() if k != "authorization"}),
                            ("extra_ref", dict(main_binding, unreviewed={}))):
        result, calls, done, lane, current = run(main=main_bad, uid=uid_binding)
        check("main_" + label + "_cannot_fall_through_uid",
              held(result, "FIXTURE_MAIN13_BINDING_REJECTED")
              and [call[0] for call in calls] == ["main13"])
    for label, uid_bad in (("missing_ref", {k: v for k, v in uid_binding.items() if k != "snapshot"}),
                          ("extra_ref", dict(uid_binding, unreviewed={}))):
        result, calls, done, lane, current = run(main=main_binding, uid=uid_bad)
        check("uid_" + label + "_cannot_override_guard", held(result, "FIXTURE_UID_BINDING_REJECTED"))
    result, calls, done, lane, current = run(main=main_binding, uid=uid_binding,
                                           main_error="FIXTURE_MAIN13_EVIDENCE_DRIFT")
    check("main_verifier_failure_prevents_uid_call",
          held(result, "FIXTURE_MAIN13_EVIDENCE_DRIFT") and len(calls) == 1)
    result, calls, done, lane, current = run(main=main_binding, uid=uid_binding,
                                           uid_error_override="FIXTURE_UID_EVIDENCE_DRIFT")
    check("uid_verifier_failure_retains_component_and_hold",
          held(result, "FIXTURE_UID_EVIDENCE_DRIFT")
          and result.get("main_composition_status") == "PASS_CURRENT_CONTRACT_ONLY"
          and "uid_inventory_successor_summary" not in result)
    for label, value in (("false", False), ("null", None), ("wrong_scope", {"scope": "UID_CONTENT_ONLY", "status": "VERIFIED_COMPONENT_ONLY"})):
        result, calls, done, lane, current = run(main=main_binding, uid=uid_binding, main_value=value)
        check("main_" + label + "_result_rejected",
              held(result, "CONTINUATION_MAIN_COMPOSITION_SUCCESSOR_RESULT"))
    for label, value in (("false", False), ("null", None), ("wrong_status", {"scope": "UID_CONTENT_ONLY", "status": "READY"})):
        result, calls, done, lane, current = run(main=main_binding, uid=uid_binding, uid_value=value)
        check("uid_" + label + "_result_rejected",
              held(result, "CONTINUATION_UID_INVENTORY_SUCCESSOR_RESULT"))
    changed = copy.deepcopy(live)
    changed["uid_inventory_sha256"] = "0" * 64
    result, calls, done, lane, current = run(main=main_binding, uid=uid_binding, state=changed)
    check("changed_live_uid_digest_is_not_reused", held(result, "FIXTURE_UID_FRESH_ROWS_REJECTED"))
    changed = copy.deepcopy(live)
    changed["uid_inventory_rows"][0]["sha256"] = "0" * 64
    result, calls, done, lane, current = run(main=main_binding, uid=uid_binding, state=changed)
    check("changed_live_uid_rows_are_not_reused", held(result, "FIXTURE_UID_FRESH_ROWS_REJECTED"))
    changed = copy.deepcopy(live)
    changed["delta_paths"].append("scripts/unreviewed_overlay_fixture.gd")
    result, calls, done, lane, current = run(main=main_binding, uid=uid_binding, state=changed)
    check("extra_nonuid_delta_still_rejected", held(result, delta_error))

    # Exercise the real workspace reader against byte-only in-memory fixtures.
    # Each path returns different bytes if read again, so matching digest/size
    # plus one call per path proves the rows came from the same sampling pass.
    payloads = {"tests/a_fixture.gd.uid": b"uid://fixture_a\n",
                "tests/z_fixture.gd.uid": b"uid://fixture_z\r\n"}
    reads = {path: 0 for path in payloads}

    def source(project, resource):
        path = resource.removeprefix("res://")
        if path not in payloads:
            raise AssertionError("unexpected fixture source")
        def read_bytes():
            reads[path] += 1
            return payloads[path] if reads[path] == 1 else b"different_second_read"
        return SimpleNamespace(read_bytes=read_bytes)

    def git(project, *args):
        if args[:1] == ("merge-base",):
            return b""
        if args == ("diff", "--name-only", "-z", "a" * 40, "--"):
            return b"tools/fixture.py\0"
        if args == ("ls-files", "--others", "--exclude-standard", "-z"):
            return b"tests/z_fixture.gd.uid\0tests/a_fixture.gd.uid\0"
        if args == ("diff", "--cached", "--name-only", "-z", "--"):
            return b""
        if args == ("branch", "--show-current"):
            return b"fixture.branch\n"
        if args == ("rev-parse", "a" * 40 + "^{tree}"):
            return ("b" * 40 + "\n").encode()
        raise AssertionError("unexpected fixture git call")

    with patch.object(c, "_git_source_paths", return_value=tuple(payloads)), \
         patch.object(c, "_regular_source", side_effect=source), \
         patch.object(c, "git_bytes", side_effect=git):
        sampled = c.workspace_state(root, "a" * 40)
    expected_rows = [{"path": path, "sha256": c.digest(raw), "size_bytes": len(raw)}
                     for path, raw in sorted(payloads.items())]
    check("workspace_uid_rows_use_one_read_per_path", all(count == 1 for count in reads.values()))
    check("workspace_uid_rows_match_same_sampled_bytes", sampled["uid_inventory_rows"] == expected_rows)
    check("workspace_original_uid_digest_matches_same_sampled_rows",
          sampled["uid_inventory_sha256"] == c.digest(c.canonical(
              {row["path"]: row["sha256"] for row in expected_rows})))
    # Deliberately hypothetical in-memory old-guard success. This does not
    # recover the historical d3cc map or approve any real workspace delta.
    # Main-only assumes the old UID digest guard passed; UID-bearing cases use
    # the live rows above and the explicitly mocked finite UID validator.
    original_reader = c.read_ref
    dispatch_error = "CONTINUATION_COMPONENT_SUCCESSORS_DO_NOT_AUTHORIZE_DISPATCH"
    for label, main_value, uid_value in (("main", main_binding, absent),
                                          ("uid", absent, uid_binding),
                                          ("both", main_binding, uid_binding)):
        aligned = copy.deepcopy(live)
        aligned["delta_paths"] = copy.deepcopy(original_workspace["delta_paths"])
        if uid_value is absent:
            aligned["uid_inventory_sha256"] = original_uid
        accepted_bound_paths = []

        def bound_reader(project, ref):
            expected_sha = original_workspace["bound_files"].get(ref.get("path"))
            if (getattr(c.workspace_state, "call_count", 0) > 0
                    and ref == {"path": ref.get("path"), "sha256": expected_sha}
                    and expected_sha is not None):
                accepted_bound_paths.append(ref["path"])
                return b"in_memory_hypothetical_bound_file"
            return original_reader(project, ref)

        with patch.object(c, "read_ref", side_effect=bound_reader):
            result, calls, done, lane, current = run(main=main_value, uid=uid_value, state=aligned)
        summaries_retained = (
            (result.get("main_composition_status") == "PASS_CURRENT_CONTRACT_ONLY"
             and result.get("main_composition_successor_summary") == main_summary)
            if main_value is not absent else "main_composition_status" not in result)
        summaries_retained = summaries_retained and (
            result.get("uid_inventory_successor_summary") == uid_summary
            if uid_value is not absent else "uid_inventory_successor_summary" not in result)
        check(label + "_component_cannot_dispatch_when_old_guards_pass",
              held(result, dispatch_error) and done == 0 and lane == 0 and summaries_retained
              and accepted_bound_paths == list(original_workspace["bound_files"])
              and [call[0] for call in calls] == (["main13"] if label == "main" else
                                                ["uid"] if label == "uid" else ["main13", "uid"]))
    return rows


def main13_uid_overlay_report():
    cases = main13_uid_overlay_integration_cases()
    failures = [row["case"] for row in cases if row["pass"] is not True]
    return {"schema": "space_syndicate.v076.continuation_main13_uid_overlay_selftest.v1",
            "scope": "CONTINUATION_MAIN13_UID_OVERLAY_ONLY",
            "status": "FAIL" if failures else "PASS", "case_count": len(cases),
            "failure_count": len(failures), "failures": failures, "cases": cases,
            "evidence_kind": "MOCKED_COMPONENT_VALIDATORS_REAL_RESOLVER_AND_WORKSPACE_READER",
            "production_green": False, "human_green": False,
            "required_gate_changed": False, "full_selftest_run": False}


if __name__ == "__main__":
    raise SystemExit(main())
