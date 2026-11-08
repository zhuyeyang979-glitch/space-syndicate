extends SceneTree

const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const BaselineCatalog := preload("res://tests/fixtures/v076_chapter_catalog_two_chapter_baseline.gd")
const SetupContract := preload("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd")
const CapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const MonsterCore := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const Objective := preload("res://scripts/v076/chapter/v076_chapter_objective_adapter.gd")
const Progress := preload("res://scripts/v076/chapter/v076_chapter_progress.gd")
const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const TrackPort := preload("res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd")
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const MATCH_ID := "match.chapter.three.setup.fixture"
const LOCAL_ID := "player.human.7"
const PLAYERS := [LOCAL_ID, "player.ai.1", "player.ai.2", "player.ai.3"]
const PAID_CARD_ID := "card.fixture.normal.factory.life.1"

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_expect(Catalog.chapter_ids() == [Catalog.FIRST_CHAPTER_ID, Catalog.SECOND_CHAPTER_ID, Catalog.THIRD_CHAPTER_ID], "three explicitly ordered candidate definitions")
	for chapter_id in [Catalog.FIRST_CHAPTER_ID, Catalog.SECOND_CHAPTER_ID]:
		_expect(Catalog.definition(chapter_id) == BaselineCatalog.definition(chapter_id), "%s full dictionary remains exact" % chapter_id)
		_expect(Catalog.start_contract(chapter_id) == BaselineCatalog.start_contract(chapter_id), "%s whole contract including fingerprint remains exact" % chapter_id)
	_expect(Catalog.field_support_report() == BaselineCatalog.field_support_report(), "current production support report remains unchanged")
	var third := Catalog.definition(Catalog.THIRD_CHAPTER_ID)
	var contract := Catalog.start_contract(Catalog.THIRD_CHAPTER_ID)
	var parameters := (contract.get("game_parameters", {}) as Dictionary).duplicate(true)
	_expect(bool(Catalog.validate_start_contract(contract).get("valid", false)), "candidate third contract is exact Catalog data")
	_expect((third.get("prerequisite_chapter_ids", []) as Array) == [Catalog.SECOND_CHAPTER_ID], "third requires actual second completion")
	_expect((third.get("setup_declaration", {}) as Dictionary).get("initial_assets") == _assets(0), "third still starts with zero resources")
	_expect((third.get("setup_declaration", {}) as Dictionary).get("initial_facilities") == [], "third grants no built facilities")
	_expect((third.get("setup_declaration", {}) as Dictionary).get("initial_dbg") == (BaselineCatalog.definition(Catalog.FIRST_CHAPTER_ID).get("setup_declaration", {}) as Dictionary).get("initial_dbg"), "third uses existing Starter DBG without specified monster hands")
	_expect((third.get("setup_declaration", {}) as Dictionary).get("card_pool") == (BaselineCatalog.definition(Catalog.FIRST_CHAPTER_ID).get("setup_declaration", {}) as Dictionary).get("card_pool"), "third reuses the existing supply pool")
	_expect(str((third.get("objective_spec", {}) as Dictionary).get("required_source_status", "")) == "active", "two-monster declaration excludes downed sources")
	_expect(int((third.get("objective_spec", {}) as Dictionary).get("minimum_distinct_monster_families", -1)) == 2, "two-monster declaration requires distinct families")
	_expect(str(contract.get("match_victory_policy", "")) == "chapter_goal_only", "requested third policy is explicit and chapter-scoped")
	_expect((third.get("victory_declaration", {}) as Dictionary).get("runtime_policy_consumer_applied") == true, "declaration selects the explicit chapter-only owner policy consumer")
	_expect(str((third.get("runtime_support_declaration", {}) as Dictionary).get("monster_objective_observer", "")) == "wired_pending_natural_verification", "declaration keeps natural monster verification pending")
	_expect((third.get("unlock_spec", {}) as Dictionary).get("role_ids") == [], "temporary capacity does not unlock a global role bonus")

	var contract_bytes := var_to_bytes(contract)
	var parameter_bytes := var_to_bytes(parameters)
	var roster_bytes := var_to_bytes(PLAYERS)
	for absent in [null, {}]:
		var standard := SetupContract.resolve(absent, parameters, null, null)
		_expect(bool(standard.get("accepted", false)) and (standard.get("character_semantics_by_player", {}) as Dictionary).is_empty(), "standard absent contract retains empty capacity map")
	for chapter_id in [Catalog.FIRST_CHAPTER_ID, Catalog.SECOND_CHAPTER_ID]:
		var earlier := Catalog.start_contract(chapter_id)
		var unchanged := SetupContract.resolve(earlier, earlier.get("game_parameters"), LOCAL_ID, PLAYERS)
		_expect(bool(unchanged.get("accepted", false)) and (unchanged.get("character_semantics_by_player", {}) as Dictionary).is_empty(), "%s retains empty capacity map" % chapter_id)
		var unchanged_state := MonsterCore.new_state(PLAYERS, unchanged.get("character_semantics_by_player", {}) as Dictionary)
		for player_id in PLAYERS:
			_expect(MonsterCore.capacity_for_player(unchanged_state, player_id) == 1, "earlier chapter has base capacity for %s" % player_id)
	var resolved := SetupContract.resolve(contract, parameters, LOCAL_ID, PLAYERS)
	_expect(bool(resolved.get("accepted", false)), "exact third context derives approved semantics")
	var semantics := resolved.get("character_semantics_by_player", {}) as Dictionary
	_expect(semantics.size() == 1 and semantics.has(LOCAL_ID), "map contains only the actual local ID without hardcoded player.local")
	var semantic := semantics.get(LOCAL_ID, {}) as Dictionary
	_expect(bool(CapacityPort.validation_report(semantic).get("valid", false)), "derived semantic is sealed by the existing Port")
	_expect(semantic.size() == CapacityPort.SEMANTIC_FIELDS.size(), "semantic has only existing Port fields")
	_expect(str(semantic.get("player_id", "")) == LOCAL_ID and int(semantic.get("monster_control_capacity_modifier", -1)) == 1, "semantic binds local player and the constant approved modifier")
	var capacity := CapacityPort.capacity_receipt(semantic)
	_expect(int(capacity.get("base_capacity", -1)) == 1 and int(capacity.get("effective_capacity", -1)) == 2, "Port computes base one plus modifier one")
	var monster_state := MonsterCore.new_state(PLAYERS, semantics)
	_expect(bool(MonsterCore.validation_report(monster_state).get("valid", false)), "real MonsterCore accepts the roster-bound capacity map")
	_expect((monster_state.get("sources", {}) as Dictionary).is_empty(), "capacity setup grants no monster source")
	for player_id in PLAYERS:
		_expect(MonsterCore.capacity_for_player(monster_state, player_id) == (2 if player_id == LOCAL_ID else 1), "only actual local capacity changes: %s" % player_id)
	_expect(var_to_bytes(contract) == contract_bytes and var_to_bytes(parameters) == parameter_bytes and var_to_bytes(PLAYERS) == roster_bytes, "pure setup derivation writes no caller input")
	_expect(SetupContract.resolve(contract, parameters, LOCAL_ID, PLAYERS) == resolved, "same context gives deterministic identical semantics")
	var altered_output := resolved.duplicate(true)
	((altered_output.get("character_semantics_by_player", {}) as Dictionary)[LOCAL_ID] as Dictionary)["monster_control_capacity_modifier"] = 99
	_expect(SetupContract.resolve(contract, parameters, LOCAL_ID, PLAYERS) == resolved, "caller output mutation cannot change future setup")
	_check_rejections(contract, parameters)
	_check_progress_prerequisites()
	_finish()


func _check_rejections(contract: Dictionary, parameters: Dictionary) -> void:
	for kind in ["raw_modifier", "unknown_role", "old_passive", "foreign_assignment", "unknown_chapter", "contract_integer_to_float"]:
		var candidate := contract.duplicate(true)
		var roles := (candidate.get("setup_declaration", {}) as Dictionary).get("roles", {}) as Dictionary
		match kind:
			"raw_modifier": candidate["monster_control_capacity_modifier"] = 7
			"unknown_role": roles["assigned_role_ids"] = ["role.99.unapproved"]
			"old_passive": roles["passive"] = {"monster_capacity_bonus": 1}
			"foreign_assignment": roles["assignment_scope"] = "all_players"
			"unknown_chapter": candidate["chapter_id"] = "chapter.99.unapproved"
			"contract_integer_to_float": (candidate.get("game_parameters", {}) as Dictionary)["player_count"] = 4.0
		candidate.erase("contract_fingerprint")
		candidate["contract_fingerprint"] = Identity.canonical_sha256(candidate)
		_expect_rejected(SetupContract.resolve(candidate, parameters, LOCAL_ID, PLAYERS), "%s rejects even with a caller-resealed fingerprint" % kind)
	for kind in ["wrong_seed", "integer_to_float", "extra_field", "raw_modifier", "old_passive"]:
		var request := parameters.duplicate(true)
		match kind:
			"wrong_seed": request["seed"] = int(request["seed"]) + 1
			"integer_to_float": request["player_count"] = 4.0
			"extra_field": request["accelerated"] = false
			"raw_modifier": request["monster_control_capacity_modifier"] = 9
			"old_passive": request["passive"] = {"capacity": 2}
		_expect_rejected(SetupContract.resolve(contract, request, LOCAL_ID, PLAYERS), "%s rejects modified original new-game parameters" % kind)
	for field in SetupContract.EXTERNAL_SEMANTIC_FIELDS:
		var standard_parameters := parameters.duplicate(true)
		standard_parameters[field] = {"unapproved": 1}
		_expect_rejected(SetupContract.resolve({}, standard_parameters, LOCAL_ID, PLAYERS), "standard mode cannot accept external %s" % field)
	_expect_rejected(SetupContract.resolve({LOCAL_ID: CapacityPort.build_semantic(LOCAL_ID, 99)}, parameters, LOCAL_ID, PLAYERS), "raw semantic map cannot replace a Chapter contract")
	_expect_rejected(SetupContract.resolve(contract, parameters, "player.outside", PLAYERS), "foreign local ID rejects")
	_expect_rejected(SetupContract.resolve(contract, parameters, 1, PLAYERS), "nonstring local ID rejects")
	_expect_rejected(SetupContract.resolve(contract, parameters, LOCAL_ID, [LOCAL_ID, LOCAL_ID, "player.ai.2", "player.ai.3"]), "duplicate roster ID rejects")
	_expect_rejected(SetupContract.resolve(contract, parameters, LOCAL_ID, [LOCAL_ID, "player.ai.1", "player.ai.2"]), "roster count must match the exact chapter request")
	_expect_rejected(SetupContract.resolve(contract, parameters, LOCAL_ID, [LOCAL_ID, "Player.Invalid", "player.ai.2", "player.ai.3"]), "invalid actual roster ID rejects instead of Core fallback")
	_expect_rejected(SetupContract.resolve(contract, parameters, LOCAL_ID, {LOCAL_ID: 2}), "external map cannot replace the actual roster array")
	_expect_rejected(SetupContract.resolve("not.a.contract", parameters, LOCAL_ID, PLAYERS), "non-dictionary contract rejects")
	_expect_rejected(SetupContract.resolve(contract, [], LOCAL_ID, PLAYERS), "non-dictionary original parameters reject")


func _check_progress_prerequisites() -> void:
	# These are semantic fixtures built by unchanged first/second Core rules,
	# not receipts injected into a Main or evidence of a natural third chapter.
	var initial := Progress.create_state()
	_expect(not bool(Progress.chapter_access(initial, Catalog.THIRD_CHAPTER_ID).get("available", true)), "third is locked in a new profile")
	var first := Objective.new()
	first.initialize(Catalog.start_contract(Catalog.FIRST_CHAPTER_ID), MATCH_ID, LOCAL_ID)
	var observed := first.observe_committed_batch(_resolved_fixture("starter_bootstrap", "card.fixture.starter.1", 0, 1))
	_expect(bool(observed.get("newly_completed", false)), "unchanged first semantic proof completes")
	var first_record := Progress.record_completion(initial, observed.get("completion", {}) as Dictionary)
	var first_progress := first_record.get("state", {}) as Dictionary
	_expect(bool(first_record.get("accepted", false)), "first proof records under unchanged progress format")
	_expect(not bool(Progress.chapter_access(first_progress, Catalog.THIRD_CHAPTER_ID).get("available", true)), "first completion alone does not unlock third")
	var second := Objective.new()
	second.initialize(Catalog.start_contract(Catalog.SECOND_CHAPTER_ID), MATCH_ID, LOCAL_ID)
	var acquisition := _acquisition_fixture()
	var acquired := second.observe_track_acquisition(acquisition.get("presentation", {}) as Dictionary, acquisition.get("track", {}) as Dictionary, acquisition.get("journal", {}) as Dictionary)
	_expect(bool(acquired.get("accepted", false)), "unchanged second synthetic closed acquisition proof validates")
	observed = second.observe_committed_batch(_resolved_fixture("standard", PAID_CARD_ID, 1, 2))
	_expect(bool(observed.get("newly_completed", false)), "unchanged second paid build proof completes")
	var second_record := Progress.record_completion(first_progress, observed.get("completion", {}) as Dictionary)
	var full_progress := second_record.get("state", {}) as Dictionary
	_expect(bool(second_record.get("accepted", false)), "second proof records under unchanged progress format")
	_expect(bool(Progress.chapter_access(full_progress, Catalog.THIRD_CHAPTER_ID).get("available", false)), "actual second completion satisfies the third prerequisite")
	_expect(int(full_progress.get("revision", -1)) == 2 and (full_progress.get("completed_by_chapter", {}) as Dictionary).size() == 2, "unlocking third invents no third completion")
	_expect(Progress.restore_save_state(Progress.to_save_state(full_progress)).get("state") == full_progress, "existing two-chapter save restores exactly")
	_expect((full_progress.get("granted_unlocks", {}) as Dictionary) == {"chapter_ids": [], "role_ids": []}, "prerequisite access does not fabricate role rewards")


func _expect_rejected(result: Dictionary, label: String) -> void:
	_expect(not bool(result.get("accepted", true)) and (result.get("character_semantics_by_player", {}) as Dictionary).is_empty(), label)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure in _failures:
		printerr(failure)
	print("V076ChapterThreeSetupContract %s checks=%d failures=%d natural_gameplay=false production_integrated=false evidence_class=PURE_SETUP_CONTRACT_FIXTURE does_not_verify_natural_runtime=true" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)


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


func _assets(life_cost: int) -> Dictionary:
	return {"life": life_cost, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}

