extends SceneTree
const Native := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const EXPECTED_NATIVE_SHA := "8F884E33E9A7F048BE2594F78D86ECB9DC9D3C9A5FEA1E85F6FB602B5610F8D5"
const NATIVE_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
var checks: int = 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var perf: Array[Dictionary] = []
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _old_input(state: Dictionary) -> Dictionary:
	var value: Dictionary = state.duplicate(true)
	value.erase("receipt_journal")
	return value
func _new_input(state: Dictionary) -> Dictionary:
	var value: Dictionary = state.duplicate(false)
	value.erase("receipt_journal")
	return value.duplicate(true)
func _old_hash(state: Dictionary) -> String:
	return Native._fingerprint(_old_input(state))
func _metadata(value: Variant, depth: int = 0) -> Variant:
	if depth > 64:
		return {"unsupported_depth": true}
	if value is Dictionary:
		var d: Dictionary = value as Dictionary
		var kids: Array = []
		for key: Variant in d:
			kids.append([typeof(key), _metadata(d[key], depth + 1)])
		return [TYPE_DICTIONARY, d.is_read_only(), d.get_typed_key_builtin(), d.get_typed_value_builtin(),
			d.get_typed_key_class_name(), d.get_typed_value_class_name(), d.get_typed_key_script(), d.get_typed_value_script(), kids]
	if value is Array:
		var a: Array = value as Array
		var kids: Array = []
		for child: Variant in a:
			kids.append(_metadata(child, depth + 1))
		return [TYPE_ARRAY, a.is_read_only(), a.get_typed_builtin(), a.get_typed_class_name(), a.get_typed_script(), kids]
	return typeof(value)
func _case(state: Dictionary, label: String) -> void:
	var before: PackedByteArray = var_to_bytes(state)
	var original_metadata: Variant = _metadata(state)
	var old_input: Dictionary = _old_input(state)
	var new_input: Dictionary = _new_input(state)
	_check(var_to_bytes(old_input) == var_to_bytes(new_input), label + ": exact typed Variant input bytes")
	_check(_metadata(old_input) == _metadata(new_input), label + ": key/value builtins Script metadata and readonly parity")
	_check(_old_hash(state) == Native._core_fingerprint(state), label + ": complete original fingerprint parity")
	_check(before == var_to_bytes(state) and original_metadata == _metadata(state), label + ": origin bytes metadata and readonly untouched")
	_check(not old_input.has("receipt_journal") and not new_input.has("receipt_journal"), label + ": same original journal exclusion")
	rows.append({"case": label, "state_bytes": before.size(), "journal_entries": (state.get("receipt_journal", {}) as Dictionary).size()})
func _production_cases(owner: Node, label: String) -> int:
	var bindings: Dictionary = owner.get("_dbg_by_player") as Dictionary
	var total_journal: int = 0
	_check(bindings.size() == 8, label + ": all verified production actors present")
	for actor_variant: Variant in bindings:
		var actor: String = str(actor_variant)
		var dbg: RefCounted = bindings[actor_variant] as RefCounted
		_check(dbg != null and dbg.get_script() == Native, label + ": exact production Native binding")
		if dbg == null:
			continue
		var state: Dictionary = dbg.get("_state") as Dictionary
		var state_before: PackedByteArray = var_to_bytes(state)
		var journal_before: PackedByteArray = var_to_bytes(state.get("receipt_journal"))
		_case(state, label + ":actor_" + str(rows.size()))
		total_journal += (state.get("receipt_journal", {}) as Dictionary).size()
		var projection: Dictionary = dbg.call("player_projection", actor) as Dictionary
		_check(not projection.is_empty() and Native.projection_is_private_safe(projection), label + ": complete live private projection passes original validation")
		var original_projection: Dictionary = projection.duplicate(true)
		original_projection["core_fingerprint"] = _old_hash(state)
		_check(var_to_bytes(projection) == var_to_bytes(original_projection), label + ": full native player projection bytes equal original formula")
		var snapshot: Dictionary = owner.call("player_snapshot", actor) as Dictionary
		_check(not snapshot.is_empty(), label + ": complete live Owner player snapshot remains available")
		var dbg_projection: Dictionary = snapshot.get("personal_dbg", {}) as Dictionary
		var expected_dbg: Dictionary = dbg_projection.duplicate(true)
		expected_dbg["core_fingerprint"] = _old_hash(state)
		_check(var_to_bytes(dbg_projection) == var_to_bytes(expected_dbg), label + ": complete Owner personal DBG bytes equal original formula")
		_check(var_to_bytes(state) == state_before and var_to_bytes(state.get("receipt_journal")) == journal_before, label + ": actual authority and actual journal untouched by reads")
		if label == "late_actual_journal":
			_perf(state)
	return total_journal
func _perf(state: Dictionary) -> void:
	var old_samples: Array[int] = []
	var new_samples: Array[int] = []
	for iteration: int in range(9):
		var started: int = 0
		var old_hash: String = ""
		var new_hash: String = ""
		if iteration % 2 == 0:
			started = Time.get_ticks_usec()
			old_hash = _old_hash(state)
			old_samples.append(Time.get_ticks_usec() - started)
			started = Time.get_ticks_usec()
			new_hash = Native._core_fingerprint(state)
			new_samples.append(Time.get_ticks_usec() - started)
		else:
			started = Time.get_ticks_usec()
			new_hash = Native._core_fingerprint(state)
			new_samples.append(Time.get_ticks_usec() - started)
			started = Time.get_ticks_usec()
			old_hash = _old_hash(state)
			old_samples.append(Time.get_ticks_usec() - started)
		_check(old_hash == new_hash, "late actual journal paired performance hashes remain exactly equal")
	old_samples.sort()
	new_samples.sort()
	perf.append({"state_bytes": var_to_bytes(state).size(), "actual_journal_entries": (state.get("receipt_journal", {}) as Dictionary).size(),
		"actual_journal_bytes": var_to_bytes(state.get("receipt_journal")).size(), "paired_samples": 9,
		"old_median_usec": old_samples[4], "new_median_usec": new_samples[4], "old_samples_usec": old_samples, "new_samples_usec": new_samples})
func _run() -> void:
	_check(FileAccess.get_sha256(NATIVE_PATH).to_upper() == EXPECTED_NATIVE_SHA, "actual staged candidate source SHA binding")
	var host: Node = Node.new()
	root.add_child(host)
	var owner: Node = Owner.new()
	var combat: Node = Combat.new()
	host.add_child(owner)
	host.add_child(combat)
	var bound: Dictionary = owner.call("bind_combat_owner", combat) as Dictionary
	var started: Dictionary = owner.call("start_new_game", 8, 901626424, true, false,
		{"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}) as Dictionary
	_check(bool(bound.get("accepted", false)), "production combat binding reason=" + str(bound.get("reason_code", "")))
	_check(bool(started.get("accepted", false)), "production verified 8p16 initialization reason=" + str(started.get("reason_code", "")))
	var early_journal: int = 0
	var late_journal: int = 0
	if bool(started.get("accepted", false)):
		early_journal = _production_cases(owner, "initial_actual_journal")
		# This is the existing production Owner accelerated API. No authority
		# property is set, no receipt is injected, and no journal is synthesized.
		var advanced: Dictionary = owner.call("run_accelerated_until_settled", 2000) as Dictionary
		_check(bool(advanced.get("accepted", false)), "existing accelerated production run reason=" + str(advanced.get("reason_code", "")))
		late_journal = _production_cases(owner, "late_actual_journal")
		_check(late_journal > early_journal, "late actual receipt journal grew through original production transactions")
	var typed_child: Array[int] = [1, 2, 3]
	typed_child.make_read_only()
	var typed_state: Dictionary[String, Variant] = {"alpha": typed_child, "receipt_journal": {"fixture.request": {"not_hashed": true}}, "nested": {"z": [1, 2]}}
	typed_state.make_read_only()
	_case(typed_state, "typed_String_Variant_readonly_root_and_child")
	var mixed_keys: Dictionary = {&"alpha": [1, 2], 7: {"nested": true}, "receipt_journal": {"fixture.request": {"nested": 1}}}
	_case(mixed_keys, "mixed_StringName_integer_key_fallback_canonical")
	_case({"nested": [1, {"value": 2}]}, "missing_journal")
	_case({"receipt_journal": {}, "nested": [1]}, "empty_journal")
	var report: Dictionary = {"schema": "V076DBGCoreFingerprintJournalConstructionActualParityV1", "status": "PASS" if failures.is_empty() else "FAIL",
		"checks": checks, "failures": failures, "native_sha256": FileAccess.get_sha256(NATIVE_PATH).to_upper(),
		"owner_sha256": FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper(),
		"start_accepted": bool(started.get("accepted", false)), "start_reason": str(started.get("reason_code", "")),
		"early_actual_journal_entries": early_journal, "late_actual_journal_entries": late_journal, "cases": rows, "late_actual_journal_perf": perf,
		"authority_property_writes": false, "journal_receipts_injected": false, "private_values_printed": false,
		"configuration_scope": "component construction parity: verified standalone Owner seed 901626424/map900626424 8p16 plus existing accelerated API; different from natural actualMain configuration",
		"performance_scope": "same current complete native _fingerprint on paired real late Dictionary journal states; not natural Main FPS or catchup proof"}
	print("V076_DBG_CORE_FINGERPRINT_JOURNAL_CONSTRUCTION|" + JSON.stringify(report))
	host.free()
	quit(0 if failures.is_empty() else 1)
