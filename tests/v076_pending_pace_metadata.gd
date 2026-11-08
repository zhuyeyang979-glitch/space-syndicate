extends SceneTree
const MainScene := preload("res://scenes/main.tscn")
func _init() -> void:
	call_deferred("run")
func submit(flow: Node, kind: String, parameters: Dictionary = {}) -> Dictionary:
	return flow.call("submit_intent", flow.call("issue_intent", kind, parameters)) as Dictionary
func run() -> void:
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "1")
	var main := MainScene.instantiate()
	var flow := main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	flow.connect("pacing_state_changed", func(row: Dictionary) -> void:
		print("PENDING_PACE_TRANSITION|" + JSON.stringify({"requested": row.get("multiplier"), "effective": row.get("effective_multiplier"), "stack": get_stack()})))
	root.add_child(main)
	for n in range(4):
		await process_frame
	var start := submit(flow, "new_game.start", {"player_count": 8, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	var menu: Node = main.get_node("CommercialMenuLifecycleApplicationFlowController")
	print("PENDING_PACE_START|"+JSON.stringify({"accepted":start.get("accepted"),"closed":menu.call("close_to_table")}))
	print("PENDING_PACE_SET|"+JSON.stringify(submit(flow,"ui.pacing.set",{"multiplier":1})))
	for n in range(3):
		await process_frame
	print("PENDING_PACE_BEFORE_TICK|"+JSON.stringify({"pace":flow.call("pacing_snapshot"), "menu_visible":menu.call("is_menu_visible"), "menu":menu.call("debug_snapshot"),"production_ready":flow.get("_v076_production_ready"),"monster_ready":flow.get("_v076_monster_production_ready")}))
	flow.call("_process",0.05)
	print("PENDING_PACE_AFTER_TICK|"+JSON.stringify(flow.call("pending_submission_tick_snapshot")))
	main.free()
	print("PENDING_PACE_DIAGNOSTIC_COMPLETE")
	quit(0)