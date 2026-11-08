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
	var report: Dictionary = {"scope": "native_main_source_eligibility_only", "checks": checks, "failures": failures, "batch_qualified": qualified, "authoritative_ticks_advanced": false, "fps_acceptance": false, "boundary_profile_env": OS.get_environment("SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE")}
	print("V076_NATIVE_SOURCE_CLOSURE_REPORT|", JSON.stringify(report))
	main.queue_free()
	await process_frame
	print("V076_NATIVE_SOURCE_CLOSURE|status=", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)