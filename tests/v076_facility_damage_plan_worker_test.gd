extends SceneTree

# Component qualification only. These detached fixtures do not prove gameplay or FPS.
const Plan := preload("res://scripts/presentation/v076_facility_damage_plan.gd")
const Job := preload("res://scripts/presentation/v076_facility_damage_plan_worker_job.gd")
const Reference := preload("res://tests/fixtures/v076_facility_damage_plan_original_reference.gd")
const PublicCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Intent := preload("res://scripts/v075/combat/facility_combat_damage_intent_v1.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const MainScene := preload("res://scenes/main.tscn")
const BenchScene := preload("res://scenes/dev/v076/V076FacilityDamagePlanBench.tscn")
const COUNTERS: Array[String] = ["_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count", "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count"]
# BEGIN SOURCE BINDINGS
const SOURCES: Dictionary = {
  "res://scenes/dev/v076/V076FacilityDamagePlanBench.tscn": "2A0256D06BA45BBC5FD4C2403954C9A1B72095AF9C9B044E3CE4AACFE7E99CAD",
  "res://scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
  "res://scripts/presentation/v076_facility_damage_plan_worker_job.gd": "F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881",
  "res://scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
  "res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
  "res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "51E53C6C79B48B9057BF311ADBFB5DDE254DD4329A3FFA9A1CB0F46040EFEF6E",
  "res://scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
  "res://scripts/v075_runtime/v075_runtime_owner.gd": "391AD1C6D567822BA4083D0552A2C3FC7883BCCDB1371F6A94A3A28299D2DE23",
  "res://tests/fixtures/v076_facility_damage_plan_bench.gd": "04CD48C9E6E511BE78E5A0B493345EB6BFA4CBA2782BF5B86FAE4475BF47CBBE",
  "res://tests/fixtures/v076_facility_damage_plan_original_reference.gd": "401C06E1BA24970EED5E48DBDEAFB2D0E2B6A5F4C88CEDE4038A5E669606CFEC"
}
# END SOURCE BINDINGS
var _checks: int = 0
var _failures: Array[String] = []
var _cases: Array[Dictionary] = []
var _main: Node
var _bench: Node


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	# BEGIN SOURCE CHECKS
	for path: String in SOURCES:
		_expect(FileAccess.get_sha256(path).to_upper() == SOURCES[path], "exact candidate source bound: " + path)
	# END SOURCE CHECKS
	_bench = BenchScene.instantiate()
	root.add_child(_bench)
	_expect(_bench.get_script() == preload("res://tests/fixtures/v076_facility_damage_plan_bench.gd"), "independent native data Bench scene owns only the detached plan observer")
	var context: Dictionary = PublicCore.capture_read_context()
	var initial: Dictionary = _fixture()
	_expect(not context.is_empty() and Frozen.is_frozen_data(context), "complete actual catalog context is frozen")
	_expect(not initial.is_empty() and bool(PublicCore.validation_report(initial).get("valid", false)), "strict three-kind Public fixture validates")
	if initial.is_empty() or context.is_empty():
		_finish()
		return
	var first: Dictionary = _intent("factory", 1, "first")
	var triple: Array = [first, _intent("market", 2, "second"), _intent("warehouse", 3, "third")]
	var base: Dictionary = _input(initial, [], {}, {}, {}, context)
	await _compare(base, "empty intact boundary")
	var committed: Dictionary = await _compare(_input(initial, triple, {}, {}, {}, context), "sequential factory/market/warehouse replacements")
	await _compare(_input(initial, [first, first.duplicate(true)], {}, {}, {}, context), "within-boundary exact replay")
	if not committed.is_empty():
		var updates: Dictionary = committed.get("updates", {}) as Dictionary
		var next: Dictionary = (committed.get("result", {}) as Dictionary).get("public_batch_state", {}) as Dictionary
		await _compare(_input(next, triple, updates.get("processed", {}), updates.get("witnesses", {}), updates.get("bridge_state", {}), context), "cross-boundary exact replay")
		await _compare(_input(next, [_intent("factory", 2, "first")], updates.get("processed", {}), updates.get("witnesses", {}), updates.get("bridge_state", {}), context), "identity collision")
		await _compare(_input(next, triple, updates.get("processed", {}), {}, updates.get("bridge_state", {}), context), "missing witness integrity rejection")
		var processed: Dictionary = (updates.get("processed", {}) as Dictionary).duplicate(true)
		if not processed.is_empty():
			(processed.get(str(processed.keys()[0])) as Dictionary)["fingerprint"] = "0".repeat(64)
			await _compare(_input(next, triple, processed, updates.get("witnesses", {}), updates.get("bridge_state", {}), context), "tampered ledger fingerprint")
	var invalid: Dictionary = first.duplicate(true)
	invalid["damage_amount"] = 0
	await _compare(_input(initial, [first, invalid], {}, {}, {}, context), "later invalid intent preserves attempts and atomic failure")
	await _compare(_input(initial, [Intent.build("effect.plan.missing", "facility.plan.missing", 1, 1, "military_region_assault", "combat.plan.missing")], {}, {}, {}, context), "missing target zero-damage fizzle")
	await _compare(_input(initial, [Intent.build("effect.plan.stale", "facility.factory.industry", 999, 1, "military_region_assault", "combat.plan.stale")], {}, {}, {}, context), "stale generation fizzle")
	await _compare(_input(initial, [_intent("factory", 20, "destroy"), _intent("factory", 1, "after_destroy")], {}, {}, {}, context), "destruction then ordered fizzle")
	var corrupt: Dictionary = initial.duplicate(true)
	corrupt["state_fingerprint"] = "0".repeat(64)
	await _compare(_input(corrupt, triple, {}, {}, {}, context), "corrupt Public seal rejects")
	_expect(Plan.build(base.duplicate(true)).is_empty(), "mutable plan input rejected")
	var bad_context: Dictionary = context.duplicate(true)
	bad_context["context_id"] = "invalid"
	_expect(Plan.build(_input(initial, triple, {}, {}, {}, Frozen.detached_read_only(bad_context))).is_empty(), "native context identity validated")
	await _test_worker_lifecycle(base, context)
	await _test_actual_main_owner_lifecycle()
	_finish()


func _input(state: Dictionary, intents: Array, processed: Dictionary, witnesses: Dictionary, bridge: Dictionary, context: Dictionary) -> Dictionary:
	return Frozen.detached_read_only({"public_batch_state": state, "intents": intents, "processed": processed, "witnesses": witnesses, "bridge_state": bridge, "public_context": context})


func _compare(input: Dictionary, label: String) -> Dictionary:
	var original: RefCounted = Reference.new()
	original.set("_processed_facility_damage_intents", (input.get("processed") as Dictionary).duplicate(true))
	original.set("_facility_effect_commit_witness", (input.get("witnesses") as Dictionary).duplicate(true))
	original.set("_facility_damage_bridge_state", (input.get("bridge_state") as Dictionary).duplicate(true))
	var before: PackedByteArray = var_to_bytes(input)
	var original_result: Dictionary = original.call("_apply_facility_damage_intents", input.get("public_batch_state"), input.get("intents")) as Dictionary
	var expected: Array = [original_result, original.get("_processed_facility_damage_intents"), original.get("_facility_effect_commit_witness"), original.get("_facility_damage_bridge_state")]
	for key: String in COUNTERS:
		expected.append(original.get(key))
	var current: Dictionary = _bench.call("build_detached_plan", input) as Dictionary
	_expect(not current.is_empty() and var_to_bytes(_plan_tuple(input, current)) == var_to_bytes(expected), label + ": full result/state/receipt/seal/order/counters equal original")
	_expect(var_to_bytes(input) == before, label + ": immutable input remains exact")
	var lease: Dictionary = Frozen.detached_read_only({"test_case": label, "kernel_tick": 42})
	var job: RefCounted = Job.new()
	var begun: Dictionary = job.call("begin", input, lease) as Dictionary
	_expect(bool(begun.get("accepted", false)), label + ": dedicated Thread starts")
	if not bool(begun.get("accepted", false)):
		job.call("close_for_shutdown")
		return current
	var deadline: int = Time.get_ticks_msec() + 30000
	var frames: int = 0
	while not bool(job.call("is_completed")) and Time.get_ticks_msec() < deadline:
		frames += 1
		await process_frame
	var finished: Dictionary = job.call("finish", lease, input.get("public_context")) as Dictionary
	_expect(bool(finished.get("accepted", false)) and not bool(finished.get("pending", true)), label + ": nonblocking completed join validates original packets")
	var worker: Dictionary = job.call("take_finished_plan") as Dictionary
	_expect(not worker.is_empty() and var_to_bytes(_plan_tuple(input, worker)) == var_to_bytes(expected), label + ": real threaded byte parity")
	_expect((job.call("take_finished_plan") as Dictionary).is_empty(), label + ": one-use output lease")
	_expect(var_to_bytes(input) == before, label + ": Thread never modifies input")
	_cases.append({"label": label, "frame_yields": frames, "worker_usec": finished.get("worker_usec", -1), "accepted": original_result.get("accepted", false), "reason_code": original_result.get("reason_code", "")})
	job.call("close_for_shutdown")
	return current


func _plan_tuple(input: Dictionary, plan: Dictionary) -> Array:
	var updates: Dictionary = plan.get("updates", {}) as Dictionary
	var result: Array = [plan.get("result", {}), updates.get("processed", input.get("processed")), updates.get("witnesses", input.get("witnesses")), updates.get("bridge_state", input.get("bridge_state"))]
	var delta: Dictionary = plan.get("counter_deltas", {}) as Dictionary
	for key: String in COUNTERS:
		result.append(int(delta.get(key, 0)))
	return result


func _test_worker_lifecycle(input: Dictionary, context: Dictionary) -> void:
	var lease: Dictionary = Frozen.detached_read_only({"session_sequence": 1, "kernel_tick": 42})
	for kind: String in ["stale_lease", "cancel", "changed_catalog"]:
		var job: RefCounted = Job.new()
		var begun: Dictionary = job.call("begin", input, lease) as Dictionary
		_expect(bool(begun.get("accepted", false)), kind + ": worker begins")
		if not bool(begun.get("accepted", false)):
			job.call("close_for_shutdown")
			continue
		var original_cache: Dictionary = Warehouse._catalog_cache
		if kind == "cancel":
			_expect(bool(job.call("cancel")), "cancel retains live job until completed join")
		elif kind == "changed_catalog":
			var changed: Dictionary = original_cache.duplicate(true)
			changed["commercial_art_key"] = str(changed.get("commercial_art_key", "")) + ".changed"
			Warehouse._catalog_cache = changed
		var deadline: int = Time.get_ticks_msec() + 30000
		while not bool(job.call("is_completed")) and Time.get_ticks_msec() < deadline:
			await process_frame
		var passed_lease: Dictionary = Frozen.detached_read_only({"session_sequence": 2, "kernel_tick": 42}) if kind == "stale_lease" else lease
		var passed_context: Dictionary = PublicCore.capture_read_context() if kind == "changed_catalog" else context
		var result: Dictionary = job.call("finish", passed_lease, passed_context) as Dictionary
		Warehouse._catalog_cache = original_cache
		_expect(not bool(result.get("accepted", true)) and not bool(result.get("fallback_required", true)), kind + ": discard without authority or unsafe fallback")
		_expect((job.call("take_finished_plan") as Dictionary).is_empty(), kind + ": cannot supply a commit lease")
		job.call("close_for_shutdown")


func _test_actual_main_owner_lifecycle() -> void:
	var saved_flag: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING")
	var saved_map: String = OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "0")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", "1")
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	await process_frame
	var flow: Node = _main.get_node_or_null("V075RuntimeComposition")
	_expect(flow != null, "actual Main composition exists")
	if flow == null:
		OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", saved_flag)
		OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", saved_map)
		return
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var started: Dictionary = flow.call("_start_new_game", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}) as Dictionary
	_expect(bool(started.get("accepted", false)), "actual standard eight-seat sixteen-region Main genesis starts")
	var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
	if not bool(started.get("accepted", false)) or owner == null:
		OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", saved_flag)
		OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", saved_map)
		return
	var initial: PackedByteArray = var_to_bytes(owner.call("_v076_facility_damage_plan_authority_values"))
	for kind: String in ["valid_empty", "wrong_lease", "cancel"]:
		var lease: Dictionary = {"flow_instance_id": flow.get_instance_id(), "kernel_tick": 0, "session_sequence": 1, "test_kind": kind}
		var begun: Dictionary = owner.call("begin_v076_military_facility_damage_plan", [], lease) as Dictionary
		_expect(bool(begun.get("accepted", false)) and bool(begun.get("pending", false)), kind + ": actual Owner begins empty boundary")
		if not bool(begun.get("accepted", false)):
			continue
		var token: String = str(begun.get("plan_token", ""))
		_expect(not bool((owner.call("begin_v076_military_facility_damage_plan", [], lease) as Dictionary).get("accepted", true)), kind + ": second in-flight boundary rejected")
		if kind == "cancel":
			_expect(bool(owner.call("cancel_v076_military_facility_damage_plan", token, lease)), "actual Owner retains cancelled job until join")
		var used_lease: Dictionary = lease.duplicate(true)
		if kind == "wrong_lease":
			used_lease["session_sequence"] = 2
		var polled: Dictionary = {"pending": true}
		var deadline: int = Time.get_ticks_msec() + 30000
		while bool(polled.get("pending", false)) and Time.get_ticks_msec() < deadline:
			polled = owner.call("poll_v076_military_facility_damage_plan", token, used_lease) as Dictionary
			if bool(polled.get("pending", false)):
				await process_frame
		_expect(not bool(polled.get("pending", true)), kind + ": bounded completed join")
		_expect(bool(polled.get("accepted", false)) == (kind == "valid_empty"), kind + ": only a fresh uncancelled lease accepted")
		_expect(var_to_bytes(owner.call("_v076_facility_damage_plan_authority_values")) == initial, kind + ": full actual authority and counters unchanged")
		_expect(not bool((owner.call("poll_v076_military_facility_damage_plan", token, used_lease) as Dictionary).get("accepted", true)), kind + ": token cannot commit twice")
	# A fresh debug observer may rebuild its cache during the asynchronous wait.
	# The rejected original plan increments attempts; its cache must then be cleared.
	var invalid_intent: Dictionary = _intent("factory", 1, "actual.invalid")
	invalid_intent["damage_amount"] = 0
	var bad_lease: Dictionary = {"flow_instance_id": flow.get_instance_id(), "kernel_tick": 0, "session_sequence": 1, "test_kind": "invalid_cache"}
	var before_values: Dictionary = (owner.call("_v076_facility_damage_plan_authority_values") as Dictionary).duplicate(true)
	var invalid_begin: Dictionary = owner.call("begin_v076_military_facility_damage_plan", [invalid_intent], bad_lease) as Dictionary
	_expect(bool(invalid_begin.get("accepted", false)), "invalid native intent still reaches the complete original worker report")
	if bool(invalid_begin.get("accepted", false)):
		owner.call("debug_snapshot")
		_expect(not (owner.get("_v075_debug_snapshot_cache") as Dictionary).is_empty(), "debug reader rebuilt the prior counter snapshot while pending")
		var failure: Dictionary = {"pending": true}
		var deadline: int = Time.get_ticks_msec() + 30000
		while bool(failure.get("pending", false)) and Time.get_ticks_msec() < deadline:
			failure = owner.call("poll_v076_military_facility_damage_plan", str(invalid_begin.get("plan_token", "")), bad_lease) as Dictionary
			if bool(failure.get("pending", false)):
				await process_frame
		_expect(not bool(failure.get("accepted", true)) and not bool(failure.get("fallback_required", true)), "native rejection is returned once without synchronous duplication")
		var expected_after: Dictionary = before_values.duplicate(true)
		expected_after["attempt_count"] = int(expected_after.get("attempt_count", 0)) + 1
		_expect(var_to_bytes(owner.call("_v076_facility_damage_plan_authority_values")) == var_to_bytes(expected_after), "original failure increments exactly one attempt and preserves all facility authority")
		_expect((owner.get("_v075_debug_snapshot_cache") as Dictionary).is_empty(), "failure invalidates the pending-era cached counters before returning")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", saved_flag)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", saved_map)


func _fixture() -> Dictionary:
	var slots: Array = [
		Facility.build_occupied_slot("region.factory", 11, "factory", "industry", 3, "facility.factory.industry", 2, "player.alpha", 2, 4, 1),
		Facility.build_occupied_slot("region.market", 12, "market", "commerce", 5, "facility.market.commerce", 3, "player.beta", 3, 2, 1),
		Facility.build_occupied_slot("region.warehouse", 13, "warehouse", "shipping", 7, "facility.warehouse.shipping", 7, "player.beta", 2, 5, 1, "sunlit")]
	return PublicCore.lock_batch("batch.facility.plan.fixture", ["player.alpha", "player.beta"], ["player.alpha", "player.beta"], {"player.alpha": [], "player.beta": []}, slots)


func _intent(kind: String, amount: int, key: String) -> Dictionary:
	var industry: String = {"factory": "industry", "market": "commerce", "warehouse": "shipping"}.get(kind, "")
	var generation: int = {"factory": 2, "market": 3, "warehouse": 7}.get(kind, 0)
	return Intent.build("effect.plan." + key, "facility.%s.%s" % [kind, industry], generation, amount, "military_region_assault", "combat.plan." + key)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _finish() -> void:
	var report: Dictionary = {"status": "PASS_COMPONENT_ONLY" if _failures.is_empty() else "FAIL", "checks": _checks, "passed": _checks - _failures.size(), "failures": _failures, "cases": _cases, "natural_gameplay": false, "visual_green": false, "production_green": false}
	var destination: String = OS.get_environment("V076_FACILITY_PLAN_REPORT")
	if not destination.is_empty():
		var file: FileAccess = FileAccess.open(destination, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
	print("V076_FACILITY_DAMAGE_PLAN_WORKER|status=%s|passed=%d|total=%d|failures=%s" % [report["status"], report["passed"], report["checks"], JSON.stringify(_failures)])
	if is_instance_valid(_main):
		_main.queue_free()
	if is_instance_valid(_bench):
		_bench.queue_free()
	quit(0 if _failures.is_empty() else 1)
