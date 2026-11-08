extends SceneTree

# Exact encoding and detached component behavior qualification only.
# No fixture is admitted into Main; this test never claims gameplay or FPS.
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Intent := preload("res://scripts/v075/combat/facility_combat_damage_intent_v1.gd")
const SOURCE_ROOT := "E:/SpaceSyndicateData/development/20261003/facility-atomic-hotspot-minimum-v1"
const ORIGINAL_SHA := "51E53C6C79B48B9057BF311ADBFB5DDE254DD4329A3FFA9A1CB0F46040EFEF6E"
const CANDIDATE_SHA := "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A"
var _old: Script
var _new: Script
var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []
var _domains: Dictionary = {"eligible": 0, "fallback": 0}
var _root_path: String = ""


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--evidence-root="):
			_root_path = arg.trim_prefix("--evidence-root=").replace("\\", "/")
	_expect(_root_path.begins_with("E:/SpaceSyndicateData/evidence/"), "explicit E evidence root required")
	if not _failures.is_empty():
		_finish()
		return
	var old_path: String = SOURCE_ROOT + "/bridge_original_reference.gd"
	var new_path: String = SOURCE_ROOT + "/bridge_integer_json_candidate.gd"
	_expect(FileAccess.get_sha256(old_path).to_upper() == ORIGINAL_SHA, "exact original physical byte source bound")
	_expect(FileAccess.get_sha256(new_path).to_upper() == CANDIDATE_SHA, "exact independent candidate physical byte source bound")
	_expect(FileAccess.get_sha256("res://scripts/v074/facility/v074_facility_runtime_core.gd").to_upper() == "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F", "same compiled facility core used by both paths")
	_old = _compile(old_path)
	_new = _compile(new_path)
	if _old == null or _new == null or not _failures.is_empty():
		_finish()
		return
	_test_encodings()
	await process_frame
	_test_transitions()
	_finish()


func _compile(path: String) -> Script:
	var source: String = FileAccess.get_file_as_string(path)
	var script: GDScript = GDScript.new()
	# Only disambiguate the global class name; all methods and native preloads
	# of each exact independent physical source remain its own original text.
	script.source_code = source.replace("class_name V075FacilityCombatDamageBridge", "")
	var err: Error = script.reload()
	_expect(err == OK, "independent static program compiles: " + path.get_file())
	return script if err == OK else null


func _test_encodings() -> void:
	var eligible: Array = [null, false, true, 0, 1, -1, 9007199254740991, -9007199254740991, "", "a/b\\c", "引擎🛰 中文\n\r\t\"", [], {}, [null, true, -12, "sun"], {"z": 7, "a": {"b": [1, 2, 3]}, "空": "星"}]
	for index: int in range(eligible.size()):
		_encoding(eligible[index], true, "explicit eligible %d" % index)
	for index: int in range(128):
		var value: Dictionary = {
			"z%03d" % index: [index, -index, bool(index % 2), null, "控制\n%04d🛰" % index],
			"a": {"inside": [index * 7919, "string", {}], "": index * index},
			"中文": "Unicode分支",
		}
		_encoding(value, true, "generated nested %d" % index)
	var fallback: Array = [0.0, -0.0, 1.5, INF, NAN, StringName("named"), {StringName("named_key"): 1}, {"float": [2.0]}, {1: "non-string key"}, 9007199254740992, -9007199254740992, Vector2(1, 2), PackedInt32Array([1, 2]), RefCounted.new()]
	for index: int in range(fallback.size()):
		_encoding(fallback[index], false, "explicit fallback %d" % index)
	var deep: Variant = 1
	for _index: int in range(50):
		deep = [deep]
	_encoding(deep, false, "depth exceeds closed fast domain")
	for index: int in range(32):
		_encoding({"root": [index, {"later_float": float(index) + 0.25}]}, false, "nested float fallback %d" % index)


func _encoding(value: Variant, eligible: bool, label: String) -> void:
	var actual_domain: bool = bool(_new.call("_v076_integer_json_domain", value))
	_expect(actual_domain == eligible, label + ": strict serializer domain")
	_domains["eligible" if eligible else "fallback"] += 1
	var canonical: String = str(_old.call("_canonical", value))
	if eligible:
		var native_text: String = JSON.stringify(value, "", true)
		_expect(native_text.to_utf8_buffer() == canonical.to_utf8_buffer(), label + ": exact canonical UTF-8 bytes")
	_expect(str(_new.call("_fingerprint", value)) == canonical.sha256_text(), label + ": exact original fingerprint")
	if value is Dictionary:
		_expect(str(_old.call("_fingerprint_without", value, "root")) == str(_new.call("_fingerprint_without", value, "root")), label + ": exact excluded-field fingerprint")


func _fixture() -> Dictionary:
	var slots: Array = []
	for region_index: int in range(16):
		var region_id: String = "region.parity.%03d" % region_index
		for kind: String in ["factory", "market", "warehouse"]:
			for industry: String in ["life", "energy", "industry", "technology", "commerce", "shipping"]:
				var facility_id: String = "facility.parity.%03d.%s.%s" % [region_index, kind, industry]
				var occupied: bool = region_index < 2
				var slot: Dictionary = Facility.build_occupied_slot(region_id, 1, kind, industry, 1, facility_id, 1, "player.alpha", 4, 0, 0, "sunlit" if region_index % 2 == 0 else "dark") if occupied else Facility.build_empty_slot(region_id, 1, kind, industry, 1)
				_expect(not slot.is_empty(), "288-slot fixture slot native valid")
				slots.append(slot)
	var players: Array = ["player.alpha", "player.beta"]
	return Facility.lock_batch("batch.bridge.parity.native", players, players, {"player.alpha": [], "player.beta": []}, slots, false)


func _test_transitions() -> void:
	var facility_state: Dictionary = _fixture()
	_expect(not facility_state.is_empty() and bool(Facility.validation_report(facility_state).get("valid", false)), "actual native 16-region 288-slot detached fixture valid")
	var old_state: Dictionary = _old.call("create_state", facility_state) as Dictionary
	var new_state: Dictionary = _new.call("create_state", facility_state) as Dictionary
	_expect(not old_state.is_empty() and var_to_bytes(old_state) == var_to_bytes(new_state), "create_state full typed bytes including canonical seal identical")
	if old_state.is_empty():
		return
	var original_inputs: PackedByteArray = var_to_bytes([facility_state, old_state, new_state])
	var items: Array[Dictionary] = []
	for index: int in range(6):
		var kind: String = ["factory", "market", "warehouse"][index % 3]
		items.append(Intent.build("effect.parity.%03d" % index, "facility.parity.000.%s.energy" % kind, 1, 1, "monster_ground_trample", "combat.parity.%03d" % index))
	# Use the supported current damage domain; a private skill's facility intent
	# is represented by the same typed Bridge transaction as ground trample.
	for index: int in range(items.size()):
		var item: Dictionary = items[index]
		var a: Dictionary = _pair(old_state, new_state, item, "ordered normal %d" % index, bool(index % 2))
		_expect(bool(a.get("accepted", false)), "ordered normal accepted")
		old_state = (a.get("old_result") as Dictionary).get("state") as Dictionary
		new_state = (a.get("new_result") as Dictionary).get("state") as Dictionary
	_pair(old_state, new_state, items[0], "exact-once replay", true)
	var collision: Dictionary = Intent.build("effect.parity.000", "facility.parity.000.factory.energy", 1, 2, "monster_ground_trample", "combat.parity.000")
	_pair(old_state, new_state, collision, "same identity new fingerprint collision", false)
	_pair(old_state, new_state, Intent.build("effect.parity.missing", "facility.parity.missing", 1, 1, "monster_ground_trample", "combat.parity.missing"), "missing target fizzle", true)
	_pair(old_state, new_state, Intent.build("effect.parity.stale", "facility.parity.000.factory.energy", 99, 1, "monster_ground_trample", "combat.parity.stale"), "stale generation fizzle", false)
	var destroyed: Dictionary = _pair(old_state, new_state, Intent.build("effect.parity.destroy", "facility.parity.000.factory.energy", 1, 20, "monster_ground_trample", "combat.parity.destroy"), "destruction", true)
	_expect(bool(destroyed.get("accepted", false)), "destruction native transaction accepted")
	_pair((destroyed.get("old_result") as Dictionary).get("state") as Dictionary, (destroyed.get("new_result") as Dictionary).get("state") as Dictionary, Intent.build("effect.parity.after_destroy", "facility.parity.000.factory.energy", 1, 1, "monster_ground_trample", "combat.parity.after_destroy"), "destroyed target ordered fizzle", false)
	var damaged: Dictionary = old_state.duplicate(true)
	damaged["state_fingerprint"] = "0".repeat(64)
	_pair(damaged, damaged.duplicate(true), items[1], "invalid full state seal rejected", true)
	var private_state: Dictionary = old_state.duplicate(true)
	private_state["private_stock"] = ["must_not_leak"]
	_pair(private_state, private_state.duplicate(true), items[2], "private field full validation retained", false)
	_expect(var_to_bytes([facility_state, _old.call("create_state", facility_state), _new.call("create_state", facility_state)]) == original_inputs, "fixture and source roots unchanged across all detached operations")
	var old_fp_usec: int = 0
	var new_fp_usec: int = 0
	for index: int in range(6):
		var start: int = Time.get_ticks_usec()
		var old_hash: String = str(_old.call("_fingerprint", old_state))
		old_fp_usec += Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		var new_hash: String = str(_new.call("_fingerprint", new_state))
		new_fp_usec += Time.get_ticks_usec() - start
		_expect(old_hash == new_hash, "full real native Bridge tree encoding repeat %d" % index)
	_rows.append({"scope": "six complete native Bridge tree fingerprints", "old_total_usec": old_fp_usec, "new_total_usec": new_fp_usec, "component_only_not_frame_time": true})


func _pair(old_state: Dictionary, new_state: Dictionary, item: Dictionary, label: String, candidate_first: bool) -> Dictionary:
	var input_bytes: PackedByteArray = var_to_bytes([old_state, new_state, item])
	var a: Dictionary
	var b: Dictionary
	var a_usec: int
	var b_usec: int
	var start: int
	if candidate_first:
		start = Time.get_ticks_usec()
		b = _new.call("apply_intent", new_state, item) as Dictionary
		b_usec = Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		a = _old.call("apply_intent", old_state, item) as Dictionary
		a_usec = Time.get_ticks_usec() - start
	else:
		start = Time.get_ticks_usec()
		a = _old.call("apply_intent", old_state, item) as Dictionary
		a_usec = Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		b = _new.call("apply_intent", new_state, item) as Dictionary
		b_usec = Time.get_ticks_usec() - start
	_expect(var_to_bytes(a) == var_to_bytes(b), label + ": entire result/state/receipt/order/typed bytes identical")
	_expect(var_to_bytes([old_state, new_state, item]) == input_bytes, label + ": all caller input roots unchanged")
	_expect(str((_old.call("validation_report", a.get("state", {})) as Dictionary).get("reason_code", "")) == str((_new.call("validation_report", b.get("state", {})) as Dictionary).get("reason_code", "")), label + ": complete original validation outcome identical")
	_rows.append({"label": label, "old_usec": a_usec, "new_usec": b_usec, "candidate_first": candidate_first, "accepted": a.get("accepted", false), "duplicate": a.get("duplicate", false), "reason_code": a.get("reason_code", ""), "component_only_not_frame_time": true})
	return {"accepted": a.get("accepted", false), "old_result": a, "new_result": b}


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error(label)


func _finish() -> void:
	var report: Dictionary = {"schema": "V076BridgeIntegerJsonExactParityV1", "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "natural_gameplay": false, "visual_acceptance": false, "fps_acceptance": false, "source_original_sha": ORIGINAL_SHA, "source_candidate_sha": CANDIDATE_SHA, "domain_case_counts": _domains, "timings": _rows, "timing_scope": "paired detached Bridge components only; no Main/animation/FPS claim", "authority_state_injected": false, "main_instantiated": false}
	if _root_path.begins_with("E:/SpaceSyndicateData/evidence/"):
		DirAccess.make_dir_recursive_absolute(_root_path)
		var file: FileAccess = FileAccess.open(_root_path.path_join("bridge-integer-json-parity.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "  ", true))
	print("V076_BRIDGE_INTEGER_JSON_PARITY_TEST|status=%s|checks=%d|failures=%d" % [report.status, _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
