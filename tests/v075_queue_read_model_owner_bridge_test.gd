extends SceneTree

# Component matrix over actual Owner genesis and Core transitions. Not natural
# gameplay, visual acceptance or authority injection allowed in player runtime.
const Batch := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Native := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")

class ProbeOwner extends "res://scripts/v075_runtime/v075_runtime_owner.gd":
	var mode := ""
	var independent_calls := 0
	func _v075_public_action_arrangement_projection(viewer: String) -> Dictionary:
		independent_calls += 1
		return super._v075_public_action_arrangement_projection(viewer)
	func _canonical_player_projection(viewer: String) -> Dictionary:
		var value := super._canonical_player_projection(viewer)
		var queue := value.get("facility_contention", {}) as Dictionary
		match mode:
			"seal": queue["projection_fingerprint"] = "0".repeat(64)
			"viewer": queue["viewer_id"] = "viewer.wrong"
			"revision": queue["state_revision"] = int(queue.get("state_revision", 0)) + 1
			"cursor": queue["resolution_cursor"] = int(queue.get("resolution_cursor", 0)) + 1
			"extra": queue["card_instance_id"] = "card.rival.private"
			"typed": queue["state_revision"] = float(queue.get("state_revision", 0))
		return value

var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	var owner := ProbeOwner.new()
	var combat := Combat.new()
	root.add_child(owner)
	root.add_child(combat)
	owner.set_process(false)
	combat.set_process(false)
	_expect(bool((owner.bind_combat_owner(combat)).get("accepted", false)), "bind actual Combat")
	var start := owner.start_new_game(8, 900626424, false, false, {
		"map_seed": 900626424, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(bool(start.get("accepted", false)), "actual 8p16 genesis")
	owner.set_process(false)
	combat.set_process(false)
	owner.set("_combat_initialized", false)
	if not failures.is_empty():
		_finish()
		return
	var players: Array = owner.player_ids()
	var viewer: String = owner.local_player_id()
	var rival := str(players[1])
	var outer: Dictionary = owner.get("_facility_state")
	var slots_by_id: Dictionary = (outer.get("facility_substate", {}) as Dictionary).get("facility_slots", {})
	var slots: Array = []
	var empty_factories: Array = []
	var keys := slots_by_id.keys()
	keys.sort()
	for key in keys:
		var slot: Dictionary = (slots_by_id[key] as Dictionary).duplicate(true)
		slots.append(slot)
		if slot.get("occupancy") == "empty" and slot.get("facility_type") == "factory":
			empty_factories.append(slot)
	_expect(slots.size() == 288 and empty_factories.size() >= 2, "real 288-slot source")
	var queues := {}
	for actor in players:
		queues[actor] = []
	var zero := {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}
	queues[viewer] = [Native.build_new_action("action.queue.own", "card.queue.own.private", viewer, 0, empty_factories[0], zero, "standard", 1)]
	queues[rival] = [Native.build_new_action("action.queue.rival", "card.queue.rival.private", rival, 0, empty_factories[1], zero, "standard", 1)]
	var batch_id: String = owner.call("_batch_id")
	var state := Batch.lock_batch(batch_id, players, players.duplicate(), queues, slots)
	_expect(not state.is_empty(), "lock legal fixture")
	var states: Array = [state.duplicate(true)]
	while state.get("status") != "resolved" and states.size() < 5:
		var next := Batch.resolve_next(state)
		_expect(bool(next.get("accepted", false)), "strict original resolution")
		if not bool(next.get("accepted", false)):
			break
		state = next.get("state", {}) as Dictionary
		states.append(state.duplicate(true))
	for current in states:
		owner.set("_facility_state", (current as Dictionary).duplicate(true))
		owner.call("_sync_facility_slots")
		owner.set("_phase", "resolving")
		for actor in [viewer, rival]:
			owner.mode = ""
			owner.set("_v075_player_snapshot_cache_by_viewer", {})
			var expected: Dictionary = owner.call("_v075_public_action_arrangement_projection", str(actor))
			owner.independent_calls = 0
			var before := _authority_bytes(owner)
			var snapshot := owner.player_snapshot(str(actor))
			_expect(not snapshot.is_empty(), "normal snapshot remains populated")
			_expect(owner.independent_calls == 0, "fresh narrow producer avoids independent full getter")
			_expect(var_to_bytes(snapshot.get("v076_public_action_arrangement")) == var_to_bytes(expected), "arrangement bytes exactly legacy getter")
			_expect(before == _authority_bytes(owner), "read leaves authoritative state unchanged")
			var model: Dictionary = (snapshot.get("canonical_player_projection", {}) as Dictionary).get("facility_contention", {})
			_expect(model.get("contract_id") == Batch.PLAYER_QUEUE_READ_MODEL_ID and model.size() == 12, "explicit narrow contract; no full facility graph")
			_expect(not model.has("public_facility_slots") and not model.has("own_local_queue"), "no pretend full Facility DTO")
		for mode in ["seal", "viewer", "revision", "cursor", "extra", "typed"]:
			owner.mode = str(mode)
			owner.set("_v075_player_snapshot_cache_by_viewer", {})
			var expected: Dictionary = owner.call("_v075_public_action_arrangement_projection", viewer)
			owner.independent_calls = 0
			var snapshot := owner.player_snapshot(viewer)
			_expect(owner.independent_calls == 1, "unknown/tampered source falls back: " + str(mode))
			_expect(var_to_bytes(snapshot.get("v076_public_action_arrangement")) == var_to_bytes(expected), "fallback equals fully checked legacy: " + str(mode))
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
	})
func _expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
func _finish() -> void:
	print("V075_QUEUE_READ_MODEL_OWNER_BRIDGE|status=%s|passed=%d|total=%d|details=%s|natural_gameplay=false|fluidity_proven=false" % ["PASS" if failures.is_empty() else "FAIL", checks-failures.size(), checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)