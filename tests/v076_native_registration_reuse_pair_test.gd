extends SceneTree

const Owner := preload("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
const Track := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const ActorCheckpoint := preload("res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd")
const DerivedPort := preload("res://tests/fixtures/v076_registration_reuse_derived_port.gd")
const FLAG := "V076_NATIVE_REGISTRATION_REUSE"
var _checks: int = 0
var _failures: Array[String] = []
var _owners: Array[Node] = []
var _report: Dictionary = {"scope": "native typed component only; no natural/FPS claim", "timings_may_nest_do_not_sum": true, "transactions": [], "negative": [], "uncovered": []}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var prior_flag: String = OS.get_environment(FLAG)
	for kind: String in ["normal_card", "commodity_card"]:
		await _transaction_pair(kind, false, false, false)
	await _transaction_pair("normal_card", true, false, false)
	await _transaction_pair("normal_card", false, true, false)
	await _transaction_pair("normal_card", false, false, true)
	await _transaction_pair("normal_card", false, false, false, true)
	_source_fault_pair()
	for mode: String in ["one_use", "state", "policy", "typed_metadata", "source", "setter", "cleanup", "unknown_command"]:
		_private_witness_negative(mode)
	OS.set_environment(FLAG, prior_flag)
	_report["checks"] = _checks
	_report["failures"] = _failures
	_report["executed_checks_status"] = "PASS" if _failures.is_empty() else "FAIL"
	_report["status"] = "FAIL" if not _failures.is_empty() else ("PARTIAL_POLICY_MUTATION_UNTESTED" if not (_report["uncovered"] as Array).is_empty() else "PASS")
	var evidence: String = OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT")
	_expect(not evidence.is_empty(), "managed E evidence root supplied")
	if not evidence.is_empty():
		var file: FileAccess = FileAccess.open(evidence.path_join("native-registration-reuse-parity.json"), FileAccess.WRITE)
		_expect(file != null, "report opened")
		if file != null:
			_report["checks"] = _checks
			_report["failures"] = _failures
			_report["executed_checks_status"] = "PASS" if _failures.is_empty() else "FAIL"
			_report["status"] = "FAIL" if not _failures.is_empty() else ("PARTIAL_POLICY_MUTATION_UNTESTED" if not (_report["uncovered"] as Array).is_empty() else "PASS")
			file.store_string(JSON.stringify(_report, "\t", true))
	for node: Node in _owners:
		node.queue_free()
	var final_status: String = "FAIL" if not _failures.is_empty() else ("PARTIAL_POLICY_MUTATION_UNTESTED" if not (_report["uncovered"] as Array).is_empty() else "PASS")
	print("V076_NATIVE_REGISTRATION_REUSE_PAIR|status=%s|executed=%s|checks=%d|failures=%d|uncovered=%d" % [final_status, "PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size(), (_report["uncovered"] as Array).size()])
	quit(0 if _failures.is_empty() else 1)

func _new_owner() -> Node:
	var node: Node = Owner.new()
	root.add_child(node)
	node.process_mode = Node.PROCESS_MODE_DISABLED
	_owners.append(node)
	_expect(bool(node.call("start_new_game", 8, 900626424, true, false).get("accepted", false)), "existing eight-seat genesis")
	return node

func _transaction_pair(kind: String, cash_failure: bool, split: bool, derived: bool, nested: bool = false) -> void:
	OS.set_environment(FLAG, "0")
	var original: Node = _new_owner()
	var candidate: Node = _new_owner()
	var offer: Dictionary = _offer(original, kind)
	_expect(not offer.is_empty(), "actual claimable stock " + kind)
	if offer.is_empty():
		return
	if derived:
		_install_derived_port(original)
		_install_derived_port(candidate)
	if cash_failure:
		_zero_cash_fixture(original, offer["actor"])
		_zero_cash_fixture(candidate, offer["actor"])
	if nested:
		# Non-authority control-depth fault fixture: the real wrapper enters
		# depth2 and must use the original whole-checkpoint/full-gate route.
		original.get("_track_port").set("_v076_actor_atomic_depth", 1)
		candidate.get("_track_port").set("_v076_actor_atomic_depth", 1)
	_expect(_authority(original) == _authority(candidate), "pair initial full authority equal")
	var old_track: RefCounted = original.get("_track_core") as RefCounted
	var new_track: RefCounted = candidate.get("_track_core") as RefCounted
	var before_old: Dictionary = old_track.call("acquisition_operation_performance_snapshot") as Dictionary
	var before_new: Dictionary = new_track.call("acquisition_operation_performance_snapshot") as Dictionary
	var start: int = Time.get_ticks_usec()
	var expected: Dictionary = await _execute(original, offer, kind, split)
	var old_usec: int = Time.get_ticks_usec() - start
	OS.set_environment(FLAG, "1")
	start = Time.get_ticks_usec()
	var actual: Dictionary = await _execute(candidate, offer, kind, split)
	var new_usec: int = Time.get_ticks_usec() - start
	_expect(var_to_bytes(actual) == var_to_bytes(expected), "complete receipt exact OFF/ON")
	_expect(_authority(original) == _authority(candidate), "all eight actors Track journals fees exact OFF/ON")
	# The existing Track explicitly rejects derived Port script binding. Keep
	# that rejection; this case must never pretend to be a qualified producer.
	var expected_accept: bool = not cash_failure and not derived
	_expect(bool(actual.get("accepted", false)) == expected_accept, "actual success/fee rejection")
	var after_old: Dictionary = old_track.call("acquisition_operation_performance_snapshot") as Dictionary
	var after_new: Dictionary = new_track.call("acquisition_operation_performance_snapshot") as Dictionary
	var old_full: int = _delta_count(before_old, after_old, "track_acquire_prepare_initial_readiness_and_hash")
	var new_full: int = _delta_count(before_new, after_new, "track_acquire_prepare_initial_readiness_and_hash")
	var hits: int = _delta_count(before_new, after_new, "track_acquire_prepare_scope_reuse")
	if expected_accept and not split and not derived and not nested:
		_expect(old_full == 4 and new_full == 3 and hits == 1, "exact native transaction preserves 1/2/4 FULL and reuses registration only")
	else:
		_expect(old_full == new_full and hits == 0, "failure/split/derived retain all original FULL gates")
	var new_port: RefCounted = candidate.get("_track_port") as RefCounted
	_expect(int(new_port.get("_v076_actor_atomic_depth")) == (1 if nested else 0) and not bool(new_port.get("_v076_registration_reuse_qualified")) and not bool(new_port.get("_v076_registration_revalidation_active")), "all normal/rejected/split/nested exits clean own lane flags")
	(_report["transactions"] as Array).append({"kind": kind, "fee_failure": cash_failure, "split": split, "derived": derived, "nested": nested, "original_whole_usec": old_usec, "candidate_whole_usec": new_usec, "original_full_count": old_full, "candidate_full_count": new_full, "reuse_hits": hits, "candidate_actor_capture": new_port.call("v076_actor_checkpoint_capture_performance_snapshot")})
	if nested:
		original.get("_track_port").set("_v076_actor_atomic_depth", 0)
		new_port.set("_v076_actor_atomic_depth", 0)
	var before_repeat: PackedByteArray = _authority(candidate)
	OS.set_environment(FLAG, "0")
	expected = await _execute(original, offer, kind, split)
	OS.set_environment(FLAG, "1")
	actual = await _execute(candidate, offer, kind, split)
	_expect(var_to_bytes(actual) == var_to_bytes(expected), "duplicate/repeat reason exact")
	_expect(_authority(candidate) == before_repeat, "duplicate no second debit/destination write")
	_expect(_authority(original) == _authority(candidate), "duplicate keeps complete pair equal")

func _execute(node: Node, offer: Dictionary, kind: String, split: bool) -> Dictionary:
	if not split:
		return node.call("acquire_track_item", offer["actor"], offer["source"]) as Dictionary
	var intent: Dictionary = _intent(node, offer, kind)
	var port: RefCounted = node.get("_track_port") as RefCounted
	var prepared: Dictionary = port.call("prepare_v1", intent) as Dictionary
	if not bool(prepared.get("accepted", false)):
		return prepared
	# Actual supported split API returns to the event loop before commit.
	# The owning Nodes are disabled; no fixture advances authoritative ticks.
	await process_frame
	return port.call("commit_v1", str(prepared.get("transaction_id", ""))) as Dictionary

func _private_witness_negative(mode: String) -> void:
	# Isolated component fault-injection of non-authority lane flags only.
	# It still invokes the real full body; no verdict/certificate is supplied.
	if mode == "policy":
		var runtime_policy: Array = Track.INTENT_FIELDS
		var read_only: bool = runtime_policy.is_read_only()
		_report["policy_runtime_metadata"] = {"is_read_only": read_only, "field_count": runtime_policy.size(), "actual_typed_bytes_hex_sha256": var_to_bytes(runtime_policy).hex_encode().sha256_text(), "observed_at_runtime": true}
		if read_only:
			# No readonly assign/reverse/restore is attempted. A writable copy
			# cannot demonstrate changed actual validator policy and is not a pass.
			(_report["uncovered"] as Array).append("UNTESTED_READ_ONLY_ACTUAL_POLICY_MUTATION")
			(_report["negative"] as Array).append({"case": mode, "status": "UNTESTED_READ_ONLY_ACTUAL_POLICY_MUTATION", "is_read_only": true, "actual_policy_writes": 0})
			return
	OS.set_environment(FLAG, "1")
	var owner: Node = _new_owner()
	var offer: Dictionary = _offer(owner, "normal_card")
	_expect(not offer.is_empty(), "negative actual stock " + mode)
	if offer.is_empty():
		return
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var port: RefCounted = owner.get("_track_port") as RefCounted
	var intent: Dictionary = _intent(owner, offer, "normal_card")
	var attempt: Dictionary = {}
	port.set("_v076_actor_atomic_depth", 1)
	attempt = ActorCheckpoint.capture(port, [{"participant_role": "cash"}, {"participant_role": "personal_discard"}], offer["actor"])
	_expect(bool(attempt.get("scoped", false)) and bool(attempt.get("result", {}).get("accepted", false)), "actual native checkpoint qualifies fault fixture " + mode)
	port.set("_v076_registration_reuse_qualified", bool(attempt.get("scoped", false)) and bool(attempt.get("result", {}).get("accepted", false)))
	port.set("_v076_registration_revalidation_active", true)
	track.call("_v076_clear_registration_revalidation")
	var validated: Dictionary = track.call("prepare_visible_acquisition_v1", intent) as Dictionary
	_expect(bool(validated.get("accepted", false)), "real FULL-backed seed " + mode)
	port.set("_v076_registration_revalidation_active", false)
	var provider: Callable = track.get("_v076_registration_revalidation_provider")
	var policy: Array = Track.INTENT_FIELDS
	var policy_backup: Array = policy.duplicate(true)
	var policy_changed: bool = false
	var original_source: String = (track.get_script() as Script).source_code
	if mode == "state":
		var mutation: Dictionary = track.call("build_intent_v1", "request.test.registration.stance", offer["actor"], Track.ACTION_SET_STANCE, {"increase_color": Track.COLOR_IDS[0], "decrease_color": Track.COLOR_IDS[1]}) as Dictionary
		_expect(bool(track.call("apply_intent_v1", mutation).get("accepted", false)), "supported public state mutation between seed/read")
	elif mode == "policy":
		var changed_policy: Array = policy.duplicate(true)
		changed_policy.reverse()
		_expect(not policy.is_read_only(), "actual policy permits mutation before any assign")
		if not policy.is_read_only():
			policy.assign(changed_policy)
			policy_changed = var_to_bytes(policy) != var_to_bytes(policy_backup)
		_expect(policy_changed, "actual writable policy bytes changed before reuse read")
	elif mode == "typed_metadata":
		var state: Dictionary = track.get("_state") as Dictionary
		var original_ids: Array = state["roster_ids"] as Array
		var untyped_ids: Array = []
		untyped_ids.assign(original_ids)
		_expect(untyped_ids == original_ids and var_to_bytes(untyped_ids) != var_to_bytes(original_ids), "roster contents same but actual typed metadata bytes changed")
		state["roster_ids"] = untyped_ids
	elif mode == "source":
		(track.get_script() as Script).source_code = original_source + "\n# isolated component source fault\n"
	elif mode == "setter":
		track.set("_v076_registration_revalidation_provider", func(_command: String, _port: RefCounted, _intent: Dictionary) -> Dictionary: return {"accepted": true, "forged": true})
		provider = track.get("_v076_registration_revalidation_provider")
	elif mode == "cleanup":
		track.call("_v076_clear_registration_revalidation")
		provider = track.get("_v076_registration_revalidation_provider")
	var authority_before: PackedByteArray = _authority(owner)
	var fetched: Dictionary = provider.call("bad-command" if mode == "unknown_command" else "read", port, intent) as Dictionary
	if mode == "one_use":
		_expect(var_to_bytes(fetched) == var_to_bytes(validated), "full-backed fetched packet exact")
		(fetched["proposal"] as Dictionary)["destination_zone"] = "outside-copy-edit"
		_expect((provider.call("read", port, intent) as Dictionary).is_empty(), "take only once and no saved DTO alias")
	elif mode == "unknown_command":
		_expect(fetched.is_empty(), "unknown command supplies no verdict")
		_expect(var_to_bytes(provider.call("read", port, intent)) == var_to_bytes(validated), "unknown command does not forge/consume valid native record")
	else:
		_expect(fetched.is_empty(), "changed/unknown witness never reused " + mode)
		_expect((provider.call("read", port, intent) as Dictionary).is_empty(), "miss consumes old record " + mode)
		var original_full: Dictionary = track.call("_v076_prepare_visible_acquisition_body", intent, {}) as Dictionary
		var fallback_full: Dictionary = track.call("prepare_visible_acquisition_v1", intent) as Dictionary
		_expect(var_to_bytes(fallback_full) == var_to_bytes(original_full), "miss preserves exact original FULL report/reason " + mode)
	_expect(_authority(owner) == authority_before, "reuse read/fault has zero authority mutation " + mode)
	# Other cases never wrote the policy; do not touch readonly const Arrays.
	_expect(not policy_changed or not policy.is_read_only(), "changed writable policy remains restorable " + mode)
	if policy_changed and not policy.is_read_only():
		policy.assign(policy_backup)
	(track.get_script() as Script).source_code = original_source
	track.call("_v076_clear_registration_revalidation")
	port.set("_v076_actor_atomic_depth", 0)
	port.set("_v076_registration_reuse_qualified", false)
	port.set("_v076_registration_revalidation_active", false)
	(_report["negative"] as Array).append({"case": mode, "seed_full": validated.get("accepted", false), "fetched_empty": fetched.is_empty()})

func _source_fault_pair() -> void:
	OS.set_environment(FLAG, "0")
	var original: Node = _new_owner()
	var candidate: Node = _new_owner()
	var offer: Dictionary = _offer(original, "normal_card")
	_expect(not offer.is_empty(), "native stock before source fault")
	if offer.is_empty():
		return
	var script: Script = Track
	var saved: String = script.source_code
	script.source_code = saved + "\n# source guard fault fixture, compiled body unchanged\n"
	var expected: Dictionary = original.call("acquire_track_item", offer["actor"], offer["source"]) as Dictionary
	OS.set_environment(FLAG, "1")
	var actual: Dictionary = candidate.call("acquire_track_item", offer["actor"], offer["source"]) as Dictionary
	_expect(var_to_bytes(actual) == var_to_bytes(expected), "source fault original result/reason exact")
	_expect(_authority(original) == _authority(candidate), "source fault original authority/rollback exact")
	var counters: Dictionary = candidate.get("_track_core").call("acquisition_operation_performance_snapshot") as Dictionary
	_expect(int(counters["track_acquire_prepare_scope_reuse"]["count"]) == 0, "source fault cannot reuse registration report")
	script.source_code = saved

func _install_derived_port(owner: Node) -> void:
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var port: RefCounted = DerivedPort.new(track, routers)
	owner.set("_track_port", port)
	_expect(not bool(track.call("bind_acquisition_authority_port_v1", port).get("accepted", false)), "existing derived port binding rejection preserved")

func _zero_cash_fixture(owner: Node, actor: String) -> void:
	var cash: RefCounted = ((owner.get("_acquisition_routers") as Dictionary)["cash"].get("_participants_by_actor") as Dictionary)[actor] as RefCounted
	var checkpoint: Dictionary = cash.call("capture_checkpoint_v1") as Dictionary
	checkpoint["credits"] = 0
	cash.call("rollback_v1", checkpoint)
	_expect(not bool(cash.call("normal_card_cash_quote_v1").get("credits_affordable", true)), "valid no-credit participant fixture")

func _intent(owner: Node, offer: Dictionary, kind: String) -> Dictionary:
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var port: RefCounted = owner.get("_track_port") as RefCounted
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	var source: Dictionary = track.call("visible_source_identity_v1", offer["actor"], offer["source"]) as Dictionary
	var suffix: String = (str(offer["source"]) + "|" + str(source.get("source_track_revision", 0))).sha256_text().left(24)
	var inventory: RefCounted = routers["commodity_slot" if kind == "commodity_card" else "personal_discard"] as RefCounted
	var authorization: Dictionary = Track.seal_viewer_segment_authorization_v1({
		"schema_version": Track.SCHEMA_VERSION,
		"capability_id": "capability.test.registration.%s" % suffix,
		"authorization_id": "authorization.test.registration.%s" % suffix,
		"authorization_authority_id": owner.call("_runtime_track_authorization_authority_id"),
		"authorized_actor_id": offer["actor"], "authorized_source_identity_id": source.get("source_identity_id", ""),
		"authorized_source_instance_id": offer["source"], "authorized_segment_owner_id": offer["actor"],
		"source_track_revision": source.get("source_track_revision", 0),
		"inventory_authority_id": inventory.call("acquisition_authority_id_v1"),
		"cash_authority_id": "authority.none" if kind == "commodity_card" else routers["cash"].call("acquisition_authority_id_v1"),
	})
	track.call("bind_acquisition_authority_port_v1", port)
	return track.call("build_visible_acquisition_intent_v1", "request.test.registration.%s" % suffix, offer["actor"], Track.ACTION_CLAIM_VISIBLE_COMMODITY if kind == "commodity_card" else Track.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, source, authorization) as Dictionary

func _offer(owner: Node, kind: String) -> Dictionary:
	var track: RefCounted = owner.get("_track_core") as RefCounted
	for actor: String in owner.call("player_ids") as Array:
		if kind == "normal_card" and not bool(owner.call("_normal_card_cash_quote_for_viewer", actor).get("credits_affordable", false)):
			continue
		var projection: Dictionary = track.call("player_projection_v1", actor) as Dictionary
		for item: Dictionary in projection.get("viewer_private_facts", {}).get("own_segment_items", []) as Array:
			if item.get("card_kind") != kind or not bool(item.get("claimable", false)):
				continue
			var identity: Dictionary = track.call("visible_source_identity_v1", actor, str(item.get("instance_id", ""))) as Dictionary
			if identity.get("source_kind") == kind and identity.get("segment_owner_id") == actor:
				return {"actor": actor, "source": item["instance_id"]}
	return {}

func _authority(owner: Node) -> PackedByteArray:
	# Reference readset is the previously verified original actor-scope test,
	# including all eight delegates and entire Track/Port journals, not memo internals.
	var result: Dictionary = {"players": {}, "routers": {}}
	var track: RefCounted = owner.get("_track_core") as RefCounted
	result["track"] = track.call("core_authority_v1")
	result["port_journal"] = owner.get("_track_port").call("capture_receipt_journal_v1")
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: RefCounted = routers[role] as RefCounted
		(result["routers"] as Dictionary)[role] = {"bindings": (router.get("_reservation_bindings") as Dictionary).duplicate(true), "sequence": int(router.get("_reservation_sequence"))}
	for actor: String in owner.call("player_ids") as Array:
		(result["players"] as Dictionary)[actor] = {}
		for role: String in ["cash", "personal_discard", "commodity_slot"]:
			var delegate: RefCounted = (routers[role].get("_participants_by_actor") as Dictionary)[actor] as RefCounted
			(result["players"][actor] as Dictionary)[role] = delegate.call("capture_checkpoint_v1")
	return var_to_bytes(result)

func _delta_count(before: Dictionary, after: Dictionary, section: String) -> int:
	return int(after[section]["count"]) - int(before[section]["count"])

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("V076_NATIVE_REGISTRATION_REUSE_CHECK_FAIL|" + label)
