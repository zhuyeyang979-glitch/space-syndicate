extends SceneTree
## Bounded native-read CPU endpoint. No history/private-state injection.
## Real Main late-history/whole-target timing remains the C4 natural lane.
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Bench := preload("res://scripts/tools/v075/v075_combat_runtime_owner_bench.gd")
const Assets := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const Catalog := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const COMBAT_SHA256 := "8C7645E5DD98943C091CABB497A9C49B5F01B86BB3EE04526763DFA9394C78B1"
var failures: Array[String] = []
var cases: Array = []
var report_path := ""

func _init() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)

func all_six(amount: int) -> Dictionary:
	return {"life": amount, "energy": amount, "industry": amount, "technology": amount, "commerce": amount, "shipping": amount}

# Root can reuse this endpoint at an actual late-history C4 boundary. Capture
# authority before/after is outside both timers; each getter reads fresh state.
func measure_revision_reads(combat: Node, label: String, repetitions: int = 16) -> Dictionary:
	var before: PackedByteArray = var_to_bytes(combat.call("_checkpoint_state"))
	var first_started_usec := Time.get_ticks_usec()
	var first: Dictionary = combat.call("public_revision")
	var first_usec := Time.get_ticks_usec() - first_started_usec
	var expected: Dictionary = combat.call("debug_snapshot")
	check(first.get("revision") == expected.get("revision"), label + " first revision parity")
	var scalar_usec := 0
	var full_usec := 0
	var scalar_max_usec := 0
	var full_max_usec := 0
	for unused in range(repetitions):
		var started_usec := Time.get_ticks_usec()
		var scalar: Dictionary = combat.call("public_revision")
		var elapsed_usec := Time.get_ticks_usec() - started_usec
		scalar_usec += elapsed_usec
		scalar_max_usec = maxi(scalar_max_usec, elapsed_usec)
		started_usec = Time.get_ticks_usec()
		var full: Dictionary = combat.call("debug_snapshot")
		elapsed_usec = Time.get_ticks_usec() - started_usec
		full_usec += elapsed_usec
		full_max_usec = maxi(full_max_usec, elapsed_usec)
		check(scalar.size() == 4 and scalar.get("schema") == "V076CombatPublicRevisionV1", label + " warmed native read selected")
		check(typeof(scalar.get("revision")) == TYPE_INT and scalar.get("revision") == full.get("revision"), label + " every fresh revision/type parity")
	check(var_to_bytes(combat.call("_checkpoint_state")) == before, label + " full authority byte parity")
	return {"label": label, "repetitions": repetitions, "first_schema": first.get("schema"), "first_usec": first_usec, "public_revision_total_usec": scalar_usec, "public_revision_mean_usec": float(scalar_usec) / repetitions, "public_revision_max_usec": scalar_max_usec, "full_debug_total_usec": full_usec, "full_debug_mean_usec": float(full_usec) / repetitions, "full_debug_max_usec": full_max_usec, "revision": first.get("revision"), "checkpoint_bytes": before.size(), "checkpoint_unchanged": var_to_bytes(combat.call("_checkpoint_state")) == before, "timed_scope": "Fresh getter call including all current source identity/hash checks; full producer timed separately; no retained eligibility/source/revision cache"}

func run() -> void:
	report_path = OS.get_environment("V076_FRESH_COMBAT_REVISION_BENCH_REPORT_PATH")
	if report_path.is_empty() or not report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E: V076_FRESH_COMBAT_REVISION_BENCH_REPORT_PATH")
		quit(1)
		return
	check(FileAccess.get_sha256((Combat as Script).resource_path).to_upper() == COMBAT_SHA256, "exact native source")
	if not failures.is_empty():
		finish()
		return
	var combat: Node = Combat.new()
	root.add_child(combat)
	cases.append(measure_revision_reads(combat, "fresh_idle"))
	var bench: Node = Bench.new()
	var ids := ["player.alpha", "player.beta", "player.gamma"]
	check(combat.call("initialize", ids, bench.call("_map_receipt")).get("accepted") == true, "native authority initializes")
	var state := Assets.create_state("batch.revision.bench.001", ids, ids, {"player.alpha": all_six(6), "player.beta": all_six(6), "player.gamma": all_six(6)}, {}, 0, 1000)
	check(combat.call("begin_batch", "batch.revision.bench.001", 0, state, bench.call("_facilities")).get("accepted") == true, "native batch starts")
	cases.append(measure_revision_reads(combat, "real_initialized_batch"))
	check(bench.call("_deploy", combat, "player.alpha", "card.monster.revision.bench.001", "spore_tide_emperor", "life", "region.000").get("accepted") == true, "real validated monster deploy")
	cases.append(measure_revision_reads(combat, "real_after_deploy"))
	var saved_catalog: Dictionary = Catalog._catalog_cache
	Catalog._catalog_cache = {}
	var cold_case := measure_revision_reads(combat, "cold_catalog_then_warm_hash_reads")
	check(cold_case.get("first_schema") == "V075CombatRuntimeDebugV1", "cold first read preserves full producer")
	cases.append(cold_case)
	Catalog._catalog_cache = saved_catalog
	bench.free()
	combat.free()
	finish()

func finish() -> void:
	var report := {"schema": "V076FreshCombatPublicRevisionReadBenchV1", "status": "PASS" if failures.is_empty() else "FAIL", "failures": failures, "cases": cases, "combat_source_sha256": COMBAT_SHA256, "NOT_COVERED": ["natural late-history receipt growth", "whole legal-target generation or maintenance publication CPU", "actual draw FPS or visual smoothness", "no performance threshold or speed PASS"]}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file == null:
		push_error("E bench report write failed")
		quit(1)
		return
	file.store_string(JSON.stringify(report, "\t", true))
	file.close()
	print("V076_FRESH_COMBAT_PUBLIC_REVISION_BENCH|status=%s|failures=%s" % [report.status, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
