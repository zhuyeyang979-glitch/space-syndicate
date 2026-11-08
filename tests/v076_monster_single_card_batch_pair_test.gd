extends SceneTree

const Core := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const RuntimeCompile := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const FLAG := "V076_MONSTER_MODE_SAME_CALL_STATE_READ"
var _checks := 0
var _failures: Array[String] = []
var _timings: Array[Dictionary] = []
var _accepted_modes: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(message)


func _request(mode: String, rank: Variant, target: String = "") -> Dictionary:
	return {"request_id": "request.pair." + mode.to_lower(), "card_instance_id": "card.pair",
		"card_definition_id": "definition.pair", "owner_player_id": "player.alpha",
		"card_rank": rank, "monster_card_mode": mode, "target_region_id": "region.c",
		"target_source_instance_id": target, "expected_region_revision": -1 if mode in [Core.MODE_REFRESH_EXISTING, Core.MODE_UPGRADE_EXISTING] else 1}


func _pair(state: Dictionary, request: Dictionary, definition: Dictionary, label: String) -> Dictionary:
	var state_before := var_to_bytes(state)
	var request_before := var_to_bytes(request)
	var definition_before := var_to_bytes(definition)
	var results: Array[Dictionary] = []
	for flag in ["0", "1"]:
		OS.set_environment(FLAG, flag)
		var bound := Core.prebind_card_mode(state, request, definition)
		var resolved: Dictionary = {}
		var replay: Dictionary = {}
		if bound.get("accepted") == true:
			var action: Dictionary = bound.action
			resolved = Core.resolve_prebound_card(state, action)
			if resolved.get("accepted") == true:
				replay = Core.resolve_prebound_card(resolved.state, action)
			var tampered := action.duplicate(true)
			tampered["card_rank"] = float(tampered.card_rank)
			_expect(Core.resolve_prebound_card(state, tampered).get("accepted") == false, label + ": typed/tampered action rejected")
		results.append({"bound": bound, "resolved": resolved, "replay": replay,
			"controlled": Core.controlled_sources_for_player(state, "player.alpha"),
			"capacity": Core.capacity_for_player(state, "player.alpha"),
			"target": Core.source_snapshot(state, "monster.alpha.source")})
		_expect(state_before == var_to_bytes(state) and request_before == var_to_bytes(request)
			and definition_before == var_to_bytes(definition), label + ": complete inputs immutable/" + flag)
	_expect(var_to_bytes(results[0]) == var_to_bytes(results[1]), label + ": full typed outcomes/state/receipts/public query parity")
	var resolved: Dictionary = results[0].resolved
	if resolved.get("accepted") == true and (resolved.get("receipt", {}) as Dictionary).get("outcome_id") == "monster_card_resolved":
		_accepted_modes[str(request.monster_card_mode)] = true
		_expect(results[0].replay.get("idempotent_replay") == true
			and var_to_bytes(results[0].replay.state) == var_to_bytes(resolved.state),
			label + ": replay does not settle twice")
	return results[0]


func _batch_pair(state: Dictionary, requests: Array[Dictionary], definition: Dictionary, label: String) -> void:
	var state_before := var_to_bytes(state)
	var requests_before := var_to_bytes(requests)
	var definition_before := var_to_bytes(definition)
	var flag_outputs: Array[Array] = []
	for flag: String in ["0", "1"]:
		OS.set_environment(FLAG, flag)
		var legacy: Array[Dictionary] = []
		for request: Dictionary in requests:
			legacy.append(Core.prebind_card_mode(state, request, definition))
		var batch: Array[Dictionary] = Core.prebind_card_modes_same_call(state, requests, definition)
		_expect(batch.size() == requests.size(), label + ": exact unfiltered positions/" + flag)
		_expect(var_to_bytes(batch) == var_to_bytes(legacy), label + ": complete typed outputs/seals/order/" + flag)
		for index: int in range(batch.size()):
			if batch[index].get("accepted") != true:
				continue
			var old_resolved: Dictionary = Core.resolve_prebound_card(state, legacy[index].action)
			var new_resolved: Dictionary = Core.resolve_prebound_card(state, batch[index].action)
			_expect(var_to_bytes(old_resolved) == var_to_bytes(new_resolved), label + ": resolve state and receipt/" + flag)
			if new_resolved.get("accepted") == true and (new_resolved.get("receipt", {}) as Dictionary).get("outcome_id") == "monster_card_resolved":
				var old_replay: Dictionary = Core.resolve_prebound_card(old_resolved.state, legacy[index].action)
				var new_replay: Dictionary = Core.resolve_prebound_card(new_resolved.state, batch[index].action)
				_expect(new_replay.get("idempotent_replay") == true and var_to_bytes(old_replay) == var_to_bytes(new_replay) and var_to_bytes(new_replay.state) == var_to_bytes(new_resolved.state), label + ": exact-once replay/" + flag)
		_expect(state_before == var_to_bytes(state) and requests_before == var_to_bytes(requests) and definition_before == var_to_bytes(definition), label + ": all complete inputs immutable/" + flag)
		flag_outputs.append(batch)
		var successful: Array[Dictionary] = []
		for output: Dictionary in batch:
			if output.get("accepted") == true:
				successful.append(output)
		if successful.size() >= 2:
			var other_before := var_to_bytes(successful[1])
			(successful[0].action.definition_snapshot as Dictionary)["alias_probe"] = true
			_expect(var_to_bytes(successful[1]) == other_before and definition_before == var_to_bytes(definition) and state_before == var_to_bytes(state), label + ": output definition snapshots independent/" + flag)
	# Outputs contain only the identical test alias-probe above, never replayed.
	_expect(var_to_bytes(flag_outputs[0]) == var_to_bytes(flag_outputs[1]), label + ": bulk OFF/ON typed parity")


func _run() -> void:
	var previous := OS.get_environment(FLAG)
	var definition := _definition()
	var empty := Core.new_state(["player.alpha", "player.beta"])
	var states: Array[Dictionary] = [empty]
	for config in [[3, 100, "active", "player.alpha"], [3, 300, "active", "player.alpha"],
			[2, 0, "downed", "player.alpha"], [3, 100, "active", "player.beta"]]:
		var source := Core.build_source_snapshot(definition, "monster.alpha.source", config[3],
			"region.a", config[0], config[1], config[2], 2, "card.original")
		states.append(Core.new_state(["player.alpha", "player.beta"], {}, [source]))
	var poisoned := states[1].duplicate(true)
	(poisoned.sources as Dictionary)["monster.alpha.source"]["hp"] = 99
	states.append(poisoned)
	var invalid_type := states[1].duplicate(true)
	invalid_type["revision"] = float(invalid_type.revision)
	states.append(invalid_type)
	var metadata: Dictionary[String, Variant] = {}
	metadata.assign(states[1])
	states.append(metadata)
	var requests: Array[Dictionary] = [
		_request(Core.MODE_DEPLOY_NEW, 2),
		_request(Core.MODE_DEPLOY_NEW, 2, "monster.alpha.source"),
		_request(Core.MODE_REFRESH_EXISTING, 1, "monster.alpha.source"),
		_request(Core.MODE_UPGRADE_EXISTING, 4, "monster.alpha.source"),
		_request(Core.MODE_REPLACE_EXISTING, 2, "monster.alpha.source"),
		_request("UNKNOWN", 1), _request(Core.MODE_DEPLOY_NEW, 1.0),
		_request(Core.MODE_DEPLOY_NEW, "1"), _request(Core.MODE_REFRESH_EXISTING, 0, "missing.source"),
	]
	var batch_requests: Array[Dictionary] = requests.duplicate(true)
	batch_requests.insert(1, requests[2].duplicate(true))
	var typed_request: Dictionary[String, Variant] = {}
	typed_request.assign(requests[0])
	batch_requests.append(typed_request)
	for index: int in range(states.size()):
		_batch_pair(states[index], batch_requests, definition, "bulk-alpha/state%d" % index)
		_batch_pair(states[index], batch_requests, _definition("beta", "energy"), "bulk-beta/state%d" % index)
	_batch_pair(empty, [], definition, "empty-requests")
	for state in [poisoned, invalid_type]:
		for flag in ["0", "1"]:
			OS.set_environment(FLAG, flag)
			_expect(Core.prebind_card_mode(state, requests[0], definition).get("accepted") == false,
				"poisoned nested state or typed revision rejected/" + flag)
	for state_index in range(states.size()):
		for request_index in range(requests.size()):
			var selected_definition := _definition("beta", "energy") if requests[request_index].monster_card_mode == Core.MODE_REPLACE_EXISTING else definition
			_pair(states[state_index], requests[request_index], selected_definition,
				"state%d/request%d" % [state_index, request_index])
	# Real core transitions build a nonempty receipt/transition journal; no forged
	# state seals. This is a component exercise, not a gameplay or FPS claim.
	OS.set_environment(FLAG, "0")
	var journal_state := states[1].duplicate(true)
	for index in range(12):
		var request := _request(Core.MODE_REFRESH_EXISTING, 1, "monster.alpha.source")
		request.request_id = "request.history.%d" % index
		request.card_instance_id = "card.history.%d" % index
		var bound := Core.prebind_card_mode(journal_state, request, definition)
		if bound.get("accepted") != true:
			var damaged := Core.commit_combat_damage(journal_state, "damage.history.%d" % index,
				"monster.alpha.source", 2, 100)
			_expect(damaged.get("accepted") == true, "actual core journal damage")
			journal_state = damaged.get("state", {}) as Dictionary
			bound = Core.prebind_card_mode(journal_state, request, definition)
		var resolved := Core.resolve_prebound_card(journal_state, bound.get("action", {}) as Dictionary)
		_expect(resolved.get("accepted") == true and (resolved.get("receipt", {}) as Dictionary).get("outcome_id") == "monster_card_resolved", "actual core journal refresh")
		journal_state = resolved.get("state", {}) as Dictionary
	_pair(journal_state, _request(Core.MODE_REPLACE_EXISTING, 2, "monster.alpha.source"),
		_definition("beta", "energy"), "complete-history-state")
	_batch_pair(journal_state, batch_requests, _definition("beta", "energy"), "bulk-real-history")
	for round_index: int in range(3):
		OS.set_environment(FLAG, "1")
		var same_card_requests: Array[Dictionary] = []
		for region: int in range(16):
			var request := _request(Core.MODE_REPLACE_EXISTING, 2, "monster.alpha.source")
			request.target_region_id = "region.%d" % region
			same_card_requests.append(request)
		var same_definition: Dictionary = _definition("beta", "energy")
		var old_started: int = Time.get_ticks_usec()
		for request: Dictionary in same_card_requests:
			Core.prebind_card_mode(journal_state, request, same_definition)
		var old_time: int = Time.get_ticks_usec() - old_started
		var batch_started: int = Time.get_ticks_usec()
		var outputs: Array[Dictionary] = Core.prebind_card_modes_same_call(journal_state, same_card_requests, same_definition)
		var batch_time: int = Time.get_ticks_usec() - batch_started
		_expect(outputs.size() == 16, "component timed positions")
		_timings.append({"round": round_index, "component_only": true, "legacy_same_call_mode_on_usec": old_time, "batch_same_call_mode_on_usec": batch_time})
	for round_index in range(3):
		var row := {"round": round_index, "component_only": true}
		for flag in ["0", "1"]:
			OS.set_environment(FLAG, flag)
			var started := Time.get_ticks_usec()
			for region in range(16):
				var request := _request(Core.MODE_REPLACE_EXISTING, 2, "monster.alpha.source")
				request.target_region_id = "region.%d" % region
				var bound := Core.prebind_card_mode(journal_state, request, _definition("beta", "energy"))
				_expect(bound.get("accepted") == true, "timed real complete prebind")
			row["elapsed_usec_" + flag] = Time.get_ticks_usec() - started
		_timings.append(row)
	_expect(_accepted_modes.size() == 4, "all four original card modes have actual successful resolution")
	OS.set_environment(FLAG, previous)
	for failure in _failures:
		push_error("V076_MONSTER_SINGLE_CARD_BATCH_PAIR|FAIL|" + failure)
	print("V076_MONSTER_SINGLE_CARD_BATCH_PAIR|%s|checks=%d|failures=%d|component_timings=%s"
		% ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size(), JSON.stringify(_timings)])
	quit(0 if _failures.is_empty() else 1)

func _definition(
	family_id: String = "alpha",
	color_id: String = "life"
) -> Dictionary:
	return {
		"source_definition_id": "monster.%s.source" % family_id,
		"monster_family_id": family_id,
		"preferred_industry_color": color_id,
		"facility_type_preference": ["factory", "market", "warehouse"],
		"base_detection_range_hops": 2,
		"movement_profile": "ground_trample",
		"movement_budget_milli_arc_by_rank": [1000, 1200, 1400, 1600],
		"max_hp_by_rank": [100, 200, 300, 400],
		"armor_by_rank": [0, 1, 2, 3],
		"active_skill_definition_ids": [
			"skill.%s.1" % family_id,
			"skill.%s.2" % family_id,
			"skill.%s.3" % family_id,
			"skill.%s.4" % family_id,
		],
	}


