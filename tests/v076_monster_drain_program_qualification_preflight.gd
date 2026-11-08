extends SceneTree
# Native Main identity/source eligibility only. No frame-rate or gameplay verdict.
const Main := preload("res://scenes/main.tscn")
const Core := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
var checks: int = 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures.append(name)
func run() -> void:
	var main: Node = Main.instantiate()
	var flow: Node = main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	for unused: int in range(3):
		await process_frame
	var parameters: Dictionary = {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
	var started: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "new_game.start", parameters)) as Dictionary
	check(bool(started.get("accepted", false)), "native_main_genesis")
	var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
	check(is_instance_valid(owner), "native_owner")
	var qualified: Dictionary = {}
	if is_instance_valid(owner):
		var helper: Variant = owner.get("_v076_batch_maintenance")
		check(helper is Callable and (helper as Callable).is_valid(), "native_batch_helper")
		if helper is Callable and (helper as Callable).is_valid():
			qualified = (helper as Callable).call("qualified") as Dictionary
		check(bool(qualified.get("accepted", false)), "native_batch_source_closure")
	var core_script: Script = Core as Script
	var core_guard: Variant = core_script.call("_make_native_validator_source_guard", false)
	check(core_guard is Callable and bool((core_guard as Callable).call()), "native_core_validator_source_closure")
	var monster_drain_diagnostic: Dictionary = _monster_drain_program_diagnostic(flow)
	check(bool(monster_drain_diagnostic.get("valid", false)) and bool(monster_drain_diagnostic.get("actual_original_guard_result", false)), "native_monster_drain_original_program_guard")
	var report: Dictionary = {"monster_drain_program_diagnostic": monster_drain_diagnostic, "scope": "native_main_source_eligibility_only", "checks": checks, "failures": failures, "batch_qualified": qualified, "authoritative_ticks_advanced": false, "fps_acceptance": false, "boundary_profile_env": OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE")}
	print("V076_NATIVE_SOURCE_CLOSURE_REPORT|", JSON.stringify(report))
	main.queue_free()
	await process_frame
	print("V076_NATIVE_SOURCE_CLOSURE|status=", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
func _monster_drain_program_diagnostic(flow: Node) -> Dictionary:
	var adapter: Node = flow.get("_v076_production_adapter") as Node
	var owner: Node = flow.get("_runtime_owner") as Node
	var kernel: Node = flow.get("_v076_kernel") as Node
	if not is_instance_valid(adapter) or not is_instance_valid(owner) or not is_instance_valid(kernel):
		return {"valid": false, "reason": "actual_native_bindings_missing"}
	var fs: GDScript = flow.get_script() as GDScript
	var ads: GDScript = adapter.get_script() as GDScript
	var os: GDScript = owner.get_script() as GDScript
	var ks: GDScript = kernel.get_script() as GDScript
	if fs == null or ads == null or os == null or ks == null:
		return {"valid": false, "reason": "native_gdscript_missing"}
	var constants: Dictionary = ads.get_script_constant_map()
	var fp: String = str(constants.get("MONSTER_DRAIN_FLOW_SOURCE_PATH", ""))
	var fh: String = str(constants.get("MONSTER_DRAIN_FLOW_SOURCE_SHA256", ""))
	var ap: String = str(constants.get("MONSTER_DRAIN_OWN_SOURCE_PATH", ""))
	var ah: String = str(constants.get("MONSTER_DRAIN_OWN_SOURCE_DIGEST", ""))
	var literal: String = 'const MONSTER_DRAIN_OWN_SOURCE_DIGEST := "%s"' % ah
	var empty_literal: String = 'const MONSTER_DRAIN_' + 'OWN_SOURCE_DIGEST := ""'
	var physical_flow: String = FileAccess.get_file_as_string(fp)
	var physical_adapter: String = FileAccess.get_file_as_string(ap)
	var gates: Dictionary = {
		"flow_native_identity": fs == load(fp), "adapter_native_identity": ads == load(ap),
		"kernel_native_identity": ks == load("res://scripts/v076/simulation/v076_deterministic_kernel.gd"),
		"owner_native_identity": os == load("res://scripts/v075_runtime/v075_runtime_owner.gd"),
		"flow_path": fs.resource_path == fp, "flow_base_is_native": fs.get_base_script() == null,
		"flow_compiled_hash": fs.source_code.sha256_text().to_upper() == fh,
		"flow_physical_hash": physical_flow.sha256_text().to_upper() == fh,
		"adapter_path": ads.resource_path == ap, "adapter_base_is_native": ads.get_base_script() == null,
		"kernel_path": ks.resource_path == "res://scripts/v076/simulation/v076_deterministic_kernel.gd",
		"owner_path": os.resource_path == "res://scripts/v075_runtime/v075_runtime_owner.gd",
		"adapter_compiled_literal_count": ads.source_code.count(literal) == 1,
		"adapter_physical_literal_count": physical_adapter.count(literal) == 1,
		"adapter_compiled_normalized_hash": ads.source_code.replace(literal, empty_literal).sha256_text().to_upper() == ah,
		"adapter_physical_normalized_hash": physical_adapter.replace(literal, empty_literal).sha256_text().to_upper() == ah,
	}
	var failed_gates: Array[String] = []
	for name: String in gates:
		if gates[name] != true: failed_gates.append(name)
	var qualified: bool = adapter.has_method("_monster_receipt_drain_program_qualified") and bool(adapter.call("_monster_receipt_drain_program_qualified", flow))
	return {"valid": true, "actual_original_guard_result": qualified, "failed_gates": failed_gates,
		"gates": gates, "expected_flow_sha256": fh, "compiled_flow_sha256": fs.source_code.sha256_text().to_upper(),
		"physical_flow_sha256": physical_flow.sha256_text().to_upper(), "expected_adapter_normalized_sha256": ah,
		"compiled_adapter_normalized_sha256": ads.source_code.replace(literal, empty_literal).sha256_text().to_upper(),
		"physical_adapter_normalized_sha256": physical_adapter.replace(literal, empty_literal).sha256_text().to_upper(),
		"constructed_drain_flag": bool(flow.get("_v076_monster_receipt_drain_pending_enabled")),
		"constructed_private_flag": bool(flow.get("_v076_private_damage_pending_enabled")),
		"constructed_map_flag": bool(flow.get("_v076_map_worker_candidate_enabled")),
		"tick": int(kernel.call("current_tick")), "cursor_admitted": false, "authority_receipts_consumed": false,
		"scope": "actual_Main_native_program_qualification_no_tick_no_receipt_no_fps"}
