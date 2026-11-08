extends SceneTree
# Actual Main source + unchanged original Facility/Public wrappers. Under 55s.
# No Kernel ticks, live commits, source/const mutations, pixels or play claim.
const MainScene := preload("res://scenes/main.tscn")
const Core := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Public := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Reference := preload("res://tests/fixtures/v076_facility_substate_read_reference.gd")
const PublicReference := preload("res://tests/fixtures/v076_facility_public_queue_reference.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
var _main: Node
var _checks := 0
var _failures: Array[String] = []
var _observed: Array[Dictionary] = []
var _deadline := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_deadline = Time.get_ticks_usec() + 55000000
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	var flow := _main.get_node_or_null("V075RuntimeComposition")
	_expect(flow != null, "formal Main Flow exists")
	if flow == null:
		await _finish()
		return
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	flow.connect("runtime_fault_presented", func(value: Dictionary) -> void: faults.append(value.duplicate(true)))
	var started: Dictionary = flow.call("_start_new_game", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "formal Main eight-player sixteen-region genesis accepted")
	if not bool(started.get("accepted", false)):
		_observed.append({"start_failure": started})
		await _finish()
		return
	var owner := flow.get_node_or_null("V075RuntimeOwner")
	var outer := (owner.get("_facility_state") as Dictionary).duplicate(true)
	var state := (outer.get("facility_substate", {}) as Dictionary).duplicate(true)
	var players := state.get("player_ids", []) as Array
	var actual_bytes := var_to_bytes(owner.get("_facility_state"))
	_expect(not state.is_empty() and players.size() == 8, "actual Main provides full mixed-batch/facility authority")
	_observed.append({
		"section": "actual_source", "facility_sha256": FileAccess.get_sha256("res://scripts/v074/facility/v074_facility_runtime_core.gd"),
		"public_sha256": FileAccess.get_sha256("res://scripts/v075/runtime/v075_public_action_batch_core.gd"),
		"owner_sha256": FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd"),
		"dbg_sha256": FileAccess.get_sha256("res://scripts/v07_semantic/v07_dbg_deck_core.gd"),
		"facility_bytes": var_to_bytes(state).size(), "outer_bytes": var_to_bytes(outer).size(),
		"facility_slot_count": (state.get("facility_slots", {}) as Dictionary).size(),
	})
	Core._facility_read_memo_clear()
	var before := Core._facility_read_memo_uncached_count
	var cold_start := Time.get_ticks_usec()
	var cold := Core.validation_report(state)
	_observed.append({"section": "actual_facility_report_cold", "elapsed_usec": Time.get_ticks_usec() - cold_start})
	_expect(cold == Reference.validation_report(state) and bool(cold.get("valid", false)), "actual complete cold verdict equals original")
	_expect(Core._facility_read_memo_uncached_count == before + 1, "cold invokes original whole validator")
	_measure("reference_facility_report", func() -> Dictionary: return Reference.validation_report(state))
	_measure("actual_facility_report_warm", func() -> Dictionary: return Core.validation_report(state))
	_expect(Core._facility_read_memo_hit_count >= 3, "actual facility substate achieves genuine complete-input hits")
	for viewer in [str(players[0]), str(players[1])]:
		if not _within_budget():
			break
		var old := _measure("reference_public_queue." + viewer, func() -> Dictionary: return PublicReference.player_queue_read_model(outer, viewer))
		var candidate_result := _measure("actual_public_queue." + viewer, func() -> Dictionary: return Public.player_queue_read_model(outer, viewer))
		_expect(var_to_bytes(old) == var_to_bytes(candidate_result) and not candidate_result.is_empty(), "unchanged public wrapper complete queue DTO byte-equivalent " + viewer)
		var projection := Core.player_projection(state, viewer)
		_expect(var_to_bytes(projection) == var_to_bytes(Reference.player_projection(state, viewer)), "full original facility private projection preserved")
		var snapshot := var_to_bytes(projection)
		projection["viewer_id"] = "consumer.changed"
		var public_slots := projection.get("public_facility_slots", []) as Array
		if not public_slots.is_empty():
			(public_slots[0] as Dictionary)["owner_id"] = "consumer.changed"
		_expect(var_to_bytes(Core.player_projection(state, viewer)) == snapshot, "returned full DTO remains freshly detached")
	var public_rows := owner.call("_public_facility_slots") as Array
	_observed.append({"section": "actual_public_facility_rows", "count": public_rows.size(), "elapsed_alone": "not_a_facility_report"})
	_corruption_and_typed_contract(state, outer, str(players[0]))
	_live_warehouse_catalog_contract(state, str(players[0]))
	_expect(Core.player_projection(state, "unknown.viewer").is_empty(), "unknown viewer has no private DTO")
	_expect(Public.player_queue_read_model(outer, "unknown.viewer").is_empty(), "unknown viewer has no public queue capability")
	_expect(var_to_bytes(owner.get("_facility_state")) == actual_bytes, "all probes leave actual full authority unchanged")
	_expect(int(flow.get_node("V076DeterministicKernel").call("current_tick")) == 0, "no Kernel tick or live decision committed")
	_expect(faults.is_empty(), "actual Main produced no runtime fault")
	_observed.append({"section": "memo_counts", "hits": Core._facility_read_memo_hit_count, "uncached": Core._facility_read_memo_uncached_count, "fallback": Core._facility_read_memo_fallback_count})
	await _finish()

func _measure(label: String, operation: Callable) -> Dictionary:
	var samples: Array[int] = []
	var result: Dictionary = {}
	for unused in range(3):
		if not _within_budget():
			break
		var started := Time.get_ticks_usec()
		result = operation.call()
		samples.append(Time.get_ticks_usec() - started)
	var sorted := samples.duplicate()
	sorted.sort()
	_observed.append({"section": label, "samples_usec": samples, "median_usec": int(sorted[sorted.size() >> 1]) if not sorted.is_empty() else -1})
	return result

func _corruption_and_typed_contract(state: Dictionary, outer: Dictionary, viewer: String) -> void:
	var bads: Array[Dictionary] = []
	var bad_header := state.duplicate(true)
	bad_header["schema_version"] = -1
	bads.append(bad_header)
	var bad_slot := state.duplicate(true)
	var slots := bad_slot["facility_slots"] as Dictionary
	var first_id: String = str(slots.keys()[0])
	(slots[first_id] as Dictionary)["region_revision"] = -1
	bads.append(bad_slot)
	var bad_seal := state.duplicate(true)
	bad_seal["state_fingerprint"] = "0".repeat(64)
	bads.append(bad_seal)
	for bad in bads:
		var hit := Core._facility_read_memo_hit_count
		_expect(Core.validation_report(bad) == Reference.validation_report(bad), "same-revision corruption preserves exact original first reason")
		_expect(not bool(Core.validation_report(bad).get("valid", true)) and Core._facility_read_memo_hit_count == hit, "corrupt input cannot hit a valid slot")
		_expect(Core.player_projection(bad, viewer).is_empty(), "corrupt full authority never publishes private DTO")
	var changed := state.duplicate(true)
	var changed_slots := changed["facility_slots"] as Dictionary
	(changed_slots[first_id] as Dictionary)["slot_generation"] = int((changed_slots[first_id] as Dictionary)["slot_generation"]) + 1
	changed.erase("state_fingerprint")
	changed = Reference._seal(changed, "state_fingerprint")
	Core.validation_report(state)
	var count := Core._facility_read_memo_uncached_count
	_expect(Core.validation_report(changed) == Reference.validation_report(changed) and bool(Core.validation_report(changed).get("valid", false)), "component-only changed complete slot facts remain exact valid")
	_expect(Core._facility_read_memo_uncached_count == count + 1, "valid facts changed at same revision cannot reuse old verdict")
	var typed := state.duplicate(true)
	var typed_ids: Array[String] = []
	typed_ids.assign(state["player_ids"] as Array)
	var untyped := state.duplicate(true)
	var raw_ids: Array = []
	raw_ids.assign(state["player_ids"] as Array)
	typed["player_ids"] = typed_ids
	untyped["player_ids"] = raw_ids
	Core._facility_read_memo_clear()
	Core.validation_report(untyped)
	count = Core._facility_read_memo_uncached_count
	_expect(Core.validation_report(typed) == Reference.validation_report(typed), "typed container preserves original semantic verdict")
	_expect(var_to_bytes(typed) != var_to_bytes(untyped) and Core._facility_read_memo_uncached_count == count + 1, "native witness distinguishes typed String metadata")
	var unsupported := state.duplicate(true)
	var empty_nodes: Array[Node] = []
	var queues := unsupported["player_local_queues"] as Dictionary
	queues[viewer] = empty_nodes
	var hit := Core._facility_read_memo_hit_count
	var fallback := Core._facility_read_memo_fallback_count
	_expect(Core.validation_report(unsupported) == Reference.validation_report(unsupported), "unsupported empty typed Object metadata retains original fallback, even if original accepts it")
	_expect(Core._facility_read_memo_hit_count == hit and Core._facility_read_memo_fallback_count == fallback + 1, "unsupported metadata never serialized as a trusted native witness")
	var bad_outer := outer.duplicate(true)
	bad_outer["resolution_cursor"] = int(outer.get("resolution_cursor", 0)) + 1
	_expect(Public.player_queue_read_model(bad_outer, viewer).is_empty(), "unchanged Public outer report still rejects corrupted batch ledger")
	Core.validation_report(state)
	var saved := Core._facility_read_memo_input_witness.duplicate()
	var poison := saved.duplicate()
	if not poison.is_empty():
		poison[0] = int(poison[0]) ^ 1
	Core._facility_read_memo_input_witness = poison
	count = Core._facility_read_memo_uncached_count
	_expect(Core.validation_report(state) == Reference.validation_report(state) and Core._facility_read_memo_uncached_count == count + 1, "independent native witness damage forces original validator")

func _live_warehouse_catalog_contract(state: Dictionary, viewer: String) -> void:
	# Explicit detached component fixture, never an injected Main game state.
	var fixture := state.duplicate(true)
	var slots := fixture["facility_slots"] as Dictionary
	var selected: Dictionary = {}
	for row in slots.values():
		if (row as Dictionary).get("facility_type") == "warehouse":
			selected = row as Dictionary
			break
	_expect(not selected.is_empty(), "actual map has a registered warehouse slot for detached component")
	if selected.is_empty():
		return
	var occupied := Reference.build_occupied_slot(str(selected["region_id"]), int(selected["region_revision"]), "warehouse", str(selected["industry_id"]), int(selected["slot_generation"]), "facility.component.warehouse", 1, viewer, 1, 0, 0, "dark")
	_expect(not occupied.is_empty(), "existing native builder creates a closed warehouse fixture")
	slots[str(occupied.get("slot_id", ""))] = occupied
	fixture.erase("state_fingerprint")
	fixture = Reference._seal(fixture, "state_fingerprint")
	Core._facility_read_memo_clear()
	_expect(Core.validation_report(fixture) == Reference.validation_report(fixture) and bool(Core.validation_report(fixture).get("valid", false)), "native closed warehouse fixture validates")
	Core.validation_report(fixture)
	var cache_before := Warehouse._catalog_cache.duplicate(true)
	var cache_bytes := var_to_bytes(Warehouse._catalog_cache)
	var profile := ((Warehouse._catalog_cache["rank_profiles"] as Dictionary)["1"] as Dictionary)
	profile["capacity"] = int(profile["capacity"]) + 1
	var changed := var_to_bytes(Warehouse._catalog_cache) != cache_bytes
	var count := Core._facility_read_memo_uncached_count
	var old := Reference.validation_report(fixture)
	var candidate_result := Core.validation_report(fixture)
	Warehouse._catalog_cache = cache_before.duplicate(true)
	_expect(changed, "real mutable Warehouse catalog data actually changed, no constant-fold surrogate")
	_expect(candidate_result == old and not bool(candidate_result.get("valid", true)) and Core._facility_read_memo_uncached_count == count + 1, "changed current warehouse policy cannot reuse cached valid verdict")
	_expect(var_to_bytes(Warehouse._catalog_cache) == cache_bytes and bool(Core.validation_report(fixture).get("valid", false)), "live catalog restored exactly and usable")
	var unknown := Node.new()
	profile = ((Warehouse._catalog_cache["rank_profiles"] as Dictionary)["1"] as Dictionary)
	profile["capacity"] = unknown
	var hit := Core._facility_read_memo_hit_count
	old = Reference.validation_report(fixture)
	candidate_result = Core.validation_report(fixture)
	Warehouse._catalog_cache = cache_before.duplicate(true)
	unknown.free()
	_expect(candidate_result == old and not bool(candidate_result.get("valid", true)) and Core._facility_read_memo_hit_count == hit, "unknown mutable catalog type falls back before native serialization")
	_expect(var_to_bytes(Warehouse._catalog_cache) == cache_bytes, "unknown catalog probe restores actual policy exactly")

func _within_budget() -> bool:
	if Time.get_ticks_usec() <= _deadline:
		return true
	if not _failures.has("component wall budget exceeded"):
		_failures.append("component wall budget exceeded")
	return false

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _finish() -> void:
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused in range(4):
		await process_frame
	print("V076_FACILITY_EXACT_SUBSTATE_READ_MEMO|%s" % JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks,
		"failures": _failures, "observations": _observed, "natural_gameplay": false,
		"visual_acceptance": false, "performance_acceptance": false,
		"evidence_kind": "FORMAL_MAIN_ACTUAL_FACILITY_AND_UNCHANGED_PUBLIC_QUEUE_PAIRED_COMPONENT",
	}))
	quit(0 if _failures.is_empty() else 1)
