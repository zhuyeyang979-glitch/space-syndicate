extends SceneTree

const OriginalCore := preload("res://tests/fixtures/v076_native_dbg_prepare_reference_62b.gd")
const CandidateCore := preload("res://tests/fixtures/v076_native_dbg_prepare_candidate_1596.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const NATIVE_SOURCE := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const ORIGINAL_PATH := "res://tests/fixtures/v076_native_dbg_prepare_reference_62b.gd"
const CANDIDATE_PATH := "res://tests/fixtures/v076_native_dbg_prepare_candidate_1596.gd"
const ORIGINAL_PRODUCTION_SHA := "62b5553e5bedf8336db37b28eea9201923290caca93f1beb62b56a0141d6fe58"
const CANDIDATE_PRODUCTION_SHA := "1596133460dbc85127bf2299070501faba97661a9202b863571ef9acc68a9709"
const ORIGINAL_FIXTURE_SHA := "6b2d78f8b54d93a8e869d2eb58e7cd959127db8d7e63b77a25ca2301baa40084"
const CANDIDATE_FIXTURE_SHA := "1f665bc0986ac514f039684d34558da961b609294643d26812784abaafd8e247"
const TRACK_SHA := "dcedd52c998c8bb9b3f192bdb7266441731557e16c433207f122d9738c6ad136"
const ACTOR := "player.alpha"
const ROSTER := [ACTOR, "player.beta", "player.gamma", "player.delta"]
const SEED := 900626424
var _checks: int = 0
var _failures: Array[String] = []
var _timing_rows: Array[Dictionary] = []
var _scenario_rows: Array[Dictionary] = []

class CallbackTrack extends TrackCore:
	var test_victim: RefCounted
	var test_stage: String = ""
	var test_mutation: String = ""
	var test_armed: bool = false
	var test_fired: int = 0
	func core_authority_v1() -> Dictionary:
		var result: Dictionary = super.core_authority_v1()
		_test_mutate("descriptor")
		return result
	func ai_observation_v1(actor_id: String) -> Dictionary:
		var result: Dictionary = super.ai_observation_v1(actor_id)
		_test_mutate("observation")
		return result
	func _test_mutate(stage: String) -> void:
		if not test_armed or test_stage != stage or test_victim == null:
			return
		test_armed = false
		test_fired += 1
		var state: Dictionary = test_victim.get("_state") as Dictionary
		match test_mutation:
			"replace_state":
				var replacement: Dictionary = state.duplicate(true)
				replacement["batch_index"] = int(replacement["batch_index"]) + 1
				test_victim.set("_state", replacement)
			"journal_alias":
				var journal: Dictionary = state["receipt_journal"] as Dictionary
				if not journal.is_empty():
					var receipt: Dictionary = journal[journal.keys()[0]] as Dictionary
					receipt["hand_count"] = int(receipt["hand_count"]) + 1
			"mutate_restore":
				var hand: Array = state["hand"] as Array
				var card: Dictionary = hand[0] as Dictionary
				var previous: bool = bool(card["locked"])
				card["locked"] = not previous
				card["locked"] = previous
			"empty_object_metadata":
				var typed_empty: Array[RefCounted] = []
				state["processed_intent_ids"] = typed_empty

class DerivedOriginal extends OriginalCore:
	var test_ready_count: int = 0
	func is_ready() -> bool:
		test_ready_count += 1
		return super.is_ready() if test_ready_count == 1 else false

class DerivedCandidate extends CandidateCore:
	var test_ready_count: int = 0
	func is_ready() -> bool:
		test_ready_count += 1
		return super.is_ready() if test_ready_count == 1 else false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_expect(FileAccess.get_sha256(NATIVE_SOURCE).to_lower() == ORIGINAL_PRODUCTION_SHA, "paired fixture executes before production mutation")
	_expect(FileAccess.get_sha256(ORIGINAL_PATH).to_lower() == ORIGINAL_FIXTURE_SHA, "original fixture exact complete source")
	_expect(FileAccess.get_sha256(CANDIDATE_PATH).to_lower() == CANDIDATE_FIXTURE_SHA, "candidate fixture exact complete source")
	_expect(FileAccess.get_sha256("res://scripts/v07_semantic/v07_unified_card_track_core.gd").to_lower() == TRACK_SHA, "actual current Track source binding")
	_expect(FileAccess.get_file_as_string(ORIGINAL_PATH).replace("extends RefCounted\n", "extends RefCounted\nclass_name V07DbgDeckCore\n").sha256_text() == ORIGINAL_PRODUCTION_SHA, "only removed class_name reproduces original bytes")
	_expect(FileAccess.get_file_as_string(CANDIDATE_PATH).replace("extends RefCounted\n", "extends RefCounted\nclass_name V07DbgDeckCore\n").sha256_text() == CANDIDATE_PRODUCTION_SHA, "only removed class_name reproduces candidate bytes")
	if not _failures.is_empty():
		_finish()
		return
	var history: RefCounted = OriginalCore.new()
	_expect(bool(history.call("initialize", ACTOR, SEED).get("initialized", false)), "legal history genesis")
	for history_count: int in [0, 32, 96]:
		_build_history_to(history, history_count)
		var state: Dictionary = (history.get("_state") as Dictionary).duplicate(true)
		_expect(bool(history.call("is_ready")), "complete original history is valid at N=%d" % history_count)
		_benchmark(state, history_count)
		_test_prepare_scenarios(state, history_count)
	_test_metadata_fallbacks()
	_test_derived_dispatch()
	_finish()

func _build_history_to(core: RefCounted, count: int) -> void:
	var state: Dictionary = core.get("_state") as Dictionary
	while int(state["revision"]) < count:
		var revision: int = int(state["revision"])
		var card_id: String = str(((state["hand"] as Array)[0] as Dictionary)["instance_id"])
		for kind: String in [OriginalCore.ACTION_RESERVE_CARD_SUBMISSION, OriginalCore.ACTION_RELEASE_CARD_SUBMISSION]:
			var request: String = "request.prepare.history.%d.%s" % [revision, kind]
			var intent: Dictionary = core.call("create_authority_intent", request, kind, {"instance_id": card_id}) as Dictionary
			var receipt: Dictionary = core.call("apply_intent", intent) as Dictionary
			_expect(bool(receipt.get("success", false)), "legal reserve/release history %s" % request)
		state = core.get("_state") as Dictionary

func _new_track() -> CallbackTrack:
	var track: CallbackTrack = CallbackTrack.new()
	var result: Dictionary = track.start_match(ROSTER, SEED, {
		"balance_profile_id": TrackCore.BALANCE_PROFILE_ID,
		"balance_profile_fingerprint": TrackCore.BALANCE_PROFILE_FINGERPRINT,
		"normal_card_ratio_basis_points": 6000, "commodity_card_ratio_basis_points": 4000,
		"local_visible_slot_count": 20, "match_instance_id": "match.prepare.memo.paired",
	})
	_expect(bool(result.get("accepted", false)), "current Track starts legally")
	return track

func _request_for_track(track: CallbackTrack, label: String) -> Dictionary:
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
			"inventory_authority_id": OriginalCore.RNG_AUTHORITY_OWNER_ID,
			"cash_authority_id": "authority.none",
		})
		var intent: Dictionary = track.build_visible_acquisition_intent_v1("request.prepare.memo.%s" % label, ACTOR, TrackCore.ACTION_CLAIM_VISIBLE_COMMODITY, source, authorization)
		var prepared: Dictionary = track.prepare_visible_acquisition_v1(intent)
		_expect(bool(prepared.get("accepted", false)), "legal Track proposal for %s" % label)
		if not bool(prepared.get("accepted", false)):
			return {}
		var proposal: Dictionary = prepared.get("proposal", {}) as Dictionary
		return TrackCore.sealed_copy({
			"schema_version": 2,
			"interface_id": "v072.unified_track.acquisition_participant_request.v3",
			"ruleset_id": "v0.7.2", "domain_id": "unified_card_track",
			"transaction_id": "transaction.prepare.memo.%s" % label,
			"participant_role": "commodity_slot", "authority_id": OriginalCore.RNG_AUTHORITY_OWNER_ID,
			"reservation_kind": "destination_capacity", "request_id": proposal["request_id"],
			"actor_id": ACTOR, "action_id": proposal["action_id"],
			"source_identity": (proposal["source_identity"] as Dictionary).duplicate(true),
			"destination_zone": proposal["destination_zone"],
			"proposal_fingerprint": proposal["proposal_fingerprint"],
		}, "request_fingerprint")
	_expect(false, "seed supplies a visible legal commodity")
	return {}

func _pair(state: Dictionary) -> Dictionary:
	var original: RefCounted = OriginalCore.new()
	var candidate: RefCounted = CandidateCore.new()
	original.set("_state", state.duplicate(true))
	candidate.set("_state", state.duplicate(true))
	var track_o: CallbackTrack = _new_track()
	var track_c: CallbackTrack = _new_track()
	_expect(bool(original.call("bind_unified_track_receipt_authority", track_o).get("bound", false)), "original legally pins current Track")
	_expect(bool(candidate.call("bind_unified_track_receipt_authority", track_c).get("bound", false)), "candidate legally pins same Track lineage")
	track_o.test_victim = original
	track_c.test_victim = candidate
	return {"original": original, "candidate": candidate, "track_o": track_o, "track_c": track_c}

func _cleanup_pair(pair: Dictionary) -> void:
	# Run only after every measured call and complete before/after assertion.
	# CallbackTrack.test_victim and NativeDBG._track_receipt_authority otherwise
	# keep each other alive as RefCounted objects after this fixture returns.
	for track_name: String in ["track_o", "track_c"]:
		var track: CallbackTrack = pair.get(track_name) as CallbackTrack
		if track != null:
			track.test_armed = false
			track.test_victim = null
	for core_name: String in ["original", "candidate"]:
		var core: RefCounted = pair.get(core_name) as RefCounted
		if core != null:
			core.call("unbind_unified_track_receipt_authority")
	pair.clear()

func _core_bytes(core: RefCounted) -> PackedByteArray:
	return var_to_bytes({"state": core.get("_state"), "reservations": core.get("_commodity_slot_reservations"), "commits": core.get("_commodity_slot_commit_receipts")})

func _benchmark(state: Dictionary, count: int) -> void:
	var pair: Dictionary = _pair(state)
	var original: RefCounted = pair["original"] as RefCounted
	var candidate: RefCounted = pair["candidate"] as RefCounted
	var track_o: CallbackTrack = pair["track_o"] as CallbackTrack
	var track_c: CallbackTrack = pair["track_c"] as CallbackTrack
	var samples_o: Array[int] = []
	var samples_c: Array[int] = []
	for sample: int in range(9):
		var label: String = "bench.%d.%d" % [count, sample]
		var request_o: Dictionary = _request_for_track(track_o, label)
		var request_c: Dictionary = _request_for_track(track_c, label)
		_expect(var_to_bytes(request_o) == var_to_bytes(request_c), "exact paired legal requests at %s" % label)
		var before_o: PackedByteArray = _core_bytes(original)
		var before_c: PackedByteArray = _core_bytes(candidate)
		var started: int = Time.get_ticks_usec()
		var receipt_o: Dictionary
		var receipt_c: Dictionary
		var elapsed_o: int
		var elapsed_c: int
		if sample % 2 == 0:
			started = Time.get_ticks_usec()
			receipt_o = original.call("prepare_acquisition_v1", request_o) as Dictionary
			elapsed_o = Time.get_ticks_usec() - started
			started = Time.get_ticks_usec()
			receipt_c = candidate.call("prepare_acquisition_v1", request_c) as Dictionary
			elapsed_c = Time.get_ticks_usec() - started
		else:
			started = Time.get_ticks_usec()
			receipt_c = candidate.call("prepare_acquisition_v1", request_c) as Dictionary
			elapsed_c = Time.get_ticks_usec() - started
			started = Time.get_ticks_usec()
			receipt_o = original.call("prepare_acquisition_v1", request_o) as Dictionary
			elapsed_o = Time.get_ticks_usec() - started
		_expect(bool(receipt_o.get("accepted", false)), "original complete prepare accepted at %s" % label)
		_expect(var_to_bytes(receipt_o) == var_to_bytes(receipt_c), "complete operation receipt parity at %s" % label)
		_expect(_core_bytes(original) == _core_bytes(candidate), "complete state/reservation/commit parity at %s" % label)
		var abort_o: Dictionary = original.call("abort_prepared_acquisition_v1", str(receipt_o.get("reservation_id", "")), "component.retry") as Dictionary
		var abort_c: Dictionary = candidate.call("abort_prepared_acquisition_v1", str(receipt_c.get("reservation_id", "")), "component.retry") as Dictionary
		_expect(var_to_bytes(abort_o) == var_to_bytes(abort_c), "abort receipt parity at %s" % label)
		_expect(_core_bytes(original) == before_o and _core_bytes(candidate) == before_c, "complete abort restores both prepares at %s" % label)
		if sample > 0:
			samples_o.append(elapsed_o)
			samples_c.append(elapsed_c)
	_timing_rows.append({"journal_receipts": count, "warmup_calls": 1, "measured_calls": samples_o.size(), "ordering": "alternating original/candidate", "original_usec": samples_o, "candidate_usec": samples_c, "original_mean_usec": _mean(samples_o), "candidate_mean_usec": _mean(samples_c), "scope": "whole synchronous prepare including original Track callbacks; no pixel sampling; detached pure component, not natural gameplay or FPS"})
	_cleanup_pair(pair)

func _test_prepare_scenarios(state: Dictionary, count: int) -> void:
	for stage: String in ["descriptor", "observation"]:
		for mutation: String in ["replace_state", "journal_alias", "mutate_restore"]:
			if mutation == "journal_alias" and count == 0:
				continue
			var pair: Dictionary = _pair(state)
			var original: RefCounted = pair["original"] as RefCounted
			var candidate: RefCounted = pair["candidate"] as RefCounted
			var track_o: CallbackTrack = pair["track_o"] as CallbackTrack
			var track_c: CallbackTrack = pair["track_c"] as CallbackTrack
			var label: String = "mutation.%d.%s.%s" % [count, stage, mutation]
			var request_o: Dictionary = _request_for_track(track_o, label)
			var request_c: Dictionary = _request_for_track(track_c, label)
			track_o.test_stage = stage
			track_c.test_stage = stage
			track_o.test_mutation = mutation
			track_c.test_mutation = mutation
			track_o.test_armed = true
			track_c.test_armed = true
			var result_o: Dictionary = original.call("prepare_acquisition_v1", request_o) as Dictionary
			var result_c: Dictionary = candidate.call("prepare_acquisition_v1", request_c) as Dictionary
			_expect(track_o.test_fired == 1 and track_c.test_fired == 1, label + " actual original-position callback fires exactly once")
			_expect(var_to_bytes(result_o) == var_to_bytes(result_c), label + " original exact result")
			_expect(_core_bytes(original) == _core_bytes(candidate), label + " complete state/reservations parity including alias mutations")
			if mutation != "mutate_restore":
				_expect(not bool(result_o.get("accepted", true)), label + " original callback mutation guard rejects")
			else:
				_expect(bool(result_o.get("accepted", false)), label + " mutate-and-restore preserves original acceptance")
			_scenario_rows.append({"case": label, "reason": result_o.get("reason_code"), "accepted": result_o.get("accepted")})
			_cleanup_pair(pair)

func _test_metadata_fallbacks() -> void:
	var original: RefCounted = OriginalCore.new()
	original.call("initialize", ACTOR, SEED)
	var base: Dictionary = (original.get("_state") as Dictionary).duplicate(true)
	var metadata_values: Array = []
	var empty_objects: Array[RefCounted] = []
	var empty_names: Array[StringName] = []
	var empty_floats: Array[float] = []
	var empty_rids: Array[RID] = []
	var empty_callables: Array[Callable] = []
	metadata_values.append_array([empty_objects, empty_names, empty_floats, empty_rids, empty_callables])
	for index: int in range(metadata_values.size()):
		var state: Dictionary = base.duplicate(true)
		state["processed_intent_ids"] = metadata_values[index]
		_expect(not CandidateCore._prepared_acquisition_memo_eligible(state), "unsupported empty typed metadata takes original fallback %d" % index)
		var pair: Dictionary = _pair(state)
		var track_o: CallbackTrack = pair["track_o"] as CallbackTrack
		var track_c: CallbackTrack = pair["track_c"] as CallbackTrack
		var request_o: Dictionary = _request_for_track(track_o, "metadata.%d" % index)
		var request_c: Dictionary = _request_for_track(track_c, "metadata.%d" % index)
		var result_o: Dictionary = (pair["original"] as RefCounted).call("prepare_acquisition_v1", request_o) as Dictionary
		var result_c: Dictionary = (pair["candidate"] as RefCounted).call("prepare_acquisition_v1", request_c) as Dictionary
		_expect(var_to_bytes(result_o) == var_to_bytes(result_c), "metadata preserves original acceptance/result rather than inventing rejection %d" % index)
		_expect(_core_bytes(pair["original"]) == _core_bytes(pair["candidate"]), "metadata exact full authority and reservation parity %d" % index)
		_cleanup_pair(pair)
	# Metadata change may preserve original canonical JSON; equality must remain original.
	var pair: Dictionary = _pair(base)
	var track_o: CallbackTrack = pair["track_o"] as CallbackTrack
	var track_c: CallbackTrack = pair["track_c"] as CallbackTrack
	var request_o: Dictionary = _request_for_track(track_o, "post.metadata")
	var request_c: Dictionary = _request_for_track(track_c, "post.metadata")
	for track: CallbackTrack in [track_o, track_c]:
		track.test_stage = "observation"
		track.test_mutation = "empty_object_metadata"
		track.test_armed = true
	var result_o: Dictionary = (pair["original"] as RefCounted).call("prepare_acquisition_v1", request_o) as Dictionary
	var result_c: Dictionary = (pair["candidate"] as RefCounted).call("prepare_acquisition_v1", request_c) as Dictionary
	_expect(var_to_bytes(result_o) == var_to_bytes(result_c), "post-callback metadata follows exact original hash behavior")
	_expect(_core_bytes(pair["original"]) == _core_bytes(pair["candidate"]), "post-callback metadata preserves complete state/reservations parity")
	_cleanup_pair(pair)

func _test_derived_dispatch() -> void:
	var original: RefCounted = DerivedOriginal.new()
	var candidate: RefCounted = DerivedCandidate.new()
	original.call("initialize", ACTOR, SEED)
	candidate.call("initialize", ACTOR, SEED)
	var track_o: CallbackTrack = _new_track()
	var track_c: CallbackTrack = _new_track()
	original.call("bind_unified_track_receipt_authority", track_o)
	candidate.call("bind_unified_track_receipt_authority", track_c)
	var request_o: Dictionary = _request_for_track(track_o, "derived")
	var request_c: Dictionary = _request_for_track(track_c, "derived")
	var result_o: Dictionary = original.call("prepare_acquisition_v1", request_o) as Dictionary
	var result_c: Dictionary = candidate.call("prepare_acquisition_v1", request_c) as Dictionary
	_expect(int(original.get("test_ready_count")) == 2 and int(candidate.get("test_ready_count")) == 2, "derived readiness dispatch remains two original virtual calls")
	_expect(var_to_bytes(result_o) == var_to_bytes(result_c), "derived rejection keeps exact original receipt")
	_expect(_core_bytes(original) == _core_bytes(candidate), "derived complete authority/reservations unchanged")
	_cleanup_pair({"original": original, "candidate": candidate, "track_o": track_o, "track_c": track_c})

func _mean(values: Array[int]) -> float:
	var total: int = 0
	for value: int in values:
		total += value
	return float(total) / maxi(values.size(), 1)

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error("V076_NATIVE_DBG_PREPARE_MEMO_COMPONENT|" + label)

func _finish() -> void:
	var report: Dictionary = {"schema": "v076.native_dbg.prepare_operation_memo.paired.v1", "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "natural_gameplay": false, "pixel_readbacks": 0, "production_changed": false, "original_production_sha": ORIGINAL_PRODUCTION_SHA, "candidate_production_sha": CANDIDATE_PRODUCTION_SHA, "whole_operation_timings": _timing_rows, "mutation_scenarios": _scenario_rows, "scope": "detached paired pure NativeDBG fixtures/current real Track; no live Owner or Kernel; component parity and timing only"}
	var output: String = OS.get_environment("V076_DBG_PREPARE_MEMO_OUTPUT")
	if not output.is_empty():
		var file := FileAccess.open(output, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t", true))
			file.close()
		else:
			_failures.append("component output could not be opened")
	print("V076_NATIVE_DBG_PREPARE_MEMO_COMPONENT|" + JSON.stringify(report))
	quit(0 if _failures.is_empty() else 1)
