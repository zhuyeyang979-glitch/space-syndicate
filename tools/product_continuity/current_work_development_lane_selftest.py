"""Focused authorized-development negatives; never launches or edits the game."""
from __future__ import annotations
import copy
from contextlib import nullcontext
import json
from pathlib import Path
from unittest.mock import patch
import current_work_continuation as c
import version_continuity_gate as gate



def external_evidence_cases():
    """Current-reader positives and fail-closed boundaries; temporary bytes only."""
    import tempfile
    results = []
    def check(name, condition, kind="actual_reader"):
        results.append({"case": name, "pass": bool(condition), "evidence_kind": kind})
    def accepted(name, ref, expected):
        try:
            check(name, c.external_evidence(ref) == expected)
        except (OSError, ValueError, TypeError):
            check(name, False)
    def rejected(name, ref, token=None, kind="actual_reader"):
        try:
            c.external_evidence(ref)
            check(name, False, kind)
        except (OSError, ValueError, TypeError) as error:
            check(name, token is None or token in str(error), kind)
    old = c.SLICE_EVIDENCE_ROOT / "scoped-assets-021.json"
    old_bytes = old.read_bytes()
    accepted("reader_preserves_actual_frozen_D_evidence", {"path": old.as_posix(), "sha256": c.digest(old_bytes)}, old_bytes)
    check("reader_only_two_exact_authorized_roots", c.SLICE_EVIDENCE_ROOTS == (Path("D:/ss-v076-commercial-slice-goal-001-20260905"), Path("E:/SpaceSyndicateData/evidence")))
    with tempfile.TemporaryDirectory(prefix="reader-negative-", dir=c.SLICE_CURRENT_EVIDENCE_ROOT) as directory:
        base = Path(directory).resolve()
        file = base / "evidence.json"
        first, second = b'{"current":1}\n', b'{"current":2}\n'
        file.write_bytes(first)
        valid = {"path": file.as_posix(), "sha256": c.digest(first)}
        accepted("reader_accepts_current_E_bytes", valid, first)
        file.write_bytes(second)
        rejected("reader_changed_bytes_invalidate_prior_hash", valid, "RAW_DRIFT")
        valid = {"path": file.as_posix(), "sha256": c.digest(second)}
        accepted("reader_accepts_rebound_E_bytes", valid, second)
        for name, value in (("missing_hash", {"path":file.as_posix()}), ("extra_claim", dict(valid, approved=True)), ("boolean_hash", dict(valid,sha256=True)), ("non_string_path", dict(valid,path=1)), ("not_object", [])):
            rejected("reader_"+name, value, "RAW_REFERENCE")
        for name, path in (("relative", "evidence.json"), ("C", "C:/evidence.json"), ("D_outside", "D:/evidence.json"), ("E_temp", "E:/SpaceSyndicateData/temp/evidence.json"), ("E_profiles", "E:/SpaceSyndicateData/profiles/evidence.json"), ("prefix_collision", "E:/SpaceSyndicateData/evidence-evil/evidence.json"), ("traversal", base.as_posix()+"/../evidence.json")):
            rejected("reader_rejects_"+name, {"path":path,"sha256":valid["sha256"]}, "RAW_BOUNDARY")
        rejected("reader_rejects_bad_hash_syntax", dict(valid,sha256="x"*64), "RAW_BOUNDARY")
        rejected("reader_rejects_wrong_hash", dict(valid,sha256="0"*64), "RAW_DRIFT")
        rejected("reader_rejects_directory", dict(valid,path=base.as_posix()), "RAW_BOUNDARY")
        # Inject filesystem metadata responses, never claim these are real OS junction creations.
        for name, predicate, suspect in (("file_symlink","is_symlink",file), ("parent_symlink","is_symlink",base), ("root_junction","is_junction",c.SLICE_CURRENT_EVIDENCE_ROOT)):
            with patch.object(Path,predicate,lambda p,s=suspect:p==s), patch.object(Path,"read_bytes",side_effect=AssertionError("must reject before read")):
                rejected("reader_rejects_"+name,valid,"RAW_BOUNDARY","filesystem_metadata_negative")
        file.unlink()
        rejected("reader_rejects_missing_E_file",valid)
    return results


def source015_marker_only_cases():
    """Focused exact preflight016 raw-run and tool-ref checks; not a full lane run."""
    root = gate.repo_root()
    preflight_ref = c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA
    proof = json.loads(c.read_ref(root, preflight_ref))
    results = []
    def check(name, condition):
        results.append({"case": name, "pass": bool(condition)})
    runs = proof["test_runs"]
    check("exact_preflight016_has_20_bound_runs", len(runs) == 20)
    for number, item in enumerate(runs):
        report = json.loads(c.external_evidence(item["raw_result"]))
        stdout_raw = c.external_evidence(item["stdout_raw"])
        stderr = c.external_evidence(item["stderr_raw"])
        stdout = stdout_raw.decode("utf-8", errors="strict")
        target = report["target_path"]
        check(f"actual_raw_run_{number:02d}",
              target in c.SLICE_TESTS
              and report["stdout_capture"]["sha256"] == c.digest(stdout_raw)
              and report["stderr_capture"]["sha256"] == c.digest(stderr)
              and c.runner_completion_accepted(preflight_ref, report, target, stdout, stderr))
        check(f"duplicate_actual_marker_rejected_{number:02d}",
              not c.runner_completion_accepted(preflight_ref, report, target, stdout + "\n" + stdout.splitlines()[-1], stderr))
        check(f"trailing_actual_output_rejected_{number:02d}",
              not c.runner_completion_accepted(preflight_ref, report, target, stdout + "\nINCOMPLETE", stderr))
    first = runs[0]
    report = json.loads(c.external_evidence(first["raw_result"]))
    stdout = c.external_evidence(first["stdout_raw"]).decode("utf-8", errors="strict")
    target = report["target_path"]
    wrong_preflight = proof["predecessor"]
    check("wrong_preflight_rejects_null_runner_metadata",
          not c.runner_completion_accepted(wrong_preflight, report, target, stdout, b""))
    for field, wrong in (("marker_required", True), ("expected_completion_marker", "forged"),
                         ("marker_found", False), ("marker_found", True)):
        changed = dict(report, **{field: wrong})
        if field == "marker_found" and wrong is True:
            continue  # The pre-existing marker_found=true path remains valid.
        check("wrong_" + field + "_" + str(wrong),
              not c.runner_completion_accepted(preflight_ref, changed, target, stdout, b""))
        missing = dict(report)
        missing.pop(field)
        check("missing_" + field,
              not c.runner_completion_accepted(preflight_ref, missing, target, stdout, b""))
    old_report = dict(report, marker_found=True)
    check("old_marker_found_true_path_remains_valid",
          c.runner_completion_accepted(wrong_preflight, old_report, target, stdout, b""))
    for field, wrong in (("status", "failed"), ("process_exit_code", 1),
                         ("runner_exit_code", 1), ("timed_out", True),
                         ("diagnostic_count", 1), ("script_error_count", 1),
                         ("remaining_project_runtime_process_ids", [1])):
        check("failed_" + field,
              not c.runner_completion_accepted(preflight_ref, dict(report, **{field: wrong}), target, stdout, b""))
    check("nonempty_stderr_rejected",
          not c.runner_completion_accepted(preflight_ref, report, target, stdout, b"error"))
    check("different_target_rejected",
          not c.runner_completion_accepted(preflight_ref, report, "res://tests/unknown.gd", stdout, b""))
    for bad in (b"\xff", b"\xc3", b"\x80"):
        try:
            bad.decode("utf-8", errors="strict")
            valid = True
        except UnicodeDecodeError:
            valid = False
        check("bad_utf8_" + bad.hex() + "_rejected", not valid)
    boundary = json.loads(c.read_ref(root, c.successor.FULL_CODE_BOUNDARY_SUCCESSOR))
    old_ref = {"path": "tools/product_continuity/product_surface_reachability_audit.py",
               "sha256": proof["source_sha256"]["tools/product_continuity/product_surface_reachability_audit.py"]}
    current_ref = {"path": old_ref["path"], "sha256": boundary["current_sources"][old_ref["path"]]}
    chain = json.loads(c.external_evidence(proof["bound_run_evidence"]))
    actual_tool_refs = [row for row in chain["tool_inputs_before_and_after_equal"] if row["path"] == old_ref["path"]]
    tooling = {"path": old_ref["path"], "before_sha256": old_ref["sha256"], "sha256": current_ref["sha256"]}
    check("actual_run_chain_uses_exact_boundary_current_ref", actual_tool_refs == [current_ref])
    check("exact_preflight016_current_ref_resolves_to_itself",
          c.run_chain_tool_ref(preflight_ref, current_ref, tooling) == current_ref
          and c.read_ref(root, current_ref) == (root / current_ref["path"]).read_bytes())
    check("old_preimage_still_maps_to_proved_current",
          c.run_chain_tool_ref(preflight_ref, old_ref, tooling) == current_ref)
    for name, preflight, ref in (("third_hash", preflight_ref, dict(current_ref, sha256="0" * 64)),
                                 ("wrong_preflight", wrong_preflight, current_ref)):
        try:
            c.run_chain_tool_ref(preflight, ref, tooling)
            rejected = False
        except ValueError as error:
            rejected = "FULL_CODE_START_BASELINE_TOOL_PREIMAGE" in str(error)
        check(name + "_current_ref_rejected", rejected)
    preflight017 = c.successor.PREFLIGHT017_CURRENT_AUDIT
    tooling017 = dict(tooling, current_pin_preflight=preflight017)
    check("exact_preflight017_current_ref_resolves_to_itself",
          c.run_chain_tool_ref(preflight017, current_ref, tooling017) == current_ref)
    check("preflight017_old_boundary_preimage_resolves_to_current",
          c.run_chain_tool_ref(preflight017, old_ref, tooling017) == current_ref)
    for name, selected, ref in (
        ("preflight017_third_hash", preflight017, dict(current_ref, sha256="0" * 64)),
        ("preflight017_wrong_preflight", wrong_preflight, current_ref),
        ("preflight017_missing_verified_identity", preflight017, current_ref),
    ):
        try:
            c.run_chain_tool_ref(selected, ref,
                tooling if name == "preflight017_missing_verified_identity" else tooling017)
            rejected = False
        except ValueError as error:
            rejected = "FULL_CODE_START_BASELINE_TOOL_PREIMAGE" in str(error)
        check(name + "_rejected", rejected)
    try:
        c.successor.verify_full_code_start_lane(None,
            {"preflight": preflight017}, None, None)
        missing_binding_rejected = False
    except ValueError as error:
        missing_binding_rejected = "FULL_CODE_START_LANE_SCOPE" in str(error)
    check("preflight017_missing_lane_binding_rejected", missing_binding_rejected)
    preflight018 = c.successor.PREFLIGHT018_CURRENT_PLAYABLE_STAGE
    tooling018 = dict(tooling, current_pin_preflight=preflight018)
    check("exact_preflight018_current_ref_resolves_to_itself",
          c.run_chain_tool_ref(preflight018, current_ref, tooling018) == current_ref)
    check("preflight018_old_boundary_preimage_resolves_to_current",
          c.run_chain_tool_ref(preflight018, old_ref, tooling018) == current_ref)
    for name, selected, ref, verified_tooling in (
        ("preflight018_third_hash", preflight018, dict(current_ref, sha256="0" * 64), tooling018),
        ("preflight018_wrong_preflight", preflight017, current_ref, tooling018),
        ("preflight018_missing_verified_identity", preflight018, current_ref, tooling),
        ("preflight018_wrong_pin", preflight018, current_ref,
         dict(tooling, current_pin_preflight=preflight017)),
    ):
        try:
            c.run_chain_tool_ref(selected, ref, verified_tooling)
            rejected = False
        except ValueError as error:
            rejected = "FULL_CODE_START_BASELINE_TOOL_PREIMAGE" in str(error)
        check(name + "_rejected", rejected)
    try:
        c.successor.verify_full_code_start_lane(None,
            {"preflight": preflight018}, None, None)
        missing_binding_rejected = False
    except ValueError as error:
        missing_binding_rejected = "FULL_CODE_START_LANE_SCOPE" in str(error)
    check("preflight018_missing_lane_binding_rejected", missing_binding_rejected)
    preflight019 = c.successor.PREFLIGHT019_CURRENT_DECK_FEEDBACK
    tooling019 = dict(tooling, current_pin_preflight=preflight019)
    check("exact_preflight019_current_ref_resolves_to_itself",
          c.run_chain_tool_ref(preflight019, current_ref, tooling019) == current_ref)
    check("preflight019_old_boundary_preimage_resolves_to_current",
          c.run_chain_tool_ref(preflight019, old_ref, tooling019) == current_ref)
    for name, selected, ref, verified_tooling in (
        ("preflight019_third_hash", preflight019, dict(current_ref, sha256="0" * 64), tooling019),
        ("preflight019_wrong_preflight", preflight018, current_ref, tooling019),
        ("preflight019_missing_verified_identity", preflight019, current_ref, tooling),
        ("preflight019_wrong_pin", preflight019, current_ref,
         dict(tooling, current_pin_preflight=preflight018)),
    ):
        try:
            c.run_chain_tool_ref(selected, ref, verified_tooling)
            rejected = False
        except ValueError as error:
            rejected = "FULL_CODE_START_BASELINE_TOOL_PREIMAGE" in str(error)
        check(name + "_rejected", rejected)
    try:
        c.successor.verify_full_code_start_lane(None,
            {"preflight": preflight019}, None, None)
        missing_binding_rejected = False
    except ValueError as error:
        missing_binding_rejected = "FULL_CODE_START_LANE_SCOPE" in str(error)
    check("preflight019_missing_lane_binding_rejected", missing_binding_rejected)
    check("preflight016_historical_source_pin_unchanged",
          proof["source_sha256"][old_ref["path"]] == old_ref["sha256"])
    return results


_LIVE_BASELINE_CASES = frozenset({
    "actual_lane_selected", "actual_release_still_false", "unmodified_current_envelope_control",
})
_FIXTURE_SCOPE = "SYNTHETIC_CONTROLLED_FIXTURES_ONLY_NOT_LIVE_ADMISSION"


class _FiniteDevelopmentFixture:
    """Memory-only product proof; no new runs, files or current qualification.

    Only real historical auth016/preflight020 proof services are cached after
    strict historical validation. The real outer validator still checks their
    finite binding. Inner tests isolate graph selection, product/engine bytes,
    input rows and result envelopes; live current checks never use adapters.
    """

    def __init__(self, root, projection, original):
        self.root = root
        self.real_ref, self.real_external = c.read_ref, c.external_evidence
        self.real_outer, self.real_run_chain = c.successor.verify_full_code_start_lane, c.run_chain_tool_ref
        self.real_read_bytes = Path.read_bytes
        self.project, self.external = {}, {}
        self.logical_root = "E:/SpaceSyndicateData/evidence/__in_memory_development_fixture_v2__"
        c.successor._verify_main13_history(root, self.real_ref, self.real_external)
        auth_ref = c.successor.FULL_CODE_SOURCE021_AUTH
        self.auth = c.successor.full_code_start_authorization(root, self.real_ref, auth_ref)
        source_path = self.auth["source_successor_path"]
        self.source_ref = {"path": source_path, "sha256": projection["workspace"]["bound_files"][source_path]}
        self.binding = {"authorization": auth_ref, "boundary_successor": c.successor.FULL_CODE_BOUNDARY_SUCCESSOR,
                        "source_successor": self.source_ref}
        self.outer_lane = copy.deepcopy(projection["development_lane"])
        self.outer_lane.update(preflight=copy.deepcopy(self.auth["preflight"]),
                               full_code_start_revalidation=copy.deepcopy(self.binding))
        self.boundary = json.loads(self.real_ref(root, self.binding["boundary_successor"]))
        anchor = json.loads(self.real_ref(root, self.auth["boundary_completion_anchor"]))
        self.boundary_drift = {p: h for p, h in anchor["source_sha256"].items()
                               if self.boundary["current_sources"].get(p) != h}
        source = json.loads(self.real_ref(root, self.source_ref))
        anchor = json.loads(self.real_ref(root, c.successor.COMPLETION_ANCHOR))
        self.source_drift = {p: h for p, h in anchor["source_sha256"].items()
                             if p in source["current_sources"] and source["current_sources"][p] != h}
        self.expected_tooling = {
            "path": self.auth["baseline_tool_path"], "before_sha256": self.auth["baseline_tool_before_sha256"],
            "sha256": self.boundary["current_sources"][self.auth["baseline_tool_path"]],
            "source_successor": self.source_ref, "current_pin_preflight": self.auth["preflight"]}
        self.verified_tooling = self.verify_outer()
        audit_bytes = self.real_external({
            "path": "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/main13-uid995-successor-20261017T040818Z/BEFORE-01.bytes",
            "sha256": self.verified_tooling["sha256"]})
        asset_tools = ("tools/assets/validate_asset_registry.py", "tools/assets/run_asset_registry_gate.py",
                       "tools/assets/query_asset_registry.py")
        registry_path = "docs/product/SPACE_SYNDICATE_ASSET_REFERENCE_REGISTRY.json"
        notices_path = "THIRD_PARTY_NOTICES.generated.md"
        dependencies = {"scenes/ui/v076/V076DeckLifecyclePresentation.tscn"} | {
            p for p in c.SLICE_ASSETS if p.endswith(".png")}
        paths = {p[6:] for p in c.SLICE_TESTS} | c.SLICE_ASSETS | dependencies | {
            "project.godot", "scenes/main.tscn", "scripts/presentation/v076_deck_lifecycle_presentation.gd",
            "scripts/runtime/menu_lifecycle_application_flow_controller.gd", "tools/invoke_godot_test.ps1",
            self.verified_tooling["path"], registry_path, notices_path, *asset_tools}
        for path in paths:
            self.project[path] = audit_bytes if path == self.verified_tooling["path"] else (
                "SYNTHETIC UNIT FIXTURE ONLY\n" + path + "\n").encode()
        self.inputs = [{"path": path, "sha256": c.digest(raw), "size_bytes": len(raw)}
                       for path, raw in sorted(self.project.items())
                       if path in c.SLICE_EXACT or path.startswith(c.SLICE_PREFIXES)]
        input_ref = self.store("inputs.json", c.canonical({
            "fixture_only": True, "files": self.inputs, "files_sha256": c.digest(c.canonical(self.inputs))}))
        asset_output = "\n".join((
            "ASSET_REGISTRY_GATE|validator_exit=0|query_exit=0",
            "ASSET_LICENSE_GATE|" + json.dumps({
                "status": "PASS", "failures": [], "attribution_required_but_missing_count": 0,
                "reference_only_production_import_count": 0, "unknown_license_production_use_count": 0,
                "unregistered_production_asset_count": 0}),
            "ASSET_REGISTRY_QUERY_SELFTEST|" + json.dumps({
                "status": "PASS", "failures": [], "license_unverified_commercial_result_count": 0,
                "unknown_asset_query_false_accept_count": 0}))) + "\n"
        review = {
            "fixture_only": True, "commercial_acceptance": False,
            "actual_entry_results": [{"command": ["SYNTHETIC_NOT_EXECUTED", "-B", "tools/assets/run_asset_registry_gate.py"],
                                      "exit_code": 0, "stdout": asset_output, "stderr": "",
                                      "stdout_sha256": c.digest(asset_output.encode()), "stderr_sha256": c.digest(b"")}],
            "existing_tool_references": [self.project_ref(path) for path in asset_tools],
            "registry_reference": {"path": str(root / registry_path), "sha256": c.digest(self.project[registry_path])},
            "notices_reference": {"path": str(root / notices_path), "sha256": c.digest(self.project[notices_path])},
            "dependencies": [{"path": "res://" + path, "sha256": c.digest(self.project[path])}
                             for path in sorted(dependencies)],
            "summary": {"direct_three_deck_icons_verified": True, "static_missing_count": 0,
                        "unclosed_asset_leaf_count": 1,
                        "assets_without_complete_exact_registry_facts": ["SYNTHETIC_OPEN_LEAF"]}}
        asset_ref = self.store("asset-review.json", c.canonical(review))
        tests, runs = [], []
        for index, entry in enumerate(original["test_runs"]):
            # Retained marker bytes are parser fixtures, never new process results.
            historical = json.loads(self.real_external(entry["raw_result"]))
            stdout, stderr = self.real_external(entry["stdout_raw"]), self.real_external(entry["stderr_raw"])
            target = historical["target_path"]
            out_ref = self.store(f"test-{index:02d}-stdout.txt", stdout)
            err_ref = self.store(f"test-{index:02d}-stderr.txt", stderr)
            report = {
                "fixture_only": True, "status": "passed", "target_type": "script", "target_path": target,
                "project_path": str(root),
                "command_arguments": ["--headless", "--path", str(root), "--log-file",
                                      self.logical_root + "/not-written.log", "--script", target],
                "test_arguments": [], "process_exit_code": 0, "runner_exit_code": 0, "timed_out": False,
                "remaining_project_runtime_process_ids": [], "script_error_count": 0, "diagnostic_count": 0,
                "marker_required": True, "marker_found": True,
                "expected_completion_marker": stdout.decode("utf-8").strip().splitlines()[-1],
                "stdout_capture": {"capture_complete": True, "sha256": c.digest(stdout), "byte_length": len(stdout)},
                "stderr_capture": {"capture_complete": True, "sha256": c.digest(stderr), "byte_length": len(stderr)}}
            result_ref = self.store(f"test-{index:02d}-result.json", c.canonical(report))
            tests.append({"raw_result": result_ref, "stdout_raw": out_ref, "stderr_raw": err_ref})
            runs.append({"target_path": target, "result_json": result_ref, "stdout_raw": out_ref, "stderr_raw": err_ref})
        if {json.loads(self.external[t["raw_result"]["path"]])["target_path"] for t in tests} != c.SLICE_TESTS:
            raise ValueError("FIXTURE_TEST_TARGET_SET")
        old_chain = json.loads(self.real_external(original["bound_run_evidence"]))
        engine = [ref for ref in old_chain["tool_inputs_before_and_after_equal"] if Path(ref["path"]).is_absolute()]
        if len(engine) != 1:
            raise ValueError("FIXTURE_ENGINE_REFERENCE_COUNT")
        self.engine_path, self.engine_bytes = Path(engine[0]["path"]).resolve(), b"SYNTHETIC ENGINE BYTES; NEVER EXECUTED\n"
        chain = {
            "fixture_only": True, "before_after_complete_payload_equal": True,
            "input_before": input_ref, "input_after": input_ref, "runs": runs,
            "tool_inputs_before_and_after_equal": [
                self.project_ref("tools/invoke_godot_test.ps1"), self.project_ref(self.verified_tooling["path"]),
                {"path": engine[0]["path"], "sha256": c.digest(self.engine_bytes)}]}
        self.proof = {
            "fixture_only": True, "task_id": c.DEVELOPMENT_TASK, "status": "PASS_AFFECTED_BASELINE_ONLY",
            "historical_full_code_mcp_status": "FAIL_UNPROVEN", "required_gate_complete": False,
            "asset_release_complete": False, "production_green": False, "human_green": False,
            "source_sha256": {path: c.digest(raw) for path, raw in self.project.items()},
            "bound_run_evidence": self.store("bound-runs.json", c.canonical(chain)),
            "inputs_before": copy.deepcopy(input_ref), "inputs_after": copy.deepcopy(input_ref), "test_runs": tests,
            "asset_scope": {"new_asset_count": 0, "status": "FIXED_DECK_ICONS_VERIFIED_DYNAMIC_SCOPE_OPEN",
                            "bound_paths": [self.project_ref(path) for path in sorted(c.SLICE_ASSETS)], "review": asset_ref}}
        self.projection = copy.deepcopy(projection)
        self.projection["development_lane"] = copy.deepcopy(self.outer_lane)
        self.base = {"status": "READY", "selected_task_id": "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE",
                     "completed_task_ids": list(c.COMPLETION_CHECKS)}

    def store(self, name, raw):
        path = self.logical_root + "/" + name
        if path in self.external:
            raise ValueError("FIXTURE_DUPLICATE_EXTERNAL_PATH")
        self.external[path] = raw
        return {"path": path, "sha256": c.digest(raw)}

    def project_ref(self, path):
        return {"path": path, "sha256": c.digest(self.project[path])}

    def verify_outer(self):
        def boundary(root, task, drift, reference, read_ref, read_external):
            if (root != self.root or task != {"task_id": self.auth["boundary_task_id"],
                    "completion": self.auth["boundary_completion_anchor"]}
                    or drift != self.boundary_drift or reference != self.binding["boundary_successor"]):
                raise ValueError("FIXTURE_HISTORICAL_BOUNDARY_SCOPE")
            return copy.deepcopy(self.boundary["current_sources"])
        def source(root, task, drift, reference, read_ref, read_external, check_live=True):
            if (root != self.root or task != {"task_id": "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR",
                    "completion": c.successor.COMPLETION_ANCHOR}
                    or drift != self.source_drift or reference != self.source_ref or check_live is not True):
                raise ValueError("FIXTURE_HISTORICAL_SOURCE_SCOPE")
            # Historical raw/review/check verification completed in __init__;
            # this private service intentionally makes no current-source claim.
            return None
        with patch.object(c.successor, "verify_boundary_successor", side_effect=boundary), \
                patch.object(c.successor, "verify_completion_successor", side_effect=source):
            resolved = self.real_outer(self.root, copy.deepcopy(self.outer_lane), self.real_ref, self.real_external)
        if resolved != self.expected_tooling:
            raise ValueError("FIXTURE_FINITE_OUTER_RESULT")
        return copy.deepcopy(resolved)

    def _resolve_fixture(self, registry, projection, overlay, mutate, complete_graph=False):
        """Synthetic outer context; real resolver and real lane inner validators."""
        if overlay not in {"none", "main", "uid", "both"}:
            raise AssertionError("FIXTURE_RESOLVER_OVERLAY_SCOPE")
        data = copy.deepcopy(registry)
        work = next(w for w in data["current_work_items"] if w["work_item_id"] == c.WORK_ID)
        work["continuation"] = projection
        ws = projection["workspace"]
        projection.pop("main_composition_successor", None)
        ws.pop("uid_inventory_successor", None)
        ids = list(c.REQUIRED_DEPENDENCIES)
        if (projection["current_task_id"] != ids[1] or projection["next_task_id"] != ids[2]
                or work["next_task"] != ids[2]
                or [task["status"] for task in projection["steps"]] !=
                   ["DONE", "DONE", "PENDING", "BLOCKED", "BLOCKED", "BLOCKED", "BLOCKED"]):
            raise AssertionError("FIXTURE_RESOLVER_CURSOR_SCOPE")
        ws["bound_files"] = {path: c.digest(raw) for path, raw in sorted(self.project.items())}
        ws["delta_paths"] = sorted(ws["bound_files"])
        uid_path, uid_raw = "tests/__synthetic_resolver_fixture__.gd.uid", b"uid://synthetic-fixture-only\n"
        uid_rows = [{"path": uid_path, "sha256": c.digest(uid_raw), "size_bytes": len(uid_raw)}]
        ws["uid_inventory_sha256"] = c.digest(c.canonical({uid_path: c.digest(uid_raw)}))
        live = {"branch": ws["branch"], "anchor_tree": ws["anchor_tree_sha"],
                "clean_detached_checkout": False, "delta_paths": list(ws["delta_paths"]),
                "uid_inventory_sha256": ws["uid_inventory_sha256"], "uid_inventory_rows": uid_rows}
        work["latest_commit"], work["current_branch"] = ws["anchor_head_sha"], ws["branch"]

        def binding(label, names):
            return {name: {"path": f"fixture.{label}.{name}.json",
                           "sha256": c.digest(f"{label}:{name}".encode())} for name in names}
        main_ref = binding("main", ("authorization", "boundary_successor", "source_successor"))
        uid_ref = binding("uid", ("authorization", "snapshot", "successor"))
        if overlay in {"main", "both"}:
            projection["main_composition_successor"] = copy.deepcopy(main_ref)
        if overlay in {"uid", "both"}:
            ws["uid_inventory_successor"] = copy.deepcopy(uid_ref)
        old = {"current_work_items": [copy.deepcopy(work["historical_projection"]["value"])],
               "commercial_presentation_milestone":
                   copy.deepcopy(data["commercial_presentation_milestone"]["historical_snapshot"]["value"])}
        history_anchor = work["historical_projection"]["source_anchor"]
        if complete_graph:
            for task in projection["steps"]:
                task["status"] = "DONE"
                task["blocking_items"] = []
                task["completion"] = {
                    "path": "fixture.complete." + task["task_id"] + ".json",
                    "sha256": c.digest(("complete:" + task["task_id"]).encode()),
                }
            projection["current_task_id"] = ids[-1]
            projection["next_task_id"] = None
            work["next_task"] = None
        completed = {task["task_id"]: (
            copy.deepcopy(task["completion"]),
            copy.deepcopy(task.get("source_successor") if task["task_id"] == ids[0]
                          else work.get("active_delta_revalidation", {}).get("source_successor")))
            for task in projection["steps"]
            if task["task_id"] in (ids if complete_graph else c.COMPLETION_CHECKS)}
        if mutate is not None:
            mutate(projection, live)  # After setup: never heal a negative's lane/ref fields.

        def git(project, *args):
            if project != self.root:
                raise AssertionError("FIXTURE_RESOLVER_GIT_ROOT")
            if args == ("merge-base", "--is-ancestor", history_anchor, "HEAD"):
                return b""
            if args == ("show", history_anchor + ":" + c.REGISTRY):
                return c.canonical(old)
            raise AssertionError("FIXTURE_RESOLVER_GIT_SCOPE")
        def observed(project, anchor):
            if project != self.root or anchor != ws["anchor_head_sha"]:
                raise AssertionError("FIXTURE_RESOLVER_WORKSPACE_SCOPE")
            return copy.deepcopy(live)
        def complete(project, task, source_successor=None):
            expected = completed.get(task["task_id"])
            if (project != self.root or expected is None or task["status"] != "DONE"
                    or (task.get("completion"), source_successor) != expected):
                raise AssertionError("FIXTURE_RESOLVER_COMPLETION_SCOPE")
            # Synthetic prerequisite only; this does not prove historical checks.
        def main_component(project, value, reader, external_reader):
            if project != self.root or value != main_ref:
                raise AssertionError("FIXTURE_RESOLVER_MAIN_COMPONENT_SCOPE")
            return {"scope": "MAIN13_CONTRACT_ONLY", "status": "VERIFIED_COMPONENT_ONLY",
                    "historical_full_code_mcp_status": "FAIL_UNPROVEN",
                    "production_green": False, "human_green": False}
        def uid_component(project, workspace, observed_live, value, reader, external_reader):
            if (project != self.root or value != uid_ref
                    or workspace["uid_inventory_sha256"] != live["uid_inventory_sha256"]
                    or observed_live != live):
                raise AssertionError("FIXTURE_RESOLVER_UID_COMPONENT_SCOPE")
            return {"scope": "UID_CONTENT_ONLY", "status": "VERIFIED_COMPONENT_ONLY",
                    "uid_count": 1, "workspace_delta_approved": False,
                    "historical_original_map_status": "UNPROVEN",
                    "production_green": False, "human_green": False}
        with patch.object(c, "git_bytes", side_effect=git), \
                patch.object(c, "workspace_state", side_effect=observed), \
                patch.object(c, "completion", side_effect=complete), \
                patch.object(c.successor, "verify_main13_contract_successor", side_effect=main_component), \
                patch.object(c.successor, "verify_uid_inventory_successor", side_effect=uid_component):
            return c.resolve_continuation(self.root, data)

    def run(self, projection=None, proof=None, result=None, *, isolate=True, refresh_outer=False,
            resolver_registry=None, resolver_overlay="both", resolver_mutate=None,
            resolver_complete_graph=False):
        projection = copy.deepcopy(self.projection if projection is None else projection)
        proof = copy.deepcopy(self.proof if proof is None else proof)
        result = copy.deepcopy(self.base if result is None else result)
        payload = c.canonical(proof)
        changed_ref = {"path": self.auth["preflight"]["path"], "sha256": c.digest(payload)}
        projection["development_lane"]["preflight"] = changed_ref
        projection["development_lane"]["registered_preflights"] = [changed_ref]
        outer_calls = 0
        def read(project, reference):
            if reference["path"] in self.project:
                raw = self.project[reference["path"]]
                if c.digest(raw) != reference["sha256"]:
                    raise ValueError("CONTINUATION_EVIDENCE_DRIFT:" + reference["path"])
                return raw
            return self.real_ref(project, reference)
        def external(reference):
            if reference["path"] in self.external:
                raw = self.external[reference["path"]]
                if c.digest(raw) != reference["sha256"]:
                    raise ValueError("DEVELOPMENT_LANE_RAW_DRIFT:" + reference["path"])
                return raw
            return self.real_external(reference)
        def selected(project, lane, reader):
            if (project != self.root or lane["preflight"] != changed_ref
                    or lane["registered_preflights"] != [changed_ref]):
                raise ValueError("FIXTURE_PREFLIGHT_SELECTION_SCOPE")
            return json.loads(payload), []  # Outer graph/MCP deltas are outside this inner unit scope.
        def outer(project, lane, reader, external_reader):
            nonlocal outer_calls
            outer_calls += 1
            if (project != self.root or lane.get("preflight") != changed_ref
                    or lane.get("full_code_start_revalidation") != self.binding):
                raise ValueError("FIXTURE_VERIFIED_OUTER_ISOLATION_SCOPE")
            return self.verify_outer() if refresh_outer else copy.deepcopy(self.verified_tooling)
        def tool_pin(preflight, reference, tooling):
            if (preflight == changed_ref and tooling == self.verified_tooling
                    and reference == {"path": tooling["path"], "sha256": tooling["sha256"]}):
                return self.real_run_chain(self.auth["preflight"], reference, tooling)
            return self.real_run_chain(preflight, reference, tooling)
        def read_bytes(path):
            return self.engine_bytes if path.resolve() == self.engine_path else self.real_read_bytes(path)
        outer_context = patch.object(c.successor, "verify_full_code_start_lane", side_effect=outer) if isolate else nullcontext()
        try:
            with patch.object(c, "read_ref", side_effect=read), \
                    patch.object(c, "external_evidence", side_effect=external), \
                    patch.object(c, "slice_inputs", side_effect=lambda project: copy.deepcopy(self.inputs)), \
                    patch.object(c.successor, "selected_preflight", side_effect=selected), \
                    patch.object(c, "run_chain_tool_ref", side_effect=tool_pin), \
                    patch.object(Path, "read_bytes", autospec=True, side_effect=read_bytes), outer_context:
                if resolver_registry is None:
                    c.apply_development_lane(self.root, projection, result)
                else:
                    result = self._resolve_fixture(
                        resolver_registry, projection, resolver_overlay, resolver_mutate,
                        resolver_complete_graph)
            return None, result, outer_calls
        except (OSError, ValueError, KeyError, TypeError, AssertionError) as error:
            return type(error).__name__ + ":" + str(error), result, outer_calls



def resolver_lane_integration_cases(fixture, registry, setup_error=None):
    """Routing only: synthetic outer evidence; real resolver and lane validators."""
    rows = []
    incomplete = ("required_gate_complete", "asset_release_complete", "slice_candidate_complete")
    green = ("production_green", "human_green")

    def execute(overlay="both", mutate=None, proof_mutate=None, complete_graph=False):
        if fixture is None:
            return setup_error or "FIXTURE_NOT_AVAILABLE", {}, 0
        proof = copy.deepcopy(fixture.proof)
        try:
            if proof_mutate is not None:
                proof_mutate(proof)
            return fixture.run(proof=proof, resolver_registry=registry,
                               resolver_overlay=overlay, resolver_mutate=mutate,
                               resolver_complete_graph=complete_graph)
        except (OSError, ValueError, KeyError, TypeError, AssertionError, StopIteration) as error:
            return type(error).__name__ + ":" + str(error), {}, 0

    def read_only(result):
        return (result.get("read_only") is True
                and type(result.get("executed_task_count")) is int
                and result["executed_task_count"] == 0
                and all(result.get(key) is False for key in green))

    def ready(error, result, outer_calls):
        return (error is None and read_only(result) and outer_calls == 1
                and result.get("status") == "READY"
                and result.get("selected_task_id") == c.DEVELOPMENT_TASK
                and result.get("selection_kind") == "DEVELOPMENT_ONLY_NOT_RELEASE"
                and result.get("acceptance_chain_selected_task_id") ==
                    "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE"
                and result.get("development_authorization") == c.LAYERED_AUTH_REF
                and result.get("historical_full_code_mcp_status") == "FAIL_UNPROVEN"
                and result.get("completed_task_ids") == list(c.COMPLETION_CHECKS)
                and all(result.get(key) is False for key in incomplete))

    def held(error, result, token):
        return (error is None and read_only(result)
                and result.get("status") == "HOLD" and result.get("selected_task_id") is None
                and result.get("reasons") == [token]
                # Early HOLD has no completed lane receipt. Absence is recorded,
                # never reported as an observed false value.
                and all(key not in result or result[key] is False for key in incomplete))

    def check(name, passed, error, result, outer_calls, expected_reason=None,
              expected_outer_calls=None):
        rows.append({
            "case": name, "pass": bool(passed), "evidence_kind": _FIXTURE_SCOPE,
            "target_logic": "REAL_RESOLVER_AND_REAL_DEVELOPMENT_LANE",
            "outer_context": "SYNTHETIC_GIT_WORKSPACE_COMPONENTS_AND_COMPLETION_PREREQUISITES",
            "selected_preflight_graph": "EXISTING_INNER_FIXTURE_ISOLATION_NOT_GRAPH_PROOF",
            "actual_error": error, "actual_status": result.get("status"),
            "actual_reasons": result.get("reasons"), "expected_reason": expected_reason,
            "outer_call_count": outer_calls, "expected_outer_call_count": expected_outer_calls,
            "observed_flags": {key: result[key] if key in result else "ABSENT_ON_HOLD"
                               for key in (*incomplete, *green)},
            "current_workspace_admitted": False, "new_product_execution_claimed": False,
        })

    for overlay in ("none", "main", "uid", "both"):
        error, result, calls = execute(overlay)
        components_match = (
            ("main_composition_successor_summary" in result) == (overlay in {"main", "both"})
            and ("uid_inventory_successor_summary" in result) == (overlay in {"uid", "both"}))
        check("resolver_lane_" + overlay + "_positive",
              ready(error, result, calls) and components_match, error, result, calls)

    def missing_completed(projection, live):
        task = projection["steps"][1]
        task["status"] = "PENDING"
        task.pop("completion", None)

    presentation = "scripts/presentation/v076_deck_lifecycle_presentation.gd"
    raw_path = (fixture.proof["test_runs"][0]["raw_result"]["path"]
                if fixture is not None else "<fixture-unavailable>")
    negatives = [
        ("missing_lane", lambda p, live: p.pop("development_lane"), None,
         "CONTINUATION_COMPONENT_SUCCESSORS_DO_NOT_AUTHORIZE_DISPATCH"),
        ("null_lane", lambda p, live: p.__setitem__("development_lane", None), None,
         "DEVELOPMENT_LANE_SCHEMA"),
        ("wrong_authorization",
         lambda p, live: p["development_lane"]["authorization"].__setitem__("sha256", "0" * 64),
         None, "DEVELOPMENT_LANE_AUTHORIZATION"),
        ("wrong_task",
         lambda p, live: p["development_lane"].__setitem__("task_id", "V076_REQUIRED_GATE_SUCCESSOR_CLOSURE"),
         None, "DEVELOPMENT_LANE_AUTHORIZATION"),
        ("false_green", None, lambda proof: proof.__setitem__("required_gate_complete", True),
         "DEVELOPMENT_LANE_FALSE_GREEN"),
        ("missing_source", None, lambda proof: proof["source_sha256"].pop(presentation),
         "DEVELOPMENT_LANE_SOURCE_COVERAGE"),
        ("source_hash_drift", None,
         lambda proof: proof["source_sha256"].__setitem__(presentation, "0" * 64),
         "CONTINUATION_EVIDENCE_DRIFT:" + presentation),
        ("missing_test", None, lambda proof: proof["test_runs"].pop(),
         "DEVELOPMENT_LANE_TEST_COVERAGE"),
        ("raw_hash_drift", None,
         lambda proof: proof["test_runs"][0]["raw_result"].__setitem__("sha256", "0" * 64),
         "DEVELOPMENT_LANE_RAW_DRIFT:" + raw_path),
        ("input_hash_drift", None,
         lambda proof: proof["inputs_after"].__setitem__("sha256", "0" * 64),
         "DEVELOPMENT_LANE_INPUT_CHAIN_CONFLICT"),
        ("missing_completed_prerequisite", missing_completed, None,
         "DEVELOPMENT_LANE_COMMON_PREREQUISITE"),
        ("extra_delta_path",
         lambda p, live: live["delta_paths"].append("scripts/__unreviewed_resolver_fixture__.gd"),
         None, "CONTINUATION_UNREVIEWED_WORKTREE_DELTA"),
    ]
    expected_outer_calls = {
        "missing_lane": 0, "null_lane": 0, "wrong_authorization": 0, "wrong_task": 0,
        "false_green": 0, "missing_source": 1, "source_hash_drift": 1,
        "missing_test": 1, "raw_hash_drift": 1, "input_hash_drift": 1,
        "missing_completed_prerequisite": 0, "extra_delta_path": 0,
    }
    for name, mutate, proof_mutate, token in negatives:
        error, result, calls = execute()
        positive = ready(error, result, calls)
        check("resolver_lane_" + name + "_same_fixture_positive",
              positive, error, result, calls)
        if positive:
            error, result, calls = execute(mutate=mutate, proof_mutate=proof_mutate)
        else:
            error, result, calls = "BLOCKED_BY_SAME_FIXTURE_POSITIVE", {}, 0
        check("resolver_lane_" + name + "_rejected",
              positive and held(error, result, token) and calls == expected_outer_calls[name],
              error, result, calls, token, expected_outer_calls[name])
    complete_ids = list(c.REQUIRED_DEPENDENCIES)
    complete_reason = "CONTINUATION_COMPONENT_SUCCESSORS_DO_NOT_AUTHORIZE_DISPATCH"
    error, result, calls = execute("none", complete_graph=True)
    complete_positive = (
        error is None and read_only(result) and calls == 0
        and result.get("status") == "COMPLETE"
        and result.get("selected_task_id") is None
        and result.get("completed_task_ids") == complete_ids
        and result.get("reasons") == []
        and "main_composition_successor_summary" not in result
        and "uid_inventory_successor_summary" not in result)
    check("resolver_component_complete_same_graph_positive",
          complete_positive, error, result, calls, expected_outer_calls=0)
    if complete_positive:
        error, result, calls = execute("main", complete_graph=True)
    else:
        error, result, calls = "BLOCKED_BY_SAME_GRAPH_COMPLETE_POSITIVE", {}, 0
    complete_rejected = (
        complete_positive and held(error, result, complete_reason) and calls == 0
        and result.get("completed_task_ids") == complete_ids
        and result.get("main_composition_status") == "PASS_CURRENT_CONTRACT_ONLY"
        and "uid_inventory_successor_summary" not in result)
    check("resolver_component_complete_terminal_rejected",
          complete_rejected, error, result, calls, complete_reason, 0)
    for row in rows[-2:]:
        row.update(target_logic="REAL_RESOLVER_COMPLETE_BRANCH_ONLY",
                   completion_service_scope="ALL_SEVEN_COMPLETIONS_SYNTHETIC",
                   historical_completion_proven=False)
        row["observed_flags"] = {
            key: "ABSENT_NO_LANE_RECEIPT" if value == "ABSENT_ON_HOLD" else value
            for key, value in row["observed_flags"].items()}
    return rows


def main():
    root = gate.repo_root()
    registry = gate.load_registry(root)
    projection = next(w["continuation"] for w in registry["current_work_items"] if w["work_item_id"] == c.WORK_ID)
    lane = projection.get("development_lane")
    results = external_evidence_cases()
    def check(name, condition, **details):
        results.append({"case": name, "pass": bool(condition), "scope": ("ACTUAL_CURRENT_CHECK" if name in _LIVE_BASELINE_CASES or name == "actual_repeat_read_only" else "EXISTING_PARSER_OR_VERIFIED_FIXTURE_CHECK"), **details})
    markers = {
        "res://tests/v076_deck_lifecycle_presentation_test.gd": "V076_DECK_LIFECYCLE_PRESENTATION_TEST|status=PASS|passed=74|total=74|failures=[]",
        "res://tests/v076_deterministic_kernel_test.gd": "V076_DETERMINISTIC_KERNEL_TEST|PASS|77/77|V076_DETERMINISTIC_REPLAY_COUNT=2000|V076_STATE_HASH_MISMATCH_COUNT=0",
        "res://tests/v076_public_action_arrangement_privacy_test.gd": "V076_PUBLIC_ACTION_ARRANGEMENT_PRIVACY_TEST|status=PASS|checks=8",
        "res://tests/v075_combat_public_private_projection_test.gd": "V075_COMBAT_PUBLIC_PRIVATE_PROJECTION_TEST|status=PASS|passed=70|total=70|failures=[]",
    }
    markers["res://tests/v076_commercial_shell_reachability_test.gd"] = "V076_COMMERCIAL_SHELL_REACHABILITY_TEST|status=PASS|passed=32|total=32|failures=[]"
    for target, marker in markers.items():
        check("actual_format_" + Path(target).stem, c.slice_marker(target, marker))
        check("foreign_marker_" + Path(target).stem, not c.slice_marker(target, "OTHER|status=PASS"))
        check("trailing_pass_" + Path(target).stem, not c.slice_marker(target, marker.replace("PASS", "FAIL") + "\nOTHER|status=PASS"))
        check("duplicate_marker_" + Path(target).stem, not c.slice_marker(target, marker + "\n" + marker))
        check("trailing_junk_" + Path(target).stem, not c.slice_marker(target, marker + "\nnot complete"))
    # Exact catalogue contracts: no substring dispatch or unknown default.
    new_markers = {
        "res://tests/v076_kernel_world_time_test.gd": "V076_KERNEL_WORLD_TIME_TEST|status=PASS|passed=127|total=127|failures=[]",
        "res://tests/v076_dbg_maintenance_expiry_test.gd": "V076_DBG_MAINTENANCE_EXPIRY_TEST|status=PASS|passed=25|total=25|failures=[]",
        "res://tests/v076_maintenance_kernel_composition_test.gd": "V076_MAINTENANCE_KERNEL_COMPOSITION_TEST|status=PASS|passed=32|total=32|failures=[]",
        "res://tests/v076_failed_genesis_recovery_test.gd": "V076_FAILED_GENESIS_RECOVERY_TEST|status=PASS|passed=54|total=54|failures=[]",
        "res://tests/v076_military_mission_lifecycle_reducer_test.gd": "V076_MILITARY_MISSION_LIFECYCLE_REDUCER_TEST|status=PASS|checks=72|failures=0",
        "res://tests/v076_monster_l1_directional_geodesic_move_test.gd": "V076_MONSTER_L1_DIRECTIONAL_GEODESIC_MOVE_TEST|PASS|47/47",
        "res://tests/v076_shared_half_edge_partition_test.gd": "V076_SHARED_HALF_EDGE_PARTITION_TEST|PASS|90/90",
        "res://tests/v076_terminal_drain_observer_test.gd": "V076_TERMINAL_DRAIN_OBSERVER|PASS|40/40",
        "res://tests/v076_production_military_composition_test.gd": "V076_PRODUCTION_MILITARY_COMPOSITION|status=PASS|passed=138|total=138|production_scene_path=scenes/main.tscn|atomic_cutover=true|public_batch_entry_count=0|shared_sushi_track_resolution_count=0|production_green=false|human_green=false|details=[]",
        "res://tests/v076_monster_terminal_drain_observation_test.gd": "V076_MONSTER_TERMINAL_DRAIN_OBSERVATION_TEST|status=PASS|passed=43|total=43|failures=[]",
        "res://tests/v076_production_ai_privacy_test.gd": "V076_PRODUCTION_AI_PRIVACY_TEST|status=PASS|passed=78|total=78|failures=[]",
        "res://tests/v076_production_victory_audit_readiness_test.gd": "V076_PRODUCTION_VICTORY_AUDIT_READINESS_TEST|status=PASS|checks=65|failures=0|step13_readiness=true|step13_golden=false|human_executed=false|human_confirmed=false|details=[]",
    }
    check("all_eighteen_inherited_and_two_supplementary_contracts", c.SLICE_TESTS == set(markers) | set(new_markers) | {
        "res://tests/v076_commodity_loaded_viewport_test.gd", "res://tests/v075_responsive_viewport_matrix_test.gd",
        "res://tests/v076_alpha07_human_playability_readiness_test.gd"})
    for target, marker in new_markers.items():
        name, minimum, kind = c.SLICE_MARKER_CONTRACTS[target]
        check("new_valid_" + name, c.slice_marker(target, marker))
        check("new_duplicate_" + name, not c.slice_marker(target, marker + "\n" + marker))
        check("new_trailing_" + name, not c.slice_marker(target, marker + "\ntrailing"))
        check("new_wrong_name_" + name, not c.slice_marker(target, marker.replace(name, "OTHER", 1)))
        check("new_failure_" + name, not c.slice_marker(target, marker.replace("PASS", "FAIL")))
        check("new_below_minimum_" + name, not c.slice_marker(target, marker.replace(str(minimum), str(minimum - 1))))
        if kind not in {"checks", "checks_failures", "victory_readiness"}:
            check("new_count_mismatch_" + name, not c.slice_marker(target, marker.replace(str(minimum), str(minimum - 1), 1)))
        if "failures=[]" in marker or "details=[]" in marker:
            check("new_nonempty_failures_" + name, not c.slice_marker(target, marker.replace("[]", '["bad"]')))
    victory = "res://tests/v076_production_victory_audit_readiness_test.gd"
    for field, old, new in (("readiness", "step13_readiness=true", "step13_readiness=false"),
                            ("golden", "step13_golden=false", "step13_golden=true"),
                            ("human_executed", "human_executed=false", "human_executed=true"),
                            ("human_confirmed", "human_confirmed=false", "human_confirmed=true"),
                            ("failure", "failures=0", "failures=1"),
                            ("missing_details", "|details=[]", ""),
                            ("old_check_count", "checks=65", "checks=61")):
        check("victory_field_" + field, not c.slice_marker(victory, new_markers[victory].replace(old, new)))
    ai = "res://tests/v076_production_ai_privacy_test.gd"
    for passed in (45, 53):
        check("ai_old_count_" + str(passed), not c.slice_marker(ai,
              "V076_PRODUCTION_AI_PRIVACY_TEST|status=PASS|passed=" + str(passed) + "|total=53|failures=[]"))
    world = "res://tests/v076_kernel_world_time_test.gd"
    check("world_rejects_forged_old_kernel_format", not c.slice_marker(world, "V076_KERNEL_WORLD_TIME_TEST|PASS|77/77|V076_DETERMINISTIC_REPLAY_COUNT=2000|V076_STATE_HASH_MISMATCH_COUNT=0"))
    check("unknown_target_is_not_generic_seventy_pass", not c.slice_marker("res://tests/unknown_test.gd", "UNKNOWN_TEST|status=PASS|passed=70|total=70|failures=[]"))
    military = "res://tests/v076_production_military_composition_test.gd"
    for field, old, new in (("scene", "scenes/main.tscn", "scenes/fixture.tscn"),
                            ("cutover", "atomic_cutover=true", "atomic_cutover=false"),
                            ("public", "public_batch_entry_count=0", "public_batch_entry_count=1"),
                            ("shared", "shared_sushi_track_resolution_count=0", "shared_sushi_track_resolution_count=1"),
                            ("production", "production_green=false", "production_green=true"),
                            ("human", "human_green=false", "human_green=true")):
        check("military_field_" + field, not c.slice_marker(military, new_markers[military].replace(old, new)))
    deck = "res://tests/v076_deck_lifecycle_presentation_test.gd"
    kernel = "res://tests/v076_deterministic_kernel_test.gd"
    zero_successes_marker = markers[deck].replace("|passed=74|", "|passed=0|")
    check("zero_successes_fixture_changed", zero_successes_marker != markers[deck])
    check("zero_successes", not c.slice_marker(deck, zero_successes_marker))
    check("nonempty_failures", not c.slice_marker(deck, markers[deck].replace("[]", '["failed"]')))
    check("kernel_mismatch", not c.slice_marker(kernel, markers[kernel].replace("MISMATCH_COUNT=0", "MISMATCH_COUNT=1")))
    check("kernel_missing_replays", not c.slice_marker(kernel, markers[kernel].replace("COUNT=2000", "COUNT=0")))
    check("kernel_count_mismatch", not c.slice_marker(kernel, markers[kernel].replace("77/77", "0/77")))
    menu = "res://tests/v076_commercial_shell_reachability_test.gd"
    check("menu_old_31_rejected", not c.slice_marker(menu, markers[menu].replace("32", "31")))
    check("menu_zero_successes", not c.slice_marker(menu, markers[menu].replace("passed=32", "passed=0")))
    # Check the actual 20 pinned runner results. The runner metadata records
    # no native marker check; the consumer still parses each complete raw stdout.
    preflight016 = json.loads(c.read_ref(root, c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA))
    actual_marker_rows = []
    for item in preflight016["test_runs"]:
        report = json.loads(c.external_evidence(item["raw_result"]))
        stdout = c.external_evidence(item["stdout_raw"]).decode("utf-8", errors="strict")
        stderr = c.external_evidence(item["stderr_raw"])
        actual_marker_rows.append((report, stdout, stderr))
    check("preflight016_actual_20_runner_metadata_and_raw_markers",
          len(actual_marker_rows) == 20 and all(
              c.runner_marker_metadata_accepted(c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA, report)
              and c.slice_marker(report["target_path"], stdout)
              and stderr == b""
              and report["process_exit_code"] == report["runner_exit_code"] == 0
              and report["diagnostic_count"] == report["script_error_count"] == 0
              for report, stdout, stderr in actual_marker_rows))
    actual_report, actual_stdout, _ = actual_marker_rows[0]
    check("preflight016_wrong_ref_rejects_null_metadata",
          not c.runner_marker_metadata_accepted(preflight016["predecessor"], actual_report))
    for field, value in (("marker_required", True),
                         ("expected_completion_marker", "fabricated"),
                         ("marker_found", False)):
        changed = dict(actual_report, **{field: value})
        check("preflight016_wrong_" + field,
              not c.runner_marker_metadata_accepted(c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA, changed))
        missing = dict(actual_report)
        missing.pop(field)
        check("preflight016_missing_" + field,
              not c.runner_marker_metadata_accepted(c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA, missing))
    check("preflight016_bad_raw_marker_rejected",
          not c.slice_marker(actual_report["target_path"], actual_stdout + "\ntrailing junk"))
    old_metadata = dict(actual_report, marker_found=True)
    check("old_marker_found_true_path_preserved",
          c.runner_marker_metadata_accepted(lane["preflight"], old_metadata))

    review_ref = json.loads(c.read_ref(root, lane["preflight"]))["asset_scope"]["review"]
    asset_review = json.loads(c.external_evidence(review_ref))
    check("actual_asset_gate_pass", c.slice_asset_gate_pass(asset_review))
    for name, mutate in (
        ("missing_asset_run", lambda r: r.__setitem__("actual_entry_results", [])),
        ("failed_asset_exit", lambda r: r["actual_entry_results"][0].__setitem__("exit_code", 1)),
        ("boolean_asset_exit", lambda r: r["actual_entry_results"][0].__setitem__("exit_code", False)),
        ("asset_summary_only", lambda r: r["actual_entry_results"][0].__setitem__("stdout", "PASS")),
        ("asset_stdout_changed", lambda r: r["actual_entry_results"][0].__setitem__("stdout_sha256", "0"*64)),
    ):
        modified = copy.deepcopy(asset_review)
        mutate(modified)
        check(name, not c.slice_asset_gate_pass(modified))
    for name, source, replacement in (("asset_failure_hidden", '"failures": []', '"failures": ["bad"]'), ("asset_false_pass", '"status": "PASS"', '"status": "FAIL"'), ("asset_boolean_count", '"unregistered_production_asset_count": 0', '"unregistered_production_asset_count": false')):
        modified = copy.deepcopy(asset_review)
        row = modified["actual_entry_results"][0]
        row["stdout"] = row["stdout"].replace(source, replacement)
        row["stdout_sha256"] = c.digest(row["stdout"].encode("utf-8"))
        check(name, not c.slice_asset_gate_pass(modified))
    # Real entry still evaluates the full acceptance dependency chain.
    # This current finite successor intentionally preserves that selection.
    selected_ref = lane["preflight"] if lane else None
    current_proof = json.loads(c.read_ref(root, selected_ref)) if selected_ref else {}
    finite = c.successor.codex_admission(root, current_proof, selected_ref)
    expected_task = "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE" if finite else c.DEVELOPMENT_TASK
    # Real entry, not a synthetic second scheduler.
    first = gate.run_gate(root)["continuation"]
    second = gate.run_gate(root)["continuation"]
    check("actual_lane_selected", bool(lane) and first["status"] == "READY" and first["selected_task_id"] == expected_task)
    check("actual_repeat_read_only", first == second and first["executed_task_count"] == 0)
    check("actual_release_still_false", first.get("historical_full_code_mcp_status") == "FAIL_UNPROVEN" and first.get("required_gate_complete") is False and first["human_green"] is False and first["production_green"] is False)
    actual_lane_error = None
    fixture_error = None
    fixture = None
    if lane:
        original = json.loads(c.read_ref(root, lane["preflight"]))
        base = {"status":"READY", "selected_task_id":"V076_FULL_CODE_MCP_PROVENANCE_CLOSURE", "completed_task_ids":list(c.COMPLETION_CHECKS)}
        old_asset_path = c.SLICE_EVIDENCE_ROOT / "scoped-assets-001.json"
        old_asset_ref = {"path": str(old_asset_path).replace(chr(92), "/"), "sha256": c.digest(old_asset_path.read_bytes())}
        real_outer_validator = c.successor.verify_full_code_start_lane
        real_run_chain_tool_ref = c.run_chain_tool_ref
        control = copy.deepcopy(base)
        try:
            c.apply_development_lane(root, copy.deepcopy(projection), control)
        except (OSError, ValueError, KeyError, TypeError, AssertionError) as error:
            # This is the real current product proof, with no adapters active.
            actual_lane_error = str(error)
        check("unmodified_current_envelope_control",
              actual_lane_error is None and control.get("selected_task_id") == expected_task,
              actual_error=actual_lane_error, evidence_kind="ACTUAL_CURRENT_PRODUCT_PROOF_UNMOCKED")
        fixture = None
        try:
            fixture = _FiniteDevelopmentFixture(root, projection, original)
        except (OSError, ValueError, KeyError, TypeError, AssertionError) as error:
            fixture_error = type(error).__name__ + ":" + str(error)

        def fixture_control(refresh_outer=False):
            if fixture is None:
                return fixture_error or "FIXTURE_NOT_AVAILABLE", {}, 0
            return fixture.run(refresh_outer=refresh_outer)

        synthetic_error, synthetic_result, synthetic_calls = fixture_control()
        check("synthetic_unmodified_envelope_control",
              synthetic_error is None and synthetic_calls == 1
              and synthetic_result.get("selected_task_id") == c.DEVELOPMENT_TASK,
              actual_error=synthetic_error, evidence_kind=_FIXTURE_SCOPE,
              outer_call_count=synthetic_calls)
        refreshed_error, refreshed_result, refreshed_calls = fixture_control(refresh_outer=True)
        check("verified_outer_isolation_preserves_unmodified_control",
              synthetic_error is None and refreshed_error is None
              and synthetic_calls == refreshed_calls == 1 and refreshed_result == synthetic_result,
              actual_error=refreshed_error, evidence_kind=_FIXTURE_SCOPE,
              positive_control="CACHED_VS_REVALIDATED_HISTORICAL_FINITE_OUTER",
              outer_call_count=refreshed_calls)
        exact_errors = {
            "wrong_authorization": "ValueError:DEVELOPMENT_LANE_AUTHORIZATION",
            "wrong_development_task": "ValueError:DEVELOPMENT_LANE_AUTHORIZATION",
            "history_false_green": "ValueError:DEVELOPMENT_LANE_FALSE_GREEN",
            "required_false_green": "ValueError:DEVELOPMENT_LANE_FALSE_GREEN",
            "human_false_green": "ValueError:DEVELOPMENT_LANE_FALSE_GREEN",
            "missing_completed_dependency": "ValueError:DEVELOPMENT_LANE_COMMON_PREREQUISITE",
            "history_task_laundering": "ValueError:DEVELOPMENT_LANE_ACCEPTANCE_STATE_CHANGED",
            "missing_source": "ValueError:DEVELOPMENT_LANE_SOURCE_COVERAGE",
            "source_hash_drift": "ValueError:CONTINUATION_EVIDENCE_DRIFT:scripts/presentation/v076_deck_lifecycle_presentation.gd",
            "missing_main_source": "ValueError:DEVELOPMENT_LANE_SOURCE_COVERAGE",
            "missing_menu_source": "ValueError:DEVELOPMENT_LANE_SOURCE_COVERAGE",
            "old_asset_report": "ValueError:CONTINUATION_EVIDENCE_DRIFT:tools/assets/validate_asset_registry.py",
            "missing_test": "ValueError:DEVELOPMENT_LANE_TEST_COVERAGE",
            "duplicate_test": "ValueError:DEVELOPMENT_LANE_TEST_IDENTITY",
            "failed_raw_hash": ("ValueError:DEVELOPMENT_LANE_RAW_DRIFT:" + fixture.proof["test_runs"][0]["raw_result"]["path"]) if fixture else "FIXTURE_NOT_AVAILABLE",
            "failed_stdout_hash": "ValueError:DEVELOPMENT_LANE_RUN_CHAIN_RECORD",
            "duplicate_assets": "ValueError:DEVELOPMENT_LANE_ASSET_COVERAGE",
            "boolean_asset_count": "ValueError:DEVELOPMENT_LANE_ASSET_SCOPE",
            "missing_input_snapshot": "KeyError:'inputs_before'",
            "input_snapshot_drift": "ValueError:DEVELOPMENT_LANE_INPUT_CHAIN_CONFLICT",
            "codex_unknown_dispatch": "ValueError:DEVELOPMENT_LANE_DISPATCH_AUTHORITY",
            "codex_missing_dispatch_authorization": "ValueError:DEVELOPMENT_LANE_DISPATCH_AUTHORITY",
            "codex_wrong_successor_path": "ValueError:DEVELOPMENT_LANE_DISPATCH_AUTHORITY",
            "codex_old_main_hash": "ValueError:CONTINUATION_EVIDENCE_DRIFT:scenes/main.tscn",
        }

        def negative(name, mutate, token, isolate_full_code_scope=False):
            # A failed baseline is never accepted as evidence for a negative.
            positive_error, positive_result, positive_calls = fixture_control()
            positive_ok = (positive_error is None and positive_calls == 1
                           and positive_result.get("selected_task_id") == c.DEVELOPMENT_TASK)
            check(name + "_same_fixture_positive", positive_ok,
                  actual_error=positive_error, evidence_kind=_FIXTURE_SCOPE,
                  outer_call_count=positive_calls)
            mutation_error = None
            p, proof, result = {}, {}, {}
            if fixture is not None:
                p, proof, result = (copy.deepcopy(fixture.projection), copy.deepcopy(fixture.proof),
                                    copy.deepcopy(fixture.base))
                try:
                    mutate(p, proof, result)
                except (OSError, ValueError, KeyError, TypeError, AssertionError) as error:
                    mutation_error = type(error).__name__ + ":" + str(error)
            if isolate_full_code_scope:
                # Re-run the finite structural outer positive against its real
                # historical pin before testing changed synthetic proof rejection.
                outer_positive_error, outer_positive_result, outer_positive_calls = fixture_control(refresh_outer=True)
                outer_positive_ok = (outer_positive_error is None and outer_positive_calls == 1
                                     and outer_positive_result.get("selected_task_id") == c.DEVELOPMENT_TASK)
                check(name + "_fixed_scope_positive", outer_positive_ok,
                      actual_error=outer_positive_error, evidence_kind=_FIXTURE_SCOPE,
                      outer_call_count=outer_positive_calls,
                      historical_proof_services="VERIFIED_HISTORY_ONLY_NOT_CURRENT_QUALIFICATION")
                outer_error = fixture_error or "BLOCKED_BY_SAME_FIXTURE_POSITIVE"
                if positive_ok and outer_positive_ok and mutation_error is None:
                    outer_error, _, _ = fixture.run(p, proof, result, isolate=False)
                check(name + "_fixed_scope_rejected",
                      positive_ok and outer_positive_ok and mutation_error is None
                      and outer_error == "ValueError:FULL_CODE_START_LANE_SCOPE",
                      expected_error="ValueError:FULL_CODE_START_LANE_SCOPE",
                      actual_error=outer_error, evidence_kind=_FIXTURE_SCOPE,
                      historical_binding="AUTH016_PREFLIGHT020_SYNTHETIC_HASH_REJECTION")
            actual_error, calls = fixture_error or mutation_error or "BLOCKED_BY_SAME_FIXTURE_POSITIVE", 0
            if positive_ok and mutation_error is None:
                actual_error, _, calls = fixture.run(p, proof, result)
            expected_error = exact_errors[name]
            check(name, positive_ok and mutation_error is None and actual_error == expected_error
                  and calls == (1 if isolate_full_code_scope else 0),
                  expected_error=expected_error, actual_error=actual_error,
                  original_reason_token=token, mutation_error=mutation_error,
                  outer_call_count=calls, evidence_kind=_FIXTURE_SCOPE)

        if finite:
            check("codex_done_tasks_not_dispatched", first["selected_task_id"] not in first["completed_task_ids"])
            check("codex_original_action_preserved", bool(first.get("action")) and first["executed_task_count"] == 0)
            negative("codex_unknown_dispatch",lambda p,q,r:q.__setitem__("dispatch_mode","READY"),"DISPATCH_AUTHORITY", isolate_full_code_scope=True)
            negative("codex_missing_dispatch_authorization",lambda p,q,r:q.pop("continuity_admission"),"DISPATCH_AUTHORITY", isolate_full_code_scope=True)
            negative("codex_wrong_successor_path",lambda p,q,r:q.__setitem__("successor_path","future.json"),"DISPATCH_AUTHORITY", isolate_full_code_scope=True)
            negative("codex_old_main_hash",lambda p,q,r:q["source_sha256"].__setitem__("scenes/main.tscn","d99b7ae769172b1a7d2d7860223fcf397c8526182b9e2983e8411663401a5c94"),"EVIDENCE_DRIFT", isolate_full_code_scope=True)
        negative("wrong_authorization", lambda p,q,r: p["development_lane"]["authorization"].__setitem__("sha256", "0"*64), "AUTHORIZATION")
        negative("wrong_development_task", lambda p,q,r: p["development_lane"].__setitem__("task_id", "V076_REQUIRED_GATE_SUCCESSOR_CLOSURE"), "AUTHORIZATION")
        negative("history_false_green", lambda p,q,r: q.__setitem__("historical_full_code_mcp_status", "PASS"), "FALSE_GREEN")
        negative("required_false_green", lambda p,q,r: q.__setitem__("required_gate_complete", True), "FALSE_GREEN")
        negative("human_false_green", lambda p,q,r: q.__setitem__("human_green", True), "FALSE_GREEN")
        negative("missing_completed_dependency", lambda p,q,r: r.__setitem__("completed_task_ids", []), "COMMON_PREREQUISITE")
        negative("history_task_laundering", lambda p,q,r: p["steps"][2].__setitem__("status", "DONE"), "ACCEPTANCE_STATE_CHANGED")
        negative("missing_source", lambda p,q,r: q["source_sha256"].pop("scripts/presentation/v076_deck_lifecycle_presentation.gd"), "SOURCE_COVERAGE", isolate_full_code_scope=True)
        negative("source_hash_drift", lambda p,q,r: q["source_sha256"].__setitem__("scripts/presentation/v076_deck_lifecycle_presentation.gd", "0"*64), "EVIDENCE_DRIFT", isolate_full_code_scope=True)
        negative("missing_main_source", lambda p,q,r: q["source_sha256"].pop("scenes/main.tscn"), "SOURCE_COVERAGE", isolate_full_code_scope=True)
        negative("missing_menu_source", lambda p,q,r: q["source_sha256"].pop("scripts/runtime/menu_lifecycle_application_flow_controller.gd"), "SOURCE_COVERAGE", isolate_full_code_scope=True)
        negative("old_asset_report", lambda p,q,r: q["asset_scope"].__setitem__("review", old_asset_ref), "EVIDENCE_DRIFT", isolate_full_code_scope=True)
        negative("missing_test", lambda p,q,r: q["test_runs"].pop(), "TEST_COVERAGE", isolate_full_code_scope=True)
        negative("duplicate_test", lambda p,q,r: q["test_runs"].__setitem__(0, q["test_runs"][1]), "TEST_IDENTITY", isolate_full_code_scope=True)
        negative("failed_raw_hash", lambda p,q,r: q["test_runs"][0]["raw_result"].__setitem__("sha256", "0"*64), "RAW_DRIFT", isolate_full_code_scope=True)
        negative("failed_stdout_hash", lambda p,q,r: q["test_runs"][0]["stdout_raw"].__setitem__("sha256", "0"*64), "RUN_CHAIN_RECORD", isolate_full_code_scope=True)
        negative("duplicate_assets", lambda p,q,r: q["asset_scope"].__setitem__("bound_paths", [q["asset_scope"]["bound_paths"][0]]*4), "ASSET_COVERAGE", isolate_full_code_scope=True)
        negative("boolean_asset_count", lambda p,q,r: q["asset_scope"].__setitem__("new_asset_count", False), "ASSET_SCOPE", isolate_full_code_scope=True)
        negative("missing_input_snapshot", lambda p,q,r: q.pop("inputs_before"), "inputs_before", isolate_full_code_scope=True)
        negative("input_snapshot_drift", lambda p,q,r: q["inputs_after"].__setitem__("sha256", "0"*64), "INPUT_CHAIN_CONFLICT", isolate_full_code_scope=True)
        check("outer_validator_restored_after_negatives", c.successor.verify_full_code_start_lane is real_outer_validator)
        check("run_chain_tool_ref_restored_after_negatives", c.run_chain_tool_ref is real_run_chain_tool_ref)
    else:
        check("lane_not_omitted_from_coverage", False)
    results.extend(resolver_lane_integration_cases(fixture, registry, fixture_error))
    failures = [r["case"] for r in results if not r["pass"]]
    live_failures = [name for name in failures if name in _LIVE_BASELINE_CASES]
    fixture_failures = [name for name in failures if name not in _LIVE_BASELINE_CASES]
    print(json.dumps({
        "schema": "space_syndicate.v076.development_lane_default_fixture_report.v2",
        "status": "PASS" if not failures else "FAIL", "case_count": len(results),
        "failure_count": len(failures), "failures": failures, "cases": results,
        "live_baseline_failures": live_failures, "fixture_failures": fixture_failures,
        "actual_lane_error": actual_lane_error,
        "live_baseline_failure_preserved": (
            set(live_failures) == _LIVE_BASELINE_CASES
            and actual_lane_error == "CONTINUATION_EVIDENCE_DRIFT:scenes/main.tscn"),
        "fixture_scope": _FIXTURE_SCOPE, "fixture_setup_error": fixture_error,
        "full_selftest_run": True, "production_green": False, "human_green": False,
        "required_gate_changed": False,
        "fixture_boundaries": {
            "current_product_admission": False, "new_game_runs": False,
            "historical_marker_bytes": "PARSER_FIXTURES_ONLY_NOT_NEW_EXECUTION",
            "product_and_engine_bytes": "SYNTHETIC_IN_MEMORY_NOT_CURRENT_QUALIFICATION",
            "historical_outer": "AUTH016_PREFLIGHT020_FINITE_STRUCTURE_WITH_VERIFIED_HISTORY_SERVICES",
            "selected_preflight_graph_and_mcp_delta": "ISOLATED_OUT_OF_INNER_UNIT_SCOPE",
            "external_reader_real_cases_preserved": True, "new_fixture_files_created": False,
        },
    }, indent=2))
    return bool(failures)


if __name__ == "__main__":
    import sys
    if sys.argv[1:] == ["--source015-marker-only"]:
        rows = source015_marker_only_cases()
        failures = [row["case"] for row in rows if not row["pass"]]
        print(json.dumps({"status":"FAIL" if failures else "PASS", "case_count":len(rows),
                          "failure_count":len(failures), "failures":failures, "cases":rows,
                          "scope":"EXACT_PREFLIGHT016_MARKER_AND_TOOL_REF_ONLY_NOT_FULL_CONTINUATION"}, indent=2))
        raise SystemExit(bool(failures))
    if sys.argv[1:] == ["--external-evidence-only"]:
        rows = external_evidence_cases()
        failures = [row["case"] for row in rows if not row["pass"]]
        print(json.dumps({"status":"FAIL" if failures else "PASS", "case_count":len(rows), "failure_count":len(failures), "failures":failures, "cases":rows, "scope":"EXTERNAL_EVIDENCE_READER_ONLY_NOT_FULL_CONTINUATION"}, indent=2))
        raise SystemExit(bool(failures))
    if sys.argv[1:]:
        raise SystemExit("Unknown selftest arguments")
    raise SystemExit(main())
