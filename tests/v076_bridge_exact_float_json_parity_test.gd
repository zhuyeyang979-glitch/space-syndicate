extends SceneTree

# Exact encoding and detached component behavior qualification only.
# No fixture is admitted into Main; this test never claims gameplay or FPS.
const Facility := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Intent := preload("res://scripts/v075/combat/facility_combat_damage_intent_v1.gd")
const SOURCE_ROOT := "E:/SpaceSyndicateData/development/20261002/ai-observation-scope/bridge-exact-float-json-v1"
const ORIGINAL_SHA := "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A"
const CANDIDATE_SHA := "EC87F56C60124C7C9872266897EAC7437CC84F961E8A751557362506F1996080"
var _old: Script
var _new: Script
var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []
var _domains: Dictionary = {"eligible": 0, "fallback": 0}
var _root_path: String = ""
const TYPED_EVIDENCE := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/combat-animation-20260930/macro-actual-main-paired-451b/macro-actual-main-regression.typed.bin"
const TYPED_EVIDENCE_SHA := "1E53B45BCF401F23AD8A1A9FB2E2EF87F60864E60DDFAB2C6DBED2875B808ABA"
var _actual_typed_rows: Array[Dictionary] = []
var _actual_float_samples: Array[float] = []
var _actual_float_sample_bytes: Dictionary = {}
var _new_float_eligible: int = 0
var _float_fallbacks: int = 0
var _actual_bridge_transactions: int = 0
const DEPENDENCIES := {
	"res://scripts/v074/facility/v074_facility_runtime_core.gd": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F",
	"res://scripts/v075/combat/facility_combat_damage_intent_v1.gd": "FA8778EF542C8422E01C37C576505652862A01E170A7D031A98CD35F4570F83B",
}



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
	var old_path: String = SOURCE_ROOT + "/bridge_selected053_reference.gd"
	var new_path: String = SOURCE_ROOT + "/bridge_exact_float_json_candidate.gd"
	_expect(FileAccess.get_sha256(old_path).to_upper() == ORIGINAL_SHA, "exact original physical byte source bound")
	_expect(FileAccess.get_sha256(new_path).to_upper() == CANDIDATE_SHA, "exact independent candidate physical byte source bound")
	_expect(FileAccess.get_sha256("res://scripts/v074/facility/v074_facility_runtime_core.gd").to_upper() == "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F", "same compiled facility core used by both paths")
	for dep: String in DEPENDENCIES:
		_expect(FileAccess.get_sha256(dep).to_upper() == DEPENDENCIES[dep], "shared dependency source binding: " + dep.get_file())
	_old = _compile(old_path)
	_new = _compile(new_path)
	if _old == null or _new == null or not _failures.is_empty():
		_finish()
		return
	_test_encodings()
	await process_frame
	_test_transitions()
	await process_frame
	_test_actual_typed()
	for dep: String in DEPENDENCIES:
		_expect(FileAccess.get_sha256(dep).to_upper() == DEPENDENCIES[dep], "shared dependency still exact after complete comparison: " + dep.get_file())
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
		_encoding(eligible[index], true, "explicit integer/string eligible %d" % index)
	for index: int in range(128):
		var value: Dictionary = {
			"z%03d" % index: [index, -index, bool(index % 2), null, "控制\n%04d🛰" % index],
			"a": {"inside": [index * 7919, "string", {}], "": index * index},
			"中文": "Unicode分支",
		}
		_encoding(value, true, "unchanged nested integer domain %d" % index)
	var fallback: Array = [INF, -INF, NAN, StringName("named"), {StringName("named_key"): 1}, {1: "non-string key"}, {1.0: "float key"}, {true: "bool key"}, 9007199254740992, -9007199254740992, Vector2(1, 2), PackedInt32Array([1, 2]), RefCounted.new()]
	for index: int in range(fallback.size()):
		_encoding(fallback[index], false, "unchanged unsupported fallback %d" % index)
	var deep: Variant = 1
	for _index: int in range(48):
		deep = [deep]
	_encoding(deep, true, "exact original depth48 boundary")
	deep = [deep]
	_encoding(deep, false, "depth49 retains original standalone fallback")
	# Decode the exact IEEE-754 binary64 negative-zero representation.
	# Variant packet encoders may select other widths; inspect raw doubles.
	var negative_zero_ieee: PackedByteArray = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 128])
	var negative_zero: float = negative_zero_ieee.decode_double(0)
	var observed_negative_zero: PackedByteArray = PackedByteArray()
	observed_negative_zero.resize(8)
	observed_negative_zero.encode_double(0, negative_zero)
	_expect(observed_negative_zero == negative_zero_ieee, "negative zero actual raw binary64 sign bit exercised")
	_expect(negative_zero == 0.0 and is_finite(negative_zero), "decoded negative zero remains finite numeric zero")
	var floats: Array[float] = [0.0, negative_zero, 1.0, -1.0, 0.5, 1.5, 2.25, 0.1, 0.2, 0.3, 1e-2, 1e-6, 1e-12, 1e-14, 1e-15, 1e-20, float("4.9406564584124654e-324"), 1e-300, 1e-100, 0.00001234567890123456, 0.12345678901234567, 1.2345678901234567, 99999999.12345679, 1e10, 1e14, 9007199254740991.0, 9007199254740992.0, 1e20, 1e100, 1e300, 1.7976931348623157e308, INF, -INF, NAN]
	for index: int in range(floats.size()):
		_float_case(floats[index], "float boundary/scientific input %d" % index)
	for index: int in range(128):
		_float_case(float(index - 64) / 8.0, "generated finite fraction %d" % index)
	var typed_array: Array[float] = [0.0, negative_zero, 0.5, 1.5]
	var typed_dictionary: Dictionary[String, float] = {"z": 1.5, "a": 0.0}
	_encoding(typed_array, true, "typed Array[float] exact native domain")
	_encoding(typed_dictionary, true, "typed Dictionary[String,float] exact native domain")
	typed_array.make_read_only()
	typed_dictionary.make_read_only()
	_encoding(typed_array, true, "read-only typed Array[float] unchanged")
	_encoding(typed_dictionary, true, "read-only typed Dictionary[String,float] unchanged")
	_expect(typed_array.is_read_only() and typed_dictionary.is_read_only(), "caller readonly metadata unchanged")
	_expect(typed_array.is_typed() and typed_dictionary.is_typed(), "caller typed metadata unchanged")
	_expect(_new_float_eligible > 0, "new float domain actually admitted")
	_expect(_float_fallbacks > 0, "float non-finite/range/byte mismatch fallback actually exercised")


func _float_oracle(value: float) -> bool:
	# Original standalone canonical bytes are the independent semantic oracle.
	if not is_finite(value) or value < -9007199254740991.0 or value > 9007199254740991.0:
		return false
	return JSON.stringify(value, "", true).to_utf8_buffer() == str(_old.call("_canonical", value)).to_utf8_buffer()


func _float_case(value: float, label: String) -> void:
	var accepted: bool = _float_oracle(value)
	_expect(not bool(_old.call("_v076_integer_json_domain", value)), label + ": selected integer-only baseline rejects this typed float")
	_encoding(value, accepted, label)
	_encoding({"z": [7, value, {"inside": value}], "a": "escaped\n中文🛰"}, accepted, label + ": same float bytes in both dictionary/array nesting")
	if accepted:
		_new_float_eligible += 1
	else:
		_float_fallbacks += 1
	var canonical: String = str(_old.call("_canonical", value))
	_rows.append({"label": label, "scope": "typed float leaf plus nested exact bytes", "eligible": accepted, "finite": is_finite(value), "original_leaf_byte_length": canonical.to_utf8_buffer().size(), "original_leaf_sha256": canonical.sha256_text(), "actual_value_omitted": true})


func _encoding(value: Variant, eligible: bool, label: String) -> void:
	var input_bytes: PackedByteArray = var_to_bytes(value)
	var actual_domain: bool = bool(_new.call("_v076_integer_json_domain", value))
	_expect(actual_domain == eligible, label + ": strict serializer domain")
	_domains["eligible" if eligible else "fallback"] += 1
	var canonical: String = str(_old.call("_canonical", value))
	if eligible:
		var native_text: String = JSON.stringify(value, "", true)
		_expect(native_text.to_utf8_buffer() == canonical.to_utf8_buffer(), label + ": exact canonical UTF-8 bytes")
	_expect(str(_new.call("_fingerprint", value)) == canonical.sha256_text(), label + ": exact original fingerprint")
	_expect(str(_old.call("_fingerprint", value)) == canonical.sha256_text(), label + ": selected baseline still original canonical seal")
	_expect(var_to_bytes(value) == input_bytes, label + ": typed input unchanged")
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
		_expect(old_hash == new_hash, "full native-constructed Bridge tree encoding repeat %d" % index)
	_rows.append({"scope": "six complete native-constructed Bridge tree fingerprints", "old_total_usec": old_fp_usec, "new_total_usec": new_fp_usec, "component_only_not_frame_time": true})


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
	var report: Dictionary = {"schema": "V076BridgeExactFloatJsonParityV1", "status": "PASS" if _failures.is_empty() else "FAIL", "checks": _checks, "failures": _failures, "engine_version": Engine.get_version_info(), "natural_gameplay": false, "visual_acceptance": false, "fps_acceptance": false, "source_original_sha": ORIGINAL_SHA, "source_candidate_sha": CANDIDATE_SHA, "domain_case_counts": _domains, "float_eligible_cases": _new_float_eligible, "float_fallback_cases": _float_fallbacks, "actual_typed_evidence_sha": TYPED_EVIDENCE_SHA, "actual_typed_trees": _actual_typed_rows, "actual_unique_float_samples": _actual_float_samples.size(), "actual_bridge_transactions": _actual_bridge_transactions, "timings": _rows, "timing_scope": "paired detached Bridge components and lossless actual-state encoding only; no Main/animation/FPS claim", "authority_state_injected": false, "main_instantiated": false}
	if _root_path.begins_with("E:/SpaceSyndicateData/evidence/"):
		DirAccess.make_dir_recursive_absolute(_root_path)
		var report_path: String = _root_path.path_join("bridge-exact-float-json-parity.json")
		var file: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "  ", true))
			file.close()
			var hash_file: FileAccess = FileAccess.open(_root_path.path_join("bridge-exact-float-json-parity-file-proof.json"), FileAccess.WRITE)
			if hash_file != null:
				hash_file.store_string(JSON.stringify({"path": report_path, "sha256_after_close": FileAccess.get_sha256(report_path), "byte_length_after_close": FileAccess.get_file_as_bytes(report_path).size()}, "  ", true))
				hash_file.close()
		else:
			_expect(false, "report evidence file opens")
	print("V076_BRIDGE_EXACT_FLOAT_JSON_PARITY_TEST|status=%s|checks=%d|failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _collect_float_stats(value: Variant, counts: Dictionary, depth: int = 0) -> void:
	if depth > 96:
		counts["scan_depth_exceeded"] += 1
		return
	if value is float:
		counts["float_leaves"] += 1
		if _float_oracle(float(value)):
			counts["exact_qualified_float_leaves"] += 1
		else:
			counts["float_fallback_leaves"] += 1
		var identity: String = var_to_bytes(value).hex_encode()
		if _actual_float_samples.size() < 32 and not _actual_float_sample_bytes.has(identity):
			_actual_float_sample_bytes[identity] = true
			_actual_float_samples.append(float(value))
	elif value is Dictionary:
		for key: Variant in value:
			if typeof(key) != TYPE_STRING:
				counts["non_string_keys"] += 1
			_collect_float_stats((value as Dictionary).get(key), counts, depth + 1)
	elif value is Array:
		for item: Variant in value:
			_collect_float_stats(item, counts, depth + 1)
	elif value is StringName or (value != null and not (value is bool or value is int or value is String)):
		counts["unsupported_leaf_types"] += 1


func _compare_actual_tree(value: Variant, label: String) -> void:
	var counts: Dictionary = {"float_leaves": 0, "exact_qualified_float_leaves": 0, "float_fallback_leaves": 0, "non_string_keys": 0, "unsupported_leaf_types": 0, "scan_depth_exceeded": 0}
	_collect_float_stats(value, counts)
	var input_bytes: PackedByteArray = var_to_bytes(value)
	var canonical: String = str(_old.call("_canonical", value))
	var new_domain: bool = bool(_new.call("_v076_integer_json_domain", value))
	var old_domain: bool = bool(_old.call("_v076_integer_json_domain", value))
	if new_domain:
		_expect(JSON.stringify(value, "", true).to_utf8_buffer() == canonical.to_utf8_buffer(), label + ": full actual native JSON bytes equal original canonical")
	var baseline_usec: int = 0
	var candidate_usec: int = 0
	for index: int in range(4):
		var start: int
		var a: String
		var b: String
		if index % 2 == 0:
			start = Time.get_ticks_usec()
			a = str(_old.call("_fingerprint", value))
			baseline_usec += Time.get_ticks_usec() - start
			start = Time.get_ticks_usec()
			b = str(_new.call("_fingerprint", value))
			candidate_usec += Time.get_ticks_usec() - start
		else:
			start = Time.get_ticks_usec()
			b = str(_new.call("_fingerprint", value))
			candidate_usec += Time.get_ticks_usec() - start
			start = Time.get_ticks_usec()
			a = str(_old.call("_fingerprint", value))
			baseline_usec += Time.get_ticks_usec() - start
		_expect(a == b and a == canonical.sha256_text(), label + ": original exact full fingerprint repeat %d" % index)
	if value is Dictionary:
		_expect(str(_old.call("_fingerprint_without", value, "state_fingerprint")) == str(_new.call("_fingerprint_without", value, "state_fingerprint")), label + ": full excluded-field seal exact")
	_expect(var_to_bytes(value) == input_bytes, label + ": original typed real tree unchanged")
	var row: Dictionary = {"label": label, "counts": counts, "baseline_integer_domain": old_domain, "candidate_exact_domain": new_domain, "original_typed_byte_length": input_bytes.size(), "original_canonical_byte_length": canonical.to_utf8_buffer().size(), "original_canonical_sha256": canonical.sha256_text(), "baseline_total_usec": baseline_usec, "candidate_total_usec": candidate_usec, "repeat_count": 4, "timing_scope": "detached actual tree only; not Main FPS"}
	_actual_typed_rows.append(row)


func _test_actual_typed() -> void:
	_expect(FileAccess.get_sha256(TYPED_EVIDENCE).to_upper() == TYPED_EVIDENCE_SHA, "actual451b lossless typed evidence exact physical hash")
	if not _failures.is_empty():
		return
	var file: FileAccess = FileAccess.open(TYPED_EVIDENCE, FileAccess.READ)
	_expect(file != null, "actual451b typed evidence opens")
	if file == null:
		return
	var exported_value: Variant = file.get_var(false)
	file.close()
	_expect(exported_value is Dictionary, "store_var actual export remains typed Dictionary")
	if not (exported_value is Dictionary):
		return
	var exported: Dictionary = exported_value as Dictionary
	_expect(exported.get("storage_codec") == "V076LosslessTypedPayloadReferencesV1", "actual codec recognized; authority fields were stored complete and unmodified")
	var case_count: int = 0
	for test_case: Dictionary in exported.get("cases", []) as Array:
		case_count += 1
		for branch_key: String in ["off", "on"]:
			var branch_value: Variant = test_case.get(branch_key)
			_expect(branch_value is Dictionary, "actual export has original off/on branches")
			if not (branch_value is Dictionary):
				continue
			var branch: Dictionary = branch_value as Dictionary
			var authority_value: Variant = branch.get("authority")
			_expect(authority_value is Dictionary, "actual branch full authority was exported")
			if not (authority_value is Dictionary):
				continue
			var authority: Dictionary = authority_value as Dictionary
			for field: String in ["_facility_state", "_facility_damage_bridge_state"]:
				var real_value: Variant = authority.get(field)
				_expect(real_value is Dictionary, "actual authority has typed " + field)
				if real_value is Dictionary:
					_compare_actual_tree(real_value, "actual451b case%d/%s/%s" % [case_count, branch_key, field])
			var bridge_value: Variant = authority.get("_facility_damage_bridge_state")
			if bridge_value is Dictionary and not (bridge_value as Dictionary).is_empty():
				_test_actual_bridge_transactions(bridge_value as Dictionary, "actual451b case%d/%s" % [case_count, branch_key])
			var views: Array = branch.get("public_views", []) as Array
			_expect(not views.is_empty(), "actual branch contains typed public projection samples")
			if not views.is_empty():
				_compare_actual_tree(views[0], "actual451b case%d/%s/public_view_first" % [case_count, branch_key])
				if views.size() > 1:
					_compare_actual_tree(views[-1], "actual451b case%d/%s/public_view_last" % [case_count, branch_key])
	_expect(case_count > 0, "actual451b case actually consumed")
	for index: int in range(_actual_float_samples.size()):
		_float_case(_actual_float_samples[index], "actual451b typed float sample %d" % index)
	_expect(FileAccess.get_sha256(TYPED_EVIDENCE).to_upper() == TYPED_EVIDENCE_SHA, "actual typed export unchanged after detached comparisons")


func _test_actual_bridge_transactions(state: Dictionary, label: String) -> void:
	var report: Dictionary = _old.call("validation_report", state) as Dictionary
	_expect(var_to_bytes(report) == var_to_bytes(_new.call("validation_report", state)), label + ": full real original validation report unchanged")
	if not bool(report.get("valid", false)):
		_rows.append({"label": label, "scope": "actual Bridge transaction not executed", "reason": "actual exported Bridge did not pass original validation", "reason_code": report.get("reason_code", ""), "not_counted_as_transaction_coverage": true})
		return
	var original_bytes: PackedByteArray = var_to_bytes(state)
	var a: Dictionary = state.duplicate(true)
	var b: Dictionary = state.duplicate(true)
	var tested: int = 0
	for slot: Dictionary in state.get("facility_slots", []) as Array:
		if str(slot.get("occupancy", "")) != "occupied" or str(slot.get("facility_id", "")).is_empty():
			continue
		var item: Dictionary = Intent.build("effect.float.parity.%d" % tested, str(slot.get("facility_id")), int(slot.get("facility_generation", 0)), 1, "monster_ground_trample", "combat.float.parity.%d" % tested)
		var paired: Dictionary = _pair(a, b, item, label + " real-state ordered detached intent %d" % tested, bool(tested % 2))
		a = (paired.get("old_result") as Dictionary).get("state") as Dictionary
		b = (paired.get("new_result") as Dictionary).get("state") as Dictionary
		tested += 1
		_expect(bool(paired.get("accepted", false)), label + ": actual occupied facility exact generation native intent accepted")
		_actual_bridge_transactions += 1
		if tested >= 3:
			break
	_rows.append({"label": label, "scope": "actual valid Bridge detached transaction count", "count": tested, "not_actual_Main_events": true})
	_expect(var_to_bytes(state) == original_bytes, label + ": exported authority root unchanged after components")
