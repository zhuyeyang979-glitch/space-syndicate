extends SceneTree

# Actual selected Owner genesis plus component-only source faults. This test
# does not claim natural gameplay, visual acceptance or whole-frame fluidity.
const Core := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")

class ProbeOwner extends "res://scripts/v075_runtime/v075_runtime_owner.gd":
	var source_mode := ""
	var independent_affordability_calls := 0
	func _v075_submission_asset_affordability_by_card(actor: String, facts: Variant = null) -> Dictionary:
		independent_affordability_calls += 1
		return super._v075_submission_asset_affordability_by_card(actor, facts)
	func _canonical_player_projection(viewer: String) -> Dictionary:
		var value := super._canonical_player_projection(viewer)
		if value.is_empty() or source_mode.is_empty():
			return value
		var source: Dictionary = value.get("six_color_assets", {}) as Dictionary
		match source_mode:
			"canonical_viewer": value["viewer_id"] = "player.wrong"
			"canonical_ruleset": value["ruleset_id"] = "v0.wrong"
			"seal": source["projection_fingerprint"] = "0".repeat(64)
			"missing": source.erase("own_available_assets")
			"extra": source["rival_private_card"] = "card.rival.private"
			"source_viewer": source["viewer_id"] = "player.wrong"
			"revision": source["state_revision"] = int(source.get("state_revision", 0)) + 1
			"typed_revision": source["state_revision"] = float(source.get("state_revision", 0))
			"contract": source["contract_id"] = "v072.six_color_assets.ai_observation.v3"
			"available_float": (source.get("own_available_assets") as Dictionary)["life"] = 0.0
			"available_extra": (source.get("own_available_assets") as Dictionary)["extra"] = 0
			"available_resealed": (source.get("own_available_assets") as Dictionary)["life"] = int((source.get("own_available_assets") as Dictionary).get("life", 0)) + 1
			"exact_resealed": (source.get("own_exact_assets") as Dictionary)["life"] = int((source.get("own_exact_assets") as Dictionary).get("life", 0)) + 1
			"remainder_shape": source["own_remainders"] = {}
			"reservations_shape": source["own_reservations"] = []
			"costs_shape": source["public_costs"] = {}
		if source_mode in ["extra", "source_viewer", "revision", "contract", "available_extra", "available_resealed", "exact_resealed", "remainder_shape", "reservations_shape", "costs_shape"]:
			source.erase("projection_fingerprint")
			source["projection_fingerprint"] = Core._fingerprint(source)
		return value

var checks := 0
var failures: Array[String] = []
var elapsed_samples: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var owner := ProbeOwner.new()
	var combat := Combat.new()
	root.add_child(owner)
	root.add_child(combat)
	owner.set_process(false)
	combat.set_process(false)
	_expect(bool((owner.bind_combat_owner(combat)).get("accepted", false)), "actual combat binding")
	var started := owner.start_new_game(8, 900626424, false, false, {
		"map_seed": 900626424, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "actual 8p16 genesis")
	owner.set_process(false)
	combat.set_process(false)
	owner.set("_combat_initialized", false)
	if not failures.is_empty():
		_finish()
		return
	var players: Array = owner.player_ids()
	var local := owner.local_player_id()
	var rival := str(players[1])
	for phase in ["submission", "resolving", "maintenance"]:
		owner.set("_phase", phase)
		for viewer in [local, rival]:
			owner.source_mode = ""
			var facts: Dictionary = (owner.call("_dbg_projection", viewer) as Dictionary).get("facts", {}) as Dictionary
			var start := Time.get_ticks_usec()
			var expected: Dictionary = owner.call("_v075_submission_asset_affordability_by_card", viewer, facts)
			var strict_elapsed := Time.get_ticks_usec() - start
			_expect(not expected.is_empty(), "real ordinary hand has advisory entries")
			owner.independent_affordability_calls = 0
			owner.call("_invalidate_v075_snapshot_caches")
			var authority_before := _authority_bytes(owner)
			var counters_before: Dictionary = owner.combat_projection_performance_snapshot()
			var snapshot := owner.player_snapshot(viewer)
			var counters_after: Dictionary = owner.combat_projection_performance_snapshot()
			_expect(not snapshot.is_empty(), "normal viewer snapshot remains populated")
			_expect(owner.independent_affordability_calls == 0, "fresh same-call source avoids the second full authority getter")
			_expect(var_to_bytes(snapshot.get("submission_asset_affordability_by_card")) == var_to_bytes(expected), "advisory decisions and reasons byte-identical to original strict helper")
			_expect(authority_before == _authority_bytes(owner), "projection preserves cards, fees, targets, ledger, clock and authority")
			_expect(int((counters_after.get("submission_asset_affordability", {}) as Dictionary).get("count", 0)) - int((counters_before.get("submission_asset_affordability", {}) as Dictionary).get("count", 0)) == 1, "one advisory timing sample per emitted snapshot")
			elapsed_samples.append({"phase": phase, "viewer": viewer, "original_strict_helper_usec": strict_elapsed, "same_call_with_guards_usec": int((counters_after.get("submission_asset_affordability", {}) as Dictionary).get("last_usec", 0))})
	owner.set("_phase", "resolving")
	var local_facts: Dictionary = (owner.call("_dbg_projection", local) as Dictionary).get("facts", {}) as Dictionary
	owner.source_mode = ""
	var local_expected: Dictionary = owner.call("_v075_submission_asset_affordability_by_card", local, local_facts)
	for mode in ["canonical_viewer", "canonical_ruleset", "seal", "missing", "extra", "source_viewer", "revision", "typed_revision", "contract", "available_float", "available_extra", "available_resealed", "exact_resealed", "remainder_shape", "reservations_shape", "costs_shape"]:
		owner.source_mode = mode
		owner.call("_invalidate_v075_snapshot_caches")
		owner.independent_affordability_calls = 0
		var authority_before := _authority_bytes(owner)
		var snapshot := owner.player_snapshot(local)
		_expect(not snapshot.is_empty(), "fault is confined to advisory source: " + mode)
		_expect(owner.independent_affordability_calls == 1, "unknown/tampered source uses original strict helper exactly once: " + mode)
		_expect(var_to_bytes(snapshot.get("submission_asset_affordability_by_card")) == var_to_bytes(local_expected), "fallback retains old affordability bytes: " + mode)
		_expect(authority_before == _authority_bytes(owner), "malformed input fallback cannot write authority: " + mode)
	owner.source_mode = ""
	owner.independent_affordability_calls = 0
	var direct := owner.call("_v075_submission_asset_affordability_by_card", local, local_facts) as Dictionary
	_expect(owner.independent_affordability_calls == 1 and var_to_bytes(direct) == var_to_bytes(local_expected), "independent advisory helper retains original strict path")
	var original_assets: Dictionary = (owner.get("_asset_state") as Dictionary).duplicate(true)
	var corrupted := original_assets.duplicate(true)
	corrupted["revision"] = "invalid.revision"
	owner.set("_asset_state", corrupted)
	owner.independent_affordability_calls = 0
	var rejected := owner.call("_v075_submission_asset_affordability_by_card", local, local_facts) as Dictionary
	_expect(owner.independent_affordability_calls == 1, "direct invalid-authority call executes original helper")
	_expect(not rejected.is_empty(), "invalid authority gives explicit rejection for each advisory card")
	for row_variant in rejected.values():
		var row: Dictionary = row_variant as Dictionary
		_expect(not bool(row.get("accepted", true)) and row.get("reason_code") == "submission_asset_authority_invalid", "strict independent full validation still rejects an invalid authority revision")
	owner.set("_asset_state", original_assets)
	owner.call("_invalidate_v075_snapshot_caches")
	var restored := owner.call("_v075_submission_asset_affordability_by_card", local, local_facts) as Dictionary
	_expect(var_to_bytes(restored) == var_to_bytes(local_expected), "restored authority permits unchanged advisory choices")
	owner.queue_free()
	combat.queue_free()
	await process_frame
	_finish()

func _authority_bytes(owner: Node) -> PackedByteArray:
	return var_to_bytes({
		"facility": owner.get("_facility_state"), "slots": owner.get("_facility_slots"),
		"assets": owner.get("_asset_state"), "balances": owner.get("_asset_balances"),
		"queues": owner.get("_queued_by_player"), "locks": owner.get("_locked_by_player"),
		"clock": owner.get("_clock_msec"), "batch": owner.get("_batch_number"),
		"history": owner.get("_public_history"), "combat_history": owner.get("_combat_public_history"),
	})

func _expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)

func _finish() -> void:
	print("V076_SAME_CALL_ASSET_AFFORDABILITY|status=%s|passed=%d|total=%d|details=%s|natural_gameplay=false|fluidity_proven=false" % ["PASS" if failures.is_empty() else "FAIL", checks-failures.size(), checks, JSON.stringify(failures)])
	print("V076_SAME_CALL_ASSET_AFFORDABILITY_TIMINGS|samples=%s|component_only=true" % JSON.stringify(elapsed_samples))
	quit(0 if failures.is_empty() else 1)
