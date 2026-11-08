extends SceneTree

# ISOLATED_READ_ONLY_DBG_PREVIEW_FIXTURE. Paid identities come from the real
# DBG purchase authority. Only cloned projection facts arrange hand/escrow for
# this focused comparison; no match, UI, natural gameplay or visual proof.
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const AssetCore := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const CardDefinitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const ACTOR := "player.preview.fixture"
const INPUT_CLASS := "ISOLATED_READ_ONLY_DBG_PREVIEW_FIXTURE"

class CountingPreviewOwner:
	extends "res://scripts/v075_runtime/v075_runtime_owner.gd"
	var fixture_actor := ""
	var live_dbg_facts: Dictionary = {}
	var dbg_query_count := 0

	func _dbg_projection(actor_id: String) -> Dictionary:
		dbg_query_count += 1
		return {"facts": live_dbg_facts.duplicate(true)} if actor_id == fixture_actor else {}

var _checks := 0
var _failures: Array[String] = []
var _samples: Array[Dictionary] = []
var _callback_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var runtime := CountingPreviewOwner.new()
	runtime.fixture_actor = ACTOR
	# Never add this Owner to the tree or initialize/bind live gameplay.
	runtime.set("_phase", "submission")
	runtime.set("_batch_number", 1)
	runtime.state_changed.connect(_on_callback)
	runtime.action_queued.connect(_on_callback)
	runtime.runtime_fault.connect(_on_callback)
	_expect(runtime.has_method("_v075_submission_preview_cards_by_instance"), "proposed local card lookup helper exists")
	if not runtime.has_method("_v075_submission_preview_cards_by_instance"):
		_finish(runtime)
		return
	var facts := _paid_projection_fixture()
	if facts.is_empty():
		_finish(runtime)
		return
	var hand := facts.get("hand", []) as Array
	var escrow := facts.get("committed_escrow", []) as Array
	var candidate := hand[0] as Dictionary
	var queued := escrow[0] as Dictionary
	var pending: Array = [_binding(queued, "action.fixture.queued"), _binding(candidate, "action.fixture.candidate")]
	var available := _available(runtime)
	_probe(runtime, "valid queued plus paid candidate", facts, pending, available, true, "none", 2)
	var insufficient := available.duplicate(true)
	insufficient[str(candidate.get("primary_color"))] = 0
	_probe(runtime, "insufficient primary assets", facts, pending, insufficient, false, "full_queue_unaffordable", 2)
	_probe(runtime, "empty pending", facts, [], available, true, "none", 0)
	_probe(runtime, "duplicate paid identity", facts, [pending[0], _binding(queued, "action.fixture.duplicate")], available, false, "submission_card_identity_invalid", 2)
	_probe(runtime, "missing card identity", facts, [{"action_id": "action.fixture.missing", "card_instance_id": "missing.card", "card_definition_id": str(candidate.get("definition_id"))}], available, false, "submission_card_identity_invalid", 1)
	var mismatch := (pending[1] as Dictionary).duplicate(true)
	mismatch["card_definition_id"] = "definition.fixture.mismatch"
	_probe(runtime, "definition mismatch", facts, [mismatch], available, false, "submission_card_identity_invalid", 1)
	for malformed in [false, 0, "invalid", null, []]:
		_probe(runtime, "non-Dictionary pending %s" % str(malformed), facts, [malformed], available, false, "submission_card_identity_invalid", 0)
	for missing_field in ["card_instance_id", "card_definition_id"]:
		var incomplete := (pending[1] as Dictionary).duplicate(true)
		incomplete.erase(missing_field)
		_probe(runtime, "missing pending field %s" % missing_field, facts, [incomplete], available, false, "submission_card_identity_invalid", 1)
	var missing_action := (pending[1] as Dictionary).duplicate(true)
	missing_action.erase("action_id")
	_probe(runtime, "missing pending action id", facts, [missing_action], available, false, "submission_card_cost_invalid", 1)
	for bad_cost in [-1, 0.0, false, "1", null]:
		var altered := facts.duplicate(true)
		((altered.get("hand") as Array)[0] as Dictionary)["primary_asset_cost"] = bad_cost
		_probe(runtime, "invalid primary cost %s" % str(bad_cost), altered, [pending[1]], available, false, "submission_card_cost_invalid", 1)
	var bad_color := facts.duplicate(true)
	((bad_color.get("hand") as Array)[0] as Dictionary)["primary_color"] = "unknown.fixture.color"
	_probe(runtime, "invalid primary color", bad_color, [pending[1]], available, false, "submission_card_cost_invalid", 1)
	var missing_cost := facts.duplicate(true)
	((missing_cost.get("hand") as Array)[0] as Dictionary).erase("primary_asset_cost")
	_probe(runtime, "missing primary cost", missing_cost, [pending[1]], available, false, "submission_card_cost_invalid", 1)
	# Asset authority still rejects first, including malformed pending identities.
	var missing_asset := available.duplicate(true)
	missing_asset.erase(str(AssetCore.COLORS[0]))
	for malformed_available in [{}, missing_asset]:
		_probe(runtime, "incomplete available assets", facts, [false], malformed_available, false, "submission_asset_authority_invalid", 0)
	for bad_asset in [-1, 0.0, false]:
		var invalid := available.duplicate(true)
		invalid[str(AssetCore.COLORS[0])] = bad_asset
		_probe(runtime, "invalid available asset %s" % str(bad_asset), facts, pending, invalid, false, "submission_asset_authority_invalid", 0)
	# The existing live lookup searches committed_escrow before hand. Preserve
	# that order even for an intentionally conflicting cloned projection.
	var overlapping := facts.duplicate(true)
	var shadow := queued.duplicate(true)
	shadow["primary_asset_cost"] = -1
	(overlapping.get("hand") as Array).append(shadow)
	_probe(runtime, "escrow identity precedes conflicting hand row", overlapping, [pending[0]], available, true, "none", 1)
	_compare_affordability_maps(runtime, facts, queued, available)
	_expect(_callback_count == 0, "all fixture comparisons emit no state/queue/fault callbacks")
	_finish(runtime)


func _paid_projection_fixture() -> Dictionary:
	var dbg := DbgCore.new()
	var initialized := dbg.initialize(ACTOR, 900626424)
	_expect(bool(initialized.get("initialized", false)), "real DBG initializes isolated fixture")
	if not bool(initialized.get("initialized", false)):
		return {}
	# Reuse the supported real paid-card fixture lane from the existing
	# v076_dbg_maintenance_expiry_test rather than inventing card fields.
	var spec := DbgCore.standard_card_spec("life", "factory", 1)
	_expect(not spec.is_empty() and int(spec.get("primary_asset_cost", 0)) > 0, "registered factory definition is a paid card")
	if spec.is_empty() or int(spec.get("primary_asset_cost", 0)) <= 0:
		return {}
	for index in range(3):
		var purchased := dbg.apply_intent(dbg.create_authority_intent("request.preview.fixture.%d" % index, DbgCore.ACTION_ACCEPT_PURCHASE, {"purchase_receipt_id": "receipt.preview.fixture.%d" % index, "card_spec": spec}))
		_expect(bool(purchased.get("success", false)), "real purchase authority allocates paid identity %d" % index)
		if not bool(purchased.get("success", false)):
			return {}
	var original := dbg.player_projection(ACTOR)
	var original_copy := original.duplicate(true)
	var facts := (original.get("facts", {}) as Dictionary).duplicate(true)
	var paid := facts.get("discard", []) as Array
	_expect(paid.size() == 3, "three actual purchased identities are present in discard")
	if paid.size() != 3:
		return {}
	facts["hand"] = [(paid[0] as Dictionary).duplicate(true), (paid[1] as Dictionary).duplicate(true)]
	facts["committed_escrow"] = [(paid[2] as Dictionary).duplicate(true)]
	facts["discard"] = []
	_expect(original == original_copy and dbg.player_projection(ACTOR) == original, "arranging cloned fixture facts changes no real DBG authority")
	return facts


func _probe(runtime: CountingPreviewOwner, label: String, facts: Dictionary, pending: Array, available: Dictionary, accepted: bool, reason: String, expected_live_queries: int) -> void:
	runtime.live_dbg_facts = facts.duplicate(true)
	var facts_before := facts.duplicate(true)
	var pending_before := pending.duplicate(true)
	var available_before := available.duplicate(true)
	var owner_before := _owner_fields(runtime)
	var lookup := runtime.call("_v075_submission_preview_cards_by_instance", facts) as Dictionary
	var lookup_before := lookup.duplicate(true)
	runtime.dbg_query_count = 0
	var live := runtime.call("_v075_submission_asset_plan_with_available", ACTOR, pending, available) as Dictionary
	var live_queries := runtime.dbg_query_count
	runtime.dbg_query_count = 0
	var reused := runtime.call("_v075_submission_asset_plan_with_available", ACTOR, pending, available, lookup) as Dictionary
	_expect(reused == live, "%s preserves the complete plan Dictionary" % label)
	_expect(bool(live.get("accepted", not accepted)) == accepted and str(live.get("reason_code", "")) == reason, "%s retains the existing acceptance/reason" % label)
	_expect(live_queries == expected_live_queries, "%s has the expected live DBG query count" % label)
	_expect(runtime.dbg_query_count == 0, "%s lookup branch performs no DBG projection query" % label)
	_expect(facts == facts_before and pending == pending_before and available == available_before and lookup == lookup_before and runtime.live_dbg_facts == facts_before, "%s mutates none of its source/input dictionaries" % label)
	_expect(_owner_fields(runtime) == owner_before, "%s mutates no isolated Owner authority fields" % label)
	_samples.append({"case": label, "legacy_dbg_query_count": live_queries, "lookup_dbg_query_count": runtime.dbg_query_count})


func _compare_affordability_maps(runtime: CountingPreviewOwner, facts: Dictionary, queued: Dictionary, available: Dictionary) -> void:
	runtime.live_dbg_facts = facts.duplicate(true)
	runtime.set("_queued_by_player", {ACTOR: [_binding(queued, "action.fixture.queued")]})
	var asset_state := AssetCore.create_state("batch.preview.fixture.0001", [ACTOR], [ACTOR], {ACTOR: available})
	_expect(not asset_state.is_empty() and bool(AssetCore.validation_report(asset_state).get("valid", false)), "affordability fixture uses valid real AssetCore state")
	if asset_state.is_empty():
		return
	runtime.set("_asset_state", asset_state)
	var before := _owner_fields(runtime)
	var reference: Dictionary = {}
	runtime.dbg_query_count = 0
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		if CardDefinitions.card_domain(str(card.get("card_type", ""))) not in ["facility", "monster"]:
			continue
		var id := str(card.get("instance_id", ""))
		var pending: Array = [_binding(queued, "action.fixture.queued"), _binding(card, "asset.preview.%s" % id)]
		var plan := runtime.call("_v075_submission_asset_plan_with_available", ACTOR, pending, available) as Dictionary
		reference[id] = {"accepted": bool(plan.get("accepted", false)), "reason_code": str(plan.get("reason_code", "submission_asset_preview_failed"))}
	var reference_queries := runtime.dbg_query_count
	runtime.dbg_query_count = 0
	var local_query := runtime.call("_v075_submission_asset_affordability_by_card", ACTOR) as Dictionary
	var local_queries := runtime.dbg_query_count
	runtime.dbg_query_count = 0
	var snapshot_query := runtime.call("_v075_submission_asset_affordability_by_card", ACTOR, facts) as Dictionary
	_expect(reference.size() == 2 and reference_queries == 4, "two paid candidates plus one escrow binding require four legacy DBG queries")
	_expect(local_query == reference and snapshot_query == reference, "both affordability entry paths preserve the complete legacy per-card map")
	_expect(local_queries == 1 and runtime.dbg_query_count == 0, "local facts entry uses one DBG query and same-snapshot facts entry uses zero")
	_expect(_owner_fields(runtime) == before, "affordability comparison changes no isolated Owner authority or facts")
	_samples.append({"case": "whole affordability map", "reference_plan_dbg_query_count": reference_queries, "local_facts_dbg_query_count": local_queries, "same_snapshot_facts_dbg_query_count": runtime.dbg_query_count})


func _available(runtime: CountingPreviewOwner) -> Dictionary:
	var available := runtime.call("_zero_colors") as Dictionary
	for color in AssetCore.COLORS:
		available[color] = AssetCore.ASSET_CAP
	return available


func _binding(card: Dictionary, action_id: String) -> Dictionary:
	return {"action_id": action_id, "card_instance_id": str(card.get("instance_id", "")), "card_definition_id": str(card.get("definition_id", ""))}


func _owner_fields(runtime: CountingPreviewOwner) -> Dictionary:
	return {"asset_state": (runtime.get("_asset_state") as Dictionary).duplicate(true), "queued_by_player": (runtime.get("_queued_by_player") as Dictionary).duplicate(true), "phase": runtime.get("_phase"), "batch_number": runtime.get("_batch_number"), "dbg_facts": runtime.live_dbg_facts.duplicate(true)}


func _on_callback(_receipt: Dictionary) -> void:
	_callback_count += 1


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("V075 DBG PREVIEW REUSE EQUIVALENCE: %s" % message)


func _finish(runtime: CountingPreviewOwner) -> void:
	if runtime != null:
		runtime.free()
	print("V075_SUBMISSION_PREVIEW_DBG_REUSE_EQUIVALENCE|status=%s|evidence_class=%s|passed=%d|total=%d|callback_count=%d|natural_gameplay=false|production_green=false|human_green=false|samples=%s|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", INPUT_CLASS, _checks - _failures.size(), _checks, _callback_count, JSON.stringify(_samples), JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
