extends SceneTree

const Actual := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const CombatOwner := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Native := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Derived := preload("res://tests/fixtures/v076_dbg_batch_index_derived.gd")
const DBG_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const PARENT_PATH := "res://scripts/v073_runtime/v073_sample_runtime_owner.gd"
const BASELINE_DBG_SHA := "3BFE1F74777F58F10B875913A82740D197A88082207CD3FF31D690B15407F118"
const CANDIDATE_DBG_SHA := "F84AADC1D8E37344ECDE10DA7B228446CEF6D03DC03F8ABF2CDB907B8D68DE21"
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
var expected_codec_sha := ""
var address_witnesses: Array[Dictionary] = []
var late_steps: Array[Dictionary] = []
var batches_to_measure: int = 1
var whole_seven_ai_usec: int = 0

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

func _raw_authority_complete_unmemoized(owner: Node) -> Dictionary:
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
	var port: RefCounted = owner.get("_track_port") as RefCounted
	values["port_raw_authority_fields"] = {}
	for field: String in ["_track_instance_id", "_participant_bindings", "_transactions", "_transaction_receipts", "_request_transactions", "_transaction_history", "_configured"]:
		values["port_raw_authority_fields"][field] = _copy(port.get(field))
	values["port_receipt_journal_complete"] = port.call("capture_receipt_journal_v1")
	values["router_full_checkpoints"] = {}
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		values["router_full_checkpoints"][role] = (owner.get("_acquisition_routers") as Dictionary)[role].call("capture_checkpoint_v1")
	return values


func _raw_authority(owner: Node) -> Dictionary:
	# QA checkpoint captures must not prewarm the experimental seal records.
	# Temporarily select the original seal ONLY for this synchronous read call;
	# restore the actual operation lane before returning. No authority changes.
	var previous: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO", "0")
	var result: Dictionary = _raw_authority_complete_unmemoized(owner)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO", previous)
	return result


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
	_check(OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO") == ("1" if mode == "candidate" else "0"), "QA flag restored before complete actual operation")
	var port_before := _checkpoint_seal_totals()
	var before := _leaf_totals()
	var native_before := _native_totals()
	var started := Time.get_ticks_usec()
	var receipt: Variant = owner.callv(method, args)
	var elapsed := Time.get_ticks_usec() - started
	return {"case": label, "receipt": _copy(receipt), "elapsed_usec": elapsed,
		"owner_timings": _delta(before, _leaf_totals()),
		"native_timings": _delta(native_before, _native_totals()),
		"checkpoint_seal_counters_before": port_before, "checkpoint_seal_counters_after": _checkpoint_seal_totals(),
		"timings_may_nest_do_not_sum": true}
func _persist_state(label: String) -> void:
	var binding_witness := _runtime_binding_witness()
	address_witnesses.append({"label": label, "witness": binding_witness})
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
	var normalized: Dictionary = authority.duplicate(true)
	if bool(binding_witness.get("verified", false)):
		var port_fields: Dictionary = normalized["port_raw_authority_fields"]
		port_fields["_track_instance_id"] = 0
		for role: String in ["cash", "personal_discard", "commodity_slot"]:
			(port_fields["_participant_bindings"][role] as Dictionary)["instance_id"] = 0
	var normalized_path := report_path.get_base_dir().path_join(label + ".verified-address-normalized.json")
	var normalized_file := FileAccess.open(normalized_path, FileAccess.WRITE)
	_check(normalized_file != null, "complete normalized authority JSON write " + label)
	if normalized_file != null:
		normalized_file.store_buffer(_bytes(normalized))
		normalized_file.close()
	var normalized_typed_path := report_path.get_base_dir().path_join(label + ".verified-address-normalized.variant.bin")
	var normalized_typed_file := FileAccess.open(normalized_typed_path, FileAccess.WRITE)
	_check(normalized_typed_file != null, "complete normalized authority typed bytes write " + label)
	if normalized_typed_file != null:
		normalized_typed_file.store_buffer(var_to_bytes(normalized))
		normalized_typed_file.close()
	state_records.append({"label": label, "path": path, "byte_count": bytes.size(), "sha256": FileAccess.get_sha256(path),
		"typed_path": typed_path, "typed_byte_count": typed_bytes.size(), "typed_sha256": FileAccess.get_sha256(typed_path),
		"normalized_path": normalized_path, "normalized_sha256": FileAccess.get_sha256(normalized_path),
		"normalized_typed_path": normalized_typed_path, "normalized_typed_sha256": FileAccess.get_sha256(normalized_typed_path), "actual_runtime_bindings_verified": bool(binding_witness.get("verified", false))})

func _run() -> void:
	report_path = OS.get_environment("V076_DBG_BATCH_REPORT_PATH")
	mode = OS.get_environment("V076_DBG_BATCH_MODE")
	expected_owner_sha = OS.get_environment("V076_DBG_BATCH_EXPECTED_OWNER_SHA").to_upper()
	expected_track_sha = OS.get_environment("V076_DBG_BATCH_EXPECTED_TRACK_SHA").to_upper()
	expected_codec_sha = OS.get_environment("V076_PORT_CHECKPOINT_EXPECTED_CODEC_SHA").to_upper()
	var requested_batches: String = OS.get_environment("V076_PORT_CHECKPOINT_BATCHES")
	batches_to_measure = 1 if requested_batches.is_empty() else int(requested_batches)
	_check(batches_to_measure in [1, 2, 3], "explicit bounded fresh/legally advanced batch cohort")
	_check(OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO") == ("1" if mode == "candidate" else "0"), "only pure checkpoint seal feature flag chooses paired lane")
	_check(OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_ACTOR_CHECKPOINT") != "1", "actor narrow remains OFF; all eight original participant backups preserved")
	if report_path.is_empty() or not report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E: V076_DBG_BATCH_REPORT_PATH")
		quit(1)
		return
	_check(mode in ["baseline", "candidate"], "explicit paired source mode")
	_check(expected_owner_sha.length() == 64 and expected_track_sha.length() == 64 and expected_codec_sha.length() == 64, "explicit complete supporting source SHA bindings")
	var expected_dbg := CANDIDATE_DBG_SHA
	var expected_parent := CANDIDATE_PARENT_SHA
	var expected: Dictionary = {
		DBG_PATH: expected_dbg, PARENT_PATH: expected_parent,
		"res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "01A82C9F97411A03934778F6E225E8B9C4C9915375E4B433B5F8AC829F95670A",
		"res://scripts/v07_adapters/v07_canonical_data_codec.gd": "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9",
		"res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd": "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD",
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
	for cohort: int in range(batches_to_measure):
		var actual_batch: int = int(owner.get("_batch_number"))
		_check(actual_batch == cohort + 1 and str(owner.get("_phase")) == "submission", "cohort begins at actual legal submission batch")
		_measure_actual_seven_ai(actual_batch)
		if not failures.is_empty():
			break
		if cohort + 1 < batches_to_measure:
			_advance_one_legal_batch()
			if not failures.is_empty():
				break
	_persist_state("99-final")
	_test_actual_checkpoint_seal_edges_after_timing()
	var scope := _timed_seal_deltas()
	_check(int(scope.get("hits", 0)) > 0 and int(scope.get("misses", 0)) > 0 and int(scope.get("fallbacks", -1)) == 0 if mode == "candidate" else int(scope.get("hits", -1)) == 0 and int(scope.get("misses", -1)) == 0 and int(scope.get("fallbacks", -1)) == 0, "candidate actual timed exact seal misses+hits without fallback; reference original seals only")
	_finish()

func _measure_actual_seven_ai(batch: int) -> void:
	var ids: Array = owner.get("_player_ids")
	var nonempty_locks := 0
	var outer_sum_usec: int = 0
	for seat: int in range(1, ids.size()):
		var actor := str(ids[seat])
		var row := _timed_call("_auto_queue_and_lock", [actor], "BATCH_%d_REAL_AI_QUEUE_AND_LOCK_%d" % [batch, seat])
		row["batch"] = batch
		row["seat"] = seat
		var receipt: Dictionary = row["receipt"]
		_check(bool(receipt.get("accepted", false)), "real AI legal queue+lock " + actor)
		_check(bool((owner.get("_locked_by_player") as Dictionary).get(actor, false)), "actual lock committed " + actor)
		_check(int(row["owner_timings"].get("ai_legacy_lock", {}).get("count", 0)) == 1, "one actual complete lock timed " + actor)
		if (owner.get("_queued_by_player") as Dictionary).get(actor, []).size() > 0:
			nonempty_locks += 1
		outer_sum_usec += int(row["elapsed_usec"])
		rows.append(row)
		_persist_state("batch-%02d-ai-seat-%d" % [batch, seat])
	_check(nonempty_locks > 0, "actual full-cost nonempty locks included")
	whole_seven_ai_usec += outer_sum_usec
	late_steps.append({"kind": "whole_seven_actual_ai_operations", "batch": batch, "elapsed_usec": outer_sum_usec, "all_guards_included": true, "outside_timer_authority_capture": true})
	# Only the original idempotent public lock is used; no direct authority edit.
	var already_actor := str(ids[1])
	var already_before := _bytes(_raw_authority(owner))
	var repeated: Dictionary = owner.call("lock_player_submission", already_actor)
	_check(bool(repeated.get("accepted", false)) and repeated.get("reason_code") == "submission_already_locked", "original repeated-lock receipt preserved")
	_check(already_before == _bytes(_raw_authority(owner)), "repeated lock preserves complete authority and fees")

func _advance_one_legal_batch() -> void:
	# Optional late cohort: only existing legal public commands. No state,
	# history, resources, clock or synthetic receipts are inserted by the driver.
	var previous_batch: int = int(owner.get("_batch_number"))
	var local_actor: String = str((owner.get("_player_ids") as Array)[0])
	var local_locked: Dictionary = owner.call("lock_player_submission", local_actor)
	_check(bool(local_locked.get("accepted", false)), "legal local empty submission completes current locks")
	late_steps.append({"kind": "local_public_lock", "batch": previous_batch, "receipt": local_locked.duplicate(true)})
	var resolves: int = 0
	while str(owner.get("_phase")) == "resolving" and resolves < 100:
		var receipt: Dictionary = owner.call("resolve_next_action")
		_check(bool(receipt.get("accepted", false)), "legal original action resolution advances late cohort")
		late_steps.append({"kind": "public_action_resolution", "batch": previous_batch, "receipt": receipt.duplicate(true)})
		resolves += 1
		if not bool(receipt.get("accepted", false)):
			return
	_check(str(owner.get("_phase")) == "maintenance", "whole original batch reaches maintenance before next cohort")
	if str(owner.get("_phase")) != "maintenance":
		return
	var actors: Array = (owner.get("_player_ids") as Array).duplicate()
	for actor: String in actors:
		if str(owner.get("_phase")) != "maintenance":
			break
		var receipt: Dictionary = owner.call("finish_maintenance", actor)
		_check(bool(receipt.get("success", receipt.get("accepted", false))), "legal public no-merge maintenance choice " + actor)
		late_steps.append({"kind": "public_finish_maintenance", "batch": previous_batch, "actor": actor, "receipt": receipt.duplicate(true)})
	_check(int(owner.get("_batch_number")) == previous_batch + 1 and str(owner.get("_phase")) == "submission", "original complete-round boundary opens next legal batch")
	_persist_state("batch-%02d-after-legal-boundary" % previous_batch)

func _checkpoint_seal_totals() -> Dictionary:
	var totals: Dictionary = {"hits": 0, "misses": 0, "fallbacks": 0, "by_actor": {}}
	for actor: String in owner.get("_player_ids"):
		var core: RefCounted = (owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted
		var row: Dictionary = core.call("checkpoint_seal_memo_performance_v1") as Dictionary
		totals["by_actor"][actor] = row
		for field: String in ["hits", "misses", "fallbacks"]:
			totals[field] += int(row.get(field, 0))
	return totals

func _timed_seal_deltas() -> Dictionary:
	var totals: Dictionary = {"hits": 0, "misses": 0, "fallbacks": 0}
	for row: Dictionary in rows:
		var before: Dictionary = row["checkpoint_seal_counters_before"]
		var after: Dictionary = row["checkpoint_seal_counters_after"]
		for field: String in ["hits", "misses", "fallbacks"]:
			totals[field] += int(after.get(field, 0)) - int(before.get(field, 0))
	return totals

func _test_actual_checkpoint_seal_edges_after_timing() -> void:
	# One real Owner DBG. These checks follow all timed rows/state evidence;
	# their counters cannot qualify the measured candidate hit/miss assertion.
	var before_owner: Dictionary = _raw_authority(owner)
	var actor: String = str((owner.get("_player_ids") as Array)[0])
	var core: RefCounted = (owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted
	var previous: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO", "0")
	var original: Dictionary = core.call("capture_checkpoint") as Dictionary
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO", "1")
	var cold: Dictionary = core.call("capture_checkpoint") as Dictionary
	var warm: Dictionary = core.call("capture_checkpoint") as Dictionary
	_check(not original.is_empty() and _same(cold, original) and var_to_bytes(warm) == var_to_bytes(original), "outside timer actual checkpoint cold/warm complete parity")
	(warm["state"] as Dictionary)["revision"] = int((warm["state"] as Dictionary)["revision"]) + 1
	_check(var_to_bytes(core.call("capture_checkpoint")) == var_to_bytes(original), "mutating returned detached checkpoint cannot corrupt cached seal or authority")
	core.set("_native_checkpoint_state_seal_memo", func(_value: Dictionary, _diagnostics_only: bool = false) -> Variant: return "forged")
	_check(var_to_bytes(core.call("capture_checkpoint")) == var_to_bytes(original), "reflection cannot insert caller Callable or forged seal")
	var program: Script = core.get_script() as Script
	var old_source: String = program.source_code
	program.source_code = old_source + "\n# outside-timer checkpoint seal source mismatch\n"
	var mismatched: Dictionary = core.call("capture_checkpoint") as Dictionary
	program.source_code = old_source
	_check(var_to_bytes(mismatched) == var_to_bytes(original), "actual source-string mismatch retains original full checkpoint seal fallback")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_NATIVE_CHECKPOINT_SEAL_MEMO", previous)
	_check(var_to_bytes(_raw_authority(owner)) == var_to_bytes(before_owner), "all eight full authority/fees/receipt/RNG values unchanged by post-timing seam checks")


func _runtime_binding_witness() -> Dictionary:
	var port: RefCounted = owner.get("_track_port") as RefCounted
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var actual_track: RefCounted = port.get("_track_authority") as RefCounted
	var ok: bool = actual_track == track and int(port.get("_track_instance_id")) == track.get_instance_id()
	var witness: Dictionary = {"track_stored": port.get("_track_instance_id"), "actual_track": track.get_instance_id(), "roles": {}}
	var participants: Dictionary = port.get("_participants") as Dictionary
	var bindings: Dictionary = port.get("_participant_bindings") as Dictionary
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var actual: RefCounted = participants[role] as RefCounted
		var binding: Dictionary = bindings[role]
		var role_ok: bool = actual == routers[role] and int(binding["instance_id"]) == actual.get_instance_id() and str(binding["authority_id"]) == str(actual.call("acquisition_authority_id_v1")) and actual.get("_role") == role
		var actor_witness: Dictionary = {}
		for actor: String in owner.get("_player_ids"):
			var delegate: RefCounted = (actual.get("_participants_by_actor") as Dictionary).get(actor) as RefCounted
			var expected_dbg: RefCounted = (owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted
			var actor_ok: bool = delegate != null
			if role == "cash":
				actor_ok = actor_ok and delegate == (owner.get("_cash_by_player") as Dictionary)[actor] and delegate.get("_authority_id") == "v073.fixed_purchase.%s" % actor
			elif role == "personal_discard":
				actor_ok = actor_ok and delegate.get("_actor_id") == actor and delegate.get("_authority_id") == "v073.personal_discard.%s" % actor and delegate.get("_dbg") == expected_dbg
			else:
				actor_ok = actor_ok and delegate == expected_dbg and (delegate.get("_state") as Dictionary).get("owner_player_id") == actor and delegate.get("_track_receipt_authority") == track
			role_ok = role_ok and actor_ok
			actor_witness[actor] = {"actual_instance_id": delegate.get_instance_id() if delegate != null else 0, "actor_verified": actor_ok}
		witness["roles"][role] = {"stored": binding.duplicate(true), "actual_instance_id": actual.get_instance_id(), "verified": role_ok, "actors": actor_witness}
		ok = ok and role_ok
	witness["verified"] = ok
	_check(ok, "complete live Track/Port/router/actor identity checks before address-only normalization")
	return witness


func _export_batch_index(core: RefCounted) -> int:
	var snapshot: Dictionary = core.call("core_authority_snapshot")
	return int((snapshot.get("state", {}) as Dictionary).get("batch_index", 0))

func _current_batch_index(core: RefCounted) -> int:
	return int(core.call("authoritative_batch_index"))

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
	var report := {"schema": "V076NativeCheckpointSealWholeOperationPairedV1", "status": "PASS" if failures.is_empty() else "FAIL",
		"checks": checks, "failures": failures, "mode": mode, "source_sha256": source_bindings,
		"actual_8p16_whole_operation_cases": rows, "whole_seven_ai_total_usec": whole_seven_ai_usec, "legal_batch_cohorts": batches_to_measure, "legal_progression_steps": late_steps, "checkpoint_seal_counters": _checkpoint_seal_totals() if is_instance_valid(owner) else {}, "timed_checkpoint_seal_deltas": _timed_seal_deltas(), "qa_checkpoint_seal_memo_enabled": false, "all_eight_original_backups": true, "actual_runtime_address_witnesses": address_witnesses, "getter_split_timings": getter_rows,
		"state_records": state_records, "complete_signal_receipts_path": receipt_path,
		"complete_signal_receipts_sha256": FileAccess.get_sha256(receipt_path),
		"complete_signal_receipts_typed_path": typed_receipt_path,
		"complete_signal_receipts_typed_sha256": FileAccess.get_sha256(typed_receipt_path),
		"measurement_preconditions": "Complete checkpoints/authority and diagnostic counter reads are outside each timer in both modes. Timers encompass the original whole AI operation, including source, all-actor eligibility and alias guards. Optional late cohorts use original public commands; no getter microbenchmarks are executed. Every QA full checkpoint read temporarily uses original fingerprint without altering experimental memo records, and restores the flag before actual commands. All eight original participant checkpoint/rollback paths remain enabled.",
		"whole_game": false, "visual_acceptance": false, "timings_may_nest_do_not_sum": true,
		"NOT_COVERED": ["whole game or FPS acceptance", "natural elapsed-clock late-session timing", "actual hot reload compilation", "derived/unknown/alias rollback paths belong to the separate verified-address component driver; this whole-operation driver does not claim that coverage"]}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true))
		file.close()
	else:
		failures.append("report_write_failed")
	print("V076_NATIVE_CHECKPOINT_SEAL_WHOLE_OPERATION|status=%s|mode=%s|checks=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", mode, checks, JSON.stringify(failures)])
	if is_instance_valid(host):
		host.free()
	quit(0 if failures.is_empty() else 1)
