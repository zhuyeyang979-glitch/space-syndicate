extends SceneTree

# Bounded component: formal Main production Track plus its actual wrapper.
# No ticks, authority commits, input automation, pixels or natural-gameplay claim.
const MainScene := preload("res://scenes/main.tscn")
const Reference := preload("res://tests/fixtures/v076_track_validation_reference_wrapped.gd")
const Memo := preload("res://tests/fixtures/v076_track_validation_memo_wrapped.gd")
const MemoBase := preload("res://tests/fixtures/v076_track_validation_memo_base.gd")
const Definitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const EXPECTED_WRAPPER := "res://scripts/v074/track/v074_shared_sushi_track_core.gd"
var _main: Node
var _deadline_usec := 0
var _checks := 0
var _failures: Array[String] = []
var _observed: Array[Dictionary] = []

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
	_expect(flow != null and flow.has_method("_start_new_game"), "formal Main production Flow exists")
	if flow == null:
		await _finish()
		return
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	flow.connect("runtime_fault_presented", func(receipt: Dictionary) -> void: faults.append(receipt.duplicate(true)))
	var start_usec := Time.get_ticks_usec()
	var started: Dictionary = flow.call("_start_new_game", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_observed.append({"section": "formal_main_genesis", "elapsed_usec": Time.get_ticks_usec() - start_usec})
	_expect(bool(started.get("accepted", false)), "actual Main eight-player sixteen-region genesis accepted")
	if not bool(started.get("accepted", false)):
		_observed.append({"start_failure": started})
		await _finish()
		return
	var owner := flow.get_node_or_null("V075RuntimeOwner")
	var actual: RefCounted = owner.get("_track_core") if owner != null else null
	_expect(actual != null and actual.has_method("_state_error_memo_clear"), "actual Main deployed Track has this candidate")
	if actual == null or not actual.has_method("_state_error_memo_clear"):
		await _finish()
		return
	var chain: Array[String] = []
	var cursor := actual.get_script() as Script
	while cursor != null:
		chain.append(cursor.resource_path)
		cursor = cursor.get_base_script()
	_expect(chain == [EXPECTED_WRAPPER, "res://scripts/v07_semantic/v07_unified_card_track_core.gd"], "formal Track uses the real V074 wrapper and Base, not standalone clone")
	_observed.append({
		"section": "formal_actual_source_chain", "scripts": chain,
		"wrapper_sha256": FileAccess.get_sha256(EXPECTED_WRAPPER),
		"base_sha256": FileAccess.get_sha256("res://scripts/v07_semantic/v07_unified_card_track_core.gd"),
		"owner_sha256": FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd"),
		"native_dbg_sha256": FileAccess.get_sha256("res://scripts/v07_semantic/v07_dbg_deck_core.gd"),
	})
	var state := (actual.get("_state") as Dictionary).duplicate(true)
	var authority_before := var_to_bytes(actual.get("_state"))
	var players := state.get("roster_ids", []) as Array
	_expect(players.size() == 8, "actual authority has eight actors")
	var reference: RefCounted = Reference.new()
	var memo: RefCounted = Memo.new()
	reference.set("_state", state.duplicate(true))
	memo.set("_state", state.duplicate(true))
	_expect(str(actual.call("acquisition_refill_mode_id")) == "shared_scroll_vacancy" and str(memo.call("acquisition_refill_mode_id")) == "shared_scroll_vacancy", "actual and paired wrapper preserve supply holes")
	# Cold and warm calls are reported separately; full fresh DTOs are still built.
	var actual_report := _cold_measure(actual, "actual_report_cold", "validation_report_v1")
	var expected_report: Dictionary = reference.call("validation_report_v1")
	_expect(var_to_bytes(actual_report) == var_to_bytes(expected_report) and bool(actual_report.get("valid", false)), "actual cold complete report equals original valid report")
	_measure(actual, "actual_report_warm", "validation_report_v1")
	_measure(reference, "reference_report_full", "validation_report_v1")
	var memo_report := _cold_measure(memo, "paired_memo_report_cold", "validation_report_v1")
	_expect(var_to_bytes(memo_report) == var_to_bytes(expected_report), "paired candidate full report byte-equivalent")
	_measure(memo, "paired_memo_report_warm", "validation_report_v1")
	_expect(int(actual.get("_state_error_memo_hit_count")) >= 3 and int(memo.get("_state_error_memo_hit_count")) >= 3, "both actual Main and wrapped candidate have genuine full-input hits")
	for viewer in [str(players[0]), str(players[1])]:
		if not _within_budget():
			break
		var prior: Dictionary = _measure(reference, "reference_projection_full", "player_projection_v1", viewer)
		var current: Dictionary = _measure(memo, "paired_projection_warm", "player_projection_v1", viewer)
		var live: Dictionary = _measure(actual, "actual_projection_warm", "player_projection_v1", viewer)
		_expect(var_to_bytes(current) == var_to_bytes(prior) and var_to_bytes(live) == var_to_bytes(prior), "complete signed viewer DTO identical for owner " + viewer)
		var saved := var_to_bytes(live)
		live["viewer_actor_id"] = "consumer.changed"
		var own := (live.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
		if not own.is_empty():
			(own[0] as Dictionary)["instance_id"] = "consumer.changed"
		_expect(var_to_bytes(actual.get("_state")) == authority_before, "nested DTO mutation cannot alter live authority")
		_expect(var_to_bytes(actual.call("player_projection_v1", viewer)) == saved, "warm validation does not cache or alias returned DTO")
	_corruptions(reference, memo, state, str(players[0]))
	_typed_witness(reference, memo, state)
	_context_and_witness(memo, state)
	_gate_contract(memo)
	_expect((actual.call("player_projection_v1", "unknown.viewer") as Dictionary).is_empty(), "unknown viewer still receives no private projection")
	_expect(var_to_bytes(actual.get("_state")) == authority_before, "all component probes preserve actual complete authority bytes")
	_expect(int(flow.get_node("V076DeterministicKernel").call("current_tick")) == 0, "component never advances a Kernel tick")
	_expect(faults.is_empty(), "formal Main has no runtime faults")
	_observed.append({"section": "actual_memo_counts", "hits": actual.get("_state_error_memo_hit_count"), "uncached": actual.get("_state_error_memo_uncached_count"), "fallback": actual.get("_state_error_memo_fallback_count")})
	reference.set("_state", {})
	memo.set("_state", {})
	await _finish()

func _cold_measure(core: RefCounted, label: String, method: String) -> Dictionary:
	core.call("_state_error_memo_clear")
	var count := int(core.get("_state_error_memo_uncached_count"))
	var start := Time.get_ticks_usec()
	var result: Dictionary = core.call(method)
	_observed.append({"section": label, "method": method, "elapsed_usec": Time.get_ticks_usec() - start})
	_expect(int(core.get("_state_error_memo_uncached_count")) == count + 1, label + " runs original complete validator once")
	return result

func _measure(core: RefCounted, label: String, method: String, viewer: String = "") -> Dictionary:
	var samples: Array[int] = []
	var result: Dictionary = {}
	for sample in range(3):
		if not _within_budget():
			break
		var start := Time.get_ticks_usec()
		result = core.call(method) if viewer.is_empty() else core.call(method, viewer)
		samples.append(Time.get_ticks_usec() - start)
	var sorted := samples.duplicate()
	sorted.sort()
	_observed.append({"section": label, "method": method, "viewer": viewer, "samples_usec": samples, "median_usec": int(sorted[sorted.size() >> 1]) if not sorted.is_empty() else -1})
	return result

func _corruptions(reference: RefCounted, memo: RefCounted, state: Dictionary, viewer: String) -> void:
	var bad_states: Array[Dictionary] = []
	var header := state.duplicate(true)
	header["schema_version"] = -1
	bad_states.append(header)
	var target := state.duplicate(true)
	var items := (target.get("track_state", {}) as Dictionary).get("items", []) as Array
	if not items.is_empty():
		(items[0] as Dictionary)["segment_owner_id"] = "unknown.actor"
		bad_states.append(target)
	var lineage := state.duplicate(true)
	var history := lineage.get("revision_lineage", []) as Array
	if not history.is_empty():
		(history[0] as Dictionary)["lineage_hash"] = "0".repeat(64)
		bad_states.append(lineage)
	var nul := state.duplicate(true)
	nul["ruleset_id"] = "invalid" + String.chr(0)
	bad_states.append(nul)
	var typed_object := state.duplicate(true)
	var empty_nodes: Array[Node] = []
	typed_object["revision_lineage"] = empty_nodes
	bad_states.append(typed_object)
	for bad in bad_states:
		if not _within_budget():
			break
		reference.set("_state", bad.duplicate(true))
		memo.set("_state", bad.duplicate(true))
		var hit := int(memo.get("_state_error_memo_hit_count"))
		var old: Dictionary = reference.call("validation_report_v1")
		var current: Dictionary = memo.call("validation_report_v1")
		_expect(var_to_bytes(old) == var_to_bytes(current) and not bool(current.get("valid", true)), "same-revision corrupt input retains complete original first rejection")
		_expect(int(memo.get("_state_error_memo_hit_count")) == hit, "corrupt or unsupported input cannot reuse valid memo")
		_expect((memo.call("player_projection_v1", viewer) as Dictionary).is_empty(), "invalid input cannot publish private DTO")
		reference.set("_state", state.duplicate(true))
		memo.set("_state", state.duplicate(true))

func _typed_witness(reference: RefCounted, memo: RefCounted, state: Dictionary) -> void:
	var typed_players: Array[String] = []
	typed_players.assign(state["roster_ids"] as Array)
	var untyped_players: Array = []
	untyped_players.assign(state["roster_ids"] as Array)
	var typed := state.duplicate(true)
	var untyped := state.duplicate(true)
	typed["roster_ids"] = typed_players
	untyped["roster_ids"] = untyped_players
	memo.call("_state_error_memo_clear")
	memo.set("_state", untyped)
	reference.set("_state", untyped.duplicate(true))
	_expect(memo.call("validation_report_v1") == reference.call("validation_report_v1"), "untyped valid source verdict unchanged")
	var before := int(memo.get("_state_error_memo_uncached_count"))
	memo.set("_state", typed)
	reference.set("_state", typed.duplicate(true))
	_expect(memo.call("validation_report_v1") == reference.call("validation_report_v1"), "typed String container verdict unchanged")
	_expect(var_to_bytes(untyped) != var_to_bytes(typed) and int(memo.get("_state_error_memo_uncached_count")) == before + 1, "native whole input witness distinguishes typed metadata with same scalar values")
	memo.set("_state", state.duplicate(true))
	reference.set("_state", state.duplicate(true))

func _context_and_witness(memo: RefCounted, state: Dictionary) -> void:
	memo.set("_state", state.duplicate(true))
	memo.call("_state_error_memo_clear")
	_expect(bool((memo.call("validation_report_v1") as Dictionary).get("valid", false)), "context probe starts from real valid input")
	var unchanged := var_to_bytes(state)
	var scripts: Array[Script] = []
	var programs: Array = memo.call("_state_error_memo_program_snapshot", scripts)
	var context_before := var_to_bytes(memo.call("_state_error_memo_dependency_context", state, scripts))
	_expect(not programs.is_empty() and not scripts.is_empty(), "actual source eligibility captures Base/wrapper/three registries")
	# Godot4.7 Array.assign bypasses the read-only Array guard; this modifies
	# only the detached fixture's real policy constants then restores immediately.
	var actions: Array = MemoBase.ACTION_IDS
	var saved_actions := actions.duplicate(true)
	var extended := saved_actions.duplicate()
	extended.append("component.changed.policy")
	actions.assign(extended)
	var changed := var_to_bytes(memo.call("_state_error_memo_dependency_context", state, scripts))
	var before := int(memo.get("_state_error_memo_uncached_count"))
	var expected_reason := str(memo.call("_state_error_uncached", state))
	var current_reason := str(memo.call("_state_error", state))
	actions.assign(saved_actions)
	_expect(changed != context_before and var_to_bytes(state) == unchanged, "real mutable data constant changes complete context despite unchanged authority")
	_expect(current_reason == expected_reason and int(memo.get("_state_error_memo_uncached_count")) == before + 1, "same authority changed data context forces exact complete original verdict")
	_expect(var_to_bytes(memo.call("_state_error_memo_dependency_context", state, scripts)) == context_before, "real policy constants restored before further UI reads")
	# A real currently-selected registry change must also affect fresh templates
	# and normal-card definitions, not just a hand-built fake context.
	var colors: Array = Definitions.COLORS
	var saved_colors := colors.duplicate(true)
	colors.assign(["component.invalid.color"])
	var registry_context := var_to_bytes(memo.call("_state_error_memo_dependency_context", state, scripts))
	before = int(memo.get("_state_error_memo_uncached_count"))
	expected_reason = str(memo.call("_state_error_uncached", state))
	current_reason = str(memo.call("_state_error", state))
	colors.assign(saved_colors)
	_expect(registry_context != context_before and current_reason == expected_reason and not current_reason.is_empty(), "fresh selected registry/template mutation preserves original rejection")
	_expect(int(memo.get("_state_error_memo_uncached_count")) == before + 1, "changed current definitions do not reuse old valid memo")
	_expect(var_to_bytes(memo.call("_state_error_memo_dependency_context", state, scripts)) == context_before, "selected registry restored exactly")
	memo.call("validation_report_v1")
	for field in ["_state_error_memo_input_witness", "_state_error_memo_context_witness", "_state_error_memo_execution_witness"]:
		var witness: PackedByteArray = memo.get(field)
		var poison := witness.duplicate()
		if not poison.is_empty():
			poison[0] = int(poison[0]) ^ 1
		memo.set(field, poison)
		before = int(memo.get("_state_error_memo_uncached_count"))
		_expect(str(memo.call("_state_error", state)).is_empty() and int(memo.get("_state_error_memo_uncached_count")) == before + 1, "damaged independent witness cannot bless authority: " + field)
	var codes: Array[String] = []
	codes.assign(memo.get("_state_error_memo_programs_witness") as Array)
	if not codes.is_empty():
		codes[0] += "\n# component execution witness changed"
	memo.set("_state_error_memo_programs_witness", codes)
	before = int(memo.get("_state_error_memo_uncached_count"))
	_expect(str(memo.call("_state_error", state)).is_empty() and int(memo.get("_state_error_memo_uncached_count")) == before + 1, "changed execution String witness forces original validator and fresh source gate")
	_expect(str(memo.call("_state_error", state)).is_empty(), "repaired witnesses leave real source usable")

func _gate_contract(memo: RefCounted) -> void:
	var empty_nodes: Array[Node] = []
	var empty_objects: Dictionary[String, Node] = {}
	var unsupported := Node.new()
	var bad_values: Array = [empty_nodes, empty_objects, unsupported, null, 1.5, StringName("name"), PackedInt32Array([1])]
	var deep: Variant = "leaf"
	for unused in range(70):
		deep = [deep]
	bad_values.append(deep)
	bad_values.append(String.chr(0))
	for value in bad_values:
		_expect(not bool(memo.call("_state_error_memo_gate", value, [65536, 2097152], {}, 0, false)), "unsupported type/metadata/NUL/depth must fall back before native serialization")
	unsupported.free()
	var text := "预算中文"
	var seen: Dictionary = {}
	var budget: Array = [10, 1000]
	_expect(bool(memo.call("_state_error_memo_gate", text, budget, seen, 0, false)), "fresh valid Unicode String accepted")
	var bytes_after_first := int(budget[1])
	_expect(bool(memo.call("_state_error_memo_gate", text, budget, seen, 0, false)) and int(budget[1]) < bytes_after_first, "repeated String spends occurrence budget despite same-call scalar reuse")
	_expect(not bool(memo.call("_state_error_memo_gate", state_size_probe(), [1, 20], {}, 0, false)), "node and byte limits preserve original fallback")
	_expect(bool(memo.call("_state_error_memo_gate", {"finite": 1.5, "empty": null}, [65536, 2097152], {}, 0, true)), "definition context permits finite data constants while authority gate stays strict")

func state_size_probe() -> Array:
	return [{"budget": "bounded"}]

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
	print("V076_TRACK_COMPLETE_VALIDATION_MEMO|%s" % JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks, "failures": _failures, "observations": _observed,
		"natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false,
		"evidence_kind": "FORMAL_MAIN_ACTUAL_WRAPPED_TRACK_FULL_VALIDATION_PAIRED_COMPONENT",
	}))
	quit(0 if _failures.is_empty() else 1)
