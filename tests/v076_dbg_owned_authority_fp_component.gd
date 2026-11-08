extends SceneTree

const Native := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Wire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const NATIVE_SHA := "3394A6AA0EFFC798751804C84E632668EBB0C335DA46B9663D2A262682D7B28A"
const OWNER_SHA := "0073F8234F8812840B4D9C9DAADEA7B6615243CD12CEB2A7F17D86E0DBE087ED"
const MARKER := "V076_DBG_OWNED_AUTHORITY_FP_COMPONENT_DONE"
var checks: int = 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []
var samples: Array[Dictionary] = []
var _original_fp: Script
var _original_commodity_session: String = ""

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
	_original_fp = load("res://tests/fixtures/v076_dbg_owned_authority_fp_original.gd") as Script
	_check(_original_fp != null, "complete original classless source fixture loads")
	_check(FileAccess.get_file_as_string("res://tests/fixtures/v076_dbg_owned_authority_fp_original.gd").replace("extends RefCounted\n", "extends RefCounted\nclass_name V07DbgDeckCore\n").sha256_text().to_upper() == "199F1EF61425C73C9C7A8AE76AA5900F278D4FA513E41883626890CD7551CB6B", "complete fixture inverse equals actual 199F before candidate")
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
		_original_commodity_session = str(owned.get("_commodity_install_session_id"))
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
		_original_fingerprint_proof(owned, actor, "initial")
		_fingerprint_samples(strict, owned, actor, "initial")
		var checkpoint_a: Dictionary = strict.call("capture_checkpoint") as Dictionary
		var checkpoint_b: Dictionary = owned.call("capture_checkpoint") as Dictionary
		for index: int in range(96):
			_legal_pair(strict, owned, actor, index)
		_compare(strict, owned, actor, "late_96_actual_transactions")
		_ready_samples(strict, owned, "late_96_actual_transactions")
		_original_fingerprint_proof(owned, actor, "late_96_actual_transactions")
		_fingerprint_samples(strict, owned, actor, "late_96_actual_transactions")
		var rejected_intent_a: Dictionary = strict.call("create_authority_intent", "owned.fp.reject.1", "reserve_card_submission", {"instance_id": "dbg.%s.999999" % actor}) as Dictionary
		var rejected_intent_b: Dictionary = owned.call("create_authority_intent", "owned.fp.reject.1", "reserve_card_submission", {"instance_id": "dbg.%s.999999" % actor}) as Dictionary
		var rejected_a: Dictionary = strict.call("apply_intent", rejected_intent_a) as Dictionary
		var rejected_b: Dictionary = owned.call("apply_intent", rejected_intent_b) as Dictionary
		_check(not bool(rejected_a.get("success", false)) and var_to_bytes(rejected_a) == var_to_bytes(rejected_b), "real domain rejection keeps original complete receipt")
		_check(int(_metrics(owned).get("hash_mutation_depth", -1)) == 0 and var_to_bytes(strict.get("_state")) == var_to_bytes(owned.get("_state")), "real rejected dispatch balances depth and restores full typed authority")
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
		_guarded_busy_probe(owned, actor)
		_actual_compound_fingerprint_proof(owner, owned, actor)
		var protected_before: PackedByteArray = var_to_bytes(owned.get("_state"))
		owned.set("_native_owned_ready_epoch", func(_operation: String, _runtime: Node = null) -> Variant: return true)
		_check(not bool(_metrics(owned).get("enabled", false)) and bool(owned.call("is_ready")), "Object.set cannot install caller readiness result; resets to strict")
		_check(protected_before == var_to_bytes(owned.get("_state")), "factory reset preserves full authority")
		rows.append({"kind": "after_lifecycle", "owned_metrics": _metrics(owned), "strict_metrics": _metrics(strict), "actual_legal_transactions": 96})
		strict = null
	host.free()
	var report: Dictionary = {"schema": "v076.dbg.owned_authority_fingerprint.component.v1", "pass": failures.is_empty(), "checks": checks, "failures": failures, "source_core_sha256": NATIVE_SHA, "source_owner_sha256": OWNER_SHA, "samples": samples, "rows": rows, "scope": "Original entire199F classless fixture static oracle, actual native compound with real free acquisition, actual protected depth probe, original whole DTO parity. Exact Native default strict API paired with same Native actually owned by production Owner; no Main/pixels/clock advancement; legal DBG operations, public detached save/checkpoint APIs. This is component correctness and ready-call timing, not natural FPS acceptance.", "not_covered": ["Military Main no-pixel frame improvement", "Off-main-thread time", "Private state reflection alias mutation within explicit owned lane is intentionally unsupported"]}
	var destination: String = OS.get_environment("V076_DBG_OWNED_AUTHORITY_FP_REPORT_PATH")
	if destination.is_empty():
		destination = "E:/SpaceSyndicateData/development/20261002/dbg-owned-authority-fingerprint-v1/runtime-report.json"
	var file: FileAccess = FileAccess.open(destination, FileAccess.WRITE)
	_check(file != null, "explicit E output writable")
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true) + "\n")
		file.close()
	print(MARKER + " " + JSON.stringify({"pass": failures.is_empty(), "checks": checks, "failures": failures, "samples": samples, "report_path": destination}, "", true))
	quit(0 if failures.is_empty() else 1)

func _original_fingerprint_proof(owned: RefCounted, actor: String, label: String) -> void:
	var before: PackedByteArray = var_to_bytes(owned.get("_state"))
	var current: Dictionary = owned.get("_state") as Dictionary
	var expected_full: String = _original_fp.call("_fingerprint", current) as String
	var expected_core: String = _original_fp.call("_core_fingerprint", current) as String
	for method: String in ["core_authority_snapshot", "capture_checkpoint", "to_save_state"]:
		var dto: Dictionary = owned.call(method) as Dictionary
		if method == "to_save_state" and not (owned.get("_commodity_install_compound_scope") as Dictionary).is_empty():
			_check(dto.is_empty(), label + ": active compound still forbids full Save export")
			continue
		_check(not dto.is_empty() and str(dto.get("state_fingerprint", "")) == expected_full, label + ": entire original fixture full hash via " + method)
		if dto.has("core_fingerprint"):
			_check(str(dto["core_fingerprint"]) == expected_core, label + ": entire original fixture core hash via " + method)
		_check(var_to_bytes(dto.get("state", {})) == before, label + ": typed detached state bytes via " + method)
	var projection: Dictionary = owned.call("player_projection", actor) as Dictionary
	_check(str(projection.get("core_fingerprint", "")) == expected_core and str(projection.get("facts_fingerprint", "")) == str(_original_fp.call("_fingerprint", projection.get("facts", {}))), label + ": original full player facts and core hashes")
	_check(before == var_to_bytes(owned.get("_state")), label + ": all original fingerprint reads preserve typed authority bytes")
	rows.append({"kind": "original_fixture_fingerprint_proof", "label": label, "state_bytes": before.size(), "metrics": _metrics(owned)})

func _fingerprint_samples(strict: RefCounted, owned: RefCounted, actor: String, label: String) -> void:
	var before: PackedByteArray = var_to_bytes(owned.get("_state"))
	_check(var_to_bytes(strict.call("core_authority_snapshot")) == var_to_bytes(owned.call("core_authority_snapshot")), label + ": prime exact complete authority DTO")
	var start_metrics: Dictionary = _metrics(owned)
	var original_samples: Array[int] = []
	var candidate_samples: Array[int] = []
	for iteration: int in range(9):
		var left: Dictionary
		var right: Dictionary
		var started: int = Time.get_ticks_usec()
		if iteration % 2 == 0:
			left = strict.call("core_authority_snapshot") as Dictionary
			original_samples.append(Time.get_ticks_usec() - started)
			started = Time.get_ticks_usec()
			right = owned.call("core_authority_snapshot") as Dictionary
			candidate_samples.append(Time.get_ticks_usec() - started)
		else:
			right = owned.call("core_authority_snapshot") as Dictionary
			candidate_samples.append(Time.get_ticks_usec() - started)
			started = Time.get_ticks_usec()
			left = strict.call("core_authority_snapshot") as Dictionary
			original_samples.append(Time.get_ticks_usec() - started)
		_check(var_to_bytes(left) == var_to_bytes(right), label + ": pair complete authority typed bytes")
	var finish_metrics: Dictionary = _metrics(owned)
	_check(int(finish_metrics.get("core_fp_hits", 0)) - int(start_metrics.get("core_fp_hits", 0)) == 9 and int(finish_metrics.get("state_fp_hits", 0)) - int(start_metrics.get("state_fp_hits", 0)) == 9, label + ": actual nine core/full hash hits")
	_check(int(finish_metrics.get("core_fp_computations", 0)) == int(start_metrics.get("core_fp_computations", 0)) and int(finish_metrics.get("state_fp_computations", 0)) == int(start_metrics.get("state_fp_computations", 0)), label + ": no full/core reserialization in same generation")
	_check(before == var_to_bytes(owned.get("_state")), label + ": hashing never mutates authority")
	original_samples.sort(); candidate_samples.sort()
	rows.append({"kind": "whole_authority_snapshot_pair_timing", "label": label, "original_samples_usec": original_samples, "candidate_samples_usec": candidate_samples, "original_median_usec": original_samples[4], "candidate_median_usec": candidate_samples[4], "before": start_metrics, "after": finish_metrics, "scope": "Component full DTO generation, not natural Main frame timing"})

func _guarded_busy_probe(owned: RefCounted, actor: String) -> void:
	var before: PackedByteArray = var_to_bytes(owned.get("_state"))
	var control: Callable = owned.get("_native_owned_ready_epoch")
	_check(control.is_valid(), "busy control: actual protected factory exists")
	var metrics_before: Dictionary = _metrics(owned)
	control.call("begin_hash_mutation")
	var held: Dictionary = _metrics(owned)
	_original_fingerprint_proof(owned, actor, "component_process_local_busy_control")
	var held_after: Dictionary = _metrics(owned)
	control.call("end_hash_mutation")
	_check(int(held.get("hash_mutation_depth", 0)) == 1 and int(held_after.get("hash_active_fallbacks", 0)) > int(metrics_before.get("hash_active_fallbacks", 0)), "busy control: actual native public hash getters use original formula while protected depth held")
	_check(int(_metrics(owned).get("hash_mutation_depth", -1)) == 0 and before == var_to_bytes(owned.get("_state")), "busy control: explicit process-local test control restores depth and never changes authority")
	rows.append({"kind": "explicit_process_local_busy_control", "authority_mutated": false, "before": metrics_before, "during": held_after, "after": _metrics(owned), "scope": "Direct protected cache process control only; no state/resource/card injection, separate from actual compound operations"})

func _actual_compound_fingerprint_proof(owner: Node, owned: RefCounted, actor: String) -> void:
	var track: RefCounted = owner.get("_track_core") as RefCounted
	_check(bool((owned.call("bind_unified_track_receipt_authority", track) as Dictionary).get("bound", false)), "actual compound: formal recovered DBG rebinds original track")
	var session_origin: String = "actual_original_owner_session"
	if str(owned.get("_commodity_install_session_id")).is_empty():
		# Standard mode has no production commodity-economy session. This isolated
		# component uses the Native public bind API to initialize only its process
		# capability. The following cards/resources still come from real free
		# acquisition; this is not Main/session-genesis acceptance.
		var bind_session: String = _original_commodity_session
		if bind_session.is_empty():
			bind_session = "commodity.session.fp.component.1"
			session_origin = "component_public_native_bind"
		_check(bool((owned.call("commodity_install_bind_session", bind_session) as Dictionary).get("accepted", false)), "actual compound: explicit public Native capability initialization or original recovery")
	var track_view: Dictionary = track.call("player_projection_v1", actor) as Dictionary
	var offers: Array[Dictionary] = []
	for value: Variant in (track_view.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array:
		var row: Dictionary = value as Dictionary
		if row.get("card_kind") == "commodity_card" and bool(row.get("claimable", false)):
			offers.append(row.duplicate(true))
	_check(offers.size() >= 2, "actual compound: fixed standard seed has two legal free commodity offers")
	if offers.size() < 2:
		return
	for index: int in range(2):
		var acquisition: Dictionary = owner.call("acquire_track_item", actor, str(offers[index].get("instance_id", ""))) as Dictionary
		_check(bool(acquisition.get("accepted", false)), "actual compound: real free claim through inherited acquisition port " + str(index))
	var session: String = str(owned.get("_commodity_install_session_id"))
	var view: Dictionary = owned.call("commodity_install_authority_view", session, actor) as Dictionary
	_check(not session.is_empty() and bool(view.get("accepted", false)) and (view.get("cards", []) as Array).size() == 2, "actual compound: formally bound Native capability and exactly two genuine DBG cards")
	if session.is_empty() or not bool(view.get("accepted", false)) or (view.get("cards", []) as Array).size() != 2:
		return
	var plans: Array = []
	for index: int in range(2):
		var card: Dictionary = ((view.get("cards", []) as Array)[index] as Dictionary).duplicate(true)
		plans.append({"operation_id": "commodity.native." + Wire.fingerprint([session, "reserve", "reservation.fp.compound.%d" % index]), "expected_card": card, "transition": {"instance_id": str(card.get("instance_id", "")), "expected_locked": false, "next_locked": true, "remove": false}})
	var scope: String = "scope.fp.compound.1"
	var request: String = "intent.dbg.lock.fp.compound.1"
	var batch: int = int((owned.get("_state") as Dictionary).get("batch_index", 0))
	var checkpoint: Dictionary = owned.call("capture_checkpoint_v1") as Dictionary
	var before: Dictionary = _metrics(owned)
	var started: Dictionary = owned.call("commodity_install_begin_compound", session, scope, plans, request, batch) as Dictionary
	rows.append({"kind": "actual_compound_begin", "session_origin": session_origin, "batch_id": batch, "phase": str((owned.get("_state") as Dictionary).get("phase", "")), "local_queue_state": ((owned.get("_state") as Dictionary).get("local_queue_state", {}) as Dictionary).duplicate(true), "authority_view": view.duplicate(true), "planned_operations": plans.duplicate(true), "started": started.duplicate(true)})
	_check(bool(started.get("accepted", false)), "actual compound: original native capability begins")
	if not bool(started.get("accepted", false)):
		return
	for index: int in range(2):
		var plan: Dictionary = plans[index] as Dictionary
		var result: Dictionary = owned.call("commodity_install_apply_transition", session, plan.get("operation_id"), actor, plan.get("expected_card"), plan.get("transition")) as Dictionary
		_check(bool(result.get("accepted", false)), "actual compound: genuine reserve transition " + str(index))
		_original_fingerprint_proof(owned, actor, "actual_compound_after_reserve_%d" % index)
		_check(int(_metrics(owned).get("hash_mutation_depth", -1)) == 0, "actual compound: transition closes private mutation depth")
	var queue_intent: Dictionary = owned.call("create_authority_intent", request, "lock_local_queue", {"batch_id": batch}) as Dictionary
	var queue_receipt: Dictionary = owned.call("apply_intent", queue_intent) as Dictionary
	_check(bool(queue_receipt.get("success", false)), "actual compound: original final local queue lock commits")
	var ended: Dictionary = owned.call("commodity_install_end_compound", session, scope, true) as Dictionary
	_check(bool(ended.get("accepted", false)), "actual compound: complete exact native receipt chain commits")
	_original_fingerprint_proof(owned, actor, "actual_compound_complete_commit")
	var after: Dictionary = _metrics(owned)
	var readiness_delta: int = int(after.get("readiness_during_hash_mutation", 0)) - int(before.get("readiness_during_hash_mutation", 0))
	var busy_hash_delta: int = int(after.get("hash_active_fallbacks", 0)) - int(before.get("hash_active_fallbacks", 0))
	rows.append({"kind": "actual_compound_busy_branch_observation", "readiness_before": int(before.get("readiness_during_hash_mutation", 0)), "readiness_after": int(after.get("readiness_during_hash_mutation", 0)), "readiness_delta": readiness_delta, "hash_active_fallbacks_before": int(before.get("hash_active_fallbacks", 0)), "hash_active_fallbacks_after": int(after.get("hash_active_fallbacks", 0)), "hash_active_fallbacks_delta": busy_hash_delta, "readiness_branch": "EXERCISED" if readiness_delta > 0 else "NOT_EXERCISED_real_reserve_dispatch_has_no_internal_is_ready", "hash_branch": "EXERCISED" if busy_hash_delta > 0 else "NOT_EXERCISED_real_reserve_dispatch_uses_original_static_hashes", "separate_branch_proof": "explicit_process_local_busy_control", "dispatch_exit_source_review": "all four post-dispatch exits balance begin/end; invalid-result and invalid-postcondition exits are source-reviewed, not forced runtime cases"})
	_check(int(after.get("generation", -1)) > int(before.get("generation", -1)) and int(after.get("invalidations", -1)) > int(before.get("invalidations", -1)), "actual compound: real reserve and queue mutations advance generation and invalidate authority hashes")
	_check(int(after.get("hash_mutation_depth", -1)) == 0, "actual compound: completed reserve and queue dispatch exits balanced")
	var restored: Dictionary = owned.call("rollback_v1", checkpoint) as Dictionary
	_check(bool(restored.get("rolled_back", false)), "actual compound: ordinary checkpoint restores pre-compound cards and queue")
	_original_fingerprint_proof(owned, actor, "actual_compound_after_joint_rollback")
	rows.append({"kind": "actual_native_compound", "session_origin": session_origin, "session_genesis_acceptance": false, "genuine_free_acquisitions": 2, "reserve_transitions": 2, "queue_lock": bool(queue_receipt.get("success", false)), "commit": bool(ended.get("accepted", false)), "before": before, "after": after, "rollback": bool(restored.get("rolled_back", false)), "not_main": true})
