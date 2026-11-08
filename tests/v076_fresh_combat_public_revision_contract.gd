extends SceneTree
## Exact native getter/fallback proof and real Main legal-query sibling.
## This is a component driver, not FPS, complete-match, or maintenance proof.
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Bench := preload("res://scripts/tools/v075/v075_combat_runtime_owner_bench.gd")
const Assets := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const Catalog := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const MainScene := preload("res://scenes/main.tscn")
const SOURCES := {
	"res://scripts/v075_runtime/v075_runtime_owner.gd": "88B6C5EC03488E698A1BBF950D0405320B03C535026F3A393419426025E797EF",
	"res://scripts/v075/runtime/v075_combat_runtime_owner.gd": "8C7645E5DD98943C091CABB497A9C49B5F01B86BB3EE04526763DFA9394C78B1",
	"res://scripts/v075/monster/v075_monster_private_skill_core.gd": "400A40EC157C0CEAAA51BA5D7B13F18FBEFAF99EA95557B608FE4669D418DF58",
	"res://scripts/v075/combat/v075_combat_checkpoint_v1.gd": "3572D6C8EABCCBF38AD67338DC32DF40A7BB54D94F126639FA1A9B9C9D3A4644",
	"res://scripts/v075/combat/v075_combat_catalog.gd": "794A96F01864BAD5BFD78BBE396D585326916CD7A01CA4A2BAEACD7B17C97B19",
	"res://scripts/v075/combat/v075_combat_capability_catalog.gd": "72A77C7D3933EAD8ADE671C2EC35B8CF6985F21BA303FA1FA5FE509F8D495302",
}
class DerivedCombat:
	extends V075CombatRuntimeOwner
	var diagnostic_reads := 0
	func debug_snapshot() -> Dictionary:
		diagnostic_reads += 1
		return {"schema": "DerivedOriginalDebugV1", "revision": 7711, "marker": true}

var failures: Array[String] = []
var cases: Array = []
var checks := 0
var report_path := ""

func _init() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func same(actual: Variant, expected: Variant, label: String) -> void:
	check(JSON.stringify(actual, "", true) == JSON.stringify(expected, "", true), label + " canonical JSON")
	check(var_to_bytes(actual) == var_to_bytes(expected), label + " complete typed bytes")

func assert_revision(combat: Node, label: String) -> int:
	var before: PackedByteArray = var_to_bytes(combat.call("_checkpoint_state"))
	var narrow: Dictionary = combat.call("public_revision")
	var full: Dictionary = combat.call("debug_snapshot")
	check(narrow.size() == 4 and narrow.get("schema") == "V076CombatPublicRevisionV1", label + " exact four-field native DTO")
	check(narrow.get("visibility_scope") == "public" and narrow.get("ruleset_id") == full.get("ruleset_id"), label + " public scope and ruleset")
	check(typeof(narrow.get("revision")) == TYPE_INT and narrow.get("revision") == full.get("revision"), label + " full debug revision and int type parity")
	check(var_to_bytes(combat.call("_checkpoint_state")) == before, label + " preserves complete checkpoint bytes")
	check(full.has("combat_effect_integrity") and full.has("combat_receipt_integrity") and full.has("checkpoint_pure_data"), label + " explicit full audit remains available")
	return int(narrow.get("revision", -1))

func hot_fallback(combat: Node, program: Script, label: String) -> void:
	var before: PackedByteArray = var_to_bytes(combat.call("_checkpoint_state"))
	var saved: String = program.source_code
	program.source_code = saved + "\n# revision guard negative source String marker; no reload\n"
	var expected: Dictionary = combat.call("debug_snapshot")
	var actual: Dictionary = combat.call("public_revision")
	same(actual, expected, label + " uses complete original debug")
	check(actual.get("schema") == "V075CombatRuntimeDebugV1", label + " original diagnostic schema")
	program.source_code = saved
	check(program.source_code == saved, label + " restores exact source")
	check(var_to_bytes(combat.call("_checkpoint_state")) == before, label + " preserves complete authority")
	cases.append({"case": label, "kind": "source_String_no_reload", "exercised": true})

func all_six(amount: int) -> Dictionary:
	return {"life": amount, "energy": amount, "industry": amount, "technology": amount, "commerce": amount, "shipping": amount}

func run() -> void:
	report_path = OS.get_environment("V076_FRESH_COMBAT_REVISION_REPORT_PATH")
	if report_path.is_empty() or not report_path.replace("\\", "/").begins_with("E:/"):
		push_error("Require explicit E: V076_FRESH_COMBAT_REVISION_REPORT_PATH")
		quit(1)
		return
	for path: String in SOURCES:
		check(FileAccess.get_sha256(path).to_upper() == SOURCES[path], "current exact source " + path)
	if not failures.is_empty():
		finish()
		return
	var combat: Node = Combat.new()
	root.add_child(combat)
	var initial_revision := assert_revision(combat, "idle")
	var bench: Node = Bench.new() # Detached; its autonomous _ready bench never runs.
	var ids := ["player.alpha", "player.beta", "player.gamma"]
	check(bool(combat.call("initialize", ids, bench.call("_map_receipt")).get("accepted", false)), "native authority initializes with real map receipt")
	var state := Assets.create_state("batch.revision.001", ids, ids, {"player.alpha": all_six(6), "player.beta": all_six(6), "player.gamma": all_six(6)}, {}, 0, 1000)
	check(bool(combat.call("begin_batch", "batch.revision.001", 0, state, bench.call("_facilities")).get("accepted", false)), "native batch starts with validated real asset state")
	var previous_revision := assert_revision(combat, "batch active")
	check(previous_revision > initial_revision, "initialize/batch revision is fresh")
	var deployed: Dictionary = bench.call("_deploy", combat, "player.alpha", "card.monster.revision.001", "spore_tide_emperor", "life", "region.000")
	check(deployed.get("accepted") == true, "existing native prebind/resolve monster fixture accepted")
	check(assert_revision(combat, "after real deploy") > previous_revision, "getter follows committed deploy revision without cache")
	var saved_catalog: Dictionary = Catalog._catalog_cache
	Catalog._catalog_cache = {}
	var before_cold: PackedByteArray = var_to_bytes(combat.call("_checkpoint_state"))
	var cold: Dictionary = combat.call("public_revision")
	check(cold.get("schema") == "V075CombatRuntimeDebugV1", "cold catalog with real monster retains original debug producer")
	check(not Catalog._catalog_cache.is_empty(), "cold fallback preserves original catalog warm-up side effect")
	check(var_to_bytes(combat.call("_checkpoint_state")) == before_cold, "cold fallback preserves authority")
	Catalog._catalog_cache = saved_catalog
	assert_revision(combat, "after catalog restoration")
	for phase in ["public_resolution_between_receipts", "maintenance_before_autonomy", "terminal"]:
		previous_revision = int((combat.call("debug_snapshot") as Dictionary).get("revision", -1))
		check(bool(combat.call("set_phase", phase).get("accepted", false)), "original phase validation accepts " + phase)
		check(assert_revision(combat, phase) > previous_revision, "getter follows authoritative phase revision " + phase)
	for program: Script in [Combat, Combat.MonsterSkillCore, Combat.CombatCheckpoint, Combat.CombatCatalog, Combat.CapabilityCatalog]:
		hot_fallback(combat, program, program.resource_path)
		assert_revision(combat, "restored " + program.resource_path)
	var derived := DerivedCombat.new()
	var derived_value: Dictionary = derived.call("public_revision")
	check(derived_value.get("revision") == 7711 and derived.diagnostic_reads == 1, "derived full diagnostic override is dispatched exactly once")
	derived.free()
	var detached: Node = Combat.new()
	var detached_full: Dictionary = detached.call("debug_snapshot")
	var worker := Thread.new()
	var error := worker.start(func() -> Dictionary: return detached.call("public_revision") as Dictionary)
	check(error == OK, "detached off-main getter starts")
	if error == OK:
		same(worker.wait_to_finish(), detached_full, "off-main uses original complete diagnostic")
	detached.free()
	bench.free()
	combat.free()
	await main_legal_query_pair()
	finish()

func main_legal_query_pair() -> void:
	var main: Node = MainScene.instantiate()
	var flow: Node = main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	for unused in range(4):
		await process_frame
	var started: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {"player_count": 8, "seed": 901626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}))
	check(started.get("accepted") == true, "actual authored Main starts official eight-seat game")
	if started.get("accepted") == true:
		var owner: Node = flow.get_node("V075RuntimeOwner")
		var native_combat: Node = owner.get("_combat_owner")
		check(native_combat.get_script() == Combat, "actual Main owns exact authored native Combat")
		var before: Dictionary = owner.call("presentation_authority_guard_snapshot")
		var saved_cache: Dictionary = owner.get("_v075_submission_legal_actions_cache")
		var saved_source: String = (Combat as Script).source_code
		var military_options := 0
		var scalar_usec := 0
		var full_usec := 0
		for actor_id: String in owner.get("_player_ids"):
			# Clearing only the derived legal-options cache forces the same original
			# authoritative preview read in both lanes; the exact cache is restored.
			owner.set("_v075_submission_legal_actions_cache", {})
			(Combat as Script).source_code = saved_source + "\n# legal query paired full-debug fallback without reload\n"
			var started_usec := Time.get_ticks_usec()
			var full: Array = owner.call("legal_card_actions", actor_id)
			full_usec += Time.get_ticks_usec() - started_usec
			(Combat as Script).source_code = saved_source
			owner.set("_v075_submission_legal_actions_cache", {})
			started_usec = Time.get_ticks_usec()
			var scalar: Array = owner.call("legal_card_actions", actor_id)
			scalar_usec += Time.get_ticks_usec() - started_usec
			same(scalar, full, "actual Main complete legal targets/card bindings/costs " + actor_id)
			for option: Dictionary in scalar:
				if option.get("action_domain") == "military":
					military_options += 1
		owner.set("_v075_submission_legal_actions_cache", saved_cache)
		check((Combat as Script).source_code == saved_source, "actual Main restores exact source String")
		same(owner.call("presentation_authority_guard_snapshot"), before, "actual Main paired legal query preserves full authority")
		cases.append({"case": "actual_Main_legal_query", "military_options": military_options, "full_query_usec": full_usec, "scalar_query_usec": scalar_usec, "revision_target_path_proven": military_options > 0, "no_ROI_claim_if_zero_military_options": true})
	main.queue_free()
	await process_frame

func finish() -> void:
	var report := {"schema": "V076FreshCombatPublicRevisionContractV1", "status": "PASS" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures, "cases": cases, "expected_sources": SOURCES, "NOT_COVERED": ["maintenance publication sequence paired", "natural late-history military target path when initial hand has no military", "true resource hot reload", "hostile direct mutation of rule-validated private authority containers", "FPS/visual/completed-match/release acceptance"]}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file == null:
		push_error("E report write failed")
		quit(1)
		return
	file.store_string(JSON.stringify(report, "\t", true))
	file.close()
	print("V076_FRESH_COMBAT_PUBLIC_REVISION_CONTRACT|status=%s|checks=%d|failures=%s" % [report.status, checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
