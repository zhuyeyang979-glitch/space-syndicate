extends SceneTree
# Small actual-Main negative fixture. Selected four official candidate files required.
# Expected Owner rejection in invalid_cursor is a deliberate authority failure; no recovery is claimed.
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
func _case(kind: String) -> void:
	var main := MainScene.instantiate()
	var flow := main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	for startup_frame in range(4):
		await process_frame
	var rows: Array = []
	var resolutions: Array = []
	flow.connect("receipt_ready", func(row: Dictionary) -> void: rows.append(row.duplicate(true)))
	flow.connect("public_resolution_ready", func(row: Dictionary) -> void: resolutions.append(row.duplicate(true)))
	check(bool(intent(flow, "new_game.start", {"player_count": 8, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}).get("accepted", false)), "negative genesis")
	for coach_ready_frame in range(4):
		await process_frame
	var screen: Node = main.get_node("V075GameScreen")
	var skip_buttons: Array[Node] = main.find_children("CoachSkipAll", "Button", true, false)
	for skip_node: Node in skip_buttons:
		var skip_button: Button = skip_node as Button
		if skip_button.is_visible_in_tree() and not skip_button.disabled:
			skip_button.emit_signal("pressed")
	for coach_fence_frame in range(6):
		await process_frame
	check(not bool(screen.get("_coach_pacing_gate_active")), "official CoachSkipAll releases teaching gate")
	var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	check(menu != null and menu.has_method("close_to_table"), "negative authored menu lifecycle present")
	if menu != null and menu.has_method("close_to_table"):
		check(bool(menu.call("close_to_table")), "negative initial menu closed to table")
	check(bool(intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "negative official 1x pacing after menu release")
	for unused in range(3):
		await process_frame
	check(int(flow.get("_effective_playtest_pace_multiplier")) == 1 and flow.process_mode == Node.PROCESS_MODE_DISABLED, "negative manual process owns first Tick at effective1x")
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	flow.call("_process", 0.05)
	check(bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get("consumer_pending", false)), "negative begins in explicit pending")
	var clock: int = int(owner.get("_clock_msec"))
	var tick: int = int(kernel.call("current_tick"))
	var match_id: String = str(owner.get("_match_id"))
	check(not bool(intent(flow, "persistence.save").get("accepted", true)), "save rejects middle Tick")
	check(not bool(intent(flow, "persistence.continue").get("accepted", true)), "continue rejects middle Tick")
	var first: Dictionary = flow.call("issue_intent", "submission.lock", {})
	check(bool((flow.call("submit_intent", first) as Dictionary).get("buffered", false)), "lock is only transport queued")
	var cancellation := intent(flow, "ui.pending_input.cancel", {"intent_id": first["intent_id"]})
	check(bool(cancellation.get("cancelled", false)) and not cancellation.has("accepted"), "mode cancellation removes only unaccepted input")
	check(not bool((owner.get("_locked_by_player") as Dictionary).get(owner.call("local_player_id"), false)), "cancel does not lock authority")
	check(not bool(intent(flow, "ui.pending_input.cancel", {"intent_id": first["intent_id"]}).get("cancelled", true)), "duplicate cancel cannot touch accepted authority")
	var abandoned: Dictionary = flow.call("issue_intent", "submission.lock", {})
	flow.call("submit_intent", abandoned)
	var restart := intent(flow, "new_game.start", {"player_count": 8, "seed": 900626425})
	check(bool(restart.get("buffered", false)) and not restart.has("accepted"), "restart requests queued only after cancelling old transport")
	check(str(owner.get("_match_id")) == match_id and int(kernel.call("current_tick")) == tick, "restart request never changes active match/Tick")
	var restart_cancel_found := false
	for row in rows:
		if str(row.get("intent_id", "")) == str(abandoned["intent_id"]) and str(row.get("schema", "")) == "V076BufferedInputCancellationV1" and str(row.get("reason_code", "")) == "restart_requested":
			restart_cancel_found = true
	check(restart_cancel_found, "restart explicitly cancels old unaccepted FIFO")
	check(bool(intent(flow, "ui.pacing.set", {"multiplier": 0}).get("accepted", false)), "Pause immediate")
	var state_before: String = str(kernel.call("state_fingerprint"))
	# Inject a presentation-only sentinel to prove failure never drains partial output.
	var fifo: Array = flow.get("_v076_projection_fifo")
	fifo.append({"kind": "resolution", "payload": {"schema": "PendingNegativeUnpublishedSentinel", "marker": kind}})
	flow.set("_v076_projection_fifo", fifo)
	if kind == "disconnect":
		kernel.disconnect("tick_committed", Callable(flow, "_on_v076_tick_committed"))
	elif kind == "invalid_cursor":
		var cursor: Dictionary = owner.get("_v076_ai_pending_state")
		cursor["step"] = "invalid-negative-step"
		owner.set("_v076_ai_pending_state", cursor)
	elif kind == "exit":
		main.queue_free()
		for unused in range(4):
			await process_frame
		var exit_cancel_found := false
		for row in rows:
			if str(row.get("schema", "")) == "V076BufferedInputCancellationV1" and str(row.get("reason_code", "")) == "flow_exit":
				exit_cancel_found = true
		check(exit_cancel_found and resolutions.is_empty(), "exit cancels remaining transport and never publishes partial output")
		return
	flow.call("_process", 0.0)
	var fault: Dictionary = flow.call("pending_submission_tick_snapshot")
	check(not str(fault.get("fault_reason", "")).is_empty() and not bool(fault.get("can_resume", true)), "resume failure locks the Flow once")
	check(int(fault.get("buffered_input_count", -1)) == 0, "failure cancels only all unaccepted transport")
	check(resolutions.is_empty(), "failure never releases partial output FIFO")
	check(int(kernel.call("current_tick")) == tick and int(owner.get("_clock_msec")) == clock, "failure does not advance clock")
	check(not bool((kernel.call("capture_snapshot") as Dictionary).get("accepted", true)), "failed/pending checkpoint refuses")
	check(not bool((kernel.call("build_replay_recipe") as Dictionary).get("accepted", true)), "failed/pending replay refuses")
	if kind == "disconnect":
		check(str(kernel.call("state_fingerprint")) == state_before, "disconnected consumer preserves Kernel authority")
	var frozen_cursor := JSON.stringify(owner.get("_v076_ai_pending_state"), "", true)
	var frozen_fifo := JSON.stringify(flow.get("_v076_projection_fifo"), "", true)
	for unused in range(3):
		flow.call("_process", 0.5)
	check(JSON.stringify(owner.get("_v076_ai_pending_state"), "", true) == frozen_cursor and JSON.stringify(flow.get("_v076_projection_fifo"), "", true) == frozen_fifo, "fault latch prevents retry or partial publication on following frames")
	check(not bool(intent(flow, "new_game.start", {"player_count": 8}).get("accepted", true)), "failed in-flight restart rejects instead of midstate recovery")
	main.queue_free()
	for unused in range(4):
		await process_frame
func run() -> void:
	var pending_saved := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING")
	var worker_saved := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "1")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "")
	for kind in ["disconnect", "invalid_cursor", "exit"]:
		await _case(kind)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", pending_saved)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", worker_saved)
	print("V076_PENDING_MAIN_LIFECYCLE_NEGATIVE|status=%s|checks=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
