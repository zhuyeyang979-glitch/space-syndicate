extends SceneTree

# Under-60s targeted component contract. Formal Main/live Track reads are timed,
# and paired detached clones retain the actual V074 wrapper inheritance.
# NO live authority writes, kernel ticks, natural play, pixels or visual claim.
const MainScene := preload("res://scenes/main.tscn")
const Before := preload("res://tests/fixtures/v076_track_before_templates_wrapped.gd")
const Templates := preload("res://tests/fixtures/v076_track_templates_wrapped.gd")
const Fingerprint := preload("res://tests/fixtures/v076_track_fingerprint_wrapped.gd")
const EXPECTED_ACTUAL_SCRIPT := "res://scripts/v074/track/v074_shared_sushi_track_core.gd"
var _checks := 0
var _failures: Array[String] = []
var _observed: Array[Dictionary] = []
var _main: Node
var _deadline_usec := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_deadline_usec = Time.get_ticks_usec() + 55000000
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	var flow := _main.get_node_or_null("V075RuntimeComposition")
	_expect(flow != null and flow.has_method("_start_new_game"), "formal Main production Flow is available")
	if flow == null:
		await _finish()
		return
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	flow.connect("runtime_fault_presented", func(receipt: Dictionary) -> void: faults.append(receipt.duplicate(true)))
	var genesis_started := Time.get_ticks_usec()
	var started: Dictionary = flow.call("_start_new_game", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_observed.append({"section": "formal_main_genesis", "elapsed_usec": Time.get_ticks_usec() - genesis_started})
	_expect(bool(started.get("accepted", false)), "formal Main actual8p16 genesis is accepted")
	if not bool(started.get("accepted", false)):
		_observed.append({"start_failure": started})
		await _finish()
		return
	var owner := flow.get_node_or_null("V075RuntimeOwner")
	var actual: RefCounted = owner.get("_track_core") if owner != null else null
	_expect(actual != null, "actual Owner Track instance exists")
	if actual == null:
		await _finish()
		return
	var actual_script := actual.get_script() as Script
	_expect(actual_script != null and actual_script.resource_path == EXPECTED_ACTUAL_SCRIPT, "live actual Track is V074SharedSushiTrackCore, not a standalone base clone")
	var source_chain: Array[String] = []
	var cursor := actual_script
	while cursor != null:
		source_chain.append(cursor.resource_path)
		cursor = cursor.get_base_script()
	_expect(source_chain.size() == 2 and source_chain[1] == "res://scripts/v07_semantic/v07_unified_card_track_core.gd", "actual wrapper inherits the deployed Base Track exactly once")
	_observed.append({
		"section": "formal_track_source_chain", "scripts": source_chain,
		"wrapper_sha256": _file_sha(EXPECTED_ACTUAL_SCRIPT),
		"base_sha256": _file_sha("res://scripts/v07_semantic/v07_unified_card_track_core.gd"),
		"owner_sha256": _file_sha("res://scripts/v075_runtime/v075_runtime_owner.gd"),
	})
	var state := (actual.get("_state") as Dictionary).duplicate(true)
	var authority_bytes := var_to_bytes(actual.get("_state"))
	var players := state.get("roster_ids", []) as Array
	_expect(players.size() == 8 and int(started.get("region_count", -1)) == 16, "actual Main source has eight actors and sixteen regions")
	_expect(str(actual.call("acquisition_refill_mode_id")) == "shared_scroll_vacancy", "actual wrapper keeps bought holes instead of immediate replacement")
	var references: Array[RefCounted] = [Before.new(), Templates.new(), Fingerprint.new()]
	var names: Array[String] = ["before_templates_wrapped", "templates_wrapped", "fingerprint_wrapped"]
	for reference in references:
		reference.set("_state", state.duplicate(true))
		_expect(str(reference.call("acquisition_refill_mode_id")) == "shared_scroll_vacancy", "paired clone retains actual wrapper vacancy semantics")
	# Each fresh method remains an authority-validation boundary. Times are
	# measured independently; they are not subtracted to invent additive gains.
	_measure(actual, "actual_live", "validation_report_v1")
	for viewer in [str(players[0]), str(players[1])]:
		if not _within_budget():
			break
		var live: Dictionary = _measure(actual, "actual_live", "player_projection_v1", viewer)
		var baseline: Dictionary = {}
		for index in range(references.size()):
			var projection: Dictionary = _measure(references[index], names[index], "player_projection_v1", viewer)
			_expect(not projection.is_empty() and var_to_bytes(projection) == var_to_bytes(live), "actual Main full signed DTO matches wrapped variant " + names[index])
			if index == 0:
				baseline = projection
			_expect(var_to_bytes(projection) == var_to_bytes(baseline), "wrapped variants preserve full DTO field order and seals")
		var saved := var_to_bytes(live)
		live["viewer_actor_id"] = "modified.consumer"
		var own := (live.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
		if not own.is_empty():
			(own[0] as Dictionary)["instance_id"] = "modified.consumer"
		_expect(var_to_bytes(actual.get("_state")) == authority_bytes, "editing the actual returned nested DTO never aliases authority")
		_expect(var_to_bytes(actual.call("player_projection_v1", viewer)) == saved, "next fresh actual DTO remains unchanged after consumer edits")
	for index in range(references.size()):
		_measure(references[index], names[index], "validation_report_v1")
		_expect(references[index].call("validation_report_v1") == actual.call("validation_report_v1"), "wrapped and actual full report reasons remain identical")
	# Actual strict validation timing for real same-content authority facts.
	var readonly_sections := {
		"actual_state_error": _sample_actual_validation(actual, state),
		"actual_pure_gate": _sample_pure_gate(actual, state),
		"actual_state_lineage_payload_fingerprint": _sample_payload_fingerprint(actual, state),
	}
	_observed.append({"section": "actual_readonly_independent_sections", "samples_usec": readonly_sections, "additive": false})
	_corruption_and_fingerprint_contract(references, state, players)
	_expect(var_to_bytes(actual.get("_state")) == authority_bytes, "all probes leave actual Main Track authority bytes unchanged")
	_expect(int(flow.get_node("V076DeterministicKernel").call("current_tick")) == 0, "targeted read-only contract never advances the live Kernel")
	_expect(faults.is_empty(), "formal Main emits no runtime fault")
	for reference in references:
		reference.set("_state", {})
	_expect((actual.call("player_projection_v1", "unknown.viewer") as Dictionary).is_empty(), "unknown viewer still receives no projection")
	await _finish()

func _measure(core: RefCounted, label: String, method: String, viewer: String = "") -> Dictionary:
	var samples: Array[int] = []
	var result: Dictionary = {}
	for sample in range(3):
		if not _within_budget():
			break
		var started := Time.get_ticks_usec()
		result = core.call(method) if viewer.is_empty() else core.call(method, viewer)
		samples.append(Time.get_ticks_usec() - started)
	_observed.append({"section": label, "method": method, "viewer": viewer, "samples_usec": samples, "median_usec": _median(samples)})
	return result

func _sample_actual_validation(actual: RefCounted, state: Dictionary) -> Array[int]:
	var samples: Array[int] = []
	for sample in range(3):
		var started := Time.get_ticks_usec()
		var reason := str(actual.call("_state_error", state))
		samples.append(Time.get_ticks_usec() - started)
		_expect(reason.is_empty(), "actual strict same-content validation succeeds")
	return samples

func _sample_pure_gate(actual: RefCounted, state: Dictionary) -> Array[int]:
	var samples: Array[int] = []
	for sample in range(3):
		var started := Time.get_ticks_usec()
		var valid := bool(actual.call("is_pure_data", state))
		samples.append(Time.get_ticks_usec() - started)
		_expect(valid, "actual public pure-data predicate accepts real source")
	return samples

func _sample_payload_fingerprint(actual: RefCounted, state: Dictionary) -> Array[int]:
	var samples: Array[int] = []
	for sample in range(3):
		var started := Time.get_ticks_usec()
		var value := str(actual.call("_state_lineage_payload_fingerprint", state))
		samples.append(Time.get_ticks_usec() - started)
		_expect(value.length() == 64, "actual full lineage payload hash remains present")
	return samples

func _corruption_and_fingerprint_contract(references: Array[RefCounted], state: Dictionary, players: Array) -> void:
	var invalid_values: Array = [null, 1.5, StringName("not.string")]
	var unsupported_node := Node.new()
	invalid_values.append({"bad": unsupported_node})
	for value in invalid_values:
		for reference in references:
			_expect(str(reference.call("fingerprint", value)).is_empty(), "unsupported fingerprint value retains empty fallback")
	unsupported_node.free()
	var deep: Variant = "leaf"
	for unused in range(70):
		deep = [deep]
	var values: Array = [
		{"z": "中文\nquote\"slash\\", "a": [true, false, 9007199254740993]},
		{"remove": {"nested": [1, 2, 3]}, "keep": "原文"},
		deep,
	]
	for value in values:
		var original := var_to_bytes(value)
		var expected := str(references[0].call("fingerprint", value))
		for reference in references:
			_expect(str(reference.call("fingerprint", value)) == expected, "same-call optimization preserves exact public digest including bounded fallback")
		_expect(var_to_bytes(value) == original, "fingerprinting never mutates or aliases supplied nested data")
	var omitted := {"remove": {"nested": [1, 2]}, "keep": "原文"}
	var omitted_before := var_to_bytes(omitted)
	var expected_omitted := str(references[0].call("fingerprint", omitted, "remove"))
	for reference in references:
		_expect(str(reference.call("fingerprint", omitted, "remove")) == expected_omitted, "omitted-field digest remains byte-equivalent")
	_expect(var_to_bytes(omitted) == omitted_before, "omitted field is erased only in the detached local copy")
	var bad_states: Array[Dictionary] = []
	var bad_header := state.duplicate(true)
	bad_header["schema_version"] = -1
	bad_states.append(bad_header)
	var bad_item := state.duplicate(true)
	var bad_items := (bad_item.get("track_state", {}) as Dictionary).get("items", []) as Array
	if not bad_items.is_empty():
		(bad_items[0] as Dictionary)["segment_owner_id"] = "unknown.actor"
		bad_states.append(bad_item)
	var bad_lineage := state.duplicate(true)
	var history := bad_lineage.get("revision_lineage", []) as Array
	if not history.is_empty():
		(history[0] as Dictionary)["lineage_hash"] = "0".repeat(64)
		bad_states.append(bad_lineage)
	for bad in bad_states:
		if not _within_budget():
			break
		var expected_report: Dictionary = {}
		for index in range(references.size()):
			references[index].set("_state", bad.duplicate(true))
			var report: Dictionary = references[index].call("validation_report_v1")
			if index == 0:
				expected_report = report
			_expect(report == expected_report and not bool(report.get("valid", true)), "same-revision corruption preserves first reason and remains rejected")
			_expect((references[index].call("player_projection_v1", str(players[0])) as Dictionary).is_empty(), "invalid authority never publishes a viewer DTO")
			references[index].set("_state", state.duplicate(true))

func _file_sha(path: String) -> String:
	return FileAccess.get_sha256(path)

func _median(samples: Array[int]) -> int:
	if samples.is_empty():
		return -1
	var sorted := samples.duplicate()
	sorted.sort()
	return int(sorted[sorted.size() >> 1])

func _within_budget() -> bool:
	if Time.get_ticks_usec() <= _deadline_usec:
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
	print("V076_TRACK_FORMAL_READ_BOUNDARY|%s" % JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures,
		"observations": _observed, "natural_gameplay": false,
		"visual_acceptance": false, "performance_acceptance": false,
		"evidence_kind": "FORMAL_MAIN_ACTUAL_TRACK_AND_WRAPPED_PAIRED_COMPONENT",
	}))
	quit(0 if _failures.is_empty() else 1)
