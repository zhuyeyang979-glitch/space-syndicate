extends SceneTree

const Baseline := preload("res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_reference.gd")
const Candidate := preload("res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_candidate.gd")
const Budget1 := preload("res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_budget1.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const SOURCE_BINDINGS := [["res://scripts/v07_semantic/v07_dbg_deck_core.gd", "3EDCA0D3E9C8C8DDC43D57CB5ABEF447CCFCD1A3C4A34A0970E4CABBC3AE7DC1"], ["res://scripts/v07_semantic/v07_unified_card_track_core.gd", "DCEDD52C998C8BB9B3F192BDB7266441731557E16C433207F122D9738C6AD136"], ["res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_reference.gd", "690FDEC12348F6195A31D79058E5050CCE29465DE1C133EB66182DFFDD9871DD"], ["res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_candidate.gd", "B9C1D42EE0CE4DF5447B80485C9645912494C9CA8AE8DD12CDA471B0F4BD4F25"], ["res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_budget1.gd", "DEFFD3DC4D728269A2698273D497F81F6643E8A37ECE5F6EA21E386C913008D4"]]
const REVERSE_BINDINGS := [{"path": "res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_reference.gd", "expected_production_sha": "3EDCA0D3E9C8C8DDC43D57CB5ABEF447CCFCD1A3C4A34A0970E4CABBC3AE7DC1", "replacements": [["\n# TEST ONLY: counters contain no authority, memo bytes, Owner or callbacks.\nstatic var _test_fixture_metrics: Dictionary = {}\n\nstatic func _test_fixture_reset_metrics() -> void:\n\t_test_fixture_metrics = {\"whole_calls\": 0, \"receipt_calls\": 0, \"leaf_hits\": 0, \"leaf_fallbacks\": 0, \"ready_calls\": 0, \"ready_hits\": 0, \"ready_misses\": 0, \"ready_insertions\": 0, \"ready_metadata_fallbacks\": 0, \"ready_budget_fallbacks\": 0, \"ready_context_fallbacks\": 0, \"max_ready_key_bytes\": 0, \"max_ready_keys\": 0, \"trace\": []}\n\nstatic func _test_fixture_mark(key: String) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t_test_fixture_metrics[key] = int(_test_fixture_metrics.get(key, 0)) + 1\n\nstatic func _test_fixture_trace(label: String) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t(_test_fixture_metrics[\"trace\"] as Array).append(label)\n\nstatic func _test_fixture_observe_ready_key(count_bytes: int) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t_test_fixture_metrics[\"max_ready_key_bytes\"] = maxi(int(_test_fixture_metrics[\"max_ready_key_bytes\"]), count_bytes)\n\t_test_fixture_metrics[\"max_ready_keys\"] = maxi(int(_test_fixture_metrics[\"max_ready_keys\"]), 1 if count_bytes > 0 else 0)\n\nstatic func _test_fixture_read_metrics() -> Dictionary:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\treturn _test_fixture_metrics.duplicate(true)\n", ""], ["\t\t\t_test_fixture_mark(\"leaf_fallbacks\")\n\t\t\treturn _receipt_valid(receipt)", "\t\t\treturn _receipt_valid(receipt)"], ["\t\t\t\t_test_fixture_mark(\"leaf_hits\")\n\t\t\t\treturn bool(record.get(\"valid\"))", "\t\t\t\treturn bool(record.get(\"valid\"))"], ["native_context: RefCounted = null\n) -> bool:\n\t_test_fixture_mark(\"whole_calls\")\n", "native_context: RefCounted = null\n) -> bool:\n"], ["static func _receipt_valid(receipt: Dictionary) -> bool:\n\t_test_fixture_mark(\"receipt_calls\")\n", "static func _receipt_valid(receipt: Dictionary) -> bool:\n"], ["func is_ready() -> bool:\n\t_test_fixture_mark(\"ready_calls\")\n\t_test_fixture_trace(\"is_ready\")\n", "func is_ready() -> bool:\n"], ["const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_reference.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\""], ["", "class_name V07DbgDeckCore\n"]]}, {"path": "res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_candidate.gd", "expected_production_sha": "AE6E2DB6EDFC3CF0BD5ECD2B2A33C5216729C3C1D65834B31D754FD79F8118B0", "replacements": [["\n# TEST ONLY: counters contain no authority, memo bytes, Owner or callbacks.\nstatic var _test_fixture_metrics: Dictionary = {}\n\nstatic func _test_fixture_reset_metrics() -> void:\n\t_test_fixture_metrics = {\"whole_calls\": 0, \"receipt_calls\": 0, \"leaf_hits\": 0, \"leaf_fallbacks\": 0, \"ready_calls\": 0, \"ready_hits\": 0, \"ready_misses\": 0, \"ready_insertions\": 0, \"ready_metadata_fallbacks\": 0, \"ready_budget_fallbacks\": 0, \"ready_context_fallbacks\": 0, \"max_ready_key_bytes\": 0, \"max_ready_keys\": 0, \"trace\": []}\n\nstatic func _test_fixture_mark(key: String) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t_test_fixture_metrics[key] = int(_test_fixture_metrics.get(key, 0)) + 1\n\nstatic func _test_fixture_trace(label: String) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t(_test_fixture_metrics[\"trace\"] as Array).append(label)\n\nstatic func _test_fixture_observe_ready_key(count_bytes: int) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t_test_fixture_metrics[\"max_ready_key_bytes\"] = maxi(int(_test_fixture_metrics[\"max_ready_key_bytes\"]), count_bytes)\n\t_test_fixture_metrics[\"max_ready_keys\"] = maxi(int(_test_fixture_metrics[\"max_ready_keys\"]), 1 if count_bytes > 0 else 0)\n\nstatic func _test_fixture_read_metrics() -> Dictionary:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\treturn _test_fixture_metrics.duplicate(true)\n", ""], ["\t\tif valid:\n\t\t\tremembered[0] = current_bytes\n\t\t\t_test_fixture_mark(\"ready_insertions\")\n\t\t\t_test_fixture_observe_ready_key(current_bytes.size())", "\t\tif valid:\n\t\t\tremembered[0] = current_bytes"], ["\t\t_test_fixture_mark(\"ready_misses\")\n\t\t# Clear the previous key before a miss.", "\t\t# Clear the previous key before a miss."], ["\t\tif remembered[0] == current_bytes:\n\t\t\t_test_fixture_mark(\"ready_hits\")\n\t\t\t_test_fixture_observe_ready_key(remembered[0].size())\n\t\t\treturn true", "\t\tif remembered[0] == current_bytes:\n\t\t\treturn true"], ["\t\tif current_bytes.is_empty() or current_bytes.size() > _NATIVE_READY_MEMO_MAX_BYTES:\n\t\t\t_test_fixture_mark(\"ready_budget_fallbacks\")\n", "\t\tif current_bytes.is_empty() or current_bytes.size() > _NATIVE_READY_MEMO_MAX_BYTES:\n"], ["\t\t\t\tor not _native_receipt_memo_metadata_eligible(current_state):\n\t\t\t_test_fixture_mark(\"ready_metadata_fallbacks\")\n\t\t\tremembered[0]", "\t\t\t\tor not _native_receipt_memo_metadata_eligible(current_state):\n\t\t\tremembered[0]"], ["\t\t\t_test_fixture_mark(\"ready_context_fallbacks\")\n\t\t\treturn _state_valid(current_state)", "\t\t\treturn _state_valid(current_state)"], ["\t\t\t_test_fixture_mark(\"leaf_fallbacks\")\n\t\t\treturn _receipt_valid(receipt)", "\t\t\treturn _receipt_valid(receipt)"], ["\t\t\t\t_test_fixture_mark(\"leaf_hits\")\n\t\t\t\treturn bool(record.get(\"valid\"))", "\t\t\t\treturn bool(record.get(\"valid\"))"], ["native_context: RefCounted = null\n) -> bool:\n\t_test_fixture_mark(\"whole_calls\")\n", "native_context: RefCounted = null\n) -> bool:\n"], ["static func _receipt_valid(receipt: Dictionary) -> bool:\n\t_test_fixture_mark(\"receipt_calls\")\n", "static func _receipt_valid(receipt: Dictionary) -> bool:\n"], ["func is_ready() -> bool:\n\t_test_fixture_mark(\"ready_calls\")\n\t_test_fixture_trace(\"is_ready\")\n", "func is_ready() -> bool:\n"], ["const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_candidate.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\""], ["", "class_name V07DbgDeckCore\n"]]}, {"path": "res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_budget1.gd", "expected_production_sha": "AE6E2DB6EDFC3CF0BD5ECD2B2A33C5216729C3C1D65834B31D754FD79F8118B0", "replacements": [["\n# TEST ONLY: counters contain no authority, memo bytes, Owner or callbacks.\nstatic var _test_fixture_metrics: Dictionary = {}\n\nstatic func _test_fixture_reset_metrics() -> void:\n\t_test_fixture_metrics = {\"whole_calls\": 0, \"receipt_calls\": 0, \"leaf_hits\": 0, \"leaf_fallbacks\": 0, \"ready_calls\": 0, \"ready_hits\": 0, \"ready_misses\": 0, \"ready_insertions\": 0, \"ready_metadata_fallbacks\": 0, \"ready_budget_fallbacks\": 0, \"ready_context_fallbacks\": 0, \"max_ready_key_bytes\": 0, \"max_ready_keys\": 0, \"trace\": []}\n\nstatic func _test_fixture_mark(key: String) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t_test_fixture_metrics[key] = int(_test_fixture_metrics.get(key, 0)) + 1\n\nstatic func _test_fixture_trace(label: String) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t(_test_fixture_metrics[\"trace\"] as Array).append(label)\n\nstatic func _test_fixture_observe_ready_key(count_bytes: int) -> void:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\t_test_fixture_metrics[\"max_ready_key_bytes\"] = maxi(int(_test_fixture_metrics[\"max_ready_key_bytes\"]), count_bytes)\n\t_test_fixture_metrics[\"max_ready_keys\"] = maxi(int(_test_fixture_metrics[\"max_ready_keys\"]), 1 if count_bytes > 0 else 0)\n\nstatic func _test_fixture_read_metrics() -> Dictionary:\n\tif _test_fixture_metrics.is_empty():\n\t\t_test_fixture_reset_metrics()\n\treturn _test_fixture_metrics.duplicate(true)\n", ""], ["const _NATIVE_READY_MEMO_MAX_BYTES := 1", "const _NATIVE_READY_MEMO_MAX_BYTES := 4 * 1024 * 1024"], ["\t\tif valid:\n\t\t\tremembered[0] = current_bytes\n\t\t\t_test_fixture_mark(\"ready_insertions\")\n\t\t\t_test_fixture_observe_ready_key(current_bytes.size())", "\t\tif valid:\n\t\t\tremembered[0] = current_bytes"], ["\t\t_test_fixture_mark(\"ready_misses\")\n\t\t# Clear the previous key before a miss.", "\t\t# Clear the previous key before a miss."], ["\t\tif remembered[0] == current_bytes:\n\t\t\t_test_fixture_mark(\"ready_hits\")\n\t\t\t_test_fixture_observe_ready_key(remembered[0].size())\n\t\t\treturn true", "\t\tif remembered[0] == current_bytes:\n\t\t\treturn true"], ["\t\tif current_bytes.is_empty() or current_bytes.size() > _NATIVE_READY_MEMO_MAX_BYTES:\n\t\t\t_test_fixture_mark(\"ready_budget_fallbacks\")\n", "\t\tif current_bytes.is_empty() or current_bytes.size() > _NATIVE_READY_MEMO_MAX_BYTES:\n"], ["\t\t\t\tor not _native_receipt_memo_metadata_eligible(current_state):\n\t\t\t_test_fixture_mark(\"ready_metadata_fallbacks\")\n\t\t\tremembered[0]", "\t\t\t\tor not _native_receipt_memo_metadata_eligible(current_state):\n\t\t\tremembered[0]"], ["\t\t\t_test_fixture_mark(\"ready_context_fallbacks\")\n\t\t\treturn _state_valid(current_state)", "\t\t\treturn _state_valid(current_state)"], ["\t\t\t_test_fixture_mark(\"leaf_fallbacks\")\n\t\t\treturn _receipt_valid(receipt)", "\t\t\treturn _receipt_valid(receipt)"], ["\t\t\t\t_test_fixture_mark(\"leaf_hits\")\n\t\t\t\treturn bool(record.get(\"valid\"))", "\t\t\t\treturn bool(record.get(\"valid\"))"], ["native_context: RefCounted = null\n) -> bool:\n\t_test_fixture_mark(\"whole_calls\")\n", "native_context: RefCounted = null\n) -> bool:\n"], ["static func _receipt_valid(receipt: Dictionary) -> bool:\n\t_test_fixture_mark(\"receipt_calls\")\n", "static func _receipt_valid(receipt: Dictionary) -> bool:\n"], ["func is_ready() -> bool:\n\t_test_fixture_mark(\"ready_calls\")\n\t_test_fixture_trace(\"is_ready\")\n", "func is_ready() -> bool:\n"], ["const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_exact_ready_memo_v6_budget1.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\""], ["", "class_name V07DbgDeckCore\n"]]}]
const ACTOR := "player.alpha"
const ROSTER := [ACTOR, "player.beta", "player.gamma", "player.delta"]
const SEED := 900626424
const READY_PRODUCTION_LIMIT_BYTES := 4 * 1024 * 1024

var _test_checks: int = 0
var _test_failures: Array[String] = []
var _test_rows: Array[Dictionary] = []
var _test_source_bindings: Array[Dictionary] = []

class DerivedReady extends Candidate:
	pass

class DerivedOriginal extends Baseline:
	var _test_ready_count: int = 0
	func is_ready() -> bool:
		_test_ready_count += 1
		return super.is_ready() if _test_ready_count == 1 else false

class DerivedCandidate extends Candidate:
	var _test_ready_count: int = 0
	func is_ready() -> bool:
		_test_ready_count += 1
		return super.is_ready() if _test_ready_count == 1 else false

class CallbackTrack extends TrackCore:
	var _test_victim: RefCounted
	var _test_stage: String = ""
	var _test_mutation: String = ""
	var _test_armed: bool = false
	var _test_fired: int = 0
	var _test_trace_sink: Callable = Callable()
	func core_authority_v1() -> Dictionary:
		var result: Dictionary = super.core_authority_v1()
		_test_callback("descriptor")
		return result
	func ai_observation_v1(actor_id: String) -> Dictionary:
		var result: Dictionary = super.ai_observation_v1(actor_id)
		_test_callback("observation")
		return result
	func _test_callback(stage: String) -> void:
		if _test_trace_sink.is_valid():
			_test_trace_sink.call(stage)
		if not _test_armed or _test_stage != stage or _test_victim == null:
			return
		_test_armed = false
		_test_fired += 1
		var state: Dictionary = _test_victim.get("_state") as Dictionary
		match _test_mutation:
			"replace_state":
				var replacement: Dictionary = state.duplicate(true)
				replacement["batch_index"] = int(replacement["batch_index"]) + 1
				_test_victim.set("_state", replacement)
			"journal_alias":
				var journal: Dictionary = state["receipt_journal"] as Dictionary
				var receipt: Dictionary = journal[journal.keys()[0]] as Dictionary
				receipt["hand_count"] = int(receipt["hand_count"]) + 1
			"mutate_restore":
				var card: Dictionary = (state["hand"] as Array)[0] as Dictionary
				var previous: bool = bool(card["locked"])
				card["locked"] = not previous
				card["locked"] = previous

func _init() -> void:
	call_deferred("_test_run")

func _test_run() -> void:
	for binding: Array in SOURCE_BINDINGS:
		var actual: String = FileAccess.get_sha256(str(binding[0])).to_upper()
		var unchanged: bool = actual == str(binding[1])
		_test_source_bindings.append({"path": binding[0], "actual": actual, "expected": binding[1], "unchanged": unchanged})
		_test_expect(unchanged, "source_binding " + str(binding[0]))
	for binding: Dictionary in REVERSE_BINDINGS:
		var source: String = FileAccess.get_file_as_string(str(binding["path"]))
		for replacement: Array in binding["replacements"]:
			var after: String = str(replacement[0])
			var before: String = str(replacement[1])
			if after.is_empty():
				source = source.replace("extends RefCounted\n", "extends RefCounted\n" + before)
			else:
				source = source.replace(after, before)
		_test_expect(source.sha256_text().to_upper() == str(binding["expected_production_sha"]), "reversed complete production source " + str(binding["path"]))
	if not _test_failures.is_empty():
		_test_finish()
		return
	for n: int in [0, 32, 96]:
		_test_late(n)
	_test_weak_owner()
	_test_derived_dispatch()
	_test_finish()

func _test_late(n: int) -> void:
	Baseline._test_fixture_reset_metrics()
	Candidate._test_fixture_reset_metrics()
	var original: RefCounted = Baseline.new()
	var candidate: RefCounted = Candidate.new()
	var init_o: Dictionary = original.call("initialize", ACTOR, SEED)
	var init_c: Dictionary = candidate.call("initialize", ACTOR, SEED)
	_test_expect(bool(init_o.get("initialized", false)) and var_to_bytes(init_o) == var_to_bytes(init_c), "N%d legal initialize exact receipt" % n)
	var initial: Dictionary = original.get("_state")
	var card_id: String = str(((initial["hand"] as Array)[0] as Dictionary)["instance_id"])
	for index: int in range(n):
		var action: String = "reserve_card_submission" if index % 2 == 0 else "release_card_submission"
		var request: String = "ready.memo.n%d.%d" % [n, index]
		var intent_o: Dictionary = original.call("create_authority_intent", request, action, {"instance_id": card_id})
		var intent_c: Dictionary = candidate.call("create_authority_intent", request, action, {"instance_id": card_id})
		_test_expect(var_to_bytes(intent_o) == var_to_bytes(intent_c), "N%d legal intent%d complete bytes" % [n, index])
		var receipt_o: Dictionary = original.call("apply_intent", intent_o)
		var receipt_c: Dictionary = candidate.call("apply_intent", intent_c)
		_test_expect(bool(receipt_o.get("success", false)) and var_to_bytes(receipt_o) == var_to_bytes(receipt_c), "N%d legal history receipt%d complete bytes" % [n, index])
	_test_expect(var_to_bytes(original.get("_state")) == var_to_bytes(candidate.get("_state")), "N%d legal history raw state/RNG exact bytes" % n)
	_test_rows.append({"n": n, "label": "legal_history", "actual_state_bytes": var_to_bytes(candidate.get("_state")).size(), "baseline_metrics": Baseline._test_fixture_read_metrics(), "candidate_metrics": Candidate._test_fixture_read_metrics()})
	# Reset both protected factories before cold timing; no DTO/readiness calls intervene.
	original.set("_native_receipt_validation_memo", Callable())
	candidate.set("_native_receipt_validation_memo", Callable())
	candidate.set("_native_ready_validation_memo", Callable())
	_test_measure_ready(original, candidate, n, "whole_ready_cold", 1, true, 1, n, 1, n, 0)
	_test_measure_ready(original, candidate, n, "whole_ready_warm", 16, true, 16, 0, 0, 0, 16)
	_test_compare_dtos(original, candidate, "N%d" % n)
	_test_apply_postcondition(original, candidate, n)
	_test_prepare_benchmark((original.get("_state") as Dictionary).duplicate(true), n)
	if n == 96:
		_test_alias(original, candidate, n)
		_test_readonly_and_topology(original, candidate, n)
		_test_unsupported_metadata(original, candidate, n)
		_test_spoof(original, candidate, n)
		_test_context_fallbacks(original, candidate, n)
		_test_external_full_checks(original, candidate, n)
		_test_budget_fallback((original.get("_state") as Dictionary).duplicate(true), n)
		_test_prepare_callbacks((original.get("_state") as Dictionary).duplicate(true), n)
	_test_compare_dtos(original, candidate, "N%d final" % n)
	var owner_weak: WeakRef = weakref(candidate)
	candidate = null
	_test_expect(owner_weak.get_ref() == null, "N%d whole WeakRef closure does not retain Owner" % n)

func _test_measure_ready(original: RefCounted, candidate: RefCounted, n: int, label: String, repetitions: int, expected: bool, old_whole: int, old_leaf: int, new_whole: int, new_leaf: int, new_hits: int) -> void:
	Baseline._test_fixture_reset_metrics()
	Candidate._test_fixture_reset_metrics()
	var before: PackedByteArray = var_to_bytes(original.get("_state"))
	var started: int = Time.get_ticks_usec()
	var result_o: bool = true
	for index: int in range(repetitions):
		var value: bool = bool(original.call("is_ready"))
		result_o = result_o and value == expected
	var original_usec: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var result_c: bool = true
	for index: int in range(repetitions):
		var value: bool = bool(candidate.call("is_ready"))
		result_c = result_c and value == expected
	var candidate_usec: int = Time.get_ticks_usec() - started
	var metrics_o: Dictionary = Baseline._test_fixture_read_metrics()
	var metrics_c: Dictionary = Candidate._test_fixture_read_metrics()
	_test_expect(result_o and result_c, "N%d %s readiness result parity" % [n, label])
	_test_expect(int(metrics_o["whole_calls"]) == old_whole and int(metrics_o["receipt_calls"]) == old_leaf, "N%d %s baseline full validator counts" % [n, label])
	_test_expect(int(metrics_c["whole_calls"]) == new_whole and int(metrics_c["receipt_calls"]) == new_leaf and int(metrics_c["ready_hits"]) == new_hits, "N%d %s candidate full validator and whole hit counts" % [n, label])
	_test_expect(before == var_to_bytes(original.get("_state")) and before == var_to_bytes(candidate.get("_state")), "N%d %s complete authority/RNG untouched" % [n, label])
	_test_expect(int(metrics_c["max_ready_keys"]) <= 1 and int(metrics_c["max_ready_key_bytes"]) <= READY_PRODUCTION_LIMIT_BYTES, "N%d %s observed one key /4MiB upper bound" % [n, label])
	_test_rows.append({"n": n, "label": label, "repetitions": repetitions, "expected_ready": expected, "actual_state_bytes": before.size(), "baseline_usec": original_usec, "candidate_usec": candidate_usec, "baseline_metrics": metrics_o, "candidate_metrics": metrics_c})

func _test_compare_dtos(original: RefCounted, candidate: RefCounted, label: String) -> void:
	for method: String in ["core_authority_snapshot", "to_save_state", "capture_checkpoint", "capture_checkpoint_v1"]:
		_test_expect(var_to_bytes(original.call(method)) == var_to_bytes(candidate.call(method)), label + " " + method + " complete DTO bytes")
	_test_expect(var_to_bytes(original.call("player_projection", ACTOR)) == var_to_bytes(candidate.call("player_projection", ACTOR)), label + " private projection bytes")
	_test_expect(var_to_bytes(original.get("_state")) == var_to_bytes(candidate.get("_state")), label + " complete raw state including Native RNG")

func _test_first_receipt(core: RefCounted) -> Dictionary:
	var state: Dictionary = core.get("_state")
	var ids: Array = state["processed_intent_ids"]
	return (state["receipt_journal"] as Dictionary)[ids[0]] as Dictionary

func _test_apply_postcondition(original: RefCounted, candidate: RefCounted, n: int) -> void:
	# The intent factory does not warm clone readiness. Measure both explicit states.
	for warm: bool in [false, true]:
		var copy_o: RefCounted = Baseline.new()
		var copy_c: RefCounted = Candidate.new()
		copy_o.set("_state", (original.get("_state") as Dictionary).duplicate(true))
		copy_c.set("_state", (candidate.get("_state") as Dictionary).duplicate(true))
		var state: Dictionary = copy_o.get("_state")
		var card_id: String = str(((state["hand"] as Array)[0] as Dictionary)["instance_id"])
		var intent_o: Dictionary = copy_o.call("create_authority_intent", "ready.postcondition.n%d" % n, "reserve_card_submission", {"instance_id": card_id})
		var intent_c: Dictionary = copy_c.call("create_authority_intent", "ready.postcondition.n%d" % n, "reserve_card_submission", {"instance_id": card_id})
		var label: String = "warm" if warm else "cold"
		_test_expect(var_to_bytes(intent_o) == var_to_bytes(intent_c), "N%d %s postcondition legal full intent" % [n, label])
		if warm:
			_test_expect(bool(copy_o.call("is_ready")) and bool(copy_c.call("is_ready")), "N%d explicit independent-clone readiness warmup" % n)
		Baseline._test_fixture_reset_metrics()
		Candidate._test_fixture_reset_metrics()
		var started: int = Time.get_ticks_usec()
		var result_o: Dictionary = copy_o.call("apply_intent", intent_o)
		var elapsed_o: int = Time.get_ticks_usec() - started
		started = Time.get_ticks_usec()
		var result_c: Dictionary = copy_c.call("apply_intent", intent_c)
		var elapsed_c: int = Time.get_ticks_usec() - started
		var metrics_o: Dictionary = Baseline._test_fixture_read_metrics()
		var metrics_c: Dictionary = Candidate._test_fixture_read_metrics()
		_test_expect(bool(result_o.get("success", false)) and var_to_bytes(result_o) == var_to_bytes(result_c), "N%d %s postcondition exact success receipt" % [n, label])
		_test_expect(var_to_bytes(copy_o.get("_state")) == var_to_bytes(copy_c.get("_state")), "N%d %s postcondition exact state/RNG" % [n, label])
		var expected_old_leaf: int = n + 1 if warm else 2 * n + 1
		var expected_new_whole: int = 1 if warm else 2
		var expected_new_leaf: int = 1 if warm else n + 1
		var expected_new_hits: int = 1 if warm else 0
		_test_expect(int(metrics_o["whole_calls"]) == 2 and int(metrics_o["receipt_calls"]) == expected_old_leaf, "N%d %s baseline readiness plus full postcondition" % [n, label])
		_test_expect(int(metrics_c["whole_calls"]) == expected_new_whole and int(metrics_c["receipt_calls"]) == expected_new_leaf and int(metrics_c["ready_hits"]) == expected_new_hits, "N%d %s candidate complete postcondition validator counts" % [n, label])
		_test_rows.append({"n": n, "label": "apply_intent_complete_operation_" + label, "explicit_ready_warmup": warm, "baseline_usec": elapsed_o, "candidate_usec": elapsed_c, "baseline_metrics": metrics_o, "candidate_metrics": metrics_c})
		_test_compare_dtos(copy_o, copy_c, "N%d after complete %s apply" % [n, label])

func _test_alias(original: RefCounted, candidate: RefCounted, n: int) -> void:
	var receipt_o: Dictionary = _test_first_receipt(original)
	var receipt_c: Dictionary = _test_first_receipt(candidate)
	var reason: String = str(receipt_o["reason_code"])
	var seal: String = str(receipt_o["receipt_fingerprint"])
	var revision_before: int = int((candidate.get("_state") as Dictionary)["revision"])
	receipt_o["reason_code"] = "fixture.ready.alias.valid.changed"
	receipt_c["reason_code"] = receipt_o["reason_code"]
	var changed_seal: String = Baseline._fingerprint_without(receipt_o, "receipt_fingerprint")
	receipt_o["receipt_fingerprint"] = changed_seal
	receipt_c["receipt_fingerprint"] = changed_seal
	_test_measure_ready(original, candidate, n, "alias_valid_no_revision_change", 1, true, 1, 1, 1, 1, 0)
	receipt_o["reason_code"] = reason
	receipt_c["reason_code"] = reason
	receipt_o["receipt_fingerprint"] = seal
	receipt_c["receipt_fingerprint"] = seal
	_test_measure_ready(original, candidate, n, "alias_restore_single_key_miss", 1, true, 1, 0, 1, 0, 0)
	receipt_o["reason_code"] = "fixture.ready.alias.invalid.unsealed"
	receipt_c["reason_code"] = receipt_o["reason_code"]
	# Existing leaf memo may retain false; the new whole readiness key never does.
	_test_measure_ready(original, candidate, n, "invalid_twice_true_only_whole_memo", 2, false, 2, 1, 2, 1, 0)
	receipt_o["reason_code"] = reason
	receipt_c["reason_code"] = reason
	_test_measure_ready(original, candidate, n, "invalid_restore_cleared_whole_key", 1, true, 1, 0, 1, 0, 0)
	_test_expect(int((candidate.get("_state") as Dictionary)["revision"]) == revision_before, "alias test keeps original revision")

func _test_readonly_copy(value: Variant) -> Variant:
	if value is Dictionary:
		var result: Dictionary = (value as Dictionary).duplicate()
		for key: Variant in (value as Dictionary).keys():
			result[key] = _test_readonly_copy((value as Dictionary)[key])
		result.make_read_only()
		return result
	if value is Array:
		var result: Array = (value as Array).duplicate()
		for index: int in range(result.size()):
			result[index] = _test_readonly_copy(result[index])
		result.make_read_only()
		return result
	return value

func _test_readonly_and_topology(original: RefCounted, candidate: RefCounted, n: int) -> void:
	# No reset: an already warm whole key must inspect these current containers.
	var saved_o: Dictionary = original.get("_state")
	var saved_c: Dictionary = candidate.get("_state")
	var before: PackedByteArray = var_to_bytes(saved_c)
	var readonly_o: Dictionary = _test_readonly_copy(saved_o)
	var readonly_c: Dictionary = _test_readonly_copy(saved_c)
	original.set("_state", readonly_o)
	candidate.set("_state", readonly_c)
	_test_expect(readonly_c.is_read_only() and (readonly_c["hand"] as Array).is_read_only(), "recursive readonly flags really present")
	var readonly_before: PackedByteArray = var_to_bytes(readonly_c)
	var byte_equal: bool = before == var_to_bytes(readonly_c)
	Baseline._test_fixture_reset_metrics()
	Candidate._test_fixture_reset_metrics()
	var result_o: bool = bool(original.call("is_ready"))
	var result_c: bool = bool(candidate.call("is_ready"))
	_test_expect(result_o and result_o == result_c, "warm readonly complete acceptance parity")
	_test_expect(readonly_c.is_read_only() and readonly_before == var_to_bytes(candidate.get("_state")) and readonly_before == var_to_bytes(original.get("_state")), "readonly flags and actual readonly input bytes preserved")
	_test_expect(int(Candidate._test_fixture_read_metrics()["ready_hits"]) == (1 if byte_equal else 0), "readonly whole-hit follows exact current bytes")
	_test_rows.append({"n": n, "label": "warm_recursive_readonly", "typed_bytes_equal_to_warm": byte_equal, "baseline_ready": result_o, "candidate_ready": result_c, "baseline_metrics": Baseline._test_fixture_read_metrics(), "candidate_metrics": Candidate._test_fixture_read_metrics()})
	original.set("_state", saved_o)
	candidate.set("_state", saved_c)
	_test_expect(bool(original.call("is_ready")) and bool(candidate.call("is_ready")), "normal authority restored after readonly")
	var shared_o: Dictionary = saved_o.duplicate(true)
	var shared_c: Dictionary = saved_c.duplicate(true)
	for state: Dictionary in [shared_o, shared_c]:
		var ids: Array = state["processed_intent_ids"]
		var journal: Dictionary = state["receipt_journal"]
		var empty_shared: Array = []
		(journal[ids[0]] as Dictionary)["source_definition_ids"] = empty_shared
		(journal[ids[1]] as Dictionary)["source_definition_ids"] = empty_shared
		_test_expect(is_same((journal[ids[0]] as Dictionary)["source_definition_ids"], (journal[ids[1]] as Dictionary)["source_definition_ids"]), "shared empty alias topology actually installed")
	original.set("_state", shared_o)
	candidate.set("_state", shared_c)
	byte_equal = before == var_to_bytes(shared_c)
	Baseline._test_fixture_reset_metrics()
	Candidate._test_fixture_reset_metrics()
	result_o = bool(original.call("is_ready"))
	result_c = bool(candidate.call("is_ready"))
	_test_expect(result_o and result_o == result_c, "warm shared-versus-duplicated empty alias topology parity")
	_test_expect(int(Candidate._test_fixture_read_metrics()["ready_hits"]) == (1 if byte_equal else 0), "alias topology follows exact typed bytes")
	_test_rows.append({"n": n, "label": "warm_shared_empty_alias_topology", "typed_bytes_equal_to_warm": byte_equal, "baseline_ready": result_o, "candidate_ready": result_c, "candidate_metrics": Candidate._test_fixture_read_metrics()})
	original.set("_state", saved_o)
	candidate.set("_state", saved_c)

func _test_unsupported_metadata(original: RefCounted, candidate: RefCounted, n: int) -> void:
	var floats: Array[float] = []
	var rids: Array[RID] = []
	var callables: Array[Callable] = []
	var objects: Array[Object] = []
	var names: Array[StringName] = []
	var cases: Array = [["float", floats], ["RID", rids], ["Callable", callables], ["Object", objects], ["StringName", names]]
	var receipt_o: Dictionary = _test_first_receipt(original)
	var receipt_c: Dictionary = _test_first_receipt(candidate)
	var original_array: Array = receipt_o["source_definition_ids"]
	var candidate_array: Array = receipt_c["source_definition_ids"]
	for row: Array in cases:
		receipt_o["source_definition_ids"] = row[1]
		receipt_c["source_definition_ids"] = row[1]
		_test_measure_ready(original, candidate, n, "unsupported_empty_" + str(row[0]), 2, true, 2, 2, 2, 2, 0)
		_test_expect(int(Candidate._test_fixture_read_metrics()["ready_metadata_fallbacks"]) == 2, "unsupported metadata fresh whole gate " + str(row[0]))
	receipt_o["source_definition_ids"] = original_array
	receipt_c["source_definition_ids"] = candidate_array
	_test_measure_ready(original, candidate, n, "metadata_restore_whole_miss", 1, true, 1, 0, 1, 0, 0)

func _test_spoof(original: RefCounted, candidate: RefCounted, n: int) -> void:
	var incoming_calls: Array[int] = [0]
	var always_true: Callable = func() -> bool:
		incoming_calls[0] += 1
		return true
	var always_false: Callable = func() -> bool:
		incoming_calls[0] += 1
		return false
	var cases: Array = [["true", always_true], ["false", always_false], ["empty", Callable()]]
	var receipt_o: Dictionary = _test_first_receipt(original)
	var receipt_c: Dictionary = _test_first_receipt(candidate)
	var reason: String = str(receipt_o["reason_code"])
	for row: Array in cases:
		candidate.set("_native_ready_validation_memo", row[1])
		var authentic: Callable = candidate.get("_native_ready_validation_memo")
		_test_expect(authentic.is_valid() and authentic.get_bound_arguments().is_empty(), "Object.set " + str(row[0]) + " installs closed authentic factory")
		_test_expect(authentic.get_argument_count() == 0, "authentic whole memo exposes zero input arguments")
		Candidate._test_fixture_reset_metrics()
		_test_expect(bool(authentic.call()), "direct zeroarg getter validates actual Owner " + str(row[0]))
		_test_expect(int(Candidate._test_fixture_read_metrics()["whole_calls"]) == 1, "replaced factory cold full validator " + str(row[0]))
		receipt_o["reason_code"] = "fixture.ready.spoof.invalid.unsealed"
		receipt_c["reason_code"] = receipt_o["reason_code"]
		_test_expect(not bool(original.call("is_ready")) and not bool(authentic.call()), "obtained Callable rejects current actual Owner alias " + str(row[0]))
		receipt_o["reason_code"] = reason
		receipt_c["reason_code"] = reason
		_test_expect(bool(authentic.call()), "obtained Callable revalidates restored actual Owner " + str(row[0]))
		_test_rows.append({"n": n, "label": "whole_setter_" + str(row[0]), "candidate_metrics": Candidate._test_fixture_read_metrics(), "incoming_calls": incoming_calls[0]})
	_test_expect(incoming_calls[0] == 0, "setter never executes incoming true/false Callable")

func _test_context_fallbacks(original: RefCounted, candidate: RefCounted, n: int) -> void:
	var derived: RefCounted = DerivedReady.new()
	derived.set("_state", (original.get("_state") as Dictionary).duplicate(true))
	Candidate._test_fixture_reset_metrics()
	_test_expect(bool(derived.call("is_ready")), "derived authority readiness original acceptance")
	var metrics: Dictionary = Candidate._test_fixture_read_metrics()
	_test_expect(int(metrics["whole_calls"]) == 1 and int(metrics["receipt_calls"]) == n and int(metrics["ready_hits"]) == 0, "derived exact Script mismatch full original validators")
	derived.set("_native_ready_validation_memo", Callable())
	var getter: Callable = derived.get("_native_ready_validation_memo")
	Candidate._test_fixture_reset_metrics()
	_test_expect(bool(getter.call()), "direct derived zeroarg getter retains Script gate")
	metrics = Candidate._test_fixture_read_metrics()
	_test_expect(int(metrics["whole_calls"]) == 1 and int(metrics["receipt_calls"]) == n and int(metrics["ready_context_fallbacks"]) == 1, "direct derived getter full fallback")
	_test_rows.append({"n": n, "label": "derived_direct_getter_fallback", "candidate_metrics": metrics})
	for direct: bool in [false, true]:
		Candidate._test_fixture_reset_metrics()
		var worker: Thread = Thread.new()
		var work: Callable = candidate.get("_native_ready_validation_memo") if direct else Callable(candidate, "is_ready")
		var start_error: Error = worker.start(work)
		_test_expect(start_error == OK, "offmain readiness starts")
		if start_error == OK:
			_test_expect(bool(worker.wait_to_finish()), "offmain readiness accepted")
			metrics = Candidate._test_fixture_read_metrics()
			_test_expect(int(metrics["whole_calls"]) == 1 and int(metrics["receipt_calls"]) == n and int(metrics["ready_hits"]) == 0, "offmain full original validators")
			_test_rows.append({"n": n, "label": "offmain_direct_getter" if direct else "offmain_is_ready", "candidate_metrics": metrics})
	_test_expect(var_to_bytes(original.get("_state")) == var_to_bytes(candidate.get("_state")), "offmain fallback preserves complete authority")

func _test_external_full_checks(original: RefCounted, candidate: RefCounted, n: int) -> void:
	var state_copy: Dictionary = (candidate.get("_state") as Dictionary).duplicate(true)
	Candidate._test_fixture_reset_metrics()
	_test_expect(Candidate._state_valid(state_copy), "static full state validator accepts lawful foreign copy")
	var metrics: Dictionary = Candidate._test_fixture_read_metrics()
	_test_expect(int(metrics["whole_calls"]) == 1 and int(metrics["receipt_calls"]) == n, "static validator remains every original receipt leaf")
	Candidate._test_fixture_reset_metrics()
	_test_expect(Candidate._state_valid_with_native_receipt_memo(state_copy, candidate), "foreign state copy with real context accepted")
	metrics = Candidate._test_fixture_read_metrics()
	_test_expect(int(metrics["whole_calls"]) == 1 and int(metrics["receipt_calls"]) == n, "foreign context is_same gate retains full leaf scan")
	var save_o: Dictionary = original.call("to_save_state")
	var save_c: Dictionary = candidate.call("to_save_state")
	Candidate._test_fixture_reset_metrics()
	_test_expect(Candidate.validate_save_state(save_c).is_empty(), "external save static accepted")
	metrics = Candidate._test_fixture_read_metrics()
	_test_expect(int(metrics["whole_calls"]) >= 1 and int(metrics["receipt_calls"]) >= n, "save validation retains complete receipt checks")
	var checkpoint_o: Dictionary = original.call("capture_checkpoint")
	var checkpoint_c: Dictionary = candidate.call("capture_checkpoint")
	Candidate._test_fixture_reset_metrics()
	var result_o: Dictionary = original.call("rollback_to_checkpoint", checkpoint_o)
	var result_c: Dictionary = candidate.call("rollback_to_checkpoint", checkpoint_c)
	metrics = Candidate._test_fixture_read_metrics()
	_test_expect(bool(result_o.get("rolled_back", false)) and var_to_bytes(result_o) == var_to_bytes(result_c), "external rollback accepted exact receipt")
	_test_expect(int(metrics["whole_calls"]) >= 1 and int(metrics["receipt_calls"]) >= n, "rollback validates external state full original leaves")
	var restored_o: RefCounted = Baseline.new()
	var restored_c: RefCounted = Candidate.new()
	Candidate._test_fixture_reset_metrics()
	result_o = restored_o.call("apply_save_state", save_o)
	result_c = restored_c.call("apply_save_state", save_c)
	metrics = Candidate._test_fixture_read_metrics()
	_test_expect(bool(result_o.get("applied", false)) and var_to_bytes(result_o) == var_to_bytes(result_c), "external apply save exact acceptance")
	_test_expect(int(metrics["whole_calls"]) >= 1 and int(metrics["receipt_calls"]) >= n, "apply save retains full original checks")
	_test_compare_dtos(restored_o, restored_c, "external restored copy")
	_test_rows.append({"n": n, "label": "external_static_save_rollback_fullchecks", "last_apply_save_metrics": metrics})

func _test_budget_fallback(state: Dictionary, n: int) -> void:
	var budget: RefCounted = Budget1.new()
	budget.set("_state", state.duplicate(true))
	Budget1._test_fixture_reset_metrics()
	_test_expect(Baseline._state_valid(state) and var_to_bytes(state).size() > 1, "isolated 1B budget has an actually valid oversized input")
	var before: PackedByteArray = var_to_bytes(budget.get("_state"))
	_test_expect(bool(budget.call("is_ready")) and bool(budget.call("is_ready")), "budget fallback preserves original valid acceptance")
	var metrics: Dictionary = Budget1._test_fixture_read_metrics()
	_test_expect(int(metrics["whole_calls"]) == 2 and int(metrics["ready_budget_fallbacks"]) == 2 and int(metrics["ready_hits"]) == 0 and int(metrics["max_ready_keys"]) == 0, "1B isolated budget retains zero whole keys and fullchecks every time")
	_test_expect(before == var_to_bytes(budget.get("_state")), "budget fallback complete state/RNG untouched")
	_test_rows.append({"n": n, "label": "isolated_budget_1B_UNIT", "actual_state_bytes": before.size(), "isolated_budget_bytes": 1, "candidate_metrics": metrics, "NOT_COVERED": "production 4MiB valid-state saturation/overflow"})

func _test_weak_owner() -> void:
	var owner: RefCounted = Candidate.new()
	owner.call("initialize", ACTOR, SEED)
	_test_expect(bool(owner.call("is_ready")), "weak death standalone owner warmed")
	var owner_weak: WeakRef = weakref(owner)
	var retained: Callable = owner.get("_native_ready_validation_memo")
	_test_expect(retained.get_bound_arguments().is_empty() and retained.get_argument_count() == 0, "retained Callable has zero bound/current-state inputs")
	owner = null
	_test_expect(owner_weak.get_ref() == null, "retained actual getter contains no Owner retention cycle")
	_test_expect(not bool(retained.call()), "retained zeroarg Callable returns false after WeakRef death")

func _test_new_track() -> CallbackTrack:
	var track: CallbackTrack = CallbackTrack.new()
	var result: Dictionary = track.start_match(ROSTER, SEED, {
		"balance_profile_id": TrackCore.BALANCE_PROFILE_ID,
		"balance_profile_fingerprint": TrackCore.BALANCE_PROFILE_FINGERPRINT,
		"normal_card_ratio_basis_points": 6000, "commodity_card_ratio_basis_points": 4000,
		"local_visible_slot_count": 20, "match_instance_id": "match.prepare.memo.paired",
	})
	_test_expect(bool(result.get("accepted", false)), "actual current Track starts legally")
	return track

func _test_request_for_track(track: CallbackTrack, label: String) -> Dictionary:
	var observation: Dictionary = track.ai_observation_v1(ACTOR)
	for item_variant: Variant in (observation.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array:
		var item: Dictionary = item_variant as Dictionary
		if item.get("card_kind") != "commodity_card" or not bool(item.get("claimable", false)):
			continue
		var source: Dictionary = track.visible_source_identity_v1(ACTOR, str(item["instance_id"]))
		var authorization: Dictionary = TrackCore.seal_viewer_segment_authorization_v1({
			"schema_version": TrackCore.SCHEMA_VERSION,
			"capability_id": "capability.prepare.memo.%s" % label,
			"authorization_id": "authorization.prepare.memo.%s" % label,
			"authorization_authority_id": "authority.track.reference",
			"authorized_actor_id": ACTOR,
			"authorized_source_identity_id": source.get("source_identity_id"),
			"authorized_source_instance_id": source.get("source_instance_id"),
			"authorized_segment_owner_id": ACTOR,
			"source_track_revision": source.get("source_track_revision"),
			"inventory_authority_id": Baseline.RNG_AUTHORITY_OWNER_ID,
			"cash_authority_id": "authority.none",
		})
		var intent: Dictionary = track.build_visible_acquisition_intent_v1("request.prepare.memo.%s" % label, ACTOR, TrackCore.ACTION_CLAIM_VISIBLE_COMMODITY, source, authorization)
		var prepared: Dictionary = track.prepare_visible_acquisition_v1(intent)
		_test_expect(bool(prepared.get("accepted", false)), "legal actual Track proposal " + label)
		if not bool(prepared.get("accepted", false)):
			return {}
		var proposal: Dictionary = prepared.get("proposal", {}) as Dictionary
		return TrackCore.sealed_copy({
			"schema_version": 2, "interface_id": "v072.unified_track.acquisition_participant_request.v3",
			"ruleset_id": "v0.7.2", "domain_id": "unified_card_track",
			"transaction_id": "transaction.prepare.memo.%s" % label,
			"participant_role": "commodity_slot", "authority_id": Baseline.RNG_AUTHORITY_OWNER_ID,
			"reservation_kind": "destination_capacity", "request_id": proposal["request_id"],
			"actor_id": ACTOR, "action_id": proposal["action_id"],
			"source_identity": (proposal["source_identity"] as Dictionary).duplicate(true),
			"destination_zone": proposal["destination_zone"], "proposal_fingerprint": proposal["proposal_fingerprint"],
		}, "request_fingerprint")
	_test_expect(false, "seed supplies visible legal commodity")
	return {}

func _test_pair(state: Dictionary) -> Dictionary:
	var original: RefCounted = Baseline.new()
	var candidate: RefCounted = Candidate.new()
	original.set("_state", state.duplicate(true))
	candidate.set("_state", state.duplicate(true))
	var track_o: CallbackTrack = _test_new_track()
	var track_c: CallbackTrack = _test_new_track()
	_test_expect(bool(original.call("bind_unified_track_receipt_authority", track_o).get("bound", false)), "reference legally binds actual Track")
	_test_expect(bool(candidate.call("bind_unified_track_receipt_authority", track_c).get("bound", false)), "candidate legally binds actual Track")
	track_o._test_victim = original
	track_c._test_victim = candidate
	track_o._test_trace_sink = func(stage: String) -> void: Baseline._test_fixture_trace(stage)
	track_c._test_trace_sink = func(stage: String) -> void: Candidate._test_fixture_trace(stage)
	return {"original": original, "candidate": candidate, "track_o": track_o, "track_c": track_c}

func _test_cleanup_pair(pair: Dictionary) -> void:
	# Victim and trace Callable are fixture-only references; clear every cycle.
	for name: String in ["track_o", "track_c"]:
		var track: CallbackTrack = pair.get(name) as CallbackTrack
		if track != null:
			track._test_armed = false
			track._test_victim = null
			track._test_trace_sink = Callable()
	for name: String in ["original", "candidate"]:
		var core: RefCounted = pair.get(name) as RefCounted
		if core != null:
			core.call("unbind_unified_track_receipt_authority")
	pair.clear()

func _test_core_bytes(core: RefCounted) -> PackedByteArray:
	return var_to_bytes({"state": core.get("_state"), "reservations": core.get("_commodity_slot_reservations"), "commits": core.get("_commodity_slot_commit_receipts")})

func _test_prepare_benchmark(state: Dictionary, n: int) -> void:
	var pair: Dictionary = _test_pair(state)
	var original: RefCounted = pair["original"]
	var candidate: RefCounted = pair["candidate"]
	var track_o: CallbackTrack = pair["track_o"]
	var track_c: CallbackTrack = pair["track_c"]
	for sample: int in range(3):
		var label: String = "ready.bench.%d.%d" % [n, sample]
		var request_o: Dictionary = _test_request_for_track(track_o, label)
		var request_c: Dictionary = _test_request_for_track(track_c, label)
		_test_expect(var_to_bytes(request_o) == var_to_bytes(request_c), label + " full actual request bytes")
		var before_o: PackedByteArray = _test_core_bytes(original)
		var before_c: PackedByteArray = _test_core_bytes(candidate)
		Baseline._test_fixture_reset_metrics()
		Candidate._test_fixture_reset_metrics()
		var result_o: Dictionary
		var result_c: Dictionary
		var elapsed_o: int
		var elapsed_c: int
		var started: int
		if sample % 2 == 0:
			started = Time.get_ticks_usec()
			result_o = original.call("prepare_acquisition_v1", request_o)
			elapsed_o = Time.get_ticks_usec() - started
			started = Time.get_ticks_usec()
			result_c = candidate.call("prepare_acquisition_v1", request_c)
			elapsed_c = Time.get_ticks_usec() - started
		else:
			started = Time.get_ticks_usec()
			result_c = candidate.call("prepare_acquisition_v1", request_c)
			elapsed_c = Time.get_ticks_usec() - started
			started = Time.get_ticks_usec()
			result_o = original.call("prepare_acquisition_v1", request_o)
			elapsed_o = Time.get_ticks_usec() - started
		var metrics_o: Dictionary = Baseline._test_fixture_read_metrics()
		var metrics_c: Dictionary = Candidate._test_fixture_read_metrics()
		_test_expect(bool(result_o.get("accepted", false)) and var_to_bytes(result_o) == var_to_bytes(result_c), label + " complete prepare operation receipt")
		_test_expect(_test_core_bytes(original) == _test_core_bytes(candidate), label + " complete state/RNG/reservation/commit bytes")
		_test_expect(var_to_bytes(metrics_o["trace"]) == var_to_bytes(metrics_c["trace"]), label + " complete virtual readiness /Track callback order")
		if sample > 0:
			_test_expect(int(metrics_c["whole_calls"]) == 0 and int(metrics_c["ready_hits"]) == 2, label + " warm prepare two authentic whole hits")
		_test_rows.append({"n": n, "label": "complete_prepare", "sample": sample, "warm": sample > 0, "ordering": "original/candidate" if sample % 2 == 0 else "candidate/original", "baseline_usec": elapsed_o, "candidate_usec": elapsed_c, "baseline_metrics": metrics_o, "candidate_metrics": metrics_c})
		var abort_o: Dictionary = original.call("abort_prepared_acquisition_v1", str(result_o.get("reservation_id", "")), "component.retry")
		var abort_c: Dictionary = candidate.call("abort_prepared_acquisition_v1", str(result_c.get("reservation_id", "")), "component.retry")
		_test_expect(var_to_bytes(abort_o) == var_to_bytes(abort_c), label + " original abort receipt parity")
		_test_expect(_test_core_bytes(original) == before_o and _test_core_bytes(candidate) == before_c, label + " abort fully restores reservations and authority")
	_test_cleanup_pair(pair)

func _test_prepare_callbacks(state: Dictionary, n: int) -> void:
	for stage: String in ["descriptor", "observation"]:
		for mutation: String in ["replace_state", "journal_alias", "mutate_restore"]:
			var pair: Dictionary = _test_pair(state)
			var original: RefCounted = pair["original"]
			var candidate: RefCounted = pair["candidate"]
			var track_o: CallbackTrack = pair["track_o"]
			var track_c: CallbackTrack = pair["track_c"]
			var label: String = "ready.mutation.%d.%s.%s" % [n, stage, mutation]
			var request_o: Dictionary = _test_request_for_track(track_o, label)
			var request_c: Dictionary = _test_request_for_track(track_c, label)
			for track: CallbackTrack in [track_o, track_c]:
				track._test_stage = stage
				track._test_mutation = mutation
				track._test_armed = true
			Baseline._test_fixture_reset_metrics()
			Candidate._test_fixture_reset_metrics()
			var result_o: Dictionary = original.call("prepare_acquisition_v1", request_o)
			var result_c: Dictionary = candidate.call("prepare_acquisition_v1", request_c)
			var metrics_o: Dictionary = Baseline._test_fixture_read_metrics()
			var metrics_c: Dictionary = Candidate._test_fixture_read_metrics()
			_test_expect(track_o._test_fired == 1 and track_c._test_fired == 1, label + " real callback fires at original position once")
			_test_expect(var_to_bytes(result_o) == var_to_bytes(result_c) and _test_core_bytes(original) == _test_core_bytes(candidate), label + " original receipt and all authority bytes")
			_test_expect(var_to_bytes(metrics_o["trace"]) == var_to_bytes(metrics_c["trace"]), label + " exact virtual-ready/actual callback order")
			_test_expect(bool(result_o.get("accepted", false)) == (mutation == "mutate_restore"), label + " original whole fingerprint mutation behavior")
			_test_rows.append({"n": n, "label": label, "accepted": result_o.get("accepted"), "reason": result_o.get("reason_code"), "baseline_metrics": metrics_o, "candidate_metrics": metrics_c})
			_test_cleanup_pair(pair)

func _test_derived_dispatch() -> void:
	var original: RefCounted = DerivedOriginal.new()
	var candidate: RefCounted = DerivedCandidate.new()
	original.call("initialize", ACTOR, SEED)
	candidate.call("initialize", ACTOR, SEED)
	var track_o: CallbackTrack = _test_new_track()
	var track_c: CallbackTrack = _test_new_track()
	original.call("bind_unified_track_receipt_authority", track_o)
	candidate.call("bind_unified_track_receipt_authority", track_c)
	var request_o: Dictionary = _test_request_for_track(track_o, "ready.derived")
	var request_c: Dictionary = _test_request_for_track(track_c, "ready.derived")
	var result_o: Dictionary = original.call("prepare_acquisition_v1", request_o)
	var result_c: Dictionary = candidate.call("prepare_acquisition_v1", request_c)
	_test_expect(int(original.get("_test_ready_count")) == 2 and int(candidate.get("_test_ready_count")) == 2, "prepare retains both original virtual ready dispatches")
	_test_expect(var_to_bytes(result_o) == var_to_bytes(result_c) and _test_core_bytes(original) == _test_core_bytes(candidate), "derived second-ready rejection exact result/authority")
	_test_cleanup_pair({"original": original, "candidate": candidate, "track_o": track_o, "track_c": track_c})

func _test_expect(condition: bool, label: String) -> void:
	_test_checks += 1
	if not condition:
		_test_failures.append(label)

func _test_finish() -> void:
	var report: Dictionary = {
		"schema": "native_dbg_exact_ready_memo.v6.targeted.paired.v1",
		"status": "PASS" if _test_failures.is_empty() else "FAIL",
		"checks": _test_checks, "failures": _test_failures,
		"source_binding": _test_source_bindings, "rows": _test_rows,
		"natural_gameplay": false, "production_changed_by_component": false,
		"authority_normalized_by_fixture": false, "pixel_readbacks": 0,
		"ready_production_limit_bytes": READY_PRODUCTION_LIMIT_BYTES,
		"scope": "Detached instrumented full-copy authorities and actual current Track. Complete synchronous operation timings include actual callbacks. Metrics/trace add test overhead; no natural performance or FPS claim.",
		"NOT_COVERED": ["production 4MiB whole memo valid-state saturation/overflow (1B fixture is isolated branch unit)", "receipt 4096-entry /16MiB saturation", "full137 suite (separate parent fixture)", "uninstrumented timings (baseline leaf-hit counter work differs from whole-hit path)", "live Owner/Kernel tick and natural gameplay performance"],
	}
	var report_path: String = OS.get_environment("V076_DBG_READY_MEMO_V6_OUTPUT")
	if report_path.is_empty():
		report_path = "E:/SpaceSyndicateData/development/20261001/native-dbg-exact-ready-memo/v6/targeted-coldwarm-v3/runtime-report.json"
	var file: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
	_test_expect(file != null, "E report file writable")
	report["status"] = "PASS" if _test_failures.is_empty() else "FAIL"
	report["checks"] = _test_checks
	report["failures"] = _test_failures
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true) + "\n")
		file.close()
	print("V076_NATIVE_DBG_EXACT_READY_MEMO_V6_TARGETED|" + JSON.stringify({"status": report["status"], "checks": _test_checks, "failures": _test_failures, "report_path": report_path}))
	quit(0 if _test_failures.is_empty() else 1)
