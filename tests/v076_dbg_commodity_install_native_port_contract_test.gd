extends SceneTree

# Formal genesis + actual free acquisition exercise the selected Native DBG ports.
# Separate legacy lineage fixtures are explicitly synthetic component inputs.
# This driver is NOT Main installation wiring, natural input, or visual acceptance.
const COMPOSITION := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const DBG := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const OLD_DBG := preload("res://tests/fixtures/v076_dbg_before_install_reference.gd")
const WIRE := preload("res://tests/fixtures/v076_dbg_install_wire_reference.gd")
const SEED := 900626424
const SESSION := "session.dbg.install.contract"
var _checks := 0
var _failures: Array[String] = []
var _evidence: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var flow := COMPOSITION.instantiate()
	root.add_child(flow)
	await process_frame
	var started := _submit(flow, "new_game.start", {
		"player_count": 4, "seed": SEED, "map_seed": SEED,
		"region_count": 16, "geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "formal unchanged genesis accepted")
	if not bool(started.get("accepted", false)):
		_finish(flow)
		return
	var owner := flow.get_node("V075RuntimeOwner")
	var actor_id := str(owner.call("local_player_id"))
	var dbg := (owner.get("_dbg_by_player") as Dictionary).get(actor_id) as RefCounted
	var track := owner.get("_track_core") as RefCounted
	var cash := (owner.get("_cash_by_player") as Dictionary).get(actor_id) as RefCounted
	var required := ["commodity_install_bind_session", "commodity_install_authority_view",
		"commodity_install_capture_checkpoint", "commodity_install_restore_checkpoint",
		"commodity_install_apply_transition"]
	var ports_ready := dbg != null and track != null and cash != null
	for method in required:
		ports_ready = ports_ready and dbg != null and dbg.has_method(method)
	_expect(ports_ready, "selected actual DBG exposes all Native ports")
	if not ports_ready:
		_finish(flow)
		return
	var claimable := _claimable(track, actor_id)
	_expect(claimable.size() >= 3, "existing seed offers three legal visible commodities")
	if claimable.size() < 3:
		_finish(flow)
		return
	var cash_before := cash.call("capture_checkpoint_v1") as Dictionary
	var first := _submit(flow, "track.acquire", {"source_instance_id": claimable[0].instance_id})
	_expect(bool(first.get("accepted", false)), "first commodity follows real acquisition port")
	var first_state := _state(dbg)
	_expect((first_state.commodity_inventory as Array).size() == 1, "real DBG holds one claimed card")
	_legacy_save_checks(dbg)
	_expect(not bool((dbg.call("commodity_install_authority_view", SESSION, actor_id) as Dictionary).get("accepted", false)), "read port cannot implicitly bind a session")
	_expect(bool((dbg.call("commodity_install_bind_session", SESSION) as Dictionary).get("accepted", false)), "Owner explicitly binds Native session")
	var view := dbg.call("commodity_install_authority_view", SESSION, actor_id) as Dictionary
	_expect(WIRE.closed(view, ["accepted", "reason_code", "replayed", "owner_player_id", "batch_id", "native_revision", "cards"]), "owner authority view is closed seven-field DTO")
	var card := (view.cards[0] as Dictionary).duplicate(true)
	var held := _native(dbg, SESSION, actor_id, card, "reserve", "formal.one")
	_expect(bool(held.get("accepted", false)), "actual claimed card reserves via authority intent")
	_proof(held, card, "reserve", "formal.one")
	var stale := dbg.call("commodity_install_capture_checkpoint", SESSION) as Dictionary
	_expect(bool(stale.get("accepted", false)), "capture after reserve accepted")
	var second := _submit(flow, "track.acquire", {"source_instance_id": claimable[1].instance_id})
	_expect(bool(second.get("accepted", false)), "later real purchase remains legal while first card is reserved")
	var before_stale_restore := dbg.call("capture_checkpoint_v1") as Dictionary
	var denied := dbg.call("commodity_install_restore_checkpoint", SESSION, stale.checkpoint) as Dictionary
	_expect(not bool(denied.get("accepted", false)), "old issued packet cannot erase later acquisition")
	_expect((dbg.call("capture_checkpoint_v1") as Dictionary) == before_stale_restore, "rejected stale rollback preserves complete latest acquisition journal")
	var latest := dbg.call("commodity_install_capture_checkpoint", SESSION) as Dictionary
	var locked_card := _find_card(dbg, card.instance_id)
	var consumed := _native(dbg, SESSION, actor_id, locked_card, "consume", "formal.one")
	_expect(bool(consumed.get("accepted", false)), "first claimed card consumes through real DBG authority")
	_proof(consumed, locked_card, "consume", "formal.one")
	var consumed_state := _state(dbg)
	_expect(consumed_state.commodity_claim_history.size() == 2 and consumed_state.commodity_inventory.size() == 1, "consume preserves both claim histories and second live card")
	_expect(consumed_state.commodity_merge_history.is_empty() and consumed_state.commodity_install_history.size() == 2, "installation is explicit terminal history, never disguised merge")
	_expect(int(consumed_state.revision) == consumed_state.processed_intent_ids.size() and int(consumed_state.revision) == consumed_state.receipt_journal.size(), "Native revision remains actual authority journal count")
	var repeated := _native(dbg, SESSION, actor_id, locked_card, "consume", "formal.one")
	_expect(bool(repeated.get("accepted", false)) and bool(repeated.get("replayed", false)), "consume replay returns proof without another debit")
	_expect(_state(dbg) == consumed_state, "replayed consumption leaves authority unchanged")
	var restored := dbg.call("commodity_install_restore_checkpoint", SESSION, latest.checkpoint) as Dictionary
	_expect(bool(restored.get("accepted", false)), "current joint rollback restores exactly one Native transition")
	_expect((dbg.call("capture_checkpoint_v1") as Dictionary) == before_stale_restore, "latest rollback retains second acquisition plus slot commit journal")
	var released := _native(dbg, SESSION, actor_id, _find_card(dbg, card.instance_id), "release", "formal.one")
	_expect(bool(released.get("accepted", false)), "explicit release unlocks without consuming")
	_expect(_find_card(dbg, card.instance_id).get("locked") == false, "released real card is usable again")
	var before_foreign := _state(dbg)
	var foreign := dbg.call("commodity_install_authority_view", SESSION, "player.foreign") as Dictionary
	_expect(not bool(foreign.get("accepted", false)) and not foreign.has("cards"), "foreign owner receives no card data")
	var changed_session := dbg.call("commodity_install_bind_session", "session.foreign") as Dictionary
	_expect(not bool(changed_session.get("accepted", false)), "bound session cannot silently reset")
	var malformed_card := _find_card(dbg, card.instance_id)
	malformed_card["hidden_extra"] = true
	var invalid := _native(dbg, SESSION, actor_id, malformed_card, "reserve", "formal.invalid")
	_expect(not bool(invalid.get("accepted", false)) and _state(dbg) == before_foreign, "unknown Native card fields reject with no state change")
	_expect((cash.call("capture_checkpoint_v1") as Dictionary) == cash_before, "claim/install/release leave independent cash authority unchanged")
	_pending_and_save_checks(dbg, actor_id, card.instance_id)
	_lineage_fixture_checks()
	_compound_native_checks()
	_finish(flow)


func _legacy_save_checks(dbg: RefCounted) -> void:
	var current := dbg.call("to_save_state") as Dictionary
	_expect(current.state.commodity_install_history.is_empty(), "legacy comparison starts before first installation")
	var legacy := current.duplicate(true)
	(legacy.state as Dictionary).erase("commodity_install_history")
	((legacy.document_section.players as Array)[0] as Dictionary).erase("commodity_install_history")
	_reseal(legacy)
	_expect(int(legacy.state.revision) > 0, "old compatibility case includes real nonzero acquisition receipt journal")
	_expect(OLD_DBG.validate_save_state(legacy).is_empty(), "frozen old Core validates exact pre-extension save")
	_expect(DBG.validate_save_state(legacy).is_empty(), "new Core explicitly accepts authentic missing-ledger legacy shape")
	var copy := DBG.new()
	var restored := copy.apply_save_state(legacy)
	_expect(bool(restored.get("applied", false)), "legacy save imports through ordinary save API")
	var migrated := _state(copy)
	_expect(migrated.commodity_install_history == [], "legacy migration initializes exactly empty install history")
	migrated.erase("commodity_install_history")
	_expect(migrated == legacy.state, "legacy import preserves every old authority field")
	var bad := legacy.duplicate(true)
	bad.state["commodity_install_history"] = {}
	_reseal(bad)
	_expect(not DBG.validate_save_state(bad).is_empty(), "present invalid ledger type is not treated as missing")
	var extra := legacy.duplicate(true)
	extra.state["unknown_extra"] = true
	_reseal(extra)
	_expect(not DBG.validate_save_state(extra).is_empty(), "legacy migration rejects unknown state fields")
	var bad_document := legacy.duplicate(true)
	((bad_document.document_section.players as Array)[0] as Dictionary)["commodity_install_history"] = {}
	_expect(not DBG.validate_save_state(bad_document).is_empty(), "legacy document cannot hide supplied malformed ledger")
	var bad_hash := legacy.duplicate(true)
	bad_hash["state_fingerprint"] = "0".repeat(64)
	_expect(DBG.validate_save_state(bad_hash) == "save_state_fingerprint_invalid", "old fingerprints verify before migration")
	_evidence.append({"kind": "real_acquisition_legacy_save", "revision": legacy.state.revision})


func _pending_and_save_checks(dbg: RefCounted, actor_id: String, instance_id: String) -> void:
	var card := _find_card(dbg, instance_id)
	var reserved := _native(dbg, SESSION, actor_id, card, "reserve", "formal.pending")
	_expect(bool(reserved.get("accepted", false)), "second reservation can reuse a released commodity")
	var checkpoint := dbg.call("commodity_install_capture_checkpoint", SESSION) as Dictionary
	var edited: Dictionary = (checkpoint.get("checkpoint", {}) as Dictionary).duplicate(true)
	edited["owner_player_id"] = "player.foreign"
	var before := _state(dbg)
	var rejected := dbg.call("commodity_install_restore_checkpoint", SESSION, edited) as Dictionary
	_expect(not bool(rejected.get("accepted", false)) and _state(dbg) == before, "edited checkpoint is not issued capability")
	var save := dbg.call("to_save_state") as Dictionary
	_expect(DBG.validate_save_state(save).is_empty(), "reserved Native state exports a valid strict save")
	var loaded := DBG.new()
	_expect(bool(loaded.apply_save_state(save).get("applied", false)), "Native history survives save/load")
	_expect(_state(loaded) == before, "pending native card/history/journal roundtrip exactly")
	_expect(not bool(loaded.commodity_install_bind_session("session.fresh").get("accepted", false)), "saved escrow rejects takeover by unrelated new session")
	_expect(bool(loaded.commodity_install_bind_session(SESSION).get("accepted", false)), "original session can recover saved pending escrow")
	var release_loaded := _native(loaded, SESSION, actor_id, _find_card(loaded, instance_id), "release", "formal.pending")
	_expect(bool(release_loaded.get("accepted", false)), "original-session recovery releases saved card explicitly")
	var finish := _native(dbg, SESSION, actor_id, _find_card(dbg, instance_id), "consume", "formal.pending")
	_expect(bool(finish.get("accepted", false)), "original real instance commits to installed terminal")
	var terminal_save := dbg.call("to_save_state") as Dictionary
	var terminal_loaded := DBG.new()
	_expect(bool(terminal_loaded.apply_save_state(terminal_save).get("applied", false)), "terminal consumed state survives save/load")
	_expect(_state(terminal_loaded) == _state(dbg), "terminal install history/claim history stay exact")
	var invalid := terminal_save.duplicate(true)
	(invalid.state.commodity_inventory as Array).append(card.duplicate(true))
	_reseal(invalid)
	_expect(not DBG.validate_save_state(invalid).is_empty(), "installed commodity cannot also reappear live")
	var malformed := terminal_save.duplicate(true)
	((malformed.state.commodity_install_history as Array)[0] as Dictionary)["extra"] = true
	_reseal(malformed)
	_expect(not DBG.validate_save_state(malformed).is_empty(), "terminal rows stay closed under save import")


func _lineage_fixture_checks() -> void:
	# Explicit old-compatible component fixture tests merge/lineage combinations.
	# It does not claim natural acquisition or change the formal runtime state.
	var dbg := _legacy_lineage_fixture("player.lineage", 3)
	if dbg == null:
		return
	var owner_id := "player.lineage"
	var session := "session.lineage"
	_expect(bool((dbg.call("commodity_install_bind_session", session) as Dictionary).get("accepted", false)), "lineage component binds")
	var cards := (_state(dbg).commodity_inventory as Array).duplicate(true)
	var left := cards[0] as Dictionary
	var right := cards[1] as Dictionary
	var third := cards[2] as Dictionary
	var reserve := _native(dbg, session, owner_id, left, "reserve", "lineage.left")
	_expect(bool(reserve.get("accepted", false)), "lineage fixture reserves first L1")
	var before_merge := _state(dbg)
	var blocked := _merge(dbg, "request.lineage.blocked.merge", owner_id, left.instance_id, right.instance_id)
	_expect(not bool(blocked.get("success", false)) and _state(dbg) == before_merge, "locked install escrow cannot merge")
	var release := _native(dbg, session, owner_id, _find_card(dbg, left.instance_id), "release", "lineage.left")
	_expect(bool(release.get("accepted", false)), "lineage fixture explicitly releases")
	var merged := _merge(dbg, "request.lineage.merge.l2", owner_id, left.instance_id, right.instance_id)
	_expect(bool(merged.get("success", false)), "reserve then release preserves later legal L1+L1 merge")
	var l2 := _find_card(dbg, str(merged.get("created_instance_id", "")))
	_expect(l2.get("level") == 2, "merged lineage retains two real source identities")
	var merged_l3 := _merge(dbg, "request.lineage.merge.l3", owner_id, l2.instance_id, third.instance_id)
	_expect(bool(merged_l3.get("success", false)), "released-source lineage continues through L2+L1=L3")
	var l3 := _find_card(dbg, str(merged_l3.get("created_instance_id", "")))
	_expect(l3.get("level") == 3 and l3.get("claim_receipt_ids", []).size() == 3, "L3 keeps three claim receipts")
	var reserved_l3 := _native(dbg, session, owner_id, l3, "reserve", "lineage.l3")
	var consumed_l3 := _native(dbg, session, owner_id, _find_card(dbg, l3.instance_id), "consume", "lineage.l3")
	_expect(bool(reserved_l3.get("accepted", false)) and bool(consumed_l3.get("accepted", false)), "L3 installs through same strict Native ports")
	var state := _state(dbg)
	_expect(state.commodity_inventory.is_empty() and state.commodity_merge_history.size() == 2 and state.commodity_claim_history.size() == 3, "L3 installation preserves all claim/merge ancestors")
	_expect(DBG.validate_core_authority_snapshot(dbg.call("core_authority_snapshot") as Dictionary).is_empty(), "installed L3 authority satisfies three-way terminal lineage")
	var before_retry := _state(dbg)
	var stale := _native(dbg, session, owner_id, left, "reserve", "lineage.stale")
	_expect(not bool(stale.get("accepted", false)) and _state(dbg) == before_retry, "merged ancestor cannot install again")
	_evidence.append({"kind": "synthetic_legacy_lineage_component", "revision": state.revision, "claim_count": 3, "merge_count": 2})
	var future := _legacy_lineage_fixture("player.future", 1, true)
	if future != null:
		_expect(bool((future.call("commodity_install_bind_session", "session.future") as Dictionary).get("accepted", false)), "future component binds")
		var future_card := (_state(future).commodity_inventory as Array)[0] as Dictionary
		var denied := _native(future, "session.future", "player.future", future_card, "reserve", "future")
		_expect(not bool(denied.get("accepted", false)), "next-batch commodity cannot reserve early")


func _legacy_lineage_fixture(owner_id: String, count: int, future: bool = false) -> RefCounted:
	var old := OLD_DBG.new()
	_expect(bool(old.initialize(owner_id, 900626424).get("initialized", false)), "old component genesis initializes")
	var purchase := old.create_authority_intent("request.fixture.normal.purchase", OLD_DBG.ACTION_ACCEPT_PURCHASE, {
		"purchase_receipt_id": "receipt.fixture.normal",
		"card_spec": OLD_DBG.standard_card_spec("life", "factory", 1),
	})
	_expect(bool(old.apply_intent(purchase).get("success", false)), "old component has genuine nonzero ordinary journal")
	var save := old.to_save_state()
	var state := save.state as Dictionary
	var cards: Array = []
	var history: Array = []
	for i in range(count):
		var id := "commodity.%s.%06d" % [owner_id, i + 1]
		var source := "track.fixture.%d" % i
		var claim := "receipt.fixture.commodity.%d" % i
		cards.append({"instance_id": id, "owner_player_id": owner_id, "commodity_id": "commodity.life.fixture", "primary_color": "life", "level": 1, "locked": false, "available_from_batch_id": 2 if future else 1, "source_track_instance_ids": [source], "claim_receipt_ids": [claim]})
		history.append({"claim_receipt_id": claim, "claim_receipt_fingerprint": "a".repeat(64), "track_intent_id": "request.fixture.claim.%d" % i, "track_intent_fingerprint": "b".repeat(64), "track_instance_id": source, "commodity_instance_id": id, "commodity_id": "commodity.life.fixture", "primary_color": "life", "level": 1, "claim_batch_id": 1, "local_queue_locked_at_claim": future, "available_from_batch_id": 2 if future else 1, "revision": 1})
	state["commodity_inventory"] = cards
	state["commodity_claim_history"] = history
	state["next_commodity_instance_sequence"] = count + 1
	save["document_section"] = OLD_DBG._document_save_section(state)
	_reseal(save)
	_expect(OLD_DBG.validate_save_state(save).is_empty(), "explicit old lineage fixture satisfies frozen old contract")
	var fresh := DBG.new()
	var imported := fresh.apply_save_state(save)
	_expect(bool(imported.get("applied", false)), "old fixture imports once as component setup, never install transaction")
	return fresh if bool(imported.get("applied", false)) else null


func _compound_native_checks() -> void:
	# Synthetic old-compatible lineage input; actual selected Native operations.
	# This isolated API contract cannot prove Main public GatedSlot integration.
	var dbg := _legacy_lineage_fixture("player.compound", 3)
	if dbg == null:
		return
	var actor := "player.compound"
	var session := "session.native.compound"
	_expect(bool((dbg.call("commodity_install_bind_session", session) as Dictionary).get("accepted", false)), "compound component session binds")
	var queue_id := "intent.dbg.lock.fixture.player.compound"
	var before := _state(dbg)
	var cards := (before.commodity_inventory as Array).duplicate(true)
	var operations: Array = []
	for index in range(2):
		operations.append(_compound_plan(session, cards[index] as Dictionary, "reserve.compound.%d" % index))
	var empty := dbg.call("commodity_install_begin_compound", session, "scope.empty", [], queue_id, 1) as Dictionary
	_expect(not bool(empty.get("accepted", false)), "zero commodities keep old non-scope lock path")
	var begun := dbg.call("commodity_install_begin_compound", session, "scope.abort", operations, queue_id, 1) as Dictionary
	_expect(bool(begun.get("accepted", false)), "two declared reserves begin explicit compound")
	if not bool(begun.get("accepted", false)):
		return
	var outer := dbg.call("commodity_install_capture_checkpoint", session) as Dictionary
	var first := _apply_compound_plan(dbg, session, actor, operations[0] as Dictionary)
	_expect(bool(first.get("accepted", false)), "first declared reserve writes once")
	var after_one := _state(dbg)
	var ordinary := dbg.call("create_authority_intent", "request.compound.foreign.purchase", DBG.ACTION_ACCEPT_PURCHASE, {
		"purchase_receipt_id": "receipt.compound.foreign",
		"card_spec": DBG.standard_card_spec("life", "factory", 1),
	}) as Dictionary
	var rejected := dbg.call("apply_intent", ordinary) as Dictionary
	_expect(not bool(rejected.get("success", false)) and _state(dbg) == after_one, "ordinary purchase cannot interleave inside active compound")
	var noop := dbg.call("capture_checkpoint_v1") as Dictionary
	_expect(bool((dbg.call("rollback_v1", noop) as Dictionary).get("rolled_back", false)), "unchanged participant rollback remains a harmless no-op")
	_expect(_state(dbg) == after_one, "no-op participant restore retains scope's actual writes")
	var premature_lock := dbg.call("create_authority_intent", queue_id, DBG.ACTION_LOCK_LOCAL_QUEUE, {"batch_id": 1}) as Dictionary
	_expect(not bool((dbg.call("apply_intent", premature_lock) as Dictionary).get("success", false)), "queue cannot lock before all declared native holds")
	var undeclared := _compound_plan(session, cards[2] as Dictionary, "reserve.undeclared")
	var denied := _apply_compound_plan(dbg, session, actor, undeclared)
	_expect(not bool(denied.get("accepted", false)) and _state(dbg) == after_one, "unlisted native reserve has no authority effect")
	var second := _apply_compound_plan(dbg, session, actor, operations[1] as Dictionary)
	_expect(bool(second.get("accepted", false)), "second declared reserve writes once")
	var queued := dbg.call("create_authority_intent", queue_id, DBG.ACTION_LOCK_LOCAL_QUEUE, {"batch_id": 1}) as Dictionary
	_expect(bool((dbg.call("apply_intent", queued) as Dictionary).get("success", false)), "exact predeclared existing queue lock remains legal")
	var after_lock := _state(dbg)
	_expect(int(after_lock.revision) == int(before.revision) + 3 and after_lock.local_queue_state.locked == true, "compound adds exactly two reserve and one existing queue-lock revisions")
	var restored := dbg.call("commodity_install_restore_checkpoint", session, outer.checkpoint) as Dictionary
	_expect(bool(restored.get("accepted", false)), "active compound outer checkpoint restores greater than one native action")
	_expect(_state(dbg) == before, "outer rollback restores cards/history/revisions/queue flag exactly")
	var aborted := dbg.call("commodity_install_end_compound", session, "scope.abort", false) as Dictionary
	_expect(bool(aborted.get("accepted", false)), "rolled-back scope closes as aborted")
	var stale := dbg.call("commodity_install_restore_checkpoint", session, outer.checkpoint) as Dictionary
	_expect(not bool(stale.get("accepted", false)) and _state(dbg) == before, "closed-scope issued packet can never rewind later gameplay")
	var unknown_end := dbg.call("commodity_install_end_compound", session, "scope.never.issued", false) as Dictionary
	_expect(not bool(unknown_end.get("accepted", false)), "unknown scope abort cannot masquerade as replay")
	var begun_again := dbg.call("commodity_install_begin_compound", session, "scope.commit", operations, queue_id, 1) as Dictionary
	_expect(bool(begun_again.get("accepted", false)), "fresh scope can retry unchanged old plan")
	if not bool(begun_again.get("accepted", false)):
		return
	var initial := dbg.call("commodity_install_capture_checkpoint", session) as Dictionary
	_expect(bool(_apply_compound_plan(dbg, session, actor, operations[0] as Dictionary).get("accepted", false)), "retry first reserve")
	var prefix := dbg.call("commodity_install_capture_checkpoint", session) as Dictionary
	_expect(bool(_apply_compound_plan(dbg, session, actor, operations[1] as Dictionary).get("accepted", false)), "retry second reserve")
	var prefix_restore := dbg.call("commodity_install_restore_checkpoint", session, prefix.checkpoint) as Dictionary
	_expect(bool(prefix_restore.get("accepted", false)), "Bridge per-action checkpoint restores only its own suffix within outer scope")
	_expect(_find_card(dbg, str(cards[0].instance_id)).get("locked") == true and _find_card(dbg, str(cards[1].instance_id)).get("locked") == false, "prefix restore retains earlier valid hold")
	_expect(bool(_apply_compound_plan(dbg, session, actor, operations[1] as Dictionary).get("accepted", false)), "second reserve can reapply after its suffix rollback")
	var lock := dbg.call("create_authority_intent", queue_id, DBG.ACTION_LOCK_LOCAL_QUEUE, {"batch_id": 1}) as Dictionary
	_expect(bool((dbg.call("apply_intent", lock) as Dictionary).get("success", false)), "queue lock after retried reservations")
	_expect(bool((dbg.call("commodity_install_end_compound", session, "scope.commit", true) as Dictionary).get("accepted", false)), "complete exact receipt chain commits compound")
	var committed_state := _state(dbg)
	_expect(not bool((dbg.call("commodity_install_restore_checkpoint", session, initial.checkpoint) as Dictionary).get("accepted", false)) and _state(dbg) == committed_state, "committed outer packet is permanently fenced")
	var one := dbg.call("commodity_install_capture_checkpoint", session) as Dictionary
	var consume := _native(dbg, session, actor, _find_card(dbg, str(cards[0].instance_id)), "consume", "resolution.after.compound")
	_expect(bool(consume.get("accepted", false)), "normal no-scope single consume remains legal after lock compound")
	_expect(bool((dbg.call("commodity_install_restore_checkpoint", session, one.checkpoint) as Dictionary).get("accepted", false)), "existing no-scope one-action rollback still works")
	_expect(_state(dbg) == committed_state, "single resolution rollback retains all committed holds")
	_evidence.append({"kind": "synthetic_native_compound_contract", "maximum_native_scope_operations": 5, "exercised_reserves": 2, "queue_lock_count": 1})


func _compound_plan(session: String, card: Dictionary, label: String) -> Dictionary:
	var transition := {"instance_id": card.get("instance_id", ""), "expected_locked": false, "next_locked": true, "remove": false}
	return {"operation_id": "commodity.native." + WIRE.fingerprint([session, "reserve", label]), "expected_card": card.duplicate(true), "transition": transition}


func _apply_compound_plan(dbg: RefCounted, session: String, actor: String, operation: Dictionary) -> Dictionary:
	return dbg.call("commodity_install_apply_transition", session, operation.operation_id, actor, operation.expected_card, operation.transition) as Dictionary


func _merge(dbg: RefCounted, request_id: String, owner_id: String, left_id: String, right_id: String) -> Dictionary:
	var intent := dbg.call("create_intent", request_id, owner_id, DBG.ACTION_MERGE_COMMODITIES, {
		"left_instance_id": left_id, "right_instance_id": right_id,
	}) as Dictionary
	return dbg.call("apply_intent", intent) as Dictionary


func _native(dbg: RefCounted, session: String, owner: String, card: Dictionary, kind: String, binding: String) -> Dictionary:
	var bits: Array = {"reserve": [false, true, false], "release": [true, false, false], "consume": [true, true, true]}[kind]
	var transition := {"instance_id": card.get("instance_id", ""), "expected_locked": bits[0], "next_locked": bits[1], "remove": bits[2]}
	var operation_id := "commodity.native." + WIRE.fingerprint([session, kind, "reservation." + binding])
	return dbg.call("commodity_install_apply_transition", session, operation_id, owner, card, transition) as Dictionary


func _proof(out: Dictionary, card: Dictionary, kind: String, binding: String) -> void:
	if not bool(out.get("accepted", false)):
		return
	var proof := out.get("receipt", {}) as Dictionary
	var expected := card.duplicate(true)
	expected["locked"] = kind != "release"
	_expect(WIRE.closed(proof, ["schema", "session_id", "operation_id", "owner_player_id", "instance_id", "transition", "expected_card_fingerprint", "result_card_fingerprint", "native_revision"]), "Native proof is closed Bridge DTO")
	_expect(proof.get("schema") == "v076.dbg_commodity_transition_receipt.v1" and proof.get("session_id") == SESSION, "Native proof preserves session/schema")
	_expect(proof.get("operation_id") == "commodity.native." + WIRE.fingerprint([SESSION, kind, "reservation." + binding]), "Native proof preserves exact Bridge operation id")
	_expect(proof.get("expected_card_fingerprint") == WIRE.fingerprint(card), "Native expected fingerprint equals frozen Bridge WIRE bytes")
	_expect(proof.get("result_card_fingerprint") == ("" if kind == "consume" else WIRE.fingerprint(expected)), "Native result fingerprint follows exact terminal rule")


func _reseal(save: Dictionary) -> void:
	save["state_fingerprint"] = WIRE.fingerprint(save.state)
	var core := (save.state as Dictionary).duplicate(true)
	core.erase("receipt_journal")
	save["core_fingerprint"] = WIRE.fingerprint(core)


func _state(dbg: RefCounted) -> Dictionary:
	return ((dbg.call("core_authority_snapshot") as Dictionary).get("state", {}) as Dictionary).duplicate(true)


func _find_card(dbg: RefCounted, instance_id: String) -> Dictionary:
	for value in _state(dbg).get("commodity_inventory", []) as Array:
		var card := value as Dictionary
		if card.get("instance_id") == instance_id:
			return card.duplicate(true)
	return {}


func _claimable(track: RefCounted, actor_id: String) -> Array:
	var projection := track.call("player_projection_v1", actor_id) as Dictionary
	var items := (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
	var cards: Array = []
	for value in items:
		var card := value as Dictionary
		if card.get("card_kind") == "commodity_card" and card.get("claimable") == true:
			cards.append(card.duplicate(true))
	return cards


func _submit(flow: Node, kind: String, args: Dictionary) -> Dictionary:
	return flow.call("submit_intent", flow.call("issue_intent", kind, args)) as Dictionary


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error(label)


func _finish(flow: Node) -> void:
	print("V076_DBG_COMMODITY_INSTALL_NATIVE_PORT_CONTRACT|status=%s|passed=%d|total=%d|natural_gameplay=false|main_installation_wired=false|failures=%s|evidence=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures), JSON.stringify(_evidence)])
	if is_instance_valid(flow):
		flow.queue_free()
	quit(0 if _failures.is_empty() else 1)