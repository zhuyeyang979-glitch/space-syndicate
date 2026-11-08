extends "res://tests/v076_ai_available_same_call_read_scope_component.gd"

# UNAPPLIED component draft. The parent owns real Main setup, source binding,
# full-plan DTO parity, one typed queue command and publication teardown.
# Added projection mutations below are isolated component fixtures, never
# natural gameplay. No project source, manifest or authority is persisted.
const ReuseActual := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")

class ProjectionProbeOwner:
	extends "res://scripts/v075_runtime/v075_runtime_owner.gd"
	var supplied_projection: Dictionary = {}
	var projection_reads: int = 0
	func _dbg_projection(_actor_id: String) -> Dictionary:
		projection_reads += 1
		return supplied_projection.duplicate(true)

class OpaqueProbe:
	extends RefCounted
	var string_reads: int = 0
	func _to_string() -> String:
		string_reads += 1
		return "opaque_component_probe"

var _dbg_contract_done := false
var _dbg_contract_rows: Array[Dictionary] = []
var _dbg_contract_start_checks := 0
var _dbg_contract_start_failures := 0
var _dbg_contract_saved_flags: Dictionary = {}
var _dbg_contract_typed_attempts := 0
var _dbg_contract_typed_accepted := 0

func _finish() -> void:
	if not _dbg_contract_done:
		_dbg_contract_done = true
		_dbg_contract_start_checks = _checks
		_dbg_contract_start_failures = _failures.size()
		if is_instance_valid(_owner) and _owner.has_method("_v076_ai_available_capture_dbg_cards") and _owner.has_method("_v076_ai_available_hand_card"):
			_dbg_contract_saved_flags = {
				"read_scope": _owner.get("_v076_ai_available_read_scope_enabled"),
				"dbg_reuse": _owner.get("_v076_ai_dbg_card_reuse_enabled"),
			}
			_owner.set("_v076_ai_available_read_scope_enabled", true)
			_owner.set("_v076_ai_dbg_card_reuse_enabled", true)
			await _run_dbg_card_contract()
			_owner.set("_v076_ai_available_read_scope_enabled", _dbg_contract_saved_flags["read_scope"])
			_owner.set("_v076_ai_dbg_card_reuse_enabled", _dbg_contract_saved_flags["dbg_reuse"])
		else:
			_expect(false, "new one-file DBG card capture and hand-card helpers are installed")
		_persist_dbg_contract()
	await super._finish()

func _run_dbg_card_contract() -> void:
	var players: Array = _owner.call("player_ids") as Array
	var local := str(_owner.call("local_player_id"))
	var other := ""
	for value: Variant in players:
		if str(value) != local:
			other = str(value)
			break
	_expect(not other.is_empty(), "real Main supplies a second actor for privacy checks")
	if other.is_empty():
		return
	var local_projection: Dictionary = _owner.call("_dbg_projection", local) as Dictionary
	var other_projection: Dictionary = _owner.call("_dbg_projection", other) as Dictionary
	var local_facts := local_projection.get("facts", {}) as Dictionary
	var other_facts := other_projection.get("facts", {}) as Dictionary
	var hand_card := _first_row(local_facts.get("hand", []) as Array)
	var escrow_card := _first_row(local_facts.get("committed_escrow", []) as Array)
	var other_hand := _first_row(other_facts.get("hand", []) as Array)
	_expect(not hand_card.is_empty() and not other_hand.is_empty(), "actual native hands supply known lookup cards")
	_expect(not escrow_card.is_empty(), "parent's real typed commit supplies native committed escrow")
	if hand_card.is_empty() or other_hand.is_empty() or escrow_card.is_empty():
		return
	var hand_id := str(hand_card["instance_id"])
	var escrow_id := str(escrow_card["instance_id"])
	var other_id := str(other_hand["instance_id"])
	var authority_before := _authority_bytes()
	_owner.call("_clear_v075_submission_caches")
	_owner.set("_v076_ai_dbg_card_reuse_enabled", false)
	var off_prior: Dictionary = _owner.call("_v076_ai_available_open_read_scope", local) as Dictionary
	var disabled_hand: Variant = _owner.call("_v076_ai_available_hand_card", local, hand_id)
	var reference_hand: Dictionary = _owner.call("_card_in_hand", local, hand_id) as Dictionary
	_expect(disabled_hand == null, "new card reuse off returns null and leaves original hand producer available")
	_owner.call("_v076_ai_available_close_read_scope", off_prior)

	_owner.call("_clear_v075_submission_caches")
	_owner.set("_v076_ai_dbg_card_reuse_enabled", true)
	var perf_before := _perf_leaf("ai_available_scope_dbg_native")
	var prior: Dictionary = _owner.call("_v076_ai_available_open_read_scope", local) as Dictionary
	var reused_hand: Variant = _owner.call("_v076_ai_available_hand_card", local, hand_id)
	var issued: Dictionary = _owner.get("_v076_ai_available_read_record") as Dictionary
	var projection_identity: Variant = issued.get("dbg_projection")
	var reused_queued: Dictionary = _owner.call("_v076_ai_available_queued_card", local, escrow_id) as Dictionary
	var hand_excludes_escrow: Variant = _owner.call("_v076_ai_available_hand_card", local, escrow_id)
	_expect(reused_hand is Dictionary and var_to_bytes(reused_hand) == var_to_bytes(reference_hand), "new native hand-only result exactly equals live reference")
	_expect(var_to_bytes(reused_queued) == var_to_bytes(escrow_card), "same capture supplies original first-match queued escrow card")
	_expect(hand_excludes_escrow is Dictionary and (hand_excludes_escrow as Dictionary).is_empty(), "hand-only lookup excludes real committed escrow")
	_expect(Frozen.is_frozen_data(projection_identity), "actual shared captured projection is recursively readonly")
	_expect(is_same(projection_identity, (_owner.get("_v076_ai_available_read_record") as Dictionary).get("dbg_projection")), "hand plus queued helper keep one capture identity")
	_expect(_perf_leaf("ai_available_scope_dbg_native") - perf_before == 1, "real native hand and queued lookups issue exactly one DBG projection")
	var missing: Variant = _owner.call("_v076_ai_available_hand_card", local, "card.missing.dbg_reuse_component")
	_expect(missing is Dictionary and (missing as Dictionary).is_empty(), "known native capture distinguishes absent card from fallback")
	var cross: Variant = _owner.call("_v076_ai_available_hand_card", other, other_id)
	_expect(cross == null, "cross-actor helper refuses another actor's captured private hand")
	_expect(is_same(projection_identity, (_owner.get("_v076_ai_available_read_record") as Dictionary).get("dbg_projection")), "cross-actor refusal leaves original captured identity intact")
	var nested_prior: Dictionary = _owner.call("_v076_ai_available_open_read_scope", other) as Dictionary
	var nested: Variant = _owner.call("_v076_ai_available_hand_card", other, other_id)
	_expect(nested is Dictionary and var_to_bytes(nested) == var_to_bytes(other_hand), "nested actor gets its own native card")
	_owner.call("_v076_ai_available_close_read_scope", nested_prior)
	_expect(bool(_owner.call("_v076_ai_available_scope_matches", local)) and is_same(projection_identity, (_owner.get("_v076_ai_available_read_record") as Dictionary).get("dbg_projection")), "nested close restores exact outer native capture")
	_owner.call("_v076_ai_available_close_read_scope", prior)
	_expect((_owner.get("_v076_ai_available_read_scope") as Dictionary).is_empty() and (_owner.get("_v076_ai_available_read_record") as Dictionary).is_empty(), "closed native query retains no DBG card capture")
	_expect(_authority_bytes() == authority_before, "hand-only/cross-actor/nested queries leave complete parent authority bytes unchanged")
	_dbg_contract_rows.append({"case": "ACTUAL_NATIVE_HAND_AND_ESCROW", "fixture": false, "native_projection_delta": _perf_leaf("ai_available_scope_dbg_native") - perf_before, "hand_instance": hand_id, "escrow_instance": escrow_id})

	_run_projection_fixtures(local, local_projection, hand_card, escrow_card)
	_compare_available(local, "BEFORE_SECOND_REAL_COMMIT")

	# Actual Main typed command after every advisory/fixture scope is closed.
	var before_queue: Array = ((_owner.get("_queued_by_player") as Dictionary).get(local, []) as Array).duplicate(true)
	var legal: Array = _owner.call("legal_card_actions", local) as Array
	var available: Array = _owner.call("_auto_available_actions", local, before_queue, legal) as Array
	var selected: Dictionary = {}
	for value: Variant in available:
		if value is Dictionary and str((value as Dictionary).get("action_domain", "facility")) == "facility":
			selected = value as Dictionary
			break
	_expect(not selected.is_empty(), "current real Main offers a second payable facility action")
	if selected.is_empty():
		return
	var selected_id := str(selected.get("card_instance_id", ""))
	var before_prior: Dictionary = _owner.call("_v076_ai_available_open_read_scope", local) as Dictionary
	_owner.call("_v076_ai_available_hand_card", local, selected_id)
	var before_record: Dictionary = _owner.get("_v076_ai_available_read_record") as Dictionary
	var before_projection: Dictionary = (before_record.get("dbg_projection", {}) as Dictionary).duplicate(true)
	_owner.call("_v076_ai_available_close_read_scope", before_prior)
	_dbg_contract_typed_attempts += 1
	var receipt: Dictionary = _intent("card.queue", {"card_instance_id": selected_id, "target_slot_id": str(selected.get("target_slot_id", ""))})
	_expect(bool(receipt.get("accepted", false)), "second real typed card.queue commit accepts after advisory teardown")
	_expect((_owner.get("_v076_ai_available_read_scope") as Dictionary).is_empty() and (_owner.get("_v076_ai_available_read_record") as Dictionary).is_empty(), "typed commit executes without a retained query capture")
	if not bool(receipt.get("accepted", false)):
		_dbg_contract_rows.append({"case": "SECOND_REAL_COMMIT", "fixture": false, "accepted": false, "reason_code": receipt.get("reason_code", "")})
		return
	_dbg_contract_typed_accepted += 1
	var after_prior: Dictionary = _owner.call("_v076_ai_available_open_read_scope", local) as Dictionary
	var post_hand: Variant = _owner.call("_v076_ai_available_hand_card", local, selected_id)
	var post_queued: Dictionary = _owner.call("_v076_ai_available_queued_card", local, selected_id) as Dictionary
	var after_record: Dictionary = _owner.get("_v076_ai_available_read_record") as Dictionary
	var after_projection := after_record.get("dbg_projection", {}) as Dictionary
	var after_queue: Array = ((_owner.get("_queued_by_player") as Dictionary).get(local, []) as Array).duplicate(true)
	_expect(not is_same(before_record, after_record) and var_to_bytes(before_projection) != var_to_bytes(after_projection), "next query reconstructs a fresh real post-commit DBG projection")
	_expect(post_hand is Dictionary and (post_hand as Dictionary).is_empty() and str(post_queued.get("instance_id", "")) == selected_id, "fresh capture sees committed card in escrow and absent from hand")
	_expect(after_queue.size() == before_queue.size() + 1, "actual committed queue grows once")
	_owner.call("_v076_ai_available_close_read_scope", after_prior)
	_compare_available(local, "AFTER_SECOND_REAL_COMMIT")
	_dbg_contract_rows.append({"case": "SECOND_REAL_TYPED_COMMIT_REBUILD", "fixture": false, "intent_kind": "card.queue", "accepted": true, "before_queue_size": before_queue.size(), "after_queue_size": after_queue.size(), "new_card": selected_id, "authoritative_post_commit_facts_change": true})

	# Parent paused before invoking this final hook. Drain only its production
	# publication path, then verify teardown has not changed post-commit authority.
	var before_drain := _authority_bytes()
	var deadline := Time.get_ticks_msec() + 30000
	while bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) and Time.get_ticks_msec() < deadline:
		_flow.call("_process", 0.0)
		await process_frame
	_expect(not bool((_flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)), "second genuine commit's original publication FIFO drains")
	_expect(_authority_bytes() == before_drain, "paused drain after second commit preserves complete rule state")

func _run_projection_fixtures(actor: String, original: Dictionary, hand: Dictionary, escrow: Dictionary) -> void:
	var probe := ProjectionProbeOwner.new()
	root.add_child(probe)
	probe.process_mode = Node.PROCESS_MODE_DISABLED
	probe.set("_dbg_by_player", {actor: (_owner.get("_dbg_by_player") as Dictionary)[actor]})
	probe.set("_phase", "submission")
	probe.set("_v076_ai_available_read_scope_enabled", true)
	probe.set("_v076_ai_dbg_card_reuse_enabled", true)
	var first_hand := hand.duplicate(true)
	var second_hand := hand.duplicate(true)
	var first_escrow := escrow.duplicate(true)
	var second_escrow := escrow.duplicate(true)
	for card: Dictionary in [first_hand, second_hand, first_escrow, second_escrow]:
		card["instance_id"] = "card.component.duplicate_shared"
	first_hand["component_fixture_row"] = "first_hand"
	second_hand["component_fixture_row"] = "second_hand"
	first_escrow["component_fixture_row"] = "first_escrow"
	second_escrow["component_fixture_row"] = "second_escrow"
	var duplicate_projection := original.duplicate(true)
	var duplicate_facts := duplicate_projection.get("facts", {}) as Dictionary
	duplicate_facts["hand"] = [first_hand, second_hand]
	duplicate_facts["committed_escrow"] = [first_escrow, second_escrow]
	probe.supplied_projection = duplicate_projection
	var prior: Dictionary = probe.call("_v076_ai_available_open_read_scope", actor) as Dictionary
	var hand_result: Variant = probe.call("_v076_ai_available_hand_card", actor, "card.component.duplicate_shared")
	var queued_result: Dictionary = probe.call("_v076_ai_available_queued_card", actor, "card.component.duplicate_shared") as Dictionary
	_expect(hand_result is Dictionary and var_to_bytes(hand_result) == var_to_bytes(first_hand), "component fixture: duplicate hand ID preserves first hand row")
	_expect(var_to_bytes(queued_result) == var_to_bytes(first_escrow), "component fixture: duplicate queued ID preserves first escrow row before hand")
	_expect(probe.projection_reads == 1, "component fixture: hand and queued lookup share one producer call")
	if hand_result is Dictionary:
		(hand_result as Dictionary)["component_fixture_row"] = "mutated_return_only"
	var second_read: Variant = probe.call("_v076_ai_available_hand_card", actor, "card.component.duplicate_shared")
	_expect(second_read is Dictionary and var_to_bytes(second_read) == var_to_bytes(first_hand), "component fixture: returned card cannot mutate captured readonly source")
	probe.call("_v076_ai_available_close_read_scope", prior)
	_expect((probe.get("_v076_ai_available_read_scope") as Dictionary).is_empty() and (probe.get("_v076_ai_available_read_record") as Dictionary).is_empty(), "component fixture scope closes without residue")
	_dbg_contract_rows.append({"case": "DUPLICATE_AND_ZONE_FIRST_MATCH", "fixture": true, "producer_calls": probe.projection_reads, "scope": "isolated derived Owner with original native DBG producer identity; copied projection zones only"})

	var opaque := OpaqueProbe.new()
	var opaque_projection := original.duplicate(true)
	opaque_projection["component_unknown_opaque"] = opaque
	var wrong_schema := original.duplicate(true)
	wrong_schema["schema_id"] = "UNKNOWN_COMPONENT_SCHEMA"
	var bad_escrow := original.duplicate(true)
	(bad_escrow.get("facts", {}) as Dictionary)["committed_escrow"] = 42
	var bad_escrow_row := original.duplicate(true)
	(bad_escrow_row.get("facts", {}) as Dictionary)["committed_escrow"] = [42]
	for fixture: Dictionary in [{"label": "opaque_object", "projection": opaque_projection}, {"label": "unknown_schema", "projection": wrong_schema}, {"label": "malformed_escrow_zone", "projection": bad_escrow}, {"label": "malformed_escrow_row", "projection": bad_escrow_row}]:
		probe.supplied_projection = fixture["projection"] as Dictionary
		probe.projection_reads = 0
		probe.call("_clear_v075_submission_caches")
		var failed_prior: Dictionary = probe.call("_v076_ai_available_open_read_scope", actor) as Dictionary
		var declined: Variant = probe.call("_v076_ai_available_hand_card", actor, str(hand["instance_id"]))
		var failed_record: Dictionary = probe.get("_v076_ai_available_read_record") as Dictionary
		_expect(declined == null and bool(failed_record.get("dbg_card_capture_failed", false)), "component fixture %s: unknown capture records failure and returns live-fallback sentinel" % str(fixture["label"]))
		var before_live := probe.projection_reads
		var live_result: Dictionary = probe.call("_card_in_hand", actor, str(hand["instance_id"])) as Dictionary
		_expect(var_to_bytes(live_result) == var_to_bytes(hand) and probe.projection_reads == before_live + 1, "component fixture %s: original valid hand read still executes live" % str(fixture["label"]))
		var declined_again: Variant = probe.call("_v076_ai_available_hand_card", actor, str(hand["instance_id"]))
		_expect(declined_again == null and probe.projection_reads == before_live + 1, "component fixture %s: failed capture is not repeatedly rebuilt in same query" % str(fixture["label"]))
		probe.call("_v076_ai_available_close_read_scope", failed_prior)
		_expect((probe.get("_v076_ai_available_read_scope") as Dictionary).is_empty() and (probe.get("_v076_ai_available_read_record") as Dictionary).is_empty(), "component fixture %s: failed scope is fully released" % str(fixture["label"]))
		_dbg_contract_rows.append({"case": str(fixture["label"]), "fixture": true, "producer_calls": probe.projection_reads, "hand_live_baseline_defined": true, "malformed_escrow_is_not_sent_to_legacy_queued_lookup": true})
	_expect(opaque.string_reads == 0, "unknown Object is rejected without calling string conversion")
	# A distinct scope after a failure must be allowed to capture valid data again.
	probe.supplied_projection = original.duplicate(true)
	probe.projection_reads = 0
	probe.call("_clear_v075_submission_caches")
	var recovered_prior: Dictionary = probe.call("_v076_ai_available_open_read_scope", actor) as Dictionary
	var recovered: Variant = probe.call("_v076_ai_available_hand_card", actor, str(hand["instance_id"]))
	_expect(recovered is Dictionary and var_to_bytes(recovered) == var_to_bytes(hand) and probe.projection_reads == 1, "new query discards failed marker and captures fresh supported data")
	probe.call("_v076_ai_available_close_read_scope", recovered_prior)
	probe.queue_free()

func _compare_available(actor: String, label: String) -> void:
	var before := _authority_bytes()
	var queue: Array = ((_owner.get("_queued_by_player") as Dictionary).get(actor, []) as Array).duplicate(true)
	var legal: Array = _owner.call("legal_card_actions", actor) as Array
	_owner.call("_clear_v075_submission_caches")
	_owner.set("_v076_ai_dbg_card_reuse_enabled", false)
	var off_started := Time.get_ticks_usec()
	var off: Array = _owner.call("_auto_available_actions", actor, queue, legal) as Array
	var off_usec := Time.get_ticks_usec() - off_started
	_owner.call("_clear_v075_submission_caches")
	_owner.set("_v076_ai_dbg_card_reuse_enabled", true)
	var on_started := Time.get_ticks_usec()
	var on: Array = _owner.call("_auto_available_actions", actor, queue, legal) as Array
	var on_usec := Time.get_ticks_usec() - on_started
	_expect(var_to_bytes(off) == var_to_bytes(on), "%s: complete ordered available option DTO bytes match reuse off/on" % label)
	_expect(_authority_bytes() == before, "%s: both availability queries preserve complete authority bytes" % label)
	_expect((_owner.get("_v076_ai_available_read_scope") as Dictionary).is_empty() and (_owner.get("_v076_ai_available_read_record") as Dictionary).is_empty(), "%s: full availability return holds no live capture" % label)
	_dbg_contract_rows.append({"case": label, "fixture": false, "queue_size": queue.size(), "legal_count": legal.size(), "off_options": off.size(), "on_options": on.size(), "off_usec": off_usec, "on_usec": on_usec, "timing_scope": "component same-call query only; no frame-performance acceptance"})

func _first_row(rows: Array) -> Dictionary:
	for value: Variant in rows:
		if value is Dictionary and not str((value as Dictionary).get("instance_id", "")).is_empty():
			return (value as Dictionary).duplicate(true)
	return {}

func _perf_leaf(section: String) -> int:
	return int(((_owner.call("combat_projection_performance_snapshot") as Dictionary).get(section, {}) as Dictionary).get("count", 0))

func _persist_dbg_contract() -> void:
	var path := OS.get_environment("V076_AI_DBG_REUSE_CONTRACT_OUTPUT").replace("\\", "/")
	if path.is_empty():
		var parent_path := OS.get_environment("V076_AI_AVAILABLE_SCOPE_OUTPUT").replace("\\", "/")
		path = parent_path.get_base_dir().path_join("dbg-card-reuse-contract.json")
	var valid_path := path.is_absolute_path() and path.to_lower().begins_with("e:/spacesyndicatedata/")
	_expect(valid_path and not FileAccess.file_exists(path), "fresh explicit E output for added DBG card contract")
	var file: FileAccess = null
	if valid_path and not FileAccess.file_exists(path):
		file = FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "added contract report is writable")
	var added_failures: Array[String] = []
	for index: int in range(_dbg_contract_start_failures, _failures.size()):
		added_failures.append(_failures[index])
	var extra := {
		"schema": "V076SingleQueryDBGCardReuseAddedContractDraftV1",
		"status": "PASS" if added_failures.is_empty() else "FAIL",
		"checks": _checks - _dbg_contract_start_checks,
		"failures": added_failures,
		"cases": _dbg_contract_rows,
		"runtime_source_sha256": FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd"),
		"parent_driver_source_sha256": FileAccess.get_sha256("res://tests/v076_ai_available_same_call_read_scope_component.gd"),
		"added_driver_source_sha256": (get_script() as Script).source_code.sha256_text(),
		"parent_checks_before_added_contract": _dbg_contract_start_checks,
		"fixture_scope": "projection probe Owner is separate from real Main; no fixture data reaches a real typed commit",
		"natural_gameplay": false,
		"performance_acceptance": false,
		"natural_frame_acceptance": false,
		"source_or_manifest_write_count": 0,
		"additional_real_typed_command_count": _dbg_contract_typed_attempts,
		"additional_real_typed_command_accepted_count": _dbg_contract_typed_accepted,
		"real_authority_snapshot_fields": "same complete parent _authority_bytes contract",
		"new_switch": "_v076_ai_dbg_card_reuse_enabled",
		"env_switch": "V076_AI_DBG_CARD_REUSE",
	}
	_report["additional_dbg_card_contract"] = extra
	if file != null:
		file.store_string(JSON.stringify(extra, "\t", true))
		file.close()
	print("V076_AI_DBG_CARD_REUSE_ADDED_CONTRACT|status=%s|checks=%d|failures=%s" % [extra["status"], extra["checks"], JSON.stringify(added_failures)])
