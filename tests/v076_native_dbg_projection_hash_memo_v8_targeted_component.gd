extends SceneTree

const Baseline := preload("res://tests/fixtures/v076_native_dbg_projection_hash_v8_target_reference.gd")
const Candidate := preload("res://tests/fixtures/v076_native_dbg_projection_hash_v8_target_candidate.gd")
const PlainBaseline := preload("res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_reference_a3db.gd")
const PlainCandidate := preload("res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_candidate_71e2.gd")
const SOURCE_BINDINGS := [["res://scripts/v07_semantic/v07_dbg_deck_core.gd", "A3DB1662981B5A354867FD54283A071A498957694B7CDFB9A88E3E83B00C69CC"], ["res://tests/fixtures/v076_native_dbg_projection_hash_v8_target_reference.gd", "147E8D11C897402B02CCB5AB3DAD3DF5B3DC1B8003BA55BCEB3455CA590888DF"], ["res://tests/fixtures/v076_native_dbg_projection_hash_v8_target_candidate.gd", "56B1FBAF19483F1BD6C6EF3B269537FFD3D59DDDCE98FF4602047DB568E14B67"], ["res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_reference_a3db.gd", "0C3D87F600DADC3A4DF410D5C6B7639ADCE854AF22D569E29B6CFCD89075E21B"], ["res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_candidate_71e2.gd", "3A80247ADE7B145D60D584BA08B6F0CB7D556B102866612CBA3E10A66EB26CA4"]]
const REVERSE_BINDINGS := [{"path": "res://tests/fixtures/v076_native_dbg_projection_hash_v8_target_reference.gd", "expected_production_sha": "A3DB1662981B5A354867FD54283A071A498957694B7CDFB9A88E3E83B00C69CC", "replacements": [["\n# TEST ONLY: scalar instrumentation; no authority, Owner, input or memo aliases.\nstatic var _test_hash_metrics: Dictionary = {}\nstatic func _test_hash_reset() -> void:\n\t_test_hash_metrics = {}\nstatic func _test_hash_mark(key: String) -> void:\n\t_test_hash_metrics[key] = int(_test_hash_metrics.get(key, 0)) + 1\nstatic func _test_hash_observe(records_count: int, retained_size: int) -> void:\n\t_test_hash_metrics[\"max_records\"] = maxi(int(_test_hash_metrics.get(\"max_records\", 0)), records_count)\n\t_test_hash_metrics[\"max_payload_bytes\"] = maxi(int(_test_hash_metrics.get(\"max_payload_bytes\", 0)), retained_size)\nstatic func _test_hash_read() -> Dictionary:\n\treturn _test_hash_metrics.duplicate(true)\n", ""], ["static func _core_fingerprint(state: Dictionary) -> String:\n\t_test_hash_mark(\"core_calls\")\n", "static func _core_fingerprint(state: Dictionary) -> String:\n"], ["static func _fingerprint(value: Variant) -> String:\n\t_test_hash_mark(\"fingerprint_calls\")\n", "static func _fingerprint(value: Variant) -> String:\n"], ["\tinclude_legal_targets: bool = false\n) -> Dictionary:\n\t_test_hash_mark(\"facts_calls\")\n", "\tinclude_legal_targets: bool = false\n) -> Dictionary:\n"], ["func _viewer_is_owner(viewer_player_id: String) -> bool:\n\t_test_hash_mark(\"owner_calls\")\n", "func _viewer_is_owner(viewer_player_id: String) -> bool:\n"], ["func is_ready() -> bool:\n\t_test_hash_mark(\"ready_calls\")\n", "func is_ready() -> bool:\n"], ["const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_projection_hash_v8_target_reference.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\""], ["", "class_name V07DbgDeckCore\n"]]}, {"path": "res://tests/fixtures/v076_native_dbg_projection_hash_v8_target_candidate.gd", "expected_production_sha": "71E297CEF1FD43EECE26A6D88D2C550F6A9DE19AC553D911355F3B75A47B0111", "replacements": [["\n# TEST ONLY: scalar instrumentation; no authority, Owner, input or memo aliases.\nstatic var _test_hash_metrics: Dictionary = {}\nstatic func _test_hash_reset() -> void:\n\t_test_hash_metrics = {}\nstatic func _test_hash_mark(key: String) -> void:\n\t_test_hash_metrics[key] = int(_test_hash_metrics.get(key, 0)) + 1\nstatic func _test_hash_observe(records_count: int, retained_size: int) -> void:\n\t_test_hash_metrics[\"max_records\"] = maxi(int(_test_hash_metrics.get(\"max_records\", 0)), records_count)\n\t_test_hash_metrics[\"max_payload_bytes\"] = maxi(int(_test_hash_metrics.get(\"max_payload_bytes\", 0)), retained_size)\nstatic func _test_hash_read() -> Dictionary:\n\treturn _test_hash_metrics.duplicate(true)\n", ""], ["\t\t\tretained_bytes[0] += entry_bytes\n\t\t\t_test_hash_mark(kind + \"_insertions\")\n\t\t\t_test_hash_observe(records.size(), retained_bytes[0])\n", "\t\t\tretained_bytes[0] += entry_bytes\n"], ["\t\t_test_hash_mark(kind + \"_misses\")\n\t\tvar fingerprint: String = _core_fingerprint(value) if kind == \"core\" else _fingerprint(value)\n", "\t\tvar fingerprint: String = _core_fingerprint(value) if kind == \"core\" else _fingerprint(value)\n"], ["\t\tif prior.get(\"typed_bytes\") == exact_bytes:\n\t\t\t_test_hash_mark(kind + \"_hits\")\n\t\t\t_test_hash_observe(records.size(), retained_bytes[0])\n", "\t\tif prior.get(\"typed_bytes\") == exact_bytes:\n"], ["\t\tif not _native_receipt_memo_metadata_eligible(value):\n\t\t\t_test_hash_mark(kind + \"_metadata_fallbacks\")\n", "\t\tif not _native_receipt_memo_metadata_eligible(value):\n"], ["static func _core_fingerprint(state: Dictionary) -> String:\n\t_test_hash_mark(\"core_calls\")\n", "static func _core_fingerprint(state: Dictionary) -> String:\n"], ["static func _fingerprint(value: Variant) -> String:\n\t_test_hash_mark(\"fingerprint_calls\")\n", "static func _fingerprint(value: Variant) -> String:\n"], ["\tinclude_legal_targets: bool = false\n) -> Dictionary:\n\t_test_hash_mark(\"facts_calls\")\n", "\tinclude_legal_targets: bool = false\n) -> Dictionary:\n"], ["func _viewer_is_owner(viewer_player_id: String) -> bool:\n\t_test_hash_mark(\"owner_calls\")\n", "func _viewer_is_owner(viewer_player_id: String) -> bool:\n"], ["func is_ready() -> bool:\n\t_test_hash_mark(\"ready_calls\")\n", "func is_ready() -> bool:\n"], ["const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_projection_hash_v8_target_candidate.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\""], ["", "class_name V07DbgDeckCore\n"]]}, {"path": "res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_reference_a3db.gd", "expected_production_sha": "A3DB1662981B5A354867FD54283A071A498957694B7CDFB9A88E3E83B00C69CC", "replacements": [["const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_reference_a3db.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\""], ["", "class_name V07DbgDeckCore\n"]]}, {"path": "res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_candidate_71e2.gd", "expected_production_sha": "71E297CEF1FD43EECE26A6D88D2C550F6A9DE19AC553D911355F3B75A47B0111", "replacements": [["const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_candidate_71e2.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\""], ["", "class_name V07DbgDeckCore\n"]]}]
const ACTOR := "player.alpha"
const SEED := 900626424
const LIMIT_BYTES := 4 * 1024 * 1024
var _test_checks: int = 0
var _test_failures: Array[String] = []
var _test_rows: Array[Dictionary] = []
var _test_sources: Array[Dictionary] = []

class DerivedBaseline extends Baseline:
	pass
class DerivedCandidate extends Candidate:
	pass

func _init() -> void:
	call_deferred("_test_run")

func _test_run() -> void:
	for binding: Array in SOURCE_BINDINGS:
		var actual: String = FileAccess.get_sha256(str(binding[0])).to_upper()
		var unchanged: bool = actual == str(binding[1])
		_test_sources.append({"path": binding[0], "actual": actual, "expected": binding[1], "unchanged": unchanged})
		_test_expect(unchanged, "source_binding " + str(binding[0]))
	for binding: Dictionary in REVERSE_BINDINGS:
		var source: String = FileAccess.get_file_as_string(str(binding["path"]))
		for replacement: Array in binding["replacements"]:
			if str(replacement[0]).is_empty():
				source = source.replace("extends RefCounted\n", "extends RefCounted\n" + str(replacement[1]))
			else:
				source = source.replace(str(replacement[0]), str(replacement[1]))
		_test_expect(source.sha256_text().to_upper() == str(binding["expected_production_sha"]), "reverse_exact " + str(binding["path"]))
	if _test_failures.is_empty():
		for n: int in [0, 32, 96]:
			_test_history(n)
		_test_weak_owner()
	_test_finish()

func _test_history(n: int) -> void:
	var original: RefCounted = Baseline.new()
	var candidate: RefCounted = Candidate.new()
	var init_o: Dictionary = original.call("initialize", ACTOR, SEED)
	var init_c: Dictionary = candidate.call("initialize", ACTOR, SEED)
	_test_expect(bool(init_o.get("initialized", false)) and var_to_bytes(init_o) == var_to_bytes(init_c), "N%d actual legal initialize" % n)
	if not bool(init_o.get("initialized", false)):
		return
	var state: Dictionary = original.get("_state")
	var card_id: String = str(((state["hand"] as Array)[0] as Dictionary)["instance_id"])
	for index: int in range(n):
		var action: String = "reserve_card_submission" if index % 2 == 0 else "release_card_submission"
		var request: String = "projection.hash.n%d.%d" % [n, index]
		var intent_o: Dictionary = original.call("create_authority_intent", request, action, {"instance_id": card_id})
		var intent_c: Dictionary = candidate.call("create_authority_intent", request, action, {"instance_id": card_id})
		_test_expect(var_to_bytes(intent_o) == var_to_bytes(intent_c), "N%d intent%d bytes" % [n, index])
		var receipt_o: Dictionary = original.call("apply_intent", intent_o)
		var receipt_c: Dictionary = candidate.call("apply_intent", intent_c)
		_test_expect(bool(receipt_o.get("success", false)) and var_to_bytes(receipt_o) == var_to_bytes(receipt_c), "N%d legal receipt%d bytes" % [n, index])
	var authority: PackedByteArray = var_to_bytes(original.get("_state"))
	_test_expect(authority == var_to_bytes(candidate.get("_state")), "N%d complete lawful authority and RNG bytes" % n)
	# Warm existing readiness equally; no player_projection has been called.
	_test_expect(bool(original.call("is_ready")) and bool(candidate.call("is_ready")), "N%d pre-timing readiness" % n)
	candidate.set("_native_player_projection_hash_memo", Callable())
	_test_measure(original, candidate, n, "probe_hash_cold", 1, true, true)
	_test_measure(original, candidate, n, "probe_hash_warm", 16, true, false)
	var plain_o: RefCounted = PlainBaseline.new()
	var plain_c: RefCounted = PlainCandidate.new()
	plain_o.set("_state", (original.get("_state") as Dictionary).duplicate(true))
	plain_c.set("_state", (candidate.get("_state") as Dictionary).duplicate(true))
	_test_expect(bool(plain_o.call("is_ready")) and bool(plain_c.call("is_ready")), "N%d uninstrumented readiness warmed" % n)
	plain_c.set("_native_player_projection_hash_memo", Callable())
	_test_measure(plain_o, plain_c, n, "uninstrumented_hash_cold", 1, false, true)
	_test_measure(plain_o, plain_c, n, "uninstrumented_hash_warm", 16, false, false)
	_test_compare_dtos(original, candidate, "N%d" % n)
	Baseline._test_hash_reset()
	Candidate._test_hash_reset()
	var denied_o: Dictionary = original.call("player_projection", "player.other")
	var denied_c: Dictionary = candidate.call("player_projection", "player.other")
	var om: Dictionary = Baseline._test_hash_read()
	var cm: Dictionary = Candidate._test_hash_read()
	_test_expect(denied_o.is_empty() and denied_c.is_empty(), "N%d unauthorized viewer denied fresh" % n)
	_test_expect(int(om.get("owner_calls", 0)) == 1 and int(cm.get("owner_calls", 0)) == 1 and int(cm.get("ready_calls", 0)) == 1, "N%d denial preserves owner/readiness gates" % n)
	_test_expect(int(cm.get("facts_calls", 0)) == 0 and int(cm.get("core_calls", 0)) == 0, "N%d denial never projects private facts" % n)
	if n == 96:
		_test_alias(original, candidate)
		_test_readonly(original, candidate)
		_test_typed_metadata(original, candidate)
		_test_setter_and_outgoing(original, candidate)
		_test_contexts(original, candidate)
		_test_invalid_privacy(original, candidate)
	_test_compare_dtos(original, candidate, "N%d final" % n)
	_test_expect(authority == var_to_bytes(original.get("_state")) and authority == var_to_bytes(candidate.get("_state")), "N%d all diagnostics restore original authority/RNG bytes" % n)
	var owner_weak: WeakRef = weakref(candidate)
	candidate = null
	_test_expect(owner_weak.get_ref() == null, "N%d memo does not retain Owner" % n)

func _test_measure(original: RefCounted, candidate: RefCounted, n: int, label: String, repetitions: int, probe: bool, cold: bool) -> void:
	var before_o: PackedByteArray = var_to_bytes(original.get("_state"))
	var before_c: PackedByteArray = var_to_bytes(candidate.get("_state"))
	var rng_o: PackedByteArray = _test_rng_bytes(original)
	var rng_c: PackedByteArray = _test_rng_bytes(candidate)
	if probe:
		Baseline._test_hash_reset()
		Candidate._test_hash_reset()
	var dto_o: Dictionary = {}
	var dto_c: Dictionary = {}
	var started: int = Time.get_ticks_usec()
	for index: int in range(repetitions):
		dto_o = original.call("player_projection", ACTOR)
	var original_usec: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for index: int in range(repetitions):
		dto_c = candidate.call("player_projection", ACTOR)
	var candidate_usec: int = Time.get_ticks_usec() - started
	var om: Dictionary = Baseline._test_hash_read() if probe else {}
	var cm: Dictionary = Candidate._test_hash_read() if probe else {}
	_test_expect(not dto_o.is_empty() and var_to_bytes(dto_o) == var_to_bytes(dto_c), "N%d %s complete DTO bytes" % [n, label])
	_test_expect(before_o == before_c and before_o == var_to_bytes(original.get("_state")) and before_c == var_to_bytes(candidate.get("_state")), "N%d %s complete state unchanged" % [n, label])
	_test_expect(rng_o == rng_c and rng_o == _test_rng_bytes(original) and rng_c == _test_rng_bytes(candidate), "N%d %s RNG unchanged" % [n, label])
	if probe:
		for key: String in ["owner_calls", "ready_calls", "facts_calls"]:
			_test_expect(int(om.get(key, 0)) == repetitions and int(cm.get(key, 0)) == repetitions, "N%d %s fresh %s" % [n, label, key])
		_test_expect(int(om.get("core_calls", 0)) == repetitions and int(om.get("fingerprint_calls", 0)) == 2 * repetitions, "N%d %s original two full hashes" % [n, label])
		_test_expect(int(cm.get("core_calls", 0)) == (1 if cold else 0) and int(cm.get("fingerprint_calls", 0)) == (2 if cold else 0), "N%d %s actual hash validator counts" % [n, label])
		_test_expect(int(cm.get("core_hits", 0)) == (0 if cold else repetitions) and int(cm.get("facts_hits", 0)) == (0 if cold else repetitions), "N%d %s two closed tag hits" % [n, label])
		var expected_bytes: int = var_to_bytes(candidate.get("_state")).size() + var_to_bytes(dto_c["facts"]).size() + str(dto_c["core_fingerprint"]).to_utf8_buffer().size() + str(dto_c["facts_fingerprint"]).to_utf8_buffer().size()
		_test_expect(int(cm.get("max_records", 0)) == 2 and int(cm.get("max_payload_bytes", 0)) == expected_bytes and expected_bytes <= LIMIT_BYTES, "N%d %s actual bounded two keys incl both hash Strings" % [n, label])
	_test_rows.append({"n": n, "label": label, "repetitions": repetitions, "timing_scope": "whole_player_projection", "probe": probe, "readiness_pre_warmed": true, "baseline_total_usec": original_usec, "candidate_total_usec": candidate_usec, "baseline_mean_usec": float(original_usec) / repetitions, "candidate_mean_usec": float(candidate_usec) / repetitions, "actual_state_bytes": before_c.size(), "dto_bytes": var_to_bytes(dto_c).size(), "baseline_metrics": om, "candidate_metrics": cm, "state_bytes_equal": before_o == before_c, "RNG_bytes_equal": rng_o == rng_c})

func _test_compare_dtos(original: RefCounted, candidate: RefCounted, label: String) -> void:
	for method: String in ["core_authority_snapshot", "to_save_state", "capture_checkpoint", "capture_checkpoint_v1"]:
		_test_expect(var_to_bytes(original.call(method)) == var_to_bytes(candidate.call(method)), label + " " + method + " complete bytes")
	_test_expect(var_to_bytes(original.call("player_projection", ACTOR)) == var_to_bytes(candidate.call("player_projection", ACTOR)), label + " authorized projection complete bytes")

func _test_first_receipt(core: RefCounted) -> Dictionary:
	var state: Dictionary = core.get("_state")
	var journal: Dictionary = state["receipt_journal"]
	return journal[journal.keys()[0]] as Dictionary

func _test_single_parity(original: RefCounted, candidate: RefCounted, label: String) -> Dictionary:
	_test_expect(bool(original.call("is_ready")) and bool(candidate.call("is_ready")), label + " actual state valid before whole projection")
	Baseline._test_hash_reset()
	Candidate._test_hash_reset()
	var dto_o: Dictionary = original.call("player_projection", ACTOR)
	var dto_c: Dictionary = candidate.call("player_projection", ACTOR)
	var cm: Dictionary = Candidate._test_hash_read()
	_test_expect(not dto_o.is_empty() and var_to_bytes(dto_o) == var_to_bytes(dto_c), label + " entire player_projection parity")
	_test_rows.append({"label": label, "candidate_metrics": cm, "complete_DTO_equal": var_to_bytes(dto_o) == var_to_bytes(dto_c)})
	return cm

func _test_alias(original: RefCounted, candidate: RefCounted) -> void:
	var ro: Dictionary = _test_first_receipt(original)
	var rc: Dictionary = _test_first_receipt(candidate)
	var reason: String = str(ro["reason_code"])
	var seal: String = str(ro["receipt_fingerprint"])
	var revision: int = int((candidate.get("_state") as Dictionary)["revision"])
	ro["reason_code"] = "fixture.projection.alias.valid.changed"
	rc["reason_code"] = ro["reason_code"]
	var changed_seal: String = Baseline._fingerprint_without(ro, "receipt_fingerprint")
	ro["receipt_fingerprint"] = changed_seal
	rc["receipt_fingerprint"] = changed_seal
	var cm: Dictionary = _test_single_parity(original, candidate, "valid_no_revision_journal_alias")
	_test_expect(int(cm.get("core_misses", 0)) == 1 and int(cm.get("facts_hits", 0)) == 1, "full-state key catches excluded journal alias conservatively")
	ro["reason_code"] = reason
	rc["reason_code"] = reason
	ro["receipt_fingerprint"] = seal
	rc["receipt_fingerprint"] = seal
	cm = _test_single_parity(original, candidate, "alias_restore_single_tag_key")
	_test_expect(int(cm.get("core_misses", 0)) == 1 and int(cm.get("facts_hits", 0)) == 1, "restored prior state misses replaced core tag")
	_test_expect(int((candidate.get("_state") as Dictionary)["revision"]) == revision, "alias never changes revision")

func _test_readonly_copy(value: Variant) -> Variant:
	if value is Dictionary:
		var copy: Dictionary = (value as Dictionary).duplicate()
		for key: Variant in copy.keys():
			copy[key] = _test_readonly_copy(copy[key])
		copy.make_read_only()
		return copy
	if value is Array:
		var copy: Array = (value as Array).duplicate()
		for index: int in range(copy.size()):
			copy[index] = _test_readonly_copy(copy[index])
		copy.make_read_only()
		return copy
	return value

func _test_readonly(original: RefCounted, candidate: RefCounted) -> void:
	var saved_o: Dictionary = original.get("_state")
	var saved_c: Dictionary = candidate.get("_state")
	var before: PackedByteArray = var_to_bytes(saved_c)
	var readonly_o: Dictionary = _test_readonly_copy(saved_o)
	var readonly_c: Dictionary = _test_readonly_copy(saved_c)
	original.set("_state", readonly_o)
	candidate.set("_state", readonly_c)
	var readonly_before: PackedByteArray = var_to_bytes(readonly_c)
	var cm: Dictionary = _test_single_parity(original, candidate, "warm_recursive_readonly")
	_test_expect(readonly_c.is_read_only() and (readonly_c["hand"] as Array).is_read_only(), "readonly flags actually present")
	_test_expect(readonly_before == var_to_bytes(candidate.get("_state")) and readonly_before == var_to_bytes(original.get("_state")), "readonly actual input bytes unchanged")
	_test_expect(int(cm.get("core_hits", 0)) == (1 if before == readonly_before else 0), "readonly hit follows exact current serialization")
	original.set("_state", saved_o)
	candidate.set("_state", saved_c)
	_test_single_parity(original, candidate, "readonly_normal_restore")

func _test_typed_metadata(original: RefCounted, candidate: RefCounted) -> void:
	var ro: Dictionary = _test_first_receipt(original)
	var rc: Dictionary = _test_first_receipt(candidate)
	var saved_o: Array = ro["source_definition_ids"]
	var saved_c: Array = rc["source_definition_ids"]
	var unsupported: Array[float] = []
	ro["source_definition_ids"] = unsupported
	rc["source_definition_ids"] = unsupported
	var cm: Dictionary = _test_single_parity(original, candidate, "unsupported_empty_float_array_native_history")
	_test_expect(int(cm.get("core_metadata_fallbacks", 0)) == 1 and int(cm.get("core_hits", 0)) == 0, "fresh typed metadata prevents core key reuse")
	_test_expect(var_to_bytes(original.get("_state")) == var_to_bytes(candidate.get("_state")), "unsupported metadata authority parity")
	ro["source_definition_ids"] = saved_o
	rc["source_definition_ids"] = saved_c
	cm = _test_single_parity(original, candidate, "typed_metadata_restore")
	_test_expect(int(cm.get("core_misses", 0)) == 1, "unsupported core tag cleared before restore")

func _test_setter_and_outgoing(original: RefCounted, candidate: RefCounted) -> void:
	var incoming_calls: Array[int] = [0]
	var spoof: Callable = func(_kind: String, _value: Dictionary) -> String:
		incoming_calls[0] += 1
		return "0000000000000000000000000000000000000000000000000000000000000000"
	for incoming: Callable in [spoof, Callable()]:
		candidate.set("_native_player_projection_hash_memo", incoming)
		var getter: Callable = candidate.get("_native_player_projection_hash_memo")
		_test_expect(getter.is_valid() and getter.get_bound_arguments().is_empty(), "setter rebuilt authentic unbound closure")
		var state: Dictionary = candidate.get("_state")
		_test_expect(str(getter.call("core", state)) == Baseline._core_fingerprint(state), "direct getter returns actual original pure core hash")
		_test_single_parity(original, candidate, "setter_ignored_incoming")
	_test_expect(incoming_calls[0] == 0, "incoming spoof never invoked")
	var pristine: Dictionary = original.call("player_projection", ACTOR)
	var outgoing: Dictionary = candidate.call("player_projection", ACTOR)
	(outgoing["facts"] as Dictionary)["phase"] = "fixture.detached.dto.spoof"
	outgoing["core_fingerprint"] = "spoof"
	_test_expect(var_to_bytes(candidate.call("player_projection", ACTOR)) == var_to_bytes(pristine), "outgoing DTO aliases cannot change next projection")
	_test_expect(var_to_bytes(original.get("_state")) == var_to_bytes(candidate.get("_state")), "outgoing mutation changes no authority/RNG")

func _test_contexts(original: RefCounted, candidate: RefCounted) -> void:
	var derived_o: RefCounted = DerivedBaseline.new()
	var derived_c: RefCounted = DerivedCandidate.new()
	derived_o.set("_state", (original.get("_state") as Dictionary).duplicate(true))
	derived_c.set("_state", (candidate.get("_state") as Dictionary).duplicate(true))
	_test_expect(derived_c.get_script() != candidate.get_script(), "derived Script identity genuinely differs")
	var cm: Dictionary = _test_single_parity(derived_o, derived_c, "derived_original_full_hash_fallback")
	_test_expect(int(cm.get("core_calls", 0)) >= 1 and int(cm.get("core_hits", 0)) == 0 and int(cm.get("facts_hits", 0)) == 0, "derived cannot touch memo records")
	var expected: PackedByteArray = var_to_bytes(original.call("player_projection", ACTOR))
	Candidate._test_hash_reset()
	var thread: Thread = Thread.new()
	var work: Callable = Callable(candidate, "player_projection").bind(ACTOR)
	var error: Error = thread.start(work)
	_test_expect(error == OK, "off-main whole projection starts")
	if error == OK:
		var result: Variant = thread.wait_to_finish()
		cm = Candidate._test_hash_read()
		_test_expect(var_to_bytes(result) == expected, "off-main whole operation original DTO bytes")
		_test_expect(int(cm.get("core_calls", 0)) >= 1 and int(cm.get("core_hits", 0)) == 0 and int(cm.get("facts_hits", 0)) == 0, "off-main full pure hash fallback")
		_test_rows.append({"label": "offmain_whole_player_projection", "candidate_metrics": cm, "complete_DTO_equal": var_to_bytes(result) == expected})
	_test_expect(var_to_bytes(original.get("_state")) == var_to_bytes(candidate.get("_state")), "context fallback preserves authority/RNG")

func _test_invalid_privacy(original: RefCounted, candidate: RefCounted) -> void:
	var ro: Dictionary = _test_first_receipt(original)
	var rc: Dictionary = _test_first_receipt(candidate)
	var reason: String = str(ro["reason_code"])
	ro["reason_code"] = "fixture.unsealed.invalid"
	rc["reason_code"] = ro["reason_code"]
	Candidate._test_hash_reset()
	_test_expect((original.call("player_projection", ACTOR) as Dictionary).is_empty() and (candidate.call("player_projection", ACTOR) as Dictionary).is_empty(), "invalid current authority denied despite warm hash keys")
	_test_expect(int(Candidate._test_hash_read().get("facts_calls", 0)) == 0, "invalid authority does not enter facts")
	ro["reason_code"] = reason
	rc["reason_code"] = reason
	_test_single_parity(original, candidate, "invalid_authority_exact_restore")

func _test_weak_owner() -> void:
	var owner: RefCounted = Candidate.new()
	var initialized: Dictionary = owner.call("initialize", ACTOR, SEED)
	_test_expect(bool(initialized.get("initialized", false)), "WeakRef fixture initializes")
	var sample: Dictionary = {"phase": "fixture.pure.hash"}
	var expected: String = Baseline._fingerprint(sample)
	owner.set("_native_player_projection_hash_memo", Callable())
	var getter: Callable = owner.get("_native_player_projection_hash_memo")
	getter.call("facts", sample)
	var weak: WeakRef = weakref(owner)
	owner = null
	_test_expect(weak.get_ref() == null, "retained getter has no Owner cycle")
	_test_expect(str(getter.call("facts", sample)) == expected, "dead WeakOwner getter uses original pure fallback")

func _test_rng_bytes(core: RefCounted) -> PackedByteArray:
	var state: Dictionary = core.get("_state")
	return var_to_bytes([state.get("starter_rng"), state.get("reshuffle_rng")])

func _test_expect(condition: bool, label: String) -> void:
	_test_checks += 1
	if not condition:
		_test_failures.append(label)
		push_error("V8 targeted: " + label)

func _test_finish() -> void:
	var report: Dictionary = {"schema": "native_dbg.player_projection_hash_memo.v8.targeted.paired.v1", "passed": _test_failures.is_empty(), "checks": _test_checks, "failures": _test_failures, "source_bindings": _test_sources, "rows": _test_rows, "timing_acceptance": "NO_PERFORMANCE_THRESHOLD; probe and uninstrumented whole operations reported separately", "NOT_COVERED": ["actual commodity Catalog/presentation Resource mutation", "production 4 MiB saturation/small-budget macro", "all other unsupported metadata kinds", "natural/visual/production applied performance"]}
	var output: String = OS.get_environment("V076_DBG_PROJECTION_HASH_MEMO_V8_TARGETED_OUTPUT")
	if output.is_empty():
		output = "E:/SpaceSyndicateData/development/20261001/native-dbg-player-projection-hash-memo/v8/targeted-v1/runtime-report.json"
	var file: FileAccess = FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	print("V076_NATIVE_DBG_PROJECTION_HASH_MEMO_V8_TARGETED|" + JSON.stringify(report))
	quit(0 if _test_failures.is_empty() else 1)
