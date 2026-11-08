extends SceneTree

const Native := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const NATIVE_SHA := "199F1EF61425C73C9C7A8AE76AA5900F278D4FA513E41883626890CD7551CB6B"
const OWNER_SHA := "0073F8234F8812840B4D9C9DAADEA7B6615243CD12CEB2A7F17D86E0DBE087ED"
const MARKER := "V076_DBG_OWNED_READY_EPOCH_COMPONENT_DONE"
var checks: int = 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var samples: Array[Dictionary] = []

class DerivedNative extends Native:
	pass

func _init() -> void:
	call_deferred("_run")

func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)

func _metrics(core: RefCounted) -> Dictionary:
	var memo: Callable = core.get("_native_owned_ready_epoch")
	return memo.call("metrics") as Dictionary if memo.is_valid() else {}

func _compare(strict: RefCounted, owned: RefCounted, actor: String, label: String) -> void:
	_check(var_to_bytes(strict.get("_state")) == var_to_bytes(owned.get("_state")), label + ": all authority/RNG/receipt bytes")
	for method: String in ["core_authority_snapshot", "capture_checkpoint", "capture_checkpoint_v1", "to_save_state"]:
		_check(var_to_bytes(strict.call(method)) == var_to_bytes(owned.call(method)), label + ": detached complete " + method)
	_check(var_to_bytes(strict.call("player_projection", actor)) == var_to_bytes(owned.call("player_projection", actor)), label + ": private projection bytes")
	_check((owned.call("player_projection", "outsider") as Dictionary).is_empty(), label + ": foreign viewer has no private facts")

func _ready_samples(strict: RefCounted, owned: RefCounted, label: String) -> void:
	_check(bool(strict.call("is_ready")) and bool(owned.call("is_ready")), label + ": warm original complete readiness")
	var before: PackedByteArray = var_to_bytes(owned.get("_state"))
	var metrics_before: Dictionary = _metrics(owned)
	var a: Array[int] = []
	var b: Array[int] = []
	var policy: Array[int] = []
	for index: int in range(9):
		var started: int = Time.get_ticks_usec()
		if index % 2 == 0:
			_check(bool(strict.call("is_ready")), label + ": strict read")
			a.append(Time.get_ticks_usec() - started)
			started = Time.get_ticks_usec()
			_check(bool(owned.call("is_ready")), label + ": owned read")
			b.append(Time.get_ticks_usec() - started)
		else:
			_check(bool(owned.call("is_ready")), label + ": owned read")
			b.append(Time.get_ticks_usec() - started)
			started = Time.get_ticks_usec()
			_check(bool(strict.call("is_ready")), label + ": strict read")
			a.append(Time.get_ticks_usec() - started)
		started = Time.get_ticks_usec()
		var bytes: PackedByteArray = Native._native_complete_validator_policy_bytes()
		policy.append(Time.get_ticks_usec() - started)
		_check(not bytes.is_empty(), label + ": fresh complete policy eligible")
	a.sort(); b.sort(); policy.sort()
	var after: Dictionary = _metrics(owned)
	_check(int(after.get("cache_hits", 0)) - int(metrics_before.get("cache_hits", 0)) == 9, label + ": actual nine owned epoch hits")
	_check(int(after.get("complete_misses", 0)) == int(metrics_before.get("complete_misses", 0)), label + ": no skipped epoch miss")
	_check(before == var_to_bytes(owned.get("_state")) and before == var_to_bytes(strict.get("_state")), label + ": authority untouched")
	samples.append({"label": label, "journal_entries": (owned.get("_state") as Dictionary).get("receipt_journal", {}).size(), "strict_ready_usec": a, "owned_ready_usec": b, "complete_policy_usec": policy, "strict_median_usec": a[4], "owned_median_usec": b[4], "fresh_policy_median_usec": policy[4], "before": metrics_before, "after": after})

func _legal_pair(strict: RefCounted, owned: RefCounted, actor: String, index: int) -> void:
	var state: Dictionary = strict.get("_state") as Dictionary
	var zone: String = "hand" if index % 2 == 0 else "committed_escrow"
	var card: Dictionary = (state.get(zone, []) as Array)[0] as Dictionary
	var action: String = "reserve_card_submission" if index % 2 == 0 else "release_card_submission"
	var arguments: Dictionary = {"instance_id": str(card.get("instance_id", ""))}
	var request: String = "owned.ready.legal.%d" % index
	var left: Dictionary = strict.call("create_authority_intent", request, action, arguments) as Dictionary
	var right: Dictionary = owned.call("create_authority_intent", request, action, arguments) as Dictionary
	_check(var_to_bytes(left) == var_to_bytes(right), "legal %d complete intent" % index)
	var before: Dictionary = _metrics(owned)
	var receipt_a: Dictionary = strict.call("apply_intent", left) as Dictionary
	var receipt_b: Dictionary = owned.call("apply_intent", right) as Dictionary
	_check(bool(receipt_a.get("success", false)) and var_to_bytes(receipt_a) == var_to_bytes(receipt_b), "legal %d exact complete receipt" % index)
	_check(int(_metrics(owned).get("generation", -1)) > int(before.get("generation", -1)), "legal %d actual mutation increments private generation" % index)
	_check(bool(owned.call("is_ready")) == Native._state_valid(owned.get("_state") as Dictionary), "legal %d fresh complete readiness after mutation" % index)
	var repeated: Dictionary = owned.call("apply_intent", right) as Dictionary
	_check(var_to_bytes(repeated) == var_to_bytes(receipt_b), "legal %d duplicate exact once receipt" % index)
	_check(var_to_bytes(strict.get("_state")) == var_to_bytes(owned.get("_state")), "legal %d authority remains exact after replay" % index)

func _policy_cases(strict: RefCounted, owned: RefCounted) -> void:
	var state: Dictionary = owned.get("_state") as Dictionary
	var before: PackedByteArray = var_to_bytes(state)
	var not_executed: Array[String] = []
	var fields: Array = owned.get("STATE_FIELDS") as Array
	var fields_before: PackedByteArray = var_to_bytes(fields)
	var mutable_required_field_rejected: Variant = null
	_check(bool(owned.call("is_ready")), "policy: warm valid original rule")
	if fields.is_read_only():
		# Actual 415 proved these live arrays are READONLY; do not issue writes
		# that Godot rejects or claim a mutation-rejection test was executed.
		not_executed.append("STATE_FIELDS mutation: actual live Array is read-only")
		_check(fields.size() > 0 and bool(owned.call("is_ready")) == Native._state_valid(state), "policy: actual STATE_FIELDS read-only metadata and original unchanged verdict")
	else:
		var saved: Array = fields.duplicate(true)
		fields.append("fixture.extra.required")
		var applied: bool = fields_before != var_to_bytes(owned.get("STATE_FIELDS"))
		var full: bool = Native._state_valid(state)
		var epoch: bool = bool(owned.call("is_ready"))
		var legacy: bool = bool(strict.call("is_ready"))
		fields.assign(saved)
		_check(applied and not full and epoch == full and legacy == full, "policy: actual mutable STATE_FIELDS change rejects same state in both modes")
		mutable_required_field_rejected = applied and not full and epoch == full and legacy == full
	_check(fields_before == var_to_bytes(owned.get("STATE_FIELDS")) and bool(owned.call("is_ready")) and bool(strict.call("is_ready")), "policy: actual STATE_FIELDS stays byte-identical and valid")
	var constants: Dictionary = (owned.get_script() as Script).get_script_constant_map()
	var tagged: Array = owned.get("TAGGED_INT64_FIELDS") as Array
	var tagged_before: PackedByteArray = var_to_bytes(tagged)
	var empty: Array[Object] = []
	# This separately verifies the unchanged metadata guard on explicit
	# synthetic pure data. It does not pretend the production rule changed.
	_check(not Native._native_receipt_memo_metadata_eligible({"fixture": empty}), "metadata: synthetic empty typed Object container remains ineligible")
	var unsupported_live_metadata_fallback: Variant = null
	if tagged.is_read_only():
		not_executed.append("TAGGED_INT64_FIELDS empty typed Object insertion: actual live Array is read-only")
		_check(not Native._native_complete_validator_policy_bytes().is_empty(), "policy: actual immutable live policy remains fully metadata eligible")
	else:
		var saved: Array = tagged.duplicate(true)
		tagged.append(empty)
		var applied: bool = tagged_before != var_to_bytes(owned.get("TAGGED_INT64_FIELDS"))
		var policy_empty: bool = Native._native_complete_validator_policy_bytes().is_empty()
		var full: bool = Native._state_valid(state)
		var epoch: bool = bool(owned.call("is_ready"))
		tagged.assign(saved)
		_check(applied and policy_empty and epoch == full, "policy: actual mutable empty Object typed insertion falls back to full validator")
		unsupported_live_metadata_fallback = applied and policy_empty and epoch == full
	_check(tagged_before == var_to_bytes(owned.get("TAGGED_INT64_FIELDS")) and before == var_to_bytes(owned.get("_state")) and bool(owned.call("is_ready")), "policy: actual const aliases and authority remain byte-identical")
	rows.append({"kind": "policy_observation", "state_fields_read_only": fields.is_read_only(), "tagged_int64_fields_read_only": tagged.is_read_only(), "mutable_required_field_rejected": mutable_required_field_rejected, "unsupported_live_metadata_fallback": unsupported_live_metadata_fallback, "synthetic_empty_typed_object_ineligible": true, "not_executed": not_executed, "complete_policy_constants_count": constants.size()})

func _run() -> void:
	_check(FileAccess.get_sha256("res://scripts/v07_semantic/v07_dbg_deck_core.gd").to_upper() == NATIVE_SHA, "actual candidate Core complete source")
	_check(FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper() == OWNER_SHA, "actual candidate Owner complete source")
	var host: Node = Node.new()
	root.add_child(host)
	var owner: Node = Owner.new()
	var combat: Node = Combat.new()
	host.add_child(owner); host.add_child(combat)
	_check(bool((owner.call("bind_combat_owner", combat) as Dictionary).get("accepted", false)), "actual production Combat binding")
	var started: Dictionary = owner.call("start_new_game", 4, 900626424, true, false, {"map_seed": 900626424, "region_count": 12, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}) as Dictionary
	_check(bool(started.get("accepted", false)), "actual original Owner genesis succeeds")
	if bool(started.get("accepted", false)) and failures.is_empty():
		var bindings: Dictionary = owner.get("_dbg_by_player") as Dictionary
		var actor: String = str(owner.get("_local_player_id"))
		var owned: RefCounted = bindings.get(actor) as RefCounted
		_check(owned != null and owned.get_script() == Native, "actual exact Native owned instance")
		_check(bool(_metrics(owned).get("enabled", false)), "Owner actually opted this Native instance into closed epoch")
		var original_save: Dictionary = owned.call("to_save_state") as Dictionary
		var strict: RefCounted = Native.new()
		_check(bool((strict.call("apply_save_state", original_save) as Dictionary).get("applied", false)), "baseline same Native imports detached original save using public API")
		_check(bool((strict.call("bind_unified_track_receipt_authority", owner.get("_track_core")) as Dictionary).get("bound", false)), "baseline same original track lineage binding")
		_check(not bool(_metrics(strict).get("enabled", false)), "default public API stays strict exact byte path")
		_check(not bool((strict.call("enable_owner_ready_epoch_v1", owner) as Dictionary).get("enabled", true)), "unowned instance cannot opt in using genuine Owner")
		var unrelated: Node = Node.new()
		_check(not bool((owned.call("enable_owner_ready_epoch_v1", unrelated) as Dictionary).get("enabled", true)), "unknown Owner cannot supply trusted cache result")
		unrelated.free()
		_compare(strict, owned, actor, "initial")
		_ready_samples(strict, owned, "initial")
		var checkpoint_a: Dictionary = strict.call("capture_checkpoint") as Dictionary
		var checkpoint_b: Dictionary = owned.call("capture_checkpoint") as Dictionary
		for index: int in range(96):
			_legal_pair(strict, owned, actor, index)
		_compare(strict, owned, actor, "late_96_actual_transactions")
		_ready_samples(strict, owned, "late_96_actual_transactions")
		_policy_cases(strict, owned)
		var owner_program: Script = owner.get_script() as Script
		var actual_owner_source: String = owner_program.source_code
		var source_before: Dictionary = _metrics(owned)
		owner_program.source_code = actual_owner_source + "\n# fixture.owner-source-only\n"
		var unsupported_owner_verdict: bool = bool(owned.call("is_ready"))
		var source_during: Dictionary = _metrics(owned)
		owner_program.source_code = actual_owner_source
		_check(unsupported_owner_verdict == Native._state_valid(owned.get("_state") as Dictionary) and int(source_during.get("fallbacks", 0)) > int(source_before.get("fallbacks", 0)), "actual Creator source hot change returns original fresh path")
		_check(owner_program.source_code == actual_owner_source and bool(owned.call("is_ready")), "actual Creator source fully restored before later operations")
		var before_rollback: int = int(_metrics(owned).get("generation", -1))
		var restore_a: Dictionary = strict.call("rollback_to_checkpoint", checkpoint_a) as Dictionary
		var restore_b: Dictionary = owned.call("rollback_to_checkpoint", checkpoint_b) as Dictionary
		_check(bool(restore_a.get("rolled_back", false)) and var_to_bytes(restore_a) == var_to_bytes(restore_b), "rollback exact original result")
		_check(int(_metrics(owned).get("generation", -1)) > before_rollback, "rollback invalidates regardless of returning old revision")
		_compare(strict, owned, actor, "restored_checkpoint")
		var bad_save: Dictionary = original_save.duplicate(true)
		(bad_save["state"] as Dictionary)["fixture.extra"] = true
		var bad_a: Dictionary = strict.call("apply_save_state", bad_save) as Dictionary
		var bad_b: Dictionary = owned.call("apply_save_state", bad_save) as Dictionary
		_check(not bool(bad_a.get("applied", false)) and var_to_bytes(bad_a) == var_to_bytes(bad_b), "invalid input/save rejects with original reason")
		var before_import: int = int(_metrics(owned).get("generation", -1))
		var import_a: Dictionary = strict.call("apply_save_state", original_save) as Dictionary
		var import_b: Dictionary = owned.call("apply_save_state", original_save) as Dictionary
		_check(bool(import_a.get("applied", false)) and var_to_bytes(import_a) == var_to_bytes(import_b), "public import exact original result")
		_check(int(_metrics(owned).get("generation", -1)) > before_import, "public import invalidates epoch independent of revision")
		_compare(strict, owned, actor, "restored_public_save")
		var detached: Dictionary = owned.call("capture_checkpoint") as Dictionary
		(detached.get("state", {}) as Dictionary)["fixture.external"] = true
		_check(bool(owned.call("is_ready")), "detached checkpoint edit cannot change owned authority or readiness")
		var reflective_bad: Dictionary = strict.get("_state").duplicate(true)
		reflective_bad["fixture.extra"] = true
		strict.set("_state", reflective_bad)
		_check(not bool(strict.call("is_ready")), "default strict API still rejects reflection state replacement")
		_check(bool((strict.call("apply_save_state", original_save) as Dictionary).get("applied", false)), "default strict authority restores via formal save import")
		var derive: RefCounted = DerivedNative.new()
		_check(bool((derive.call("apply_save_state", original_save) as Dictionary).get("applied", false)), "derived public authority keeps original save validation")
		_check(not bool((derive.call("enable_owner_ready_epoch_v1", owner) as Dictionary).get("enabled", true)) and bool(derive.call("is_ready")), "derived script cannot enable native epoch lane")
		derive = null
		var protected_before: PackedByteArray = var_to_bytes(owned.get("_state"))
		owned.set("_native_owned_ready_epoch", func(_operation: String, _runtime: Node = null) -> Variant: return true)
		_check(not bool(_metrics(owned).get("enabled", false)) and bool(owned.call("is_ready")), "Object.set cannot install caller readiness result; resets to strict")
		_check(protected_before == var_to_bytes(owned.get("_state")), "factory reset preserves full authority")
		rows.append({"kind": "after_lifecycle", "owned_metrics": _metrics(owned), "strict_metrics": _metrics(strict), "actual_legal_transactions": 96})
		strict = null
	host.free()
	var report: Dictionary = {"schema": "v076.dbg.owned_ready_epoch.component.v1", "pass": failures.is_empty(), "checks": checks, "failures": failures, "source_core_sha256": NATIVE_SHA, "source_owner_sha256": OWNER_SHA, "samples": samples, "rows": rows, "scope": "Exact Native default strict API paired with same Native actually owned by production Owner; no Main/pixels/clock advancement; legal DBG operations, public detached save/checkpoint APIs. This is component correctness and ready-call timing, not natural FPS acceptance.", "not_covered": ["Military Main no-pixel frame improvement", "Off-main-thread time", "Compound commodity commit/recovery runtime", "Private state reflection alias mutation within explicit owned lane is intentionally unsupported"]}
	var destination: String = OS.get_environment("V076_DBG_OWNED_READY_EPOCH_REPORT_PATH")
	if destination.is_empty():
		destination = "E:/SpaceSyndicateData/development/20261002/dbg-owned-validation-epoch-v3/runtime-report.json"
	var file: FileAccess = FileAccess.open(destination, FileAccess.WRITE)
	_check(file != null, "explicit E output writable")
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true) + "\n")
		file.close()
	print(MARKER + " " + JSON.stringify({"pass": failures.is_empty(), "checks": checks, "failures": failures, "samples": samples, "report_path": destination}, "", true))
	quit(0 if failures.is_empty() else 1)
