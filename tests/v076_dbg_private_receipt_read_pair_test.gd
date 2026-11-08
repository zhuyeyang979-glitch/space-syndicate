extends SceneTree

# Detached Native component, original whole-source snapshot is the oracle.
# No Main, live Owner, authority injection into a match, or visual/FPS claim.
const CORE_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const OWNER_PATH := "res://scripts/v075_runtime/v075_runtime_owner.gd"
const CORE_SHA := "B67E7259275E238E3FBA4BFA3113DBC72C14CF1C6CF6A08E37B07E68B4773214"
const OWNER_SHA := "0F1CB93FECED8522882ED29FEF49C089FFFF3AB20782D9BD98DB5D6567D2BCD3"
const ORIGINAL_SHA := "8F884E33E9A7F048BE2594F78D86ECB9DC9D3C9A5FEA1E85F6FB602B5610F8D5"
const STAGED_FIXTURES := "E:/SpaceSyndicateData/development/20261002/army-projection-hotspot/dbg-private-receipt-read-001/fixtures"
const INSTALLED_FIXTURES := "res://tests/fixtures/v076_dbg_private_receipt_read_001"
var _checks: int = 0
var _failures: Array[String] = []
var _timings: Array[Dictionary] = []
var _native: Script
var _original: Script
var _fixtures: String

func _init() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)
		push_error(label)

func _sha(path: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(FileAccess.get_file_as_bytes(path))
	return context.finish().hex_encode().to_upper()

func _preflight() -> bool:
	_check(_sha(CORE_PATH) == CORE_SHA, "actual canonical Native DBG exact candidate")
	_check(_sha(OWNER_PATH) == OWNER_SHA, "actual Owner exact candidate source; runtime bridge remains Main coverage")
	_fixtures = INSTALLED_FIXTURES if FileAccess.file_exists(INSTALLED_FIXTURES.path_join("baseline_dbg_classless.gd")) else STAGED_FIXTURES
	var reference_text: String = FileAccess.get_file_as_string(_fixtures.path_join("baseline_dbg_classless.gd"))
	var restored: String = reference_text.replace("extends RefCounted\n", "extends RefCounted\nclass_name V07DbgDeckCore\n")
	_check(restored.sha256_text().to_upper() == ORIGINAL_SHA, "original full-source fixture exact SHA after only class_name restoration")
	if not _failures.is_empty():
		return false
	_native = load(CORE_PATH) as Script
	_original = load(_fixtures.path_join("baseline_dbg_classless.gd")) as Script
	_check(_native != null and _original != null, "actual Native and entire original scripts load")
	if not _failures.is_empty():
		return false
	var guard: Callable = _native.call("_make_native_validator_source_guard", false)
	_check(guard.is_valid() and bool(guard.call()), "real candidate source/import validator guard passes")
	return _failures.is_empty()

func _oracle(core: RefCounted, request: String) -> Dictionary:
	var complete: Dictionary = core.call("core_authority_snapshot") as Dictionary
	var state: Dictionary = complete.get("state", {}) as Dictionary
	return ((state.get("receipt_journal", {}) as Dictionary).get(request, {}) as Dictionary).duplicate(true)

func _read(core: RefCounted, viewer: String, request: String) -> Dictionary:
	return core.call("authoritative_private_receipt_v1", viewer, request) as Dictionary

func _state_bytes(core: RefCounted) -> PackedByteArray:
	return var_to_bytes(core.get("_state"))

func _apply_pair(pair: Dictionary, request: String) -> Dictionary:
	var old_core: RefCounted = pair.old
	var new_core: RefCounted = pair.new
	var old_intent: Dictionary = old_core.call("create_authority_intent", request, _original.ACTION_COMPLETE_BATCH, {}) as Dictionary
	var new_intent: Dictionary = new_core.call("create_authority_intent", request, _native.ACTION_COMPLETE_BATCH, {}) as Dictionary
	_check(var_to_bytes(old_intent) == var_to_bytes(new_intent), request + ": full original intent bytes")
	var old_result: Dictionary = old_core.call("apply_intent", old_intent) as Dictionary
	var new_result: Dictionary = new_core.call("apply_intent", new_intent) as Dictionary
	_check(var_to_bytes(old_result) == var_to_bytes(new_result), request + ": full original receipt bytes")
	_check(_state_bytes(old_core) == _state_bytes(new_core), request + ": entire authority bytes unchanged by source-only optimization")
	return {"old_intent": old_intent, "new_intent": new_intent, "result": new_result}

func _compare(pair: Dictionary, viewer: String, request: String, label: String) -> void:
	var old_core: RefCounted = pair.old
	var new_core: RefCounted = pair.new
	var old_before: PackedByteArray = _state_bytes(old_core)
	var new_before: PackedByteArray = _state_bytes(new_core)
	var expected: Dictionary = _oracle(old_core, request)
	var actual: Dictionary = _read(new_core, viewer, request)
	_check(var_to_bytes(actual) == var_to_bytes(expected), label + ": detached row equals original full-authority selected row including typed bytes")
	_check(_state_bytes(old_core) == old_before and _state_bytes(new_core) == new_before, label + ": all reads preserve authority bytes")
	_check(var_to_bytes(old_core.call("core_authority_snapshot")) == var_to_bytes(new_core.call("core_authority_snapshot")), label + ": old full API remains byte-equal")
	_check(var_to_bytes(old_core.call("player_projection", viewer)) == var_to_bytes(new_core.call("player_projection", viewer)), label + ": old full private projection remains byte-equal")

func _median(values: Array[int]) -> int:
	var sorted: Array[int] = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]

func _time_selected(pair: Dictionary, actor: String, request: String) -> void:
	var original_times: Array[int] = []
	var candidate_times: Array[int] = []
	var new_core: RefCounted = pair.new
	for iteration in range(12):
		var begun: int = Time.get_ticks_usec()
		var complete: Dictionary = new_core.call("core_authority_snapshot") as Dictionary
		var expected: Dictionary = (((complete.get("state", {}) as Dictionary).get("receipt_journal", {}) as Dictionary).get(request, {}) as Dictionary).duplicate(true)
		original_times.append(Time.get_ticks_usec() - begun)
		begun = Time.get_ticks_usec()
		var actual: Dictionary = _read(new_core, actor, request)
		candidate_times.append(Time.get_ticks_usec() - begun)
		_check(var_to_bytes(actual) == var_to_bytes(expected), "timed paired same actual Native state row bytes " + str(iteration))
	_timings.append({"actor": actor, "request": request, "iterations": 12,
		"full_export_median_usec": _median(original_times), "selected_getter_median_usec": _median(candidate_times),
		"authority_bytes": _state_bytes(new_core).size(),
		"journal_rows": (new_core.get("_state") as Dictionary).get("receipt_journal", {}).size(),
		"scope": "same actual Native state; full-ready still performed; detached component, not natural Main/FPS"})

func _negative_states(pair: Dictionary, actor: String, request: String) -> void:
	var old_core: RefCounted = pair.old
	var new_core: RefCounted = pair.new
	var original_state: Dictionary = (old_core.get("_state") as Dictionary).duplicate(true)
	for kind: String in ["bad_receipt_type", "extra_object"]:
		var bad: Dictionary = original_state.duplicate(true)
		if kind == "bad_receipt_type":
			((bad.get("receipt_journal", {}) as Dictionary)[request] as Dictionary)["success"] = "not_bool"
		elif kind == "extra_object":
			bad["extra_object"] = RefCounted.new()
		old_core.set("_state", bad.duplicate(true))
		new_core.set("_state", bad.duplicate(true))
		var expected: Dictionary = _oracle(old_core, request)
		var actual: Dictionary = _read(new_core, actor, request)
		_check(expected.is_empty() and actual.is_empty(), kind + ": original full readiness rejects invalid state and getter emits no private row")
		_check(_state_bytes(old_core) == _state_bytes(new_core), kind + ": no negative read state mutation")
	old_core.set("_state", original_state.duplicate(true))
	new_core.set("_state", original_state.duplicate(true))
	_compare(pair, actor, request, "restored original valid state")
	var typed_journal: Dictionary[String, Dictionary] = {}
	for key: Variant in original_state.get("receipt_journal", {}):
		typed_journal[str(key)] = ((original_state.get("receipt_journal", {}) as Dictionary)[key] as Dictionary).duplicate(true)
	var typed_state: Dictionary = original_state.duplicate(true)
	typed_state["receipt_journal"] = typed_journal
	old_core.set("_state", typed_state.duplicate(true))
	new_core.set("_state", typed_state.duplicate(true))
	_compare(pair, actor, request, "typed dictionary journal obeys entire original validator result")
	old_core.set("_state", original_state.duplicate(true))
	new_core.set("_state", original_state.duplicate(true))

func _run() -> void:
	if not _preflight():
		_finish()
		return
	var uninitialized: RefCounted = _native.new() as RefCounted
	_check(_read(uninitialized, "player.fixture.alpha", "uninitialized").is_empty(), "uninitialized core exposes no row")
	var pairs: Array[Dictionary] = []
	for actor: String in ["player.fixture.alpha", "player.fixture.beta"]:
		var old_core: RefCounted = _original.new() as RefCounted
		var new_core: RefCounted = _native.new() as RefCounted
		var old_init: Dictionary = old_core.call("initialize", actor, 900626424) as Dictionary
		var new_init: Dictionary = new_core.call("initialize", actor, 900626424) as Dictionary
		_check(bool(old_init.get("initialized", false)) and bool(new_init.get("initialized", false)), actor + ": independently initialized original and actual Native")
		var pair: Dictionary = {"old": old_core, "new": new_core, "actor": actor}
		pairs.append(pair)
		_compare(pair, actor, "intent.missing", actor + " initial missing receipt")
		var request: String = "intent.dbg.complete." + actor + ".1"
		var applied: Dictionary = _apply_pair(pair, request)
		_check(bool((applied.result as Dictionary).get("success", false)), actor + ": genuine complete-batch receipt was generated by original action")
		_compare(pair, actor, request, actor + " actual complete receipt")
		var before: PackedByteArray = _state_bytes(new_core)
		var row: Dictionary = _read(new_core, actor, request)
		row["success"] = not bool(row.get("success", false))
		(row.get("changed_instance_ids", []) as Array).append("output.only.taint")
		_check(_state_bytes(new_core) == before, actor + ": outward root and nested-array edits are detached")
		_compare(pair, actor, request, actor + " after outward edit")
		var old_duplicate: Dictionary = old_core.call("apply_intent", applied.old_intent) as Dictionary
		var new_duplicate: Dictionary = new_core.call("apply_intent", applied.new_intent) as Dictionary
		_check(var_to_bytes(old_duplicate) == var_to_bytes(new_duplicate), actor + ": duplicate replay receipt and exactonce authority remain original")
		_compare(pair, actor, request, actor + " after duplicate replay")
		var rejected_request: String = "intent.dbg.complete." + actor + ".2"
		var rejected: Dictionary = _apply_pair(pair, rejected_request)
		_check(not bool((rejected.result as Dictionary).get("success", true)), actor + ": existing complete-again-in-maintenance rejection")
		_compare(pair, actor, rejected_request, actor + " typed rejected receipt")
		_check(_read(new_core, actor, "missing").is_empty(), actor + ": unknown request yields no row")
		_check(_read(new_core, "enemy.player", request).is_empty(), actor + ": enemy viewer denied actual private journal row")
		_check(_read(new_core, "", request).is_empty(), actor + ": empty viewer denied")
		_time_selected(pair, actor, request)
		_negative_states(pair, actor, request)
	var alpha: Dictionary = pairs[0]
	var beta: Dictionary = pairs[1]
	_check(_read(beta.new as RefCounted, str(alpha.actor), "intent.dbg.complete." + str(beta.actor) + ".1").is_empty(), "another actual player's private receipt cannot be read with local viewer")
	_finish()

func _finish() -> void:
	var report: Dictionary = {"schema": "V076DBGPrivateReceiptOriginalRowPairV1", "checks": _checks,
		"failures": _failures, "status": "PASS" if _failures.is_empty() else "FAIL",
		"timings": _timings, "natural_gameplay": false, "visual_acceptance": false,
		"owner_bridge_runtime_coverage": "NOT_RUN: exact source bound; separate formal Main/legacy full API regression required",
		"rule_changes": 0}
	var folder: String = OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT")
	if not folder.is_empty():
		DirAccess.make_dir_recursive_absolute(folder)
		var file := FileAccess.open(folder.path_join("dbg-private-receipt-pair.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t", true, true))
	print("V076_DBG_PRIVATE_RECEIPT_PAIR|" + JSON.stringify(report))
	print("V076_DBG_PRIVATE_RECEIPT_PAIR|status=%s|checks=%d|failures=%d" % [report.status, _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)