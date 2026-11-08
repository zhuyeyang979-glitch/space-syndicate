extends SceneTree
const Original := preload("res://tests/fixtures/v076_ai_hash_original_owner_fixture.gd")
const Current := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Adapter := preload("res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd")
const Fixture := preload("res://tests/v074_ai_dynamic_map_fixture.gd")
var checks := 0
var failures: Array[String] = []
var cases: Array[Dictionary] = []
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)
func _reset(owner: Node) -> void:
	owner.set("_v075_ai_observation_witness_by_actor", {})
	owner.set("_v075_ai_observation_witness_sequence", 0)
	owner.set("_local_player_id", "human.local")
func _run() -> void:
	_check(FileAccess.get_sha256("res://scripts/v075_runtime/v075_runtime_owner.gd").to_upper() == "8EDD956600626690F15F6C55F7D2F36C6FA5BD441D084D1BA219EBD6B6847785", "actual Owner binding")
	_check(FileAccess.get_sha256("res://scripts/v076/diagnostics/v076_ai_observation_witness_hashes.gd").to_upper() == "69FBBF71B8930B1A12C9E2D8EAA19E35CC6B40EDCA02968E92A6B417CA77E827", "actual Helper binding")
	_check(FileAccess.get_sha256("res://tests/fixtures/v076_ai_hash_original_owner_fixture.gd").to_upper() == "FD68CCBA455670B775055E24AA3BC4CBDFC28CF53E9B5CE9F935D1871C100E61", "original stripped-name-only binding")
	var sources := Fixture.build_sources(16)
	var adapter := Adapter.new()
	var canonical := adapter.adapt("player.1", sources["map_receipt"], sources["public_facilities"], sources["legal_targets"], sources["own_private_facts"])
	_check(not canonical.is_empty() and bool(Adapter.validation_report(canonical).get("valid", false)), "real canonical fixture validates")
	var observation := {"canonical_observation": canonical, "legal_actions": canonical.get("legal_actions", []).duplicate(true), "cash": 0, "combat_hidden_info_violation_count": 0}
	var original := Original.new()
	var current := Current.new()
	_reset(original)
	_reset(current)
	var expected: Dictionary = original.call("_v075_record_ai_observation_witness", "player.1", observation.duplicate(true))
	var eager: Dictionary = current.call("_v075_record_ai_observation_witness", "player.1", observation.duplicate(true))
	_check(not expected.is_empty(), "original produced complete eager row")
	_check(_same(expected, eager), "eager exact complete original row")
	for count: int in [0, 1, 31, 32, 63, 64, 65, 129]:
		_reset(original)
		_reset(current)
		var expected_observation := observation.duplicate(true)
		var captured_input := observation.duplicate(true)
		original.call("_v075_record_ai_observation_witness", "player.1", expected_observation)
		current.call("_v076_capture_ai_observation_witness", "player.1", captured_input)
		# The caller may reuse/mutate this DTO after capture. Diagnostic hash must
		# keep the original detached observation rather than the changed input.
		captured_input["cash"] = 999
		(captured_input["canonical_observation"] as Dictionary)["observation_id"] = "mutated.after.capture"
		for index: int in range(count):
			var receipt := {"receipt_id": "receipt.%03d" % index}
			original.call("_v076_profiled_bind_ai_public_action_witness", "player.1", receipt)
			current.call("_v076_profiled_bind_ai_public_action_witness", "player.1", receipt)
		var expected_rows: Dictionary = original.get("_v075_ai_observation_witness_by_actor")
		var actual_rows: Dictionary = current.get("_v075_ai_observation_witness_by_actor")
		_check(_same(expected_rows, actual_rows), "exact complete getter row across bound %d" % count)
		_check(_same(expected_rows, current.get("_v075_ai_observation_witness_by_actor")), "repeated getter stable %d" % count)
		var row: Dictionary = actual_rows.get("player.1", {})
		_check((row.get("public_action_receipt_ids", []) as Array).size() == count, "all receipts retained %d" % count)
		_check(str(row.get("outer_observation_sha256", "")).length() == 64 and str(row.get("witness_fingerprint", "")).length() == 64, "complete64hex hashes %d" % count)
		cases.append({"count": count, "expected_complete_sha256": JSON.stringify(expected_rows, "", true).sha256_text(), "actual_complete_sha256": JSON.stringify(actual_rows, "", true).sha256_text()})
	# Duplicate binding must retain membership and original latest/hash behavior.
	var duplicate := {"receipt_id": "receipt.000"}
	original.call("_v076_profiled_bind_ai_public_action_witness", "player.1", duplicate)
	current.call("_v076_profiled_bind_ai_public_action_witness", "player.1", duplicate)
	_check(_same(original.get("_v075_ai_observation_witness_by_actor"), current.get("_v075_ai_observation_witness_by_actor")), "duplicate receipt parity")
	var before_sequence := int(current.get("_v075_ai_observation_witness_sequence"))
	current.call("_v076_capture_ai_observation_witness", "player.1", {"canonical_observation": {}})
	_check(int(current.get("_v075_ai_observation_witness_sequence")) == before_sequence, "invalid canonical rejected synchronously")
	_check(_same(original.get("_v075_ai_observation_witness_by_actor"), current.get("_v075_ai_observation_witness_by_actor")), "rejection retains previous row")
	current.set("_v075_ai_observation_witness_by_actor", {"diagnostic.setter": {"visible": true}})
	_check(_same(current.get("_v075_ai_observation_witness_by_actor"), {"diagnostic.setter": {"visible": true}}), "reflected diagnostic setter semantics")
	original.free()
	current.free()
	var report := {"schema": "V076AIHashActualMinimalParityV1", "status": "PASS" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures, "cases": cases, "natural_gameplay": false, "visual_acceptance": false, "authority_writes": false, "not_covered": ["timed performance", "dynamic external codec policy", "thread/derived/hot reload", "freeze saturation", "pending internal work-count observation"]}
	var path := OS.get_environment("V076_AI_HASH_MINIMAL_REPORT_PATH")
	if not path.is_empty():
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t", true))
	print("V076_AI_HASH_ACTUAL_MINIMAL_PARITY|status=%s|checks=%d|failures=%s" % [report["status"], checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)