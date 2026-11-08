extends SceneTree
const Actual := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const CombatOwner := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const OWNER_BASELINE_SHA := "CDF0CFD44736F3E2155FAD54DD621FA2EC3EF5DD0AF64B5B7FE98820A85DEE98"
const OWNER_CANDIDATE_SHA := "98740F251F7E86F636FA416550ECCE8C632AC295EB4EBE961C397CE017583A34"
const COMBAT_BASELINE_SHA := "FCF0FB31F1E45C8722231B314B69FE7FA0B4995B9E84A85C35A5C9D11FF2931F"
const COMBAT_CANDIDATE_SHA := "FCF0FB31F1E45C8722231B314B69FE7FA0B4995B9E84A85C35A5C9D11FF2931F"
const HELPER_CANDIDATE_SHA := "44D20581E1F37FC80F089DF1014FB00CD12BA42E41B681522D7018AA8441CEB7"
var expected_owner_sha := ""
var expected_combat_sha := ""
var phase_variant := ""
const BASELINE_SHA := "F7D746F92E14DE1FD3A91C5F8114F1D065F7DB749D9A20BECA014B7B1CE73472"
const CANDIDATE_SHA := "60C15D379EDDE69E5DD325165D1502E668E788AFBD82C4BC86581DE9A6BFCC0B"
const TRACK_PATH := "res://scripts/v07_semantic/v07_unified_card_track_core.gd"
var checks := 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var emitted: Array[Dictionary] = []
var state_records: Array[Dictionary] = []
var host: Node
var owner: Node
var report_path := ""
var expected_track_sha := ""
var mode := ""
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _bytes(value: Variant) -> PackedByteArray:
	return JSON.stringify(value, "", true).to_utf8_buffer()

func _same(a: Variant, b: Variant) -> bool:
	return _bytes(a) == _bytes(b)

func _copy(value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		return value.duplicate(true)
	return value

func _raw_authority(owner: Node) -> Dictionary:
	# Full authority values, no removal of fields or performance-derived state.
	# Native diagnostic counters are collected separately below, outside timers.
	var fields := [
		"_match_id", "_seed", "_phase", "_batch_number", "_clock_msec",
		"_opened_at_msec", "_submission_deadline_msec", "_player_ids",
		"_hidden_order", "_submission_identity_sequence", "_asset_state",
		"_asset_balances", "_facility_state", "_facility_slots", "_solar_state",
		"_region_sunlit", "_queued_by_player", "_locked_by_player",
		"_maintenance_done", "_public_history", "_public_progress_points",
		"_final_settlement", "_runtime_error_count", "_invalid_action_count",
		"_invalid_action_reasons", "_nonfinite_count", "_hidden_info_violation_count",
		"_dual_authority_count", "_combat_monster_purchase_count",
		"_combat_first_monster_purchase_batch", "_combat_military_purchase_count",
		"_combat_first_military_purchase_batch", "_v075_acquisition_opportunities",
		"_v075_acquisition_last_domain", "_v075_acquisition_facility_count",
		"_v075_acquisition_monster_count", "_v075_acquisition_military_count",
		"_v075_acquisition_facility_since_combat",
		"_v075_acquisition_last_combat_opportunity", "_v075_acquisition_deferred_count",
		"_v075_acquisition_hook_count", "_v075_acquisition_rejection_count",
		"_v075_acquisition_no_mutation_violation_count",
		"_v076_deck_lifecycle_lineage_failure_count", "_v076_deck_lifecycle_receipt_count",
		"_v076_deck_lifecycle_receipt_ids", "_v076_deck_lifecycle_duplicate_count",
		"_v076_deck_lifecycle_collision_count", "_v075_ai_public_action_by_actor",
		"_v075_ai_observation_count_by_actor", "_v075_ai_observation_witness_by_actor",
		"_v075_ai_observation_witness_sequence", "_v075_ai_public_action_sequence",
		"_combat_ai_private_skill_count", "_combat_ai_military_region_count",
		"_combat_ai_military_monster_count", "_combat_ai_invalid_target_count",
	]
	var values: Dictionary = {}
	for field in fields:
		values[field] = _copy(owner.get(field))
	var track: Object = owner.get("_track_core")
	values["track_raw_state"] = _copy(track.get("_state"))
	values["track_save_complete"] = track.call("save_state_v1")
	values["dbg_raw_states"] = {}
	values["dbg_full_checkpoints"] = {}
	var dbg_by_player: Dictionary = owner.get("_dbg_by_player")
	for actor in owner.get("_player_ids"):
		var dbg: Object = dbg_by_player[actor]
		values["dbg_raw_states"][actor] = _copy(dbg.get("_state"))
		values["dbg_full_checkpoints"][actor] = dbg.call("capture_checkpoint_v1")
	values["cash_full_checkpoints"] = {}
	var cash_by_player: Dictionary = owner.get("_cash_by_player")
	for actor in cash_by_player:
		values["cash_full_checkpoints"][actor] = cash_by_player[actor].call("capture_checkpoint_v1")
	var combat: Object = owner.get("_combat_owner")
	values["combat_full_checkpoint_state"] = combat.call("_checkpoint_state")
	return values


func _leaf_totals() -> Dictionary:
	return (owner.get("_combat_projection_performance") as Dictionary).duplicate(true)
func _native_totals() -> Dictionary:
	var track: Object = owner.get("_track_core")
	return (track.get("_acquisition_operation_performance") as Dictionary).duplicate(true)
func _delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for name in after:
		var old_row: Dictionary = before.get(name, {})
		var row: Dictionary = after[name]
		result[name] = {"count": int(row.get("count", 0)) - int(old_row.get("count", 0)),
			"total_usec": int(row.get("total_usec", 0)) - int(old_row.get("total_usec", 0)),
			"last_usec": int(row.get("last_usec", 0))}
	return result
func _timed_call(method: String, args: Array, label: String) -> Dictionary:
	var before := _leaf_totals()
	var native_before := _native_totals()
	var started := Time.get_ticks_usec()
	var receipt: Variant = owner.callv(method, args)
	var elapsed := Time.get_ticks_usec() - started
	return {"case": label, "receipt": _copy(receipt), "elapsed_usec": elapsed,
		"owner_timings": _delta(before, _leaf_totals()),
		"native_timings": _delta(native_before, _native_totals()),
		"timings_may_nest_do_not_sum": true}
func _capture_signal(receipt: Dictionary) -> void:
	emitted.append(receipt.duplicate(true))
func _persist_state(label: String) -> void:
	var bytes := _bytes(_raw_authority(owner))
	var path := report_path.get_base_dir().path_join(label + ".raw.json")
	_check(not FileAccess.file_exists(path), "fresh raw authority path " + label)
	if FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "full raw authority write " + label)
	if file != null:
		file.store_buffer(bytes)
		file.close()
	state_records.append({"label": label, "path": path, "byte_count": bytes.size(), "sha256": FileAccess.get_sha256(path)})
func _run() -> void:
	report_path = OS.get_environment("V076_AI_NATIVE_PREPARE_REPORT_PATH")
	expected_track_sha = OS.get_environment("V076_AI_NATIVE_EXPECTED_SHA").to_upper()
	phase_variant = OS.get_environment("V076_AI_PHASE_VARIANT")
	expected_owner_sha = OWNER_BASELINE_SHA if phase_variant == "baseline" else OWNER_CANDIDATE_SHA
	expected_combat_sha = COMBAT_BASELINE_SHA if phase_variant == "baseline" else COMBAT_CANDIDATE_SHA
	_check(phase_variant in ["baseline", "candidate"], "known scope source variant")
	if FileAccess.file_exists(report_path):
		push_error("Require fresh per-run report path")
		quit(1)
		return
	mode = OS.get_environment("V076_AI_NATIVE_PREPARE_MODE")
	if mode.is_empty():
		mode = "auto"
	if report_path.is_empty() or not report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E: V076_AI_NATIVE_PREPARE_REPORT_PATH")
		quit(1)
		return
	_check(mode == "submission", "actual production submission mode")
	_check(expected_track_sha == CANDIDATE_SHA, "fixed previously paired native preparation source")
	_check(FileAccess.get_sha256(TRACK_PATH).to_upper() == expected_track_sha, "actual native Track binding")
	_check(FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper() == expected_owner_sha, "actual source-bound scope Owner")
	if phase_variant == "candidate":
		_check(FileAccess.get_sha256("res://scripts/presentation/v076_ai_available_query_context.gd").to_upper() == HELPER_CANDIDATE_SHA, "actual source-bound query helper")
	_check(FileAccess.get_sha256("res://scripts/v075/runtime/v075_combat_runtime_owner.gd").to_upper() == expected_combat_sha, "actual source-bound CombatOwner")
	if not failures.is_empty():
		_finish()
		return
	host = Node.new()
	root.add_child(host)
	owner = Actual.new()
	var combat := CombatOwner.new()
	host.add_child(owner)
	host.add_child(combat)
	owner.connect("deck_lifecycle_presentation_receipt_ready", _capture_signal)
	var bound: Dictionary = owner.call("bind_combat_owner", combat)
	_check(bool(bound.get("accepted", false)), "real combat Owner binding")
	var started: Dictionary = owner.call("start_new_game", 8, 901626424, true, false,
		{"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_check(bool(started.get("accepted", false)), "real native 8p16 start")
	if not failures.is_empty():
		_finish()
		return
	_persist_state("00-initial")
	if mode == "submission":
		# Actual production method creates and closes its own coalescing scope.
		# No caller writes that switch or skips an AI observation/skill/queue/lock.
		rows.append(_timed_call("_process_submission", [], "PRODUCTION_SUBMISSION"))
		var locked: Dictionary = owner.get("_locked_by_player")
		for actor in owner.get("_player_ids"):
			if actor != owner.get("_local_player_id"):
				_check(bool(locked.get(actor, false)), "production AI locked " + str(actor))
		_persist_state("01-production-submission")
	else:
		# Synchronous direct acquisitions quantify prepare and whole autoAcquire.
		# Their uncoalesced local publication cost is not claimed as Main cost.
		var ids: Array = owner.get("_player_ids")
		for seat in range(1, ids.size()):
			var actor := str(ids[seat])
			var row := _timed_call("_auto_acquire_track_item", [actor], "AI_SEAT_%d" % seat)
			var receipt: Dictionary = row["receipt"]
			_check(bool(receipt.get("accepted", false)), "actual legal AI acquisition " + actor)
			_check(receipt.has("v075_track_delta"), "AI committed with supply proof rather than noop " + actor)
			rows.append(row)
			_persist_state("%02d-ai-seat-%d" % [seat, seat])
		var actor := str(owner.get("_local_player_id"))
		var track: Object = owner.get("_track_core")
		var projection: Dictionary = track.call("player_projection_v1", actor)
		var source := ""
		for item in projection.get("viewer_private_facts", {}).get("own_segment_items", []):
			if bool(item.get("claimable", false)) and str(item.get("card_kind", "")) == "normal_card":
				source = str(item.get("instance_id", ""))
				break
		_check(not source.is_empty(), "actual local normal cash purchase available")
		if not source.is_empty():
			var cue_count := emitted.size()
			var row := _timed_call("acquire_track_item", [actor, source], "LOCAL_CASH_PURCHASE")
			_check(bool(row["receipt"].get("accepted", false)), "local legal cash purchase accepted")
			_check(emitted.size() == cue_count + 1, "complete local CARD_ACQUIRE cue retained")
			rows.append(row)
			_persist_state("08-local-cash-purchase")
	_finish()
func _finish() -> void:
	var traces: Array = []
	if is_instance_valid(owner):
		traces = (owner.get("_v076_consume_ai_actor_traces") as Array).duplicate(true)
	var actual_helper_sha: String = FileAccess.get_sha256("res://scripts/presentation/v076_ai_available_query_context.gd").to_upper() if phase_variant == "candidate" else ""
	var report := {"schema": "V076AITrackPrepareActualRunV1", "status": "PASS" if failures.is_empty() else "FAIL",
		"checks": checks, "failures": failures, "available_helper_sha256": actual_helper_sha, "owner_sha256": expected_owner_sha, "combat_owner_sha256": expected_combat_sha, "phase_variant": phase_variant, "native_track_sha256": expected_track_sha,
		"mode": mode, "match_seed": 901626424, "map_seed": 900626424, "player_count": 8, "region_count": 16,
		"cases": rows, "state_records": state_records, "complete_lifecycle_receipts": emitted,
		"production_ai_actor_traces": traces, "timings_may_nest_do_not_sum": true,
		"whole_game": false, "visual_acceptance": false,
		"scope": "Actual source-bound production Owner and Native Track/DBG/Cash/Combat; no native fixture, no state fabrication, no authority setter, one synchronous first batch."}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true))
		file.close()
	else:
		failures.append("report_write_failed")
	print("V076_AI_SCOPE_ACTUAL|status=%s|mode=%s|checks=%d|failures=%s" % [report["status"], mode, checks, JSON.stringify(failures)])
	if is_instance_valid(host):
		host.free()
	quit(0 if failures.is_empty() else 1)
