extends SceneTree
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Bench := preload("res://scripts/tools/v075/v075_combat_runtime_owner_bench.gd")
const Assets := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
class Derived:
	extends V075CombatRuntimeOwner
	var diagnostic_reads := 0
	func debug_snapshot() -> Dictionary:
		diagnostic_reads += 1
		return {"schema": "DerivedDiagnostic", "phase": "derived_phase"}
var failures: Array[String] = []
var checks := 0
func _init() -> void:
	call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
func all_six(amount: int) -> Dictionary:
	return {"life": amount, "energy": amount, "industry": amount, "technology": amount, "commerce": amount, "shipping": amount}
func assert_phase(owner: Node, expected: String) -> void:
	var before: PackedByteArray = var_to_bytes(owner.call("_checkpoint_state"))
	var narrow: Dictionary = owner.call("ai_phase")
	var debug: Dictionary = owner.call("debug_snapshot")
	check(narrow.get("schema") == "V076CombatAIPhasePublicV1", "exact native narrow phase contract selected")
	check(narrow.keys().size() == 4 and narrow.get("visibility_scope") == "public", "closed public-only narrow read")
	check(narrow.get("phase") == expected and narrow.get("phase") == debug.get("phase"), "full authoritative phase value parity")
	check(var_to_bytes(owner.call("_checkpoint_state")) == before, "phase and diagnostic read preserve full checkpoint bytes")
func _run() -> void:
	var owner: Node = Combat.new()
	root.add_child(owner)
	assert_phase(owner, "idle")
	var bench: Node = Bench.new()
	var ids := ["player.alpha", "player.beta", "player.gamma"]
	check(bool(owner.call("initialize", ids, bench.call("_map_receipt")).get("accepted", false)), "real native combat initializes")
	var state := Assets.create_state("batch.phase.001", ids, ids, {"player.alpha": all_six(6), "player.beta": all_six(6), "player.gamma": all_six(6)}, {}, 0, 1000)
	check(bool(owner.call("begin_batch", "batch.phase.001", 0, state, bench.call("_facilities")).get("accepted", false)), "real native batch begins")
	for phase in ["batch_active", "public_resolution_between_receipts", "maintenance_before_autonomy", "terminal"]:
		check(bool(owner.call("set_phase", phase).get("accepted", false)), "authoritative phase commits " + phase)
		assert_phase(owner, phase)
	var derived := Derived.new()
	root.add_child(derived)
	var derived_result: Dictionary = derived.ai_phase()
	check(derived_result.get("phase") == "derived_phase" and derived.diagnostic_reads == 1, "derived diagnostic override remains original fallback")
	# Hot-source changes without reload still expose different live Script.source_code.
	# Every producer source is restored before ending this focused test.
	for program: Script in [Combat, Combat.MonsterSkillCore, Combat.CombatCheckpoint]:
		var old_source: String = program.source_code
		program.source_code = old_source + "\n# phase negative hot-source marker\n"
		var fallback: Dictionary = owner.call("ai_phase")
		check(fallback.get("schema") == "V075CombatRuntimeDebugV1" and fallback.get("phase") == owner.call("debug_snapshot").get("phase"), "hot native/dependency source selects full debug fallback")
		program.source_code = old_source
		assert_phase(owner, "terminal")
	bench.free()
	derived.free()
	owner.free()
	print("V076_AI_PHASE_GUARD|status=%s|checks=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
