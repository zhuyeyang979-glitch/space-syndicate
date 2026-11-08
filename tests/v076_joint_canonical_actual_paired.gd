extends SceneTree

const Actual := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const CombatOwner := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Native := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Derived := preload("res://tests/fixtures/v076_dbg_batch_index_derived.gd")
const DBG_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const PARENT_PATH := "res://scripts/v073_runtime/v073_sample_runtime_owner.gd"
const BASELINE_DBG_SHA := "3BFE1F74777F58F10B875913A82740D197A88082207CD3FF31D690B15407F118"
const CANDIDATE_DBG_SHA := "4B42F570208D257ED2110E066CC669B9011C81B9AB410A20AB0C7D74B89C350F"
const BASELINE_PARENT_SHA := "876F892E8E431E15CB64383301A881E0CF98EF4A7B3B97ECCCCE5241D62DB806"
const CANDIDATE_PARENT_SHA := "28EFAAAC19268440150162A3E2079E419B55AE46195DB1CAFA5F97D46AC8199C"
const COMBAT_SHA := "FCF0FB31F1E45C8722231B314B69FE7FA0B4995B9E84A85C35A5C9D11FF2931F"
const SHARED_SHA := "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB"
const DERIVED_SHA := "18418ADDE41E8F2552A80D033F4666D1788E0AB33C1A85811728A766A6DD0DA1"

var checks := 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var getter_rows: Array[Dictionary] = []
var emitted: Array[Dictionary] = []
var state_records: Array[Dictionary] = []
var source_bindings: Dictionary = {}
var host: Node
var owner: Node
var report_path := ""
var mode := ""
var expected_owner_sha := ""
var expected_track_sha := ""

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

func _capture_signal(receipt: Dictionary, signal_name: String) -> void:
	emitted.append({"signal": signal_name, "receipt": receipt.duplicate(true)})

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
func _persist_state(label: String) -> void:
	var authority := _raw_authority(owner)
	var bytes := _bytes(authority)
	var path := report_path.get_base_dir().path_join(label + ".raw.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "full raw authority JSON write " + label)
	if file != null:
		file.store_buffer(bytes)
		file.close()
	var typed_path := report_path.get_base_dir().path_join(label + ".raw.variant.bin")
	var typed_bytes := var_to_bytes(authority)
	var typed_file := FileAccess.open(typed_path, FileAccess.WRITE)
	_check(typed_file != null, "full raw authority typed bytes write " + label)
	if typed_file != null:
		typed_file.store_buffer(typed_bytes)
		typed_file.close()
	state_records.append({"label": label, "path": path, "byte_count": bytes.size(), "sha256": FileAccess.get_sha256(path),
		"typed_path": typed_path, "typed_byte_count": typed_bytes.size(), "typed_sha256": FileAccess.get_sha256(typed_path)})

func _run() -> void:
	report_path = OS.get_environment("V076_DBG_BATCH_REPORT_PATH")
	mode = OS.get_environment("V076_DBG_BATCH_MODE")
	expected_owner_sha = OS.get_environment("V076_DBG_BATCH_EXPECTED_OWNER_SHA").to_upper()
	expected_track_sha = OS.get_environment("V076_DBG_BATCH_EXPECTED_TRACK_SHA").to_upper()
	if report_path.is_empty() or not report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E: V076_DBG_BATCH_REPORT_PATH")
		quit(1)
		return
	_check(mode in ["baseline", "candidate"], "explicit paired source mode")
	_check(expected_owner_sha.length() == 64 and expected_track_sha.length() == 64, "explicit complete supporting source SHA bindings")
	var expected_dbg := BASELINE_DBG_SHA if mode == "baseline" else CANDIDATE_DBG_SHA
	var expected_parent := BASELINE_PARENT_SHA if mode == "baseline" else CANDIDATE_PARENT_SHA
	var expected: Dictionary = {
		DBG_PATH: expected_dbg, PARENT_PATH: expected_parent,
		"res://scripts/v07_semantic/v07_asset_batch_core.gd": "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD",
		"res://scripts/v075_runtime/v075_runtime_owner.gd": expected_owner_sha,
		"res://scripts/v07_semantic/v07_unified_card_track_core.gd": expected_track_sha,
		"res://scripts/v075/runtime/v075_combat_runtime_owner.gd": COMBAT_SHA,
		"res://scripts/v074/track/v074_shared_sushi_track_core.gd": SHARED_SHA,
		"res://tests/fixtures/v076_dbg_batch_index_derived.gd": DERIVED_SHA,
	}
	for path: String in expected:
		var actual_sha := FileAccess.get_sha256(path).to_upper()
		source_bindings[path] = actual_sha
		_check(actual_sha == str(expected[path]), "complete source binding " + path)
	if not failures.is_empty():
		_finish()
		return
	host = Node.new()
	root.add_child(host)
	owner = Actual.new()
	var combat := CombatOwner.new()
	host.add_child(owner)
	host.add_child(combat)
	for signal_name: String in ["action_queued", "submission_locked", "runtime_fault", "deck_lifecycle_presentation_receipt_ready"]:
		owner.connect(signal_name, Callable(self, "_capture_signal").bind(signal_name))
	var bound: Dictionary = owner.call("bind_combat_owner", combat)
	_check(bool(bound.get("accepted", false)), "actual combat Owner bound")
	var started: Dictionary = owner.call("start_new_game", 8, 901626424, true, false,
		{"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_check(bool(started.get("accepted", false)), "actual same 8p16 deterministic genesis")
	if not failures.is_empty():
		_finish()
		return
	_persist_state("00-initial")
	var ids: Array = owner.get("_player_ids")
	var nonempty_locks := 0
	for seat: int in range(1, ids.size()):
		var actor := str(ids[seat])
		var dbg: RefCounted = (owner.get("_dbg_by_player") as Dictionary)[actor]
		var row := _timed_call("_auto_queue_and_lock", [actor], "REAL_AI_QUEUE_AND_LOCK_%d" % seat)
		var receipt: Dictionary = row["receipt"]
		_check(bool(receipt.get("accepted", false)), "real AI legal queue+lock " + actor)
		_check(bool((owner.get("_locked_by_player") as Dictionary).get(actor, false)), "actual lock committed " + actor)
		_check(int(row["owner_timings"].get("ai_legacy_lock", {}).get("count", 0)) == 1, "one actual complete lock timed " + actor)
		if (owner.get("_queued_by_player") as Dictionary).get(actor, []).size() > 0:
			nonempty_locks += 1
		rows.append(row)
		_persist_state("%02d-ai-seat-%d" % [seat, seat])
		_measure_getter(dbg, "ACTUAL_AFTER_LOCK_SEAT_%d" % seat, 4)
	_check(nonempty_locks > 0, "actual full-cost nonempty locks included")
	# The repeat uses the original public idempotent method, outside timing.
	var already_actor := str(ids[1])
	var already_before := _bytes(_raw_authority(owner))
	var repeated: Dictionary = owner.call("lock_player_submission", already_actor)
	_check(bool(repeated.get("accepted", false)) and repeated.get("reason_code") == "submission_already_locked", "original repeated-lock receipt preserved")
	_check(already_before == _bytes(_raw_authority(owner)), "repeated lock preserves complete authority and fees")
	for history: int in [0, 32, 96]:
		_test_scalar_history(history)
	_test_derived()
	_persist_state("09-final")
	_finish()

func _export_batch_index(core: RefCounted) -> int:
	var snapshot: Dictionary = core.call("core_authority_snapshot")
	return int((snapshot.get("state", {}) as Dictionary).get("batch_index", 0))

func _current_batch_index(core: RefCounted) -> int:
	if mode == "candidate":
		return int(core.call("authoritative_batch_index"))
	return _export_batch_index(core)

func _measure_getter(core: RefCounted, label: String, repetitions: int) -> void:
	var before: PackedByteArray = var_to_bytes(core.get("_state"))
	var expected := _export_batch_index(core)
	var started := Time.get_ticks_usec()
	var ready_result := true
	for index: int in range(repetitions):
		ready_result = bool(core.call("is_ready")) and ready_result
	var ready_usec := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var original := 0
	for index: int in range(repetitions):
		original = _export_batch_index(core)
	var full_usec := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var current := 0
	for index: int in range(repetitions):
		current = _current_batch_index(core)
	var current_usec := Time.get_ticks_usec() - started
	_check(ready_result and expected == original and current == expected, label + " same authoritative scalar with full readiness gate")
	_check(var_to_bytes(core.get("_state")) == before, label + " full state and RNG unchanged")
	getter_rows.append({"case": label, "repetitions": repetitions, "ready_only_usec": ready_usec,
		"original_full_export_usec": full_usec, "actual_reader_usec": current_usec, "batch_index": current})

func _test_scalar_history(history: int) -> void:
	var core: RefCounted = Native.new()
	var initialized: Dictionary = core.call("initialize", "batch.scalar.actor", 761096)
	_check(bool(initialized.get("initialized", false)), "N%d real DBG initialize" % history)
	var state: Dictionary = core.get("_state")
	if state.is_empty():
		return
	var card := str((state.get("hand") as Array)[0].get("instance_id"))
	for index: int in range(history):
		var action := "reserve_card_submission" if index % 2 == 0 else "release_card_submission"
		var intent: Dictionary = core.call("create_authority_intent", "batch.scalar.%d.%d" % [history, index], action, {"instance_id": card})
		var receipt: Dictionary = core.call("apply_intent", intent)
		_check(bool(receipt.get("success", false)), "N%d legal receipt%d" % [history, index])
	_measure_getter(core, "REAL_LEGAL_HISTORY_N%d" % history, 8)
	var full_before := core.call("core_authority_snapshot") as Dictionary
	var private_before := core.call("player_projection", "batch.scalar.actor") as Dictionary
	var outsider: Dictionary = core.call("player_projection", "batch.scalar.outsider")
	_check(outsider.is_empty(), "N%d owner privacy gate remains full" % history)
	var old_batch: int = state["batch_index"]
	state["batch_index"] = -1
	_check(not bool(core.call("is_ready")) and _export_batch_index(core) == 0 and _current_batch_index(core) == 0, "N%d invalid state original zero-mapping retained" % history)
	state["batch_index"] = old_batch
	_check(_same(core.call("core_authority_snapshot"), full_before), "N%d whole original authority output restored" % history)
	_check(_same(core.call("player_projection", "batch.scalar.actor"), private_before), "N%d complete private DTO unchanged" % history)
	# Fresh source guard strings change without code reload or filesystem write.
	var script: Script = core.get_script() as Script
	var source: String = script.source_code
	script.source_code = source + "\n# batch scalar source-guard regression\n"
	_check(_current_batch_index(core) == _export_batch_index(core) and bool(core.call("is_ready")), "N%d changed source takes complete original validator fallback" % history)
	script.source_code = source
	var thread := Thread.new()
	var start_error := thread.start(func() -> int: return _current_batch_index(core))
	_check(start_error == OK, "N%d actual off-main worker starts" % history)
	if start_error == OK:
		var off_main: Variant = thread.wait_to_finish()
		_check(int(off_main) == _export_batch_index(core), "N%d off-main original full export fallback scalar" % history)
	_check(_same(core.call("core_authority_snapshot"), full_before), "N%d source/thread checks preserve complete authority" % history)

func _test_derived() -> void:
	var derived: RefCounted = Derived.new()
	var initialized: Dictionary = derived.call("initialize", "batch.derived.actor", 761096)
	_check(bool(initialized.get("initialized", false)), "actual derived DBG initialize")
	var expected := _export_batch_index(derived)
	var calls_before: int = derived.get("_test_export_calls")
	var current := _current_batch_index(derived)
	_check(current == expected, "derived override full export result retained")
	_check(int(derived.get("_test_export_calls")) == calls_before + 1, "derived full snapshot override called once")

func _finish() -> void:
	var receipt_path := report_path.get_base_dir().path_join("complete-signal-receipts.json")
	var receipt_file := FileAccess.open(receipt_path, FileAccess.WRITE)
	_check(receipt_file != null, "complete signal receipts write")
	if receipt_file != null:
		receipt_file.store_buffer(_bytes(emitted))
		receipt_file.close()
	var typed_receipt_path := report_path.get_base_dir().path_join("complete-signal-receipts.variant.bin")
	var typed_receipt_file := FileAccess.open(typed_receipt_path, FileAccess.WRITE)
	_check(typed_receipt_file != null, "complete typed signal receipts write")
	if typed_receipt_file != null:
		typed_receipt_file.store_buffer(var_to_bytes(emitted))
		typed_receipt_file.close()
	var report := {"schema": "V076DbgBatchIndexActualPairedV1", "status": "PASS" if failures.is_empty() else "FAIL",
		"checks": checks, "failures": failures, "mode": mode, "source_sha256": source_bindings,
		"actual_8p16_first_batch_cases": rows, "getter_split_timings": getter_rows,
		"state_records": state_records, "complete_signal_receipts_path": receipt_path,
		"complete_signal_receipts_sha256": FileAccess.get_sha256(receipt_path),
		"complete_signal_receipts_typed_path": typed_receipt_path,
		"complete_signal_receipts_typed_sha256": FileAccess.get_sha256(typed_receipt_path),
		"measurement_preconditions": "Full checkpoints/authority are captured outside timers for QA in both modes. Getter split cohorts run after each actual lock, not before that AI operation.",
		"whole_game": false, "visual_acceptance": false, "timings_may_nest_do_not_sum": true,
		"NOT_COVERED": ["natural late-batch locked runtime timing", "whole game or FPS acceptance", "actual hot reload compilation", "derived actualOwner lock path (source branch proven; derived reader dispatch runtime tested)"]}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true))
		file.close()
	else:
		failures.append("report_write_failed")
	print("V076_JOINT_CANONICAL_ACTUAL|status=%s|mode=%s|checks=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", mode, checks, JSON.stringify(failures)])
	if is_instance_valid(host):
		host.free()
	quit(0 if failures.is_empty() else 1)
