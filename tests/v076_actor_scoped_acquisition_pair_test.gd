extends SceneTree

const Candidate := preload("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
const Original := preload("res://tests/fixtures/v073_actor_acquisition_baseline_classless.gd")
const ActorCheckpoint := preload("res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd")
var _checks: int = 0
var _failures: Array[String] = []
var _report: Dictionary = {"scope": "typed component, not natural gameplay or FPS", "cases": [], "timing": []}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var current: Node = Candidate.new()
	var reference: Node = Original.new()
	root.add_child(current)
	root.add_child(reference)
	current.process_mode = Node.PROCESS_MODE_DISABLED
	reference.process_mode = Node.PROCESS_MODE_DISABLED
	_expect(bool(current.call("start_new_game", 8, 900626424, true, false).get("accepted", false)), "native eight-seat component genesis")
	_expect(bool(reference.call("start_new_game", 8, 900626424, true, false).get("accepted", false)), "whole original eight-seat genesis")
	_expect(_authority(current) == _authority(reference), "complete initial authority bytes equal without normalization")
	for kind: String in ["normal_card", "commodity_card"]:
		var offer: Dictionary = _offer(current, kind)
		_expect(not offer.is_empty(), "existing stock contains " + kind)
		if offer.is_empty():
			continue
		var actor: String = offer["actor"]
		var roles: Array[String] = []
		roles.assign(["cash", "personal_discard"] if kind == "normal_card" else ["commodity_slot"])
		_capture_and_negative_cases(current, actor, roles)
		var requirements: Array = []
		for role: String in roles:
			requirements.append({"participant_role": role})
		var participant_before: PackedByteArray = _participant_authority(current)
		var port: RefCounted = current.get("_track_port") as RefCounted
		var original_port: RefCounted = reference.get("_track_port") as RefCounted
		var reference_backup: Dictionary = original_port.call("_capture_participant_checkpoints", requirements) as Dictionary
		port.set("_v076_actor_atomic_depth", 1)
		var candidate_backup: Dictionary = ActorCheckpoint.capture(port, requirements, actor).get("result", {}) as Dictionary
		port.set("_v076_actor_atomic_depth", 0)
		_expect(bool(reference_backup.get("accepted", false)) and bool(candidate_backup.get("accepted", false)), "true rollback captures both original and actor backups " + kind)
		var before_count: int = int(port.call("v076_actor_checkpoint_capture_performance_snapshot")["scoped_capture"]["count"])
		var started: int = Time.get_ticks_usec()
		var expected: Dictionary = reference.call("acquire_track_item", actor, offer["source"]) as Dictionary
		var original_usec: int = Time.get_ticks_usec() - started
		started = Time.get_ticks_usec()
		var actual: Dictionary = current.call("acquire_track_item", actor, offer["source"]) as Dictionary
		var candidate_usec: int = Time.get_ticks_usec() - started
		_expect(var_to_bytes(actual) == var_to_bytes(expected), "whole original acquisition receipt exact " + kind)
		_expect(bool(actual.get("accepted", false)), "existing normal acquisition commits " + kind)
		_expect(_authority(current) == _authority(reference), "all eight actors, Track, journals and fees equal " + kind)
		var after_count: int = int(port.call("v076_actor_checkpoint_capture_performance_snapshot")["scoped_capture"]["count"])
		_expect(after_count == before_count + 1, "normal Owner is wired to one native actor capture " + kind)
		(_report["timing"] as Array).append({"kind": kind, "reference_whole_acquire_usec": original_usec, "candidate_whole_acquire_usec": candidate_usec, "capture_counters": port.call("v076_actor_checkpoint_capture_performance_snapshot")})
		# A repeat uses the original missing/committed source guards and must not
		# change any authority or debit a second fee.
		var before: PackedByteArray = _authority(current)
		var repeat_expected: Dictionary = reference.call("acquire_track_item", actor, offer["source"]) as Dictionary
		var repeat_actual: Dictionary = current.call("acquire_track_item", actor, offer["source"]) as Dictionary
		_expect(var_to_bytes(repeat_actual) == var_to_bytes(repeat_expected), "repeat original reason exact " + kind)
		_expect(_authority(current) == before, "repeat does not mutate authority " + kind)
		_expect(_authority(current) == _authority(reference), "repeat keeps complete pair equal " + kind)
		_expect(_participant_authority(current) != participant_before, "real native purchase mutates fee/destination participant authority " + kind)
		# Contract-only rollback of the complete participant subtree after a real
		# commit. This is not a player undo: Track/Port committed receipts stay intact.
		# Both sides invoke the original Router rollback implementation, with the
		# original all-actor checkpoint versus the actor-only complete checkpoint.
		_restore_participants(reference_backup, "original full " + kind)
		_restore_participants(candidate_backup, "candidate scoped " + kind)
		_expect(_participant_authority(current) == participant_before, "real mutated native participants restore complete original bytes " + kind)
		_expect(_participant_authority(reference) == participant_before, "whole original participants restore the same original bytes " + kind)
		_expect(_authority(current) == _authority(reference), "true rollback pair preserves Track journal and all eight actor bytes " + kind)
	_report["checks"] = _checks
	_report["failures"] = _failures
	_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	var evidence: String = OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT")
	if evidence.is_empty():
		_expect(false, "guarded evidence root supplied")
	else:
		var file: FileAccess = FileAccess.open(evidence.path_join("actor-scoped-acquisition-parity.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_report, "\t", true))
	print("V076_ACTOR_SCOPED_ACQUISITION_PAIR|status=%s|checks=%d|failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _capture_and_negative_cases(owner: Node, actor: String, roles: Array[String]) -> void:
	var port: RefCounted = owner.get("_track_port") as RefCounted
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	var requirements: Array = []
	for role: String in roles:
		requirements.append({"participant_role": role})
	var before: PackedByteArray = _authority(owner)
	var started: int = Time.get_ticks_usec()
	var full: Dictionary = port.call("_capture_participant_checkpoints", requirements) as Dictionary
	var full_usec: int = Time.get_ticks_usec() - started
	# Unit-only non-authority entry-depth setup. Production takes this value
	# exclusively inside the synchronous native atomic prepare/commit method.
	port.set("_v076_actor_atomic_depth", 1)
	var narrow: Dictionary = ActorCheckpoint.capture(port, requirements, actor)
	_expect(bool(narrow.get("scoped", false)), "native same-call capture eligible " + str(roles))
	var result: Dictionary = narrow.get("result", {}) as Dictionary
	_expect(bool(result.get("accepted", false)), "narrow original delegate capture accepted")
	var full_rows: Dictionary = full.get("checkpoints", {}) as Dictionary
	var rows: Dictionary = result.get("checkpoints", {}) as Dictionary
	for role: String in roles:
		var router: RefCounted = routers[role] as RefCounted
		var id: String = str(router.get_instance_id())
		var full_checkpoint: Dictionary = full_rows[id]["checkpoint"] as Dictionary
		var checkpoint: Dictionary = rows.get(id, {}).get("checkpoint", {}) as Dictionary
		_expect(checkpoint.get("delegates", {}).size() == 1, "only selected native delegate is copied " + role)
		_expect(var_to_bytes(checkpoint.get("delegates", {}).get(actor)) == var_to_bytes(full_checkpoint["delegates"][actor]), "complete selected typed original checkpoint exact " + role)
		_expect(var_to_bytes(checkpoint.get("reservation_bindings")) == var_to_bytes(full_checkpoint["reservation_bindings"]), "global router journal exact " + role)
		_expect(checkpoint.get("reservation_sequence") == full_checkpoint["reservation_sequence"], "global router sequence exact " + role)
		var rolled: Dictionary = router.call("rollback_v1", checkpoint) as Dictionary
		_expect(bool(rolled.get("accepted", false)), "original rollback consumes complete selected checkpoint " + role)
	_expect(_authority(owner) == before, "capture and selected no-op rollback leave all authority exact")
	(_report["timing"] as Array).append({"kind": "capture_pair", "roles": roles, "original_full_capture_usec": full_usec, "native_guard_usec": narrow.get("guard_usec"), "native_scoped_capture_usec": narrow.get("capture_usec")})
	# Unknown actor and public split entry retain the original full fallback.
	_expect(not bool(ActorCheckpoint.capture(port, requirements, "player.unknown").get("scoped", false)), "unknown actor falls back")
	port.set("_v076_actor_atomic_depth", 0)
	_expect(not bool(ActorCheckpoint.capture(port, requirements, actor).get("scoped", false)), "public split prepare does not receive narrow checkpoints")
	port.set("_v076_actor_atomic_depth", 2)
	_expect(not bool(ActorCheckpoint.capture(port, requirements, actor).get("scoped", false)), "reentrant acquisition retains original fallback")
	port.set("_v076_actor_atomic_depth", 1)
	var cash_router: RefCounted = routers["cash"] as RefCounted
	var cash_roster: Dictionary = cash_router.get("_participants_by_actor") as Dictionary
	var others: Array = cash_roster.keys()
	others.erase(actor)
	var other: String = others.front()
	var saved: Variant = cash_roster[other]
	cash_roster[other] = cash_roster[actor]
	_expect(not bool(ActorCheckpoint.capture(port, requirements, actor).get("scoped", false)), "publicly possible repeated delegate Object is rejected")
	cash_roster[other] = saved
	var selected_cash: RefCounted = cash_roster[actor] as RefCounted
	var saved_commits: Variant = selected_cash.get("_commits")
	var typed_object_commits: Dictionary[String, Object] = {}
	selected_cash.set("_commits", typed_object_commits)
	_expect(not bool(ActorCheckpoint.capture(port, requirements, actor).get("scoped", false)), "typed Object metadata in participant journal falls back even when empty")
	selected_cash.set("_commits", saved_commits)
	var cores: Dictionary = (routers["commodity_slot"] as RefCounted).get("_participants_by_actor") as Dictionary
	var other_core: RefCounted = cores[other] as RefCounted
	var saved_state: Variant = other_core.get("_state")
	var malformed: Dictionary = (saved_state as Dictionary).duplicate(true)
	malformed["owner_player_id"] = "player.unknown"
	other_core.set("_state", malformed)
	_expect(not bool(ActorCheckpoint.capture(port, requirements, actor).get("scoped", false)), "malformed unrelated owner identity falls back")
	other_core.set("_state", saved_state)
	port.set("_v076_actor_atomic_depth", 0)
	_expect(_authority(owner) == before, "negative qualification probes restore exact authority")

func _restore_participants(backup: Dictionary, label: String) -> void:
	var rows: Dictionary = backup.get("checkpoints", {}) as Dictionary
	for id: Variant in rows:
		var row: Dictionary = rows[id] as Dictionary
		var participant: RefCounted = row.get("participant") as RefCounted
		var result: Dictionary = participant.call("rollback_v1", row.get("checkpoint", {}) as Dictionary) as Dictionary
		_expect(bool(result.get("accepted", false)), "original native rollback accepts real changed checkpoint " + label)

func _participant_authority(owner: Node) -> PackedByteArray:
	var state: Dictionary = bytes_to_var(_authority(owner)) as Dictionary
	return var_to_bytes({"players": state["players"], "routers": state["routers"]})
func _offer(owner: Node, kind: String) -> Dictionary:
	var track: RefCounted = owner.get("_track_core") as RefCounted
	for actor: String in owner.call("player_ids") as Array:
		var projection: Dictionary = track.call("player_projection_v1", actor) as Dictionary
		# Same authoritative viewer-private shape read by actual V073 acquisition.
		var private_facts: Dictionary = projection.get("viewer_private_facts", {}) as Dictionary
		var items: Array = private_facts.get("own_segment_items", []) as Array
		if kind == "normal_card":
			var quote: Dictionary = owner.call("_normal_card_cash_quote_for_viewer", actor) as Dictionary
			if not bool(quote.get("credits_affordable", false)):
				continue
		for item: Dictionary in items:
			if item.get("card_kind") != kind or not bool(item.get("claimable", false)):
				continue
			var source_id: String = str(item.get("instance_id", ""))
			var identity: Dictionary = track.call("visible_source_identity_v1", actor, source_id) as Dictionary
			if source_id.is_empty() or identity.get("source_kind") != kind or identity.get("source_instance_id") != source_id or identity.get("segment_owner_id") != actor:
				continue
			return {"actor": actor, "source": source_id}
	return {}

func _authority(owner: Node) -> PackedByteArray:
	var result: Dictionary = {"players": {}, "routers": {}}
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var port: RefCounted = owner.get("_track_port") as RefCounted
	result["track"] = track.call("core_authority_v1")
	result["port_journal"] = port.call("capture_receipt_journal_v1")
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

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("V076_ACTOR_SCOPED_CHECK_FAIL|" + label)
