extends SceneTree

const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const BaselineCatalog := preload("res://tests/fixtures/v076_chapter_catalog_v1_baseline.gd")
const BeforeSecondPolicy := preload("res://tests/fixtures/v076_chapter_catalog_pre_second_goal_policy.gd")
const BeforeGoodsPool := preload("res://tests/fixtures/v076_chapter_catalog_pre_second_goods_pool.gd")
const TeachingPool := preload("res://scripts/v076/chapter/v076_chapter_commodity_supply_profile.gd")
const LegacySecondRevision1 := preload("res://scripts/v076/chapter/v076_chapter_second_revision1_compatibility.gd")
const RuntimeSetup := preload("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd")
const Objective := preload("res://scripts/v076/chapter/v076_chapter_objective_adapter.gd")
const Progress := preload("res://scripts/v076/chapter/v076_chapter_progress.gd")
const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const TrackPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const MATCH_ID := "match.chapter.two.fixture"
const LOCAL_ID := "player.local"
const PAID_CARD_ID := "card.fixture.normal.factory.life.1"

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_expect(Catalog.definition(Catalog.FIRST_CHAPTER_ID) == BaselineCatalog.definition(BaselineCatalog.FIRST_CHAPTER_ID), "first complete definition is unchanged")
	_expect(Catalog.start_contract(Catalog.FIRST_CHAPTER_ID) == BaselineCatalog.start_contract(BaselineCatalog.FIRST_CHAPTER_ID), "first chapter contract and fingerprint remain exact")
	_expect(Catalog.field_support_report() == BaselineCatalog.field_support_report(), "unsupported production setup claims do not change")
	var contract := Catalog.start_contract(Catalog.SECOND_CHAPTER_ID)
	_expect(bool(Catalog.validate_start_contract(contract).get("valid", false)), "second declared contract validates")
	_expect(int(contract.get("chapter_revision", -1)) == 3 and str(contract.get("match_victory_policy", "")) == "chapter_goal_only", "second revision 3 explicitly declares its teaching pool and retains chapter-only terminal policy")
	_expect((contract.get("setup_declaration", {}) as Dictionary).get("card_pool") == TeachingPool.declaration(), "new-game pool is declared in the exact sealed chapter contract")
	_expect(TeachingPool.track_config_for_contract(contract) == TeachingPool.track_config(), "only current second contract yields the closed six-SKU Track profile")
	_expect(TeachingPool.track_config_for_contract(Catalog.start_contract(Catalog.FIRST_CHAPTER_ID)).is_empty() and TeachingPool.track_config_for_contract({}).is_empty(), "first and standard do not acquire the chapter-2 teaching pool")
	_expect(str((Catalog.definition(Catalog.SECOND_CHAPTER_ID).get("victory_declaration", {}) as Dictionary).get("match_victory_policy", "")) == "chapter_goal_only", "visible chapter definition and sealed start contract agree on terminal policy")
	_expect((contract.get("setup_declaration", {}) as Dictionary).get("initial_assets") == _assets(0), "second chapter retains true zero-asset genesis")
	_expect((Catalog.definition(Catalog.SECOND_CHAPTER_ID).get("prerequisite_chapter_ids", []) as Array) == [Catalog.FIRST_CHAPTER_ID], "second unlock explicitly depends on first completion")
	var initial_progress := Progress.create_state()
	_expect(not bool(Progress.chapter_access(initial_progress, Catalog.SECOND_CHAPTER_ID).get("available", true)), "second is locked before first")
	var first_adapter := Objective.new()
	first_adapter.initialize(Catalog.start_contract(Catalog.FIRST_CHAPTER_ID), MATCH_ID, LOCAL_ID)
	var first_result := first_adapter.observe_committed_batch(_resolved_fixture("starter_bootstrap", "card.fixture.starter.1", 0, 1))
	_expect(bool(first_result.get("newly_completed", false)), "first unchanged Starter goal still completes through real Core")
	var first_completion := first_result.get("completion", {}) as Dictionary
	_expect(first_completion.size() == Objective.RESULT_FIELDS.size(), "first completion retains exact original shape")
	var first_record := Progress.record_completion(initial_progress, first_completion)
	var first_progress := first_record.get("state", {}) as Dictionary
	_expect(bool(Progress.chapter_access(first_progress, Catalog.SECOND_CHAPTER_ID).get("available", false)), "actual first completion opens second prerequisite")
	_expect(bool(Progress.restore_save_state(Progress.to_save_state(first_progress)).get("restored", false)), "first-only local save stays compatible")

	var paid_state := _resolved_fixture("standard", PAID_CARD_ID, 1, 2)
	var paid_bytes := var_to_bytes(paid_state)
	_expect(bool(BatchCore.validation_report(paid_state).get("valid", false)), "paid action semantic fixture uses the real closed Core state")
	var adapter := Objective.new()
	adapter.initialize(contract, MATCH_ID, LOCAL_ID)
	var observed := adapter.observe_committed_batch(paid_state)
	_expect(not bool(observed.get("newly_completed", true)), "standard paid action without acquired-source proof cannot complete")
	var acquisition := _acquisition_fixture()
	var presentation := acquisition.get("presentation", {}) as Dictionary
	var track := acquisition.get("track", {}) as Dictionary
	var journal := acquisition.get("journal", {}) as Dictionary
	var presentation_bytes := var_to_bytes(presentation)
	var accepted := adapter.observe_track_acquisition(presentation, track, journal)
	_expect(bool(accepted.get("accepted", false)) and bool(accepted.get("new_acquisition", false)), "closed matching three-part semantic acquisition proof is observed")
	_expect(int(adapter.acquisition_snapshot().get("acquired_normal_facility_count", -1)) == 1, "acquisition has a separate read-only count")
	_expect(not bool(adapter.snapshot().get("completed", true)), "acquiring a card alone never completes paid construction")
	accepted = adapter.observe_track_acquisition(presentation, track, journal)
	_expect(bool(accepted.get("accepted", false)) and not bool(accepted.get("new_acquisition", true)), "same acquisition is counted once")
	_expect(var_to_bytes(presentation) == presentation_bytes, "acquisition observer never mutates producer receipts")
	observed = adapter.observe_committed_batch(paid_state)
	_expect(bool(observed.get("newly_completed", false)), "same acquired card paying exact normal cost and actually building satisfies second")
	var second_completion := observed.get("completion", {}) as Dictionary
	_expect(bool(Objective.validate_completion(second_completion).get("valid", false)), "second completion validates its acquired-source and paid-action evidence")
	_expect(second_completion.size() == Objective.RESULT_FIELDS.size() + 2, "only second result adds purchase and payment evidence")
	_expect(var_to_bytes(paid_state) == paid_bytes, "objective completion never writes facilities, assets, receipts, or world time")
	observed = adapter.observe_committed_batch(paid_state)
	_expect(not bool(observed.get("newly_completed", true)), "paid completion replay does not repeat rewards")
	_expect(not bool(Progress.record_completion(initial_progress, second_completion).get("accepted", true)), "valid second proof cannot bypass local first prerequisite")
	var second_record := Progress.record_completion(first_progress, second_completion)
	_expect(bool(second_record.get("accepted", false)), "second proof records after first")
	var full_progress := second_record.get("state", {}) as Dictionary
	_expect(int(full_progress.get("revision", -1)) == 2 and bool(Progress.validation_report(full_progress).get("valid", false)), "two chapters produce exactly two valid local revisions")
	_expect((full_progress.get("granted_unlocks", {}) as Dictionary) == {"chapter_ids": [], "role_ids": []}, "no unimplemented chapter or role ability reward is invented")
	_expect(Progress.restore_save_state(Progress.to_save_state(full_progress)).get("state") == full_progress, "both completed chapters save and restore exactly")
	_expect(not bool(Progress.record_completion(full_progress, second_completion).get("new_completion", true)), "repeated chapter result cannot increase progress revision")
	_check_revision_compatibility(first_progress, second_completion)
	_check_revision2_compatibility(first_progress, second_completion)

	_check_invalid_acquisitions(contract, acquisition)
	_check_nonqualifying(contract, acquisition, "standard", "card.fixture.other.1", 1, 2, "different normal card instance is not the purchased card")
	_check_nonqualifying(contract, acquisition, "standard", PAID_CARD_ID, 0, 2, "zero-reserved normal action is not a paid construction")
	_check_nonqualifying(contract, acquisition, "starter_bootstrap", PAID_CARD_ID, 0, 2, "Starter privilege never substitutes for normal payment")
	_check_nonqualifying(contract, acquisition, "standard", PAID_CARD_ID, 1, 1, "buy-to-discard cannot instantly play in the same acquisition batch")
	var missing_payment := second_completion.duplicate(true)
	((missing_payment.get("paid_action_evidence", []) as Array)[0] as Dictionary)["reserved_assets"] = _assets(0)
	missing_payment = Objective._seal_result(missing_payment)
	_expect(not bool(Objective.validate_completion(missing_payment).get("valid", true)), "resealed paid completion with zero actual payment rejects")
	var skipped := Progress.create_state()
	(skipped.get("completed_by_chapter", {}) as Dictionary)[Catalog.SECOND_CHAPTER_ID] = second_completion
	skipped["revision"] = 1
	skipped = Progress._seal_state(skipped)
	_expect(not bool(Progress.validation_report(skipped).get("valid", true)), "resealed local save cannot omit required first completion")
	_finish()


func _check_revision_compatibility(first_progress: Dictionary, current_completion: Dictionary) -> void:
	# Semantic fixtures only, never claimed as an actual old player save. The
	# frozen old Catalog comes from the real pre-edit source, independently of
	# the production compatibility definition and its fingerprint computation.
	for chapter_id in [Catalog.FIRST_CHAPTER_ID, Catalog.THIRD_CHAPTER_ID, Catalog.FOURTH_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID]:
		_expect(var_to_bytes(Catalog.definition(chapter_id)) == var_to_bytes(BeforeSecondPolicy.definition(chapter_id)), "other chapter definition stays exact: " + chapter_id)
		_expect(var_to_bytes(Catalog.start_contract(chapter_id)) == var_to_bytes(BeforeSecondPolicy.start_contract(chapter_id)), "other chapter sealed contract stays exact: " + chapter_id)
	var old_contract := BeforeSecondPolicy.start_contract(Catalog.SECOND_CHAPTER_ID)
	_expect(var_to_bytes(LegacySecondRevision1.start_contract_for_storage()) == var_to_bytes(old_contract), "stored revision 1 contract is byte-exact to independent pre-edit Catalog")
	_expect((old_contract.get("objective_spec", {}) as Dictionary) == (Catalog.start_contract(Catalog.SECOND_CHAPTER_ID).get("objective_spec", {}) as Dictionary), "paid goal, acquisition route and costs remain exact")
	_expect((old_contract.get("game_parameters", {}) as Dictionary) == (Catalog.start_contract(Catalog.SECOND_CHAPTER_ID).get("game_parameters", {}) as Dictionary), "zero-asset map/deck/seed request is not rewritten")
	_expect(not bool(Catalog.validate_start_contract(old_contract).get("valid", true)), "obsolete revision 1 cannot start a new current lesson")
	_expect(not bool(RuntimeSetup.validate_request(old_contract, old_contract.get("game_parameters", {}) as Dictionary).get("valid", true)), "actual new-game setup rejects obsolete sealed start contract")
	_expect(bool(RuntimeSetup.validate_request(Catalog.start_contract(Catalog.SECOND_CHAPTER_ID), Catalog.start_contract(Catalog.SECOND_CHAPTER_ID).get("game_parameters", {}) as Dictionary).get("valid", false)), "current second contract follows actual production setup validation")
	_expect(str(RuntimeSetup.validate_request({}, old_contract.get("game_parameters", {}) as Dictionary).get("reason_code", "")) == "standard_runtime_setup", "standard empty chapter contract keeps its existing setup path")
	var old_completion := current_completion.duplicate(true)
	old_completion["chapter_revision"] = old_contract["chapter_revision"]
	old_completion["chapter_fingerprint"] = old_contract["chapter_fingerprint"]
	old_completion = Objective._seal_result(old_completion)
	_expect(bool(Objective.validate_stored_completion(old_completion).get("valid", false)), "strict old paid evidence validates only as stored history")
	_expect(not bool(Objective.validate_completion(old_completion).get("valid", true)), "live completion submission rejects old revision 1")
	_expect(not bool(Progress.record_completion(first_progress, old_completion).get("accepted", true)), "new progress writes cannot introduce obsolete completion")
	var old_progress := first_progress.duplicate(true)
	(old_progress.get("completed_by_chapter", {}) as Dictionary)[Catalog.SECOND_CHAPTER_ID] = old_completion.duplicate(true)
	old_progress["revision"] = 2
	old_progress = Progress._seal_state(old_progress)
	var old_bytes := var_to_bytes(old_progress)
	_expect(bool(Progress.validation_report(old_progress).get("valid", false)), "existing state containing strict revision 1 completion remains valid")
	var old_save := Progress.to_save_state(old_progress)
	var old_save_bytes := var_to_bytes(old_save)
	var restored := Progress.restore_save_state(old_save)
	_expect(bool(restored.get("restored", false)) and var_to_bytes(restored.get("state", {})) == old_bytes, "revision 1 save restores exact old completion, revision and unlock bytes")
	_expect(var_to_bytes(old_save) == old_save_bytes, "readback never rewrites or reseals old saved history")
	var replay := Progress.record_completion(old_progress, current_completion)
	_expect(bool(replay.get("accepted", false)) and not bool(replay.get("new_completion", true)) and var_to_bytes(replay.get("state", {})) == old_bytes, "new revision completion preserves prior historical proof and grants no duplicate progress")
	for mutation in ["unknown_revision", "wrong_old_hash", "zero_cost", "same_batch_acquire", "wrong_card"]:
		var changed := old_completion.duplicate(true)
		match mutation:
			"unknown_revision": changed["chapter_revision"] = 4
			"wrong_old_hash": changed["chapter_fingerprint"] = "0".repeat(64)
			"zero_cost": ((changed.get("paid_action_evidence", []) as Array)[0] as Dictionary)["reserved_assets"] = _assets(0)
			"same_batch_acquire": ((changed.get("acquisition_proofs", []) as Array)[0] as Dictionary)["acquired_batch_id"] = changed["completed_batch_id"]
			"wrong_card": ((changed.get("paid_action_evidence", []) as Array)[0] as Dictionary)["card_instance_id"] = "wrong.card"
		changed = Objective._seal_result(changed)
		_expect(not bool(Objective.validate_stored_completion(changed).get("valid", true)), "resealed historical forgery rejects: " + mutation)


func _check_revision2_compatibility(first_progress: Dictionary, current_completion: Dictionary) -> void:
	var old := BeforeGoodsPool.start_contract(Catalog.SECOND_CHAPTER_ID)
	_expect(var_to_bytes(LegacySecondRevision1.start_contract_for_storage(2)) == var_to_bytes(old), "stored revision 2 equals independent actual pre-pool Catalog bytes")
	_expect(old.get("objective_spec") == Catalog.start_contract(Catalog.SECOND_CHAPTER_ID).get("objective_spec"), "pool change never relaxes purchase/draw/payment/construction objective")
	_expect(old.get("game_parameters") == Catalog.start_contract(Catalog.SECOND_CHAPTER_ID).get("game_parameters"), "map/seed request remains the existing reproducible one")
	_expect(TeachingPool.track_config_for_contract(old).is_empty() and not bool(Catalog.validate_start_contract(old).get("valid", true)), "obsolete revision 2 is not a new-game profile or live start")
	var historical := current_completion.duplicate(true)
	historical["chapter_revision"] = old["chapter_revision"]
	historical["chapter_fingerprint"] = old["chapter_fingerprint"]
	historical = Objective._seal_result(historical)
	_expect(bool(Objective.validate_stored_completion(historical).get("valid", false)) and not bool(Objective.validate_completion(historical).get("valid", true)), "revision 2 remains strict stored history and cannot be a new live completion")
	_expect(not bool(Progress.record_completion(first_progress, historical).get("accepted", true)), "current writes cannot create an obsolete revision 2 completion")
	var prior := first_progress.duplicate(true)
	(prior.get("completed_by_chapter", {}) as Dictionary)[Catalog.SECOND_CHAPTER_ID] = historical
	prior["revision"] = 2
	prior = Progress._seal_state(prior)
	var before := var_to_bytes(prior)
	var saved := Progress.to_save_state(prior)
	_expect(not saved.is_empty() and var_to_bytes(Progress.restore_save_state(saved).get("state", {})) == before, "revision 2 save restores without rewriting historical evidence")
	var replay := Progress.record_completion(prior, current_completion)
	_expect(bool(replay.get("accepted", false)) and not bool(replay.get("new_completion", true)) and var_to_bytes(replay.get("state", {})) == before, "revision 3 replay preserves revision 2 record and grants no duplicate progress")
	var malformed := historical.duplicate(true)
	((malformed.get("paid_action_evidence", []) as Array)[0] as Dictionary)["reserved_assets"] = _assets(0)
	malformed = Objective._seal_result(malformed)
	_expect(not bool(Objective.validate_stored_completion(malformed).get("valid", true)), "revision 2 resealed zero-payment forgery still rejects")
	for chapter_id in [Catalog.FIRST_CHAPTER_ID, Catalog.THIRD_CHAPTER_ID, Catalog.FOURTH_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID]:
		_expect(var_to_bytes(Catalog.definition(chapter_id)) == var_to_bytes(BeforeGoodsPool.definition(chapter_id)) and var_to_bytes(Catalog.start_contract(chapter_id)) == var_to_bytes(BeforeGoodsPool.start_contract(chapter_id)), "pool change leaves other chapter dictionaries/contracts exact: " + chapter_id)


func _resolved_fixture(origin: String, card_id: String, cost: int, batch_number: int) -> Dictionary:
	# This is a controlled semantic fixture, not a normal gameplay proof. Cost
	# reservations are real FacilityCore action inputs; production integration
	# separately requires the actual Owner's maintenance boundary after AssetCore.
	var slot := FacilityCore.build_empty_slot("region.000", 0, "factory", "life", 0)
	var action := FacilityCore.build_new_action("action.fixture.build.%d" % batch_number, card_id, LOCAL_ID, 0, slot, _assets(cost), origin, 1)
	var players := [LOCAL_ID, "player.ai.1", "player.ai.2", "player.ai.3"]
	var state := BatchCore.lock_batch("batch.%s.%04d" % [MATCH_ID, batch_number], players, players, {LOCAL_ID: [action], "player.ai.1": [], "player.ai.2": [], "player.ai.3": []}, [slot])
	var resolved := BatchCore.resolve_next(state)
	_expect(bool(resolved.get("accepted", false)), "fixture real Core resolution succeeds")
	return resolved.get("state", {}) as Dictionary


func _acquisition_fixture() -> Dictionary:
	# Synthetic immutable receipts exercise validator semantics only. They are
	# never injected into a Main, Flow, Owner, DBG, Track, or gameplay authority.
	var request_id := "request.fixture.track.normal.1"
	var transaction_id := "transaction.fixture.track.normal.1"
	var track := TrackCore.sealed_copy({
		"schema_version": TrackCore.SCHEMA_VERSION, "interface_id": TrackCore.RECEIPT_INTERFACE_ID, "domain_id": TrackCore.DOMAIN_ID,
		"request_id": request_id, "receipt_id": "receipt.fixture.track.normal.1", "intent_id": request_id,
		"action_id": TrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD, "intent_fingerprint": "a".repeat(64), "accepted": true, "reason_code": "acquisition_committed",
		"source_revision": 1, "result_revision": 2, "committed_core_revision": 2, "destination_zone": "personal_discard",
		"cash_delta": {"external_authority_id": "fixture.cash.local"}, "inventory_commit": {"external_authority_id": "fixture.discard.local"},
		"external_authority_commit_required": true, "public_facts": {},
	}, "receipt_fingerprint")
	var rows: Array = []
	for role in ["cash", "personal_discard"]:
		rows.append({"transaction_id": transaction_id, "request_id": request_id, "participant_role": role,
			"authority_id": "fixture.cash.local" if role == "cash" else "fixture.discard.local", "reservation_id": "fixture.reservation.%s" % role,
			"participant_receipt_fingerprint": "b".repeat(64), "finalize_count": 1})
	var composite := TrackCore.sealed_copy({
		"schema_version": TrackPort.SCHEMA_VERSION, "interface_id": TrackPort.COMPOSITE_RECEIPT_INTERFACE_ID, "ruleset_id": TrackPort.RULESET_ID, "domain_id": TrackPort.DOMAIN_ID,
		"transaction_id": transaction_id, "request_id": request_id, "intent_fingerprint": track.get("intent_fingerprint"), "action_id": TrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD,
		"accepted": true, "reason_code": "acquisition_committed", "source_revision": 1, "result_revision": 2,
		"destination_zone": "personal_discard", "track_receipt": track, "participant_commits": rows, "external_participants_finalized": true,
	}, "receipt_fingerprint")
	var journal := TrackCore.sealed_copy({"schema_version": TrackPort.SCHEMA_VERSION, "interface_id": TrackPort.RECEIPT_JOURNAL_INTERFACE_ID,
		"ruleset_id": TrackPort.RULESET_ID, "domain_id": TrackPort.DOMAIN_ID, "match_instance_id": MATCH_ID,
		"authority_binding_fingerprint": "c".repeat(64), "composite_receipts": [composite]}, "journal_fingerprint")
	var presentation := {"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1", "accepted": true, "receipt_scope": "owner_private", "privacy_class": "CURRENT_PLAYER", "current_player_authorized": true,
		"owner_player_id": LOCAL_ID, "event_kind": "CARD_ACQUIRE", "source_zone": "track", "target_zone": "discard", "batch_id": "batch.%s.0001" % MATCH_ID,
		"receipt_id": "presentation.fixture.acquire.1", "source_receipt_id": track.get("receipt_id"), "source_receipt_fingerprint": track.get("receipt_fingerprint"),
		"source_authority_receipt_id": request_id, "source_authority_receipt_fingerprint": track.get("receipt_fingerprint"),
		"source_track_instance_id": "track.fixture.normal.1", "card_instance_id": PAID_CARD_ID, "card_definition_id": "facility.factory.life.rank_1",
		"card_projection": {"instance_id": PAID_CARD_ID, "definition_id": "facility.factory.life.rank_1", "origin_class": "standard", "card_type": "factory", "level": 1}}
	presentation["receipt_fingerprint"] = Identity.canonical_sha256(presentation)
	return {"presentation": presentation, "track": track, "journal": journal}


func _check_invalid_acquisitions(contract: Dictionary, acquisition: Dictionary) -> void:
	for invalid_kind in ["not_finalized", "duplicate_participant", "foreign_match", "wrong_owner", "hash_changed"]:
		var candidate := acquisition.duplicate(true)
		var journal := candidate.get("journal", {}) as Dictionary
		var composite := ((journal.get("composite_receipts", []) as Array)[0] as Dictionary)
		var presentation := candidate.get("presentation", {}) as Dictionary
		match invalid_kind:
			"not_finalized": composite["external_participants_finalized"] = false
			"duplicate_participant": ((composite.get("participant_commits", []) as Array)[1] as Dictionary)["participant_role"] = "cash"
			"foreign_match": journal["match_instance_id"] = "match.foreign"
			"wrong_owner": presentation["owner_player_id"] = "player.ai.1"
			"hash_changed": presentation["card_instance_id"] = "card.changed"
		if invalid_kind != "hash_changed":
			composite.erase("receipt_fingerprint")
			composite = TrackCore.sealed_copy(composite, "receipt_fingerprint")
			journal["composite_receipts"] = [composite]
			journal.erase("journal_fingerprint")
			journal = TrackCore.sealed_copy(journal, "journal_fingerprint")
			presentation.erase("receipt_fingerprint")
			presentation["receipt_fingerprint"] = Identity.canonical_sha256(presentation)
		var adapter := Objective.new()
		adapter.initialize(contract, MATCH_ID, LOCAL_ID)
		_expect(not bool(adapter.observe_track_acquisition(presentation, candidate.get("track", {}) as Dictionary, journal).get("accepted", true)), "%s acquisition rejects" % invalid_kind)


func _check_nonqualifying(contract: Dictionary, acquisition: Dictionary, origin: String, card_id: String, cost: int, batch_number: int, label: String) -> void:
	var adapter := Objective.new()
	adapter.initialize(contract, MATCH_ID, LOCAL_ID)
	adapter.observe_track_acquisition(acquisition.get("presentation", {}) as Dictionary, acquisition.get("track", {}) as Dictionary, acquisition.get("journal", {}) as Dictionary)
	var result := adapter.observe_committed_batch(_resolved_fixture(origin, card_id, cost, batch_number))
	_expect(bool(result.get("accepted", false)) and not bool(result.get("newly_completed", true)), label)


func _assets(life_cost: int) -> Dictionary:
	return {"life": life_cost, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure in _failures:
		printerr(failure)
	print("V076ChapterTwoSemantics %s checks=%d failures=%d natural_gameplay=false production_integrated=false acquisition_inputs=synthetic_semantic_fixture" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
