extends SceneTree
# Focused actual private Direct Action rejection -> UI transport correlation proof.
# Uses a deliberately incomplete official military request; expected rejected, no fee/authority commit.
# Selected four production candidates + Screen613708 local correlation fix required.
const MainScene := preload("res://scenes/main.tscn")
var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func intent(flow: Node, kind: String, parameters: Dictionary = {}) -> Dictionary:
	return flow.call("submit_intent", flow.call("issue_intent", kind, parameters)) as Dictionary
func run() -> void:
	var pending_saved := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING")
	var worker_saved := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "1")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "")
	var main := MainScene.instantiate()
	var flow := main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	for startup_frame in range(4):
		await process_frame
	check(bool(intent(flow, "new_game.start", {"player_count": 8, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}).get("accepted", false)), "genesis")
	for coach_ready_frame in range(4):
		await process_frame
	var skip_buttons: Array[Node] = main.find_children("CoachSkipAll", "Button", true, false)
	for skip_node: Node in skip_buttons:
		var skip_button: Button = skip_node as Button
		if skip_button.is_visible_in_tree() and not skip_button.disabled:
			skip_button.emit_signal("pressed")
	for coach_fence_frame in range(6):
		await process_frame
	check(not bool(main.get_node("V075GameScreen").get("_coach_pacing_gate_active")), "actual CoachSkipAll closes pause")
	var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	check(menu != null and bool(menu.call("close_to_table")), "official initial menu closed")
	check(bool(intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "official1x")
	for unused in range(3):
		await process_frame
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var screen := main.get_node("V075GameScreen")
	check(str(screen.get("_viewer_player_id")) == str(owner.call("local_player_id")), "local owner-private Screen identity")
	var private_rows: Array = []
	flow.connect("owner_private_receipt_ready", func(row: Dictionary) -> void: private_rows.append(row.duplicate(true)))
	flow.call("_process", 0.05)
	check(bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get("consumer_pending", false)), "first Tick pending")
	# Simulate only the existing military UI mode; do not fabricate a valid authority binding.
	screen.set("_current_action_mode", "military")
	var request: Dictionary = flow.call("issue_intent", "combat.military_mission.select", {})
	var input_id := str(request["intent_id"])
	var buffered: Dictionary = flow.call("submit_intent", request)
	check(bool(buffered.get("buffered", false)) and not buffered.has("accepted"), "official military input remains transport only")
	check((screen.get("_v076_buffered_action_context_by_intent") as Dictionary).has(input_id) and bool(screen.get("_action_submission_pending")), "Screen retains military transport context")
	var steps := 0
	while bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get("consumer_pending", false)) and steps < 2000:
		flow.call("_process", 0.0)
		await process_frame
		steps += 1
	check(steps < 2000, "original seven-AI continuation completes")
	var drain := 0
	while bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) and drain < 2000:
		flow.call("_process", 0.0)
		await process_frame
		drain += 1
	check(drain < 2000, "complete publication before military official admission")
	intent(flow, "ui.pacing.set", {"multiplier": 0})
	var local_id := str(owner.call("local_player_id"))
	var cash: Object = (owner.get("_cash_by_player") as Dictionary)[local_id]
	var before := JSON.stringify(cash.call("capture_checkpoint_v1"), "", true)
	flow.call("_process", 0.0)
	var official: Dictionary = {}
	for row in private_rows:
		if str(row.get("receipt_id", "")) == input_id:
			official = row as Dictionary
	check(str(official.get("schema", "")) == "V076OwnerPrivateMilitaryApplicationReceiptV1" and not bool(official.get("accepted", true)) and not official.has("intent_id"), "existing official private DTO uses receipt_id with expected rejection")
	check(not (screen.get("_v076_buffered_action_context_by_intent") as Dictionary).has(input_id), "exact receipt_id clears only matching buffered UI context")
	check(not bool(screen.get("_action_submission_pending")), "original military feedback clears pending after official private receipt")
	check(JSON.stringify(cash.call("capture_checkpoint_v1"), "", true) == before, "rejected input pays no fee")
	check(int(kernel.call("current_tick")) == 1 and int(owner.get("_clock_msec")) == 50, "official input admission creates no next Tick")
	main.queue_free()
	for unused in range(4):
		await process_frame
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", pending_saved)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", worker_saved)
	print("V076_PENDING_PRIVATE_RECEIPT_UI_CORRELATION|status=%s|checks=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
