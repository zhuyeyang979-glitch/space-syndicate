extends SceneTree

# Stored profile compatibility fixture. Reads only Root's immutable copied
# archive, never a user profile or Main. Fresh native DBG receipts below are
# isolated fixtures; historical bytes and native receipts are never rewritten.
const Progress := preload("res://scripts/v076/chapter/v076_chapter_progress.gd")
const ObjectiveAdapter := preload("res://scripts/v076/chapter/v076_chapter_objective_adapter.gd")
const MilitaryObjective := preload("res://scripts/v076/chapter/v076_military_chapter_objective.gd")
const Witness := preload("res://scripts/v076/chapter/v076_military_chapter_witness.gd")
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Registry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const WithdrawalIdentity := preload("res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd")
const ARCHIVE := "E:/SpaceSyndicateData/development/20261002/ai-private-military-route-001/mission-bound-withdraw-v1/archived-five-chapter-progress-original.save"
const ARCHIVE_SHA := "137236ADF1F4D5FCF0FEF2FB13105468A4DC8C8BDD35BE2CB9AB6A3D1F60C9B7"
const BINDINGS := {
	"res://scripts/v076/chapter/v076_military_chapter_witness.gd": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6",
	"res://scripts/v076/chapter/v076_military_chapter_objective.gd": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68",
	"res://scripts/v076/chapter/v076_chapter_objective_adapter.gd": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058",
	"res://scripts/v076/direct_action/v076_military_withdrawal_identity.gd": "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB",
}
var _checks := 0
var _failures: Array[String] = []
var _report_path := ""
var _evidence: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_report_path = OS.get_environment("V076_STORED_MILITARY_COMPAT_REPORT_PATH")
	if _report_path.is_empty() or not _report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E-only V076_STORED_MILITARY_COMPAT_REPORT_PATH")
		quit(1)
		return
	for path in BINDINGS:
		if not str(BINDINGS[path]).is_empty():
			_expect(FileAccess.get_sha256(str(path)).to_upper() == str(BINDINGS[path]), "exact selected compatibility source " + str(path))
	_expect(FileAccess.get_sha256(ARCHIVE).to_upper() == ARCHIVE_SHA, "Root copied original five-chapter save exact SHA256")
	if not _failures.is_empty():
		_finish()
		return
	var file := FileAccess.open(ARCHIVE, FileAccess.READ)
	_expect(file != null and file.get_length() == 86652, "bounded archived five-chapter progress readable")
	if file == null:
		_finish()
		return
	var saved: Variant = file.get_var(false)
	file.close()
	_expect(saved is Dictionary, "actual native serialized save dictionary")
	if not saved is Dictionary:
		_finish()
		return
	var original_save: Dictionary = saved
	var before_saved := var_to_bytes(original_save)
	var state: Dictionary = original_save.get("state", {})
	var completed: Dictionary = state.get("completed_by_chapter", {})
	_expect(completed.size() == 5 and completed.has(Catalog.FOURTH_CHAPTER_ID), "actual original complete five-chapter profile")
	var old_completion: Dictionary = completed.get(Catalog.FOURTH_CHAPTER_ID, {})
	var old_witness: Dictionary = old_completion.get("military_native_witness", {})
	var old_withdrawal: Dictionary = old_witness.get("dbg_withdrawal_receipt", {})
	var card_id := str(old_witness.get("card_instance_id", ""))
	_expect(old_withdrawal.get("request_id") == "intent.v076.military.withdraw.%s" % card_id, "archive contains actual historical fixed-source native withdrawal identity")
	_expect(bool(Witness.validation_report_for_stored_progress(old_witness).get("valid", false)), "stored-only legacy witness validates full native typed evidence")
	_expect(not bool(Witness.validation_report(old_witness).get("valid", true)), "live witness always rejects legacy fixed-source identity")
	_expect(bool(MilitaryObjective.validate_stored_completion(old_completion).get("valid", false)), "archive completion validates unchanged acquisition/draw/mission/cost/withdraw chain")
	_expect(not bool(MilitaryObjective.validate_completion(old_completion).get("valid", true)), "live native completion rejects historical identity")
	_expect(bool(ObjectiveAdapter.validate_stored_completion(old_completion).get("valid", false)), "stored adapter chooses explicit history-only military validation")
	_expect(not bool(ObjectiveAdapter.validate_completion(old_completion).get("valid", true)), "new completion adapter never accepts history-only identity")
	var restored := Progress.restore_save_state(original_save)
	_expect(restored.get("restored") == true, "actual original five-chapter native save restores")
	_expect(var_to_bytes(restored.get("state", {})) == var_to_bytes(state), "full stored proof and state restored byte-for-byte without rewriting native receipts")
	_expect(Progress.to_save_state(restored.get("state", {})) == original_save, "legacy progress can persist again with all original historical evidence unchanged")
	for chapter_id in Catalog.chapter_ids():
		var access := Progress.chapter_access(restored.get("state", {}), str(chapter_id))
		_expect(access.get("available") == true and access.get("already_completed") == true, "earned chapter remains available/completed " + str(chapter_id))
	var prereqs := state.duplicate(true)
	var pre_completed: Dictionary = prereqs.get("completed_by_chapter", {})
	pre_completed.erase(Catalog.FOURTH_CHAPTER_ID)
	pre_completed.erase(Catalog.FIFTH_CHAPTER_ID)
	prereqs["revision"] = pre_completed.size()
	prereqs["granted_unlocks"] = Progress._unlocks_from_completions(pre_completed)
	_seal(prereqs, "progress_fingerprint")
	_expect(bool(Progress.validation_report(prereqs).get("valid", false)), "unchanged original first-three prerequisites validate")
	var before_pre := var_to_bytes(prereqs)
	var old_award := Progress.record_completion(prereqs, old_completion)
	_expect(old_award.get("accepted") == false and old_award.get("reason_code") == "chapter_completion_invalid", "old saved completion cannot be replayed as a new live reward")
	_expect(before_pre == var_to_bytes(prereqs), "rejected old live reward preserves prerequisite profile")
	var sid := str(old_witness.get("submission_id"))
	var actor := str(old_witness.get("actor_id"))
	var expected_id := WithdrawalIdentity.request_id(sid, actor, card_id)
	var fresh_receipt := _fresh_native_withdrawal(old_witness, expected_id)
	if fresh_receipt.is_empty():
		_finish()
		return
	var new_completion := _completion_with_withdrawal(old_completion, fresh_receipt)
	var new_witness: Dictionary = new_completion.get("military_native_witness", {})
	_expect(bool(Witness.validation_report(new_witness).get("valid", false)), "fresh actual native per-mission DBG receipt validates live witness")
	_expect(bool(Witness.validation_report_for_stored_progress(new_witness).get("valid", false)), "new mission identity also validates stored witness")
	_expect(bool(MilitaryObjective.validate_completion(new_completion).get("valid", false)), "new mission-bound completion validates live full objective chain")
	_expect(bool(ObjectiveAdapter.validate_completion(new_completion).get("valid", false)), "new mission-bound completion validates new reward adapter")
	var new_award := Progress.record_completion(prereqs, new_completion)
	_expect(new_award.get("accepted") == true and new_award.get("new_completion") == true, "new mission-bound completion records once after old prerequisites")
	var new_saved := Progress.to_save_state(new_award.get("state", {}))
	var new_restore := Progress.restore_save_state(new_saved)
	_expect(new_restore.get("restored") == true and new_restore.get("state") == new_award.get("state"), "new mission-bound progress saves and restores through same unchanged native Save schema")
	var before_duplicate := var_to_bytes(new_award.get("state", {}))
	var duplicated := Progress.record_completion(new_award.get("state", {}), new_completion)
	_expect(duplicated.get("accepted") == true and duplicated.get("new_completion") == false and before_duplicate == var_to_bytes(duplicated.get("state", {})), "new completion replay cannot grant a second progress revision")
	# A fully valid freshly signed native receipt with a different request ID
	# still fails both live and archive predicates. Do not weaken typed checks.
	var wrong_receipt := _fresh_native_withdrawal(old_witness, "intent.fixture.wrong.withdraw." + expected_id.sha256_text())
	if not wrong_receipt.is_empty():
		var wrong_completion := _completion_with_withdrawal(old_completion, wrong_receipt)
		var wrong_witness: Dictionary = wrong_completion.get("military_native_witness", {})
		_expect(not bool(Witness.validation_report_for_stored_progress(wrong_witness).get("valid", true)), "stored history rejects arbitrary correctly signed native withdrawal ID")
		_expect(not bool(MilitaryObjective.validate_stored_completion(wrong_completion).get("valid", true)), "archive completion cannot borrow arbitrary native signed receipt")
	for bad in ["native_signature", "actor", "source", "fee", "withdrawal_pending", "duplicate_execution"]:
		var altered := old_completion.duplicate(true)
		var altered_witness: Dictionary = altered.get("military_native_witness", {})
		match bad:
			"native_signature": (altered_witness.get("dbg_withdrawal_receipt") as Dictionary)["receipt_fingerprint"] = "f".repeat(64)
			"actor": altered_witness["actor_id"] = "player.fixture.other"
			"source": altered_witness["card_instance_id"] = "dbg.fixture.other"
			"fee": (altered_witness.get("asset_consumption") as Dictionary)["outcome"] = "released"
			"withdrawal_pending": altered_witness["phase"] = "EXECUTED_ONCE"
			"duplicate_execution": altered_witness["execution_count"] = 2
		_seal(altered_witness, "witness_fingerprint")
		altered["batch_state_fingerprint"] = altered_witness.get("witness_fingerprint")
		_seal(altered, "result_fingerprint")
		_expect(not bool(MilitaryObjective.validate_stored_completion(altered).get("valid", true)), "historical completion keeps original inner validation: " + bad)
	_expect(before_saved == var_to_bytes(original_save), "all readonly validation and isolated fixture derivation preserve original loaded archive bytes")
	_expect(FileAccess.get_sha256(ARCHIVE).to_upper() == ARCHIVE_SHA, "original copied archive remains exact SHA256 after test")
	_evidence = {"old_save_sha256": ARCHIVE_SHA, "old_chapters": completed.size(), "old_native_identity": "legacy_fixed_source", "new_native_identity_length": expected_id.length(), "stored_legacy_accepted": restored.get("restored"), "new_live_award_accepted": new_award.get("accepted"), "new_saved_restore_accepted": new_restore.get("restored"), "historical_receipts_rewritten": false, "natural_gameplay": false}
	_finish()

func _fresh_native_withdrawal(old_witness: Dictionary, request_id: String) -> Dictionary:
	var actor := str(old_witness.get("actor_id"))
	var card_id := str(old_witness.get("card_instance_id"))
	var definition := Registry.definition(str(old_witness.get("card_definition_id")))
	var core := DbgCore.new()
	_expect(core.initialize(actor, 20260930).get("initialized") == true, "isolated native DBG witness source initialized")
	var spec := core.standard_card_spec_for_active_profile(str(definition.get("primary_color")), str(definition.get("card_type")), int(definition.get("level")))
	_expect(not spec.is_empty(), "same paid registered military definition available")
	if spec.is_empty():
		return {}
	var save := core.to_save_data()
	var state: Dictionary = save.get("state", {})
	var card := DbgCore._card_from_spec(spec, card_id)
	var draw: Array = (state.get("draw_pile", []) as Array).duplicate(true)
	draw.append_array((state.get("hand", []) as Array).duplicate(true))
	state["draw_pile"] = draw
	state["hand"] = [card]
	state["next_instance_sequence"] = maxi(int(state.get("next_instance_sequence")), int(card_id.get_slice(".", card_id.get_slice_count(".") - 1)) + 1)
	_expect(DbgCore._state_valid(state), "fresh registered DBG fixture retains original complete lineage invariants")
	save["state"] = state
	save["document_section"] = DbgCore._document_save_section(state)
	save["state_fingerprint"] = DbgCore._fingerprint(state)
	save["core_fingerprint"] = DbgCore._core_fingerprint(state)
	_expect(core.apply_save_data(save).get("applied") == true, "fresh isolated typed source imports through original native Save validation")
	var intent := core.create_intent(request_id, actor, DbgCore.ACTION_PLAY_CARD, {"instance_id": card_id})
	var receipt := core.apply_intent(intent)
	_expect(receipt.get("success") == true and DbgCore.validate_receipt(receipt).is_empty(), "fresh native typed withdrawal receipt actually generated")
	return receipt if receipt.get("success") == true else {}

func _completion_with_withdrawal(original: Dictionary, receipt: Dictionary) -> Dictionary:
	# Isolated fixture only; never writes or updates the archived proof.
	var result := original.duplicate(true)
	var witness: Dictionary = result.get("military_native_witness", {})
	witness["dbg_withdrawal_receipt"] = receipt.duplicate(true)
	_seal(witness, "witness_fingerprint")
	result["batch_state_fingerprint"] = witness.get("witness_fingerprint")
	_seal(result, "result_fingerprint")
	return result

func _seal(value: Dictionary, field: String) -> void:
	value.erase(field)
	value[field] = Identity.canonical_sha256(value)

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL|", label)

func _finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	var report := {"schema": "V076StoredMilitaryProgressCompatibilityFixtureV1", "status": status, "checks": _checks, "failures": _failures, "evidence": _evidence, "natural_gameplay": false, "human_green": false, "production_green": false, "visual_acceptance": false, "not_frame_fluency_evidence": true}
	if DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir()) != OK:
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
	print("V076_STORED_MILITARY_COMPAT|", status, "|checks=", _checks, "|fails=", _failures.size())
	quit(0 if _failures.is_empty() else 1)

