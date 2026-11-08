extends SceneTree
# Component proof only. Uses the actual8p16 production genesis as its source,
# but no natural UI inputs/visual acceptance or whole-combat gain is claimed.
const Original := preload("res://tests/fixtures/v07_track_local_spawn_reference.gd")
const Candidate := preload("res://tests/fixtures/v07_track_local_spawn_candidate.gd")
const OriginalProbe := preload("res://tests/fixtures/v07_track_local_spawn_reference_instrumented.gd")
const CandidateProbe := preload("res://tests/fixtures/v07_track_local_spawn_candidate_instrumented.gd")
const Registry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const Composition := preload("res://scenes/runtime/V075RuntimeComposition.tscn")

var checks := 0
var failures: Array[String] = []
var observations: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var flow := Composition.instantiate()
	root.add_child(flow)
	await process_frame
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	flow.runtime_fault_presented.connect(func(receipt: Dictionary): faults.append(receipt))
	var started := flow.call("_start_new_game", {"player_count": 8, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED"}) as Dictionary
	_expect(bool(started.get("accepted", false)), "formal actual8p16 genesis accepted")
	if not bool(started.get("accepted", false)):
		observations.append({"start_failure": started})
		_finish(flow)
		return
	var owner := flow.get_node("V075RuntimeOwner")
	var actual_track := owner.get("_track_core") as RefCounted
	var actual_state := (actual_track.get("_state") as Dictionary).duplicate(true)
	var players := actual_state.get("roster_ids", []) as Array
	_expect(players.size() == 8 and int(started.get("region_count", -1)) == 16,
		"fixture is actual eight-player/sixteen-region production setup")
	_expect((actual_state.get("normal_supply_state", {}) as Dictionary).get("templates", []) == Registry.track_spawn_definition_ids()
		or _counts((actual_state.get("normal_supply_state", {}) as Dictionary).get("templates", []) as Array) == _counts(Registry.track_spawn_definition_ids()),
		"actual Track uses current weighted240-entry V075 supply catalog")
	_expect(Registry.track_spawn_definition_ids().size() == 240, "real catalog contains240 weighted supply entries")
	var old: RefCounted = Original.new()
	var candidate: RefCounted = Candidate.new()
	# Detached standalone comparison clones. The live production Track, Kernel
	# and economy are never injected or mutated by these fixture comparisons.
	old.set("_state", actual_state.duplicate(true))
	candidate.set("_state", actual_state.duplicate(true))
	_pair_state(old, candidate, "actual.genesis", players)
	_probe_calls(actual_state, "actual.genesis")
	_bad_state_parity(actual_state, players)
	for index in range(3):
		var old_intent := old.call("build_intent_v1", "intent.spawn.read.advance.%d" % index,
			"system", Original.ACTION_ADVANCE_TRACK, {"steps": 1}) as Dictionary
		var new_intent := candidate.call("build_intent_v1", "intent.spawn.read.advance.%d" % index,
			"system", Candidate.ACTION_ADVANCE_TRACK, {"steps": 1}) as Dictionary
		_expect(var_to_bytes(old_intent) == var_to_bytes(new_intent), "mutation%d exact intent/source identity" % index)
		var old_result := old.call("apply_intent_v1", old_intent) as Dictionary
		var new_result := candidate.call("apply_intent_v1", new_intent) as Dictionary
		_expect(bool(old_result.get("accepted", false)) and var_to_bytes(old_result) == var_to_bytes(new_result), "mutation%d exact legal result/RNG/receipt" % index)
		_pair_state(old, candidate, "advance.%d" % index, players)
		_probe_calls(old.get("_state") as Dictionary, "advance.%d" % index)
	_expect(var_to_bytes(actual_track.get("_state")) == var_to_bytes(actual_state), "all component comparisons leave live production Track authority unchanged")
	_expect(int(flow.get_node("V076DeterministicKernel").call("current_tick")) == 0, "component never advances/injects the actual production Kernel")
	_expect(faults.is_empty(), "actual genesis emits no runtime fault")
	_finish(flow)


func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)


func _counts(values: Array) -> Dictionary:
	var result := {}
	for value in values:
		result[value] = int(result.get(value, 0)) + 1
	return result


func _median(values: Array) -> int:
	var sorted := values.duplicate()
	sorted.sort()
	return int(sorted[sorted.size() >> 1])


func _pair_state(old: RefCounted, candidate: RefCounted, label: String, players: Array) -> void:
	var before_old := var_to_bytes(old.get("_state"))
	var before_candidate := var_to_bytes(candidate.get("_state"))
	_expect(before_old == before_candidate, label + " whole authority state bytes identical")
	_expect(old.call("validation_report_v1") == candidate.call("validation_report_v1"), label + " complete authority validation report identical")
	_expect(var_to_bytes(old.call("core_authority_v1")) == var_to_bytes(candidate.call("core_authority_v1")), label + " complete sealed core authority identical")
	for viewer in [str(players[0]), str(players[1])]:
		var old_times: Array = []
		var new_times: Array = []
		var old_projection: Dictionary = {}
		var projection: Dictionary = {}
		# Pair samples in alternating order to avoid always warming the same side.
		for sample in range(3):
			if sample % 2 == 0:
				var began := Time.get_ticks_usec()
				old_projection = old.call("player_projection_v1", viewer) as Dictionary
				old_times.append(Time.get_ticks_usec() - began)
				began = Time.get_ticks_usec()
				projection = candidate.call("player_projection_v1", viewer) as Dictionary
				new_times.append(Time.get_ticks_usec() - began)
			else:
				var began := Time.get_ticks_usec()
				projection = candidate.call("player_projection_v1", viewer) as Dictionary
				new_times.append(Time.get_ticks_usec() - began)
				began = Time.get_ticks_usec()
				old_projection = old.call("player_projection_v1", viewer) as Dictionary
				old_times.append(Time.get_ticks_usec() - began)
			_expect(not old_projection.is_empty() and var_to_bytes(old_projection) == var_to_bytes(projection), label + " viewer exact same DTO/field order/seals sample%d" % sample)
		_expect(var_to_bytes(old.call("ai_observation_v1", viewer)) == var_to_bytes(candidate.call("ai_observation_v1", viewer)), label + " AI visibility/identity DTO identical")
		var allowed := {}
		for item_variant in (candidate.get("_state") as Dictionary).get("track_state", {}).get("items", []) as Array:
			var item := item_variant as Dictionary
			if item.get("segment_owner_id") == viewer:
				allowed[item.get("instance_id")] = true
		var own_items := (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
		for row_variant in own_items:
			_expect(allowed.has((row_variant as Dictionary).get("instance_id")), label + " no enemy segment identity escapes viewer filtering")
		var original_projection_bytes := var_to_bytes(projection)
		# Edit the actual outward DTO, including its nested row, without making
		# another deep copy. This checks the API boundary rather than duplicate().
		var caller_copy := projection
		caller_copy["viewer_actor_id"] = "caller.changed"
		if not ((caller_copy.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array).is_empty():
			(((caller_copy["viewer_private_facts"] as Dictionary)["own_segment_items"] as Array)[0] as Dictionary)["instance_id"] = "caller.changed"
		_expect(var_to_bytes(projection) != original_projection_bytes, label + " test actually edits the returned DTO")
		_expect(var_to_bytes(candidate.get("_state")) == before_candidate, label + " outward edit cannot mutate authority")
		_expect(var_to_bytes(candidate.call("player_projection_v1", viewer)) == original_projection_bytes, label + " next fresh read unaffected by direct caller edit")
		observations.append({"section": label, "viewer": viewer, "old_projection_usec": old_times,
			"candidate_projection_usec": new_times, "old_median_usec": _median(old_times),
			"candidate_median_usec": _median(new_times), "component_only": true})
	_expect((old.call("player_projection_v1", "player.unknown") as Dictionary).is_empty() and (candidate.call("player_projection_v1", "player.unknown") as Dictionary).is_empty(), label + " unknown viewer rejected")
	_expect(var_to_bytes(old.get("_state")) == before_old and var_to_bytes(candidate.get("_state")) == before_candidate, label + " fresh reads preserve all authority/RNG/revision state")


func _probe_calls(state: Dictionary, label: String) -> void:
	var old: RefCounted = OriginalProbe.new()
	var candidate: RefCounted = CandidateProbe.new()
	old.set("_state", state.duplicate(true))
	candidate.set("_state", state.duplicate(true))
	var normal_count := 0
	for item_variant in (state.get("track_state", {}) as Dictionary).get("items", []) as Array:
		if (item_variant as Dictionary).get("card_kind") == "normal_card":
			normal_count += 1
	var old_began := Time.get_ticks_usec()
	var old_reason := str(old.call("_state_error", state))
	var old_full_usec := Time.get_ticks_usec() - old_began
	var new_began := Time.get_ticks_usec()
	var new_reason := str(candidate.call("_state_error", state))
	var new_full_usec := Time.get_ticks_usec() - new_began
	_expect(old_reason.is_empty() and new_reason == old_reason, label + " instrumented full report still valid/identical")
	_expect(int(old.get("_spawn_read_probe_count")) == normal_count + 1, label + " actual baseline calls real catalog once per normal item plus canonical templates")
	_expect(int(candidate.get("_spawn_read_probe_count")) == 1, label + " actual candidate calls real catalog exactly once per complete validation")
	observations.append({"section": label + ".catalog_calls", "normal_item_count": normal_count,
		"template_count": Registry.track_spawn_definition_ids().size(),
		"old_calls": old.get("_spawn_read_probe_count"), "candidate_calls": candidate.get("_spawn_read_probe_count"),
		"old_catalog_usec": old.get("_spawn_read_probe_total_usec"),
		"candidate_catalog_usec": candidate.get("_spawn_read_probe_total_usec"),
		"old_complete_report_usec": old_full_usec, "candidate_complete_report_usec": new_full_usec})


func _bad_state_parity(state: Dictionary, players: Array) -> void:
	var cases: Array = []
	var bad := state.duplicate(true)
	bad["revision"] = "same.revision.invalid.type"
	cases.append({"label": "outer_revision_type", "state": bad, "early": true})
	bad = state.duplicate(true)
	bad.erase("track_state")
	cases.append({"label": "missing_required_root", "state": bad, "early": true})
	bad = state.duplicate(true)
	(bad["track_state"] as Dictionary)["capacity"] = 81
	cases.append({"label": "capacity_same_outer_revision", "state": bad, "early": true})
	bad = state.duplicate(true)
	((bad["track_state"] as Dictionary)["items"] as Array)[0] = "invalid.item"
	cases.append({"label": "item_shape", "state": bad, "early": false})
	bad = state.duplicate(true)
	for item_variant in ((bad["track_state"] as Dictionary)["items"] as Array):
		var item := item_variant as Dictionary
		if item.get("card_kind") == "normal_card":
			item["card_definition_id"] = "facility.not_supported.life.rank_1"
			break
	cases.append({"label": "normal_definition_invalid", "state": bad, "early": false})
	bad = state.duplicate(true)
	((bad["normal_supply_state"] as Dictionary)["templates"] as Array).clear()
	cases.append({"label": "empty_normal_templates", "state": bad, "early": false})
	bad = state.duplicate(true)
	((bad["normal_supply_state"] as Dictionary)["bag"] as Array)[0] = "facility.not_supported.life.rank_1"
	cases.append({"label": "normal_supply_permutation", "state": bad, "early": false})
	bad = state.duplicate(true)
	var color_bag := ((bad["color_cycle_state"] as Dictionary)["color_supply_state"] as Dictionary)["bag"] as Array
	color_bag[0] = "not_a_color"
	cases.append({"label": "color_supply_after_normal_templates", "state": bad, "early": false})
	bad = state.duplicate(true)
	(bad["projection_revisions"] as Dictionary)[str(players[0])] = 0
	cases.append({"label": "viewer_revision_late", "state": bad, "early": false})
	for row_variant in cases:
		var row := row_variant as Dictionary
		var damaged := row["state"] as Dictionary
		var before := var_to_bytes(damaged)
		var old: RefCounted = OriginalProbe.new()
		var candidate: RefCounted = CandidateProbe.new()
		old.set("_state", damaged.duplicate(true))
		candidate.set("_state", damaged.duplicate(true))
		var old_reason := str(old.call("_state_error", damaged))
		var new_reason := str(candidate.call("_state_error", damaged))
		_expect(not old_reason.is_empty() and old_reason == new_reason, str(row["label"]) + " original exact first-error reason preserved")
		_expect(old.call("validation_report_v1") == candidate.call("validation_report_v1"), str(row["label"]) + " original complete rejection report preserved")
		_expect((old.call("player_projection_v1", str(players[0])) as Dictionary).is_empty() and (candidate.call("player_projection_v1", str(players[0])) as Dictionary).is_empty(), str(row["label"]) + " corrupted same-revision authority cannot produce viewer DTO")
		_expect(var_to_bytes(damaged) == before, str(row["label"]) + " invalid input remains detached/unchanged")
		if bool(row["early"]):
			_expect(int(old.get("_spawn_read_probe_count")) == 0 and int(candidate.get("_spawn_read_probe_count")) == 0, str(row["label"]) + " early invalid input never calls catalog API")


func _finish(flow: Node) -> void:
	flow.queue_free()
	print("V076_TRACK_LOCAL_SPAWN_TEMPLATE_TEST|status=%s|passed=%d|total=%d|failures=%s|natural_gameplay=false|fluidity_proven=false" % [
		"PASS" if failures.is_empty() else "FAIL", checks - failures.size(), checks, JSON.stringify(failures)])
	print("V076_TRACK_LOCAL_SPAWN_TEMPLATE_COST|" + JSON.stringify(observations))
	quit(0 if failures.is_empty() else 1)
