extends SceneTree

# E-only derived draft after preserved 057 FAIL. Actual readonly metadata is retained.
# Reference fixture is the complete original helper, not a rewritten oracle.
const Candidate := preload("res://scripts/presentation/v076_batch_combat_maintenance_pending.gd")
const Reference := preload("res://tests/fixtures/v076_batch_maintenance_policy_packet_original_reference.gd")
const NativeOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const NativeMission := preload("res://scripts/v075/military/v075_military_mission_core.gd")
const NativePlan := preload("res://scripts/presentation/v076_facility_damage_plan.gd")
const OWNER_PATH := "res://scripts/v075_runtime/v075_runtime_owner.gd"
const OWNER_SHA := "C1CF5947C75EB315BA7C3FA870B9524F3AF397D0FF5D584F69E3E2C7661A10DB"
const CANDIDATE_PATH := "res://scripts/presentation/v076_batch_combat_maintenance_pending.gd"
const CANDIDATE_SHA := "0A3CEF48E998551593F623A7270B33CDB9BA319117FBBA80EC74FAA0640C688F"
const REFERENCE_PATH := "res://tests/fixtures/v076_batch_maintenance_policy_packet_original_reference.gd"
const REFERENCE_SHA := "5F005EC16F24AD8FA10AEA9A8EA74A9F7382FD4134F15424ABEE5C425285515F"
const MISSION_PATH := "res://scripts/v075/military/v075_military_mission_core.gd"
const MISSION_SHA := "CE8899F979DA72DBEB3C62EC42D2ACBAD9EAF8CD53366C26C35F0037A972442B"
var checks: int = 0
var failures: Array[String] = []
var rows: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func _expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)

func _pair(owner: Node, label: String, expect_nonempty: bool) -> PackedByteArray:
	var before: PackedByteArray = Reference._policy_packet(owner)
	var after: PackedByteArray = Candidate._policy_packet(owner)
	_expect(before == after, label + ": entire actual native policy typed bytes match original")
	_expect(not after.is_empty() if expect_nonempty else after.is_empty(), label + ": original acceptance/rejection retained")
	rows.append({"label": label, "full_bytes_equal": before == after, "original_nonempty": not before.is_empty(), "candidate_nonempty": not after.is_empty(), "bytes": after.size(), "policy_hex_text_sha256": after.hex_encode().sha256_text()})
	return after

func _mission_mutation(owner: Node, probe: RefCounted, field: String) -> void:
	# Read the actual instance dynamically; never use this driver's folded CONST.
	var value: Variant = probe.get(field)
	_expect(value is Array, field + ": actual native constant is Array")
	if not value is Array:
		return
	var alias: Array = value as Array
	# Readonly append rejects, but this engine's actual Array.assign can alter
	# shared constant contents. Never infer mutation from a changed duplicate.
	_expect(alias.is_read_only(), field + ": observed current native constant retains readonly metadata")
	_expect(is_same(alias, probe.get(field)), field + ": actual fresh instance read is the same Native alias")
	var map_before: Variant = (probe.get_script() as Script).get_script_constant_map().get(StringName(field))
	_expect(is_same(alias, map_before), field + ": actual fresh map value is the same Native alias")
	if not is_same(alias, probe.get(field)) or not is_same(alias, map_before):
		return
	rows.append({"label": field + ".actual_alias_metadata", "read_only": alias.is_read_only(), "fresh_instance_same_alias": is_same(alias, probe.get(field)), "fresh_map_same_alias": is_same(alias, map_before)})
	var original: Array = alias.duplicate(true)
	var original_bytes: PackedByteArray = var_to_bytes(alias)
	var before: PackedByteArray = _pair(owner, field + ".warm", true)
	# Modify a detached proposal, then assign it to the actual Native alias.
	# The next two fresh reads must prove the Native policy really changed.
	var changed_fields: Array = original.duplicate(true)
	changed_fields.append("TEST_ONLY_FRESH_POLICY_FIELD")
	alias.assign(changed_fields)
	_expect(alias.is_read_only(), field + ": original readonly metadata remains after actual assignment")
	_expect(var_to_bytes(probe.get(field)) != original_bytes, field + ": fresh dynamic native read observes mutation")
	var reflected: Variant = (probe.get_script() as Script).get_script_constant_map().get(StringName(field))
	_expect(var_to_bytes(reflected) == var_to_bytes(alias), field + ": reflection sees the same actual alias")
	var changed: PackedByteArray = _pair(owner, field + ".changed", true)
	_expect(changed != before, field + ": warm prior packet not reused across invocations")
	alias.assign(original)
	_expect(var_to_bytes(probe.get(field)) == original_bytes, field + ": actual native policy fully restored")
	_expect(_pair(owner, field + ".restored", true) == before, field + ": restored original typed packet regained")
	# Callback-capable/unsupported policy must still fail closed, then restore.
	var unsupported: RefCounted = RefCounted.new()
	var unsupported_fields: Array = original.duplicate(true)
	unsupported_fields.append(unsupported)
	alias.assign(unsupported_fields)
	_expect(var_to_bytes(probe.get(field)) == var_to_bytes(unsupported_fields), field + ": fresh Native actually receives unsupported Object policy")
	_expect(is_same(alias, (probe.get_script() as Script).get_script_constant_map().get(StringName(field))), field + ": unsupported case still uses the actual Native map alias")
	_pair(owner, field + ".object_rejected", false)
	alias.assign(original)
	_expect(var_to_bytes(probe.get(field)) == original_bytes, field + ": Object probe restored actual alias before cleanup")
	_expect(_pair(owner, field + ".object_restored", true) == before, field + ": no stale invalid verdict retained")

func _owner_plan_mismatch(owner: Node, plan: RefCounted) -> void:
	var field: String = "FACILITY_EFFECT_WITNESS_FIELDS"
	var owner_variant: Variant = owner.get(field)
	var plan_variant: Variant = plan.get(field)
	_expect(owner_variant is Array and plan_variant is Array, "native Owner and Plan witness fields visible dynamically")
	if not owner_variant is Array or not plan_variant is Array:
		return
	var actual: Array = owner_variant as Array
	var other: Array = plan_variant as Array
	_expect(actual.is_read_only() and other.is_read_only(), "observed current actual Owner/Plan policy arrays both readonly")
	_expect(not is_same(actual, other), "native Owner/Plan policy arrays are separate actual aliases")
	_expect(is_same(actual, owner.get(field)) and is_same(other, plan.get(field)), "fresh Native Owner/Plan reads retain actual separate aliases")
	var owner_reflected: Variant = (owner.get_script() as Script).get_script_constant_map().get(StringName(field))
	var plan_reflected: Variant = (plan.get_script() as Script).get_script_constant_map().get(StringName(field))
	_expect(is_same(actual, owner_reflected) and is_same(other, plan_reflected), "fresh actual Owner/Plan Script maps retain native aliases")
	if is_same(actual, other) or not is_same(actual, owner_reflected) or not is_same(other, plan_reflected):
		return
	rows.append({"label": "owner_plan.actual_alias_metadata", "owner_read_only": actual.is_read_only(), "plan_read_only": other.is_read_only(), "owner_map_same_alias": is_same(actual, owner_reflected), "plan_map_same_alias": is_same(other, plan_reflected)})
	var saved: Array = actual.duplicate(true)
	var other_bytes: PackedByteArray = var_to_bytes(other)
	var baseline: PackedByteArray = _pair(owner, "owner_plan.warm", true)
	var changed_fields: Array = saved.duplicate(true)
	changed_fields.append("TEST_ONLY_OWNER_PLAN_MISMATCH")
	actual.assign(changed_fields)
	_expect(var_to_bytes(owner.get(field)) == var_to_bytes(changed_fields), "fresh actual Owner policy really changes through alias assign")
	_expect(var_to_bytes((owner.get_script() as Script).get_script_constant_map().get(StringName(field))) == var_to_bytes(changed_fields), "fresh actual Owner map observes the changed native policy")
	_expect(actual.is_read_only(), "actual Owner readonly metadata remains after assignment")
	_expect(var_to_bytes(plan.get(field)) == other_bytes, "actual Plan left unchanged by Owner-only mutation")
	_pair(owner, "owner_plan.mismatch_rejected", false)
	actual.assign(saved)
	_expect(var_to_bytes(owner.get(field)) == var_to_bytes(saved), "actual Owner complete field alias restored")
	_expect(_pair(owner, "owner_plan.restored", true) == baseline, "original Owner/Plan parity restored without stale verdict")

func run() -> void:
	var bindings: Dictionary = {OWNER_PATH: OWNER_SHA, CANDIDATE_PATH: CANDIDATE_SHA, REFERENCE_PATH: REFERENCE_SHA, MISSION_PATH: MISSION_SHA}
	for path: String in bindings:
		_expect(not FileAccess.get_file_as_bytes(path).is_empty(), "nonempty complete byte read available " + path)
		_expect(FileAccess.get_file_as_string(path).sha256_text().to_upper() == bindings[path], "exact current source bound " + path)
	if failures.is_empty():
		var owner: Node = NativeOwner.new()
		var mission: RefCounted = NativeMission.new()
		var plan: RefCounted = NativePlan.new()
		_pair(owner, "initial_actual_native", true)
		for field: String in ["REQUEST_FIELDS", "LOCK_FIELDS", "RECEIPT_FIELDS"]:
			_mission_mutation(owner, mission, field)
		_owner_plan_mismatch(owner, plan)
		owner.free()
	for path: String in bindings:
		_expect(FileAccess.get_file_as_string(path).sha256_text().to_upper() == bindings[path], "all bound native source bytes unchanged after mutations " + path)
	var report: Dictionary = {"schema": "V076MaintenanceFreshWholePolicyPacketReadonlyAssignPairV2", "status": "PASS" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures, "rows": rows, "source_bindings": bindings, "natural_gameplay": false, "visual_acceptance": false, "frame_performance": false, "scope": "Actual Native Owner/Mission/Plan instances and complete original helper policy serializer. Native readonly metadata remains unchanged; assign is accepted only when fresh instance/map bytes prove actual shared Native contents changed. All original policy bytes restored synchronously before cleanup; no scene/input/clock/tick/save mutation.", "NOT_COVERED": ["Authoritative full maintenance flow parity", "Natural long frames", "Off-main-thread simultaneous policy writes", "Hot-reload within a single synchronous call"]}
	var output: String = OS.get_environment("V076_MAINTENANCE_POLICY_PACKET_REPORT_PATH")
	_expect(not output.is_empty() and output.is_absolute_path(), "explicit absolute guarded E report path")
	var text: String = JSON.stringify(report) + "\n"
	_expect(text.to_utf8_buffer().size() <= 64 * 1024, "small report bounded to 64 KiB")
	if not output.is_empty() and output.is_absolute_path() and text.to_utf8_buffer().size() <= 64 * 1024:
		var file: FileAccess = FileAccess.open(output, FileAccess.WRITE)
		_expect(file != null, "report writable")
		if file != null:
			file.store_string(text)
			file.close()
			_expect(FileAccess.get_file_as_string(output) == text, "complete report byte readback")
	print("V076_MAINTENANCE_FRESH_WHOLE_POLICY_PACKET_READONLY_ASSIGN|status=%s|checks=%d|failures=%s|natural_gameplay=false|frame_performance=false" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)