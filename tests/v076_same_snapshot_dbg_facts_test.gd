extends SceneTree

# ISOLATED_NATIVE_DBG_COMPONENT. This is not a natural match, visual proof,
# complete legacy PlayerSnapshot comparison or whole-frame performance measurement.
# The military hand is obtained through the real DBG purchase/draw lifecycle.
# Bench rows are converted through the current canonical Candidate builder.
# A separate real genesis probe covers the complete player_snapshot caller.
const DbgCore := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const CardDefinitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const Bench := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const CombatCandidate := preload("res://scripts/v075/ai/v075_ai_combat_action_candidate_v1.gd")
const RuntimeOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const LOCAL := "player.local"
const OTHER := "player.other"

class CountedCandidate:
	extends "res://scripts/v075_runtime/v075_runtime_owner.gd"
	var native_dbg_queries: Array[String] = []

	func _dbg_projection(viewer_id: String) -> Dictionary:
		native_dbg_queries.append(viewer_id)
		return super._dbg_projection(viewer_id)


class CountedReference:
	extends "res://tests/support/v076_same_snapshot_dbg_facts_reference.gd"
	var native_dbg_queries: Array[String] = []

	func _dbg_projection(viewer_id: String) -> Dictionary:
		native_dbg_queries.append(viewer_id)
		return super._dbg_projection(viewer_id)


class WholeSnapshotOwner:
	extends "res://scripts/v075_runtime/v075_runtime_owner.gd"
	var poison_mode := ""
	var private_facts_calls := 0

	func _canonical_player_projection(viewer_id: String) -> Dictionary:
		var canonical := super._canonical_player_projection(viewer_id)
		if canonical.is_empty() or poison_mode.is_empty():
			return canonical
		var poisoned := canonical.duplicate(true)
		match poison_mode:
			"different_viewer":
				poisoned["viewer_id"] = "player.unregistered.fixture"
			"wrong_dbg_schema":
				(poisoned.get("personal_dbg") as Dictionary)["schema_id"] = "invalid.fixture.schema"
			"public_dbg_scope":
				(poisoned.get("personal_dbg") as Dictionary)["visibility_scope"] = "public"
		return poisoned

	func _combat_player_private_facts(viewer_id: String, published_legal_actions: Array, canonical_snapshot: Dictionary) -> Dictionary:
		private_facts_calls += 1
		return super._combat_player_private_facts(viewer_id, published_legal_actions, canonical_snapshot)


class CountedCombatOwner:
	extends "res://scripts/v075/runtime/v075_combat_runtime_owner.gd"
	var viewer_authority_calls := 0

	func projection_authority_for_viewer(viewer_player_id: String, private_player_facts: Dictionary = {}) -> Dictionary:
		viewer_authority_calls += 1
		return super.projection_authority_for_viewer(viewer_player_id, private_player_facts)


var _checks := 0
var _failures: Array[String] = []
var _samples: Array[Dictionary] = []
var _whole_snapshot_cases: Array[Dictionary] = []
var _callback_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var candidate := CountedCandidate.new()
	var reference := CountedReference.new()
	# Owners are never added to the tree, initialized or bound to live gameplay.
	var local_dbg := DbgCore.new()
	var other_dbg := DbgCore.new()
	var local_init: Dictionary = local_dbg.initialize(LOCAL, 900626424)
	var other_init: Dictionary = other_dbg.initialize(OTHER, 900626425)
	_expect(bool(local_init.get("initialized", false)) and bool(other_init.get("initialized", false)), "two real isolated DBG authorities initialize")
	if not bool(local_init.get("initialized", false)) or not bool(other_init.get("initialized", false)):
		_finish(candidate, reference)
		return
	var players: Array[String] = [LOCAL, OTHER]
	var authorities: Dictionary = {LOCAL: local_dbg, OTHER: other_dbg}
	for owner: Node in [candidate, reference]:
		owner.set("_player_ids", players.duplicate())
		owner.set("_dbg_by_player", authorities.duplicate())
		owner.connect("state_changed", _on_callback)
		owner.connect("action_queued", _on_callback)
		owner.connect("runtime_fault", _on_callback)
	_expect(candidate.get("_player_ids") == players and candidate.get("_dbg_by_player") == authorities, "fixture fields are accepted with the actual Owner types")
	_compare_slice(candidate, reference, local_dbg, LOCAL, [], false, "Starter hand / no military options")
	_compare_slice(candidate, reference, other_dbg, OTHER, [], false, "other viewer / own Starter hand")
	if not _obtain_actual_military_hand(local_dbg):
		_finish(candidate, reference)
		return
	var binding: Dictionary = Bench.make_card_action_binding_fixture(LOCAL, "dbg.military.local.01", "military.submarine_fleet.life.rank_1", 7)
	var region: Dictionary = CombatCandidate.military_candidate(Bench.make_military_option_fixture("assault_region", binding), 0)
	var monster: Dictionary = CombatCandidate.military_candidate(Bench.make_military_option_fixture("assault_monster", binding), 0)
	_expect(not region.is_empty() and not monster.is_empty(), "current Candidate builder supplies both canonical military contract shapes")
	if region.is_empty() or monster.is_empty():
		_finish(candidate, reference)
		return
	_expect(bool(CombatCandidate.validation_report(region).get("valid", false)) and bool(CombatCandidate.validation_report(monster).get("valid", false)) and region.get("asset_cost") is Dictionary and monster.get("asset_cost") is Dictionary, "helper inputs satisfy the real canonical validator including dictionary asset cost")
	# Invalid row keeps canonical field types, avoiding invalid typed operands in
	# the existing validator. No production validator is changed or relaxed.
	var invalid_military := region.duplicate(true)
	invalid_military["card_definition_id"] = ""
	var actions: Array = [{"action_domain": "facility", "option_id": "fixture.facility.ignored"}, region, monster, invalid_military]
	_compare_slice(candidate, reference, local_dbg, LOCAL, [], true, "real purchased/drawn military hand / no options")
	_compare_slice(candidate, reference, local_dbg, LOCAL, actions, true, "real military hand / region and monster option contracts")
	_compare_slice(candidate, reference, other_dbg, OTHER, [], false, "local military never changes other viewer hand facts")
	var canonical: Dictionary = _canonical(candidate, LOCAL)
	_probe_invalid_inputs(candidate, canonical, actions)
	var source_before: Dictionary = local_dbg.core_authority_snapshot()
	var actions_before := actions.duplicate(true)
	var returned: Dictionary = candidate.call("_combat_player_private_facts", LOCAL, actions, canonical)
	(returned.get("military_options", []) as Array).clear()
	(returned as Dictionary)["military_card_selected"] = false
	_expect(local_dbg.core_authority_snapshot() == source_before and actions == actions_before, "mutating a returned private DTO changes no DBG authority or published action input")
	var hand: Array = ((local_dbg.player_projection(LOCAL).get("facts", {}) as Dictionary).get("hand", []) as Array)
	var military_id := ""
	for card_value: Variant in hand:
		var card := card_value as Dictionary
		if CardDefinitions.card_domain(str(card.get("card_type", ""))) == "military":
			military_id = str(card.get("instance_id", ""))
			break
	_expect(not military_id.is_empty(), "fresh native projection still contains the acquired military identity")
	if not military_id.is_empty():
		var played: Dictionary = local_dbg.apply_intent(local_dbg.create_intent("request.dbg.reuse.final.play", LOCAL, DbgCore.ACTION_PLAY_CARD, {"instance_id": military_id}))
		_expect(bool(played.get("success", false)), "real Core fixture play moves military from hand without editing state")
		if bool(played.get("success", false)):
			_compare_slice(candidate, reference, local_dbg, LOCAL, actions, false, "next request reads newly changed native hand; no cross-request cache")
	_expect(_callback_count == 0, "all projection comparisons emit no state, queue or fault callbacks")
	_test_whole_snapshot_caller()
	_finish(candidate, reference)


func _canonical(owner: Node, viewer_id: String) -> Dictionary:
	# This is the DBG/viewer slice of the canonical DTO, not a complete snapshot.
	return {"ruleset_id": RuntimeOwner.V075_RULESET_ID, "viewer_id": viewer_id, "personal_dbg": owner.call("_dbg_projection", viewer_id)}


func _compare_slice(candidate: CountedCandidate, reference: CountedReference, dbg: RefCounted, viewer_id: String, actions: Array, expected_military: bool, label: String) -> void:
	var authority_before: Dictionary = dbg.call("core_authority_snapshot")
	var actions_before := actions.duplicate(true)
	candidate.native_dbg_queries.clear()
	reference.native_dbg_queries.clear()
	var reused_canonical: Dictionary = _canonical(candidate, viewer_id)
	var legacy_canonical: Dictionary = _canonical(reference, viewer_id)
	var canonical_before := reused_canonical.duplicate(true)
	var reused: Dictionary = candidate.call("_combat_player_private_facts", viewer_id, actions, reused_canonical)
	var legacy: Dictionary = reference.call("_combat_player_private_facts", viewer_id, actions, legacy_canonical)
	_expect(not reused.is_empty() and reused == legacy, "%s preserves every private-facts field" % label)
	_expect(reused_canonical == legacy_canonical and {"canonical_dbg_slice": reused_canonical, "private_facts": reused} == {"canonical_dbg_slice": legacy_canonical, "private_facts": legacy}, "%s preserves the complete compared snapshot slice" % label)
	_expect(bool(reused.get("military_card_selected", not expected_military)) == expected_military, "%s retains actual native hand military detection" % label)
	if not actions.is_empty():
		_expect(bool(reused.get("can_assault_region", false)) and bool(reused.get("can_assault_monster", false)) and (reused.get("military_options", []) as Array).size() == 2, "%s retains both typed legal-action filters and discards malformed military row" % label)
	_expect(reference.native_dbg_queries == [viewer_id, viewer_id] and candidate.native_dbg_queries == [viewer_id], "%s changes only same-viewer native DBG reads from two to one" % label)
	_expect(actions == actions_before and reused_canonical == canonical_before and dbg.call("core_authority_snapshot") == authority_before, "%s mutates no input, canonical DTO or native authority" % label)
	_samples.append({"case": label, "legacy_native_dbg_reads": reference.native_dbg_queries.size(), "same_call_native_dbg_reads": candidate.native_dbg_queries.size(), "snapshot_slice_equal": reused_canonical == legacy_canonical and reused == legacy})


func _test_whole_snapshot_caller() -> void:
	# Existing native genesis factory, not a natural Main/UI match. Poison affects
	# only detached DTOs returned by the test subclass, never authority state.
	var owner := WholeSnapshotOwner.new()
	var combat := CountedCombatOwner.new()
	root.add_child(owner)
	root.add_child(combat)
	owner.set_process(false)
	combat.set_process(false)
	var bound: Dictionary = owner.bind_combat_owner(combat)
	var started: Dictionary = owner.start_new_game(4, 900626424, false, false, {"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	owner.set_process(false)
	combat.set_process(false)
	_expect(bool(bound.get("accepted", false)) and bool(started.get("accepted", false)) and bool(owner.get("_combat_initialized")), "real full RuntimeOwner/CombatOwner genesis initializes the tested caller")
	if not bool(bound.get("accepted", false)) or not bool(started.get("accepted", false)) or not bool(owner.get("_combat_initialized")):
		owner.free()
		combat.free()
		return
	var viewer_id := str(owner.get("_local_player_id"))
	var dbg := (owner.get("_dbg_by_player") as Dictionary).get(viewer_id) as RefCounted
	_expect((owner.get("_player_ids") as Array).has(viewer_id) and dbg != null, "full snapshot probes use an actual registered legal viewer and its native DBG")
	if dbg == null:
		owner.free()
		combat.free()
		return
	var native_before: Dictionary = dbg.call("core_authority_snapshot")
	for mode in ["", "different_viewer", "wrong_dbg_schema", "public_dbg_scope", ""]:
		owner.poison_mode = str(mode)
		owner.call("_invalidate_v075_snapshot_caches")
		var helper_before := owner.private_facts_calls
		var authority_before := combat.viewer_authority_calls
		var snapshot: Dictionary = owner.player_snapshot(viewer_id)
		var helper_delta := owner.private_facts_calls - helper_before
		var authority_delta := combat.viewer_authority_calls - authority_before
		var clean := str(mode).is_empty()
		var label := "clean / restore" if clean else str(mode)
		_expect(helper_delta == 1, "full caller %s reaches the actual private-facts guard exactly once" % label)
		_expect((not snapshot.is_empty() and authority_delta == 1) if clean else (snapshot.is_empty() and authority_delta == 0), "full caller %s returns a complete clean snapshot or rejects before Combat authority" % label)
		if clean and not snapshot.is_empty():
			_expect(snapshot.get("canonical_player_projection") is Dictionary and snapshot.get("combat_player_projection") is Dictionary and snapshot.get("v075_combat_projection") == snapshot.get("combat_player_projection"), "clean full snapshot contains its actual canonical and matching combat DTOs")
			var adapter := owner.get("_combat_projection_adapter") as RefCounted
			var privacy: Dictionary = adapter.call("privacy_report", snapshot.get("combat_player_projection")) if adapter != null else {}
			_expect(bool(privacy.get("valid", false)), "actual clean CombatProjectionAdapter privacy report remains valid")
		_expect(dbg.call("core_authority_snapshot") == native_before, "full caller %s mutates no native DBG authority" % label)
		_whole_snapshot_cases.append({"case": label, "registered_viewer": true, "snapshot_empty": snapshot.is_empty(), "private_facts_calls": helper_delta, "combat_authority_calls": authority_delta})
	owner.poison_mode = ""
	owner.call("_invalidate_v075_snapshot_caches")
	var helper_before := owner.private_facts_calls
	var authority_before := combat.viewer_authority_calls
	_expect(owner.player_snapshot("player.unknown.fixture").is_empty() and owner.private_facts_calls == helper_before and combat.viewer_authority_calls == authority_before, "unknown viewer receives no full snapshot, private facts or Combat authority call")
	owner.free()
	combat.free()


func _obtain_actual_military_hand(dbg: RefCounted) -> bool:
	var spec: Dictionary = dbg.call("standard_card_spec_for_active_profile", "life", "military.submarine_fleet", 1)
	_expect(not spec.is_empty() and int(spec.get("primary_asset_cost", 0)) > 0, "actual V075 registry provides a paid military definition")
	if spec.is_empty():
		return false
	var purchase: Dictionary = dbg.call("apply_intent", dbg.call("create_authority_intent", "request.dbg.reuse.purchase", DbgCore.ACTION_ACCEPT_PURCHASE, {"purchase_receipt_id": "receipt.dbg.reuse.purchase", "card_spec": spec}))
	_expect(bool(purchase.get("success", false)), "real isolated DBG purchase allocates military to discard")
	if not bool(purchase.get("success", false)):
		return false
	for batch in range(8):
		var projection: Dictionary = dbg.call("player_projection", LOCAL)
		_expect(DbgCore.projection_is_private_safe(projection), "native lifecycle projection %d satisfies the existing private DTO contract" % batch)
		var hand: Array = (projection.get("facts", {}) as Dictionary).get("hand", [])
		for value: Variant in hand:
			if CardDefinitions.card_domain(str((value as Dictionary).get("card_type", ""))) == "military":
				_expect(true, "real purchase/discard/draw lifecycle reaches military hand")
				return true
		for card_index in range(hand.size()):
			var instance_id := str((hand[card_index] as Dictionary).get("instance_id", ""))
			var played: Dictionary = dbg.call("apply_intent", dbg.call("create_intent", "request.dbg.reuse.play.%d.%d" % [batch, card_index], LOCAL, DbgCore.ACTION_PLAY_CARD, {"instance_id": instance_id}))
			_expect(bool(played.get("success", false)), "native fixture batch %d plays actual hand identity %d" % [batch, card_index])
			if not bool(played.get("success", false)):
				return false
		var completed: Dictionary = dbg.call("apply_intent", dbg.call("create_authority_intent", "request.dbg.reuse.complete.%d" % batch, DbgCore.ACTION_COMPLETE_BATCH))
		_expect(bool(completed.get("success", false)), "native authority completes and refills fixture batch %d" % batch)
		if not bool(completed.get("success", false)):
			return false
		var ended: Dictionary = dbg.call("apply_intent", dbg.call("create_intent", "request.dbg.reuse.end.%d" % batch, LOCAL, DbgCore.ACTION_END_MAINTENANCE))
		_expect(bool(ended.get("success", false)), "explicit unbound-clock fixture maintenance ends %d" % batch)
		if not bool(ended.get("success", false)):
			return false
	_expect(false, "military draw must be reached within eight deterministic Core fixture batches")
	return false


func _probe_invalid_inputs(candidate: CountedCandidate, canonical: Dictionary, actions: Array) -> void:
	var bad_cases: Array[Dictionary] = []
	var wrong_viewer := canonical.duplicate(true)
	wrong_viewer["viewer_id"] = OTHER
	bad_cases.append({"label": "different canonical viewer", "value": wrong_viewer, "viewer": LOCAL})
	bad_cases.append({"label": "unregistered viewer", "value": canonical, "viewer": "player.unregistered"})
	var wrong_ruleset := canonical.duplicate(true)
	wrong_ruleset["ruleset_id"] = "ruleset.invalid.fixture"
	bad_cases.append({"label": "different canonical ruleset", "value": wrong_ruleset, "viewer": LOCAL})
	for bad_dbg: Variant in [null, false, [], {}]:
		var bad := canonical.duplicate(true)
		bad["personal_dbg"] = bad_dbg
		bad_cases.append({"label": "invalid native DBG type/shape %s" % str(bad_dbg), "value": bad, "viewer": LOCAL})
	for mutation: Dictionary in [{"schema_id": "invalid.fixture.schema"}, {"visibility_scope": "public"}, {"facts": []}, {"facts_fingerprint": "0".repeat(64)}, {"opponent_hand": []}]:
		var bad := canonical.duplicate(true)
		(bad.get("personal_dbg") as Dictionary).merge(mutation, true)
		bad_cases.append({"label": "invalid native DBG contract %s" % str(mutation.keys()), "value": bad, "viewer": LOCAL})
	for bad_hand: Variant in [null, {}, [false], [{"card_type": 7}]]:
		var bad := canonical.duplicate(true)
		((bad.get("personal_dbg") as Dictionary).get("facts") as Dictionary)["hand"] = bad_hand
		bad_cases.append({"label": "invalid hand shape/content %s" % str(bad_hand), "value": bad, "viewer": LOCAL})
	for row: Dictionary in bad_cases:
		candidate.native_dbg_queries.clear()
		var value := (row.get("value") as Dictionary).duplicate(true)
		var before := value.duplicate(true)
		var result: Dictionary = candidate.call("_combat_player_private_facts", str(row.get("viewer")), actions, value)
		_expect(result.is_empty(), "%s fails closed" % str(row.get("label")))
		_expect(candidate.native_dbg_queries.is_empty() and value == before, "%s neither falls back to DBG reads nor mutates the rejected input" % str(row.get("label")))


func _on_callback(_receipt: Dictionary) -> void:
	_callback_count += 1


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _finish(candidate: Node, reference: Node) -> void:
	candidate.free()
	reference.free()
	print("V076_SAME_SNAPSHOT_DBG_FACTS_RESULT ", JSON.stringify({"input_class": "ISOLATED_NATIVE_DBG_COMPONENT_AND_REAL_GENESIS_CALLER", "natural_gameplay": false, "visual_acceptance": false, "whole_snapshot_latency_measured": false, "checks": _checks, "failures": _failures, "cases": _samples, "whole_snapshot_caller_cases": _whole_snapshot_cases}))
	quit(0 if _failures.is_empty() else 1)
