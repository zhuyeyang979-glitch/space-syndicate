extends SceneTree

const Reference := preload("res://tests/fixtures/v076_acquire_presentation_reference_owner_fixture.gd")
const Actual := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const CombatOwner := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const REFERENCE_SHA := "B09383F28E9FFBDF5C1F9479D554469EE42EEDE46A6066958A7F7CE9B3E7CB4A"
const ACTUAL_SHA := "C8DC422408CE661BF400189224E00BB44B02A7751A779FB75ED7DCFB5AB60200"
const MATCH_SEED := 901626424
const MAP_SEED := 900626424
var checks := 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var emitted := {"reference": [], "actual": []}
var state_pairs: Array[Dictionary] = []
var reference: Node
var actual: Node
var host: Node
var report_path := ""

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
		"_v076_deck_lifecycle_lineage_failure_count",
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

func _leaf_totals(owner: Node) -> Dictionary:
	var values: Dictionary = owner.get("_combat_projection_performance")
	var result: Dictionary = {}
	for name in values:
		if str(name).begins_with("ai_acquire_"):
			result[name] = (values[name] as Dictionary).duplicate(true)
	return result

func _leaf_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for name in after:
		var old: Dictionary = before.get(name, {})
		var row: Dictionary = after[name]
		result[name] = {"count": int(row.get("count", 0)) - int(old.get("count", 0)),
			"total_usec": int(row.get("total_usec", 0)) - int(old.get("total_usec", 0)),
			"last_usec": int(row.get("last_usec", 0))}
	return result

func _timed_auto(owner: Node, actor: String) -> Dictionary:
	var before := _leaf_totals(owner)
	var started := Time.get_ticks_usec()
	var receipt: Dictionary = owner.call("_auto_acquire_track_item", actor)
	var elapsed := Time.get_ticks_usec() - started
	return {"receipt": receipt.duplicate(true), "elapsed_usec": elapsed,
		"leaf_timings": _leaf_delta(before, _leaf_totals(owner))}

func _timed_local(owner: Node, actor: String, source: String) -> Dictionary:
	var before := _leaf_totals(owner)
	var started := Time.get_ticks_usec()
	var receipt: Dictionary = owner.call("acquire_track_item", actor, source)
	var elapsed := Time.get_ticks_usec() - started
	return {"receipt": receipt.duplicate(true), "elapsed_usec": elapsed,
		"leaf_timings": _leaf_delta(before, _leaf_totals(owner))}

func _capture_signal(receipt: Dictionary, lane: String) -> void:
	(emitted[lane] as Array).append(receipt.duplicate(true))

func _persist_pair(label: String) -> void:
	var old := _raw_authority(reference)
	var changed := _raw_authority(actual)
	var old_bytes := _bytes(old)
	var new_bytes := _bytes(changed)
	_check(old_bytes == new_bytes, "complete authority/cash/deck/receipt bytes " + label)
	var old_path := report_path.get_base_dir().path_join(label + ".reference.raw.json")
	var new_path := report_path.get_base_dir().path_join(label + ".actual.raw.json")
	for record in [[old_path, old_bytes], [new_path, new_bytes]]:
		var file := FileAccess.open(record[0], FileAccess.WRITE)
		_check(file != null, "raw write " + str(record[0]))
		if file != null:
			file.store_buffer(record[1])
	state_pairs.append({"label": label, "byte_equal": old_bytes == new_bytes,
		"reference_byte_count": old_bytes.size(), "actual_byte_count": new_bytes.size(),
		"reference_sha256": FileAccess.get_sha256(old_path),
		"actual_sha256": FileAccess.get_sha256(new_path),
		"reference_path": old_path, "actual_path": new_path})

func _run() -> void:
	report_path = OS.get_environment("V076_AI_ACQUIRE_PRESENTATION_REPORT_PATH")
	if report_path.is_empty() or not report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E: V076_AI_ACQUIRE_PRESENTATION_REPORT_PATH")
		quit(1)
		return
	_check(FileAccess.get_sha256("res://tests/fixtures/v076_acquire_presentation_reference_owner_fixture.gd").to_upper() == REFERENCE_SHA, "exact original full Owner reference binding")
	_check(FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper() == ACTUAL_SHA, "exact actual production Owner candidate binding")
	if not failures.is_empty():
		_finish()
		return
	host = Node.new()
	root.add_child(host)
	reference = Reference.new()
	actual = Actual.new()
	for pair in [["reference", reference], ["actual", actual]]:
		var owner: Node = pair[1]
		var combat := CombatOwner.new()
		host.add_child(owner)
		host.add_child(combat)
		owner.connect("deck_lifecycle_presentation_receipt_ready", _capture_signal.bind(str(pair[0])))
		var bound: Dictionary = owner.call("bind_combat_owner", combat)
		_check(bool(bound.get("accepted", false)), "real combat binding " + str(pair[0]))
		var started: Dictionary = owner.call("start_new_game", 8, MATCH_SEED, true, false,
			{"map_seed": MAP_SEED, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
		_check(bool(started.get("accepted", false)), "real native start " + str(pair[0]))
	# No await, process tick, fabricated card, mocked native owner or authority setter.
	# Each lane receives the exact same synchronous legal acquisitions in one batch.
	if not failures.is_empty():
		_finish()
		return
	_persist_pair("00-initial")
	var ids: Array = reference.get("_player_ids")
	for seat in range(1, ids.size()):
		var actor := str(ids[seat])
		var old: Dictionary
		var changed: Dictionary
		if seat % 2 == 1:
			old = _timed_auto(reference, actor)
			changed = _timed_auto(actual, actor)
		else:
			changed = _timed_auto(actual, actor)
			old = _timed_auto(reference, actor)
		_check(bool(old["receipt"].get("accepted", false)), "real legal AI acquisition " + actor)
		_check((old["receipt"] as Dictionary).has("v075_track_delta"), "AI performed acquisition commit and supply proof rather than accepted noop " + actor)
		_check(_same(old["receipt"], changed["receipt"]), "entire AI application receipt bytes " + actor)
		_check(_same(emitted["reference"], emitted["actual"]), "all lifecycle cue bytes after AI " + actor)
		rows.append({"case": "AI", "actor_seat": seat, "reference": old, "actual": changed,
			"timings_may_nest_do_not_sum": true})
		_persist_pair("%02d-ai-seat-%d" % [seat, seat])
	var actor := str(reference.get("_local_player_id"))
	var track: Object = reference.get("_track_core")
	var projection: Dictionary = track.call("player_projection_v1", actor)
	var source := ""
	for item in projection.get("viewer_private_facts", {}).get("own_segment_items", []):
		if bool(item.get("claimable", false)) and str(item.get("card_kind", "")) == "normal_card":
			source = str(item.get("instance_id", ""))
			break
	_check(not source.is_empty(), "actual local normal cash purchase available")
	if not source.is_empty():
		var old_count := (emitted["reference"] as Array).size()
		var new_count := (emitted["actual"] as Array).size()
		var old := _timed_local(reference, actor, source)
		var changed := _timed_local(actual, actor, source)
		_check(bool(old["receipt"].get("accepted", false)), "local legal cash purchase accepted")
		_check(_same(old["receipt"], changed["receipt"]), "entire local application receipt bytes")
		_check((emitted["reference"] as Array).size() == old_count + 1, "original local CARD_ACQUIRE cue preserved")
		_check((emitted["actual"] as Array).size() == new_count + 1, "actual local CARD_ACQUIRE cue preserved")
		_check(_same(emitted["reference"], emitted["actual"]), "complete local lifecycle cue bytes")
		rows.append({"case": "LOCAL", "actor_seat": 0, "reference": old, "actual": changed,
			"timings_may_nest_do_not_sum": true})
		_persist_pair("08-local-cash-purchase")
	_finish()

func _finish() -> void:
	var report := {"schema": "V076AIAcquirePresentationPairedV1", "status": "PASS" if failures.is_empty() else "FAIL",
		"checks": checks, "failures": failures, "reference_owner_sha256": REFERENCE_SHA,
		"actual_owner_sha256": ACTUAL_SHA, "match_seed": MATCH_SEED, "map_seed": MAP_SEED,
		"player_count": 8, "region_count": 16, "cases": rows, "state_pairs": state_pairs,
		"complete_lifecycle_receipts": emitted, "timings_may_nest_do_not_sum": true,
		"scope": "Full original Owner body and actual production Owner using real native Track/DBG/Cash/Combat authorities. One synchronous batch, no fabricated state or skipped validation.",
		"whole_game": false, "visual_acceptance": false,
		"remaining": ["Root real Main natural headed timing and recovery", "Required/regression acceptance remains separately owned"]}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true))
	else:
		failures.append("report_write_failed")
	print("V076_AI_ACQUIRE_PRESENTATION_PAIRED|status=%s|checks=%d|failures=%s" % [report["status"], checks, JSON.stringify(failures)])
	if is_instance_valid(host):
		host.free()
	quit(0 if failures.is_empty() else 1)
