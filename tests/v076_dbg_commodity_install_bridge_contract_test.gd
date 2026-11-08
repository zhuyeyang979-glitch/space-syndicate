extends SceneTree

# Actual unchanged genesis/acquisition -> real per-owner Native DBG -> Facade ->
# Core -> Bridge. Facilities/rates below are explicit component fixtures only.
# This is NOT Main queue/fee/GDP integration, natural input, or visual acceptance.
const COMPOSITION := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const DBG := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const CORE := preload("res://scripts/v076/economy/v076_commodity_runtime_core.gd")
const BRIDGE := preload("res://scripts/v076/economy/v076_commodity_install_authority_bridge.gd")
const FACADE := preload("res://scripts/v076/economy/v076_commodity_native_owner_facade.gd")
const SOURCE := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const WIRE := preload("res://scripts/v076/economy/v076_commodity_wire.gd")
const SESSION := "session.dbg.bridge.contract"
const SEED := 900626424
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
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	if not _require(_ok(started), "unchanged formal genesis accepted"):
		_finish(flow)
		return
	var owner := flow.get_node("V075RuntimeOwner")
	var actor_id := str(owner.call("local_player_id"))
	var ports := owner.get("_dbg_by_player") as Dictionary
	var dbg := ports.get(actor_id) as RefCounted
	var track := owner.get("_track_core") as RefCounted
	var cash := (owner.get("_cash_by_player") as Dictionary).get(actor_id) as RefCounted
	if not _require(dbg != null and track != null and cash != null, "actual Native participants available"):
		_finish(flow)
		return
	var ready := true
	for method in ["commodity_install_bind_session", "commodity_install_begin_compound", "commodity_install_end_compound", "commodity_install_authority_view", "commodity_install_capture_checkpoint", "commodity_install_restore_checkpoint", "commodity_install_apply_transition"]:
		ready = ready and dbg.has_method(method)
	if not _require(ready, "actual selected DBG has Native003 ports"):
		_finish(flow)
		return
	var offers := _claimable(track, actor_id)
	if not _require(offers.size() >= 3, "fixed existing seed has three legal visible commodities"):
		_finish(flow)
		return
	var cash_before := cash.call("capture_checkpoint_v1") as Dictionary
	for index in range(3):
		if not _require(_ok(_submit(flow, "track.acquire", {"source_instance_id": offers[index].instance_id})), "real commodity acquisition %d" % index):
			_finish(flow)
			return
	var initial_native := dbg.call("capture_checkpoint_v1") as Dictionary
	var cards := (_state(dbg).get("commodity_inventory", []) as Array).duplicate(true)
	if not _require(cards.size() == 3, "real authority owns three claimed cards"):
		_finish(flow)
		return
	var owners: Array = ports.keys()
	owners.sort()
	for owner_id in owners:
		if not _require(_ok(ports[owner_id].call("commodity_install_bind_session", SESSION)), "explicit genesis bind %s" % owner_id):
			_finish(flow)
			return
	var core := CORE.new()
	var configured := core.begin_session(SESSION, "match.dbg.bridge.component", owners, _fixture_config(cards), 0)
	if not _require(_ok(configured), "explicit fixture economics starts without changing global rules"):
		_finish(flow)
		return
	var facade := FACADE.new()
	if not _require(_ok(facade.configure(SESSION, owners, ports)), "real multi-owner Facade registration"):
		_finish(flow)
		return
	var bridge := BRIDGE.new()
	if not _require(_ok(bridge.bind_session(core, facade, SESSION, owners)), "Bridge binds actual Native Facade"):
		_finish(flow)
		return
	var missing := BRIDGE.new()
	_expect(not _ok(missing.bind_session(core, RefCounted.new(), SESSION, owners)), "missing Native ports fail closed")
	for owner_id in owners:
		if not _require(_ok(bridge.sync_native_owner(owner_id)), "sync real closed inventory %s" % owner_id):
			_finish(flow)
			return
	var facts: Array = []
	var bindings: Array = []
	for index in range(cards.size()):
		var fact := _fixture_facility(actor_id, cards[index], index)
		facts.append(fact)
		bindings.append({"owner_id": actor_id, "card": cards[index].duplicate(true), "facility": SOURCE.installation_binding(fact), "mode": "production"})
	if not _require(_ok(core.replace_facts(SESSION, 0, 0, facts, [])), "explicit component target facts joined"):
		_finish(flow)
		return
	var requests := ["request.bridge.real.one", "request.bridge.real.two", "request.bridge.real.three"]
	var plans: Array = []
	var before_plan := core.private_snapshot(SESSION, actor_id)
	for index in range(2):
		var planned := bridge.plan_reserve(requests[index], bindings[index])
		if not _require(_ok(planned), "actual Bridge pure reserve plan %d" % index):
			_finish(flow)
			return
		plans.append(planned.operation.duplicate(true))
	_expect(core.private_snapshot(SESSION, actor_id) == before_plan and (dbg.call("capture_checkpoint_v1") as Dictionary) == initial_native, "planning spends no cards/actions/resources and changes no state")
	var queue_id := "intent.dbg.lock.bridge.%s" % actor_id
	var batch_id := int(_state(dbg).batch_index)
	if not _require(_ok(dbg.call("commodity_install_begin_compound", SESSION, "scope.bridge.abort", plans, queue_id, batch_id)), "actual Native declares Bridge-generated operations"):
		_finish(flow)
		return
	var outer := bridge.capture_checkpoint()
	if not _require(_ok(outer), "joint checkpoint captures active Native scope and actual Core"):
		_finish(flow)
		return
	var first := bridge.reserve_bound_install(requests[0], bindings[0])
	var second := bridge.reserve_bound_install(requests[1], bindings[1])
	if not _require(_ok(first) and _ok(second), "two Bridge reserves commit both Core and real Native authority"):
		_finish(flow)
		return
	_expect(first.native_receipt.operation_id == plans[0].operation_id and second.native_receipt.operation_id == plans[1].operation_id, "plan identity equals actual verified Native proof")
	var held_native := dbg.call("capture_checkpoint_v1") as Dictionary
	var held_core := core.private_snapshot(SESSION, actor_id)
	var denied := bridge.reserve_bound_install(requests[2], bindings[2])
	_expect(not _ok(denied) and denied.get("atomic_rollback_performed") == true, "undeclared third proposal rolls back its Core write when Native rejects")
	_expect((dbg.call("capture_checkpoint_v1") as Dictionary) == held_native and core.private_snapshot(SESSION, actor_id) == held_core, "per-action rollback preserves two earlier holds and latest Native journals")
	var replay := bridge.reserve_bound_install(requests[0], bindings[0])
	_expect(_ok(replay) and replay.get("replayed") == true, "same reserve replay accepted without new Native write")
	_expect((dbg.call("capture_checkpoint_v1") as Dictionary) == held_native and core.private_snapshot(SESSION, actor_id) == held_core, "reserve replay leaves both authorities exactly unchanged")
	if not _require(_ok(bridge.restore_checkpoint(outer.checkpoint)), "joint outer rollback restores two real Native mutations"):
		_finish(flow)
		return
	_expect((dbg.call("capture_checkpoint_v1") as Dictionary) == initial_native and core.private_snapshot(SESSION, actor_id) == before_plan, "outer rollback returns all claim/history/Core facts/holds to current pre-lock baseline")
	if not _require(_ok(dbg.call("commodity_install_end_compound", SESSION, "scope.bridge.abort", false)), "abort closes only after actual joint rollback"):
		_finish(flow)
		return
	if not _require(_ok(dbg.call("commodity_install_begin_compound", SESSION, "scope.bridge.commit", plans, queue_id, batch_id)), "fresh compound can reuse aborted operation identities"):
		_finish(flow)
		return
	var again_one := bridge.reserve_bound_install(requests[0], bindings[0])
	var again_two := bridge.reserve_bound_install(requests[1], bindings[1])
	if not _require(_ok(again_one) and _ok(again_two), "real Bridge reserves again after closed abort"):
		_finish(flow)
		return
	var lock_intent := dbg.call("create_authority_intent", queue_id, DBG.ACTION_LOCK_LOCAL_QUEUE, {"batch_id": batch_id}) as Dictionary
	if not _require(bool((dbg.call("apply_intent", lock_intent) as Dictionary).get("success", false)), "exact predeclared existing Native queue lock accepted"):
		_finish(flow)
		return
	if not _require(_ok(dbg.call("commodity_install_end_compound", SESSION, "scope.bridge.commit", true)), "scope commit verifies complete Native receipt chain"):
		_finish(flow)
		return
	var before_consume_revision := int(_state(dbg).revision)
	var installed := bridge.commit_install(again_one.reservation_id)
	if not _require(_ok(installed), "real Bridge installation consumes Native card with typed terminal ledger"):
		_finish(flow)
		return
	var after_consume := dbg.call("capture_checkpoint_v1") as Dictionary
	_expect(_find_card(dbg, cards[0].instance_id).is_empty() and int(_state(dbg).revision) == before_consume_revision + 1, "one consume removes only selected live card with one authoritative revision")
	var installation_replay := bridge.commit_install(again_one.reservation_id)
	_expect(_ok(installation_replay) and installation_replay.get("replayed") == true and (dbg.call("capture_checkpoint_v1") as Dictionary) == after_consume, "installation replay never double consumes")
	var changed := facts.duplicate(true)
	changed[1].slot_generation += 1
	changed[1].facility_generation += 1
	if not _require(_ok(core.replace_facts(SESSION, 1, 0, changed, [])), "target identity changes through trusted facts boundary"):
		_finish(flow)
		return
	var invalidated := bridge.commit_install(again_two.reservation_id)
	_expect(not _ok(invalidated) and invalidated.get("reason_code") == "bound_install_target_changed_card_released", "bound target invalidation rejects installation with explicit release")
	_expect(invalidated.has("native_receipt") and invalidated.native_receipt.transition == {"instance_id": cards[1].instance_id, "expected_locked": true, "next_locked": false, "remove": false}, "invalid target carries verified Native unlock proof")
	_expect(_find_card(dbg, cards[1].instance_id).get("locked") == false, "invalid target restores the same source card without retarget")
	var final_view := core.private_snapshot(SESSION, actor_id)
	_expect(final_view.installations.size() == 1 and final_view.installations[0].card_instance_id == cards[0].instance_id, "only successful bound target becomes installation")
	var third := bridge.reserve_bound_install(requests[2], bindings[2])
	if not _require(_ok(third), "normal one-step reserve remains usable after compound closes"):
		_finish(flow)
		return
	var released := bridge.release_install(third.reservation_id)
	_expect(_ok(released) and _find_card(dbg, cards[2].instance_id).get("locked") == false, "normal explicit release retains uninstalled third card")
	var after_release := dbg.call("capture_checkpoint_v1") as Dictionary
	var release_replay := bridge.release_install(third.reservation_id)
	_expect(_ok(release_replay) and release_replay.get("replayed") == true and (dbg.call("capture_checkpoint_v1") as Dictionary) == after_release, "release replay does not append a Native revision")
	_expect(_ok(bridge.sync_native_owner(actor_id)), "fresh inventory sync resumes when all holds settled")
	_expect(not _ok(facade.commodity_install_authority_view(SESSION, "player.foreign")) and not facade.commodity_install_authority_view(SESSION, "player.foreign").has("cards"), "unknown owner never receives private inventory")
	_expect(not _ok(core.private_snapshot(SESSION, "player.foreign")), "Core rejects unknown private viewer")
	_expect((cash.call("capture_checkpoint_v1") as Dictionary) == cash_before, "free acquisition/Native install work never mutates independent cash authority")
	var final_state := _state(dbg)
	_expect(final_state.commodity_claim_history.size() == 3 and final_state.commodity_merge_history.is_empty(), "all real claim histories survive; installation is never fake merge")
	_expect(final_state.commodity_inventory.size() == 2 and final_state.commodity_install_history.size() == 6, "reserve/consume/release history agrees with exactly two remaining live cards")
	_expect(int(final_state.revision) == final_state.receipt_journal.size() and int(final_state.revision) == final_state.processed_intent_ids.size(), "native journal/revision identity remains exact after joint transaction")
	_evidence.append({"kind": "real_native_bridge_component", "seed": SEED, "claims": 3, "compound_reserves": 2, "installed": 1, "invalid_target_released": 1, "native_revision": final_state.revision, "component_facilities": true, "fixture_rates": true, "main_installation_wired": false})
	_finish(flow)


func _fixture_config(cards: Array) -> Dictionary:
	var colors: Array = []
	var definitions: Array = []
	var products: Array = []
	var seen_products: Dictionary = {}
	var seen_definitions: Dictionary = {}
	for row in cards:
		if not colors.has(row.primary_color):
			colors.append(row.primary_color)
		var product_id: String = "fixture.product." + row.commodity_id
		if not seen_products.has(product_id):
			seen_products[product_id] = true
			products.append({"product_id": product_id, "primary_color": row.primary_color, "sale_gdp_numerator": 1, "sale_gdp_denominator": 1, "source_ref": "explicit_test_fixture_not_game_rules"})
		var definition_id := WIRE.fingerprint([row.commodity_id, row.level])
		if not seen_definitions.has(definition_id):
			seen_definitions[definition_id] = true
			definitions.append({"commodity_id": row.commodity_id, "product_id": product_id, "primary_color": row.primary_color, "level": row.level, "production_numerator": 1, "demand_numerator": 1, "rate_denominator": 1, "source_ref": "explicit_test_fixture_not_game_rules"})
	colors.sort()
	return {"schema": "v076.commodity_isolated_config.v1", "execution_route": "isolated_only", "colors": colors, "quantity_scale": 1, "throughput_scale": 1, "max_catchup_ticks": 8, "gdp_window_ticks": 8, "allocation_policy": "rotating_route_priority_provisional_v1", "installation_policy": "consume_card_release_on_invalid_provisional_v1", "facility_invalidated_stock_policy": "discard_isolated_provisional_v1", "provisional_reason": "explicit_test_fixture_not_game_rules", "commodity_definitions": definitions, "products": products}


func _fixture_facility(owner_id: String, card: Dictionary, index: int) -> Dictionary:
	var suffix := str(index)
	return {"slot_id": "fixture.slot." + suffix, "facility_id": "fixture.factory." + suffix, "facility_generation": 1, "slot_generation": 1, "owner_id": owner_id, "facility_type": "factory", "industry_id": card.primary_color, "region_id": "fixture.region." + suffix, "region_revision": 0, "rank": 1, "damage_revision": 0, "storage_capacity_quanta": 8, "throughput_numerator": 1, "throughput_denominator": 1, "profile_source_ref": "explicit_test_fixture_not_game_rules"}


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


func _ok(out: Dictionary) -> bool:
	return typeof(out.get("accepted")) == TYPE_BOOL and bool(out.get("accepted"))


func _require(condition: bool, label: String) -> bool:
	_expect(condition, label)
	return condition


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error(label)


func _finish(flow: Node) -> void:
	print("V076_DBG_COMMODITY_INSTALL_BRIDGE_CONTRACT|status=%s|passed=%d|total=%d|natural_gameplay=false|main_installation_wired=false|failures=%s|evidence=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures), JSON.stringify(_evidence)])
	if is_instance_valid(flow):
		flow.queue_free()
	quit(0 if _failures.is_empty() else 1)
