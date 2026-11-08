extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const CandidateCore := preload("res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_candidate_71e2.gd")
const ReferenceCore := preload("res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_reference_a3db.gd")
const REFERENCE_PATH := "res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_reference_a3db.gd"
const REFERENCE_SHA256 := "0c3d87f600dadc3a4df410d5c6b7639adce854af22d569e29b6cfcd89075e21b"
const ORIGINAL_SHA256 := "a3db1662981b5a354867fd54283a071a498957694b7cdfb9a88e3e83b00c69cc"
const CANDIDATE_FIXTURE_PATH := "res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_candidate_71e2.gd"
const CANDIDATE_PRODUCTION_SHA256 := "71e297cef1fd43eece26a6d88d2c550f6a9de19ac553d911355f3b75a47b0111"
const EXPECTED_CANDIDATE_SHA256 := "3a80247ade7b145d60d584ba08b6f0cb7d556b102866612cba3e10a66eb26ca4"
const NATIVE_PRODUCTION_BEFORE_SHA256 := "a3db1662981b5a354867fd54283a071a498957694b7cdfb9a88e3e83b00c69cc"
const ORIGINAL_DRIVER_PATH := "res://tests/v076_native_dbg_canonical_fast_parity_component.gd"
const ORIGINAL_DRIVER_SHA256 := "d3a6e3d946fe25b83eeed115064733939f7d5ceb0bc4fa6a3f88111da0ca1352"

var _main: Node
var _flow: Node
var _owner: Node
var _kernel: Node
var _checks: int = 0
var _failures: Array[String] = []
var _canonical_rows: Array[Dictionary] = []
var _native_rows: Array[Dictionary] = []
var _faults: Array[Dictionary] = []
var _saved_worker_env: String = ""
var _report: Dictionary = {}
var _native_operation_count: int = 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_saved_worker_env = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	_expect(FileAccess.get_sha256(REFERENCE_PATH).to_lower() == REFERENCE_SHA256, "fixture binds complete production A3DB baseline NativeDBG source")
	var reference_text: String = FileAccess.get_file_as_string(REFERENCE_PATH)
	var restored_text: String = reference_text.replace("const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_reference_a3db.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\"").replace("extends RefCounted\n", "extends RefCounted\nclass_name V07DbgDeckCore\n")
	_expect(restored_text.sha256_text().to_lower() == ORIGINAL_SHA256, "restoring class_name and explicit Script guard relocation reproduces complete A3DB baseline source SHA")
	_expect(FileAccess.get_sha256("res://scripts/v07_semantic/v07_dbg_deck_core.gd").to_lower() == NATIVE_PRODUCTION_BEFORE_SHA256, "V8 player-projection hash full parity executes against frozen production A3DB baseline")
	_expect(FileAccess.get_sha256(ORIGINAL_DRIVER_PATH).to_lower() == ORIGINAL_DRIVER_SHA256, "complete original 137-operation driver source remains frozen")
	_expect(FileAccess.get_sha256(CANDIDATE_FIXTURE_PATH).to_lower() == EXPECTED_CANDIDATE_SHA256, "complete detached V8 player-projection hash candidate fixture source binding")
	var candidate_text: String = FileAccess.get_file_as_string(CANDIDATE_FIXTURE_PATH)
	var candidate_restored: String = candidate_text.replace("const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://tests/fixtures/v076_native_dbg_projection_hash_memo_v8_full_candidate_71e2.gd\"", "const _NATIVE_RECEIPT_MEMO_SCRIPT_PATH := \"res://scripts/v07_semantic/v07_dbg_deck_core.gd\"").replace("extends RefCounted\n", "extends RefCounted\nclass_name V07DbgDeckCore\n")
	_expect(candidate_restored.sha256_text().to_lower() == CANDIDATE_PRODUCTION_SHA256, "only class_name removal and explicit Script identity guard relocation reproduce frozen production candidate")
	if not _failures.is_empty():
		await _finish()
		return
	_report["source_binding"] = _source_binding()
	_test_canonical_values()
	_test_unbound_rejection()
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1")
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	_flow = _main.get_node_or_null("V075RuntimeComposition")
	_expect(_flow != null, "actual Main Flow exists")
	if _flow == null:
		await _finish()
		return
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	_flow.connect("runtime_fault_presented", func(value: Dictionary) -> void: _faults.append(value.duplicate(true)))
	var genesis: Dictionary = _flow.call("submit_intent", _flow.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})) as Dictionary
	_expect(bool(genesis.get("accepted", false)), "ordinary typed eight-player sixteen-region genesis accepted")
	if not bool(genesis.get("accepted", false)):
		_report["genesis_failure_reason"] = str(genesis.get("reason_code", ""))
		await _finish()
		return
	_owner = _flow.get_node_or_null("V075RuntimeOwner")
	_kernel = _flow.get_node_or_null("V076DeterministicKernel")
	_expect(_owner != null and _kernel != null, "actual Owner and Kernel exist")
	if _owner == null or _kernel == null:
		await _finish()
		return
	_expect(int(_kernel.call("current_tick")) == 0 and int(_owner.get("_clock_msec")) == 0, "component begins before any committed tick")
	_expect(not bool(_owner.get("_ai_submission_started")), "actual AI submission has not started")
	var cores: Dictionary = _owner.get("_dbg_by_player") as Dictionary
	var actors: Array = _owner.call("player_ids") as Array
	var inventory_valid: bool = actors.size() == 8 and cores.size() == 8
	for actor: Variant in actors:
		inventory_valid = inventory_valid and cores.get(actor) is RefCounted
	_expect(inventory_valid, "actual Main supplies all eight complete DBG cores")
	if not inventory_valid:
		await _finish()
		return
	var authority_before: PackedByteArray = _authority_bytes()
	for seat: int in range(actors.size()):
		var actor: String = str(actors[seat])
		var other: Variant = actors[1] if seat != 1 else actors[0]
		var foreign_checkpoint: Dictionary = (cores[other] as RefCounted).call("capture_checkpoint") as Dictionary
		_test_actual_native_core(actor, seat, cores[actor] as RefCounted, foreign_checkpoint)
	_expect(_authority_bytes() == authority_before, "all captures and detached fixture operations preserve complete live authority bytes and RNG")
	_expect(int(_kernel.call("current_tick")) == 0 and int(_owner.get("_clock_msec")) == 0, "component commits no tick and advances no Owner clock")
	_expect(not bool(_owner.get("_ai_submission_started")), "component starts no actual AI authority loop")
	_expect(_faults.is_empty(), "actual Main reports no runtime fault")
	_report["actual_actor_count"] = actors.size()
	_report["authority_before_sha256"] = _bytes_sha256(authority_before)
	_report["authority_after_sha256"] = _bytes_sha256(_authority_bytes())
	await _finish()

func _test_canonical_values() -> void:
	var eligible_values: Array = [null, true, false, 0, 1, -1, 9007199254740991, 9007199254740992, 9007199254740993, -9007199254740993, 9223372036854775807, -9223372036854775807 - 1,
		"", "plain", "quote\"slash\\/", "line\nreturn\rtab\tback\bform\f", String.chr(1) + String.chr(31) + String.chr(127), [], {}, [null, true, false, -2, [], {}], {"z": 1, "a": [true, null], "": {"unknown_field": "preserved"}}]
	# Godot String.chr(0) emits a native diagnostic and sanitizes to U+FFFD.
	# Do not construct unsupported NUL strings or claim their byte coverage.
	var replacement: String = String.chr(0xfffd)
	eligible_values.append("prefix" + replacement + "suffix")
	eligible_values.append({replacement: "replacement key", "value": replacement, "controls": "\b\f\n\r\t"})
	var typed_ints: Array[int] = [-9223372036854775807 - 1, -9007199254740993, 0, 9007199254740993, 9223372036854775807]
	var typed_strings: Array[String] = ["typed", "array", String.chr(0x1f680)]
	var typed_dictionary: Dictionary[String, int] = {"z": 9223372036854775807, "a": -9223372036854775807 - 1}
	var typed_empty_ints: Array[int] = []
	eligible_values.append_array([typed_ints, typed_strings, typed_dictionary, typed_empty_ints])
	var shared: Array = [{"shared": [null, 1, true]}]
	eligible_values.append({"z": shared, "a": shared})
	var insertion_a: Dictionary = {"z": 3, "a": 1, "b": 2}
	var insertion_b: Dictionary = {"b": 2, "a": 1, "z": 3}
	_expect(ReferenceCore._canonical(insertion_a) == ReferenceCore._canonical(insertion_b), "original canonical ties ignore dictionary insertion order")
	eligible_values.append([insertion_a, insertion_b, insertion_a.duplicate(true)])
	var bmp: String = String.chr(0xe000)
	var astral: String = String.chr(0x10000)
	var unicode: Dictionary = {astral: "astral", bmp: "BMP", "e" + String.chr(0x301): "decomposed", String.chr(0xe9): "composed", String.chr(0x4e2d): String.chr(0x1f680)}
	var original_unicode: String = ReferenceCore._canonical(unicode)
	_expect(original_unicode.find(JSON.stringify(bmp) + ":") < original_unicode.find(JSON.stringify(astral) + ":"), "original NativeDBG uses native Unicode key order at BMP versus astral boundary")
	eligible_values.append(unicode)
	var readonly: Dictionary = {"readonly": [null, {"a": true, "z": 4}]}
	_make_readonly(readonly)
	eligible_values.append(readonly)
	for index: int in range(eligible_values.size()):
		_compare_canonical("eligible.%d" % index, eligible_values[index], true)
	for index: int in range(64):
		var rows: Array = []
		for row_index: int in range(1 + (index * 17) % 31):
			var row: Dictionary = {}
			for key_index: int in range(1 + (index + row_index * 7) % 9):
				var key: String = "key.%03d" % ((key_index * 13 + index * 11) % 97)
				row[key] = [null, (index + row_index + key_index) % 2 == 0, index * 1009 - row_index * 19, String.chr(0x4e00 + (index + key_index) % 100)]
			rows.append(row)
		_compare_canonical("deterministic.%d" % index, {"unknown": rows, "case": index}, true)
	for size: int in [32, 64, 128, 256]:
		var wide: Dictionary = {}
		for index: int in range(size - 1, -1, -1):
			wide["key.%04d" % index] = [index, null, {"z": -index, "a": String.chr(0x10000 + index)}]
		_compare_canonical("wide.%d" % size, wide, true)
	for depth: int in [1, 8, 32, 64, 65, 70]:
		var nested: Variant = "leaf"
		for index: int in range(depth):
			nested = {"z": nested} if index % 2 == 0 else [nested]
		_compare_canonical("depth.%d" % depth, nested, depth <= 64)
	var typed_names: Array[StringName] = [&"typed", &"name"]
	var empty_names: Array[StringName] = []
	var typed_object_array: Array[RefCounted] = []
	var typed_name_dictionary: Dictionary[StringName, int] = {&"typed": 1}
	var float_dictionary: Dictionary[String, float] = {"one": 1.0, "negative_zero": -0.0}
	var fallback_values: Array = [0.0, -0.0, 1.0, -1.0, 1.25, 1.0e-12, 1.0e20, 9007199254740991.0, 9007199254740992.0, NAN, INF, -INF,
		&"name", typed_names, empty_names, typed_object_array, typed_name_dictionary, float_dictionary, {&"name": [1, null]}, {1: "integer key"}, {"mixed": [true, {"float": 1.25}]}, [1, 1.0, 0, -0.0], Vector2(1, 2), PackedStringArray(["packed"]), RefCounted.new()]
	for index: int in range(fallback_values.size()):
		_compare_canonical("fallback.%d" % index, fallback_values[index], false)
	_compare_canonical("mixed_StringName_keys_values", {"a": 1, &"z": 2, "nested": [&"name", 1.0]}, false)

func _compare_canonical(label: String, value: Variant, expected_eligible: bool) -> void:
	var before: PackedByteArray = var_to_bytes(value)
	var started: int = Time.get_ticks_usec()
	var original: String = ReferenceCore._canonical(value)
	var original_usec: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var candidate: String = CandidateCore._canonical(value)
	var candidate_usec: int = Time.get_ticks_usec() - started
	_expect(original.to_utf8_buffer() == candidate.to_utf8_buffer(), label + " exact complete canonical UTF8 bytes")
	_expect(ReferenceCore._fingerprint(value) == CandidateCore._fingerprint(value), label + " exact native SHA fingerprint")
	_expect(CandidateCore._native_canonical_eligible(value) == expected_eligible, label + " expected native eligibility or original fallback")
	if not expected_eligible:
		_expect(CandidateCore._canonical_original(value).to_utf8_buffer() == original.to_utf8_buffer(), label + " whole original fallback bytes")
	_expect(var_to_bytes(value) == before, label + " original input bytes and typed metadata preserved")
	if value is Dictionary:
		var dictionary: Dictionary = value as Dictionary
		_expect(ReferenceCore._fingerprint_without(dictionary, "unknown_field") == CandidateCore._fingerprint_without(dictionary, "unknown_field"), label + " excluded-field fingerprint parity")
		# NativeDBG has no sealed_copy API. This compares the native production
		# idiom of a detached untyped DTO followed by a new _fingerprint field.
		# Typed int dictionaries cannot accept a String seal field; do not invoke it.
		if not dictionary.is_typed() and not dictionary.is_read_only():
			var old_sealed: Dictionary = dictionary.duplicate(true)
			var new_sealed: Dictionary = dictionary.duplicate(true)
			old_sealed["parity_fingerprint"] = ReferenceCore._fingerprint(dictionary)
			new_sealed["parity_fingerprint"] = CandidateCore._fingerprint(dictionary)
			_expect(var_to_bytes(old_sealed) == var_to_bytes(new_sealed), label + " complete detached seal-idiom DTO bytes")
	_canonical_rows.append({"case": label, "eligible": expected_eligible, "canonical_sha256": original.sha256_text(), "input_variant_bytes": before.size(), "original_usec": original_usec, "candidate_usec": candidate_usec})

func _make_readonly(value: Variant) -> void:
	if value is Array:
		for child: Variant in value as Array:
			_make_readonly(child)
		(value as Array).make_read_only()
	elif value is Dictionary:
		for child: Variant in (value as Dictionary).values():
			_make_readonly(child)
		(value as Dictionary).make_read_only()

func _test_unbound_rejection() -> void:
	var original: RefCounted = ReferenceCore.new()
	var candidate: RefCounted = CandidateCore.new()
	var intent: Dictionary = original.call("create_intent", "dbg.parity.unbound", "player.1", "play_card", {"instance_id": "card.1"}) as Dictionary
	var old_result: Dictionary = original.call("apply_intent", intent.duplicate(true)) as Dictionary
	var new_result: Dictionary = candidate.call("apply_intent", intent.duplicate(true)) as Dictionary
	_expect(var_to_bytes(old_result) == var_to_bytes(new_result) and str(old_result.get("reason_code", "")) == "core_not_initialized", "unbound core full rejection receipt matches original")

func _test_actual_native_core(actor: String, seat: int, live: RefCounted, foreign_checkpoint: Dictionary) -> void:
	var initial_failure_count: int = _failures.size()
	var save: Dictionary = live.call("to_save_state") as Dictionary
	var live_checkpoint: Dictionary = live.call("capture_checkpoint") as Dictionary
	var original: RefCounted = ReferenceCore.new()
	var candidate: RefCounted = CandidateCore.new()
	var old_restore: Dictionary = original.call("apply_save_state", save.duplicate(true)) as Dictionary
	var new_restore: Dictionary = candidate.call("apply_save_state", save.duplicate(true)) as Dictionary
	_expect(var_to_bytes(old_restore) == var_to_bytes(new_restore) and bool(old_restore.get("applied", false)), "seat%d actual complete save imports identically into detached native fixtures" % seat)
	if not bool(old_restore.get("applied", false)) or not bool(new_restore.get("applied", false)):
		return
	_expect(var_to_bytes(original.call("capture_checkpoint")) == var_to_bytes(live_checkpoint), "seat%d original fixture restores exact complete actual checkpoint" % seat)
	_compare_core_dtos(original, candidate, "seat%d.restored" % seat)
	_compare_canonical("actual.seat%d.full_save" % seat, save, true)
	_compare_canonical("actual.seat%d.full_checkpoint" % seat, live_checkpoint, true)
	var state: Dictionary = save.get("state", {}) as Dictionary
	_expect(str(state.get("phase", "")) == "batch_active" and not bool((state.get("local_queue_state", {}) as Dictionary).get("locked", true)), "seat%d actual native genesis is an unlocked active batch" % seat)
	var hand: Array = state.get("hand", []) as Array
	_expect(not hand.is_empty(), "seat%d actual hand has a legal native card" % seat)
	if hand.is_empty():
		return
	var id: String = str((hand[0] as Dictionary).get("instance_id", ""))
	_test_bad_checkpoint_and_save(original, candidate, live_checkpoint, foreign_checkpoint, seat)
	_test_bad_intents(original, candidate, actor, id, seat)
	_apply_pair(original, candidate, actor, "seat%d.reserve" % seat, "reserve_card_submission", {"instance_id": id}, "authority", "card_reserved_in_committed_escrow", true)
	_apply_pair(original, candidate, actor, "seat%d.release" % seat, "release_card_submission", {"instance_id": id}, "authority", "card_released_from_escrow_to_hand", true)
	var reserve: Dictionary = _apply_pair(original, candidate, actor, "seat%d.reserve_again" % seat, "reserve_card_submission", {"instance_id": id}, "authority", "card_reserved_in_committed_escrow", true)
	var prior: PackedByteArray = _core_bytes(original)
	var old_replay: Dictionary = original.call("apply_intent", reserve["intent"]) as Dictionary
	var new_replay: Dictionary = candidate.call("apply_intent", reserve["intent"]) as Dictionary
	_expect(var_to_bytes(old_replay) == var_to_bytes(new_replay) and var_to_bytes(old_replay) == var_to_bytes(reserve["receipt"]), "seat%d saved journal replay returns exact original receipt" % seat)
	_expect(_core_bytes(original) == prior and _core_bytes(candidate) == prior, "seat%d replay preserves all native authority including RNG" % seat)
	var collision: Dictionary = (reserve["intent"] as Dictionary).duplicate(true)
	collision["actor_player_id"] = "foreign.actor"
	collision["arguments"] = {"instance_id": "missing.card"}
	_resign_original(collision)
	_reject_intent(original, candidate, collision, "seat%d.collision_before_actor" % seat, "request_id_collision")
	_apply_pair(original, candidate, actor, "seat%d.lock" % seat, "lock_local_queue", {"batch_id": int(state.get("batch_index", 1))}, "authority", "local_queue_locked", true)
	_apply_pair(original, candidate, actor, "seat%d.play" % seat, "play_card", {"instance_id": id}, "player_explicit", "card_resolved_from_escrow_to_discard", true)
	_apply_pair(original, candidate, actor, "seat%d.complete" % seat, "complete_batch", {}, "authority", "batch_complete_hand_refilled", true)
	var journal_checkpoint: Dictionary = original.call("capture_checkpoint") as Dictionary
	_compare_core_dtos(original, candidate, "seat%d.after_journal" % seat)
	_expect((journal_checkpoint.get("state", {}) as Dictionary).get("receipt_journal", {}).size() >= 6, "seat%d checkpoint preserves complete successful receipt journal" % seat)
	var old_rollback: Dictionary = original.call("rollback_to_checkpoint", live_checkpoint.duplicate(true)) as Dictionary
	var new_rollback: Dictionary = candidate.call("rollback_to_checkpoint", live_checkpoint.duplicate(true)) as Dictionary
	_expect(var_to_bytes(old_rollback) == var_to_bytes(new_rollback) and bool(old_rollback.get("rolled_back", false)), "seat%d complete actual checkpoint rollback results match" % seat)
	_compare_core_dtos(original, candidate, "seat%d.rollback_to_actual" % seat)
	old_rollback = original.call("rollback_to_checkpoint", journal_checkpoint.duplicate(true)) as Dictionary
	new_rollback = candidate.call("rollback_to_checkpoint", journal_checkpoint.duplicate(true)) as Dictionary
	_expect(var_to_bytes(old_rollback) == var_to_bytes(new_rollback) and bool(old_rollback.get("rolled_back", false)), "seat%d journal-bearing checkpoint rollback results match" % seat)
	_compare_core_dtos(original, candidate, "seat%d.rollback_to_journal" % seat)
	if seat == 0:
		_test_legal_reshuffle(original, candidate, actor, live_checkpoint)
	_native_rows.append({"seat": seat, "actual_full_save_sha256": _bytes_sha256(var_to_bytes(save)), "actual_full_checkpoint_sha256": _bytes_sha256(var_to_bytes(live_checkpoint)), "journal_checkpoint_sha256": _bytes_sha256(var_to_bytes(journal_checkpoint)), "complete_native_api_byte_parity": _failures.size() == initial_failure_count})

func _test_bad_checkpoint_and_save(original: RefCounted, candidate: RefCounted, checkpoint: Dictionary, foreign: Dictionary, seat: int) -> void:
	var cases: Array[Dictionary] = []
	var malformed: Dictionary = checkpoint.duplicate(true)
	malformed["unknown_field"] = true
	cases.append({"input": malformed, "reason": "checkpoint_fields_invalid"})
	malformed = checkpoint.duplicate(true)
	malformed["schema_id"] = "invalid.schema"
	cases.append({"input": malformed, "reason": "checkpoint_schema_invalid"})
	malformed = checkpoint.duplicate(true)
	malformed["state"] = []
	cases.append({"input": malformed, "reason": "checkpoint_state_invalid"})
	malformed = checkpoint.duplicate(true)
	malformed["state_fingerprint"] = "0".repeat(64)
	cases.append({"input": malformed, "reason": "checkpoint_fingerprint_invalid"})
	malformed = checkpoint.duplicate(true)
	(malformed["state"] as Dictionary)["unknown_field"] = true
	malformed["state_fingerprint"] = ReferenceCore._fingerprint(malformed["state"])
	cases.append({"input": malformed, "reason": "checkpoint_fingerprint_invalid"})
	cases.append({"input": foreign, "reason": "checkpoint_owner_mismatch"})
	for index: int in range(cases.size()):
		var before: PackedByteArray = _core_bytes(original)
		var row: Dictionary = cases[index]
		var old_result: Dictionary = original.call("rollback_to_checkpoint", (row["input"] as Dictionary).duplicate(true)) as Dictionary
		var new_result: Dictionary = candidate.call("rollback_to_checkpoint", (row["input"] as Dictionary).duplicate(true)) as Dictionary
		_expect(var_to_bytes(old_result) == var_to_bytes(new_result) and str(old_result.get("reason_code", "")) == str(row["reason"]), "seat%d checkpoint first rejection%d full result parity" % [seat, index])
		_expect(_core_bytes(original) == before and _core_bytes(candidate) == before, "seat%d rejected checkpoint%d leaves complete state and RNG unchanged" % [seat, index])
	var bad_save: Dictionary = original.call("to_save_state") as Dictionary
	bad_save["unknown_field"] = "must_reject"
	var before: PackedByteArray = _core_bytes(original)
	var old_save: Dictionary = original.call("apply_save_state", bad_save.duplicate(true)) as Dictionary
	var new_save: Dictionary = candidate.call("apply_save_state", bad_save.duplicate(true)) as Dictionary
	_expect(var_to_bytes(old_save) == var_to_bytes(new_save) and str(old_save.get("reason_code", "")) == "save_state_fields_invalid", "seat%d unknown save fields retain original first rejection" % seat)
	_expect(_core_bytes(original) == before and _core_bytes(candidate) == before, "seat%d rejected save leaves state and RNG unchanged" % seat)

func _test_bad_intents(original: RefCounted, candidate: RefCounted, actor: String, id: String, seat: int) -> void:
	var intent: Dictionary = original.call("create_authority_intent", "dbg.parity.seat%d.invalid" % seat, "reserve_card_submission", {"instance_id": id}) as Dictionary
	var bad: Dictionary = intent.duplicate(true)
	bad["unknown_field"] = null
	_reject_intent(original, candidate, bad, "seat%d.unknown_intent_field" % seat, "intent_fields_invalid")
	bad = intent.duplicate(true)
	bad["schema_id"] = "invalid.schema"
	_reject_intent(original, candidate, bad, "seat%d.schema" % seat, "intent_schema_invalid")
	bad = intent.duplicate(true)
	bad["intent_fingerprint"] = "0".repeat(64)
	_reject_intent(original, candidate, bad, "seat%d.seal" % seat, "intent_fingerprint_invalid")
	bad = intent.duplicate(true)
	bad["actor_player_id"] = "foreign.actor"
	bad["source_revision"] = int(intent["source_revision"]) + 1
	bad["source_core_fingerprint"] = "0".repeat(64)
	_resign_original(bad)
	_reject_intent(original, candidate, bad, "seat%d.actor_before_stale" % seat, "actor_not_authorized")
	bad = intent.duplicate(true)
	bad["source_revision"] = int(intent["source_revision"]) + 1
	bad["source_core_fingerprint"] = "0".repeat(64)
	_resign_original(bad)
	_reject_intent(original, candidate, bad, "seat%d.stale_before_core" % seat, "source_revision_stale")
	bad = intent.duplicate(true)
	bad["source_core_fingerprint"] = "0".repeat(64)
	_resign_original(bad)
	_reject_intent(original, candidate, bad, "seat%d.core" % seat, "source_core_fingerprint_mismatch")
	_apply_pair(original, candidate, actor, "seat%d.bad_reserve_arguments" % seat, "reserve_card_submission", {"instance_id": id, "unknown_field": true}, "authority", "card_reservation_arguments_invalid", false)

func _resign_original(intent: Dictionary) -> void:
	# Seal adversarial inputs with the independent original implementation.
	intent["intent_fingerprint"] = ReferenceCore._fingerprint_without(intent, "intent_fingerprint")

func _reject_intent(original: RefCounted, candidate: RefCounted, intent: Dictionary, label: String, reason: String) -> void:
	var before: PackedByteArray = _core_bytes(original)
	var input_before: PackedByteArray = var_to_bytes(intent)
	var old_result: Dictionary = original.call("apply_intent", intent.duplicate(true)) as Dictionary
	var new_result: Dictionary = candidate.call("apply_intent", intent.duplicate(true)) as Dictionary
	_expect(var_to_bytes(old_result) == var_to_bytes(new_result) and str(old_result.get("reason_code", "")) == reason and not bool(old_result.get("success", true)), label + " exact first rejection and complete sealed receipt")
	_expect(_core_bytes(original) == before and _core_bytes(candidate) == before, label + " complete native authority and RNG unchanged")
	_expect(var_to_bytes(intent) == input_before, label + " adversarial input remains unchanged")
	_native_operation_count += 1

func _apply_pair(original: RefCounted, candidate: RefCounted, actor: String, label: String, action: String, arguments: Dictionary, decision: String, reason: String, success: bool) -> Dictionary:
	var old_intent: Dictionary = original.call("create_intent", "dbg.parity." + label, actor, action, arguments.duplicate(true), decision) as Dictionary
	var new_intent: Dictionary = candidate.call("create_intent", "dbg.parity." + label, actor, action, arguments.duplicate(true), decision) as Dictionary
	_expect(var_to_bytes(old_intent) == var_to_bytes(new_intent), label + " complete sealed native intent bytes")
	var old_receipt: Dictionary = original.call("apply_intent", old_intent) as Dictionary
	var new_receipt: Dictionary = candidate.call("apply_intent", new_intent) as Dictionary
	_expect(var_to_bytes(old_receipt) == var_to_bytes(new_receipt), label + " complete sealed native receipt bytes")
	_expect(bool(old_receipt.get("success", not success)) == success and str(old_receipt.get("reason_code", "")) == reason, label + " original expected native action outcome")
	_compare_core_dtos(original, candidate, label)
	_native_operation_count += 1
	return {"intent": old_intent, "receipt": old_receipt}

func _test_legal_reshuffle(original: RefCounted, candidate: RefCounted, actor: String, checkpoint: Dictionary) -> void:
	var old_restore: Dictionary = original.call("rollback_to_checkpoint", checkpoint.duplicate(true)) as Dictionary
	var new_restore: Dictionary = candidate.call("rollback_to_checkpoint", checkpoint.duplicate(true)) as Dictionary
	_expect(var_to_bytes(old_restore) == var_to_bytes(new_restore) and bool(old_restore.get("rolled_back", false)), "reshuffle fixture restores exact original actual checkpoint")
	if not bool(old_restore.get("rolled_back", false)) or not bool(new_restore.get("rolled_back", false)):
		return
	var reshuffled: bool = false
	for round_index: int in range(3):
		var state: Dictionary = original.get("_state") as Dictionary
		var hand: Array = (state.get("hand", []) as Array).duplicate(true)
		for card_index: int in range(hand.size()):
			var id: String = str((hand[card_index] as Dictionary).get("instance_id", ""))
			_apply_pair(original, candidate, actor, "rng.%d.reserve.%d" % [round_index, card_index], "reserve_card_submission", {"instance_id": id}, "authority", "card_reserved_in_committed_escrow", true)
		_apply_pair(original, candidate, actor, "rng.%d.lock" % round_index, "lock_local_queue", {"batch_id": int(state.get("batch_index", 1))}, "authority", "local_queue_locked", true)
		for card_index: int in range(hand.size()):
			var id: String = str((hand[card_index] as Dictionary).get("instance_id", ""))
			_apply_pair(original, candidate, actor, "rng.%d.play.%d" % [round_index, card_index], "play_card", {"instance_id": id}, "player_explicit", "card_resolved_from_escrow_to_discard", true)
		var result: Dictionary = _apply_pair(original, candidate, actor, "rng.%d.complete" % round_index, "complete_batch", {}, "authority", "batch_complete_hand_refilled", true)
		if int((result["receipt"] as Dictionary).get("reshuffle_count", 0)) > 0:
			reshuffled = true
			break
		_apply_pair(original, candidate, actor, "rng.%d.end_maintenance" % round_index, "end_maintenance", {}, "player_explicit", "maintenance_ended", true)
	_expect(reshuffled, "detached actual-save fixture legally reaches native reshuffle with complete RNG/checkpoint byte parity")
	_report["detached_fixture_reshuffle_covered"] = reshuffled

func _compare_core_dtos(original: RefCounted, candidate: RefCounted, label: String) -> void:
	for method: String in ["core_authority_snapshot", "to_save_state", "capture_checkpoint", "capture_checkpoint_v1"]:
		_expect(var_to_bytes(original.call(method)) == var_to_bytes(candidate.call(method)), label + " complete " + method + " bytes")
	var actor: String = str((original.get("_state") as Dictionary).get("owner_player_id", ""))
	_expect(var_to_bytes(original.call("player_projection", actor)) == var_to_bytes(candidate.call("player_projection", actor)), label + " complete actor-private player projection bytes")
	_expect(_core_bytes(original) == _core_bytes(candidate), label + " complete raw native state, participant journals, scope and RNG bytes")

func _core_bytes(core: RefCounted) -> PackedByteArray:
	# Timing counters are deliberately outside this complete authority envelope.
	return var_to_bytes({"state": core.get("_state"), "reservations": core.get("_commodity_slot_reservations"), "commit_receipts": core.get("_commodity_slot_commit_receipts"), "install_session": core.get("_commodity_install_session_id"), "issued_checkpoints": core.get("_commodity_install_issued_checkpoints"), "compound_scope": core.get("_commodity_install_compound_scope"), "retired_compound_ids": core.get("_commodity_install_retired_compound_ids")})

func _authority_bytes() -> PackedByteArray:
	var dbg: Dictionary = {}
	for actor: Variant in (_owner.get("_dbg_by_player") as Dictionary).keys():
		dbg[actor] = _core_bytes((_owner.get("_dbg_by_player") as Dictionary)[actor] as RefCounted)
	var track: RefCounted = _owner.get("_track_core") as RefCounted
	return var_to_bytes({"map": _owner.get("_map_genesis_receipt"), "sun": _owner.get("_current_sun_direction"), "asset": _owner.get("_asset_state"), "facility": _owner.get("_facility_state"), "solar": _owner.get("_solar_state"), "region_sunlit": _owner.get("_region_sunlit"), "batch": _owner.get("_batch_number"), "queued": _owner.get("_queued_by_player"), "locks": _owner.get("_locked_by_player"), "track": track.get("_state"), "dbg": dbg, "kernel_complete_snapshot": _kernel.call("capture_snapshot"), "tick": int(_kernel.call("current_tick")), "clock": _owner.get("_clock_msec")})

func _source_binding() -> Dictionary:
	var result: Dictionary = {}
	for path: String in ["res://scripts/v07_semantic/v07_dbg_deck_core.gd", CANDIDATE_FIXTURE_PATH, ORIGINAL_DRIVER_PATH, REFERENCE_PATH, "res://scripts/v07_semantic/v07_unified_card_track_core.gd", "res://scripts/v075_runtime/v075_runtime_owner.gd", "res://scripts/v075_runtime/v075_application_flow.gd", "res://scripts/v076/simulation/v076_deterministic_kernel.gd"]:
		result[path] = FileAccess.get_sha256(path)
	return result

func _bytes_sha256(value: PackedByteArray) -> String:
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(value)
	return context.finish().hex_encode()

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	_report["schema"] = "V076NativeDBGProjectionHashMemoV8CompleteParityV1"
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["checks"] = _checks
	_report["failures"] = _failures
	_report["canonical_cases"] = _canonical_rows
	_report["native_cases"] = _native_rows
	_report["native_operation_count"] = _native_operation_count
	_report["evidence_class"] = "COMPLETE_A3DB_BASELINE_NATIVE137_AND_ACTUAL_MAIN_AUTHORITY_PARITY"
	_report["reference_original_sha256"] = ORIGINAL_SHA256
	_report["candidate_production_sha256"] = CANDIDATE_PRODUCTION_SHA256
	_report["candidate_fixture_sha256"] = EXPECTED_CANDIDATE_SHA256
	_report["candidate_fixture_adaptation"] = ["removed global class_name", "relocated exact Script identity guard to detached full-copy fixture resource path"]
	_report["projection_hash_memo_capacity_and_performance_acceptance"] = false
	_report["post_genesis_live_authority_writes_by_component"] = 0
	_report["formal_new_game_genesis_intent"] = true
	_report["kernel_ticks_committed_by_component"] = 0
	_report["detached_core_fixture_operations"] = true
	_report["performance_acceptance"] = false
	_report["natural_frame_acceptance"] = false
	_report["uncovered_native_capability_branches"] = ["active commodity compound scope", "live bound Track checkpoint lineage rejection"]
	_report["unsupported_string_boundary"] = "Native Godot String NUL construction emits a diagnostic and sanitizes; never invoked. Legal U+FFFD and all representable control fixtures are byte-compared."
	var output_path: String = OS.get_environment("V076_DBG_PROJECTION_HASH_MEMO_V8_FULL_PARITY_OUTPUT")
	if output_path.is_empty():
		output_path = "E:/SpaceSyndicateData/development/20261001/native-dbg-player-projection-hash-memo/v8/full-parity-adapter/component.json"
	output_path = output_path.replace("\\", "/")
	if output_path.is_absolute_path() and output_path.to_lower().begins_with("e:/spacesyndicatedata/"):
		var file: FileAccess = FileAccess.open(output_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_report, "\t"))
			file.close()
		else:
			_expect(false, "explicit E parity output opens")
	else:
		_expect(false, "parity output stays in authorized E storage")
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["checks"] = _checks
	_report["failures"] = _failures
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", _saved_worker_env)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4):
		await process_frame
	print("V076_NATIVE_DBG_PROJECTION_HASH_MEMO_V8_FULL_PARITY|%s" % JSON.stringify(_report))
	quit(0 if _failures.is_empty() else 1)
