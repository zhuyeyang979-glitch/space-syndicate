extends "res://tests/v076_chapter_five_objective_semantics_test.gd"

# Local component boundary test, not Main gameplay or visual acceptance.
# Inherit only the clearly synthetic Track/DBG schema witnesses and assertions.
# Asset locks/settlements, map genesis, combat deployment/checkpoint and mixed
# public FacilityCore/BatchCore transitions below come from their real helpers.
# No observer state, authority receipt or completion is injected or re-signed.
const BoundaryCombatOwner := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const BoundaryCheckpoint := preload("res://scripts/v075/combat/v075_combat_checkpoint_v1.gd")
const BoundaryMapGenesis := preload("res://scripts/v074/map/v074_map_genesis_core.gd")

class BoundaryTimeAuthority extends RefCounted:
	var records: Dictionary = {}
	var sequence := 0

	func issue(observed_at_ms: int) -> Dictionary:
		sequence += 1
		var attestation := {
			"schema_version": 1,
			"interface_id": AssetCore.TIME_ATTESTATION_INTERFACE_ID,
			"attestation_id": "time.fixture.fifth.boundary.%03d" % sequence,
			"observed_at_ms": observed_at_ms,
		}
		attestation["attestation_fingerprint"] = AssetCore._fingerprint(attestation)
		records[str(attestation.get("attestation_id"))] = attestation.duplicate(true)
		return attestation

	func authoritative_time_attestation_v1(attestation_id: String) -> Dictionary:
		return (records.get(attestation_id, {}) as Dictionary).duplicate(true)


func _run() -> void:
	var fixture := _native_boundary_fixture()
	if fixture.is_empty():
		_finish()
		return
	var observer := fixture.get("observer") as RefCounted
	var combat := fixture.get("combat_owner") as Node
	var batch := fixture.get("batch") as Dictionary
	var checkpoint := fixture.get("checkpoint") as Dictionary
	var assets := fixture.get("assets") as Dictionary
	var untouched := var_to_bytes(observer.call("snapshot"))
	var rejected_public := observer.call("observe_committed_batch", fixture.get("partial_batch"), checkpoint, assets) as Dictionary
	_expect(rejected_public.get("accepted") == false, "native unfinished public batch cannot complete")
	_expect(var_to_bytes(observer.call("snapshot")) == untouched, "unfinished public boundary changes no observer state")
	var rejected_assets := observer.call("observe_committed_batch", batch, checkpoint, fixture.get("partial_assets")) as Dictionary
	_expect(rejected_assets.get("accepted") == false, "native unfinished asset settlement cannot complete")
	_expect(var_to_bytes(observer.call("snapshot")) == untouched, "unfinished asset boundary changes no observer state")
	var authority_before := var_to_bytes([batch, checkpoint, assets])
	var observed := observer.call("observe_committed_batch", batch, checkpoint, assets) as Dictionary
	_expect(observed.get("accepted") == true and observed.get("newly_completed") == true, "full native boundary actually executes positive observer path")
	_expect(observed.get("observed_new_actions") == 3, "observer discovers both builds and the deployment without state injection")
	var progress := observer.call("snapshot") as Dictionary
	_expect(progress.get("owned_confirmed_facility_count") == 2 and progress.get("owned_facility_region_count") == 2, "observer reads current owned facilities in two distinct regions")
	_expect(progress.get("active_monster_count") == 1 and progress.get("same_color_spatial_combination_ready") == true, "observer joins the purchased/drawn paid active same-color monster")
	_expect(bool(Objective.validate_integrated_completion(observed.get("completion", {})).get("valid", false)), "observer-built completion validates against the actual fifth contract")
	_expect(var_to_bytes([batch, checkpoint, assets]) == authority_before, "observer changes no supplied authority data")
	var completed_before := var_to_bytes(progress)
	var replay := observer.call("observe_committed_batch", batch, checkpoint, assets) as Dictionary
	_expect(replay.get("accepted") == true and replay.get("newly_completed") == false, "native full-boundary replay is accepted exactly once")
	_expect(replay.get("reason_code") == "chapter_objective_completion_replay", "completion replay uses the established receipt outcome")
	_expect(var_to_bytes(observer.call("snapshot")) == completed_before, "completion replay changes no observer state")
	_expect(var_to_bytes([batch, checkpoint, assets]) == authority_before, "completion replay changes no authority data")
	combat.free()
	_finish()


func _native_boundary_fixture() -> Dictionary:
	var contract := Catalog.start_contract(Objective.INTEGRATED_CHAPTER_ID)
	var observer := Objective.new()
	_expect(observer.initialize(contract, MATCH_ID, LOCAL_ID).get("accepted") == true, "real fifth contract initializes native observer fixture")
	if contract.is_empty():
		return {}
	# These are inherited synthetic schema inputs only, never real Track/DBG play.
	var acquisition := _acquisition_fixture()
	var draw := _draw_fixture()
	_expect(observer.observe_track_acquisition(acquisition.get("presentation"), acquisition.get("track"), acquisition.get("journal")).get("accepted") == true, "synthetic Track schema witness seeds acquisition only")
	_expect(observer.observe_card_draw(draw.get("presentation"), draw.get("native")).get("accepted") == true, "synthetic DBG schema witness seeds draw only")
	var balances := {}
	for player_id in PLAYERS:
		balances[player_id] = _boundary_color_map(6)
	var assets := AssetCore.create_state(BATCH_ID, PLAYERS, PLAYERS, balances)
	_expect(bool(AssetCore.validation_report(assets).get("valid", false)), "real AssetCore creates fixture balances, no gameplay reward")
	if assets.is_empty():
		return {}
	var parameters := contract.get("game_parameters", {}) as Dictionary
	var map_request := MapRequest.build(int(parameters.get("map_seed", -1)), int(parameters.get("region_count", -1)), str(parameters.get("geography_complexity", "")), str(parameters.get("land_ocean_profile", "")))
	var map_receipt := BoundaryMapGenesis.generate(map_request)
	_expect(bool(BoundaryMapGenesis.validation_report(map_receipt).get("valid", false)), "native map genesis supplies actual combat topology")
	var combat := BoundaryCombatOwner.new()
	var initialized := combat.initialize(PLAYERS, map_receipt)
	_expect(initialized.get("accepted") == true, "actual CombatRuntimeOwner initializes from native map topology")
	if initialized.get("accepted") != true:
		combat.free()
		return {}
	var begun := combat.begin_batch(BATCH_ID, 2, assets, [])
	_expect(begun.get("accepted") == true, "actual CombatRuntimeOwner binds the same asset batch")
	if begun.get("accepted") != true:
		combat.free()
		return {}
	var slots: Array = [FacilityCore.build_empty_slot("region.000", 0, "factory", "life", 0), FacilityCore.build_empty_slot("region.001", 0, "market", "energy", 0)]
	var request := {
		"request_id": "request.fixture.fifth.native.deploy",
		"card_instance_id": CARD_ID,
		"card_definition_id": DEFINITION_ID,
		"owner_player_id": LOCAL_ID,
		"monster_card_mode": "DEPLOY_NEW",
		"target_region_id": "region.000",
		"target_source_instance_id": "",
		"expected_region_revision": -1,
	}
	var bound := combat.prebind_monster_card_action(request)
	_expect(bound.get("accepted") == true, "actual combat port prebinds paid rank1 DEPLOY_NEW")
	if bound.get("accepted") != true:
		combat.free()
		return {}
	var prebound := bound.get("action", {}) as Dictionary
	var actions: Array = [
		FacilityCore.build_new_action("action.fixture.fifth.native.facility.0", "card.fixture.fifth.native.facility.0", LOCAL_ID, 0, slots[0] as Dictionary, _boundary_color_map(0), "starter_bootstrap", 1),
		FacilityCore.build_new_action("action.fixture.fifth.native.facility.1", "card.fixture.fifth.native.facility.1", LOCAL_ID, 1, slots[1] as Dictionary, _boundary_color_map(0), "starter_bootstrap", 1),
		{"action_id": "action.fixture.fifth.native.monster.2", "actor_id": LOCAL_ID, "local_action_index": 2, "action_domain": "monster", "source_card_instance_id": CARD_ID, "source_card_definition_id": DEFINITION_ID, "combat_binding": {"prebound_action": prebound}},
	]
	var queues := {}
	for player_id in PLAYERS:
		queues[player_id] = actions if player_id == LOCAL_ID else []
	var batch := BatchCore.lock_batch(BATCH_ID, PLAYERS, PLAYERS, queues, slots)
	_expect(bool(BatchCore.validation_report(batch).get("valid", false)), "actual mixed public batch locks native build and combat actions")
	if batch.is_empty():
		combat.free()
		return {}
	var asset_actions: Array = []
	for index in range(actions.size()):
		var action := actions[index] as Dictionary
		var action_id := str(action.get("action_id"))
		var card_id := str(action.get("source_card_instance_id"))
		var reservation := _assets(2, "life") if index == 2 else _boundary_color_map(0)
		var cost := reservation.duplicate(true)
		cost["any"] = 0
		asset_actions.append(AssetCore.build_prebound_action(action_id, "normal_card", card_id, index, card_id, AssetCore.build_target_binding("binding.fixture.fifth.native.%d" % index, ["region.000" if index != 1 else "region.001"], 0), "effect.fixture.fifth.native.%d" % index, cost, _boundary_color_map(0)))
	var timed_assets := AssetCore.new()
	var time_authority := BoundaryTimeAuthority.new()
	_expect(timed_assets.bind_time_attestation_authority(time_authority).get("bound") == true, "actual AssetCore binds a local test time port")
	for player_id in PLAYERS:
		var intent := AssetCore.build_lock_intent("intent.fixture.fifth.native.%s" % player_id, BATCH_ID, player_id, 1000, asset_actions if player_id == LOCAL_ID else [])
		var locked := timed_assets.lock_player_queue(assets, intent, _boundary_color_map(0), time_authority.issue(1000), PLAYERS)
		_expect(locked.get("accepted") == true, "real asset queue locks player " + str(player_id))
		if locked.get("accepted") != true:
			combat.free()
			return {}
		assets = locked.get("state", {}) as Dictionary
	_expect((assets.get("authority_queue", []) as Array).size() == 3, "actual asset authority binds all three actions and their reservations")
	var partial_batch: Dictionary = {}
	var partial_assets: Dictionary = {}
	for index in range(actions.size()):
		if index == 2:
			partial_batch = batch.duplicate(true)
			partial_assets = assets.duplicate(true)
		var resolved := BatchCore.resolve_next(batch)
		_expect(resolved.get("accepted") == true, "native public action resolves %d" % index)
		if resolved.get("accepted") != true:
			combat.free()
			return {}
		batch = resolved.get("state", {}) as Dictionary
		if index == 2:
			var deployed := combat.resolve_monster_card_action(prebound)
			_expect(deployed.get("accepted") == true and deployed.get("newly_committed") == true, "actual combat port commits native monster source")
			if deployed.get("accepted") != true:
				combat.free()
				return {}
		var settled := AssetCore.settle_next_action(assets, str((actions[index] as Dictionary).get("action_id")), "success")
		_expect(settled.get("accepted") == true, "actual asset settlement consumes action %d reservation" % index)
		if settled.get("accepted") != true:
			combat.free()
			return {}
		assets = settled.get("state", {}) as Dictionary
	var checkpoint := combat.capture_checkpoint("checkpoint.fixture.fifth.native.boundary")
	_expect(bool(BoundaryCheckpoint.validation_report(checkpoint).get("valid", false)), "actual combat owner captures native committed checkpoint")
	_expect(bool(BatchCore.validation_report(batch).get("valid", false)), "full native public batch validates")
	_expect(bool(AssetCore.validation_report(assets).get("valid", false)), "full native settled asset batch validates")
	_expect(bool(BatchCore.validation_report(partial_batch).get("valid", false)) and bool(AssetCore.validation_report(partial_assets).get("valid", false)), "incomplete counterexamples are genuine valid intermediate authority states")
	var local_assets := ((assets.get("players", {}) as Dictionary).get(LOCAL_ID, {}) as Dictionary).get("assets", {}) as Dictionary
	_expect(local_assets.get("life") == 4, "real settlement pays exactly two life assets for the monster")
	return {"observer": observer, "combat_owner": combat, "batch": batch, "checkpoint": checkpoint, "assets": assets, "partial_batch": partial_batch, "partial_assets": partial_assets}


func _boundary_color_map(amount: int) -> Dictionary:
	var colors := {}
	for color in AssetCore.COLORS:
		colors[color] = amount
	return colors


func _finish() -> void:
	for failure in _failures:
		printerr(failure)
	print("V076ChapterFiveNativeBoundary %s checks=%d failures=%d natural_gameplay=false production_integrated=false visual_acceptance=false track_dbg_inputs=synthetic_schema_witness public_facility_asset_combat_inputs=native_local_transitions" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
