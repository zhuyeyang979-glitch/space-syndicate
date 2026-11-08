extends SceneTree

# Detached COMPONENT test. The generated Owner sources retain actual transaction,
# rollback, counters, factory and apply code. Their source/context admission is
# explicitly substituted by fixtures. This does not qualify Main/Flow/source/FPS.
const PublicCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Intent := preload("res://scripts/v075/combat/facility_combat_damage_intent_v1.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const Job := preload("res://scripts/presentation/v076_facility_damage_plan_worker_job.gd")
const DIRECTORY: String = "E:/SpaceSyndicateData/development/20261003/monster-atomic-facility-plan-minimum-v1/focused-component/"
const SOURCES: Dictionary = {
	DIRECTORY + "original_owner_fixture.gd": "C592612DA671B6984E20C010CD5E63BD4D8DBBFB517931971D16350BABB4DF93",
	DIRECTORY + "owned_owner_fixture.gd": "78CE98E35FB094192209BB33211DEA0EDEA916D9E22F28313525BC05EB75A375",
	"res://scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
	"res://scripts/presentation/v076_facility_damage_plan_worker_job.gd": "F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881",
	"res://scripts/presentation/v076_frozen_native_read_context.gd": "06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5",
	"res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A",
	"res://scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994"
}
const COUNTERS: Array[String] = ["_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count", "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count"]
const COUNTER_BASES: Array[int] = [11, 13, 17, 19, 23, 29, 31]
var _checks: int = 0
var _failures: Array[String] = []
var _cases: Array[Dictionary] = []
var _nodes: Array[Node] = []
var _saved_flag: String = ""


class FixtureCombat extends Node:
	var state: Dictionary = {"movement_count": 0, "operation": {}, "receipts": []}
	var call_trace: Array[String] = []

	func _checkpoint_state(_full: bool) -> Dictionary:
		return state.duplicate(true)

	func capture_checkpoint(checkpoint_id: String) -> Dictionary:
		call_trace.append("checkpoint")
		return {"checkpoint_id": checkpoint_id, "state": state.duplicate(true)}

	func _commit_monster_transition_operation(operation: Dictionary, kind: String) -> Dictionary:
		call_trace.append("move")
		state["movement_count"] = int(state["movement_count"]) + 1
		state["operation"] = operation.duplicate(true)
		return {"accepted": kind == "monster_transition", "receipt": {"fixture_move": 1}}

	func _synchronize_skill_sources() -> Dictionary:
		call_trace.append("sync")
		return {"accepted": true}

	func rollback_checkpoint(checkpoint: Dictionary) -> Dictionary:
		call_trace.append("rollback")
		state = (checkpoint.get("state", {}) as Dictionary).duplicate(true)
		return {"accepted": true, "rolled_back": true}

	func _record_receipt(_kind: String, _receipt: Dictionary, _operation: String) -> void:
		call_trace.append("UNEXPECTED_success_receipt")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_saved_flag = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_FACILITY_PLAN_PENDING")
	for path: String in SOURCES:
		_expect(FileAccess.get_sha256(path).to_upper() == SOURCES[path], "exact source: " + path)
	if not _failures.is_empty():
		_finish()
		return
	var original_script: GDScript = _compile(DIRECTORY + "original_owner_fixture.gd")
	var owned_script: GDScript = _compile(DIRECTORY + "owned_owner_fixture.gd")
	if original_script == null or owned_script == null:
		_finish()
		return
	var initial: Dictionary = _fixture()
	var context: Dictionary = PublicCore.capture_read_context()
	_expect(not initial.is_empty() and bool(PublicCore.validation_report(initial).get("valid", false)), "initial Public fixture validates")
	_expect(not context.is_empty(), "actual frozen catalog context available")
	if initial.is_empty() or context.is_empty():
		_finish()
		return
	var intents: Array = _six_intents_with_invalid_second()
	var consumer_result: Dictionary = _consumer_result(intents)
	var original: Node = _owner(original_script, initial)
	var owned: Node = _owner(owned_script, initial)
	var original_before: Array = _tuple(original, {})
	var owned_before: Array = _tuple(owned, {})
	_expect(var_to_bytes(original_before) == var_to_bytes(owned_before), "both full initial typed tuples identical (only ephemeral owner id omitted)")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_FACILITY_PLAN_PENDING", "0")
	var original_result: Dictionary = original.call("consume_v076_monster_production_result", consumer_result.duplicate(true)) as Dictionary
	_expect(not bool(original_result.get("accepted", true)) and bool(original_result.get("rollback_accepted", false)), "original synchronous transaction fails with successful rollback")
	_expect(int(original.get(COUNTERS[0])) == COUNTER_BASES[0] + 2, "original enters first valid and second invalid intent exactly once")
	_expect((original.get("_combat_owner") as FixtureCombat).call_trace == ["checkpoint", "move", "sync", "rollback"], "original checkpoint/move/sync/rollback order, no successful receipt")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_FACILITY_PLAN_PENDING", "1")
	var port: Node = owned.get("_v076_projection_port") as Node
	var begun: Dictionary = owned.call("begin_v076_monster_production_result_plan", consumer_result.duplicate(true), port, 42) as Dictionary
	_expect(bool(begun.get("accepted", false)) and bool(begun.get("pending", false)), "actual owned closure admits a real complete Plan Job")
	if bool(begun.get("accepted", false)) and bool(begun.get("pending", false)):
		_expect(var_to_bytes(_tuple(owned, {})) == var_to_bytes(owned_before), "job admission writes no authority/counters/Combat state")
		var rejected: Dictionary = owned.call("consume_v076_monster_production_result", consumer_result.duplicate(true)) as Dictionary
		_expect(str(rejected.get("reason_code", "")) == "monster_plan_owned_consume_required", "active-unowned original consume explicitly refused")
		var rejected_apply: Dictionary = owned.call("_consume_v076_monster_facility_boundary", initial, intents) as Dictionary
		_expect(str(rejected_apply.get("reason_code", "")) == "monster_plan_owned_execution_required", "active-unowned facility helper explicitly refused")
		_expect(var_to_bytes(_tuple(owned, {})) == var_to_bytes(owned_before), "both unowned calls preserve complete typed tuple and seven counters")
		var token: String = str(begun.get("plan_token", ""))
		var joined: Dictionary = await _resume_until_done(owned, port, token)
		var owned_result: Dictionary = joined.get("consumer_result", {}) as Dictionary
		_expect(not owned_result.is_empty() and not bool(joined.get("fallback_required", true)), "failed original consumer result returned without synchronous fallback")
		_expect(var_to_bytes(_tuple(owned, owned_result)) == var_to_bytes(_tuple(original, original_result)), "entire failed result/authority/derived slots/runtime transaction/Combat/calltrace/seven counters identical original")
		_expect(bool((joined.get("metrics", {}) as Dictionary).get("apply_taken_once", false)), "failure still consumed the owned output once")
		var failed_tuple: PackedByteArray = var_to_bytes(_tuple(owned, owned_result))
		var second_resume: Dictionary = owned.call("resume_v076_monster_production_result_plan", port, 42, token) as Dictionary
		_expect(str(second_resume.get("reason_code", "")) == "monster_plan_cursor_missing", "finished token cannot consume original transaction again")
		_expect(var_to_bytes(_tuple(owned, owned_result)) == failed_tuple, "second resume changes no failed authority or audit counters")
		_expect(not bool((owned.call("v076_monster_production_result_plan_status") as Dictionary).get("active", true)), "completed failed transaction releases private record")
		_cases.append({"name": "second_of_six_failure_owned_transaction", "metrics": joined.get("metrics", {}), "full_typed_tuple_equal": var_to_bytes(_tuple(owned, owned_result)) == var_to_bytes(_tuple(original, original_result))})
	await _test_raw_job_one_take(original_script, initial, intents, context)
	await _test_close(owned_script, initial, consumer_result)
	_finish()


func _compile(path: String) -> GDScript:
	# The fixtures are immutable, hash-checked E: resources. Load their actual
	# path through the normal Script cache instead of anonymous source reloads.
	# This changes only fixture resource lifetime, never transaction test code.
	var script: GDScript = ResourceLoader.load(path, "GDScript", ResourceLoader.CACHE_MODE_REUSE) as GDScript
	var valid: bool = script != null and script.can_instantiate()
	_expect(valid, "detached exact-source fixture compiles: " + path)
	return script if valid else null


func _owner(script: GDScript, initial: Dictionary) -> Node:
	var owner: Node = script.new() as Node
	var combat: FixtureCombat = FixtureCombat.new()
	var port: Node = Node.new()
	_nodes.append(owner)
	_nodes.append(combat)
	_nodes.append(port)
	owner.set("_combat_owner", combat)
	owner.set("_v076_projection_port", port)
	owner.set("_facility_state", initial.duplicate(true))
	for index: int in COUNTERS.size():
		owner.set(COUNTERS[index], COUNTER_BASES[index])
	owner.call("_sync_facility_slots")
	return owner


func _tuple(owner: Node, result: Dictionary) -> Array:
	var authority: Dictionary = (owner.call("_v076_facility_damage_plan_authority_values") as Dictionary).duplicate(true)
	# Exact state comparison between distinct nodes omits only their object identity.
	authority.erase("owner_instance_id")
	var combat: FixtureCombat = owner.get("_combat_owner") as FixtureCombat
	var tuple: Array = [result, authority, owner.call("_capture_combat_transaction_state"), owner.get("_facility_slots"), owner.get("_v075_public_facility_slots_cache"), owner.get("_v075_debug_snapshot_cache"), combat._checkpoint_state(false), combat.call_trace.duplicate()]
	for key: String in COUNTERS:
		tuple.append(owner.get(key))
	return tuple


func _resume_until_done(owner: Node, port: Node, token: String) -> Dictionary:
	var deadline: int = Time.get_ticks_msec() + 30000
	var joined: Dictionary = {"pending": true}
	while bool(joined.get("pending", false)) and Time.get_ticks_msec() < deadline:
		joined = owner.call("resume_v076_monster_production_result_plan", port, 42, token) as Dictionary
		if bool(joined.get("pending", false)):
			await process_frame
	_expect(not bool(joined.get("pending", true)), "bounded completed owned join")
	if bool(joined.get("pending", false)):
		owner.call("close_v076_monster_production_result_plan_for_shutdown", port)
	return joined


func _test_raw_job_one_take(original_script: GDScript, initial: Dictionary, intents: Array, context: Dictionary) -> void:
	var original: Node = _owner(original_script, initial)
	var raw_result: Dictionary = original.call("_apply_facility_damage_intents", initial.duplicate(true), intents.duplicate(true)) as Dictionary
	var expected: Array = [raw_result, original.get("_processed_facility_damage_intents"), original.get("_facility_effect_commit_witness"), original.get("_facility_damage_bridge_state")]
	for key: String in COUNTERS:
		expected.append(original.get(key))
	var input: Dictionary = Frozen.detached_read_only({"public_batch_state": initial, "intents": intents, "processed": {}, "witnesses": {}, "bridge_state": {}, "public_context": context})
	var input_before: PackedByteArray = var_to_bytes(input)
	var lease: Dictionary = Frozen.detached_read_only({"fixture_only": "second_of_six", "kernel_tick": 42})
	var job: RefCounted = Job.new()
	var begun: Dictionary = job.call("begin", input, lease) as Dictionary
	_expect(bool(begun.get("accepted", false)), "real Job admits raw second-intent-failure component")
	if bool(begun.get("accepted", false)):
		var deadline: int = Time.get_ticks_msec() + 30000
		while not bool(job.call("is_completed")) and Time.get_ticks_msec() < deadline:
			await process_frame
		var finished: Dictionary = job.call("finish", lease, context) as Dictionary
		_expect(bool(finished.get("accepted", false)) and not bool(finished.get("pending", true)), "real Job completes and certifies failed rule result")
		var plan: Dictionary = job.call("take_finished_plan") as Dictionary
		var updates: Dictionary = plan.get("updates", {}) as Dictionary
		var actual: Array = [plan.get("result", {}), updates.get("processed", {}), updates.get("witnesses", {}), updates.get("bridge_state", {})]
		var deltas: Dictionary = plan.get("counter_deltas", {}) as Dictionary
		for index: int in COUNTERS.size():
			actual.append(COUNTER_BASES[index] + int(deltas.get(COUNTERS[index], 0)))
		_expect(var_to_bytes(actual) == var_to_bytes(expected), "complete raw result/receipts/ledger/bridge/seven-counter tuple equals actual original apply")
		_expect((job.call("take_finished_plan") as Dictionary).is_empty(), "real Job output can be taken once only")
		_expect(var_to_bytes(input) == input_before, "real Job retains exact immutable input")
	job.call("close_for_shutdown")


func _test_close(owned_script: GDScript, initial: Dictionary, result: Dictionary) -> void:
	var owner: Node = _owner(owned_script, initial)
	var port: Node = owner.get("_v076_projection_port") as Node
	var before: PackedByteArray = var_to_bytes(_tuple(owner, {}))
	var begun: Dictionary = owner.call("begin_v076_monster_production_result_plan", result.duplicate(true), port, 42) as Dictionary
	_expect(bool(begun.get("accepted", false)) and bool(begun.get("pending", false)), "close test has admitted owned job")
	if bool(begun.get("accepted", false)):
		var wrong_port: Node = Node.new()
		_nodes.append(wrong_port)
		_expect(not bool((owner.call("close_v076_monster_production_result_plan_for_shutdown", wrong_port) as Dictionary).get("accepted", true)), "wrong port cannot cancel owned record")
		_expect(bool((owner.call("v076_monster_production_result_plan_status") as Dictionary).get("active", false)), "wrong-port close preserves active record")
		var closed: Dictionary = owner.call("close_v076_monster_production_result_plan_for_shutdown", port) as Dictionary
		_expect(bool(closed.get("accepted", false)) and not bool(closed.get("pending", true)), "shutdown closes job without original consume")
		_expect(not bool((owner.call("v076_monster_production_result_plan_status") as Dictionary).get("active", true)), "shutdown clears private record")
		_expect(var_to_bytes(_tuple(owner, {})) == before, "shutdown preserves complete typed tuple including all audit counters")
		var resumed: Dictionary = owner.call("resume_v076_monster_production_result_plan", port, 42, str(begun.get("plan_token", ""))) as Dictionary
		_expect(str(resumed.get("reason_code", "")) == "monster_plan_cursor_missing", "closed token never replays synchronously")
		_expect(var_to_bytes(_tuple(owner, {})) == before, "closed resume writes no authority")
		_expect(bool((owner.call("close_v076_monster_production_result_plan_for_shutdown", port) as Dictionary).get("accepted", false)), "repeat close is harmless")


func _fixture() -> Dictionary:
	var slots: Array = [Facility.build_occupied_slot("region.factory", 11, "factory", "industry", 3, "facility.factory.industry", 2, "player.alpha", 2, 4, 1), Facility.build_occupied_slot("region.market", 12, "market", "commerce", 5, "facility.market.commerce", 3, "player.beta", 3, 2, 1), Facility.build_occupied_slot("region.warehouse", 13, "warehouse", "shipping", 7, "facility.warehouse.shipping", 7, "player.beta", 2, 5, 1, "sunlit")]
	return PublicCore.lock_batch("batch.facility.plan.fixture", ["player.alpha", "player.beta"], ["player.alpha", "player.beta"], {"player.alpha": [], "player.beta": []}, slots)


func _six_intents_with_invalid_second() -> Array:
	var intents: Array = []
	for index: int in 6:
		var kind: String = ["factory", "market", "warehouse"][index % 3]
		var industry: String = {"factory": "industry", "market": "commerce", "warehouse": "shipping"}[kind]
		var generation: int = {"factory": 2, "market": 3, "warehouse": 7}[kind]
		intents.append(Intent.build("effect.focused.%d" % index, "facility.%s.%s" % [kind, industry], generation, 1, "monster_ground_trample", "combat.focused.%d" % index))
	(intents[1] as Dictionary)["damage_amount"] = 0
	return intents


func _consumer_result(intents: Array) -> Dictionary:
	var result: Dictionary = {"contract_id": "V076MonsterProductionConsumerResultV1", "movement_id": "movement.focused.1", "source_instance_id": "source.focused.monster", "source_generation": 1, "movement_payload": {"movement_id": "movement.focused.1", "source_instance_id": "source.focused.monster", "source_generation": 1, "destination_region_id": "region.focused.destination"}, "trample_payloads": [], "facility_damage_intents": intents, "kernel_authority_sequence": 42}
	result["result_fingerprint"] = Codec.fingerprint(result)
	return result


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _finish() -> void:
	# Let _run and its await chain return before destroying fixture instances.
	# Their local dynamic GDScript/Callable references must not survive to quit.
	call_deferred("_cleanup_after_test_return")


func _cleanup_after_test_return() -> void:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_FACILITY_PLAN_PENDING", _saved_flag)
	for node: Node in _nodes:
		if is_instance_valid(node):
			if node.has_method("close_v076_monster_production_result_plan_for_shutdown"):
				node.call("close_v076_monster_production_result_plan_for_shutdown", node.get("_v076_projection_port"))
			if node.has_method("close_v076_military_facility_damage_plan_for_shutdown"):
				node.call("close_v076_military_facility_damage_plan_for_shutdown")
			# These nodes never entered the SceneTree. Detach only after every
			# assertion: release their private closures/WeakRefs/RefCounted
			# adapters and dynamic script resources before freeing the bare Node.
			node.set_script(null)
			node.free()
	_nodes.clear()
	var report: Dictionary = {"status": "PASS_COMPONENT_ONLY" if _failures.is_empty() else "FAIL", "checks": _checks, "passed": _checks - _failures.size(), "failures": _failures, "cases": _cases, "natural_gameplay": false, "native_source_and_tick_admission": false, "flow_ack_and_terminal": false, "visual_green": false, "production_green": false, "fps_claim": false, "fixture_proof": DIRECTORY + "fixture-source-proof.json"}
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--report-path="):
			var path: String = argument.trim_prefix("--report-path=").replace("\\", "/")
			if path.begins_with("E:/"):
				var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
				if file != null:
					file.store_string(JSON.stringify(report, "\t"))
					file.close()
	print("V076_MONSTER_OWNED_FAILURE_FOCUSED|" + JSON.stringify(report))
	# One subsequent process frame lets deferred teardown and coroutine
	# references drain. A one-shot signal avoids retaining another await state.
	process_frame.connect(_quit_after_release, CONNECT_ONE_SHOT)


func _quit_after_release() -> void:
	quit(0 if _failures.is_empty() else 1)
