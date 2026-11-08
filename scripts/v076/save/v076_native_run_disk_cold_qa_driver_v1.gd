extends Node
## Qualified local candidate QA. Button signals are programmatic, never physical input.
const MainScene := preload("res://scenes/candidates/V076NativeEconomicSaveMain.tscn")
const ColdController := preload("res://scripts/v076/save/v076_native_run_cold_qa_controller_v1.gd")
const Qualification := preload("res://scripts/v076/save/v076_native_run_cold_qualification_v1.gd")
const CardRegistry := preload("res://scripts/v074/facility/v074_card_definition_registry.gd")
const Store := preload("res://scripts/v076/save/v076_native_run_file_store_candidate.gd")
const ContextQuery := preload("res://scripts/v075_runtime/game_runtime_context_query.gd")
const Profile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const OwnerSave := preload("res://scripts/v076/save/v076_native_economic_run_owner_candidate.gd")
const FlowSave := preload("res://scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd")
const PHASE_ROOT := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/native-save-qualified-cold-20261016T031803Z"
const APPROVAL_PATH := PHASE_ROOT + "/QUALIFICATION-APPROVAL-R3.json"
const QUALIFICATION_ROOT := "res://data/v076/native_run_cold_qa_qualification_v1.json"
const SCOPE := "local_native_save_cold_process_20261016_v1"
const PROFILE_PREFIX := "E:/SpaceSyndicateData/profiles/ae850e00e6a28132/validation/"
const PARAMETERS := {"player_count": 6, "seed": 900626764, "map_seed": 900626764,
	"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	"standard_economic_mode": Profile.PROFILE_ID, "chapter_start_contract": {}}
@export var auto_run := true
@export var mode := "inspect"
@export var qualification_record_path := APPROVAL_PATH
@export var artifact_root := PHASE_ROOT + "/inspected-bench"
@export var expected_writer_report_path := ""
@export var expected_writer_process_result_path := ""
var last_report: Dictionary = {}
var _running := false
var _finished := false
var _deadline := 0
var _run_root := ""
var _source_fp := ""
var _root_sha := ""
var _approval_sha := ""
var _main: Node
var _flow: Node
var _screen: Control
var _controller: Node
var _previous_scene: Node
var _receipts: Array[Dictionary] = []
var _lifecycle: Array[Dictionary] = []
var _public_results: Array[Dictionary] = []
var _ready_bundles: Array[Dictionary] = []
var _failures: Array[String] = []
var _checks: Array[Dictionary] = []
var _comparisons: Array[Dictionary] = []
var _paid: Dictionary = {}
var _queued: Dictionary = {}
func _ready() -> void:
	if mode == GUI_OBSERVER_MODE:
		call_deferred("_gui_begin")
		return
	if auto_run:
		call_deferred("_auto_inspect")
func _auto_inspect() -> void:
	if mode == GUI_OBSERVER_MODE:
		return
	await run() # A Bench stays open, including its real idle Main, for MCP inspection.
func run() -> Dictionary:
	if mode == GUI_OBSERVER_MODE:
		return {"status": "FAIL", "mode": mode, "failures": ["GUI_observer_has_no_driver_run_surface"]}
	if _running: return {"status": "FAIL", "mode": mode, "failures": ["driver_reentry"]}
	if _finished: return last_report.duplicate(true)
	_running = true
	_deadline = Time.get_ticks_msec() + 180000
	last_report = {"schema": "V076NativeDiskColdProcessQAV1", "scope": SCOPE,
		"mode": mode, "status": "FAIL", "pid": OS.get_process_id(),
		"normal_pointer_input": false, "fake_ack_or_tick": false,
		"private_authority_writes_by_qa": false, "default_save_enabled": false,
		"player_driver_independent": false, "authority_artifact_privacy": "authority_secret",
		"qualification_record_path": qualification_record_path}
	if not _check(mode in ["inspect", "writer", "reader"], "supported_mode"): return _finish()
	if not _prepare_artifacts() or not _read_approval() or not _qualify("before_main"): return _finish()
	var profile_path: String = ProjectSettings.globalize_path("user://").replace("\\", "/").trim_suffix("/")
	last_report["profile_path"] = profile_path
	var profile_prefix: String = "E:/SpaceSyndicateData/profiles/" if mode == "inspect" else PROFILE_PREFIX
	if not _check(profile_path.to_lower().begins_with(profile_prefix.to_lower()) and _safe_e(profile_path), "guarded_E_profile_for_selected_mode"): return _finish()
	if not await _create_main(): return _finish()
	if mode == "inspect":
		_check(str(_flow.call("runtime_phase")) == "idle", "inspect_keeps_actual_Main_idle")
		_check(_ready_bundles.is_empty(), "inspect_requested_no_save_or_restore")
		last_report["inspect_only"] = true
	elif mode == "writer":
		await _writer()
	else:
		await _reader()
	_runtime_flags_valid()
	_qualify("after_run")
	return _finish()
func _create_main() -> bool:
	_main = MainScene.instantiate()
	_controller = _main.get_node_or_null("NativeRunSaveCandidate")
	if not _check(is_instance_valid(_controller), "original_candidate_controller_exists"): return false
	# set_script recreates script storage: preserve only the original public scene exports.
	var flow_path: Variant = _controller.get("application_flow_path")
	var menu_path: Variant = _controller.get("menu_lifecycle_path")
	var screen_path: Variant = _controller.get("game_screen_path")
	if not _check(typeof(flow_path) == TYPE_NODE_PATH and flow_path == NodePath("../V075RuntimeComposition")
		and typeof(menu_path) == TYPE_NODE_PATH and menu_path == NodePath("../CommercialMenuLifecycleApplicationFlowController")
		and typeof(screen_path) == TYPE_NODE_PATH and screen_path == NodePath("../V075GameScreen"), "original_controller_public_NodePath_exports"): return false
	_controller.set_script(ColdController)
	_controller.set("application_flow_path", flow_path)
	_controller.set("menu_lifecycle_path", menu_path)
	_controller.set("game_screen_path", screen_path)
	_controller.set("source_manifest_path", QUALIFICATION_ROOT)
	_controller.set("expected_qualification_sha256", _root_sha)
	_flow = _main.get_node_or_null("V075RuntimeComposition")
	_screen = _main.get_node_or_null("V075GameScreen") as Control
	if not _check(is_instance_valid(_flow) and is_instance_valid(_screen), "actual_candidate_flow_and_screen_exist"): return false
	_flow.connect("receipt_ready", _on_receipt)
	_flow.connect("deck_lifecycle_presentation_receipt_ready", _on_lifecycle)
	_flow.connect("public_resolution_ready", _on_public_result)
	_flow.connect("runtime_fault_presented", _on_runtime_fault)
	_flow.connect("candidate_save_ready", _on_save_ready)
	_previous_scene = get_tree().current_scene
	get_tree().root.add_child(_main)
	get_tree().current_scene = _main
	if not await _wait_stage("bound"): return false
	var op: Dictionary = _controller.call("candidate_operation_snapshot") as Dictionary
	return _check(_main.scene_file_path == "res://scenes/candidates/V076NativeEconomicSaveMain.tscn"
		and _controller.get_script() == ColdController and op.get("status") == "idle"
		and str(_main.get_path()) == "/root/Main"
		and op.get("source_fingerprint") == _source_fp, "actual_Main_qualified_instance_binding") and _runtime_flags_valid()
func _writer() -> void:
	if not _check(not FileAccess.file_exists(Store.SAVE_PATH) and not FileAccess.file_exists(Store.TEMP_PATH), "writer_fresh_save_namespace"): return
	var intent: Dictionary = _flow.call("issue_intent", "new_game.start", PARAMETERS) as Dictionary
	_screen.emit_signal("application_intent_requested", intent)
	if not await _wait_receipt(str(intent.get("intent_id", ""))) or not await _wait_stage("committed"): return
	if not await _clear_ui_gates() or not await _submit("ui.pacing.set", {"multiplier": 0}): return
	if not await _purchase_once() or not await _queue_once() or not _qualify("before_save"): return
	if not await _press_controller_button("SaveCandidateButton") or not await _wait_stage("saved"): return
	if not _check(_ready_bundles.size() == 1, "one_actual_save_ready_bundle"): return
	var io: RefCounted = Store.new()
	var read: Dictionary = io.call("candidate_read_run", _source_fp) as Dictionary
	if not _check(read.get("accepted") == true and read.get("bundle") is Dictionary, "real_Store_read_after_controller_save"): return
	var saved: Dictionary = read["bundle"] as Dictionary
	if not _write_bytes("saved-bundle.bin", var_to_bytes(saved)): return
	if not _check(var_to_bytes(saved) == var_to_bytes(_ready_bundles[0]), "Store_preserves_exact_ready_bundle_bytes"): return
	if not _assert_paid_and_queue(saved): return
	var live: Dictionary = _capture_paused("writer_live_after_save")
	if live.is_empty(): return
	if not _write_bytes("writer-live-bundle.bin", var_to_bytes(live)): return
	if not _compare_bundle(saved, live, "writer_saved_vs_live"): return
	_save_file_proof(read)
	last_report["saved_bundle_path"] = _run_root.path_join("saved-bundle.bin")
	last_report["paid_transaction"] = _paid.duplicate(true)
	last_report["queued_action"] = {"action_id_sha256": str(_queued.get("action_id", "")).sha256_text(),
		"card_instance_id_sha256": str(_queued.get("card_instance_id", "")).sha256_text()}
	last_report["writer_ready_for_cold_reader"] = _failures.is_empty()
func _reader() -> void:
	if not _check(expected_writer_report_path.begins_with(PHASE_ROOT + "/") and _safe_e(expected_writer_report_path), "reader_writer_report_in_this_phase"): return
	var writer: Dictionary = _read_json(expected_writer_report_path, 2097152)
	if not _check(writer.get("status") == "PASS" and writer.get("mode") == "writer"
		and writer.get("writer_ready_for_cold_reader") == true
		and _json_integer(writer.get("pid"), 1, 4294967295)
		and int(writer.get("pid", -1)) != OS.get_process_id()
		and not OS.is_process_running(int(writer.get("pid", -1))), "successful_writer_process_has_exited_different_PID"):
		return
	last_report["writer_report_path"] = expected_writer_report_path
	last_report["writer_report_sha256"] = FileAccess.get_sha256(expected_writer_report_path)
	# JSON metadata numbers may decode as integral floats; binary authority types stay exact.
	last_report["writer_pid_json_value"] = writer["pid"]
	last_report["writer_pid"] = int(writer["pid"])
	if not _writer_process_exit_proof(int(writer["pid"])): return
	if not _check(writer.get("profile_path") == last_report["profile_path"]
		and writer.get("source_fingerprint") == _source_fp
		and writer.get("approval_record_sha256") == _approval_sha, "same_profile_source_and_external_approval"):
		return
	var file_proof: Dictionary = writer.get("save_file", {}) as Dictionary
	var actual_path: String = ProjectSettings.globalize_path(Store.SAVE_PATH).replace("\\", "/")
	if not _check(file_proof.get("path") == actual_path and FileAccess.file_exists(Store.SAVE_PATH)
		and FileAccess.get_sha256(Store.SAVE_PATH) == file_proof.get("sha256"), "same_original_disk_file_before_load"):
		return
	var io: RefCounted = Store.new()
	var read: Dictionary = io.call("candidate_read_run", _source_fp) as Dictionary
	if not _check(read.get("accepted") == true and read.get("bundle") is Dictionary, "fresh_process_real_Store_read"): return
	if not _check(_json_integer(file_proof.get("bytes"), 1, Store.MAX_FILE_BYTES)
		and int(file_proof["bytes"]) == (read.get("bytes", PackedByteArray()) as PackedByteArray).size(), "Writer_JSON_file_size_matches_actual_Store_bytes"): return
	var saved: Dictionary = read["bundle"] as Dictionary
	if not _write_bytes("reader-saved-bundle.bin", var_to_bytes(saved)): return
	var writer_bundle_path: String = str(writer.get("saved_bundle_path", ""))
	if not _check(writer_bundle_path.begins_with(PHASE_ROOT + "/") and _safe_e(writer_bundle_path)
		and FileAccess.get_file_as_bytes(writer_bundle_path) == var_to_bytes(saved), "file_matches_Writer_original_bundle_bytes"):
		return
	var before_results: int = _public_results.size()
	var before_lifecycle: int = _lifecycle.size()
	if not _qualify("before_load") or not await _press_controller_button("LoadCandidateButton") or not await _wait_stage("restored"): return
	if not _check(FileAccess.get_sha256(Store.SAVE_PATH) == file_proof.get("sha256"), "load_did_not_rewrite_save_file"): return
	var live: Dictionary = _capture_paused("reader_live_before_any_new_intent")
	if live.is_empty(): return
	if not _write_bytes("restored-bundle.bin", var_to_bytes(live)): return
	if not _compare_bundle(saved, live, "reader_saved_vs_restored"): return # Stay paused; never continue a typed state mismatch.
	_check(_public_results.size() == before_results and _lifecycle.size() == before_lifecycle, "restore_replayed_no_historical_receipts")
	last_report["restored_bundle_path"] = _run_root.path_join("restored-bundle.bin")
	_save_file_proof(read)
	if not _failures.is_empty(): return
	await _continue_original_queue(saved)
func _writer_process_exit_proof(writer_pid: int) -> bool:
	if not _failures.is_empty(): return false
	if not _check(expected_writer_process_result_path.begins_with(PHASE_ROOT + "/")
		and expected_writer_process_result_path.get_file() == "result.json"
		and _safe_e(expected_writer_process_result_path), "reader_external_writer_result_in_this_phase"): return false
	var result: Dictionary = _read_json(expected_writer_process_result_path, 4194304)
	var remaining: Variant = result.get("remaining_project_runtime_process_ids")
	var valid: bool = result.get("status") == "passed" \
		and _json_integer(result.get("process_exit_code"), 0, 0) \
		and _json_integer(result.get("runner_exit_code"), 0, 0) \
		and _json_integer(result.get("process_id"), 1, 4294967295) \
		and int(result.get("process_id", -1)) == writer_pid \
		and typeof(result.get("raw_capture_failure")) == TYPE_BOOL and result["raw_capture_failure"] == false \
		and typeof(result.get("marker_found")) == TYPE_BOOL and result["marker_found"] == true \
		and remaining is Array and (remaining as Array).is_empty() \
		and result.get("test_script") == "res://tests/v076_native_run_disk_cold_process_qa_v1.gd"
	if not _check(valid, "external_guarded_writer_pass_exit0_marker_and_no_remaining_processes"): return false
	last_report["writer_process_result"] = {"path": expected_writer_process_result_path,
		"sha256": FileAccess.get_sha256(expected_writer_process_result_path), "process_id": writer_pid,
		"status": "passed", "process_exit_code": 0, "runner_exit_code": 0,
		"raw_capture_failure": false, "marker_found": true, "remaining_project_runtime_process_count": 0}
	return true
func _purchase_once() -> bool:
	var before: Dictionary = _flow.call("local_snapshot") as Dictionary
	var track: Dictionary = before.get("unified_track", {}) as Dictionary
	var facts: Dictionary = track.get("viewer_private_facts", {}) as Dictionary
	var quotes: Dictionary = (before.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("quotes_by_source_id", {}) as Dictionary
	var selected: Dictionary = {}
	var quote: Dictionary = {}
	for value: Variant in facts.get("own_segment_items", []) as Array:
		var item: Dictionary = value as Dictionary
		var id: String = str(item.get("instance_id", ""))
		var offered: Dictionary = quotes.get(id, {}) as Dictionary
		if item.get("claimable") == true and item.get("card_kind") == "normal_card" \
			and typeof(offered.get("cash_price")) == TYPE_INT and offered["cash_price"] > 0 \
			and offered.get("credits_affordable") == true and typeof(offered.get("credits_remaining")) == TYPE_INT:
			selected = item.duplicate(true)
			quote = offered.duplicate(true)
			break
	if not _check(not selected.is_empty(), "real_paid_legal_normal_card_available"): return false
	var old_ids: Array[String] = _discard_ids(before)
	var source_id: String = str(selected.get("instance_id", ""))
	var definition: String = str(selected.get("card_definition_id", ""))
	var life_start: int = _lifecycle.size()
	if not await _submit("track.acquire", {"source_instance_id": source_id}): return false
	var after: Dictionary = _flow.call("local_snapshot") as Dictionary
	var after_track: Dictionary = after.get("unified_track", {}) as Dictionary
	var rows: Array = (((after.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("discard", []) as Array)
	var new_cards: Array[Dictionary] = []
	for value: Variant in rows:
		var row: Dictionary = value as Dictionary
		if not old_ids.has(str(row.get("instance_id", ""))):
			new_cards.append(row)
	var source_absent := true
	for value: Variant in (after_track.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array:
		if (value as Dictionary).get("instance_id") == source_id:
			source_absent = false
	var acquired: Array[Dictionary] = []
	for index in range(life_start, _lifecycle.size()):
		var row: Dictionary = _lifecycle[index]
		if row.get("event_kind") == "CARD_ACQUIRE" and row.get("source_track_instance_id") == source_id:
			acquired.append(row)
	var unique_card: bool = new_cards.size() == 1 and rows.size() == old_ids.size() + 1
	var new_id: String = str(new_cards[0].get("instance_id", "")) if unique_card else ""
	var new_definition: String = str(new_cards[0].get("definition_id", "")) if unique_card else ""
	var revision_before: int = int((track.get("public_facts", {}) as Dictionary).get("track_revision", -1))
	var revision_after: int = int((after_track.get("public_facts", {}) as Dictionary).get("track_revision", -1))
	if not _check(source_absent and unique_card and new_definition == definition and revision_after > revision_before
		and acquired.size() == 1 and acquired[0].get("card_instance_id") == new_id
		and _valid_sha(str(acquired[0].get("source_receipt_fingerprint", ""))), "one_real_paid_purchase_discard_and_source_bound_CARD_ACQUIRE"):
		return false
	_paid = {"source_instance_id_sha256": source_id.sha256_text(), "new_card_instance_id_sha256": new_id.sha256_text(),
		"price": quote["cash_price"], "credits_before": quote["credits_remaining"],
		"track_revision_before": revision_before, "track_revision_after": revision_after,
		"source_receipt_fingerprint": acquired[0]["source_receipt_fingerprint"],
		"source_authority_receipt_id": acquired[0].get("source_authority_receipt_id"),
		"lifecycle_receipt_id": acquired[0].get("receipt_id"), "destination": "personal_discard"}
	return true
func _queue_once() -> bool:
	var snapshot: Dictionary = _flow.call("local_snapshot") as Dictionary
	var affordable: Dictionary = snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary
	var selected: Dictionary = {}
	for value: Variant in snapshot.get("legal_actions", []) as Array:
		var option: Dictionary = value as Dictionary
		if option.get("action_domain", "facility") == "facility" and option.get("card_origin_class") == CardRegistry.ORIGIN_STARTER \
			and (affordable.get(str(option.get("card_instance_id", "")), {}) as Dictionary).get("accepted") == true:
			selected = option.duplicate(true)
			break
	if not _check(not selected.is_empty(), "real_affordable_starter_facility_option_available"): return false
	var resolved: Dictionary = _flow.call("resolve_map_target", str(selected["card_instance_id"]),
		str(selected["target_region_id"]), str(selected["facility_type"]),
		str(selected["industry_id"]), str(selected["facility_action_mode"])) as Dictionary
	if not _check(resolved.get("accepted") == true and resolved.get("binding") is Dictionary, "original_live_target_binding_resolves"): return false
	var start: int = _receipts.size()
	if not await _submit("card.queue", {"card_instance_id": selected["card_instance_id"],
		"target_slot_id": selected["target_slot_id"], "target_binding": resolved["binding"]}):
		return false
	for index in range(start, _receipts.size()):
		if _receipts[index].get("intent_kind") == "card.queue" and _receipts[index].get("accepted") == true:
			_queued = (_receipts[index].get("binding", {}) as Dictionary).duplicate(true)
	return _check(not str(_queued.get("action_id", "")).is_empty(), "original_nonempty_queue_identity_captured")
func _assert_paid_and_queue(bundle: Dictionary) -> bool:
	var owner: Dictionary = bundle.get("owner_state", {}) as Dictionary
	var identity: Dictionary = owner.get("identity", {}) as Dictionary
	var actor: String = str(identity.get("local_player_id", ""))
	var acquisition: Dictionary = owner.get("acquisition", {}) as Dictionary
	var cash: Dictionary = (acquisition.get("cash_by_player", {}) as Dictionary).get(actor, {}) as Dictionary
	var matching := 0
	for value: Variant in (cash.get("commits", {}) as Dictionary).values():
		var commit: Dictionary = value as Dictionary
		if commit.get("accepted") == true and commit.get("track_receipt_fingerprint") == _paid.get("source_receipt_fingerprint"):
			matching += 1
	var lineage: Array = ((owner.get("track", {}) as Dictionary).get("authority_state", {}) as Dictionary).get("revision_lineage", []) as Array
	var purchase_lineage := 0
	for value: Variant in lineage:
		if (value as Dictionary).get("request_id") == _paid.get("source_authority_receipt_id"):
			purchase_lineage += 1
	var lifecycle: Dictionary = owner.get("lifecycle", {}) as Dictionary
	var queue: Array = (lifecycle.get("queued_by_player", {}) as Dictionary).get(actor, []) as Array
	var witnesses: Dictionary = owner.get("witnesses", {}) as Dictionary
	_paid["credits_after"] = cash.get("credits")
	return _check(typeof(cash.get("credits")) == TYPE_INT
		and cash["credits"] == int(_paid["credits_before"]) - int(_paid["price"])
		and matching == 1 and purchase_lineage == 1 and lineage.size() > 1
		and (witnesses.get("deck_lifecycle_receipt_ids", {}) as Dictionary).has(_paid.get("lifecycle_receipt_id"))
		and queue.size() == 1 and queue[0] == _queued
		and (lifecycle.get("locked_by_player", {}) as Dictionary).get(actor) == false,
		"saved_real_cash_commit_nonempty_Track_DBG_lineage_and_unlocked_original_queue")
func _continue_original_queue(saved: Dictionary) -> void:
	if not _failures.is_empty(): return
	var owner: Dictionary = saved["owner_state"] as Dictionary
	var actor: String = str((owner["identity"] as Dictionary)["local_player_id"])
	var lifecycle: Dictionary = owner["lifecycle"] as Dictionary
	var queues: Dictionary = lifecycle["queued_by_player"] as Dictionary
	var original: Array = queues.get(actor, []) as Array
	if not _check(original.size() == 1, "reader_original_nonempty_local_queue"): return
	var card_id: String = str((original[0] as Dictionary).get("card_instance_id", ""))
	var batch: int = int(lifecycle["batch_number"])
	var results_start: int = _public_results.size()
	var life_start: int = _lifecycle.size()
	if not await _clear_ui_gates() or not await _submit("submission.lock", {}) or not await _submit("ui.pacing.set", {"multiplier": 1}): return
	var limit: int = mini(_deadline, Time.get_ticks_msec() + 60000)
	var resolved := false
	var observed_phase := ""
	var observed_batch := -1
	while Time.get_ticks_msec() < limit and _failures.is_empty():
		if str(_flow.call("runtime_phase")) == "failed":
			_check(false, "runtime_failed_during_original_queue_continuation")
			return
		var snapshot: Dictionary = _flow.call("local_snapshot") as Dictionary
		var phase: String = str(snapshot.get("phase", ""))
		var proof: Dictionary = _continued_card_proof(card_id, life_start, results_start)
		if proof["fatal"] == true:
			_check(false, "original_saved_card_duplicate_or_unlinked_resolution_receipt")
			return
		if proof["valid"] == true and typeof(snapshot.get("batch_number")) == TYPE_INT \
			and snapshot["batch_number"] >= batch and not phase.is_empty() and phase != "resolving" and _drained():
			resolved = true
			observed_phase = phase
			observed_batch = snapshot["batch_number"]
			break
		await get_tree().process_frame
	if not _check(resolved, "original_restored_card_resolves_once_by_normal_frames"): return
	if observed_phase != "settled" and not await _submit("ui.pacing.set", {"multiplier": 0}): return
	if not await _wait_stage("drained"): return
	var final_proof: Dictionary = _continued_card_proof(card_id, life_start, results_start)
	if not _check(final_proof["valid"] == true, "original_saved_card_has_exactly_one_discard_and_matching_public_resolution"): return
	var final_snapshot: Dictionary = _flow.call("local_snapshot") as Dictionary
	last_report["continuation"] = {"scope": "one_original_restored_local_card_and_its_public_resolution",
		"saved_batch": batch, "observed_batch": observed_batch, "observed_phase": observed_phase,
		"phase": str(final_snapshot.get("phase", "")), "batch": final_snapshot.get("batch_number"),
		"normal_frames_only": true, "original_card_discard_count": final_proof["discard_count"],
		"matching_public_resolution_count": final_proof["matching_public_resolution_count"],
		"reader_card_requeued": false, "global_fifo_verified": false,
		"all_seats_all_receipts_verified": false, "whole_game_terminal_claimed": false}
func _continued_card_proof(card_id: String, life_start: int, results_start: int) -> Dictionary:
	var discards := 0
	var public_id := ""
	for index in range(life_start, _lifecycle.size()):
		var row: Dictionary = _lifecycle[index]
		if row.get("event_kind") == "CARD_DISCARD" and row.get("card_instance_id") == card_id:
			discards += 1
			public_id = str(row.get("public_resolution_receipt_id", ""))
	var paired := 0
	if not public_id.is_empty():
		for index in range(results_start, _public_results.size()):
			if _public_results[index].get("combat_receipt_id") == public_id:
				paired += 1
	return {"valid": discards == 1 and not public_id.is_empty() and paired == 1,
		"fatal": discards > 1 or paired > 1 or (discards == 1 and public_id.is_empty()),
		"discard_count": discards, "matching_public_resolution_count": paired}
func _capture_paused(label: String) -> Dictionary:
	if not _failures.is_empty(): return {}
	var result: Dictionary = _flow.call("candidate_capture_run", _source_fp) as Dictionary
	if not _check(result.get("accepted") == true and result.get("bundle") is Dictionary, label): return {}
	return (result["bundle"] as Dictionary).duplicate(true)
func _compare_bundle(expected: Dictionary, actual: Dictionary, label: String) -> bool:
	var differences: Array[Dictionary] = []
	var typed: bool = _typed_equal(expected, actual, "$", differences)
	var domains: Array[Dictionary] = []
	var left: Dictionary = expected.get("owner_state", {}) as Dictionary
	var right: Dictionary = actual.get("owner_state", {}) as Dictionary
	_check(left.size() == OwnerSave.OWNER_SAVE_FIELDS.size() and right.size() == OwnerSave.OWNER_SAVE_FIELDS.size(), label + "_closed20_owner")
	var expected_flow: Dictionary = expected.get("flow_state", {}) as Dictionary
	var actual_flow: Dictionary = actual.get("flow_state", {}) as Dictionary
	_check(expected_flow.size() == FlowSave.FLOW_FIELDS.size() and actual_flow.size() == FlowSave.FLOW_FIELDS.size(), label + "_closed20_flow")
	for key: String in OwnerSave.OWNER_SAVE_FIELDS:
		domains.append({"domain": key, "typed_equal": left.has(key) and right.has(key) and _typed_equal(left.get(key), right.get(key), "$." + key, []),
			"raw_bytes_equal": var_to_bytes(left.get(key)) == var_to_bytes(right.get(key)),
			"expected_sha256": _fp(left.get(key)), "actual_sha256": _fp(right.get(key))})
	_comparisons.append({"label": label, "all_fields_recursive_typed_equal": typed,
		"complete_raw_bytes_equal": var_to_bytes(expected) == var_to_bytes(actual),
		"expected_bundle_sha256": _fp(expected), "actual_bundle_sha256": _fp(actual),
		"owner_domains": domains, "flow_raw_equal": var_to_bytes(expected_flow) == var_to_bytes(actual_flow),
		"kernel_raw_equal": var_to_bytes(expected.get("kernel_snapshot")) == var_to_bytes(actual.get("kernel_snapshot")),
		"differences": differences, "ignored_fields": [], "normalized_fields": []})
	return _check(typed, label + "_complete_typed_equality_before_continuation")
func _typed_equal(left: Variant, right: Variant, path: String, differences: Array, depth: int = 0) -> bool:
	if depth > 96 or typeof(left) != typeof(right):
		_difference(differences, path, left, right)
		return false
	var equal := true
	if left is Dictionary:
		var a: Dictionary = left as Dictionary
		var b: Dictionary = right as Dictionary
		for key: Variant in a:
			var next: String = path + "." + _path_key(key)
			if not b.has(key):
				_difference(differences, next, a[key], null)
				equal = false
			elif not _typed_equal(a[key], b[key], next, differences, depth + 1):
				equal = false
		for key: Variant in b:
			if not a.has(key):
				_difference(differences, path + "." + _path_key(key), null, b[key])
				equal = false
	elif left is Array:
		var a: Array = left as Array
		var b: Array = right as Array
		if a.size() != b.size():
			_difference(differences, path + ".length", a.size(), b.size())
			equal = false
		for index in range(mini(a.size(), b.size())):
			if not _typed_equal(a[index], b[index], path + "[%d]" % index, differences, depth + 1):
				equal = false
	elif left != right:
		_difference(differences, path, left, right)
		equal = false
	return equal
func _difference(rows: Array, path: String, left: Variant, right: Variant) -> void:
	if rows.size() < 256:
		rows.append({"path": path, "expected_type": typeof(left), "actual_type": typeof(right),
			"expected_sha256": _fp(left), "actual_sha256": _fp(right)})
func _path_key(value: Variant) -> String:
	var key: String = str(value)
	return key if key.is_valid_identifier() else "key_sha_" + key.sha256_text().left(16)
func _submit(kind: String, parameters: Dictionary) -> bool:
	if not _failures.is_empty() or not await _wait_stage("drained"): return false
	var intent: Dictionary = _flow.call("issue_intent", kind, parameters) as Dictionary
	var returned: Dictionary = _flow.call("submit_intent", intent) as Dictionary
	if not _failures.is_empty(): return false
	var same_identity: bool = not str(intent.get("intent_id", "")).is_empty() \
		and returned.get("intent_id") == intent.get("intent_id") and returned.get("intent_kind") == kind
	var buffered_transport: bool = returned.size() == 6 and same_identity \
		and returned.get("schema") == "V076BufferedApplicationInputV1" \
		and typeof(returned.get("buffered")) == TYPE_BOOL and returned["buffered"] == true \
		and typeof(returned.get("pending")) == TYPE_BOOL and returned["pending"] == true \
		and typeof(returned.get("authority_committed")) == TYPE_BOOL and returned["authority_committed"] == false
	var authority_accepted: bool = same_identity and returned.get("schema") == "V075ApplicationReceiptV1" \
		and typeof(returned.get("accepted")) == TYPE_BOOL and returned["accepted"] == true
	if not _check(buffered_transport or authority_accepted, "real_intent_accepted_or_pending_" + kind + "_" + str(returned.get("reason_code", ""))): return false
	# A pending transport is never an authority ACK. Wait for the one real receipt; do not resubmit.
	if not await _wait_receipt(str(intent.get("intent_id", ""))): return false
	return await _wait_stage("drained")
func _wait_receipt(intent_id: String) -> bool:
	var limit: int = mini(_deadline, Time.get_ticks_msec() + 60000)
	while Time.get_ticks_msec() < limit and _failures.is_empty():
		var matches: Array[Dictionary] = []
		for row: Dictionary in _receipts:
			if row.get("intent_id") == intent_id and row.get("schema") == "V075ApplicationReceiptV1":
				matches.append(row)
		if not matches.is_empty(): return _check(matches.size() == 1 and matches[0].get("accepted") == true, "unique_accepted_receipt_" + intent_id)
		await get_tree().process_frame
	return _check(false, "receipt_timeout_" + intent_id)
func _wait_stage(wanted: String) -> bool:
	var limit: int = mini(_deadline, Time.get_ticks_msec() + 60000)
	while Time.get_ticks_msec() < limit and _failures.is_empty():
		var op: Dictionary = _controller.call("candidate_operation_snapshot") as Dictionary
		if op.get("status") == "failed": return _check(false, "controller_failure_" + str(op.get("reason_code", "")))
		var ready := false
		if wanted == "bound":
			ready = (_flow.call("debug_snapshot") as Dictionary).get("composition_ready") == true and str(_flow.call("runtime_phase")) == "idle" and _drained()
		elif wanted == "drained":
			ready = _drained()
		elif wanted == "committed":
			var context: ContextQuery = ContextQuery.from_application(_main)
			var loading: Node = _main.get_node("V075NewGameLoadingOverlay")
			ready = context.snapshot().get("ready") == true and _drained() and not bool(loading.call("is_loading")) and str(_flow.call("runtime_phase")) == "submission"
		else:
			ready = op.get("status") == wanted and _drained()
		if ready: return _check(true, "stage_" + wanted)
		if str(_flow.call("runtime_phase")) == "failed": return _check(false, "runtime_failed_waiting_" + wanted)
		await get_tree().process_frame
	return _check(false, "stage_timeout_" + wanted)
func _drained() -> bool:
	var value: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
	return value.get("pending") == false and value.get("capture_active") == false \
		and typeof(value.get("pending_event_count")) == TYPE_INT and value["pending_event_count"] == 0 \
		and value.get("fault_reason") == ""
func _press_controller_button(name: String) -> bool:
	if not _failures.is_empty(): return false
	var button: Button = _controller.get_node_or_null("CanvasLayer/SavePanel/Margin/Rows/Buttons/" + name) as Button
	var limit: int = mini(_deadline, Time.get_ticks_msec() + 10000)
	while is_instance_valid(button) and button.disabled and Time.get_ticks_msec() < limit and _failures.is_empty():
		await get_tree().process_frame
	if not _failures.is_empty(): return false
	if not _check(is_instance_valid(button) and not button.disabled, "actual_controller_button_enabled_" + name): return false
	button.pressed.emit()
	return true
func _clear_ui_gates() -> bool:
	if not _failures.is_empty(): return false
	var menu: Node = _main.get_node("CommercialMenuLifecycleApplicationFlowController")
	if bool(menu.call("is_menu_visible")) and not _check(menu.call("close_to_table") == true, "original_menu_close_to_table"): return false
	if not _failures.is_empty(): return false
	var skip: Button = _main.find_child("CoachSkipAll", true, false) as Button
	if is_instance_valid(skip) and skip.is_visible_in_tree():
		skip.pressed.emit()
	await get_tree().process_frame
	return _failures.is_empty()
func _runtime_flags_valid() -> bool:
	if not is_instance_valid(_flow): return _check(false, "runtime_flow_missing_for_flag_check")
	var enabled: Variant = _flow.get("_v076_manual_macro_enabled")
	var identity: Dictionary = _flow.call("identity_snapshot") as Dictionary
	last_report["manual_macro_runtime_enabled"] = enabled
	last_report["manual_macro_environment"] = OS.get_environment("V076_MANUAL_MACRO_CONTINUATION")
	last_report["ruleset_persistence"] = {"ruleset_id": identity.get("ruleset_id"), "new_game_only": identity.get("new_game_only"),
		"save_enabled": identity.get("save_enabled"), "continue_enabled": identity.get("continue_enabled")}
	return _check(typeof(enabled) == TYPE_BOOL and enabled == false
		and identity.get("ruleset_id") == "v0.7.5" and identity.get("new_game_only") == true
		and identity.get("save_enabled") == false and identity.get("continue_enabled") == false,
		"actual_R3_OFF_and_unchanged_NewGameOnly_Ruleset")
func _exit_tree() -> void:
	if mode == GUI_OBSERVER_MODE:
		return
	if is_instance_valid(_main):
		if get_tree().current_scene == _main:
			get_tree().current_scene = _previous_scene if is_instance_valid(_previous_scene) and _previous_scene.is_inside_tree() and not _previous_scene.is_queued_for_deletion() else null
		_main.queue_free()
func _discard_ids(snapshot: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for value: Variant in ((snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("discard", []) as Array:
		result.append(str((value as Dictionary).get("instance_id", "")))
	return result
func _read_approval() -> bool:
	if not _check(qualification_record_path == APPROVAL_PATH and _safe_e(qualification_record_path), "fixed_external_approval_path"): return false
	var record: Dictionary = _read_json(qualification_record_path, 65536)
	_approval_sha = FileAccess.get_sha256(qualification_record_path)
	_root_sha = str(record.get("root_sha256", ""))
	last_report["approval_record_sha256"] = _approval_sha
	last_report["qualification_root_sha256"] = _root_sha
	return _check(record.get("schema") == "V076NativeColdQualificationApprovalV1"
		and record.get("scope") == SCOPE and record.get("root_path") == QUALIFICATION_ROOT
		and _valid_sha(_root_sha), "external_approval_schema_scope_root_and_digest")
func _qualify(stage: String) -> bool:
	var value: Dictionary = Qualification.inspect_manifest(QUALIFICATION_ROOT, _root_sha)
	var fp: String = str(value.get("source_fingerprint", ""))
	if not _check(value.get("accepted") == true and _valid_sha(fp)
		and (_source_fp.is_empty() or _source_fp == fp), "original_closed_qualification_" + stage):
		return false
	_source_fp = fp
	last_report["source_fingerprint"] = fp
	var rows: Array = last_report.get("qualification_checks", []) as Array
	rows.append({"stage": stage, "root_sha256": _root_sha, "source_fingerprint": fp, "accepted": true})
	last_report["qualification_checks"] = rows
	return true
func _save_file_proof(read: Dictionary) -> void:
	var path: String = ProjectSettings.globalize_path(Store.SAVE_PATH).replace("\\", "/")
	var bytes: PackedByteArray = read.get("bytes", PackedByteArray()) as PackedByteArray
	_check(_safe_e(path) and FileAccess.get_sha256(path) == read.get("file_fingerprint"), "real_save_file_SHA_matches_Store")
	last_report["save_file"] = {"path": path, "sha256": FileAccess.get_sha256(path),
		"bytes": bytes.size(), "bundle_fingerprint": read.get("bundle_fingerprint"), "source_fingerprint": read.get("source_fingerprint")}
func _prepare_artifacts() -> bool:
	artifact_root = artifact_root.replace("\\", "/").trim_suffix("/")
	if not _check(artifact_root.begins_with(PHASE_ROOT + "/") and _safe_e(artifact_root), "artifacts_stay_in_authorized_phase_without_links"): return false
	var created: Error = DirAccess.make_dir_recursive_absolute(artifact_root)
	if not _check(created in [OK, ERR_ALREADY_EXISTS] and _safe_e(artifact_root), "artifact_container_ready"): return false
	_run_root = artifact_root.path_join("run-%d-%d-%s" % [OS.get_process_id(), Time.get_ticks_usec(), Time.get_datetime_string_from_system(true).replace(":", "").replace("-", "")])
	if not _check(not DirAccess.dir_exists_absolute(_run_root) and DirAccess.make_dir_absolute(_run_root) == OK and _safe_e(_run_root), "unique_append_only_run_directory"): return false
	last_report["artifact_root"] = _run_root
	last_report["report_path"] = _run_root.path_join("report.json")
	return true
func _safe_e(path: String) -> bool:
	var p: String = path.replace("\\", "/").trim_suffix("/")
	if not p.is_absolute_path() or not p.begins_with("E:/SpaceSyndicateData/") \
		or p.contains("..") or p.contains("//") or p.substr(3).contains(":"): return false
	var cursor := "E:/"
	for part: String in p.substr(3).split("/", false):
		if part.is_empty() or part.contains(":"): return false
		var directory: DirAccess = DirAccess.open(cursor)
		if directory == null or directory.is_link(part): return false
		if not directory.dir_exists(part) and not directory.file_exists(part): return true
		cursor = cursor.path_join(part)
	return true
func _read_json(path: String, cap: int) -> Dictionary:
	if not _safe_e(path): return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null: return {}
	var size: int = file.get_length()
	if size < 1 or size > cap:
		file.close()
		return {}
	var bytes: PackedByteArray = file.get_buffer(size)
	file.close()
	var text: String = bytes.get_string_from_utf8()
	if text.to_utf8_buffer() != bytes: return {}
	var parsed: Variant = JSON.parse_string(text)
	return parsed as Dictionary if parsed is Dictionary else {}
func _write_bytes(name: String, bytes: PackedByteArray) -> bool:
	var path: String = _run_root.path_join(name)
	if _run_root.is_empty() or not _safe_e(path) or FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path): return _check(false, "artifact_refuses_overwrite_or_unsafe_path_" + name)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null: return _check(false, "artifact_open_failed_" + name)
	file.store_buffer(bytes)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	return _check(error == OK and FileAccess.get_file_as_bytes(path) == bytes, "artifact_complete_byte_readback_" + name)
func _check(ok: bool, label: String) -> bool:
	_checks.append({"check": label, "passed": ok})
	if not ok:
		_failures.append(label)
	return ok
func _fp(value: Variant) -> String:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK or context.update(var_to_bytes(value)) != OK: return ""
	return context.finish().hex_encode()
func _json_integer(value: Variant, minimum: int, maximum: int) -> bool:
	if typeof(value) == TYPE_INT: return value >= minimum and value <= maximum
	if typeof(value) != TYPE_FLOAT: return false
	var number: float = float(value)
	return is_finite(number) and floor(number) == number and number >= float(minimum) and number <= float(maximum)
func _valid_sha(value: String) -> bool:
	return value.length() == 64 and value.is_valid_hex_number(false)
func _on_receipt(value: Dictionary) -> void:
	_receipts.append(value.duplicate(true))
func _on_lifecycle(value: Dictionary) -> void:
	_lifecycle.append(value.duplicate(true))
func _on_public_result(value: Dictionary) -> void:
	_public_results.append(value.duplicate(true))
func _on_runtime_fault(value: Dictionary) -> void:
	_check(false, "actual_runtime_fault_" + str(value.get("reason_code", "unknown")))
func _on_save_ready(value: Dictionary) -> void:
	_ready_bundles.append(value.duplicate(true))
func _finish() -> Dictionary:
	last_report["checks"] = _checks.duplicate(true)
	last_report["check_count"] = _checks.size()
	last_report["failures"] = _failures.duplicate()
	last_report["comparisons"] = _comparisons.duplicate(true)
	last_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	last_report["positive_disk_save"] = mode == "writer" and last_report.get("writer_ready_for_cold_reader") == true
	last_report["cold_process_restore"] = mode == "reader" and last_report.has("continuation") and _failures.is_empty()
	last_report["whole_game_terminal_claimed"] = false
	if not _run_root.is_empty():
		var encoded: PackedByteArray = (JSON.stringify(last_report, "\t") + "\n").to_utf8_buffer()
		if not _write_bytes("report.json", encoded):
			last_report["status"] = "FAIL"
			last_report["failures"] = _failures.duplicate()
	_running = false
	_finished = true
	return last_report.duplicate(true)

# Explicit original-GUI observation lane. Never instantiate or replace Main.
const GUI_OBSERVER_MODE := "original_gui_observer"
const GUI_OBSERVER_MAIN := "res://scenes/candidates/V076NativeEconomicSaveGuiSuccessorMain.tscn"
const GUI_OBSERVER_MANIFEST := "res://data/v076/native_run_candidate_sources_gui_successor_v1.json"
const GUI_OBSERVER_CONTROLLER := "res://scripts/v076/save/v076_native_run_save_candidate_controller.gd"
const GUI_OBSERVER_PHASE := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/formal-entry-successor-execution-20261018-001/"
const GuiSourceGuard := preload("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
var gui_observer_snapshot: Dictionary = {}
var _gui_main: Node
var _gui_flow: Node
var _gui_controller: Node
var _gui_source_fp := ""
var _gui_configured_root := ""
var _gui_root := ""
var _gui_busy := false
var _gui_reader := false
var _gui_profile_identity: Dictionary = {}
var _gui_reader_baseline_captured := false
var _gui_first_failure_ticks_usec := 0
var _gui_initial_bytes := PackedByteArray()
var _gui_initial_sha := ""
var _gui_latest_sha := ""
var _gui_report_sequence := 0
var _gui_capture_sequence := 0
var _gui_started_msec := 0
var _gui_checks: Array[Dictionary] = []
var _gui_failures: Array[String] = []
var _gui_comparisons: Array[Dictionary] = []
var _gui_artifacts: Array[Dictionary] = []
var _gui_pending_boundaries: Array[Dictionary] = []
var _gui_previous_preserved := false

const GuiAssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const GuiWire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
var _gui_owner: Node
var _gui_kernel: Node
var _gui_queue_expected: Dictionary = {}
var _gui_queue_lock_witness: Dictionary = {}
var _gui_queue_commits: Array[Dictionary] = []
var _gui_queue_observing := false
var _gui_public_results: Array[Dictionary] = []
var _gui_lifecycle: Array[Dictionary] = []
var _gui_fifo_report: Dictionary = {}
var _gui_fee_previous_assets: Dictionary = {}
var _gui_rule_clock_observations: Array[Dictionary] = []
var _gui_boundary_clock_samples: Array[Dictionary] = []
var _gui_fee_commit_count := 0
var _gui_saved_tick := -1
var _gui_resolution_start := 0
var _gui_lifecycle_start := 0
var _gui_continuation_verified := false
var _gui_financial_coverage := {"verified_commit_count": 0, "nonzero_consumption_commits": 0,
	"refund_commits": 0, "nonzero_reservation_refund_commits": 0, "zero_reservation_commits": 0,
	"unsupported_or_interleaved_delta_count": 0}

const GUI_FAILURE_REPORT_MAX_BYTES := 2097152

func _gui_write_terminal_failure_report(report: Dictionary) -> bool:
	# This is only the terminal FAIL JSON receipt, never a general blob or
	# saved-payload writer. The first business failure remains latched.
	if mode != GUI_OBSERVER_MODE or _gui_failures.is_empty() or _gui_report_sequence <= 0:
		return false
	var name: String = "%03d-FAIL-report.json" % _gui_report_sequence
	var path: String = _gui_root.path_join(name)
	if _gui_root.is_empty() or not _gui_configured_root.begins_with(GUI_OBSERVER_PHASE) \
		or not _gui_root.begins_with(_gui_configured_root.path_join("gui-%d-" % OS.get_process_id())) \
		or not _safe_e(_gui_configured_root) or not _safe_e(_gui_root) or not _safe_e(path) \
		or name.get_file() != name or name.contains("..") \
		or FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
		return false
	if report.get("schema") != "V076OriginalGuiAuthorityObserverV1" or report.get("status") != "FAIL" \
		or report.get("pid") != OS.get_process_id() or report.get("report_path") != path \
		or report.get("artifact_root") != _gui_root or report.get("configured_artifact_root") != _gui_configured_root \
		or report.get("failure_latched") != true or report.get("first_failure") != _gui_failures[0] \
		or report.get("failed_check_count") != _gui_failures.size() \
		or report.get("scope") != "original_Controller_GUI_complete_persisted_bundle_only" \
		or report.get("default_formal_qualification") != "HOLD":
		return false
	var bytes: PackedByteArray = (JSON.stringify(report, "\t") + "\n").to_utf8_buffer()
	if bytes.is_empty() or bytes.size() > GUI_FAILURE_REPORT_MAX_BYTES:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return false
	var readback := FileAccess.open(path, FileAccess.READ)
	if readback == null:
		return false
	var size: int = readback.get_length()
	if size <= 0 or size > GUI_FAILURE_REPORT_MAX_BYTES or size != bytes.size():
		readback.close()
		return false
	var actual: PackedByteArray = readback.get_buffer(size)
	readback.close()
	if actual != bytes:
		return false
	_gui_artifacts.append({"path": path, "bytes": bytes.size(), "sha256": _gui_bytes_sha(bytes),
		"scope": "terminal_failure_report_only"})
	return true


func _gui_prepare_profile_identity() -> bool:
	var profile: String = ProjectSettings.globalize_path("user://").replace("\\", "/").trim_suffix("/")
	var save: String = ProjectSettings.globalize_path(Store.SAVE_PATH).replace("\\", "/")
	var temp: String = ProjectSettings.globalize_path(Store.TEMP_PATH).replace("\\", "/")
	var previous: String = ProjectSettings.globalize_path(Store.PREVIOUS_PREFIX).replace("\\", "/")
	var namespace_metadata: Dictionary = {"directory_exists": false, "listing_accepted": false,
		"save_exists": false, "temp_exists": false, "previous_file_names": [],
		"previous_file_count": -1, "all_file_names": [], "subdirectory_names": [],
		"unexpected_entry_names": []}
	_gui_profile_identity = {"schema": "V076OriginalGuiProfileIdentityV1",
		"status": "unverified", "verified": false, "pid": OS.get_process_id(),
		"actual_userdata_root": profile, "executable_path": OS.get_executable_path().replace("\\", "/"),
		"scene_file_path": _gui_main.scene_file_path, "entry_ticks_usec": Time.get_ticks_usec(),
		"namespace_checked_before_store_read": false, "role": "unverified",
		"save_path": save, "temp_path": temp, "previous_prefix": previous,
		"save_virtual_path": Store.SAVE_PATH, "temp_virtual_path": Store.TEMP_PATH,
		"previous_virtual_prefix": Store.PREVIOUS_PREFIX, "namespace_at_entry": namespace_metadata,
		"reader_baseline_status": "not_captured", "reader_baseline_capture_stage": "not_captured",
		"content_reads_before_original_load": 0, "content_read_counter_scope": "Observer_only",
		"content_read_authorization": "original_Controller_saved_or_restored_operation_only"}
	if not _gui_check(_gui_configured_root.begins_with(GUI_OBSERVER_PHASE) and _safe_e(_gui_configured_root) \
		and profile.begins_with(PROFILE_PREFIX) and _safe_e(profile), "fixed_phase_and_validation_E_paths"):
		return false
	if not _gui_check(save == profile.path_join("native_run_candidate/run-v1.save") \
		and temp == save + ".pending" and previous == save + ".previous-" \
		and _safe_e(save) and _safe_e(temp) and _safe_e(previous), "actual_Game_fixed_Save_namespace_paths"):
		return false
	var folder: String = save.get_base_dir()
	if not _gui_check(_safe_e(folder) and not FileAccess.file_exists(folder) \
		and not DirAccess.dir_exists_absolute(save) and not DirAccess.dir_exists_absolute(temp), \
		"actual_Game_Save_namespace_is_guarded_directory"):
		return false
	namespace_metadata["directory_exists"] = DirAccess.dir_exists_absolute(folder)
	var previous_names: Array[String] = []
	var unexpected: Array[String] = []
	if namespace_metadata["directory_exists"]:
		var directory := DirAccess.open(folder)
		if not _gui_check(directory != null, "actual_Game_Save_namespace_metadata_open"):
			return false
		directory.include_hidden = true
		directory.include_navigational = false
		if not _gui_check(directory.list_dir_begin() == OK, "actual_Game_Save_namespace_metadata_listing_begin"):
			return false
		var names: Array[String] = []
		var subdirectories: Array[String] = []
		var entry: String = directory.get_next()
		while not entry.is_empty():
			if not _gui_check(not directory.is_link(entry) and _safe_e(folder.path_join(entry)), \
				"actual_Game_Save_namespace_entry_safe_" + entry):
				directory.list_dir_end()
				return false
			if directory.current_is_dir():
				subdirectories.append(entry)
				unexpected.append(entry + "/")
			else:
				names.append(entry)
				if entry.begins_with(Store.PREVIOUS_PREFIX.get_file()):
					previous_names.append(entry)
				elif entry != Store.SAVE_PATH.get_file() and entry != Store.TEMP_PATH.get_file():
					unexpected.append(entry)
			entry = directory.get_next()
		directory.list_dir_end()
		names.sort()
		subdirectories.sort()
		previous_names.sort()
		unexpected.sort()
		namespace_metadata["all_file_names"] = Array(names)
		namespace_metadata["subdirectory_names"] = Array(subdirectories)
	namespace_metadata["save_exists"] = FileAccess.file_exists(save)
	namespace_metadata["temp_exists"] = FileAccess.file_exists(temp)
	namespace_metadata["previous_file_names"] = previous_names
	namespace_metadata["previous_file_count"] = previous_names.size()
	namespace_metadata["unexpected_entry_names"] = unexpected
	namespace_metadata["listing_accepted"] = true
	_gui_profile_identity["namespace_checked_before_store_read"] = true
	_gui_profile_identity["role"] = "reader" if namespace_metadata["save_exists"] else "writer"
	_gui_profile_identity["content_reads_before_original_load_applicable"] = namespace_metadata["save_exists"]
	_gui_profile_identity["reader_baseline_status"] = "waiting_original_load" if namespace_metadata["save_exists"] else "not_reader"
	if not _gui_check(namespace_metadata["temp_exists"] == false and previous_names.is_empty() and unexpected.is_empty(), \
		"actual_Game_entry_has_no_pending_previous_or_unexpected_namespace_entries"):
		return false
	if not _gui_check(namespace_metadata["save_exists"] == true or namespace_metadata["all_file_names"].is_empty(), \
		"Writer_fresh_original_Save_namespace_or_Reader_existing_original_slot"):
		return false
	_gui_profile_identity["status"] = "verified"
	_gui_profile_identity["verified"] = true
	return true

func _gui_capture_reader_baseline_after_original_load() -> Dictionary:
	if not _gui_failures.is_empty():
		return {}
	if not _gui_check(_gui_reader and _gui_busy and not _gui_reader_baseline_captured \
		and _gui_initial_bytes.is_empty() and gui_observer_snapshot.get("status") == "waiting" \
		and _gui_profile_identity.get("verified") == true \
		and _gui_profile_identity.get("reader_baseline_status") == "waiting_original_load", \
		"Reader_baseline_waits_for_original_Load_and_is_captured_once"):
		return {}
	var operation: Dictionary = _gui_controller.call("candidate_operation_snapshot") as Dictionary
	if not _gui_check(operation.get("operation") == "load" and operation.get("status") == "restored" \
		and operation.get("source_fingerprint") == _gui_source_fp \
		and _valid_sha(str(operation.get("save_file_fingerprint", ""))) \
		and _valid_sha(str(operation.get("bundle_fingerprint", ""))), \
		"Reader_original_Controller_Load_completed_before_Observer_content_read"):
		return {}
	# The wrapper first binds Game identity and the original Writer file SHA,
	# then sends normal Load input. This is explicitly a post-Load baseline,
	# never a claim that the Observer sampled saved payload bytes at entry.
	var initial: Dictionary = Store.new().candidate_read_run(_gui_source_fp)
	if not _gui_check(initial.get("accepted") == true and initial.get("bundle") is Dictionary, \
		"Reader_initial_original_Store_read_after_original_Load"):
		return {}
	var bytes: PackedByteArray = initial.get("bytes", PackedByteArray()) as PackedByteArray
	var fingerprint: String = str(initial.get("file_fingerprint", ""))
	if not _gui_check(not bytes.is_empty() and fingerprint == _gui_bytes_sha(bytes) \
		and fingerprint == operation.get("save_file_fingerprint") \
		and initial.get("bundle_fingerprint") == operation.get("bundle_fingerprint") \
		and typeof(operation.get("bytes")) == TYPE_INT and bytes.size() == operation.get("bytes"), \
		"Reader_post_Load_baseline_matches_original_Controller_complete_file"):
		return {}
	_gui_initial_bytes = bytes.duplicate()
	_gui_initial_sha = fingerprint
	_gui_latest_sha = fingerprint
	_gui_reader_baseline_captured = true
	_gui_profile_identity["reader_baseline_status"] = "captured_after_original_load"
	_gui_profile_identity["reader_baseline_capture_stage"] = "after_original_Controller_restored_operation"
	_gui_profile_identity["reader_baseline_file_sha256"] = fingerprint
	_gui_profile_identity["reader_baseline_file_bytes"] = bytes.size()
	_gui_profile_identity["reader_baseline_tick_observed"] = operation.get("current_tick")
	return initial

func _gui_begin() -> void:
	gui_observer_snapshot = {"schema": "V076OriginalGuiAuthorityObserverV1",
		"status": "waiting", "pid": OS.get_process_id(), "failed_check_count": 0,
		"strict_comparison_count": 0, "report_path": "", "artifact_root": "",
		"configured_artifact_root": "", "source_fingerprint": "",
		"initial_save_file_sha256": "", "latest_save_file_sha256": "",
		"previous_original_preserved": false, "failure_latched": false,
		"first_failure": "", "first_failure_ticks_usec": 0, "profile_identity": {}}
	_gui_started_msec = Time.get_ticks_msec()
	_gui_main = get_parent()
	if not _gui_check(is_instance_valid(_gui_main) and _gui_main.scene_file_path == GUI_OBSERVER_MAIN \
		and get_tree().current_scene == _gui_main, "exact_original_gui_Main_root"):
		_gui_publish("FAIL")
		return
	_gui_flow = _gui_main.get_node_or_null("V075RuntimeComposition")
	_gui_controller = _gui_main.get_node_or_null("NativeRunSaveCandidate")
	if not _gui_check(is_instance_valid(_gui_flow) and is_instance_valid(_gui_controller) \
		and _gui_controller.get_script() != null \
		and _gui_controller.get_script().resource_path == GUI_OBSERVER_CONTROLLER \
		and _gui_controller.get("source_manifest_path") == GUI_OBSERVER_MANIFEST \
		and _gui_controller.has_method("candidate_operation_snapshot") \
		and _gui_flow.get_script() != null \
		and _gui_flow.get_script().resource_path == "res://scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd" \
		and _gui_flow.has_method("candidate_capture_run") and _gui_flow.has_signal("candidate_save_ready"), \
		"original_Controller_Flow_and_manifest_identity"):
		_gui_publish("FAIL")
		return
	var source: Dictionary = GuiSourceGuard.inspect_manifest(GUI_OBSERVER_MANIFEST)
	_gui_source_fp = str(source.get("source_fingerprint", ""))
	if not _gui_check(source.get("accepted") == true and _valid_sha(_gui_source_fp), "closed_successor_source_binding"):
		_gui_publish("FAIL")
		return
	_gui_configured_root = OS.get_environment("V076_GUI_OBSERVER_ARTIFACT_ROOT").replace("\\", "/").trim_suffix("/")
	if not _gui_prepare_profile_identity():
		_gui_publish("FAIL")
		return
	if not _gui_check(DirAccess.make_dir_recursive_absolute(_gui_configured_root) in [OK, ERR_ALREADY_EXISTS] \
		and _safe_e(_gui_configured_root), "guarded_observer_container"):
		_gui_publish("FAIL")
		return
	_gui_root = _gui_configured_root.path_join("gui-%d-%d-%s" % [OS.get_process_id(), Time.get_ticks_usec(), Time.get_datetime_string_from_system(true).replace(":", "").replace("-", "")])
	if not _gui_check(not DirAccess.dir_exists_absolute(_gui_root) and not FileAccess.file_exists(_gui_root) \
		and DirAccess.make_dir_absolute(_gui_root) == OK and _safe_e(_gui_root), "unique_PID_ticks_observer_directory"):
		_gui_publish("FAIL")
		return
	# Entry identity/namespace checks are metadata only. The Reader does not
	# read a saved payload before the wrapper binds this actual Game identity
	# and sends the original Load input. The original Controller remains owner.
	_gui_reader = _gui_profile_identity.get("role") == "reader"
	_gui_owner = _gui_main.get_node_or_null("V075RuntimeComposition/V075RuntimeOwner")
	_gui_kernel = _gui_main.get_node_or_null("V075RuntimeComposition/V076DeterministicKernel")
	if not _gui_check(is_instance_valid(_gui_owner) and _gui_owner.get_script() == OwnerSave \
		and _gui_owner.has_signal("resolution_presented") and is_instance_valid(_gui_kernel) \
		and _gui_kernel.get_script() != null \
		and _gui_kernel.get_script().resource_path == "res://scripts/v076/simulation/v076_deterministic_kernel.gd", \
		"exact_readonly_authority_observer_binding"):
		_gui_publish("FAIL")
		return
	_gui_owner.connect("resolution_presented", _gui_on_authority_resolution)
	_gui_flow.connect("public_resolution_ready", _gui_on_public_forwarded)
	_gui_flow.connect("deck_lifecycle_presentation_receipt_ready", _gui_on_lifecycle_forwarded)
	_gui_flow.connect("candidate_save_ready", _gui_on_save_ready)
	_gui_flow.connect("runtime_fault_presented", _gui_on_runtime_fault)
	_gui_publish("waiting")

func _process(_delta: float) -> void:
	if mode != GUI_OBSERVER_MODE or gui_observer_snapshot.is_empty() or not _gui_failures.is_empty():
		return
	if Time.get_ticks_msec() - _gui_started_msec > 600000:
		_gui_check(false, "original_gui_observer_600_second_deadline")
		_gui_publish("FAIL")
		return
	_gui_update_queue_readiness()
	if _gui_busy or not is_instance_valid(_gui_controller):
		return
	var operation: Dictionary = _gui_controller.call("candidate_operation_snapshot") as Dictionary
	if operation.get("status") == "failed":
		_gui_check(false, "original_Controller_failed_" + str(operation.get("reason_code", "unknown")))
		_gui_publish("FAIL")
		return
	if operation.get("status") == "restored" and gui_observer_snapshot.get("status") == "waiting":
		_gui_busy = true
		_gui_verify_restored()

func _gui_on_save_ready(bundle: Dictionary) -> void:
	if mode != GUI_OBSERVER_MODE or not _gui_failures.is_empty():
		return
	var stage := "writer"
	if _gui_reader:
		stage = "continued"
	var expected_status := "restored_verified" if _gui_reader else "waiting"
	if not _gui_check(not _gui_busy and gui_observer_snapshot.get("status") == expected_status, "single_original_SaveReady_" + stage):
		_gui_publish("FAIL")
		return
	_gui_busy = true
	call_deferred("_gui_verify_saved", bundle.duplicate(true), stage)

func _gui_verify_saved(ready: Dictionary, stage: String) -> void:
	if not _gui_failures.is_empty():
		return
	var expected_stage: String = "continued" if _gui_reader else "writer"
	var expected_status: String = "restored_verified" if _gui_reader else "waiting"
	if not _gui_check(_gui_busy and stage == expected_stage \
		and gui_observer_snapshot.get("status") == expected_status \
		and _gui_profile_identity.get("verified") == true, "deferred_original_SaveReady_stage_guard"):
		_gui_publish("FAIL")
		return
	if not _gui_write_blob(stage + "-save-ready.bundle.bin", var_to_bytes(ready)):
		_gui_publish("FAIL")
		return
	var operation: Dictionary = _gui_controller.call("candidate_operation_snapshot") as Dictionary
	if not _gui_check(operation.get("status") == "saved" and operation.get("source_fingerprint") == _gui_source_fp, "original_Controller_saved_" + stage):
		_gui_publish("FAIL")
		return
	var disk: Dictionary = Store.new().candidate_read_run(_gui_source_fp)
	if not _gui_check(disk.get("accepted") == true and disk.get("bundle") is Dictionary, "original_Store_readback_" + stage):
		_gui_publish("FAIL")
		return
	var bytes: PackedByteArray = disk.get("bytes", PackedByteArray()) as PackedByteArray
	_gui_latest_sha = str(disk.get("file_fingerprint", ""))
	if not _gui_check(not bytes.is_empty() and _gui_latest_sha == _gui_bytes_sha(bytes) \
		and operation.get("save_file_fingerprint") == _gui_latest_sha, "exact_original_Save_file_" + stage):
		_gui_publish("FAIL")
		return
	if stage == "writer":
		_gui_initial_bytes = bytes.duplicate()
		_gui_initial_sha = _gui_latest_sha
	if not _gui_write_blob(stage + "-disk.save", bytes) \
		or not _gui_write_blob(stage + "-disk.bundle.bin", var_to_bytes(disk["bundle"])) \
		or not _gui_compare(ready, disk["bundle"], stage + "_SaveReady_vs_real_disk"):
		_gui_publish("FAIL")
		return
	if stage == "writer" and not _gui_prepare_saved_contract(ready):
		_gui_publish("FAIL")
		return
	if not await _gui_verify_six_live(ready, stage):
		_gui_publish("FAIL")
		return
	if stage == "continued":
		if not _gui_finish_continuation():
			_gui_publish("FAIL")
			return
		if not _gui_check(_gui_reader and _gui_latest_sha != _gui_initial_sha, "explicit_continued_Save_changed_slot"):
			_gui_publish("FAIL")
			return
		if not _gui_previous_original():
			_gui_publish("FAIL")
			return
	_gui_busy = false
	_gui_publish("continued_saved_verified" if stage == "continued" else "writer_saved_verified")

func _gui_verify_restored() -> void:
	if not _gui_failures.is_empty():
		return
	var disk: Dictionary = _gui_capture_reader_baseline_after_original_load()
	if disk.is_empty():
		_gui_publish("FAIL")
		return
	if not _gui_check(_gui_reader and not _gui_initial_bytes.is_empty(), "cold_Reader_has_original_disk_baseline"):
		_gui_publish("FAIL")
		return
	var operation: Dictionary = _gui_controller.call("candidate_operation_snapshot") as Dictionary
	if not _gui_check(disk.get("accepted") == true and disk.get("bundle") is Dictionary \
		and operation.get("status") == "restored" and operation.get("source_fingerprint") == _gui_source_fp \
		and operation.get("save_file_fingerprint") == _gui_initial_sha \
		and disk.get("file_fingerprint") == _gui_initial_sha \
		and (disk.get("bytes", PackedByteArray()) as PackedByteArray) == _gui_initial_bytes, \
		"original_Load_keeps_exact_saved_disk"):
		_gui_publish("FAIL")
		return
	if not _gui_write_blob("restored-baseline.save", _gui_initial_bytes) \
		or not _gui_write_blob("restored-baseline.bundle.bin", var_to_bytes(disk["bundle"])):
		_gui_publish("FAIL")
		return
	if not _gui_prepare_saved_contract(disk["bundle"]):
		_gui_publish("FAIL")
		return
	if not await _gui_verify_six_live(disk["bundle"], "restored"):
		_gui_publish("FAIL")
		return
	_gui_resolution_start = _gui_public_results.size()
	_gui_lifecycle_start = _gui_lifecycle.size()
	_gui_busy = false
	_gui_publish("restored_verified")

func _gui_verify_six_live(expected: Dictionary, stage: String) -> bool:
	for index in range(6):
		if index > 0:
			await get_tree().process_frame
		if not _gui_failures.is_empty():
			return false
		var live: Dictionary = await _gui_capture_complete(stage, index)
		if live.is_empty():
			return false
		if not _gui_write_blob("%s-live-%02d.bundle.bin" % [stage, index], var_to_bytes(live)):
			return false
		if not _gui_verify_boundary_clock(live, stage, index):
			return false
		if not _gui_compare(expected, live, "%s_live_%02d" % [stage, index]):
			return false
	var source: Dictionary = GuiSourceGuard.inspect_manifest(GUI_OBSERVER_MANIFEST)
	return _gui_check(source.get("accepted") == true and source.get("source_fingerprint") == _gui_source_fp, "source_unchanged_after_" + stage)

func _gui_capture_complete(stage: String, index: int) -> Dictionary:
	var deadline := Time.get_ticks_msec() + 30000
	while _gui_failures.is_empty():
		_gui_capture_sequence += 1
		# This original public capture normally records a Native checkpoint
		# fingerprint. No cache is cleared, imported, fabricated or normalized.
		var captured: Dictionary = _gui_flow.call("candidate_capture_run", _gui_source_fp) as Dictionary
		if not _gui_failures.is_empty():
			return {}
		if captured.get("accepted") == true and captured.get("bundle") is Dictionary:
			return (captured["bundle"] as Dictionary).duplicate(true)
		var reason: String = str(captured.get("reason_code", "capture_failed"))
		_gui_pending_boundaries.append({"stage": stage, "sample": index, "reason_code": reason, "capture_sequence": _gui_capture_sequence})
		if reason not in ["candidate_publication_pending", "candidate_tick_consumer_pending", "tick_consumer_not_committed", "save_waits_for_owner_tick_continuation", "save_waits_for_owned_worker_or_projection", "save_waits_for_batch_maintenance"] \
			or Time.get_ticks_msec() >= deadline:
			_gui_check(false, "original_capture_rejected_" + stage + "_" + reason)
			return {}
		await get_tree().process_frame
	return {}

func _gui_compare(expected: Dictionary, actual: Dictionary, label: String) -> bool:
	var proof: Dictionary = _gui_comparison_probe(expected, actual)
	var left: Dictionary = expected.get("owner_state", {}) as Dictionary
	var right: Dictionary = actual.get("owner_state", {}) as Dictionary
	var ef: Dictionary = expected.get("flow_state", {}) as Dictionary
	var af: Dictionary = actual.get("flow_state", {}) as Dictionary
	var closed: bool = _gui_closed_fields(expected, FlowSave.BUNDLE_FIELDS) and _gui_closed_fields(actual, FlowSave.BUNDLE_FIELDS) \
		and _gui_closed_fields(left, OwnerSave.OWNER_SAVE_FIELDS) and _gui_closed_fields(right, OwnerSave.OWNER_SAVE_FIELDS) \
		and _gui_closed_fields(ef, FlowSave.FLOW_FIELDS) and _gui_closed_fields(af, FlowSave.FLOW_FIELDS)
	var domains: Array[Dictionary] = []
	var domains_equal := true
	for key: String in OwnerSave.OWNER_SAVE_FIELDS:
		var row: Dictionary = _gui_comparison_probe(left.get(key), right.get(key))
		var equal: bool = left.has(key) and right.has(key) and row["equal"] == true
		domains_equal = domains_equal and equal
		domains.append({"domain": key, "equal": equal, "typed_equal": row["typed_equal"],
			"container_metadata_equal": row["container_metadata_equal"], "raw_bytes_equal": row["raw_equal"],
			"expected_sha256": _fp(left.get(key)), "actual_sha256": _fp(right.get(key))})
	var flow_equal: bool = _gui_comparison_probe(ef, af)["equal"] == true
	var kernel_equal: bool = _gui_comparison_probe(expected.get("kernel_snapshot"), actual.get("kernel_snapshot"))["equal"] == true
	var fingerprints: bool = expected.get("source_fingerprint") == _gui_source_fp and actual.get("source_fingerprint") == _gui_source_fp \
		and expected.get("kernel_snapshot_sha256") == actual.get("kernel_snapshot_sha256")
	var accepted: bool = proof["equal"] == true and closed and domains_equal and flow_equal and kernel_equal and fingerprints
	_gui_comparisons.append({"label": label, "all_fields_recursive_typed_equal": proof["typed_equal"],
		"container_metadata_equal": proof["container_metadata_equal"], "complete_raw_bytes_equal": proof["raw_equal"],
		"closed_field_sets_equal": closed, "native_fingerprints_equal": fingerprints,
		"expected_bundle_sha256": _fp(expected), "actual_bundle_sha256": _fp(actual),
		"owner_domains": domains, "flow_raw_equal": flow_equal, "kernel_raw_equal": kernel_equal,
		"differences": proof["differences"], "metadata_differences": proof["metadata_differences"],
		"ignored_fields": [], "normalized_fields": [], "accepted": accepted})
	return _gui_check(accepted, label + "_complete_raw_typed_metadata_closed_equality")

func _gui_previous_original() -> bool:
	var absolute: String = ProjectSettings.globalize_path(Store.SAVE_PATH).replace("\\", "/")
	var directory: DirAccess = DirAccess.open(absolute.get_base_dir())
	if not _gui_check(directory != null, "continued_Save_previous_directory_exists"):
		return false
	var prefix: String = Store.PREVIOUS_PREFIX.get_file()
	var matches: Array[Dictionary] = []
	for file_name: String in directory.get_files():
		if not file_name.begins_with(prefix):
			continue
		var path: String = absolute.get_base_dir().path_join(file_name)
		if not _gui_check(_safe_e(path) and not directory.is_link(file_name), "continued_Save_previous_safe"):
			return false
		var previous := FileAccess.open(path, FileAccess.READ)
		if not _gui_check(previous != null, "continued_Save_previous_readable"):
			return false
		var size: int = previous.get_length()
		if not _gui_check(size > 0 and size <= Store.MAX_FILE_BYTES, "continued_Save_previous_bounded"):
			previous.close()
			return false
		var bytes: PackedByteArray = previous.get_buffer(size)
		previous.close()
		if _gui_bytes_sha(bytes) == _gui_initial_sha and bytes == _gui_initial_bytes:
			matches.append({"path": path, "bytes": size, "sha256": _gui_initial_sha})
	_gui_previous_preserved = matches.size() == 1
	if _gui_previous_preserved:
		if not _gui_write_blob("continued-original-preserved.save", _gui_initial_bytes):
			return false
		gui_observer_snapshot["original_previous_file"] = matches[0]
	return _gui_check(_gui_previous_preserved, "exact_original_slot_preserved_once_in_original_Store_previous")

func _gui_write_blob(name: String, bytes: PackedByteArray) -> bool:
	if not _gui_check(not _gui_root.is_empty() and name.get_file() == name and not name.contains(".."), "observer_artifact_name_" + name):
		return false
	var path: String = _gui_root.path_join(name)
	if not _gui_check(_safe_e(path) and not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(path), "observer_append_only_" + name):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not _gui_check(file != null, "observer_open_" + name):
		return false
	file.store_buffer(bytes)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	var actual: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if not _gui_check(write_error == OK and actual == bytes, "observer_complete_readback_" + name):
		return false
	_gui_artifacts.append({"path": path, "bytes": bytes.size(), "sha256": _gui_bytes_sha(bytes)})
	return true

func _gui_bytes_sha(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		return ""
	context.update(bytes)
	return context.finish().hex_encode()

func _gui_check(accepted: bool, label: String) -> bool:
	if not _gui_failures.is_empty():
		return false
	_gui_checks.append({"name": label, "accepted": accepted})
	if not accepted:
		_gui_first_failure_ticks_usec = Time.get_ticks_usec()
		_gui_failures.append(label)
		gui_observer_snapshot["status"] = "FAIL"
		gui_observer_snapshot["failed_check_count"] = _gui_failures.size()
		gui_observer_snapshot["failure_latched"] = true
		gui_observer_snapshot["first_failure"] = label
		gui_observer_snapshot["first_failure_ticks_usec"] = _gui_first_failure_ticks_usec
	return accepted

func _gui_publish(status: String) -> void:
	if not _gui_failures.is_empty():
		status = "FAIL"
	_gui_report_sequence += 1
	var report_path := ""
	if not _gui_root.is_empty():
		report_path = _gui_root.path_join("%03d-%s-report.json" % [_gui_report_sequence, status])
	gui_observer_snapshot.merge({"schema": "V076OriginalGuiAuthorityObserverV1", "status": status,
		"pid": OS.get_process_id(), "failed_check_count": _gui_failures.size(),
		"failure_latched": not _gui_failures.is_empty(),
		"first_failure": "" if _gui_failures.is_empty() else _gui_failures[0],
		"first_failure_ticks_usec": _gui_first_failure_ticks_usec,
		"profile_identity": _gui_profile_identity.duplicate(true),
		"strict_comparison_count": _gui_comparisons.size(),
		"report_path": report_path, "artifact_root": _gui_root,
		"configured_artifact_root": _gui_configured_root, "source_fingerprint": _gui_source_fp,
		"initial_save_file_sha256": _gui_initial_sha, "latest_save_file_sha256": _gui_latest_sha,
		"previous_original_preserved": _gui_previous_preserved,
		"global_fifo_verified": _gui_continuation_verified,
		"all_saved_actions_all_seats_once_verified": _gui_continuation_verified,
		"fee_semantics_verified": _gui_continuation_verified,
		"rule_time_guard_verified": _gui_continuation_verified}, true)
	if report_path.is_empty():
		if status == "FAIL":
			gui_observer_snapshot["failure_report_write_receipt"] = {"attempted": false,
				"persisted": false, "path": "", "error": "guarded_failure_report_root_unavailable"}
		return
	var report: Dictionary = gui_observer_snapshot.duplicate(true)
	report.merge({"scope": "original_Controller_GUI_complete_persisted_bundle_only",
		"checks": _gui_checks.duplicate(true), "failures": _gui_failures.duplicate(),
		"comparisons": _gui_comparisons.duplicate(true), "artifacts": _gui_artifacts.duplicate(true),
		"pending_boundary_observations": _gui_pending_boundaries.duplicate(true),
		"all_seat_continuation": _gui_fifo_report.duplicate(true),
		"all_saved_action_properties": _gui_continuation_properties() if _gui_continuation_verified else [],
		"fixed_rule_clock_observations": _gui_rule_clock_observations.duplicate(true),
		"safe_boundary_clock_samples": _gui_boundary_clock_samples.duplicate(true),
		"financial_commit_count": _gui_fee_commit_count,
		"financial_branch_coverage": _gui_financial_coverage.duplicate(true),
		"fee_semantics_scope": "only observed supported facility/commodity FIFO commits",
		"unobserved_nonzero_or_refund_branches_claimed_passed": false,
		"financial_delta_mismatch_classification": "unsupported_or_interleaving_requires_diagnosis; not automatic product defect",
		"continuation_proof_scope": "all_saved_seats_and_actual_locked_FIFO; sealed_six_color_asset_cost_or_refund_and_fixed_50ms_rule_clock; no_future_branch_equivalence",
		"capture_count": _gui_capture_sequence,
		"capture_side_effect": "original_Native_capture_normally_registers_issued_checkpoint_fingerprint",
		"nonpersisted_checkpoint_caches_claimed_equal": false,
		"observer_issues_intents": false, "observer_replaces_Controller": false,
		"observer_instantiates_Main": false, "observer_calls_qa_write": false,
		"kernel_guard_relaxed": false, "physical_human_input_claimed": false,
		"full_future_authority_equivalence_claimed": false,
		"default_formal_qualification": "HOLD", "authority_artifact_privacy": "authority_secret"}, true)
	report.erase("failure_report_write_receipt")
	var persisted := false
	if status == "FAIL":
		persisted = _gui_write_terminal_failure_report(report)
		gui_observer_snapshot["failure_report_write_receipt"] = {"attempted": true,
			"persisted": persisted, "path": report_path if persisted else "",
			"error": "" if persisted else "terminal_failure_report_guard_io_or_readback_failed"}
	else:
		persisted = _gui_write_blob(report_path.get_file(), (JSON.stringify(report, "\t") + "\n").to_utf8_buffer())
	if not persisted:
		gui_observer_snapshot["status"] = "FAIL"
		gui_observer_snapshot["failed_check_count"] = _gui_failures.size()
		gui_observer_snapshot["report_path"] = ""
		if status != "FAIL" and not _gui_failures.is_empty():
			_gui_publish("FAIL")

func _gui_on_runtime_fault(receipt: Dictionary) -> void:
	if mode != GUI_OBSERVER_MODE or not _gui_failures.is_empty():
		return
	_gui_check(false, "original_GUI_runtime_fault_" + str(receipt.get("reason_code", "unknown")))
	_gui_publish("FAIL")

func _gui_typed_equal(left: Variant, right: Variant, path: String, differences: Array, depth: int = 0, metadata_differences: Array = []) -> bool:
	if depth > 96 or typeof(left) != typeof(right):
		_gui_difference(differences, path, left, right)
		return false
	var equal := true
	if left is Dictionary:
		var a: Dictionary = left as Dictionary
		var b: Dictionary = right as Dictionary
		var am: Array = [a.is_typed(), a.get_typed_key_builtin(), a.get_typed_value_builtin(),
			a.get_typed_key_class_name(), a.get_typed_value_class_name(), a.get_typed_key_script(), a.get_typed_value_script()]
		var bm: Array = [b.is_typed(), b.get_typed_key_builtin(), b.get_typed_value_builtin(),
			b.get_typed_key_class_name(), b.get_typed_value_class_name(), b.get_typed_key_script(), b.get_typed_value_script()]
		if am != bm or am[5] != null or am[6] != null or bm[5] != null or bm[6] != null \
			or am[1] == TYPE_OBJECT or am[2] == TYPE_OBJECT or bm[1] == TYPE_OBJECT or bm[2] == TYPE_OBJECT:
			_gui_difference(metadata_differences, path + ".@dictionary_metadata", am, bm)
			_gui_difference(differences, path + ".@dictionary_metadata", am, bm)
			equal = false
		if a.size() != b.size():
			_gui_difference(differences, path + ".@key_count", a.size(), b.size())
			equal = false
		var right_keys: Dictionary = {}
		for key: Variant in b:
			if typeof(key) in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]:
				_gui_difference(differences, path + ".@unsupported_key_type", null, key)
				return false
			right_keys[str(typeof(key)) + ":" + var_to_bytes(key).hex_encode()] = key
		for key: Variant in a:
			if typeof(key) in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]:
				_gui_difference(differences, path + ".@unsupported_key_type", key, null)
				return false
			var token: String = str(typeof(key)) + ":" + var_to_bytes(key).hex_encode()
			var next: String = path + "." + _gui_path_key(key)
			if not right_keys.has(token):
				_gui_difference(differences, next + ".@key_type_or_value", key, null)
				equal = false
			elif not _gui_typed_equal(a[key], b[right_keys[token]], next, differences, depth + 1, metadata_differences):
				equal = false
		var left_keys: Dictionary = {}
		for key: Variant in a:
			left_keys[str(typeof(key)) + ":" + var_to_bytes(key).hex_encode()] = true
		for key: Variant in b:
			if not left_keys.has(str(typeof(key)) + ":" + var_to_bytes(key).hex_encode()):
				_gui_difference(differences, path + "." + _gui_path_key(key) + ".@extra_key", null, key)
				equal = false
	elif left is Array:
		var a: Array = left as Array
		var b: Array = right as Array
		var am: Array = [a.is_typed(), a.get_typed_builtin(), a.get_typed_class_name(), a.get_typed_script()]
		var bm: Array = [b.is_typed(), b.get_typed_builtin(), b.get_typed_class_name(), b.get_typed_script()]
		if am != bm or am[3] != null or bm[3] != null or am[1] == TYPE_OBJECT or bm[1] == TYPE_OBJECT:
			_gui_difference(metadata_differences, path + ".@array_metadata", am, bm)
			_gui_difference(differences, path + ".@array_metadata", am, bm)
			equal = false
		if a.size() != b.size():
			_gui_difference(differences, path + ".length", a.size(), b.size())
			equal = false
		for index in range(mini(a.size(), b.size())):
			if not _gui_typed_equal(a[index], b[index], path + "[%d]" % index, differences, depth + 1, metadata_differences):
				equal = false
	elif typeof(left) in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]:
		_gui_difference(differences, path + ".@unsupported_authority_type", left, right)
		equal = false
	elif left != right:
		_gui_difference(differences, path, left, right)
		equal = false
	return equal
func _gui_difference(rows: Array, path: String, left: Variant, right: Variant) -> void:
	if rows.size() < 256:
		rows.append({"path": path, "expected_type": typeof(left), "actual_type": typeof(right),
			"expected_sha256": _fp(left), "actual_sha256": _fp(right)})
func _gui_path_key(value: Variant) -> String:
	var key: String = str(value)
	return key if key.is_valid_identifier() else "key_sha_" + key.sha256_text().left(16)
func _gui_comparison_probe(expected: Variant, actual: Variant) -> Dictionary:
	# Pure QA data comparison. No Main, authority, file, checkpoint or input calls.
	var differences: Array[Dictionary] = []
	var metadata_differences: Array[Dictionary] = []
	var typed: bool = _gui_typed_equal(expected, actual, "$", differences, 0, metadata_differences)
	var raw: bool = var_to_bytes(expected) == var_to_bytes(actual)
	if not raw and differences.is_empty():
		_gui_difference(differences, "$.@raw_representation", expected, actual)
	return {"equal": raw and typed and metadata_differences.is_empty(), "raw_equal": raw,
		"typed_equal": typed, "container_metadata_equal": metadata_differences.is_empty(),
		"differences": differences, "metadata_differences": metadata_differences}

func _gui_closed_fields(value: Dictionary, fields: Array) -> bool:
	if value.size() != fields.size(): return false
	for field: Variant in fields:
		if typeof(field) != TYPE_STRING or not value.has(field): return false
	for key: Variant in value:
		if typeof(key) != TYPE_STRING or not fields.has(key): return false
	return true


func _gui_saved_queue_contract(saved: Dictionary) -> Dictionary:
	var owner: Dictionary = saved.get("owner_state", {}) as Dictionary
	var life: Dictionary = owner.get("lifecycle", {}) as Dictionary
	var identity: Dictionary = owner.get("identity", {}) as Dictionary
	var players: Array = identity.get("player_ids", []) as Array
	var queues: Dictionary = life.get("queued_by_player", {}) as Dictionary
	var locks: Dictionary = life.get("locked_by_player", {}) as Dictionary
	var order: Array = life.get("hidden_order", []) as Array
	# The saved Asset domain is the original sealed save envelope, not the
	# live Owner._asset_state DTO used by the synchronous commit observer.
	# This existing static validator returns only a detached deep copy; it
	# neither installs an Owner state nor changes any Kernel/lease/input.
	var asset_envelope: Dictionary = owner.get("asset", {}) as Dictionary
	var restored_asset: Dictionary = GuiAssetCore.restore_save_state(asset_envelope)
	var asset: Dictionary = restored_asset.get("state", {}) as Dictionary
	var asset_valid: bool = restored_asset.get("restored") == true and restored_asset.get("state") is Dictionary
	var batch_id: Variant = asset.get("batch_id")
	var asset_batch_valid: bool = asset_valid and typeof(batch_id) == TYPE_STRING and not str(batch_id).is_empty()
	var actions: Array[Dictionary] = []
	var ids: Dictionary = {}
	var seats := 0
	var max_queue_size := 0
	var queue_arrays_valid := true
	var binding_dictionaries_valid := true
	var player_key_types_valid := true
	var player_maps_and_hidden_order_valid := true
	var lock_types_valid := true
	var action_ids_valid := true
	var binding_actors_valid := true
	var card_ids_valid := true
	var supported_domains_valid := true
	var shape_valid: bool = players.size() == int((saved.get("genesis_parameters", {}) as Dictionary).get("player_count", -1)) and queues.size() == players.size() \
		and locks.size() == players.size() and order.size() == players.size() and life.get("phase") == "submission"
	for actor: Variant in players:
		var actor_type_valid: bool = typeof(actor) == TYPE_STRING
		player_key_types_valid = player_key_types_valid and actor_type_valid
		var maps_valid: bool = queues.has(actor) and locks.has(actor) and order.count(actor) == 1
		player_maps_and_hidden_order_valid = player_maps_and_hidden_order_valid and maps_valid
		lock_types_valid = lock_types_valid and locks.has(actor) and typeof(locks.get(actor)) == TYPE_BOOL
		if not queues.get(actor) is Array:
			queue_arrays_valid = false
			continue
		var queue: Array = queues[actor] as Array
		if not queue.is_empty(): seats += 1
		max_queue_size = maxi(max_queue_size, queue.size())
		for index in range(queue.size()):
			if not queue[index] is Dictionary:
				binding_dictionaries_valid = false
				continue
			var binding: Dictionary = queue[index] as Dictionary
			var id: String = str(binding.get("action_id", ""))
			var domain: String = str(binding.get("action_domain", "facility"))
			action_ids_valid = action_ids_valid and not id.is_empty() and not ids.has(id)
			binding_actors_valid = binding_actors_valid and binding.get("actor_id") == actor
			card_ids_valid = card_ids_valid and not str(binding.get("card_instance_id", "")).is_empty()
			supported_domains_valid = supported_domains_valid and domain in ["facility", "commodity"]
			ids[id] = true
			actions.append({"action_id": id, "actor_id": actor, "local_index": index,
				"action_domain": domain, "card_instance_id": binding.get("card_instance_id"), "binding": binding.duplicate(true)})
	var local: String = str(identity.get("local_player_id", ""))
	var local_unlocked: bool = locks.get(local) == false
	var valid: bool = shape_valid and player_key_types_valid and player_maps_and_hidden_order_valid and lock_types_valid \
		and queue_arrays_valid and binding_dictionaries_valid and max_queue_size <= 5 \
		and action_ids_valid and binding_actors_valid and card_ids_valid and supported_domains_valid \
		and ids.size() == actions.size() and seats >= 2 and actions.size() >= 2 and local_unlocked and asset_batch_valid
	# Bounded authority-secret evidence: counts and booleans only. The complete
	# saved Bundle remains untouched and retained; no player/private identities,
	# queue bindings, time, fees or lineage are removed from any equality gate.
	var diagnostics: Array = _gui_fifo_report.get("saved_queue_contract_diagnostics", []) as Array
	diagnostics.append({"accepted": valid, "expected_player_count": int((saved.get("genesis_parameters", {}) as Dictionary).get("player_count", -1)),
		"actual_player_count": players.size(), "actual_queue_map_count": queues.size(),
		"actual_lock_map_count": locks.size(), "actual_hidden_order_count": order.size(),
		"lifecycle_is_submission": life.get("phase") == "submission", "map_shape_valid": shape_valid,
		"player_key_types_valid": player_key_types_valid, "player_maps_and_hidden_order_valid": player_maps_and_hidden_order_valid,
		"lock_value_types_valid": lock_types_valid, "queue_arrays_valid": queue_arrays_valid,
		"binding_dictionaries_valid": binding_dictionaries_valid, "actual_max_queue_size": max_queue_size,
		"maximum_actions_per_seat": 5, "action_ids_nonempty_unique": action_ids_valid,
		"binding_actors_match_container": binding_actors_valid, "card_instance_ids_nonempty": card_ids_valid,
		"supported_facility_commodity_domains_only": supported_domains_valid,
		"actual_unique_action_id_count": ids.size(), "actual_saved_action_count": actions.size(),
		"actual_nonempty_seat_count": seats, "two_actions_required_and_observed": actions.size() >= 2,
		"two_seats_required_and_observed": seats >= 2, "local_actor_unlocked": local_unlocked,
		"asset_envelope_has_state_dictionary": asset_envelope.get("state") is Dictionary,
		"asset_envelope_has_top_level_batch_id": asset_envelope.has("batch_id"),
		"asset_strict_envelope_restore_accepted": asset_valid, "asset_state_batch_id_nonempty_string": asset_batch_valid})
	_gui_fifo_report["saved_queue_contract_diagnostics"] = diagnostics
	if not _gui_check(valid, "saved_supported_all_seat_queue_nonvacuous_two_actions_two_seats"): return {}
	return {"actions": actions, "players": players.duplicate(true), "queues": queues.duplicate(true),
		"locks": locks.duplicate(true), "hidden_order": order.duplicate(true), "local_actor": local,
		"batch_number": life.get("batch_number"), "batch_id": batch_id,
		"nonempty_seats": seats, "saved_action_count": actions.size()}

func _gui_authority_queue_observation() -> Dictionary:
	# These are detached authority-secret QA observations, never public UI DTOs.
	if not is_instance_valid(_gui_owner): return {}
	var pb: Variant = _gui_owner.get("_facility_state")
	var asset: Variant = _gui_owner.get("_asset_state")
	var queues: Variant = _gui_owner.get("_queued_by_player")
	var decks: Variant = _gui_owner.get("_dbg_by_player")
	if not pb is Dictionary or not asset is Dictionary or not queues is Dictionary or not decks is Dictionary: return {}
	var deck_states: Dictionary = {}
	for actor: Variant in _gui_queue_expected.get("players", []):
		var deck: RefCounted = (decks as Dictionary).get(actor) as RefCounted
		if deck == null or not deck.get("_state") is Dictionary: return {}
		deck_states[actor] = (deck.get("_state") as Dictionary).duplicate(true)
	var core: RefCounted = _gui_owner.get("_v076_commodity_core") as RefCounted
	if core == null: return {}
	var inventory: RefCounted = core.get("_inventory") as RefCounted
	var economy: RefCounted = core.get("_state") as RefCounted
	var bridge: RefCounted = _gui_owner.get("_v076_commodity_bridge") as RefCounted
	if inventory == null or economy == null or bridge == null or not economy.get("installations") is Dictionary \
		or not bridge.get("_holds") is Dictionary or not _gui_owner.get("_v076_commodity_reservations") is Dictionary: return {}
	return {"public_batch": (pb as Dictionary).duplicate(true), "asset": (asset as Dictionary).duplicate(true),
		"owner_queues": (queues as Dictionary).duplicate(true), "dbg": deck_states,
		"inventory": (inventory.call("capture_state") as Dictionary).duplicate(true),
		"installations": (economy.get("installations") as Dictionary).duplicate(true),
		"bridge_holds": (bridge.get("_holds") as Dictionary).duplicate(true),
		"owner_reservations": (_gui_owner.get("_v076_commodity_reservations") as Dictionary).duplicate(true),
		"phase": _gui_flow.call("runtime_phase"), "batch_number": _gui_owner.get("_batch_number"),
		"rule_clock": {"owner_clock_msec": _gui_owner.get("_clock_msec"),
			"owner_last_committed_tick": _gui_owner.get("_v076_last_committed_tick"),
			"kernel_tick": _gui_kernel.call("current_tick"), "kernel_world": _gui_kernel.call("world_phase_snapshot"),
			"native_world_tick": economy.get("world_tick"), "owner_native_world_tick": _gui_owner.get("_v076_commodity_world_tick")}}

func _gui_verify_queue_lock(observation: Dictionary) -> bool:
	var pb: Dictionary = observation.get("public_batch", {}) as Dictionary
	var asset: Dictionary = observation.get("asset", {}) as Dictionary
	var actual_queues: Dictionary = observation.get("owner_queues", {}) as Dictionary
	var order: Array = pb.get("frozen_hidden_order", []) as Array
	var authority: Array = pb.get("authority_queue", []) as Array
	var asset_queue: Array = asset.get("authority_queue", []) as Array
	var locals: Dictionary = pb.get("player_local_queues", {}) as Dictionary
	if not _gui_check(pb.get("batch_id") == _gui_queue_expected.get("batch_id") and asset.get("batch_id") == pb.get("batch_id") \
		and _gui_same_order(order, _gui_queue_expected.get("hidden_order")) \
		and _gui_same_order(asset.get("frozen_hidden_lead_order"), order) \
		and actual_queues.size() == (_gui_queue_expected["players"] as Array).size() \
		and authority.size() == asset_queue.size() and not authority.is_empty(), "actual_locked_queue_batch_hidden_order_and_asset_shape"): return false
	for saved_action: Dictionary in _gui_queue_expected["actions"] as Array:
		var actor: String = str(saved_action["actor_id"])
		var index: int = int(saved_action["local_index"])
		var queue: Array = actual_queues.get(actor, []) as Array
		if not _gui_check(index < queue.size() and queue[index] is Dictionary, "saved_queue_slot_retained_at_native_lock"): return false
		var current: Dictionary = queue[index] as Dictionary
		for key: Variant in saved_action["binding"] as Dictionary:
			if not _gui_check(current.has(key) and _gui_comparison_probe((saved_action["binding"] as Dictionary)[key], current[key])["equal"] == true,
				"saved_binding_field_retained_at_native_lock_" + _gui_path_key(key)): return false
	var expected_count := 0
	for local_index in range(5):
		for actor: Variant in order:
			var queue: Array = actual_queues.get(actor, []) as Array
			if local_index >= queue.size(): continue
			var binding: Dictionary = queue[local_index] as Dictionary
			var action: Dictionary = binding.get("facility_action", {}) as Dictionary
			var declared_domain: Variant = binding.get("action_domain", "facility")
			var expected_action: Dictionary = _gui_expected_locked_action(action, declared_domain)
			var local_actions: Array = locals.get(actor, []) as Array
			if not _gui_check(expected_count < authority.size() and local_index < local_actions.size(), "full_native_round_robin_queue_bounds"): return false
			var entry: Dictionary = authority[expected_count] as Dictionary
			var asset_entry: Dictionary = asset_queue[expected_count] as Dictionary
			var local_comparison: Dictionary = _gui_comparison_probe(expected_action, local_actions[local_index])
			var entry_comparison: Dictionary = _gui_comparison_probe(expected_action, entry.get("action"))
			var gates: Dictionary = {
				"declared_domain_is_supported_string": typeof(declared_domain) == TYPE_STRING and declared_domain in ["facility", "commodity"],
				"original_action_nonempty": not action.is_empty(), "finite_expected_locked_action_valid": not expected_action.is_empty(),
				"derived_vs_local_full_raw_typed_metadata": local_comparison["equal"] == true,
				"derived_vs_authority_full_raw_typed_metadata": entry_comparison["equal"] == true,
				"public_action_id_matches_binding": entry.get("action_id") == binding.get("action_id"),
				"public_actor_matches_hidden_order": entry.get("actor_id") == actor,
				"public_local_action_index_matches_layer": entry.get("local_action_index") == local_index,
				"anonymous_action_identity_matches_zero_based_native_index": entry.get("anonymous_action_id") == "anonymous.%06d" % expected_count,
				"asset_action_id_matches_public": asset_entry.get("action_id") == entry.get("action_id"),
				"asset_actor_matches_hidden_order": asset_entry.get("actor_id") == actor,
				"asset_local_order_matches_layer": asset_entry.get("local_order") == local_index}
			var binding_valid := true
			for flag: Variant in gates.values(): binding_valid = binding_valid and typeof(flag) == TYPE_BOOL and flag == true
			var diagnostics: Array = _gui_fifo_report.get("native_queue_lock_diagnostics", []) as Array
			diagnostics.append({"native_index": expected_count, "local_layer": local_index, "accepted": binding_valid,
				"original_has_domain": action.has("action_domain"), "original_action_key_count": action.size(),
				"expected_locked_action_key_count": expected_action.size(), "gates": gates,
				"local_raw_equal": local_comparison["raw_equal"], "local_typed_equal": local_comparison["typed_equal"],
				"local_metadata_equal": local_comparison["container_metadata_equal"],
				"authority_raw_equal": entry_comparison["raw_equal"], "authority_typed_equal": entry_comparison["typed_equal"],
				"authority_metadata_equal": entry_comparison["container_metadata_equal"],
				"local_differences": (local_comparison["differences"] as Array).slice(0, 8),
				"authority_differences": (entry_comparison["differences"] as Array).slice(0, 8)})
			_gui_fifo_report["native_queue_lock_diagnostics"] = diagnostics
			if not _gui_check(binding_valid, "actual_full_native_FIFO_binding_%d" % expected_count): return false
			expected_count += 1
	if not _gui_check(expected_count == authority.size(), "actual_locked_full_queue_has_no_unobserved_tail"): return false
	_gui_queue_lock_witness = observation.duplicate(true)
	return true

func _gui_on_authority_resolution(public_row: Dictionary) -> void:
	if _gui_queue_expected.is_empty() or not _gui_failures.is_empty(): return
	if _gui_queue_observing:
		_gui_check(false, "readonly_queue_observer_reentry")
		return
	_gui_queue_observing = true
	var observation: Dictionary = _gui_authority_queue_observation()
	var observed_ok: bool = not observation.is_empty()
	if not observed_ok:
		_gui_check(false, "readonly_queue_observer_missing_authority")
	else:
		observation["public"] = public_row.duplicate(true)
		observation["observed_wall_msec"] = Time.get_ticks_msec()
		if _gui_queue_lock_witness.is_empty():
			# Preserve the real first committed lock tuple before evaluating any
			# lock predicate, including failed ones. This is authority-secret QA
			# evidence only; no authority or clock field is changed.
			observed_ok = _gui_write_blob("first-native-lock-observation.bin", var_to_bytes({
				"schema": "V076NativeColdFirstCommittedLockObservationV1",
				"privacy_scope": "authority_secret", "source_fingerprint": _gui_source_fp,
				"saved_contract": _gui_queue_expected, "observation": observation}))
			if observed_ok: observed_ok = _gui_verify_queue_lock(observation)
		if observed_ok:
			observed_ok = _gui_write_blob("native-commit-%03d.bin" % _gui_queue_commits.size(), var_to_bytes(observation))
		if observed_ok:
			_gui_queue_commits.append(observation)
			_gui_verify_queue_commit(observation, _gui_queue_commits.size() - 1)
	_gui_queue_observing = false
	if not _gui_failures.is_empty():
		_gui_publish("FAIL")

func _gui_verify_queue_commit(observation: Dictionary, index: int) -> bool:
	var pb: Dictionary = observation.get("public_batch", {}) as Dictionary
	var asset: Dictionary = observation.get("asset", {}) as Dictionary
	var actual: Dictionary = observation.get("public", {}) as Dictionary
	var authority: Array = (_gui_queue_lock_witness.get("public_batch", {}) as Dictionary).get("authority_queue", []) as Array
	var receipts: Array = pb.get("resolution_receipts", []) as Array
	var processed: Dictionary = pb.get("processed_action_ids", {}) as Dictionary
	var public_queue: Array = pb.get("anonymous_global_queue", []) as Array
	var cursor: int = index + 1
	if not _gui_check(index < authority.size() and pb.get("batch_id") == _gui_queue_expected.get("batch_id") \
		and asset.get("batch_id") == pb.get("batch_id") and pb.get("resolution_cursor") == cursor \
		and asset.get("resolution_cursor") == cursor and receipts.size() == cursor and processed.size() == cursor \
		and public_queue.size() == authority.size(), "actual_commit_cursors_and_prefix_ledgers_%d" % index): return false
	var entry: Dictionary = authority[index] as Dictionary
	var internal: Dictionary = receipts[index] as Dictionary
	var id: String = str(entry.get("action_id", ""))
	var actor: String = str(entry.get("actor_id", ""))
	var action: Dictionary = ((observation["owner_queues"] as Dictionary)[actor] as Array)[int(entry["local_action_index"])] as Dictionary
	var asset_settlements: Array[Dictionary] = []
	for row: Variant in asset.get("receipts", []) as Array:
		if row is Dictionary and (row as Dictionary).get("batch_id") == pb.get("batch_id") \
			and (row as Dictionary).get("accepted") == true \
			and (row as Dictionary).get("operation_id") in ["settle_next_action", "settle_invalid_target"]:
			asset_settlements.append(row)
	if not _gui_check(asset_settlements.size() == cursor, "actual_asset_settlement_count_%d" % index): return false
	var unique_public_ids: Dictionary = {}
	for prefix in range(cursor):
		var prior: Dictionary = authority[prefix] as Dictionary
		var receipt: Dictionary = receipts[prefix] as Dictionary
		var settlement: Dictionary = asset_settlements[prefix]
		var public_entry: Dictionary = public_queue[prefix] as Dictionary
		var public_id: String = str(receipt.get("receipt_id", ""))
		if not _gui_check(not public_id.is_empty() and not unique_public_ids.has(public_id), "native_public_receipt_id_unique_nonempty_%d_%d" % [index, prefix]): return false
		unique_public_ids[public_id] = true
		if not _gui_check(processed.get(prior["action_id"]) == prefix and typeof(processed.get(prior["action_id"])) == TYPE_INT \
			and receipt.get("action_id") == prior["action_id"] and receipt.get("actor_id") == prior["actor_id"] \
			and receipt.get("anonymous_action_id") == prior["anonymous_action_id"] and receipt.get("exact_once") == true \
			and receipt.get("accepted") == true and _valid_sha(str(receipt.get("receipt_fingerprint", ""))) \
			and settlement.get("action_id") == prior["action_id"] and settlement.get("actor_id") == prior["actor_id"] \
			and public_entry.get("anonymous_action_id") == prior["anonymous_action_id"] \
			and public_entry.get("resolution_status") == "resolved", "actual_prefix_FIFO_public_and_asset_once_%d_%d" % [index, prefix]): return false
	var player: Dictionary = (asset.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
	var result: Dictionary = (player.get("action_results", {}) as Dictionary).get(id, {}) as Dictionary
	if not _gui_check(actual.get("accepted") == true and actual.get("combat_receipt_id") == internal.get("receipt_id") \
		and actual.get("anonymous_action_id") == entry.get("anonymous_action_id") \
		and actual.get("action_domain") == entry.get("action_domain") \
		and not result.is_empty() and not (player.get("reservations", {}) as Dictionary).has(id) \
		and actual.get("action_slot_refunded") == false \
		and asset_settlements[index].get("action_slot_refunded") == false \
		and asset_settlements[index].get("outcome_id") == result.get("outcome_id"),
		"actual_public_private_asset_settlement_link_%d" % index): return false
	if actual.get("asset_reservation_released") == false:
		if not _gui_check(result.get("outcome_id") == "success" and asset_settlements[index].get("operation_id") == "settle_next_action",
			"successful_public_action_has_original_asset_consume_%d" % index): return false
	else:
		if not _gui_check(asset_settlements[index].get("operation_id") == "settle_invalid_target" \
			and asset_settlements[index].get("asset_refund_applied") == true, "fizzled_public_action_has_original_asset_refund_%d" % index): return false
	if not _gui_verify_commit_fee(observation, entry, result, index): return false
	if entry.get("action_domain") == "facility":
		return _gui_verify_facility_ledger(observation, action, actual, index)
	if entry.get("action_domain") == "commodity":
		return _gui_verify_commodity_ledger(observation, action, actual, index)
	return _gui_check(false, "unsupported_native_resolution_domain")

func _gui_verify_facility_ledger(observation: Dictionary, action: Dictionary, public_row: Dictionary, index: int) -> bool:
	var actor: String = str(action.get("actor_id", ""))
	var id: String = str(action.get("action_id", ""))
	var card: String = str(action.get("card_instance_id", ""))
	var state: Dictionary = (observation.get("dbg", {}) as Dictionary).get(actor, {}) as Dictionary
	var request: String = "intent.play." + id
	var receipt: Dictionary = (state.get("receipt_journal", {}) as Dictionary).get(request, {}) as Dictionary
	var discards := 0
	for row: Variant in state.get("discard", []) as Array:
		if row is Dictionary and (row as Dictionary).get("instance_id") == card: discards += 1
	return _gui_check((state.get("processed_intent_ids", []) as Array).count(request) == 1 \
		and receipt.get("request_id") == request and receipt.get("success") == true \
		and receipt.get("action_kind") == "play_card" and (receipt.get("changed_instance_ids", []) as Array).count(card) == 1 \
		and discards == 1 and public_row.get("normal_card_destination") == "discard" \
		and receipt.get("destination_zone") == "discard", "actual_facility_DBG_play_once_and_discard_%d" % index)

func _gui_verify_commodity_ledger(observation: Dictionary, action: Dictionary, public_row: Dictionary, index: int) -> bool:
	var actor: String = str(action.get("actor_id", ""))
	var id: String = str(action.get("action_id", ""))
	var card: String = str(action.get("card_instance_id", ""))
	var rid: String = str(action.get("commodity_reservation_id", ""))
	var inv: Dictionary = observation.get("inventory", {}) as Dictionary
	var reservation: Dictionary = (inv.get("reservations", {}) as Dictionary).get(rid, {}) as Dictionary
	var journal: Dictionary = (inv.get("request_journal", {}) as Dictionary).get(id, {}) as Dictionary
	var reserve_result: Dictionary = journal.get("result", {}) as Dictionary
	var state: Dictionary = (observation.get("dbg", {}) as Dictionary).get(actor, {}) as Dictionary
	var committed: bool = public_row.get("effect_committed") == true
	var kind: String = "consume" if committed else "release"
	var operation: String = "commodity.native." + GuiWire.fingerprint([inv.get("session_id"), kind, rid])
	var reserve_operation: String = "commodity.native." + GuiWire.fingerprint([inv.get("session_id"), "reserve", rid])
	var receipt: Dictionary = (state.get("receipt_journal", {}) as Dictionary).get(operation, {}) as Dictionary
	var histories: Array = state.get("commodity_install_history", []) as Array
	var count := 0
	var reserve_count := 0
	var native: Dictionary = {}
	for row: Variant in histories:
		if not row is Dictionary: return _gui_check(false, "commodity_native_history_shape")
		if (row as Dictionary).get("operation_id") == operation:
			count += 1
			native = (row as Dictionary).get("native_receipt", {}) as Dictionary
		if (row as Dictionary).get("operation_id") == reserve_operation: reserve_count += 1
	var cards: Dictionary = (inv.get("cards", {}) as Dictionary).get(actor, {}) as Dictionary
	var installation: Dictionary = (observation.get("installations", {}) as Dictionary).get("commodity.install." + rid, {}) as Dictionary
	var destination: String = "commodity_inventory_consumed" if committed else "commodity_inventory_released"
	var valid: bool = not rid.is_empty() and reservation.get("request_id") == id and reservation.get("owner_id") == actor \
		and reservation.get("card_instance_id") == card and reservation.get("status") == ("committed" if committed else "released") \
		and reserve_result.get("reason_code") == "commodity_reserved" and reserve_result.get("reservation_id") == rid \
		and not (observation.get("owner_reservations", {}) as Dictionary).has(id) \
		and not (observation.get("bridge_holds", {}) as Dictionary).has(rid) and count == 1 and reserve_count == 1 \
		and (state.get("processed_intent_ids", []) as Array).count(operation) == 1 \
		and (state.get("processed_intent_ids", []) as Array).count(reserve_operation) == 1 \
		and receipt.get("success") == true and native.get("operation_id") == operation and native.get("instance_id") == card \
		and native.get("owner_player_id") == actor and native.get("session_id") == inv.get("session_id") \
		and native.get("transition") is Dictionary and (native["transition"] as Dictionary).get("remove") == committed \
		and public_row.get("normal_card_destination") == destination
	if committed:
		valid = valid and not cards.has(card) and (inv.get("retired", {}) as Dictionary).get(card) == {"owner_id": actor, "reason": "installed"} \
			and installation.get("reservation_id") == rid and installation.get("owner_id") == actor \
			and installation.get("card_instance_id") == card and installation.get("status") == "active"
	else:
		valid = valid and cards.has(card) and (cards[card] as Dictionary).get("locked") == false and installation.is_empty()
	return _gui_check(valid, "actual_commodity_native_reserve_and_consume_or_release_once_%d" % index)

func _gui_same_order(left: Variant, right: Variant) -> bool:
	# Different domain DTOs may use different Array container declarations.
	# Compare every ordered identity literally; this never alters Bundle equality.
	if not left is Array or not right is Array or (left as Array).size() != (right as Array).size(): return false
	for index in range((left as Array).size()):
		if typeof(left[index]) != TYPE_STRING or typeof(right[index]) != TYPE_STRING or left[index] != right[index]: return false
	return true

func _gui_continuation_properties() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var saved_ids: Dictionary = {}
	for row: Dictionary in _gui_queue_expected["actions"] as Array:
		saved_ids[row["action_id"]] = row
	for observation: Dictionary in _gui_queue_commits:
		var pb: Dictionary = observation["public_batch"] as Dictionary
		var receipt: Dictionary = (pb["resolution_receipts"] as Array).back() as Dictionary
		var id: String = str(receipt.get("action_id", ""))
		if not saved_ids.has(id): continue
		var original: Dictionary = saved_ids[id] as Dictionary
		var public_row: Dictionary = observation["public"] as Dictionary
		var actor: String = str(original["actor_id"])
		var player: Dictionary = ((observation["asset"] as Dictionary)["players"] as Dictionary)[actor] as Dictionary
		var result: Dictionary = (player["action_results"] as Dictionary)[id] as Dictionary
		rows.append({"action_id": id, "actor_id": actor, "card_instance_id": original["card_instance_id"],
			"local_action_index": original["local_index"], "action_domain": original["action_domain"],
			"anonymous_action_id": receipt["anonymous_action_id"], "public_resolution_receipt_id": public_row["combat_receipt_id"],
			"public_outcome_id": public_row.get("outcome_id"), "asset_outcome_id": result.get("outcome_id"),
			"normal_card_destination": public_row.get("normal_card_destination"),
			"asset_reservation_released": public_row.get("asset_reservation_released"),
			"action_slot_refunded": public_row.get("action_slot_refunded"), "resolution_count": 1,
			"actual_asset_settlement_count": 1, "actual_domain_ledger_count": 1})
	return rows

func _gui_verify_final_public_fifo(results_start: int, lifecycle_start: int) -> bool:
	if _gui_queue_commits.is_empty() or _gui_queue_lock_witness.is_empty(): return _gui_check(false, "no_actual_native_queue_commits")
	var lock_pb: Dictionary = _gui_queue_lock_witness["public_batch"] as Dictionary
	var queue: Array = lock_pb["authority_queue"] as Array
	if not _gui_check(_gui_queue_commits.size() == queue.size(), "every_actual_native_queue_entry_committed_once"): return false
	var relevant: Array[Dictionary] = []
	var expected_ids: Dictionary = {}
	for observation: Dictionary in _gui_queue_commits:
		var id: String = str((observation["public"] as Dictionary).get("combat_receipt_id", ""))
		if not _gui_check(not id.is_empty() and not expected_ids.has(id), "forwarded_public_expected_identity_nonempty_unique"): return false
		expected_ids[(observation["public"] as Dictionary)["combat_receipt_id"]] = true
	for index in range(results_start, _gui_public_results.size()):
		var row: Dictionary = _gui_public_results[index]
		if expected_ids.has(row.get("combat_receipt_id")): relevant.append(row)
	if not _gui_check(expected_ids.size() == queue.size() and relevant.size() == queue.size(), "all_actual_native_public_receipts_forwarded_once"): return false
	for id: Variant in expected_ids:
		var count := 0
		for row: Dictionary in relevant:
			if row.get("combat_receipt_id") == id: count += 1
		if not _gui_check(count == 1, "each_native_public_identity_forwarded_once"): return false
	for index in range(queue.size()):
		var expected_public: Dictionary = _gui_queue_commits[index]["public"] as Dictionary
		if not _gui_check(_gui_comparison_probe(expected_public, relevant[index])["equal"] == true,
			"actual_Flow_public_FIFO_matches_committed_Owner_%d" % index): return false
		var entry: Dictionary = queue[index] as Dictionary
		if entry.get("actor_id") != _gui_queue_expected["local_actor"] or entry.get("action_domain") != "facility": continue
		var action: Dictionary = (( _gui_queue_lock_witness["owner_queues"] as Dictionary)[entry["actor_id"]] as Array)[int(entry["local_action_index"])] as Dictionary
		var discards := 0
		for event_index in range(lifecycle_start, _gui_lifecycle.size()):
			var event: Dictionary = _gui_lifecycle[event_index]
			if event.get("event_kind") == "CARD_DISCARD" and event.get("card_instance_id") == action.get("card_instance_id"):
				discards += 1
				if not _gui_check(event.get("public_resolution_receipt_id") == expected_public.get("combat_receipt_id"),
					"local_facility_discard_linked_to_actual_public_resolution_%d" % index): return false
		if not _gui_check(discards == 1, "local_facility_presentation_discard_once_%d" % index): return false
	var properties: Array[Dictionary] = _gui_continuation_properties()
	if not _gui_check(properties.size() == _gui_queue_expected["saved_action_count"], "all_saved_actions_have_once_FIFO_properties"): return false
	# Independently derive the saved FIFO from its own hidden lead order and
	# local layers. Do not make observed ordering define the expected ordering.
	var expected_saved_ids: Array[String] = []
	for local_index in range(5):
		for actor: Variant in _gui_queue_expected["hidden_order"] as Array:
			var saved_queue: Array = (_gui_queue_expected["queues"] as Dictionary).get(actor, []) as Array
			if local_index < saved_queue.size():
				expected_saved_ids.append(str((saved_queue[local_index] as Dictionary)["action_id"]))
	var actual_saved_ids: Array[String] = []
	for row: Dictionary in properties: actual_saved_ids.append(str(row["action_id"]))
	return _gui_check(_gui_same_order(expected_saved_ids, actual_saved_ids), "saved_subset_uses_original_hidden_order_and_local_layers")

func _gui_post_continuation_ledger_stable() -> bool:
	var current: Dictionary = _gui_authority_queue_observation()
	if current.is_empty(): return _gui_check(false, "post_continuation_readonly_ledger_unavailable")
	for original: Dictionary in _gui_queue_expected["actions"] as Array:
		var actor: String = str(original["actor_id"])
		var id: String = str(original["action_id"])
		if original["action_domain"] == "facility":
			var state: Dictionary = (current["dbg"] as Dictionary)[actor] as Dictionary
			var request: String = "intent.play." + id
			if not _gui_check((state.get("processed_intent_ids", []) as Array).count(request) == 1 \
				and (state.get("receipt_journal", {}) as Dictionary).has(request), "saved_facility_DBG_ledger_once_after_extra_frames"): return false
		else:
			var inv: Dictionary = current["inventory"] as Dictionary
			var reserve: Dictionary = (inv.get("request_journal", {}) as Dictionary).get(id, {}) as Dictionary
			if not _gui_check(not reserve.is_empty() and not (current["owner_reservations"] as Dictionary).has(id),
				"saved_commodity_reservation_closed_after_extra_frames"): return false
	return true

func _gui_expected_locked_action(original: Dictionary, declared_domain: Variant) -> Dictionary:
	# Active V075 PublicActionBatchCore.lock_batch copies the native action and
	# appends the inferred facility domain. Reproduce only that finite DTO
	# extension on a detached expected copy. Never edit the saved/native action,
	# overwrite a wrong existing domain, re-sign a fingerprint or drop fields.
	if typeof(declared_domain) != TYPE_STRING or declared_domain not in ["facility", "commodity"] or original.is_empty(): return {}
	if original.has("action_domain"):
		if typeof(original["action_domain"]) != TYPE_STRING or original["action_domain"] not in ["facility", "commodity"] \
			or original["action_domain"] != declared_domain: return {}
	elif declared_domain != "facility" or typeof(original.get("facility_action_mode")) != TYPE_STRING \
		or original["facility_action_mode"] not in ["BUILD_NEW", "UPGRADE_OWN", "REPAIR_OWN"]:
		return {}
	var expected: Dictionary = original.duplicate(true)
	if not expected.has("action_domain"): expected["action_domain"] = "facility"
	return expected


func _gui_update_queue_readiness() -> void:
	if not is_instance_valid(_gui_owner):
		return
	var queues: Variant = _gui_owner.get("_queued_by_player")
	var locks: Variant = _gui_owner.get("_locked_by_player")
	if not queues is Dictionary or not locks is Dictionary:
		return
	var local: String = str(_gui_owner.call("local_player_id"))
	var nonempty := 0
	var count := 0
	var rival_locked := false
	for actor: Variant in queues:
		if not queues[actor] is Array:
			continue
		var queue: Array = queues[actor] as Array
		if not queue.is_empty():
			nonempty += 1
		count += queue.size()
		if actor != local and not queue.is_empty() and (locks as Dictionary).get(actor) == true:
			rival_locked = true
	gui_observer_snapshot["natural_queue_readiness"] = {"phase": _gui_flow.call("runtime_phase"),
		"local_unlocked": (locks as Dictionary).get(local) == false,
		"nonempty_seat_count": nonempty, "action_count": count, "rival_locked_nonempty": rival_locked}

func _gui_prepare_saved_contract(bundle: Dictionary) -> bool:
	_gui_queue_expected = _gui_saved_queue_contract(bundle)
	if _gui_queue_expected.is_empty():
		return false
	var asset: Dictionary = GuiAssetCore.restore_save_state((bundle["owner_state"] as Dictionary)["asset"])
	if not _gui_check(asset.get("restored") == true and asset.get("state") is Dictionary, "saved_fee_baseline_validated_original_AssetCore"):
		return false
	var players: Dictionary = (asset["state"] as Dictionary).get("players", {}) as Dictionary
	_gui_fee_previous_assets.clear()
	for actor: Variant in _gui_queue_expected["players"] as Array:
		var row: Dictionary = players.get(actor, {}) as Dictionary
		if not _gui_check(row.get("assets") is Dictionary, "saved_all_seat_fee_baseline_present"):
			return false
		_gui_fee_previous_assets[actor] = (row["assets"] as Dictionary).duplicate(true)
	_gui_saved_tick = int((bundle["kernel_snapshot"] as Dictionary).get("current_tick", -1))
	return _gui_check(_gui_saved_tick >= 0, "saved_rule_clock_baseline_present")

func _gui_verify_commit_fee(observation: Dictionary, entry: Dictionary, result: Dictionary, index: int) -> bool:
	var asset: Dictionary = observation.get("asset", {}) as Dictionary
	if not _gui_check(GuiAssetCore.validation_report(asset).get("valid") == true, "original_AssetCore_validates_committed_financial_state_%d" % index):
		return false
	var actor: String = str(entry.get("actor_id", ""))
	var asset_queue: Array = asset.get("authority_queue", []) as Array
	if not _gui_check(index < asset_queue.size() and asset_queue[index] is Dictionary, "actual_fee_queue_entry_present_%d" % index):
		return false
	var reservation: Dictionary = (asset_queue[index] as Dictionary).get("reservation", {}) as Dictionary
	var refunded: Variant = result.get("asset_refund_applied")
	if not _gui_check(typeof(refunded) == TYPE_BOOL and not reservation.is_empty(), "actual_fee_reservation_and_refund_flag_%d" % index):
		return false
	var players: Dictionary = asset.get("players", {}) as Dictionary
	var next_assets: Dictionary = {}
	for seat: Variant in _gui_queue_expected["players"] as Array:
		var before: Dictionary = _gui_fee_previous_assets.get(seat, {}) as Dictionary
		var current: Dictionary = (players.get(seat, {}) as Dictionary).get("assets", {}) as Dictionary
		for color: String in GuiAssetCore.COLORS:
			if not _gui_check(typeof(before.get(color)) == TYPE_INT and typeof(current.get(color)) == TYPE_INT \
				and typeof(reservation.get(color)) == TYPE_INT and int(reservation[color]) >= 0, "integer_fee_asset_and_reservation_%d" % index):
				return false
			var cost: int = int(reservation[color]) if seat == actor and refunded == false else 0
			var matches: bool = int(current[color]) == int(before[color]) - cost
			if not matches:
				_gui_financial_coverage["unsupported_or_interleaved_delta_count"] += 1
			var label: String = "exact_original_six_color_cost_or_refund_%d" % index if matches \
				else "unsupported_or_interleaved_financial_delta_requires_diagnosis_%d" % index
			if not _gui_check(matches, label):
				return false
		next_assets[seat] = current.duplicate(true)
	# The synchronous resolution callback may still own the consumer lease.
	# Preserve its actual clock sample; hard boundary checks run only after
	# the original candidate_capture_run has accepted a complete boundary.
	var clock: Dictionary = observation.get("rule_clock", {}) as Dictionary
	clock["sampling_stage"] = "Owner.resolution_presented_in_native_consumer"
	var nonzero_reservation := false
	for color: String in GuiAssetCore.COLORS:
		if int(reservation[color]) > 0:
			nonzero_reservation = true
	_gui_financial_coverage["verified_commit_count"] += 1
	if refunded == true:
		_gui_financial_coverage["refund_commits"] += 1
		if nonzero_reservation:
			_gui_financial_coverage["nonzero_reservation_refund_commits"] += 1
	elif nonzero_reservation:
		_gui_financial_coverage["nonzero_consumption_commits"] += 1
	if not nonzero_reservation:
		_gui_financial_coverage["zero_reservation_commits"] += 1
	_gui_fee_previous_assets = next_assets
	_gui_rule_clock_observations.append(clock.duplicate(true))
	_gui_fee_commit_count += 1
	return true

func _gui_on_public_forwarded(receipt: Dictionary) -> void:
	if mode != GUI_OBSERVER_MODE or not _gui_failures.is_empty():
		return
	_gui_public_results.append(receipt.duplicate(true))

func _gui_on_lifecycle_forwarded(receipt: Dictionary) -> void:
	if mode != GUI_OBSERVER_MODE or not _gui_failures.is_empty():
		return
	_gui_lifecycle.append(receipt.duplicate(true))

func _gui_finish_continuation() -> bool:
	if not _gui_verify_final_public_fifo(_gui_resolution_start, _gui_lifecycle_start) \
		or not _gui_post_continuation_ledger_stable():
		return false
	var continued_boundaries := 0
	for row: Dictionary in _gui_boundary_clock_samples:
		if row.get("stage") == "continued" and row.get("accepted") == true:
			continued_boundaries += 1
	var all_counted: bool = not _gui_queue_commits.is_empty() and _gui_fee_commit_count == _gui_queue_commits.size() \
		and continued_boundaries == 6
	if not _gui_check(all_counted, "every_native_commit_has_exact_fee_and_six_complete_boundary_rule_clock_samples"):
		return false
	_gui_continuation_verified = true
	return _gui_write_blob("continued-all-seat-ledger-proof.bin", var_to_bytes({
		"saved_contract": _gui_queue_expected, "lock_witness": _gui_queue_lock_witness,
		"commits": _gui_queue_commits, "properties": _gui_continuation_properties(),
		"rule_clock_observations": _gui_rule_clock_observations, "safe_boundary_clock_samples": _gui_boundary_clock_samples}))

func _gui_verify_boundary_clock(bundle: Dictionary, stage: String, sample: int) -> bool:
	var kernel: Dictionary = bundle.get("kernel_snapshot", {}) as Dictionary
	var owner: Dictionary = bundle.get("owner_state", {}) as Dictionary
	var life: Dictionary = owner.get("lifecycle", {}) as Dictionary
	var world: Dictionary = kernel.get("world_time", {}) as Dictionary
	var native: Dictionary = (owner.get("native", {}) as Dictionary).get("state", {}) as Dictionary
	var native_owner: Dictionary = owner.get("native_owner", {}) as Dictionary
	var tick: Variant = kernel.get("current_tick")
	var committed: Variant = life.get("last_committed_tick")
	var msec: Variant = life.get("clock_msec")
	var world_tick: Variant = world.get("world_tick")
	var accepted: bool = typeof(tick) == TYPE_INT and typeof(committed) == TYPE_INT and typeof(msec) == TYPE_INT \
		and kernel.get("tick_duration_us") == 50000 and kernel.get("tick_rate_hz") == 20 \
		and committed == tick and int(tick) >= _gui_saved_tick and msec == int(tick) * 50 \
		and typeof(world_tick) == TYPE_INT and native.get("world_tick") == world_tick \
		and native_owner.get("world_tick") == world_tick
	_gui_boundary_clock_samples.append({"stage": stage, "sample": sample,
		"sampling_stage": "original_public_capture_accepted_complete_boundary",
		"kernel_tick": tick, "owner_last_committed_tick": committed, "owner_clock_msec": msec,
		"kernel_world_tick": world_tick, "native_world_tick": native.get("world_tick"),
		"owner_native_world_tick": native_owner.get("world_tick"), "accepted": accepted})
	return _gui_check(accepted, "unchanged_fixed_50ms_safe_boundary_rule_clock_" + stage + "_%02d" % sample)
