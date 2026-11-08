extends "res://tests/v076_actor_scoped_acquisition_pair_test.gd"

# Component only. This is not Main, player UI, whole-run resume, frame-time QA,
# or whole-run recovery. Root must separately run the Main / Owner restore path.
const SaveParticipants := preload(
	"res://scripts/v076/economy/v076_native_acquisition_participant_save_candidate.gd"
)
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const DeckCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const AcquisitionPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const PureWire := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
var _component_report: Dictionary = {
	"scope": "acquisition participant component only",
	"natural_gameplay": false,
	"whole_run_resume_validated": false,
	"original_track_fresh_save_restore": true,
	"cases": [],
}


func _run() -> void:
	var source: V073SampleRuntimeOwner = Candidate.new()
	root.add_child(source)
	source.process_mode = Node.PROCESS_MODE_DISABLED
	_expect(source.start_new_game(8, 900626424, true, false).get("accepted", false),
		"eight-seat existing genesis for typed participant component")
	for kind: String in ["normal_card", "commodity_card"]:
		var offer: Dictionary = _offer(source, kind)
		_expect(not offer.is_empty(), "seed stock offers " + kind)
		if offer.is_empty():
			_finish()
			return
		var receipt: Dictionary = source.acquire_track_item(offer.actor, offer.source)
		_expect(receipt.get("accepted", false), "actual original acquisition commits " + kind)
	var source_before: PackedByteArray = _pure_authority(source)
	var captured: Dictionary = SaveParticipants.capture_acquisition_participants(source)
	_expect(captured.get("accepted", false),
		"capture succeeds after actual original normal purchase and commodity claim")
	_expect(_pure_authority(source) == source_before, "capture leaves all acquisition rule ledgers unchanged")
	if not captured.get("accepted", false):
		_component_report["capture_reason"] = captured.get("reason_code", "")
		_finish()
		return
	var section: Dictionary = captured.section
	_expect(PureWire.pure(section), "section has no Object/float/checkpoint capability")
	var section_bytes: PackedByteArray = var_to_bytes(section)
	var graph: Dictionary = _fresh_domains(source)
	if graph.is_empty():
		_finish()
		return
	var fresh_track: TrackCore = graph.track
	var fresh_dbg: Dictionary = graph.dbg
	var staged: Dictionary = SaveParticipants.stage_acquisition_participants(
		section, fresh_track, fresh_dbg, source._player_ids, source._batch_number
	)
	_expect(staged.get("accepted", false), "participants import into actual fresh objects")
	_expect(var_to_bytes(section) == section_bytes, "successful stage preserves caller section exactly")
	if not staged.get("accepted", false):
		_component_report["stage_reason"] = staged.get("reason_code", "")
		_finish()
		return
	var restored: V073SampleRuntimeOwner = _component_owner(source, graph, staged.staged)
	_expect(_pure_authority(restored) == source_before,
		"full cash/commit/reservation/discard/router/slot/DBG/Track/Port pure ledgers equal")
	for actor in source._player_ids:
		_expect(source._cash_by_player[actor] != restored._cash_by_player[actor],
			"cash Object is new for " + actor)
		for role: String in ["cash", "personal_discard", "commodity_slot"]:
			_expect(source._acquisition_routers[role]._participants_by_actor[actor]
				!= restored._acquisition_routers[role]._participants_by_actor[actor],
				"delegate Object is new for %s/%s" % [actor, role])
		_expect((restored._dbg_by_player[actor] as DeckCore)._commodity_install_issued_checkpoints.is_empty(),
			"fresh DBG does not import issued checkpoint cache for " + actor)
	_expect(source._track_port != restored._track_port, "Port Object is new")
	for receipt: Dictionary in section.port_receipt_journal.composite_receipts:
		for row: Dictionary in receipt.participant_commits:
			var before: PackedByteArray = _pure_authority(restored)
			var replay: Dictionary = restored._acquisition_routers[row.participant_role].commit_prepared_acquisition_v1(
				row.reservation_id, receipt.track_receipt
			)
			_expect(replay.get("accepted", false)
				and TrackCore.fingerprint(replay) == row.participant_receipt_fingerprint,
				"saved router/delegate replay returns original committed receipt " + row.participant_role)
			_expect(_pure_authority(restored) == before,
				"replay does not debit/reinsert/reclaim " + row.participant_role)
		var portable_receipt: Dictionary = restored._track_port.call("receipt_v1", receipt.transaction_id)
		_expect(portable_receipt == receipt, "new Port returns exact prior composite receipt")
	var next_offer: Dictionary = _offer(restored, "normal_card")
	_expect(not next_offer.is_empty(), "another legal remaining source exists")
	if not next_offer.is_empty():
		var actor: String = next_offer.actor
		var cash_before: int = restored._cash_by_player[actor]._credits
		var next_intent: Dictionary = _next_intent(restored, next_offer)
		var acquired: Dictionary = restored._track_port.call("transact_v1", next_intent)
		_expect(acquired.get("accepted", false), "next legitimate original Port acquisition commits after fresh stage")
		_expect(restored._cash_by_player[actor]._credits == cash_before
			- Candidate.CashParticipant.NORMAL_CARD_PURCHASE_CASH_PRICE,
			"next new purchase debits precisely original fixed price")
		var after: PackedByteArray = _pure_authority(restored)
		var again: Dictionary = restored._track_port.call("transact_v1", next_intent)
		_expect(again == acquired and _pure_authority(restored) == after,
			"next original transaction replay is exactly once")
		var recaptured: Dictionary = SaveParticipants.capture_acquisition_participants(restored)
		_expect(recaptured.get("accepted", false), "new purchase remains capturable with old and new history")
	_negative_cases(source, section)
	_expect(_pure_authority(source) == source_before, "all isolated restore probes leave source unchanged")
	_component_report["section_fingerprint"] = PureWire.fingerprint(section)
	_finish()


func _fresh_domains(source: V073SampleRuntimeOwner) -> Dictionary:
	var source_track: TrackCore = source._track_core as TrackCore
	var track: TrackCore = TrackCore.new()
	var initialized: Dictionary = track.start_match(
		source._player_ids, source._seed, source._track_start_config()
	)
	_expect(initialized.get("accepted", false), "new Track genesis with same trusted fixture configuration")
	# Reuse the original portable Track save contract and original whole-state validator.
	# No source Object, old weak port, active escrow, or instance checkpoint is copied.
	var save: Dictionary = source_track.save_state_v1()
	var restored: Dictionary = track.restore_save_state_v1(save)
	_expect(restored.get("accepted", false), "original Track fresh save import succeeds")
	if not restored.get("accepted", false):
		return {}
	_expect(track.core_authority_v1() == source_track.core_authority_v1(),
		"original Track fresh import preserves full authority and accepted receipt history")
	var decks: Dictionary = {}
	for actor in source._player_ids:
		var original: DeckCore = source._dbg_by_player[actor] as DeckCore
		var deck: DeckCore = DeckCore.new()
		var imported: Dictionary = deck.apply_save_state(original.to_save_state())
		_expect(imported.get("applied", false), "original DBG fresh import for " + actor)
		if not imported.get("applied", false):
			return {}
		_expect(deck._commodity_slot_reservations.is_empty()
			and deck._commodity_slot_commit_receipts.is_empty(),
			"original DBG save import omits purchase sidecars as expected " + actor)
		decks[actor] = deck
	return {"track": track, "dbg": decks}


func _component_owner(
	source: V073SampleRuntimeOwner, graph: Dictionary, participants: Dictionary
) -> V073SampleRuntimeOwner:
	var restored: V073SampleRuntimeOwner = Candidate.new()
	root.add_child(restored)
	restored.process_mode = Node.PROCESS_MODE_DISABLED
	restored._player_ids.assign(source._player_ids)
	restored._batch_number = source._batch_number
	restored._track_core = graph.track
	restored._dbg_by_player = graph.dbg
	restored._cash_by_player = participants.cash_by_player
	restored._acquisition_routers = participants.acquisition_routers
	restored._track_port = participants.track_port
	for actor in restored._player_ids:
		var dbg: DeckCore = restored._dbg_by_player[actor] as DeckCore
		var bound: Dictionary = dbg.bind_unified_track_receipt_authority(restored._track_core)
		_expect(bound.get("bound", false), "staged fresh DBG rebinds Track for " + actor)
	return restored


func _next_intent(owner: V073SampleRuntimeOwner, offer: Dictionary) -> Dictionary:
	var track: TrackCore = owner._track_core as TrackCore
	var actor: String = offer.actor
	var source_id: String = offer.source
	var identity: Dictionary = track.visible_source_identity_v1(actor, source_id)
	var suffix: String = source_id.sha256_text().left(24)
	var authorization: Dictionary = TrackCore.seal_viewer_segment_authorization_v1({
		"schema_version": TrackCore.SCHEMA_VERSION,
		"capability_id": "capability.component.resume.%s" % suffix,
		"authorization_id": "authorization.component.resume.%s" % suffix,
		"authorization_authority_id": owner._runtime_track_authorization_authority_id(),
		"authorized_actor_id": actor,
		"authorized_source_identity_id": identity.source_identity_id,
		"authorized_source_instance_id": source_id,
		"authorized_segment_owner_id": actor,
		"source_track_revision": identity.source_track_revision,
		"inventory_authority_id": owner._acquisition_routers.personal_discard.acquisition_authority_id_v1(),
		"cash_authority_id": owner._acquisition_routers.cash.acquisition_authority_id_v1(),
	})
	return track.build_visible_acquisition_intent_v1(
		"request.component.resume.%s" % suffix, actor,
		TrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, identity, authorization
	)


func _negative_cases(source: V073SampleRuntimeOwner, section: Dictionary) -> void:
	var cases: Array = []
	var actor: String = source._player_ids.front()
	var changed: Dictionary = section.duplicate(true)
	changed.cash_by_player[actor].credits += 1
	cases.append({"name": "cash inflation", "section": changed})
	changed = section.duplicate(true)
	changed.cash_by_player[actor].cursor = -1
	cases.append({"name": "negative cursor", "section": changed})
	changed = section.duplicate(true)
	changed.routers.cash.reservation_sequence = -1
	cases.append({"name": "router cursor", "section": changed})
	changed = section.duplicate(true)
	changed.fixed_cash_purchase_price += 1
	cases.append({"name": "changed cash fee", "section": changed})
	changed = section.duplicate(true)
	changed.player_ids.reverse()
	cases.append({"name": "roster order", "section": changed})
	changed = section.duplicate(true)
	changed.match_id = "match.wrong"
	cases.append({"name": "wrong match", "section": changed})
	changed = section.duplicate(true)
	changed.cash_by_player[actor]["extra"] = "unexpected"
	cases.append({"name": "unknown field", "section": changed})
	changed = section.duplicate(true)
	changed.personal_discard_by_player[actor].reservations["active"] = {}
	cases.append({"name": "active discard purchase", "section": changed})
	changed = section.duplicate(true)
	changed.commodity_slot_by_player[actor].reservations["active"] = {}
	cases.append({"name": "active commodity purchase", "section": changed})
	changed = section.duplicate(true)
	changed.port_receipt_journal.composite_receipts.clear()
	changed.port_receipt_journal.journal_fingerprint = TrackCore.fingerprint(
		changed.port_receipt_journal, "journal_fingerprint"
	)
	cases.append({"name": "dropped committed journal with fresh checksum", "section": changed})
	changed = section.duplicate(true)
	var composite: Dictionary = changed.port_receipt_journal.composite_receipts[0]
	var row: Dictionary = composite.participant_commits[0]
	var router: Dictionary = changed.routers[row.participant_role]
	var request: Dictionary = router.reservation_bindings[row.reservation_id].request
	var inner_receipt: Dictionary = TrackCore.sealed_copy({
		"accepted": true,
		"reason_code": "commodity_slot_committed" if row.participant_role == "commodity_slot"
			else "participant_committed",
		"transaction_id": row.transaction_id,
		"reservation_id": row.reservation_id,
		"authority_id": row.authority_id,
		"participant_role": row.participant_role,
		"track_receipt_fingerprint": composite.track_receipt.receipt_fingerprint,
	}, "receipt_fingerprint")
	_expect(inner_receipt.transaction_id == request.transaction_id,
		"negative inner-seal mutation retains the same original transaction")
	# Re-seal the outer envelopes to prove this is a semantic producer check,
	# not merely an accidental stale checksum rejection.
	row.participant_receipt_fingerprint = inner_receipt.receipt_fingerprint
	composite.receipt_fingerprint = TrackCore.fingerprint(composite, "receipt_fingerprint")
	changed.port_receipt_journal.journal_fingerprint = TrackCore.fingerprint(
		changed.port_receipt_journal, "journal_fingerprint"
	)
	cases.append({"name": "inner router seal substituted for complete producer fingerprint",
		"section": changed})
	for item: Dictionary in cases:
		var graph: Dictionary = _fresh_domains(source)
		if graph.is_empty():
			continue
		var before: PackedByteArray = _domain_bytes(graph)
		var input_before: PackedByteArray = var_to_bytes(item.section)
		var result: Dictionary = SaveParticipants.stage_acquisition_participants(
			item.section, graph.track, graph.dbg, source._player_ids, source._batch_number
		)
		_expect(not result.get("accepted", false), "malformed import rejected: " + item.name)
		_expect(_domain_bytes(graph) == before, "failed import preserves unpublished domains: " + item.name)
		_expect(var_to_bytes(item.section) == input_before, "failed import preserves caller input: " + item.name)
		(_component_report.cases as Array).append({
			"name": item.name, "accepted": result.get("accepted", false),
			"reason_code": result.get("reason_code", ""),
		})


func _pure_authority(owner: V073SampleRuntimeOwner) -> PackedByteArray:
	var track: TrackCore = owner._track_core as TrackCore
	var port: AcquisitionPort = owner._track_port as AcquisitionPort
	var state: Dictionary = {
		"track": track.core_authority_v1(),
		"port": port.capture_receipt_journal_v1(),
		"cash": {}, "discard": {}, "slots": {}, "decks": {}, "routers": {},
	}
	for actor in owner._player_ids:
		var cash: Candidate.CashParticipant = owner._cash_by_player[actor]
		var discard: Candidate.PersonalDiscardParticipant = \
			owner._acquisition_routers.personal_discard._participants_by_actor[actor]
		var dbg: DeckCore = owner._dbg_by_player[actor] as DeckCore
		state.cash[actor] = {
			"credits": cash._credits, "reservations": cash._reservations.duplicate(true),
			"commits": cash._commits.duplicate(true), "cursor": cash._cursor,
		}
		state.discard[actor] = {
			"reservations": discard._reservations.duplicate(true),
			"commits": discard._commits.duplicate(true), "cursor": discard._cursor,
		}
		state.slots[actor] = {
			"reservations": dbg._commodity_slot_reservations.duplicate(true),
			"commit_receipts": dbg._commodity_slot_commit_receipts.duplicate(true),
		}
		state.decks[actor] = dbg._state.duplicate(true)
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: Candidate.AcquisitionParticipantRouter = owner._acquisition_routers[role]
		state.routers[role] = {
			"bindings": router._reservation_bindings.duplicate(true),
			"sequence": router._reservation_sequence,
		}
	return var_to_bytes(state)


func _domain_bytes(graph: Dictionary) -> PackedByteArray:
	var track: TrackCore = graph.track
	var result: Dictionary = {"track": track.core_authority_v1(), "decks": {}}
	for actor in graph.dbg:
		var dbg: DeckCore = graph.dbg[actor] as DeckCore
		result.decks[actor] = {
			"state": dbg._state.duplicate(true),
			"reservations": dbg._commodity_slot_reservations.duplicate(true),
			"commits": dbg._commodity_slot_commit_receipts.duplicate(true),
		}
	return var_to_bytes(result)


func _finish() -> void:
	var evidence: String = OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT")
	var file: FileAccess = null
	if not evidence.replace("\\", "/").to_lower().begins_with("e:/"):
		_expect(false, "guarded E-only evidence root required")
	else:
		file = FileAccess.open(
			evidence.path_join("acquisition-participant-save-component.json"), FileAccess.WRITE
		)
		_expect(file != null, "component evidence file writable")
	_component_report["checks"] = _checks
	_component_report["failures"] = _failures
	_component_report["status"] = "PASS" if _failures.is_empty() else "FAIL"
	if file != null:
		file.store_string(JSON.stringify(_component_report, "\t", true))
		file.close()
	print("V076_ACQUISITION_SAVE_COMPONENT|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size(),
	])
	quit(0 if _failures.is_empty() else 1)
