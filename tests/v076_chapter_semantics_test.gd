extends SceneTree

const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const ObjectiveAdapter := preload("res://scripts/v076/chapter/v076_chapter_objective_adapter.gd")
const Progress := preload("res://scripts/v076/chapter/v076_chapter_progress.gd")
const BatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FacilityCore := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var contract := Catalog.start_contract(Catalog.FIRST_CHAPTER_ID)
	_expect(bool(Catalog.validate_start_contract(contract).get("valid", false)), "catalog start contract validates")
	var parameters := contract.get("game_parameters", {}) as Dictionary
	_expect(int(parameters.get("player_count", 0)) == 4 and int(parameters.get("region_count", 0)) == 6, "first chapter uses supported 4p/6-region small map")
	_expect(str(parameters.get("geography_complexity", "")) == "SIMPLE", "first chapter geography is explicitly SIMPLE")
	_expect(parameters.has("seed") and parameters.has("map_seed"), "match and map seeds are both explicit")
	var setup := contract.get("setup_declaration", {}) as Dictionary
	var assets := setup.get("initial_assets", {}) as Dictionary
	_expect(assets == _zero_assets(), "chapter uses actual zero-asset genesis default")
	_expect((setup.get("initial_facilities", []) as Array).is_empty(), "chapter declares no prebuilt fixture facilities")
	_expect(int((setup.get("initial_dbg", {}) as Dictionary).get("starter_card_count", 0)) == 12, "chapter declares original 12 Starter cards")
	_expect(not bool((setup.get("card_pool", {}) as Dictionary).get("custom_filter_applied", true)), "default supply is declared rather than pretending a custom filter exists")
	_expect(((setup.get("roles", {}) as Dictionary).get("assigned_role_ids", []) as Array).is_empty(), "art role prompts do not silently become ability bonuses")
	_expect(Catalog.starter_definition_allowed("starter.facility.factory.life.rank_1"), "registered zero-cost Starter factory is allowed")
	_expect(Catalog.starter_definition_allowed("starter.facility.market.life.rank_1"), "registered zero-cost Starter market is allowed")
	_expect(not Catalog.starter_definition_allowed("facility.factory.life.rank_1"), "normal paid facility is not the Starter goal")
	_expect(Catalog.start_contract("chapter.unknown").is_empty(), "unknown chapter has no start contract")
	var mutated := contract.duplicate(true)
	(mutated.get("game_parameters", {}) as Dictionary)["player_count"] = 2
	_expect(not bool(Catalog.validate_start_contract(mutated).get("valid", true)), "unsupported 2p cannot be hidden in a chapter contract")
	mutated = contract.duplicate(true)
	(mutated.get("setup_declaration", {}) as Dictionary)["initial_assets"] = {"life": 999}
	_expect(not bool(Catalog.validate_start_contract(mutated).get("valid", true)), "unimplemented resource override cannot be hidden in contract")
	var separate := Catalog.definition(Catalog.FIRST_CHAPTER_ID)
	separate["chapter_revision"] = 99
	_expect(int(Catalog.definition(Catalog.FIRST_CHAPTER_ID).get("chapter_revision", 0)) == 1, "catalog returns isolated definitions")
	var support := Catalog.field_support_report()
	var player_support := _support_for(support, "player_count")
	_expect((player_support.get("unsupported", []) as Array).has(2), "2p unsupported status is explicit")
	_expect(str(_support_for(support, "roles").get("support", "")) == "supported_default_only", "custom role binding does not claim production support")
	_expect(str(_support_for(support, "chapter_goal").get("support", "")) == "requires_main_owner_observer_wiring", "new observer is not claimed to be integrated by this semantic fixture")

	var fixture := _fixture("starter_bootstrap", true, false)
	var initial := fixture.get("state", {}) as Dictionary
	var initial_bytes := var_to_bytes(initial)
	_expect(bool(BatchCore.validation_report(initial).get("valid", false)), "real Core fixture initial state validates")
	var adapter := ObjectiveAdapter.new()
	_expect(bool(adapter.initialize(contract, "match.chapter.test", "player.local").get("accepted", false)), "observer initializes from a declared contract")
	var observed := adapter.observe_committed_batch(initial)
	_expect(bool(observed.get("accepted", false)), "valid unresolved batch can be observed")
	_expect(int((observed.get("progress", {}) as Dictionary).get("committed_action_count", -1)) == 0, "queued action is never counted as an actual construction")
	_expect(not bool(observed.get("newly_completed", true)), "queued intent cannot complete chapter")
	_expect(var_to_bytes(initial) == initial_bytes, "observation never edits authoritative input")
	var first := BatchCore.resolve_next(initial)
	_expect(bool(first.get("accepted", false)), "first normal Core action commits")
	var partial := first.get("state", {}) as Dictionary
	var partial_bytes := var_to_bytes(partial)
	observed = adapter.observe_committed_batch(partial)
	_expect(int((observed.get("progress", {}) as Dictionary).get("committed_action_count", 0)) == 1, "actual local Starter construction counts")
	_expect(not bool(observed.get("newly_completed", true)), "remaining pending AI action holds chapter completion until full boundary")
	var repeated_partial := adapter.observe_committed_batch(partial)
	_expect(int(repeated_partial.get("observed_new_actions", -1)) == 0, "repeated committed receipt counts exactly once")
	_expect(var_to_bytes(partial) == partial_bytes, "receipt and state fingerprints are unchanged by observation")
	var second := BatchCore.resolve_next(partial)
	_expect(bool(second.get("accepted", false)), "remaining real Core action resolves")
	var final_state := second.get("state", {}) as Dictionary
	var final_bytes := var_to_bytes(final_state)
	observed = adapter.observe_committed_batch(final_state)
	_expect(bool(observed.get("newly_completed", false)), "chapter completes at full valid batch boundary")
	var completion := observed.get("completion", {}) as Dictionary
	_expect(bool(ObjectiveAdapter.validate_completion(completion).get("valid", false)), "completion receipt is fully validated")
	_expect(str(completion.get("completion_scope", "")) == "chapter_only", "completion scope never impersonates match victory")
	_expect(not bool(completion.get("match_victory_rules_changed", true)), "no global victory rule changes")
	_expect(not bool(completion.get("world_state_written", true)), "chapter observer reports no gameplay writes")
	observed = adapter.observe_committed_batch(final_state)
	_expect(not bool(observed.get("newly_completed", true)) and observed.get("completion") == completion, "complete-batch replay returns same result without duplicate completion")
	_expect(var_to_bytes(final_state) == final_bytes, "chapter completion leaves facilities, HP, RNG-bound data, and ledger bytes unchanged")

	var invalid := final_state.duplicate(true)
	invalid["state_fingerprint"] = "0".repeat(64)
	_expect(not bool(adapter.observe_committed_batch(invalid).get("accepted", true)), "invalid authority hash rejects even after prior chapter completion")
	var foreign := _fixture("starter_bootstrap", false, false, "match.foreign").get("state", {}) as Dictionary
	_expect(not bool(adapter.observe_committed_batch(foreign).get("accepted", true)), "another match cannot feed this chapter observer")
	_check_nonqualifying(contract, "standard", false, "paid normal facility does not satisfy Starter goal")
	_check_nonqualifying(contract, "starter_bootstrap", true, "fizzled local Starter cannot satisfy chapter")

	var progress := Progress.create_state()
	var progress_bytes := var_to_bytes(progress)
	_expect(bool(Progress.validation_report(progress).get("valid", false)), "empty local profile validates")
	_expect(bool(Progress.chapter_access(progress, Catalog.FIRST_CHAPTER_ID).get("available", false)), "first chapter is explicitly unlocked")
	_expect(not bool(Progress.chapter_access(progress, "chapter.02.not_defined").get("available", true)), "undefined later chapter is not silently unlocked")
	var recorded := Progress.record_completion(progress, completion)
	_expect(bool(recorded.get("accepted", false)) and bool(recorded.get("new_completion", false)), "owned completion records in local progress")
	_expect(var_to_bytes(progress) == progress_bytes, "progress update returns new state rather than modifying its input")
	var completed_progress := recorded.get("state", {}) as Dictionary
	_expect(bool(Progress.validation_report(completed_progress).get("valid", false)), "recorded local progress validates")
	_expect(int(completed_progress.get("revision", -1)) == 1, "first completion increments local revision once")
	var replayed := Progress.record_completion(completed_progress, completion)
	_expect(bool(replayed.get("accepted", false)) and not bool(replayed.get("new_completion", true)), "local progress replays exact once")
	_expect(replayed.get("state") == completed_progress, "replay never grants extra unlocks or revisions")
	var saved := Progress.to_save_state(completed_progress)
	var restored := Progress.restore_save_state(saved)
	_expect(bool(restored.get("restored", false)) and restored.get("state") == completed_progress, "local progress save restores exactly")
	var tampered_save := saved.duplicate(true)
	(tampered_save.get("state", {}) as Dictionary)["revision"] = 7
	_expect(not bool(Progress.restore_save_state(tampered_save).get("restored", true)), "tampered local save rejects")
	var unearned := completed_progress.duplicate(true)
	(unearned.get("granted_unlocks", {}) as Dictionary)["role_ids"] = ["role.05.photosynthetic_repair"]
	unearned = Progress._seal_state(unearned)
	_expect(not bool(Progress.validation_report(unearned).get("valid", true)), "resealed unearned role unlock is rejected")
	var bad_completion := completion.duplicate(true)
	bad_completion["committed_action_ids"] = []
	bad_completion = ObjectiveAdapter._seal_result(bad_completion)
	_expect(not bool(Progress.record_completion(progress, bad_completion).get("accepted", true)), "missing actual action evidence cannot mark completion")
	bad_completion = completion.duplicate(true)
	bad_completion["committed_action_ids"] = "bad_array_type"
	_expect(not bool(ObjectiveAdapter.validate_completion(bad_completion).get("valid", true)), "malformed local completion data rejects without unsafe casts")
	_expect(var_to_bytes(final_state) == final_bytes, "saving local progress still does not alter game authority")
	_finish()


func _fixture(origin: String, extra_ai_action: bool, ai_first: bool, match_id := "match.chapter.test") -> Dictionary:
	var slot := FacilityCore.build_empty_slot("region.000", 0, "factory", "life", 0)
	var local_action := FacilityCore.build_new_action("action.local.starter.1", "card.local.starter.1", "player.local", 0, slot, _zero_assets(), origin, 1)
	var ai_action := FacilityCore.build_new_action("action.ai.factory.1", "card.ai.factory.1", "player.ai.1", 0, slot, _zero_assets(), "standard", 1)
	var players := ["player.local", "player.ai.1", "player.ai.2", "player.ai.3"]
	var order := ["player.ai.1", "player.local", "player.ai.2", "player.ai.3"] if ai_first else players.duplicate()
	var state := BatchCore.lock_batch("batch.%s.0001" % match_id, players, order, {"player.local": [local_action], "player.ai.1": [ai_action] if extra_ai_action else [], "player.ai.2": [], "player.ai.3": []}, [slot])
	return {"state": state}


func _check_nonqualifying(contract: Dictionary, origin: String, ai_first: bool, label: String) -> void:
	var state := _fixture(origin, ai_first, ai_first).get("state", {}) as Dictionary
	for _step in range(2):
		if str(state.get("status", "")) == "resolved":
			break
		var resolved := BatchCore.resolve_next(state)
		_expect(bool(resolved.get("accepted", false)), "%s fixture resolves" % label)
		state = resolved.get("state", {}) as Dictionary
	var adapter := ObjectiveAdapter.new()
	adapter.initialize(contract, "match.chapter.test", "player.local")
	var observed := adapter.observe_committed_batch(state)
	_expect(bool(observed.get("accepted", false)) and not bool(observed.get("newly_completed", true)), label)
	_expect(int((observed.get("progress", {}) as Dictionary).get("committed_action_count", -1)) == 0, "%s has no objective count" % label)


func _support_for(rows: Array[Dictionary], field: String) -> Dictionary:
	for row in rows:
		if str(row.get("field", "")) == field:
			return row
	return {}


func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure in _failures:
		printerr(failure)
	print("V076ChapterSemantics %s checks=%d failures=%d natural_gameplay=false production_integrated=false" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
