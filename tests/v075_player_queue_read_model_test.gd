extends SceneTree

const Batch := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Native := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const COMPOSITION := "res://scenes/runtime/V075RuntimeComposition.tscn"
var _checks := 0
var _failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load(COMPOSITION) as PackedScene
	_expect(packed != null, "actual V075 composition loads")
	if packed == null:
		_finish()
		return
	var flow: Node = packed.instantiate()
	root.add_child(flow)
	await process_frame
	await process_frame
	var intent: Dictionary = flow.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	}) as Dictionary
	var receipt: Dictionary = flow.call("submit_intent", intent) as Dictionary
	_expect(bool(receipt.get("accepted", false)), "formal eight-player sixteen-region genesis accepts")
	if not bool(receipt.get("accepted", false)):
		flow.queue_free()
		await process_frame
		_finish()
		return
	flow.set_process(false)
	var owner: Node = flow.get_node("V075RuntimeOwner")
	owner.set_process(false)
	var players: Array = (owner.get("_player_ids") as Array).duplicate()
	var slots: Array = (owner.get("_facility_slots") as Array).duplicate(true)
	_expect(players.size() == 8 and slots.size() == 288, "fixture uses actual current Owner genesis players and slots")
	var candidates: Array = []
	for value in slots:
		var slot: Dictionary = value as Dictionary
		if slot.get("occupancy") == "empty" and slot.get("facility_type") == "factory":
			candidates.append(slot)
		if candidates.size() == 3:
			break
	_expect(candidates.size() == 3, "three distinct empty registered factory slots are available")
	if candidates.size() != 3:
		flow.queue_free()
		await process_frame
		_finish()
		return
	var queues: Dictionary = {}
	for player in players:
		queues[str(player)] = []
	for index in range(3):
		var actor: String = str(players[1] if index == 1 else players[0])
		var action: Dictionary = Native.build_new_action(
			"action.queue.read.%d" % index, "card.queue.read.%d" % index,
			actor, 1 if index == 2 else 0, candidates[index] as Dictionary,
			_zero_assets(), "standard", 1
		)
		_expect(not action.is_empty(), "native facility action %d is valid" % index)
		(queues[actor] as Array).append(action)
	var order: Array = players.duplicate()
	order.reverse()
	var state: Dictionary = Batch.lock_batch("batch.queue.read.1", players, order, queues, slots)
	_expect(not state.is_empty(), "derived independent paired batch locks")
	if state.is_empty():
		flow.queue_free()
		await process_frame
		_finish()
		return
	var states: Array[Dictionary] = [state]
	for index in range(3):
		var step: Dictionary = Batch.resolve_next(state)
		_expect(bool(step.get("accepted", false)), "strict native batch transition %d accepts" % index)
		if not bool(step.get("accepted", false)):
			break
		state = step.get("state", {}) as Dictionary
		states.append(state)
	_expect(states.size() == 4, "lock through complete three-action batch yields four distinct states")
	for index in range(states.size()):
		for viewer in [str(players[0]), str(players[1])]:
			_compare(states[index], viewer, players.size() * Batch.MAX_ACTIONS_PER_PLAYER, index)
	var first: Dictionary = states[0]
	_expect(Batch.player_queue_read_model(first, "player.unknown").is_empty(), "unknown viewer cannot read the narrow model")
	for root_field in ["player_ids", "facility_substate", "anonymous_global_queue"]:
		var shape: Dictionary = first.duplicate(true)
		shape[root_field] = null
		_expect(Batch.player_queue_read_model(shape, str(players[0])).is_empty(), "wrong %s root shape is rejected before casts" % root_field)
	var bad_outer: Dictionary = first.duplicate(true)
	bad_outer["state_fingerprint"] = "invalid"
	_expect(Batch.player_queue_read_model(bad_outer, str(players[0])).is_empty(), "outer authority seal corruption is rejected")
	var bad_child: Dictionary = first.duplicate(true)
	var child: Dictionary = bad_child.get("facility_substate", {}) as Dictionary
	var child_slots: Dictionary = child.get("facility_slots", {}) as Dictionary
	(child_slots[child_slots.keys()[0]] as Dictionary)["damage_points"] = -1
	_reseal_child(child)
	_reseal_outer(bad_child)
	_expect(Batch.player_queue_read_model(bad_child, str(players[0])).is_empty(), "resealed invalid facility slot still fails full authority validation")
	var bad_cursor: Dictionary = first.duplicate(true)
	bad_cursor["resolution_cursor"] = -1
	_reseal_outer(bad_cursor)
	_expect(Batch.player_queue_read_model(bad_cursor, str(players[0])).is_empty(), "resealed invalid outer cursor is rejected")
	if states.size() > 1:
		var bad_ledger: Dictionary = states[1].duplicate(true)
		var processed: Dictionary = bad_ledger.get("processed_action_ids", {}) as Dictionary
		processed[processed.keys()[0]] = 99
		_reseal_outer(bad_ledger)
		_expect(Batch.player_queue_read_model(bad_ledger, str(players[0])).is_empty(), "resealed wrong exact-once ledger binding is rejected")
	var extra_private: Dictionary = first.duplicate(true)
	((extra_private.get("anonymous_global_queue", []) as Array)[0] as Dictionary)["source_card_instance_id"] = "private.card.not.for.public"
	_reseal_outer(extra_private)
	var filtered: Dictionary = Batch.player_queue_read_model(extra_private, str(players[0]))
	_expect(not filtered.is_empty(), "narrow independent public allowlist handles additional pure authority keys")
	_expect(not JSON.stringify(filtered).contains("source_card_instance_id") and not JSON.stringify(filtered).contains("private.card.not.for.public"), "additional private queue keys never cross the new read contract")
	var before: PackedByteArray = var_to_bytes(first)
	var detached: Dictionary = Batch.player_queue_read_model(first, str(players[0]))
	(detached.get("anonymous_global_queue", []) as Array).clear()
	_expect(var_to_bytes(first) == before, "external read-model edits cannot alter authority")
	_expect((Batch.player_queue_read_model(first, str(players[0])).get("anonymous_global_queue", []) as Array).size() == 3, "fresh reread remains independent after external edits")
	flow.queue_free()
	await process_frame
	_finish()

func _compare(state: Dictionary, viewer: String, maximum_rows: int, index: int) -> void:
	var before: PackedByteArray = var_to_bytes(state)
	var full: Dictionary = Batch.player_projection(state, viewer)
	var model: Dictionary = Batch.player_queue_read_model(state, viewer)
	var label: String = "state%d/%s" % [index, viewer]
	_expect(not full.is_empty() and not model.is_empty(), label + " full and bounded producer both accept")
	_expect(bool(Batch.player_queue_read_model_validation_report(model, maximum_rows).get("valid", false)), label + " independent small DTO validator accepts")
	_expect(model.get("anonymous_global_queue") == full.get("anonymous_global_queue"), label + " public row values and frozen order exactly match legacy")
	_expect(model.get("viewer_id") == viewer and model.get("batch_id") == full.get("batch_id") and model.get("state_revision") == full.get("state_revision") and model.get("facility_substate_revision") == full.get("facility_substate_revision"), label + " exact viewer/batch/revisions are preserved")
	_expect(model.get("resolution_cursor") == state.get("resolution_cursor"), label + " narrow cursor describes actual mixed outer batch")
	_expect(not model.has("public_facility_slots") and not model.has("own_mixed_queue") and not model.has("own_local_queue"), label + " new contract does not imitate full facility/private DTO")
	_expect(var_to_bytes(state) == before, label + " neither reader changes authority bytes")
	var changed: Dictionary = model.duplicate(true)
	changed["viewer_id"] = "player.unknown"
	_expect(not bool(Batch.player_queue_read_model_validation_report(changed, maximum_rows).get("valid", false)), label + " altered model seal fails ordinary validator")
	var private_model: Dictionary = model.duplicate(true)
	(private_model.get("anonymous_global_queue", []) as Array)[0]["actor_id"] = viewer
	private_model.erase("projection_fingerprint")
	private_model["projection_fingerprint"] = Batch._fingerprint(private_model)
	_expect(not bool(Batch.player_queue_read_model_validation_report(private_model, maximum_rows).get("valid", false)), label + " even resealed additional private row field is rejected")

func _reseal_outer(state: Dictionary) -> void:
	state.erase("state_fingerprint")
	state["state_fingerprint"] = Batch._fingerprint(state)

func _reseal_child(state: Dictionary) -> void:
	state.erase("state_fingerprint")
	state["state_fingerprint"] = Native._fingerprint(state)

func _zero_assets() -> Dictionary:
	return {"life": 0, "energy": 0, "industry": 0, "technology": 0, "commerce": 0, "shipping": 0}

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	print("V075_PLAYER_QUEUE_READ_MODEL_TEST|status=%s|passed=%d|total=%d|details=%s|natural_gameplay=false|fluidity_proven=false" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)
