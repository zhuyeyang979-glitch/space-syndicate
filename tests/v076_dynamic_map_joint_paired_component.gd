extends SceneTree

const Candidate := preload("res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd")
const Reference := preload("res://tests/fixtures/v076_dynamic_map_joint_reference.gd")
const Codec := preload("res://scripts/v07_adapters/v07_canonical_data_codec.gd")
const Actual := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const REFERENCE_PATH := "res://tests/fixtures/v076_dynamic_map_joint_reference.gd"
const REFERENCE_SHA := "B7858406C65E7B443A206AEF8E5352DFD4CF49A270DCA17283D7353118176267"
const OWNER_SHA := "60D9EFA04654CD48E1B962F5FE9FA4D5EBDD6697F63CAD8927162977E31598DE"
const CANDIDATE_SHA := "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD"
const ADAPTER_PATH := "res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd"
const CODEC_PATH := "res://scripts/v07_adapters/v07_canonical_data_codec.gd"

class Probe:
	extends RefCounted
	var string_reads := 0
	func _to_string() -> String:
		string_reads += 1
		return "opponent_hand"

class Derived:
	extends V074AIDynamicMapAdapter

var checks := 0
var failures: Array[String] = []
var injected_calls := 0
var host: Node
var owner: Node
var actor_id := "player.1"
var actual_sources: Dictionary = {}
var valid_observation: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func _finish() -> void:
	print("V076_DYNAMIC_MAP_JOINT_PAIRED|status=" + ("PASS" if failures.is_empty() else "FAIL") + "|checks=" + str(checks) + "|details=" + JSON.stringify({"failures": failures, "source_sha": CANDIDATE_SHA, "counts": Candidate.native_joint_validation_counters()}, "", true))
	if is_instance_valid(host):
		host.free()
	quit(0 if failures.is_empty() else 1)

func _run() -> void:
	var bound := FileAccess.get_sha256(ADAPTER_PATH).to_upper() == CANDIDATE_SHA and FileAccess.get_sha256(REFERENCE_PATH).to_upper() == REFERENCE_SHA and FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper() == OWNER_SHA
	_expect(bound, "actual selected complete Adapter/Reference/Owner source binding")
	if not bound:
		_finish()
		return
	host = Node.new()
	root.add_child(host)
	owner = Actual.new()
	host.add_child(owner)
	var combat: Node = Combat.new()
	host.add_child(combat)
	var binding: Variant = owner.call("bind_combat_owner", combat)
	var genesis: Variant = owner.call("start_new_game", 8, 901626424, true, false, {"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	var started: bool = binding is Dictionary and genesis is Dictionary and bool(binding.get("accepted", false)) and bool(genesis.get("accepted", false))
	_expect(started, "actual production Combat binding and verified 8p16 genesis")
	if not started:
		_finish()
		return
	actor_id = str((owner.get("_player_ids") as Array)[1])
	var revision := maxi(1, int(owner.get("_batch_number")))
	var receipt: Variant = owner.call("_ai_map_receipt")
	var slots: Variant = owner.call("_ai_public_facility_slots")
	var legal: Variant = owner.call("_ai_legal_actions", actor_id)
	var cards: Variant = owner.call("_ai_own_cards", actor_id)
	var shapes: bool = receipt is Dictionary and not receipt.is_empty() and slots is Array and not slots.is_empty() and legal is Array and not legal.is_empty() and cards is Array and not cards.is_empty()
	_expect(shapes, "actual V074 four source producers supply nonempty typed collections")
	if not shapes:
		_finish()
		return
	actual_sources = {"map_receipt": receipt, "public_facilities": {"schema_version": 1, "source_revision": revision, "public_facility_slots": slots}, "legal_targets": {"schema_version": 1, "source_revision": revision, "authorized_legal_actions": legal}, "own_private_facts": {"schema_version": 1, "source_revision": revision, "viewer_id": actor_id, "own_cards": cards}}
	_test_adapt(16)
	if valid_observation.is_empty():
		_finish()
		return
	_test_rejected_sources()
	_test_scalar_depth_and_key_negatives()
	_test_observation_negatives()
	_test_source_fallback()
	_test_derived_and_thread()
	_test_reflective_setter()
	_finish()

func _adapt(adapter: RefCounted, sources: Dictionary) -> Dictionary:
	return adapter.call("adapt", actor_id, sources.map_receipt, sources.public_facilities, sources.legal_targets, sources.own_private_facts) as Dictionary

func _test_adapt(region_count: int) -> void:
	var sources: Dictionary = actual_sources.duplicate(true)
	var before_bytes: PackedByteArray = var_to_bytes(sources)
	var old: RefCounted = Reference.new()
	var current: RefCounted = Candidate.new()
	var old_observation: Dictionary = _adapt(old, sources)
	var before: Dictionary = Candidate.native_joint_validation_counters()
	var observation: Dictionary = _adapt(current, sources)
	var after: Dictionary = Candidate.native_joint_validation_counters()
	var complete: bool = not old_observation.is_empty() and not observation.is_empty() and observation.get("public_facility_slots") is Array and observation.get("own_cards") is Array and observation.get("indexes") is Dictionary
	_expect(complete, "%d complete observations accepted with safe collection shape" % region_count)
	if not complete:
		return
	valid_observation = observation.duplicate(true)
	_expect(int(after.fusion_count) - int(before.fusion_count) == 7 and int(after.fallback_count) == int(before.fallback_count), "%d actual adapt path hits all seven fusion checks" % region_count)
	_expect(var_to_bytes(old_observation) == var_to_bytes(observation), "%d complete ordered typed observation bytes equal" % region_count)
	_expect(Codec.canonical_json(old_observation) == Codec.canonical_json(observation), "%d exact canonical output equal" % region_count)
	_expect(var_to_bytes(old.call("debug_snapshot")) == var_to_bytes(current.call("debug_snapshot")), "%d complete adapter semantic diagnostics equal" % region_count)
	_expect(var_to_bytes(sources) == before_bytes, "%d complete typed input unchanged" % region_count)
	var old_report: Dictionary = Reference.validation_report(old_observation)
	var current_report: Dictionary = Candidate.validation_report(observation)
	_expect(var_to_bytes(old_report) == var_to_bytes(current_report) and bool(current_report.get("valid", false)), "%d public static final validator remains original fallback" % region_count)

func _rejected_pair(sources: Dictionary, label: String) -> void:
	var old: RefCounted = Reference.new()
	var current: RefCounted = Candidate.new()
	var expected: Dictionary = _adapt(old, sources)
	var actual: Dictionary = _adapt(current, sources)
	_expect(expected.is_empty() and actual.is_empty(), label + " rejects both")
	_expect(var_to_bytes(old.call("debug_snapshot")) == var_to_bytes(current.call("debug_snapshot")), label + " original first reason and all semantic counters equal")

func _test_rejected_sources() -> void:
	var sources: Dictionary = actual_sources.duplicate(true)
	sources.legal_targets.authorized_legal_actions[0].card_definition_id = "wrong.definition"
	_rejected_pair(sources, "card binding")
	sources = actual_sources.duplicate(true)
	sources.public_facilities.public_facility_slots[0].solar_efficiency_state = "unknown"
	_rejected_pair(sources, "solar binding")
	sources = actual_sources.duplicate(true)
	sources.own_private_facts.own_cards.append(sources.own_private_facts.own_cards[0].duplicate(true))
	_rejected_pair(sources, "own card duplicate")
	sources = actual_sources.duplicate(true)
	sources.map_receipt["opponent_hand"] = []
	_rejected_pair(sources, "integration privacy")
	var probe := Probe.new()
	sources = actual_sources.duplicate(true)
	sources.map_receipt["opponent_hand"] = []
	sources.map_receipt["later_object"] = probe
	_rejected_pair(sources, "pure failure outranks earlier privacy key")
	_expect(probe.string_reads == 0, "pure rejection never calls Object.to_string")

func _expected_reason(value: Variant) -> String:
	if not Codec.is_pure_data(value):
		return "pure"
	return "privacy" if Reference._contains_forbidden_key(value) else ""

func _compare_scan(owner: RefCounted, value: Variant, label: String) -> void:
	var expected: String = _expected_reason(value)
	var actual: String = Candidate._pure_privacy_reason(value, "pure", "privacy", owner)
	_expect(expected == actual, label + " full current tree original pure/privacy reason equal")

func _nested(depth: int) -> Variant:
	var value: Variant = 0
	for _index in range(depth):
		value = [value]
	return value

func _test_scalar_depth_and_key_negatives() -> void:
	var owner: RefCounted = Candidate.new()
	for value: Variant in [null, true, -9223372036854775807, "astral key: 🛰", 1.25, -0.0, INF, NAN, {"safe": [1, null, 2.5]}, {"OpPoNeNt_HaNd": []}, _nested(96), _nested(97), PackedByteArray([1, 2])]:
		_compare_scan(owner, value, "scalar/depth/type")
	var probe := Probe.new()
	var object_key: Dictionary = {probe: 0, "opponent_hand": []}
	_compare_scan(owner, object_key, "Object dictionary key")
	_expect(probe.string_reads == 0, "Object dictionary key never calls to_string")
	var name_key: Dictionary = {StringName("safe"): 0}
	_compare_scan(owner, name_key, "StringName dictionary key")
	var data: Dictionary = {"safe": 1}
	_compare_scan(owner, data, "current input first read")
	data["private_assets"] = {}
	_compare_scan(owner, data, "same identity changed current tree")

func _test_observation_negatives() -> void:
	for field: String in ["observation_fingerprint", "map_fingerprint", "viewer_id", "visibility_scope_id", "source_revisions", "index_stats", "extra_field", "opponent_hand"]:
		var changed: Dictionary = valid_observation.duplicate(true)
		if field == "source_revisions" or field == "index_stats":
			changed[field] = {}
		elif field == "opponent_hand":
			changed[field] = []
		else:
			changed[field] = "invalid"
		var expected: Dictionary = Reference.validation_report(changed)
		var actual: Dictionary = Candidate.validation_report(changed, Candidate.new())
		_expect(not bool(actual.get("valid", false)) and var_to_bytes(expected) == var_to_bytes(actual), "final observation field/privacy/seal/context invalid: " + field)

func _test_source_fallback() -> void:
	var owner: RefCounted = Candidate.new()
	for path: String in [ADAPTER_PATH, CODEC_PATH]:
		var program: Script = load(path) as Script
		var source: String = program.source_code
		program.source_code = source + "\n# joint closed source negative marker\n"
		var before: Dictionary = Candidate.native_joint_validation_counters()
		var result: String = Candidate._pure_privacy_reason({"safe": 1}, "pure", "privacy", owner)
		var after: Dictionary = Candidate.native_joint_validation_counters()
		program.source_code = source
		_expect(result.is_empty() and int(after.fusion_count) == int(before.fusion_count) and int(after.fallback_count) == int(before.fallback_count) + 1, path + " changed source forces original two-pass path")
		var restored_before: Dictionary = Candidate.native_joint_validation_counters()
		Candidate._pure_privacy_reason({"safe": 1}, "pure", "privacy", owner)
		var restored_after: Dictionary = Candidate.native_joint_validation_counters()
		_expect(int(restored_after.fusion_count) == int(restored_before.fusion_count) + 1, path + " restored exact source permits full fresh fusion")

func _thread_scan(owner: RefCounted) -> String:
	return Candidate._pure_privacy_reason({"safe": [1, null]}, "pure", "privacy", owner)

func _test_derived_and_thread() -> void:
	var sources: Dictionary = actual_sources.duplicate(true)
	var derived := Derived.new()
	var before: Dictionary = Candidate.native_joint_validation_counters()
	var actual: Dictionary = _adapt(derived, sources)
	var after: Dictionary = Candidate.native_joint_validation_counters()
	var old: RefCounted = Reference.new()
	_expect(var_to_bytes(actual) == var_to_bytes(_adapt(old, sources)), "derived output retains full original typed contract")
	_expect(int(after.fusion_count) == int(before.fusion_count) and int(after.fallback_count) == int(before.fallback_count) + 7, "derived takes all original double scans")
	var thread := Thread.new()
	var native: RefCounted = Candidate.new()
	before = Candidate.native_joint_validation_counters()
	var started: Error = thread.start(_thread_scan.bind(native))
	_expect(started == OK, "off-main read probe started")
	if started == OK:
		var returned: Variant = thread.wait_to_finish()
		after = Candidate.native_joint_validation_counters()
		_expect(returned == "" and int(after.fusion_count) == int(before.fusion_count) and int(after.fallback_count) == int(before.fallback_count) + 1, "off-main complete original two-pass fallback")

func _injected() -> bool:
	injected_calls += 1
	return true

func _test_reflective_setter() -> void:
	Candidate._native_joint_source_guard = Callable(self, "_injected")
	var owner: RefCounted = Candidate.new()
	var result: String = Candidate._pure_privacy_reason({"safe": 0}, "pure", "privacy", owner)
	_expect(result.is_empty() and injected_calls == 0, "source guard setter rejects caller Callable and issues own closed factory")
