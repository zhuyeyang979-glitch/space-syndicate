extends SceneTree
const Reference := preload("res://tests/fixtures/v076_codec_native_fingerprint_reference.gd")
const Candidate := preload("res://tests/fixtures/v076_codec_native_fingerprint_candidate.gd")
const REF_SHA := "9c67bfeef15d4186bf48f01a252d5f5d1344abb8c40f872fc0667f10a451cbb3"
const CAND_SHA := "67f04d7131f2228417948c6b463a3d4d26c3b0b4efe9b4423eac013ebebb4133"

class StringTrap extends RefCounted:
	var calls: int = 0
	func _to_string() -> String:
		calls += 1
		return "trap"

var checks: int = 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _compare(value: Variant, label: String) -> void:
	var before: String = Reference.canonical_json(value)
	for excluded: String in ["", "seal", "missing", "child"]:
		check(Candidate.fingerprint(value, excluded) == Reference.fingerprint(value, excluded), label + " exact fingerprint / " + excluded)
	check(Candidate.canonical_json(value) == before, label + " exact original canonical encoding")
	check(Reference.canonical_json(value) == before, label + " no input mutation")
	if value is Dictionary:
		check(Candidate.seal(value, "seal") == Reference.seal(value, "seal"), label + " original detached seal")
func _run() -> void:
	check(FileAccess.get_sha256("res://tests/fixtures/v076_codec_native_fingerprint_reference.gd") == REF_SHA, "exact baseline fixture bytes")
	check(FileAccess.get_sha256("res://tests/fixtures/v076_codec_native_fingerprint_candidate.gd") == CAND_SHA, "exact candidate fixture bytes")
	var cases: Array = [null, false, true, 0, -1, 9007199254740993, 9223372036854775807, -9223372036854775807 - 1, "", "雪😀", [], {}, [0, {"b": 2, "a": 1}, null], {"": "empty", "Ω": 4, "child": {"z": 8, "a": 9}, "seal": "ignored"}, {"😀": 2, "a": 1}, {"child": [{"x": 1.0}, 1.25, -0.0]}, NAN, INF, -INF, {"child": NAN}, PackedByteArray([1, 2]), {7: "non-string-key"}]
	for i: int in range(cases.size()):
		_compare(cases[i], "case%d" % i)
	var excluded_nonpure: Dictionary = {"seal": RefCounted.new(), "child": 1}
	check(Candidate.fingerprint(excluded_nonpure, "seal").is_empty() and Reference.fingerprint(excluded_nonpure, "seal").is_empty(), "excluded nonpure field still validates before removal")
	var trap := StringTrap.new()
	var trap_key: Dictionary = {}
	trap_key[trap] = 1
	check(Candidate.fingerprint(trap_key).is_empty() and Reference.fingerprint(trap_key).is_empty() and trap.calls == 0, "Object key rejected without to_string callbacks")
	check(Candidate.fingerprint({"child": trap}).is_empty() and Reference.fingerprint({"child": trap}).is_empty() and trap.calls == 0, "Object value rejected without callbacks")
	var read_only: Dictionary = {"child": [{"x": 1}], "seal": "drop"}
	read_only.make_read_only()
	_compare(read_only, "readonly root")
	var shared: Array = [{"slot": 3}]
	var alias: Dictionary = {"a": shared, "child": shared, "seal": "drop"}
	_compare(alias, "internal mutable alias")
	check(is_same(alias["a"], alias["child"]) and is_same(alias["a"], shared), "fingerprint preserves input alias identity")
	var deep: Variant = 1
	for depth: int in range(98):
		deep = [deep]
		if depth >= 93:
			_compare(deep, "depth%d" % (depth + 1))
	var fixture: Dictionary = _large_integer_fixture()
	_compare(fixture, "public observation shaped BMP integer tree")
	var unsealed_fixture: Dictionary = fixture.duplicate(true)
	unsealed_fixture.erase("seal")
	var sealed: Dictionary = Candidate.seal(unsealed_fixture, "seal")
	check(not sealed.is_empty(), "large seal non-vacuous")
	if sealed.get("public_facility_slots") is Array:
		(sealed.get("public_facility_slots") as Array).clear()
	check((fixture.get("public_facility_slots") as Array).size() == 288, "seal output stays deeply detached")
	var worker := Thread.new()
	var worker_reference: String = Reference.fingerprint(fixture, "seal")
	check(worker.start(func() -> String: return Candidate.fingerprint(fixture, "seal")) == OK, "worker started for unchanged complete fallback")
	check(worker.wait_to_finish() == worker_reference, "off-thread fingerprint exact original fallback")
	_timing(fixture)
	print("V076_CODEC_NATIVE_FINGERPRINT_PAIRED|status=%s|checks=%d|failures=%s|" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
func _large_integer_fixture() -> Dictionary:
	var slots: Array = []
	for i: int in range(288):
		slots.append({"slot_id": "slot.%d" % i, "region_id": "region.%d" % (i % 16), "facility_type": "warehouse", "industry_id": "life", "occupied": false, "facility_id": "", "owner_id": "", "rank": 0, "damage_points": 0, "damage_revision": 1, "facility_generation": 1, "slot_generation": 1, "solar_efficiency_state": "sunlit", "public_capacity": 0, "public_ingress_throughput": 0, "public_egress_throughput": 0})
	return {"schema_version": 1, "viewer_id": "player.0", "source_revision": 10, "public_facility_slots": slots, "indexes": {"slots_by_facility_type_and_industry": {"warehouse|life": ["slot.0", "slot.2"]}}, "own_cards": [{"card_instance_id": "card.0", "rank": 1}], "seal": "excluded"}
func _timing(fixture: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	for _iteration: int in range(32):
		Reference.fingerprint(fixture, "seal")
	var old_usec: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for _iteration: int in range(32):
		Candidate.fingerprint(fixture, "seal")
	print(JSON.stringify({"counter": "same_data_codec_fingerprint", "operations": 32, "reference_usec": old_usec, "candidate_usec": Time.get_ticks_usec() - started}))
