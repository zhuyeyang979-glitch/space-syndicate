extends SceneTree

# Detached component and timing qualification; actual natural gameplay remains required.
const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Legacy := preload("res://tests/fixtures/v076_unused_facility_refresh_legacy.gd")
const Derived := preload("res://tests/fixtures/v076_unused_facility_refresh_derived.gd")
const PostFault := preload("res://tests/fixtures/v076_unused_facility_refresh_post_fault.gd")
const LegacyPostFault := preload("res://tests/fixtures/v076_unused_facility_refresh_legacy_post_fault.gd")
const PublicCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Types := preload("res://scripts/v074/facility/v074_facility_type_registry.gd")
const Intent := preload("res://scripts/v075/combat/facility_combat_damage_intent_v1.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const OWNER_SHA := "4E2FC0A2289538DD6F9E02141ABA14CB9EF48009673A8E05050B82EB3869BAA5"
const SOURCES: Dictionary = {
	"res://tests/fixtures/v076_unused_facility_refresh_legacy.gd": "6A17BA4A3637E1D0C16C2C62E39671B037DE530FB866C2228E350B4A196970A9",
	"res://scripts/presentation/v076_facility_damage_plan.gd": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816",
	"res://scripts/presentation/v076_facility_damage_plan_worker_job.gd": "F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881",
	"res://scripts/v075/runtime/v075_public_action_batch_core.gd": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994",
	"res://scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
	"res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285",
	"res://scripts/v074/facility/v074_facility_type_registry.gd": "4801EB041311ECF8B5D7616E58CCA49E7B1D98B14380D2F49FF1F966871250FF",
	"res://scripts/presentation/v076_frozen_native_read_context.gd": "06230B18B4328368229ADB8E1542A9C13F4A01B84A4A7E67E4F858E8F58201A5",
	"res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd": "51E53C6C79B48B9057BF311ADBFB5DDE254DD4329A3FFA9A1CB0F46040EFEF6E",
	"res://scripts/v075/combat/facility_combat_damage_intent_v1.gd": "FA8778EF542C8422E01C37C576505652862A01E170A7D031A98CD35F4570F83B",
}
const AUTHORITY_FIELDS: Array[String] = [
	"_facility_state", "_asset_state", "_processed_facility_damage_intents", "_facility_effect_commit_witness", "_facility_damage_bridge_state",
	"_facility_effect_attempt_count", "_facility_effect_replay_count", "_facility_effect_duplicate_commit_count", "_facility_effect_identity_collision_count", "_facility_effect_orphan_replay_count", "_combat_facility_damage_receipt_count", "_combat_facility_damage_fizzle_count", "_v075_debug_snapshot_cache",
]
var _checks: int = 0
var _failures: Array[String] = []
var _cases: Array[Dictionary] = []
var _benchmarks: Array[Dictionary] = []

class RollbackPort extends Node:
	var calls: int = 0
	func rollback_checkpoint(_checkpoint: Dictionary) -> Dictionary:
		calls += 1
		return {"accepted": true, "reason_code": "test_combat_checkpoint_restored"}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_expect(FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper() == OWNER_SHA, "exact final Owner source binding")
	for path: String in SOURCES:
		_expect(FileAccess.get_sha256(path).to_upper() == SOURCES[path], "exact dependency/legacy binding " + path)
	var initial: Dictionary = _fixture(3)
	_expect(not initial.is_empty() and bool(PublicCore.validation_report(initial).get("valid", false)), "actual native three-facility fixture validates")
	var triple: Array = _intents(0, 3, "triple")
	for intent: Dictionary in triple:
		_expect(bool(Intent.validation_report(intent).get("valid", false)), "actual collateral intent validates")
	if initial.is_empty():
		_finish()
		return
	var native: Node = Owner.new()
	var derived: Node = Derived.new()
	_expect(bool(native.call("_v076_can_omit_unused_facility_refresh")), "fresh native code and warmed warehouse qualify")
	_expect(derived.get_script() != Owner, "derived caller fails external exact-identity gate even if it overrides helper true")
	_test_guard_drift(native)
	native.free()
	derived.free()
	_paired(initial, [], {}, "empty gate")
	var committed: Dictionary = _paired(initial, triple, {}, "three legal sequential factory/market/warehouse collateral")
	var cold_catalog: Dictionary = Warehouse._catalog_cache.duplicate(true)
	Warehouse._catalog_cache = {}
	_paired(initial, triple, {}, "warehouse cold cache (initial native validation warms policy)", Owner, Legacy, true)
	Warehouse._catalog_cache = cold_catalog
	_paired(initial, triple, {}, "warehouse warmed cache")
	_paired(initial, [triple[0], (triple[0] as Dictionary).duplicate(true)], {}, "within-boundary exact replay")
	if not committed.is_empty() and bool((committed.get("result") as Dictionary).get("accepted", false)):
		var next: Dictionary = (committed.get("result") as Dictionary).get("public_batch_state") as Dictionary
		var seed: Dictionary = committed.get("authority") as Dictionary
		_paired(next, triple, seed, "cross-boundary replay and prior ledger")
		_paired(next, [_intent(0, 2, "triple.0")], seed, "identity collision same receipt key changed intent")
		var no_witness: Dictionary = seed.duplicate(true)
		no_witness["_facility_effect_commit_witness"] = {}
		_paired(next, triple, no_witness, "missing witness pre-integrity rejection")
		var damaged: Dictionary = seed.duplicate(true)
		var journal: Dictionary = damaged.get("_processed_facility_damage_intents") as Dictionary
		if not journal.is_empty():
			(journal.get(journal.keys()[0]) as Dictionary)["fingerprint"] = "0".repeat(64)
			_paired(next, triple, damaged, "tampered ledger pre-integrity rejection")
	var invalid: Dictionary = (triple[0] as Dictionary).duplicate(true)
	invalid["damage_amount"] = 0
	_paired(initial, [triple[0], invalid], {}, "later invalid intent rolls back uncommitted staged ledgers")
	_paired(initial, [Intent.build("effect.unused.missing", "facility.unused.missing", 1, 1, "military_region_assault", "combat.unused.missing")], {}, "missing target zero-damage fizzle")
	_paired(initial, [Intent.build("effect.unused.stale", "facility.unused.0", 999, 1, "military_region_assault", "combat.unused.stale")], {}, "stale generation zero-damage fizzle")
	_paired(initial, [_intent(0, 20, "destroy"), _intent(0, 1, "after_destroy")], {}, "destruction then ordered fizzle")
	var corrupt: Dictionary = initial.duplicate(true)
	corrupt["state_fingerprint"] = "0".repeat(64)
	_paired(corrupt, triple, {}, "invalid Public seal retains initial rejection")
	_paired(initial, triple, {}, "derived caller original path", Derived)
	var post: Dictionary = _paired(initial, triple, {}, "derived fallback forced final integrity failure", PostFault, LegacyPostFault)
	_expect(not bool((post.get("result", {}) as Dictionary).get("accepted", true)), "forced post-integrity rejection remains authoritative")
	_test_rollback(initial, triple)
	_benchmark(initial, triple, {}, "three valid collateral")
	var many: Dictionary = _fixture(24)
	_expect(bool(PublicCore.validation_report(many).get("valid", false)), "larger twenty-four-slot fixture validates")
	var history: Dictionary = _paired(many, _intents(0, 12, "history"), {}, "twelve actual committed intents acquire history")
	if bool((history.get("result", {}) as Dictionary).get("accepted", false)):
		var with_history: Dictionary = (history.get("result") as Dictionary).get("public_batch_state") as Dictionary
		var seed: Dictionary = history.get("authority") as Dictionary
		_benchmark(with_history, _intents(12, 12, "many"), seed, "twelve collateral with twelve actual committed histories")
	_finish()

func _test_guard_drift(native: Node) -> void:
	for program: Script in [Owner as Script, PublicCore as Script, Facility as Script, Warehouse as Script, Types as Script, Frozen as Script]:
		var saved: String = program.source_code
		program.source_code = saved + "\n# unsupported source drift probe\n"
		_expect(not bool(native.call("_v076_can_omit_unused_facility_refresh")), "fresh source drift disables omission " + program.resource_path)
		program.source_code = saved
	var saved_catalog: Dictionary = Warehouse._catalog_cache
	Warehouse._catalog_cache = {}
	_expect(not bool(native.call("_v076_can_omit_unused_facility_refresh")), "cold policy retains original getter")
	Warehouse._catalog_cache = saved_catalog.duplicate(true)
	Warehouse._catalog_cache["commercial_art_key"] = 17
	_expect(not bool(native.call("_v076_can_omit_unused_facility_refresh")), "unsupported policy shape retains original getter")
	Warehouse._catalog_cache = saved_catalog
	var thread: Thread = Thread.new()
	var guard_task: Callable = func() -> bool:
		return bool(native.call("_v076_can_omit_unused_facility_refresh"))
	var started: Error = thread.start(guard_task)
	_expect(started == OK, "off-thread guard probe starts")
	if started == OK:
		_expect(not bool(thread.wait_to_finish()), "off-thread returns fallback before any source/resource access")
	_expect(bool(native.call("_v076_can_omit_unused_facility_refresh")), "native guard recovers after exact source and policy restoration")

func _new_owner(script: Script, state: Dictionary, seed: Dictionary) -> Node:
	var owner: Node = script.new()
	owner.set("_facility_state", state.duplicate(true))
	for field: String in seed:
		if field != "_facility_state":
			var value: Variant = seed[field]
			owner.set(field, value.duplicate(true) if value is Dictionary or value is Array else value)
	return owner

func _authority(owner: Node) -> Dictionary:
	var values: Dictionary = {}
	for field: String in AUTHORITY_FIELDS:
		var value: Variant = owner.get(field)
		values[field] = value.duplicate(true) if value is Dictionary or value is Array else value
	return values

func _paired(state: Dictionary, intents: Array, seed: Dictionary, label: String, candidate_script: Script = Owner, legacy_script: Script = Legacy, cold: bool = false) -> Dictionary:
	var original: Node = _new_owner(legacy_script, state, seed)
	var candidate: Node = _new_owner(candidate_script, state, seed)
	var before_input: PackedByteArray = var_to_bytes([state, intents, seed])
	if cold:
		Warehouse._catalog_cache = {}
	var begin: int = Time.get_ticks_usec()
	var expected: Dictionary = original.call("_apply_facility_damage_intents", state.duplicate(true), intents.duplicate(true)) as Dictionary
	var original_usec: int = Time.get_ticks_usec() - begin
	var expected_policy: PackedByteArray = var_to_bytes(Warehouse._catalog_cache)
	if cold:
		Warehouse._catalog_cache = {}
	begin = Time.get_ticks_usec()
	var actual: Dictionary = candidate.call("_apply_facility_damage_intents", state.duplicate(true), intents.duplicate(true)) as Dictionary
	var candidate_usec: int = Time.get_ticks_usec() - begin
	var expected_tuple: Array = [expected, _authority(original), original.call("_capture_combat_transaction_state")]
	var actual_tuple: Array = [actual, _authority(candidate), candidate.call("_capture_combat_transaction_state")]
	_expect(var_to_bytes(actual_tuple) == var_to_bytes(expected_tuple), label + ": complete typed result/receipt order/seals/authority/counters/checkpoint equality")
	_expect(JSON.stringify(actual_tuple) == JSON.stringify(expected_tuple), label + ": JSON equality")
	_expect(var_to_bytes(Warehouse._catalog_cache) == expected_policy, label + ": warehouse dependency side effects equal")
	_expect(var_to_bytes([state, intents, seed]) == before_input, label + ": caller inputs unchanged")
	_cases.append({"label": label, "accepted": actual.get("accepted", false), "reason_code": actual.get("reason_code", ""), "legacy_usec": original_usec, "candidate_usec": candidate_usec, "receipt_count": (actual.get("receipts", []) as Array).size()})
	var output: Dictionary = {"result": actual, "authority": _authority(candidate)}
	original.free()
	candidate.free()
	return output

func _test_rollback(state: Dictionary, intents: Array) -> void:
	var snapshots: Array = []
	for script: Script in [Legacy as Script, Owner as Script]:
		var owner: Node = _new_owner(script, state, {})
		var port: Node = RollbackPort.new()
		owner.add_child(port)
		owner.set("_combat_owner", port)
		var checkpoint: Dictionary = owner.call("_capture_combat_transaction_state") as Dictionary
		var applied: Dictionary = owner.call("_apply_facility_damage_intents", state.duplicate(true), intents.duplicate(true)) as Dictionary
		_expect(bool(applied.get("accepted", false)), "rollback fixture first commits actual damage ledgers")
		var failure: Dictionary = {"accepted": false, "reason_code": "test_later_maintenance_failure"}
		var restored: Dictionary = owner.call("_fail_after_maintenance_rollback", failure, {}, checkpoint) as Dictionary
		_expect(var_to_bytes(restored) == var_to_bytes(failure) and port.get("calls") == 1, "original maintenance rollback dispatcher preserved (fixture combat port)")
		_expect(var_to_bytes(owner.call("_capture_combat_transaction_state")) == var_to_bytes(checkpoint), "actual Owner checkpoint restores committed bridge/receipts/witness/counters/history")
		var reapplied: Dictionary = owner.call("_apply_facility_damage_intents", state.duplicate(true), intents.duplicate(true)) as Dictionary
		_expect(var_to_bytes(reapplied) == var_to_bytes(applied), "identical post-rollback reapply has exact original ordered receipts/seals and no stale proof")
		snapshots.append(_authority(owner))
		owner.free()
	_expect(var_to_bytes(snapshots[0]) == var_to_bytes(snapshots[1]), "legacy/candidate rollback authority and non-rollback attempt counters equal")

func _benchmark(state: Dictionary, intents: Array, seed: Dictionary, label: String) -> void:
	var repeats: int = 3
	var configured: String = OS.get_environment("V076_UNUSED_REFRESH_BENCH_REPEATS")
	if configured.is_valid_int():
		repeats = clampi(configured.to_int(), 1, 9)
	var legacy_times: Array[int] = []
	var candidate_times: Array[int] = []
	for index in range(repeats):
		# Alternate measurement order; every repetition starts from identical validated authority.
		var scripts: Array = [Legacy, Owner] if index % 2 == 0 else [Owner, Legacy]
		var tuple_by_kind: Dictionary = {}
		for script: Script in scripts:
			var owner: Node = _new_owner(script, state, seed)
			var begin: int = Time.get_ticks_usec()
			var result: Dictionary = owner.call("_apply_facility_damage_intents", state.duplicate(true), intents.duplicate(true)) as Dictionary
			var elapsed: int = Time.get_ticks_usec() - begin
			var kind: String = "legacy" if script == Legacy else "candidate"
			tuple_by_kind[kind] = [result, _authority(owner), owner.call("_capture_combat_transaction_state")]
			if script == Legacy:
				legacy_times.append(elapsed)
			else:
				candidate_times.append(elapsed)
			_expect(bool(result.get("accepted", false)), label + ": benchmark actual intent batch accepted")
			owner.free()
		_expect(var_to_bytes(tuple_by_kind["legacy"]) == var_to_bytes(tuple_by_kind["candidate"]), label + ": each timed pair retains complete typed equivalence")
	legacy_times.sort()
	candidate_times.sort()
	var legacy_median: int = legacy_times[int(legacy_times.size() / 2)]
	var candidate_median: int = candidate_times[int(candidate_times.size() / 2)]
	_benchmarks.append({"label": label, "intents": intents.size(), "history_commits": (seed.get("_processed_facility_damage_intents", {}) as Dictionary).size(), "repeats": repeats, "legacy_usec": legacy_times, "candidate_usec": candidate_times, "legacy_median_usec": legacy_median, "candidate_median_usec": candidate_median, "saved_usec": legacy_median - candidate_median, "saved_fraction": float(legacy_median - candidate_median) / maxf(1.0, float(legacy_median))})

func _fixture(count: int) -> Dictionary:
	var slots: Array = []
	for index in range(count):
		var kind: String = ["factory", "market", "warehouse"][index % 3]
		var industry: String = {"factory": "industry", "market": "commerce", "warehouse": "shipping"}.get(kind)
		slots.append(Facility.build_occupied_slot("region.unused.%d" % index, index + 11, kind, industry, index + 3, "facility.unused.%d" % index, index + 2, "player.alpha" if index % 2 == 0 else "player.beta", 3, 1, 1, "sunlit"))
	return PublicCore.lock_batch("batch.unused.facility.fixture", ["player.alpha", "player.beta"], ["player.alpha", "player.beta"], {"player.alpha": [], "player.beta": []}, slots)

func _intent(index: int, amount: int, key: String) -> Dictionary:
	return Intent.build("effect.unused." + key, "facility.unused.%d" % index, index + 2, amount, "military_region_assault", "combat.unused." + key)

func _intents(start: int, count: int, prefix: String) -> Array:
	var result: Array = []
	for index in range(start, start + count):
		result.append(_intent(index, 1, "%s.%d" % [prefix, index]))
	return result

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error(label)

func _finish() -> void:
	var report: Dictionary = {"status": "PASS_COMPONENT_ONLY" if _failures.is_empty() else "FAIL", "checks": _checks, "passed": _checks - _failures.size(), "failures": _failures, "cases": _cases, "benchmarks": _benchmarks, "natural_gameplay": false, "maintenance_combat_rollback_port": "fixture (Owner restore and dispatcher actual)", "production_green": false, "fps_claim": false}
	var destination: String = OS.get_environment("V076_UNUSED_REFRESH_REPORT")
	if not destination.is_empty():
		var file: FileAccess = FileAccess.open(destination, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
	print("V076_UNUSED_FACILITY_REFRESH|status=%s|passed=%d|total=%d|benchmarks=%s|failures=%s" % [report["status"], report["passed"], report["checks"], JSON.stringify(_benchmarks), JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
