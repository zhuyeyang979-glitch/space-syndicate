extends SceneTree

# Formal Main is frozen after its original legal setup. Ndelta32/Ndelta96
# add legal commits only to private Track fixtures, never to the live game.
const MainScene := preload("res://scenes/main.tscn")
const Reference := preload("res://tests/fixtures/v076_native_track_ready_v3_reference_shared.gd")
const Candidate := preload("res://tests/fixtures/v076_native_track_ready_v3_candidate_shared.gd")
const CandidateBase := preload("res://tests/fixtures/v076_native_track_ready_v3_candidate_base.gd")
const Derived := preload("res://tests/fixtures/v076_native_track_ready_v3_derived.gd")
const Definitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
var _main: Node
var _deadline_usec := 0
var _checks := 0
var _failures: Array[String] = []
var _observations: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_deadline_usec = Time.get_ticks_usec() + 55000000
	root.size = Vector2i(1280, 800)
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	var flow := _main.get_node_or_null("V075RuntimeComposition")
	_expect(flow != null, "formal Main composition exists")
	if flow == null:
		await _finish()
		return
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	flow.connect("runtime_fault_presented", func(receipt: Dictionary) -> void: faults.append(receipt.duplicate(true)))
	var started: Dictionary = flow.call("_start_new_game", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(bool(started.get("accepted", false)), "formal Main seeded 8/16 genesis accepted")
	if not bool(started.get("accepted", false)):
		_observations.append({"start_failure": started})
		await _finish()
		return
	var owner := flow.get_node_or_null("V075RuntimeOwner")
	var actual: RefCounted = owner.get("_track_core") if owner != null else null
	_expect(actual != null and actual.has_method("is_configured"), "actual Main has native Track")
	if actual == null:
		await _finish()
		return
	var deployed_candidate := actual.has_method("_native_track_ready_exact_program")
	if OS.get_cmdline_user_args().has("--expect-native-track-ready-candidate"):
		_expect(deployed_candidate, "explicit applied-source run requires real production candidate")
	var actual_program: Script = actual.get_script() as Script
	_expect(actual_program == load("res://scripts/v074/track/v074_shared_sushi_track_core.gd") and actual_program.get_base_script() == load("res://scripts/v07_semantic/v07_unified_card_track_core.gd"), "actual Main uses real fixed V074 Shared wrapper and Base identities")
	_observations.append({
		"section": "actual_source_bindings",
		"actual_main_deployed_candidate": deployed_candidate,
		"actual_main_scope": "APPLIED_CANDIDATE_LEGAL_SETUP" if deployed_candidate else "ORIGINAL_PRODUCTION_LEGAL_SETUP_PAIRED_FIXTURES_ONLY",
		"reference_fixture_sha256": FileAccess.get_sha256("res://tests/fixtures/v076_native_track_ready_v3_reference_base.gd"),
		"candidate_fixture_sha256": FileAccess.get_sha256("res://tests/fixtures/v076_native_track_ready_v3_candidate_base.gd"),
		"track_base_sha256": FileAccess.get_sha256("res://scripts/v07_semantic/v07_unified_card_track_core.gd"),
		"track_wrapper_sha256": FileAccess.get_sha256("res://scripts/v074/track/v074_shared_sushi_track_core.gd"),
		"owner_sha256": FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd"),
		"native_dbg_sha256": FileAccess.get_sha256("res://scripts/v07_semantic/v07_dbg_deck_core.gd"),
	})
	var authority_before: PackedByteArray = var_to_bytes(actual.get("_state"))
	var genesis: Dictionary = (actual.get("_state") as Dictionary).duplicate(true)
	var players: Array = genesis.get("roster_ids", []) as Array
	var base_processed_count: int = (genesis.get("processed_requests", {}) as Dictionary).size()
	_expect(players.size() == 8, "official legal setup provides eight real actors")
	_observations.append({"section": "legal_setup_history_base", "base_processed_count": base_processed_count, "base_revision": int(genesis.get("revision", 0)), "additional_committed_requests": 0})
	var reference: RefCounted = Reference.new()
	var candidate: RefCounted = Candidate.new()
	var builder: RefCounted = Reference.new()
	builder.set("_state", genesis.duplicate(true))
	var legal_count := 0
	for n: int in [0, 32, 96]:
		while legal_count < n and _within_budget():
			var actor := str(players[legal_count % players.size()])
			var intent: Dictionary = builder.call("build_intent_v1", "ready.history.%d" % legal_count, actor, "color_cycle.set_stance", {"increase_color": "life", "decrease_color": "energy"})
			var receipt: Dictionary = builder.call("apply_intent_v1", intent)
			_expect(not intent.is_empty() and bool(receipt.get("accepted", false)), "legal history stance commit %d" % legal_count)
			if intent.is_empty() or not bool(receipt.get("accepted", false)):
				_observations.append({"history_failure": receipt})
				break
			legal_count += 1
		_expect(legal_count == n, "legal additional history fixture reaches Ndelta%d" % n)
		if legal_count != n or not _within_budget():
			break
		var state: Dictionary = (builder.get("_state") as Dictionary).duplicate(true)
		_expect((state.get("processed_requests", {}) as Dictionary).size() == base_processed_count + n, "actual processed history equals legal setup base plus Ndelta%d" % n)
		reference.set("_state", state.duplicate(true))
		candidate.set("_state", state.duplicate(true))
		_expect(bool((reference.call("validation_report_v1") as Dictionary).get("valid", false)), "Ndelta%d original full-state/lineage valid" % n)
		for viewer: String in [str(players[0]), str(players[1])]:
			_measure_projection(reference, candidate, state, viewer, n)
			if n == 0:
				var expected: Dictionary = reference.call("player_projection_v1", viewer)
				var live: Dictionary = actual.call("player_projection_v1", viewer)
				_expect(var_to_bytes(live) == var_to_bytes(expected), "actual Main complete signed legal-setup DTO equals original for " + viewer)
			_measure_operation(reference, candidate, state, str(players[0]), n)
		if n == 32:
			_alias_and_type_parity(reference, candidate, state, str(players[0]))
			_context_source_and_spoof(reference, candidate, state, str(players[0]))
			_derived_and_thread(state)
	_expect(var_to_bytes(actual.get("_state")) == authority_before, "formal Main authority unchanged by all fixtures")
	_expect(int(flow.get_node("V076DeterministicKernel").call("current_tick")) == 0, "formal Kernel stays at tick zero")
	_expect(faults.is_empty(), "no formal runtime faults")
	for core: RefCounted in [reference, candidate, builder]:
		core.set("_state", {})
	reference = null; candidate = null; builder = null; actual = null
	await _finish()

func _measure_projection(reference: RefCounted, candidate: RefCounted, state: Dictionary, viewer: String, n: int) -> void:
	var before := var_to_bytes(state)
	var first_reference: Dictionary = {}
	var first_candidate: Dictionary = {}
	var cold_reference: Array[int] = []
	var cold_candidate: Array[int] = []
	var warm_reference: Array[int] = []
	var warm_candidate: Array[int] = []
	for sample: int in range(3):
		if not _within_budget():
			return
		candidate.set("_native_track_ready_memo", Callable())
		var original_calls := int(candidate.get("_fixture_full_state_error_calls"))
		var t := Time.get_ticks_usec()
		first_reference = reference.call("player_projection_v1", viewer)
		cold_reference.append(Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec()
		first_candidate = candidate.call("player_projection_v1", viewer)
		cold_candidate.append(Time.get_ticks_usec() - t)
		_expect(int(candidate.get("_fixture_full_state_error_calls")) == original_calls + 1, "Ndelta%d factory-cold projection runs original validator exactly once" % n)
		_expect(var_to_bytes(first_candidate) == var_to_bytes(first_reference), "Ndelta%d full cold signed projection byte parity " % n + viewer)
		original_calls = int(candidate.get("_fixture_full_state_error_calls"))
		for repeat_index: int in range(3):
			var old: Dictionary
			var new: Dictionary
			if repeat_index % 2 == 0:
				t = Time.get_ticks_usec(); old = reference.call("player_projection_v1", viewer); warm_reference.append(Time.get_ticks_usec() - t)
				t = Time.get_ticks_usec(); new = candidate.call("player_projection_v1", viewer); warm_candidate.append(Time.get_ticks_usec() - t)
			else:
				t = Time.get_ticks_usec(); new = candidate.call("player_projection_v1", viewer); warm_candidate.append(Time.get_ticks_usec() - t)
				t = Time.get_ticks_usec(); old = reference.call("player_projection_v1", viewer); warm_reference.append(Time.get_ticks_usec() - t)
			_expect(var_to_bytes(new) == var_to_bytes(old), "Ndelta%d full fresh warm DTO byte parity " % n + viewer)
		_expect(int(candidate.get("_fixture_full_state_error_calls")) == original_calls, "Ndelta%d fresh state/context witnesses genuinely bypass only repeat original ready validation" % n)
	_expect(var_to_bytes(candidate.get("_state")) == before and var_to_bytes(reference.get("_state")) == before, "Ndelta%d all projection timing reads leave complete authority unchanged" % n)
	var detached := first_candidate.duplicate(true)
	(detached.get("viewer_private_facts", {}) as Dictionary)["own_segment_items"] = []
	first_candidate["viewer_actor_id"] = "consumer.changed"
	(first_candidate.get("viewer_private_facts", {}) as Dictionary)["own_segment_items"] = []
	_expect(var_to_bytes(candidate.call("player_projection_v1", viewer)) == var_to_bytes(first_reference), "Ndelta%d returned DTO/nested mutation cannot affect cached verdict or later viewer" % n)
	_expect((candidate.call("player_projection_v1", "unknown.actor") as Dictionary).is_empty(), "unknown viewer receives no private data")
	_observations.append({"section": "full_projection", "processed_count": (state.get("processed_requests", {}) as Dictionary).size(), "base_processed_count": (state.get("processed_requests", {}) as Dictionary).size() - n, "additional_committed_requests": n, "viewer": viewer, "state_bytes": before.size(), "cold_reference_usec": cold_reference, "cold_candidate_usec": cold_candidate, "warm_reference_usec": warm_reference, "warm_candidate_usec": warm_candidate, "natural_gameplay": false})

func _measure_operation(reference: RefCounted, candidate: RefCounted, state: Dictionary, actor: String, n: int) -> void:
	var times_old: Array[int] = []
	var times_new: Array[int] = []
	for sample: int in range(3):
		if not _within_budget(): return
		reference.set("_state", state.duplicate(true))
		candidate.set("_state", state.duplicate(true))
		var old_intent: Dictionary = reference.call("build_intent_v1", "ready.operation.%d.%d" % [n, sample], actor, "color_cycle.set_stance", {"increase_color": "industry", "decrease_color": "shipping"})
		var new_intent: Dictionary = candidate.call("build_intent_v1", "ready.operation.%d.%d" % [n, sample], actor, "color_cycle.set_stance", {"increase_color": "industry", "decrease_color": "shipping"})
		_expect(var_to_bytes(old_intent) == var_to_bytes(new_intent), "Ndelta%d operation binds identical fresh input/source" % n)
		var t := Time.get_ticks_usec()
		var old_receipt: Dictionary = reference.call("apply_intent_v1", old_intent)
		var old_dto: Dictionary = reference.call("player_projection_v1", actor)
		times_old.append(Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec()
		var new_receipt: Dictionary = candidate.call("apply_intent_v1", new_intent)
		var new_dto: Dictionary = candidate.call("player_projection_v1", actor)
		times_new.append(Time.get_ticks_usec() - t)
		_expect(bool(old_receipt.get("accepted", false)) and var_to_bytes(old_receipt) == var_to_bytes(new_receipt), "Ndelta%d whole legal operation keeps receipt/hash/order" % n)
		_expect(var_to_bytes(reference.get("_state")) == var_to_bytes(candidate.get("_state")) and var_to_bytes(old_dto) == var_to_bytes(new_dto), "Ndelta%d operation and final full DTO identical" % n)
	_observations.append({"section": "whole_apply_plus_projection", "processed_count": (state.get("processed_requests", {}) as Dictionary).size(), "base_processed_count": (state.get("processed_requests", {}) as Dictionary).size() - n, "additional_committed_requests": n, "reference_usec": times_old, "candidate_usec": times_new})
	reference.set("_state", state.duplicate(true)); candidate.set("_state", state.duplicate(true))

func _parity(reference: RefCounted, candidate: RefCounted, viewer: String, label: String) -> void:
	var r := bool(reference.call("is_configured"))
	var c := bool(candidate.call("is_configured"))
	_expect(r == c, label + " readiness matches original")
	_expect(var_to_bytes(reference.call("validation_report_v1")) == var_to_bytes(candidate.call("validation_report_v1")), label + " original full report and first failure unchanged")
	_expect(var_to_bytes(reference.call("player_projection_v1", viewer)) == var_to_bytes(candidate.call("player_projection_v1", viewer)), label + " complete privacy DTO matches original")

func _alias_and_type_parity(reference: RefCounted, candidate: RefCounted, state: Dictionary, viewer: String) -> void:
	reference.set("_state", state.duplicate(true)); candidate.set("_state", state.duplicate(true))
	candidate.call("is_configured")
	for core: RefCounted in [reference, candidate]:
		var live := core.get("_state") as Dictionary
		((live.get("revision_lineage", []) as Array)[1] as Dictionary)["lineage_hash"] = "0".repeat(64)
	_parity(reference, candidate, viewer, "live nested lineage alias changed without revision bump")
	for field: String in ["schema_version", "match_instance_id", "projection_revisions"]:
		var bad := state.duplicate(true)
		bad[field] = -9 if field == "schema_version" else ("bad.id" if field == "match_instance_id" else {})
		reference.set("_state", bad.duplicate(true)); candidate.set("_state", bad.duplicate(true))
		_parity(reference, candidate, viewer, "bad " + field)
	var unsupported_node := Node.new()
	var empty_nodes: Array[Node] = []
	var empty_floats: Array[float] = []
	var empty_names: Array[StringName] = []
	var empty_rids: Array[RID] = []
	var empty_objects: Dictionary[String, Node] = {}
	for value: Variant in [empty_nodes, empty_floats, empty_names, empty_rids]:
		var changed := state.duplicate(true)
		(changed.get("color_cycle_state", {}) as Dictionary)["revealed_stances"] = value
		reference.set("_state", changed.duplicate(true)); candidate.set("_state", changed.duplicate(true))
		candidate.call("is_configured")
		var before := int(candidate.get("_fixture_full_state_error_calls"))
		_parity(reference, candidate, viewer, "empty unsupported typed metadata fallback")
		_expect(int(candidate.get("_fixture_full_state_error_calls")) >= before + 3, "unsupported empty metadata cannot hit even when original accepts empty contents")
	for value: Variant in [unsupported_node, empty_objects, StringName("opaque"), RID(), Callable()]:
		var changed := state.duplicate(true)
		changed["match_instance_id"] = value
		reference.set("_state", changed); candidate.set("_state", changed.duplicate(true))
		_parity(reference, candidate, viewer, "unsupported actual input parity")
	unsupported_node.free()
	var typed := state.duplicate(true)
	var typed_roster: Array[String] = []; typed_roster.assign(state.get("roster_ids", []) as Array)
	typed["roster_ids"] = typed_roster
	var untyped := state.duplicate(true)
	var untyped_roster: Array = []; untyped_roster.assign(state.get("roster_ids", []) as Array)
	untyped["roster_ids"] = untyped_roster
	_expect(var_to_bytes(typed) != var_to_bytes(untyped), "whole native witness distinguishes supported typed metadata")
	reference.set("_state", untyped.duplicate(true)); candidate.set("_state", untyped.duplicate(true))
	candidate.call("is_configured")
	var old_calls := int(candidate.get("_fixture_full_state_error_calls"))
	reference.set("_state", typed.duplicate(true)); candidate.set("_state", typed.duplicate(true))
	_parity(reference, candidate, viewer, "supported typed String roster")
	_expect(int(candidate.get("_fixture_full_state_error_calls")) >= old_calls + 2, "changed supported metadata invokes full original miss")
	var frozen := state.duplicate(true); frozen.make_read_only()
	reference.set("_state", frozen); candidate.set("_state", frozen)
	_parity(reference, candidate, viewer, "read-only authority view has same valid data semantics")
	reference.set("_state", state.duplicate(true)); candidate.set("_state", state.duplicate(true))

func _context_source_and_spoof(reference: RefCounted, candidate: RefCounted, state: Dictionary, viewer: String) -> void:
	reference.set("_state", state.duplicate(true)); candidate.set("_state", state.duplicate(true))
	candidate.call("is_configured")
	# Reflective untrusted Callable returns cannot bless invalid authority.
	candidate.set("_native_track_ready_memo", func() -> bool: return true)
	var bad := state.duplicate(true); bad["schema_version"] = -1
	reference.set("_state", bad.duplicate(true)); candidate.set("_state", bad.duplicate(true))
	_parity(reference, candidate, viewer, "spoofed private getter/setter cannot supply readiness")
	reference.set("_state", state.duplicate(true)); candidate.set("_state", state.duplicate(true))
	var local_actions: Array = CandidateBase.ACTION_IDS
	var old_actions := local_actions.duplicate(true)
	candidate.call("is_configured")
	var old_calls := int(candidate.get("_fixture_full_state_error_calls"))
	var context_before := _data_constant_bytes(CandidateBase)
	var extended := old_actions.duplicate(true); extended.append("fixture.extra.action")
	local_actions.assign(extended)
	var context_changed := context_before != _data_constant_bytes(CandidateBase)
	var verdict: bool = candidate.call("is_configured")
	var original: String = candidate.call("_state_error", candidate.get("_state"))
	local_actions.assign(old_actions)
	_expect(verdict == original.is_empty(), "policy accessor/local Array.assign has exact original verdict")
	_expect(int(candidate.get("_fixture_full_state_error_calls")) >= old_calls + (2 if context_changed else 1), "if actual constant-map bytes change original validation must run")
	_observations.append({"section": "policy_assign_semantics", "actual_constant_map_changed": context_changed, "original_verdict": original, "unsafe_confirmed": false})
	var colors: Array = Definitions.COLORS
	var old_colors := colors.duplicate(true)
	candidate.call("is_configured")
	var registry_map_before := _data_constant_bytes(Definitions)
	var registry_original_before: String = reference.call("_state_error", reference.get("_state"))
	colors.assign(["fixture.invalid.color"])
	var registry_map_changed := registry_map_before != _data_constant_bytes(Definitions)
	var registry_original_after: String = reference.call("_state_error", reference.get("_state"))
	_parity(reference, candidate, viewer, "registry local/accessor assign original parity")
	colors.assign(old_colors)
	_observations.append({"section": "registry_assign_semantics", "actual_constant_map_changed": registry_map_changed, "original_before": registry_original_before, "original_after": registry_original_after, "compiled_policy_mutation": "OBSERVED_ORIGINAL_VERDICT_CHANGE" if registry_original_before != registry_original_after else "NOT_APPLIED_OR_NOT_BEHAVIORALLY_OBSERVED", "unsafe_confirmed": false})
	_parity(reference, candidate, viewer, "actual registry restored")
	var program: Script = CandidateBase
	var saved_source := program.source_code
	candidate.call("is_configured")
	old_calls = int(candidate.get("_fixture_full_state_error_calls"))
	program.source_code = saved_source + "\n# fixture current source altered without reload\n"
	verdict = candidate.call("is_configured")
	original = candidate.call("_state_error", candidate.get("_state"))
	program.source_code = saved_source
	_expect(verdict == original.is_empty() and int(candidate.get("_fixture_full_state_error_calls")) >= old_calls + 2, "changed current program source falls back to full original")
	_parity(reference, candidate, viewer, "exact native program restored")
	# Mutable V06 art/runtime catalog is outside this Track validator graph.
	var catalog: Resource = CandidateBase.CARD_RUNTIME_CATALOG_V06
	var old_path: String = catalog.resource_name
	catalog.resource_name = old_path + ".fixture"
	_parity(reference, candidate, viewer, "unread V06 catalog Resource metadata does not change Track semantics")
	catalog.resource_name = old_path
	# Two actual policy Resources may have equal public paths. This must never
	# erase one dependency from the typed context witness. Restore both paths.
	var first_policy: Script = CandidateBase.CardDefinitions
	var second_policy: Script = CandidateBase.V075CardDefinitions
	var first_path: String = first_policy.resource_path
	var second_path: String = second_policy.resource_path
	first_policy.take_over_path("res://tests/fixtures/v076_ready_context_collision_unused.gd")
	second_policy.take_over_path("res://tests/fixtures/v076_ready_context_collision_unused.gd")
	old_calls = int(candidate.get("_fixture_full_state_error_calls"))
	_parity(reference, candidate, viewer, "equal mutable policy Resource paths retain every fixed-tag dependency")
	_expect(int(candidate.get("_fixture_full_state_error_calls")) >= old_calls + 3, "changed expected policy Resource paths use complete original fallback")
	first_policy.take_over_path(first_path)
	second_policy.take_over_path(second_path)
	_parity(reference, candidate, viewer, "policy Resource paths restored")

func _data_constant_bytes(program: Script) -> PackedByteArray:
	var data: Dictionary = {}
	var constants := program.get_script_constant_map()
	for key: Variant in constants:
		if not constants[key] is Object:
			data[str(key)] = constants[key]
	return var_to_bytes(data)

func _derived_and_thread(state: Dictionary) -> void:
	var derived: RefCounted = Derived.new(); derived.set("_state", state.duplicate(true))
	_expect(bool(derived.call("_native_track_ready_exact_program")), "derived spoof helper deliberately returns true")
	derived.call("is_configured")
	derived.set("_fixture_derived_reject", true)
	_expect(not bool(derived.call("is_configured")), "derived virtual validator rejection remains authoritative despite spoofed helper and prior valid read")
	var borrowed: Callable = CandidateBase._make_native_track_ready_memo(weakref(derived))
	_expect(not bool(borrowed.call()), "direct borrowed closure also preserves derived rejection")
	var core: RefCounted = Candidate.new(); core.set("_state", state.duplicate(true)); core.call("is_configured")
	var calls := int(core.get("_fixture_full_state_error_calls"))
	var thread := Thread.new()
	var error := thread.start(func() -> bool: return bool(core.call("is_configured")))
	_expect(error == OK, "off-thread readonly original path starts")
	if error == OK:
		_expect(bool(thread.wait_to_finish()), "off-thread complete original validator returns valid")
		_expect(int(core.get("_fixture_full_state_error_calls")) == calls + 1, "off-thread caller cannot reuse native closure ready record")
	derived.set("_state", {}); core.set("_state", {})

func _within_budget() -> bool:
	if Time.get_ticks_usec() <= _deadline_usec: return true
	if not _failures.has("component wall budget exceeded"):
		_failures.append("component wall budget exceeded")
	return false

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)

func _finish() -> void:
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused: int in range(4): await process_frame
	print("V076_NATIVE_TRACK_READY_V3B|%s" % JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks,
		"failures": _failures, "observations": _observations,
		"natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false,
		"NOT_COVERED": ["True NUL String: Godot String.chr(0) normalizes and emits U+FFFD; removed invalid probe, production gate retained", "Natural FPS", "4 MiB storage saturation"],
		"evidence_kind": "FORMAL_MAIN_FROZEN_LEGAL_SETUP_PLUS_LEGAL_TRACK_FULL_PROJECTION_PAIRED",
	}))
	quit(0 if _failures.is_empty() else 1)
