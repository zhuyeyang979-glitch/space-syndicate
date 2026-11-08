extends "res://tests/v076_natural_first_chapter_capture.gd"

# Leaf-only replay coverage. All gameplay/navigation stays on inherited genuine
# Main pointer paths. No cards, resources, goals, or saved progress are injected.
const FirstReplayIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const FIRST_REPLAY_PARENT_SHA := "278264061c852837192a08555afb620782f4b72a665661ea6c3185e1630f4d8b"
const FIRST_REPLAY_SHARED_SECONDS := 600
const FIRST_REPLAY_PHASE_SECONDS := 90

var _first_replay_finishing := false
var _first_replay_initial_checked := false
var _first_replay_goal_replay_verified := false
var _first_replay_standard_reset_verified := false
var _first_replay_baseline_observation: Dictionary = {}
var _first_replay_selector_evidence: Array[Dictionary] = []
var _first_replay_leases: Array[Dictionary] = []
var _first_replay_completions: Array[Dictionary] = []
var _first_replay_source_evidence: Array[Dictionary] = []
var _first_replay_saved_readbacks: Array[Dictionary] = []
var _first_replay_free_start: Dictionary = {}
var _first_replay_first_save_sha := ""


func _chapter_bind_main() -> bool:
	# Every rebind shares the original absolute deadline; retry never resets it.
	_deadline_msec = _started_msec + FIRST_REPLAY_SHARED_SECONDS * 1000
	_loop_phase_budget_ms = FIRST_REPLAY_PHASE_SECONDS * 1000
	if not super._chapter_bind_main():
		return false
	if _first_replay_baseline_observation.is_empty():
		var flags: Dictionary = {}
		for key in ["SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", "V076_PARALLEL_PUBLIC_LANES_EXPERIMENT", "SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING", "SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE", "V076_MAP_MOTION_CPU_PROFILE", "V076_KERNEL_COMPLETE_SUCCESS_VALIDATION", "V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER", "V076_NATIVE_REGISTRATION_REUSE", "V076_MONSTER_MODE_SAME_CALL_STATE_READ", "V076_PLANET_STATIC_GEOMETRY_MEMO", "V076_MONSTER_SINGLE_CARD_PREBIND_BATCH", "V076_KERNEL_COMMAND_HASH_CHAIN_REUSE", "V076_NATIVE_PREPARE_LOCAL_READS", "V076_NATIVE_PREPARE_LOCAL_FULL_HASH", "V076_BOUNDED_PUBLIC_RAIL_RENDER", "V076_SINGLE_EMBEDDED_PLANET_PAYLOAD", "V076_EXPANDED_PLAYFIELD_LAYOUT"]:
			flags[key] = OS.get_environment(key)
		var hashes: Dictionary = {}
		for path in ["res://tests/v076_natural_first_chapter_capture.gd", "res://tests/v076_natural_first_chapter_replay_capture.gd", "res://tools/launch_local_playtest.ps1", MAIN_SCENE]:
			hashes[path] = FileAccess.get_sha256(path)
		_first_replay_baseline_observation = {"actual_environment_flags": flags, "actual_source_sha256": hashes, "process_id": OS.get_process_id(), "shared_absolute_deadline_msec": _deadline_msec, "shared_wall_budget_seconds": FIRST_REPLAY_SHARED_SECONDS, "phase_budget_seconds": FIRST_REPLAY_PHASE_SECONDS, "requested_first_replay_argument": _loop_argument("--loop-first-replay", "true")}
		if not _chapter_expect(str(hashes["res://tests/v076_natural_first_chapter_capture.gd"]) == FIRST_REPLAY_PARENT_SHA, "leaf extends the unchanged frozen First parent source"):
			return false
	return true


func _chapter_check_selector(stage: String) -> bool:
	if not super._chapter_check_selector(stage):
		return false
	var snapshot := _chapter_snapshot()
	var progress := snapshot.get("progress", {}) as Dictionary
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var view: Dictionary = selector.call("public_view_snapshot")
	var second: Dictionary = {}
	for value in (view.get("projection", {}) as Dictionary).get("chapters", []) as Array:
		var row := value as Dictionary
		if str(row.get("chapter_id", "")) == ChapterCatalog.SECOND_CHAPTER_ID:
			second = row
	var button := selector.call("get_chapter_start_button", ChapterCatalog.SECOND_CHAPTER_ID) as Button
	var initial: bool = stage == "initial_selector"
	var actual_unlocked: bool = bool(second.get("unlocked", false))
	_first_replay_selector_evidence.append({"stage": stage, "run_instances": _first_replay_instance_ids(), "progress_revision": progress.get("revision"), "completed_chapter_ids": (progress.get("completed_by_chapter", {}) as Dictionary).keys(), "second_chapter_id": ChapterCatalog.SECOND_CHAPTER_ID, "second_row": second.duplicate(true), "second_button_exists": button != null, "second_button_disabled": button.disabled if button != null else true, "second_unlocked": actual_unlocked})
	if initial:
		_first_replay_initial_checked = _chapter_expect(not _chapter_saved_only and int(progress.get("revision", -1)) == 0 and (progress.get("completed_by_chapter", {}) as Dictionary).is_empty(), "fresh isolated production progress starts revision zero with no completed chapter")
		if not _first_replay_initial_checked:
			return false
		return _chapter_expect(not second.is_empty() and not actual_unlocked and button != null and button.disabled, "Chapter Two is genuinely locked before any real Chapter One completion")
	return _chapter_expect(not second.is_empty() and actual_unlocked and button != null and not button.disabled and int(progress.get("revision", -1)) == 1 and (progress.get("completed_by_chapter", {}) as Dictionary).has(FIRST_ID), "actual saved Chapter One unlocks Chapter Two without rewarding replay again")


func _first_replay_instance_ids() -> Dictionary:
	return {"main_instance_id": _application.get_instance_id() if is_instance_valid(_application) else 0, "coordinator_instance_id": _chapter_coordinator.get_instance_id() if is_instance_valid(_chapter_coordinator) else 0, "runtime_instance_id": _runtime.get_instance_id() if is_instance_valid(_runtime) else 0, "flow_instance_id": _flow.get_instance_id() if is_instance_valid(_flow) else 0}


func _first_replay_event_indices() -> Dictionary:
	return {"pointer": _input_trace.size(), "application_receipts": _loop_receipts.size(), "accepted_plays": _loop_plays.size(), "resolutions": _loop_resolutions.size(), "purchases": _loop_purchases.size()}


func _chapter_start_selected() -> bool:
	var starts := _first_replay_event_indices()
	if not await super._chapter_start_selected():
		return false
	var lease := _first_replay_instance_ids()
	lease["attempt"] = _first_replay_leases.size() + 1
	lease["runtime_match_id"] = _runtime.get("_match_id")
	lease["event_slice_starts"] = starts
	lease["goal_event_slice_starts"] = _first_replay_event_indices()
	var starts_receipts: Array[Dictionary] = []
	for value in _loop_receipts.slice(int(starts["application_receipts"])):
		var receipt := value as Dictionary
		if str(receipt.get("intent_kind", "")) == "new_game.start" and bool(receipt.get("accepted", false)):
			starts_receipts.append(receipt.duplicate(true))
	lease["accepted_new_game_start_receipts"] = starts_receipts
	if not _chapter_expect(not starts_receipts.is_empty(), "each attempt begins with a currently observed accepted normal new_game.start receipt"):
		return false
	if not _first_replay_leases.is_empty():
		var previous := _first_replay_leases.back() as Dictionary
		var all_different := true
		for key in ["main_instance_id", "coordinator_instance_id", "runtime_instance_id", "flow_instance_id"]:
			all_different = all_different and int(lease[key]) != int(previous[key]) and int(lease[key]) != 0
		if not _chapter_expect(all_different, "normal Retry replaces all four Main/Coordinator/Runtime/Flow instances without relying on match text uniqueness"):
			return false
	_first_replay_leases.append(lease)
	return true


func _chapter_drive_goal(attempt: int) -> bool:
	if not await super._chapter_drive_goal(attempt):
		return false
	var snapshot := _chapter_snapshot()
	var completion := ((snapshot.get("objective", {}) as Dictionary).get("completion", {}) as Dictionary).duplicate(true)
	_first_replay_completions.append(completion)
	var lease := _first_replay_leases.back() as Dictionary
	lease["event_slice_ends"] = _first_replay_event_indices()
	lease["resolved_nonempty_batches"] = int((_chapter_attempts.back() as Dictionary).get("batches", 0))
	lease["maximum_nonempty_batches"] = clampi(int(_loop_argument("--loop-max-batches", "6")), 1, 8)
	lease["completion_index"] = _first_replay_completions.size() - 1
	var starts := lease["goal_event_slice_starts"] as Dictionary
	_first_replay_source_evidence.append({"attempt": attempt, "run_instances": _first_replay_instance_ids(), "completion_index": _first_replay_completions.size() - 1, "completion_canonical_sha256": FirstReplayIdentity.canonical_sha256(completion), "accepted_plays": _loop_plays.slice(int(starts["accepted_plays"])).duplicate(true), "application_receipts": _loop_receipts.slice(int(starts["application_receipts"])).duplicate(true), "current_resolution_receipts": _loop_resolutions.slice(int(starts["resolutions"])).duplicate(true), "actual_owned_facility_slots_after_full_batch": _loop_owned_facilities().duplicate(true), "current_attempt_owned_receipt_verified": _chapter_current_attempt_has_owned_receipt(), "source_join": "completion.source_receipt_ids / committed_action_ids -> this attempt current_resolution_receipts + accepted_plays.target -> actual_owned_facility_slots_after_full_batch; inherited owned-slot predicate also verified"})
	if attempt == 2:
		_first_replay_goal_replay_verified = _chapter_expect(_first_replay_completions.size() == 2 and (snapshot.get("progress", {}) as Dictionary) == _chapter_first_progress, "second natural full-batch goal retains the exact original completion and revision")
		return _first_replay_goal_replay_verified
	return true


func _chapter_check_saved_progress(stage: String) -> bool:
	if not super._chapter_check_saved_progress(stage):
		return false
	var snapshot := _chapter_snapshot()
	var path := str(snapshot.get("save_path", "")).replace("\\", "/")
	var actual_bytes := FileAccess.get_file_as_bytes(path)
	var sha := FileAccess.get_sha256(path)
	_first_replay_saved_readbacks.append({"stage": stage, "save_path": path, "sha256": sha, "byte_count": actual_bytes.size(), "progress_revision": (snapshot.get("progress", {}) as Dictionary).get("revision"), "progress_canonical_sha256": FirstReplayIdentity.canonical_sha256(snapshot.get("progress", {})), "production_restore_exact_current_progress": true, "run_instances": _first_replay_instance_ids()})
	if stage == "first_goal_saved":
		_first_replay_first_save_sha = sha
	if not _first_replay_first_save_sha.is_empty():
		return _chapter_expect(not sha.is_empty() and sha == _first_replay_first_save_sha, "actual replay/reload/free navigation preserves the first completion save bytes: " + stage)
	return true


func _first_replay_start_free_game() -> bool:
	var starts := _first_replay_event_indices()
	var before_instances := _first_replay_instance_ids()
	# false means the helper itself must click the normal root New Run button.
	var accepted := await _loop_start_normal_game(false)
	var typed: Array[Dictionary] = []
	for value in _loop_receipts.slice(int(starts["application_receipts"])):
		var receipt := value as Dictionary
		if str(receipt.get("intent_kind", "")) == "new_game.start" and bool(receipt.get("accepted", false)):
			typed.append(receipt.duplicate(true))
	_first_replay_free_start = {"normal_root_new_run_gesture_required": true, "helper_restarted_argument": false, "accepted": accepted, "before_run_instances": before_instances, "after_run_instances": _first_replay_instance_ids(), "event_slice_starts": starts, "event_slice_ends": _first_replay_event_indices(), "actual_accepted_new_game_start_receipts": typed, "normal_configuration": _normal_configuration.duplicate(true)}
	if not accepted or not _chapter_expect(not typed.is_empty(), "normal root New Run and configured Start actually accept a free new-game receipt"):
		return false
	if not await _loop_set_speed("PauseButton", 0):
		_fail("normal free game Pause was not accepted")
		return false
	if not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("free Runtime has no chapter setup readback")
		return false
	var assets := _chapter_local_assets()
	if not _chapter_expect(bool(assets.get("valid", false)) and int(assets.get("sum", -1)) == 0 and _loop_owned_facilities().is_empty() and _chapter_occupied_slots() == 0, "normal independent free genesis starts zero assets and zero occupied facilities without replay carryover"):
		return false
	var previous := _first_replay_leases.back() as Dictionary
	var all_different := true
	for key in ["main_instance_id", "coordinator_instance_id", "runtime_instance_id", "flow_instance_id"]:
		all_different = all_different and int(before_instances[key]) != int(previous[key]) and int(before_instances[key]) != 0
	if not _chapter_expect(all_different, "normal Chapters return reloads all four instances before independent free New Run"):
		return false
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	_first_replay_free_start["actual_runtime_setup"] = setup.duplicate(true)
	_first_replay_free_start["phase"] = _loop_phase()
	var snapshot := _chapter_snapshot()
	_first_replay_standard_reset_verified = _chapter_expect(_loop_phase() == "submission" and str(snapshot.get("active_chapter_id", "")).is_empty() and str(setup.get("chapter_id", "")).is_empty() and str(setup.get("match_victory_policy", "")) == "unchanged_runtime_default" and not bool(setup.get("standard_match_rules_changed", true)), "actual independent free submission clears chapter setup and preserves standard victory rules")
	if not _first_replay_standard_reset_verified:
		return false
	if not _chapter_expect((snapshot.get("progress", {}) as Dictionary) == _chapter_first_progress, "actual free new-game start preserves the first saved chapter and revision"):
		return false
	_chapter_final_progress = (snapshot.get("progress", {}) as Dictionary).duplicate(true)
	_chapter_record("actual_free_new_game_started")
	return _chapter_check_saved_progress("actual_free_new_game_started")


func _first_replay_write_sidecar(field: String, rows: Array) -> Dictionary:
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or not DirAccess.dir_exists_absolute(_capture_root):
		return {"ok": false, "error": "sidecar needs the existing guarded fresh E capture root"}
	var text := JSON.stringify(_json_safe(rows)) + "\n"
	var byte_count := text.to_utf8_buffer().size()
	if byte_count > MAX_REPORT_BYTES:
		return {"ok": false, "error": "complete sidecar exceeds unchanged 192 KiB: " + field}
	var filename := "first-replay-evidence-" + field + ".json"
	var path := _capture_root.path_join(filename)
	if FileAccess.file_exists(path):
		return {"ok": false, "error": "refusing existing sidecar: " + filename}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "cannot write sidecar: " + filename}
	file.store_string(text)
	file.flush()
	var write_error := file.get_error()
	file.close()
	var bytes := FileAccess.get_file_as_bytes(path)
	if write_error != OK or bytes.size() != byte_count or FileAccess.get_sha256(path) != text.sha256_text():
		return {"ok": false, "error": "sidecar write/flush/full byte SHA readback failed: " + filename}
	var stored: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not stored is Array or (stored as Array).size() != rows.size():
		return {"ok": false, "error": "sidecar full-array JSON/row readback failed: " + filename}
	return {"ok": true, "reference": {"schema": "BoundedEvidenceReferenceV1", "field": field, "file": filename, "data_path": "$", "sha256": text.sha256_text(), "canonical_sha256": FirstReplayIdentity.canonical_sha256(stored), "canonical_value_domain": "JSON.parse_string(stored UTF8), FirstReplayIdentity.canonical_sha256", "source_canonical_sha256": FirstReplayIdentity.canonical_sha256(rows), "byte_count": byte_count, "row_count": rows.size(), "all_rows_retained": true, "maximum_file_bytes": MAX_REPORT_BYTES, "relative_to": "directory containing manifest.json", "resolve_before_existing_source_joins": true}}


func _finish() -> void:
	if _finished or _first_replay_finishing:
		return
	_first_replay_finishing = true
	if _chapter_status == "PASS" and _failures.is_empty():
		if not _chapter_expect(_first_replay_initial_checked and _first_replay_goal_replay_verified and _first_replay_completions.size() == 2, "fresh profile and both complete natural goals precede actual free restart") or not await _first_replay_start_free_game():
			_chapter_status = "FAIL"
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var total_batches := 0
	for row in _chapter_attempts:
		total_batches += int(row.get("batches", 0))
	var manifest := {
		"schema": "V076NaturalFirstChapterReplayCaptureV1", "status": _chapter_status,
		"evidence_class": "PRODUCTION_MAIN_FIRST_CHAPTER_TWO_NATURAL_GOALS_REAL_FREE_RESTART",
		"main_scene": MAIN_SCENE, "chapter_id": FIRST_ID, "process_id": OS.get_process_id(),
		"window_size": _chapter_visual_size, "headed": DisplayServer.get_name() != "headless",
		"natural_gameplay_automation": true, "normal_pointer_navigation_automation": true,
		"scope": "Chapter One fresh completion/retry completion/unlock/disk restore/actual free new game; not five-chapter or fluidity acceptance",
		"human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false,
		"fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0,
		"video_count": 0, "native_diagnostic_capture_count": 0, "small_viewport_stills": _chapter_stills,
		"checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "failures": _failures,
		"elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
		"shared_wall_budget_seconds": FIRST_REPLAY_SHARED_SECONDS, "phase_budget_seconds": FIRST_REPLAY_PHASE_SECONDS,
		"maximum_nonempty_batches_per_attempt": 8, "configured_nonempty_batches_per_attempt": clampi(int(_loop_argument("--loop-max-batches", "6")), 1, 8),
		"maximum_attempt_count": 2, "maximum_nonempty_batches_total": 16, "resolved_nonempty_batches_total": total_batches,
		"actual_default_baseline_observation": _first_replay_baseline_observation,
		"progress_before": _chapter_baseline_progress, "progress_after_first": _chapter_first_progress, "progress_after_replay_and_free_start": _chapter_final_progress,
		"selector_unlock_evidence": _first_replay_selector_evidence, "actual_attempt_run_leases": _first_replay_leases,
		"attempts": _chapter_attempts, "actual_full_native_completions": _first_replay_completions,
		"actual_current_attempt_source_evidence": _first_replay_source_evidence,
		"actual_saved_progress_readbacks": _first_replay_saved_readbacks, "fresh_main_reloads": _chapter_reloads, "timeline": _chapter_timeline,
		"normal_pointer_input_trace": _input_trace, "free_new_run_evidence": _first_replay_free_start,
		"natural_goal_replay_verified": _first_replay_goal_replay_verified, "standard_mode_reset_verified": _first_replay_standard_reset_verified,
		"report_storage": {"maximum_file_bytes": MAX_REPORT_BYTES, "full_native_completions_retained_inline": true, "all_pointer_rows_retained_inline": true, "no_auxiliary_rows_deleted": true, "reference_resolution": "BoundedEvidenceReferenceV1 requires full adjacent-file byte/SHA/JSON-domain canonical SHA and row-count verification, then substitute its complete root array before source joins; match text alone is not run identity."},
		"limitations": ["Optional PNGs are static Hidden viewport observations, not realtime video or fluidity evidence.", "First goal completion is the complete existing facility-objective result; full actual resolution receipts and owned slots accompany it, without asserting a monster-native payload for a Starter facility.", "This leaf validates only Chapter One; Root combines independently frozen chapter results."]
	}
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		var candidates: Array[Dictionary] = []
		for field in ["actual_current_attempt_source_evidence", "timeline", "actual_saved_progress_readbacks", "selector_unlock_evidence", "fresh_main_reloads"]:
			candidates.append({"field": field, "bytes": JSON.stringify(_json_safe(manifest[field])).to_utf8_buffer().size()})
		candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left["bytes"]) > int(right["bytes"]))
		for candidate in candidates:
			if encoded.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
				break
			var field := str(candidate["field"])
			var stored := _first_replay_write_sidecar(field, manifest[field] as Array)
			if not bool(stored.get("ok", false)):
				_fail(str(stored.get("error", "sidecar persistence failed")))
				_chapter_status = "FAIL"
				break
			manifest[field] = stored["reference"]
			encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	manifest["status"] = _chapter_status
	encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("First replay primary report exceeds unchanged 192 KiB; no oversized report written")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing existing First replay manifest")
			_chapter_status = "FAIL"
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("cannot persist First replay manifest")
				_chapter_status = "FAIL"
			else:
				output.store_string(encoded)
				output.flush()
				var write_error := output.get_error()
				output.close()
				if write_error != OK or FileAccess.get_file_as_bytes(path).size() != encoded.to_utf8_buffer().size() or FileAccess.get_sha256(path) != encoded.sha256_text():
					_fail("First replay primary report full byte readback failed")
					_chapter_status = "FAIL"
	print("V076_NATURAL_FIRST_CHAPTER_REPLAY|status=%s|passed=%d|checks=%d|failures=%d|attempts=%d|nonempty_batches=%d|json_bytes=%d|goal_replay=%s|standard_reset=%s|root=%s|visual_acceptance=false|human_fun_proven=false" % [_chapter_status, _chapter_passed_checks, _chapter_checks, _failures.size(), _first_replay_completions.size(), total_batches, encoded.to_utf8_buffer().size(), _first_replay_goal_replay_verified, _first_replay_standard_reset_verified, _capture_root])
	if is_instance_valid(current_scene):
		var ending_scene := current_scene
		current_scene = null
		ending_scene.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)
