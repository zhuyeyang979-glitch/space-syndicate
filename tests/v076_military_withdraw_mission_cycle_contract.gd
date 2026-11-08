extends SceneTree

# Qualified native DBG/Owner lifecycle fixture only, not Main/natural gameplay,
# purchase, assets, chapter completion or visual/FPS acceptance.
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const OwnerCore := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const WithdrawalIdentity := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")
const ACTORS := ["player.fixture.withdraw.alpha", "player.fixture.withdraw.beta"]
const SEED := 900626424
var _checks := 0
var _failures: Array[String] = []
var _cases: Array = []
var _owner: Node = null
var _cores: Dictionary = {}
var _report_path := ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_report_path = OS.get_environment("V076_MILITARY_WITHDRAW_CYCLE_REPORT_PATH")
	if _report_path.is_empty() or not _report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require E-only V076_MILITARY_WITHDRAW_CYCLE_REPORT_PATH")
		quit(1)
		return
	var expected := OS.get_environment("V076_MILITARY_WITHDRAW_CYCLE_OWNER_SHA256").to_upper()
	_expect(expected.length() == 64 and FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper() == expected, "selected complete Owner source")
	_expect(FileAccess.get_sha256("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd").to_upper() == "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB", "selected pure identity helper source")
	if not _failures.is_empty():
		_finish()
		return
	_identity_contract()
	_owner = OwnerCore.new()
	var ids: Array[String] = []
	for actor in ACTORS:
		ids.append(str(actor))
		var core := DbgCore.new()
		_expect(core.initialize(str(actor), SEED).get("initialized") == true, "native DBG initialized")
		var setup := _setup_card(core, str(actor))
		_expect(setup.get("accepted") == true, "explicit registered military fixture preserves every Starter and full native Save invariants")
		_cores[str(actor)] = core
	_owner.set("_player_ids", ids)
	_owner.set("_dbg_by_player", _cores)
	_owner.set("_v076_production_military_submission_by_uid", {})
	var initial_rows: Array = _owner.call("v076_military_roster_snapshot", true)
	_expect(initial_rows.size() == 2, "two actual private actors each own one registered military source")
	var source_by_actor := {}
	for row_variant in initial_rows:
		var row: Dictionary = row_variant
		source_by_actor[str(row.get("actor_id"))] = str(row.get("card_instance_id"))
	# Existing old source-only ID is reproduced against the real native ledger,
	# then the same card comes back only through complete/refill/maintenance.
	var oracle := DbgCore.new()
	oracle.initialize(str(ACTORS[0]), SEED)
	var oracle_setup := _setup_card(oracle, str(ACTORS[0]))
	if oracle_setup.get("accepted") == true:
		_legacy_collision_case(oracle, str(ACTORS[0]), str(oracle_setup.get("card_instance_id")))
	var first_ids := {}
	for actor_variant in ACTORS:
		var actor := str(actor_variant)
		var card_id := str(source_by_actor.get(actor, ""))
		var sid := "submission.withdraw.cycle." + ("first." + actor + card_id).sha256_text()
		first_ids[actor] = sid
		var uid := int(_owner.call("v076_military_unit_uid_for_card", card_id))
		var claim: Dictionary = _owner.call("v076_claim_military_submission", uid, sid, card_id, sid.sha256_text())
		_expect(claim.get("accepted") == true, "first mission native claim accepted")
	_expect((_owner.get("_v076_production_military_submission_by_uid") as Dictionary).size() == 2, "two concurrent source claims retained")
	for actor_variant in ACTORS:
		var actor := str(actor_variant)
		_owner_withdraw(actor, str(source_by_actor[actor]), str(first_ids[actor]), 1)
	_expect((_owner.get("_v076_production_military_submission_by_uid") as Dictionary).is_empty(), "all first-mission claims independently erased")
	for actor_variant in ACTORS:
		var actor := str(actor_variant)
		var core: RefCounted = _cores[actor]
		var card_id := str(source_by_actor[actor])
		var returned := _cycle_until_source_returns(core, actor, card_id, "native." + actor.sha256_text())
		_expect(returned.get("returned") == true and int(returned.get("batch_after", 0)) > 1, "same source legally returns after native complete/refill/maintenance")
		var sid := "submission.withdraw.cycle." + ("second." + actor + card_id).sha256_text()
		var uid := int(_owner.call("v076_military_unit_uid_for_card", card_id))
		var claim: Dictionary = _owner.call("v076_claim_military_submission", uid, sid, card_id, sid.sha256_text())
		_expect(claim.get("accepted") == true, "same-card later native claim accepted")
		_expect(WithdrawalIdentity.request_id(sid, actor, card_id) != WithdrawalIdentity.request_id(str(first_ids[actor]), actor, card_id), "second mission has a distinct bounded identity")
		_owner_withdraw(actor, card_id, sid, 2)
		_expect(DbgCore._state_valid(core.get("_state") as Dictionary), "all native DBG invariants survive two missions and intervening batches")
		_cases.append({"case": "same_source_two_missions", "actor_sha256": actor.sha256_text(), "source_sha256": card_id.sha256_text(), "batch_after_redraw": returned.get("batch_after"), "redraw_cycles": returned.get("cycles"), "two_withdrawals": true, "scope": "qualified_native_core_owner_fixture"})
	_expect((_owner.get("_v076_production_military_submission_by_uid") as Dictionary).is_empty(), "all second-mission claims erased")
	_owner.free()
	_finish()

func _identity_contract() -> void:
	var first := WithdrawalIdentity.request_id("submission.a", "player.a", "dbg.a")
	_expect(first.length() == 94 and first.length() <= 160, "bounded 94-byte native identity preserves original stable-ID maximum")
	_expect(first == WithdrawalIdentity.request_id("submission.a", "player.a", "dbg.a"), "same mission identity stable for duplicate replay")
	_expect(first != WithdrawalIdentity.request_id("submission.b", "player.a", "dbg.a"), "next mission differs")
	_expect(first != WithdrawalIdentity.request_id("submission.a", "player.b", "dbg.a"), "actual actor binding differs")
	_expect(first != WithdrawalIdentity.request_id("submission.a", "player.a", "dbg.b"), "actual source binding differs")
	_expect(not first.contains("submission.a") and not first.contains("player.a") and not first.contains("dbg.a"), "private identity appears only inside hash input")
	for fields in [["", "player.a", "dbg.a"], ["submission.a", "", "dbg.a"], ["submission.a", "player.a", ""]]:
		_expect(WithdrawalIdentity.request_id(str(fields[0]), str(fields[1]), str(fields[2])).is_empty(), "empty identity fails closed")

func _setup_card(core: RefCounted, actor: String) -> Dictionary:
	# One initial isolated fixture import, using the registry and unchanged Save
	# validator. After this function no state/card/resource injection occurs.
	var spec: Dictionary = core.call("standard_card_spec_for_active_profile", "life", "military.planetary_defense_force", 1)
	if spec.is_empty():
		return {"accepted": false}
	var save: Dictionary = core.call("to_save_data")
	var state: Dictionary = (save.get("state", {}) as Dictionary).duplicate(true)
	var sequence := int(state.get("next_instance_sequence", 0))
	var card_id := "dbg.%s.%06d" % [actor, sequence]
	var card := spec.duplicate(true)
	card["instance_id"] = card_id
	card["card_instance_id"] = card_id
	card["card_definition_id"] = str(spec.get("definition_id", ""))
	card["locked"] = false
	var draw: Array = (state.get("draw_pile", []) as Array).duplicate(true)
	draw.append_array((state.get("hand", []) as Array).duplicate(true))
	state["draw_pile"] = draw
	state["hand"] = [card]
	state["next_instance_sequence"] = sequence + 1
	_expect(DbgCore._state_valid(state), "full native state validator accepts initial registered card")
	save["state"] = state
	save["document_section"] = DbgCore._document_save_section(state)
	save["state_fingerprint"] = DbgCore._fingerprint(state)
	save["core_fingerprint"] = DbgCore._core_fingerprint(state)
	var imported: Dictionary = core.call("apply_save_data", save)
	return {"accepted": imported.get("applied") == true, "card_instance_id": card_id}

func _legacy_collision_case(core: RefCounted, actor: String, card_id: String) -> void:
	var old_id := "intent.v076.military.withdraw.%s" % card_id
	var first: Dictionary = core.call("create_intent", old_id, actor, DbgCore.ACTION_PLAY_CARD, {"instance_id": card_id})
	var first_receipt: Dictionary = core.call("apply_intent", first)
	_expect(first_receipt.get("success") == true, "old fixed ID first real native withdrawal succeeds")
	var returned := _cycle_until_source_returns(core, actor, card_id, "legacy")
	_expect(returned.get("returned") == true, "old-route same card returns using only actual native draw/reshuffle")
	var before := var_to_bytes(core.get("_state"))
	var second: Dictionary = core.call("create_intent", old_id, actor, DbgCore.ACTION_PLAY_CARD, {"instance_id": card_id})
	var second_receipt: Dictionary = core.call("apply_intent", second)
	_expect(second_receipt.get("success") == false and second_receipt.get("reason_code") == "request_id_collision", "old source-only identity deterministically collides on second legal mission")
	_expect(before == var_to_bytes(core.get("_state")), "native collision preserves complete authority bytes")
	_expect(_hand_has(core, card_id), "collision retains the original source in hand")
	_cases.append({"case": "old_fixed_identity_second_mission", "first_success": first_receipt.get("success"), "second_success": second_receipt.get("success"), "second_reason": second_receipt.get("reason_code"), "source_returned": returned.get("returned"), "batch_after_redraw": returned.get("batch_after"), "natural_gameplay": false})

func _owner_withdraw(actor: String, card_id: String, sid: String, ordinal: int) -> void:
	var core: RefCounted = _cores[actor]
	var uid := int(_owner.call("v076_military_unit_uid_for_card", card_id))
	var index := int(_owner.call("v076_military_unit_index_by_uid", uid))
	var request_id := WithdrawalIdentity.request_id(sid, actor, card_id)
	var intent: Dictionary = core.call("create_intent", request_id, actor, DbgCore.ACTION_PLAY_CARD, {"instance_id": card_id})
	var others_before := {}
	for other in ACTORS:
		if str(other) != actor:
			others_before[str(other)] = var_to_bytes((_cores[str(other)] as RefCounted).get("_state"))
	var before_claim_count := (_owner.get("_v076_production_military_submission_by_uid") as Dictionary).size()
	var before_rejected := var_to_bytes(core.get("_state"))
	var foreign_intent: Dictionary = core.call("create_intent", request_id + ".foreign", "player.fixture.foreign", DbgCore.ACTION_PLAY_CARD, {"instance_id": card_id})
	var foreign_receipt: Dictionary = core.call("apply_intent", foreign_intent)
	_expect(foreign_receipt.get("success") == false and foreign_receipt.get("reason_code") == "actor_not_authorized", "foreign actor remains rejected by original native DBG validator")
	_expect(before_rejected == var_to_bytes(core.get("_state")), "foreign authorization failure retains complete native authority")
	var claims_before: Dictionary = (_owner.get("_v076_production_military_submission_by_uid") as Dictionary).duplicate(true)
	var bad_claims := claims_before.duplicate(true)
	(bad_claims[uid] as Dictionary)["card_instance_id"] = "dbg.fixture.foreign"
	_owner.set("_v076_production_military_submission_by_uid", bad_claims)
	_expect(not bool(_owner.call("v076_remove_military_unit", index, "fixture.invalid.claim")), "malformed active source claim fails closed")
	_expect(before_rejected == var_to_bytes(core.get("_state")), "rejected malformed claim cannot move source or change revision")
	_owner.set("_v076_production_military_submission_by_uid", claims_before)
	_expect(index >= 0 and bool(_owner.call("v076_remove_military_unit", index, "fixture.native.withdrawal")), "mission %d native Owner withdraw succeeds" % ordinal)
	var state: Dictionary = core.get("_state")
	var receipt: Dictionary = (state.get("receipt_journal", {}) as Dictionary).get(request_id, {})
	_expect(receipt.get("success") == true and receipt.get("action_kind") == DbgCore.ACTION_PLAY_CARD and receipt.get("destination_zone") == "discard" and receipt.get("changed_instance_ids") == [card_id], "mission %d exact typed native DBG receipt binds source and discard" % ordinal)
	_expect(receipt.get("request_id") == request_id and DbgCore.validate_receipt(receipt).is_empty(), "mission %d original native receipt schema and signature retained" % ordinal)
	_expect(not _hand_has(core, card_id) and int(_owner.call("v076_military_unit_index_by_uid", uid)) < 0, "mission %d source removed once after native withdrawal" % ordinal)
	_expect((_owner.get("_v076_production_military_submission_by_uid") as Dictionary).size() == before_claim_count - 1, "mission %d clears exactly one active claim" % ordinal)
	for other in others_before:
		_expect(others_before[other] == var_to_bytes((_cores[other] as RefCounted).get("_state")), "withdrawal preserves other actor authority")
	var after := var_to_bytes(core.get("_state"))
	var replay: Dictionary = core.call("apply_intent", intent)
	_expect(replay == receipt, "mission %d same exact intent replays original success" % ordinal)
	_expect(after == var_to_bytes(core.get("_state")), "mission %d replay cannot remove or advance revision twice" % ordinal)

func _cycle_until_source_returns(core: RefCounted, actor: String, card_id: String, tag: String) -> Dictionary:
	for cycle in range(16):
		if _hand_has(core, card_id):
			return {"returned": true, "cycles": cycle, "batch_after": (core.get("_state") as Dictionary).get("batch_index")}
		var state: Dictionary = core.get("_state")
		if str(state.get("phase")) == DbgCore.PHASE_MAINTENANCE:
			var ending := _native_apply(core, "intent.fixture.end.%s.%d" % [tag, cycle], actor, DbgCore.ACTION_END_MAINTENANCE, {}, false)
			_expect(ending.get("success") == true, "actual native explicit maintenance end accepted")
		var hand: Array = ((core.get("_state") as Dictionary).get("hand", []) as Array).duplicate(true)
		for card_variant in hand:
			var card: Dictionary = card_variant
			var source := str(card.get("instance_id"))
			if source == card_id:
				return {"returned": true, "cycles": cycle, "batch_after": (core.get("_state") as Dictionary).get("batch_index")}
			var played := _native_apply(core, "intent.fixture.cycle." + ("%s.%d.%s" % [tag, cycle, source]).sha256_text(), actor, DbgCore.ACTION_PLAY_CARD, {"instance_id": source}, false)
			_expect(played.get("success") == true, "native DBG ordinary hand source cycles to discard")
		var complete := _native_apply(core, "intent.fixture.complete.%s.%d" % [tag, cycle], actor, DbgCore.ACTION_COMPLETE_BATCH, {}, true)
		_expect(complete.get("success") == true, "native authority complete_batch draws and reshuffles normally")
		var end := _native_apply(core, "intent.fixture.next.%s.%d" % [tag, cycle], actor, DbgCore.ACTION_END_MAINTENANCE, {}, false)
		_expect(end.get("success") == true, "next batch begins through native explicit maintenance end")
	return {"returned": _hand_has(core, card_id), "cycles": 16, "batch_after": (core.get("_state") as Dictionary).get("batch_index")}

func _native_apply(core: RefCounted, request_id: String, actor: String, action: String, arguments: Dictionary, authority: bool) -> Dictionary:
	var intent: Dictionary = core.call("create_intent", request_id, actor, action, arguments, DbgCore.DECISION_AUTHORITY if authority else DbgCore.DECISION_PLAYER_EXPLICIT)
	return core.call("apply_intent", intent) as Dictionary

func _hand_has(core: RefCounted, card_id: String) -> bool:
	for row in core.call("authoritative_hand_identity_rows_v1", str((core.get("_state") as Dictionary).get("owner_player_id"))) as Array:
		if str((row as Dictionary).get("instance_id")) == card_id:
			return true
	return false

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL|", label)

func _finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	var report := {"schema": "V076MissionBoundMilitaryWithdrawalNativeLifecycleFixtureV1", "status": status, "checks": _checks, "failures": _failures, "cases": _cases, "natural_gameplay": false, "production_green": false, "human_green": false, "not_frame_fluency_evidence": true}
	var dir_error := DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
	if dir_error != OK:
		push_error("E report directory failed")
		quit(1)
		return
	var file := FileAccess.open(_report_path, FileAccess.WRITE)
	if file == null:
		push_error("E report open failed")
		quit(1)
		return
	file.store_string(JSON.stringify(report, "\t") + "\n")
	file.close()
	print("V076_MISSION_BOUND_WITHDRAW_CYCLE|", status, "|checks=", _checks, "|fails=", _failures.size())
	quit(0 if _failures.is_empty() else 1)

