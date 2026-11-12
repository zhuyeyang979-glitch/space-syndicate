extends "res://tests/v076_pending_private_skill_exact_once_actual.gd"
# Small actual-Main negative fixture. Selected four official candidate files required.
# Expected Owner rejection in invalid_cursor is a deliberate authority failure; no recovery is claimed.
var checks := 0
var failures: Array[String] = []
var private_fault_covered := false
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func intent(flow: Node, kind: String, parameters: Dictionary = {}) -> Dictionary:
	return flow.call("submit_intent", flow.call("issue_intent", kind, parameters)) as Dictionary
func _case(kind: String, private_skill_probe := false) -> void:
	var main := MainScene.instantiate()
	var flow := main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	for startup_frame in range(4):
		await process_frame
	var rows: Array[Dictionary] = []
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
	var restart_after_fault := intent(flow, "new_game.start", {"player_count": 8})
	check(not bool(restart_after_fault.get("accepted", true)), "failed in-flight restart rejects instead of midstate recovery")
	if private_skill_probe:
		check(
			restart_after_fault.get("schema") == "V075ApplicationReceiptV1"
			and restart_after_fault.get("reason_code") == "pending_tick_failed_requires_review"
			and _receipt_for_id(rows, str(restart_after_fault.get("intent_id", ""))) == restart_after_fault,
			"ordinary fault rejection stays on the generic receipt path"
		)
		private_fault_covered = await _verify_private_fault(main, rows)
	main.queue_free()
	for unused in range(4):
		await process_frame
func _verify_private_fault(main: Node, generic_receipts: Array[Dictionary]) -> bool:
	var flow := main.get_node("V075RuntimeComposition")
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var screen := main.get_node("V075GameScreen")
	var dock := main.get_node(SKILL_DOCK_NODE_PATH)
	var surface := main.get_node(COMBAT_SURFACE_NODE_PATH)
	var fault_before := flow.call("pending_submission_tick_snapshot") as Dictionary
	var authority_before := str(kernel.call("state_fingerprint"))
	var fifo_before := JSON.stringify(flow.get("_v076_projection_fifo"), "", true)
	var tick_before := int(kernel.call("current_tick"))
	var clock_before := int(owner.get("_clock_msec"))
	var runtime_before := owner.call("debug_snapshot") as Dictionary
	var flow_before := flow.call("debug_snapshot") as Dictionary
	var submitted: Array[Dictionary] = []
	var private_receipts: Array[Dictionary] = []
	screen.connect(&"application_intent_requested", func(row: Dictionary) -> void:
		if row.get("intent_kind") == PRIVATE_SKILL_KIND:
			submitted.append(row.duplicate(true))
	)
	flow.connect(&"owner_private_receipt_ready", func(row: Dictionary) -> void:
		if row.get("intent_kind") == PRIVATE_SKILL_KIND:
			private_receipts.append(row.duplicate(true))
	)
	# Supply only the skill presentation. The real disconnected consumer
	# above latched the fault, and no owned monster or gameplay state is injected.
	screen.call("apply_combat_projection", _projection(str(owner.call("local_player_id"))), SOURCE_ID)
	await process_frame
	var button := _skill_button(main.get_node(SKILL_CARDS_NODE_PATH))
	if button == null or button.disabled or not button.is_visible_in_tree():
		check(false, "UNCOVERED: faulted Main skill button cannot be activated")
		return false
	var click := await _root_click(button, surface)
	var request_id := str(submitted[0].get("intent_id", "")) if submitted.size() == 1 else ""
	var owner_result := _receipt_for_id(private_receipts, request_id)
	var generic_result := _receipt_for_id(generic_receipts, request_id)
	var result := owner_result if not owner_result.is_empty() else generic_result
	var covered: bool = (
		not str(fault_before.get("fault_reason", "")).is_empty() and not request_id.is_empty()
		and int(click.get("down", 0)) == 1 and int(click.get("up", 0)) == 1
		and int(click.get("activation", 0)) == 1 and result.get("accepted") == false
		and result.get("reason_code") == "pending_tick_failed_requires_review"
	)
	check(covered, "UNCOVERED: real pointer must reach matching refusal in disconnected Main")
	check(
		private_receipts.size() == 1 and owner_result.get("schema") == "V075OwnerPrivateApplicationReceiptV1"
		and owner_result.get("receipt_scope") == "owner_private" and generic_result.is_empty(),
		"fresh faulted skill gets exactly one immediate owner-only refusal"
	)
	var dock_debug := dock.call("debug_snapshot") as Dictionary
	check(
		not bool(screen.get("_private_pending")) and not bool(dock_debug.get("submission_pending", true)),
		"fault rejection clears Screen and Dock waiting"
	)
	var status := screen.get_node("%Status") as Label
	var action := screen.get_node("%ActionStatus") as Label
	check(
		status.text == "对局运行遇到问题，请重新打开试玩后重试。" and action.text == status.text,
		"both labels tell the player how to recover from the fault"
	)
	var flow_after := flow.call("debug_snapshot") as Dictionary
	check(
		flow_after.get("last_receipt") == {
			"schema": "V075ApplicationReceiptRedactionV1", "accepted": false,
			"receipt_scope": "owner_private_redacted", "ruleset_id": "v0.7.5",
		},
		"public Flow diagnostics redact the rejected private identity"
	)
	check(
		JSON.stringify(flow.get("_v076_projection_fifo"), "", true) == fifo_before
		and (flow.call("pending_submission_tick_snapshot") as Dictionary) == fault_before
		and str(kernel.call("state_fingerprint")) == authority_before
		and int(kernel.call("current_tick")) == tick_before and int(owner.get("_clock_msec")) == clock_before
		and _counter_delta(flow_before, flow_after, "private_skill_submit_count") == 0
		and _counter_delta(runtime_before, owner.call("debug_snapshot"), "private_skill_submission_entry_count") == 0,
		"private refusal preserves the frozen FIFO, fault, clock, and authority"
	)
	# The existing disconnect fixture already pins a synthetic FIFO sentinel.
	# Add a synthetic queued private result to exercise the replay guard.
	var replay := flow.call("issue_intent", PRIVATE_SKILL_KIND, {}) as Dictionary
	var fifo: Array = flow.get("_v076_projection_fifo")
	fifo.append({"kind": "private_receipt", "payload": {"intent_id": replay.get("intent_id")}})
	var staged_fifo := JSON.stringify(fifo, "", true)
	var generic_count := generic_receipts.size()
	var private_count := private_receipts.size()
	var replay_result := flow.call("submit_intent", replay) as Dictionary
	check(
		replay_result.get("schema") == "V075ApplicationReceiptV1" and replay_result.get("accepted") == false
		and replay_result.get("reason_code") == "pending_tick_failed_requires_review"
		and generic_receipts.size() == generic_count and private_receipts.size() == private_count
		and JSON.stringify(flow.get("_v076_projection_fifo"), "", true) == staged_fifo
		and (flow.call("debug_snapshot") as Dictionary).get("last_receipt") == flow_after.get("last_receipt"),
		"fault replay cannot emit a replacement receipt for a queued private result"
	)
	var pause_result := intent(flow, "ui.pacing.set", {"multiplier": 0})
	var cancel_result := intent(flow, "ui.pending_input.cancel", {"intent_id": request_id})
	check(
		pause_result.get("accepted") == true
		and cancel_result.get("schema") == "V076BufferedInputCancellationV1"
		and cancel_result.get("cancelled") == false and cancel_result.get("reason_code") == "buffered_input_not_found",
		"fault still allows pacing and cancellation; rejected skill is not buffered"
	)
	return covered


func _run() -> void:
	var pending_saved := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING")
	var worker_saved := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "1")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "")
	var private_skill_probe := OS.get_cmdline_user_args().has("private-fault")
	if private_skill_probe:
		await _case("disconnect", true)
	else:
		for kind in ["disconnect", "invalid_cursor", "exit"]:
			await _case(kind)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", pending_saved)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", worker_saved)
	var status := "PASS" if failures.is_empty() else "FAIL"
	if private_skill_probe:
		print("V076_PENDING_PRIVATE_SKILL_FAULT|status=%s|covered=%s|checks=%d|failures=%s" % [
			status, str(private_fault_covered), checks, JSON.stringify(failures),
		])
	else:
		print("V076_PENDING_MAIN_LIFECYCLE_NEGATIVE|status=%s|checks=%d|failures=%s" % [
			status, checks, JSON.stringify(failures),
		])
	quit(0 if failures.is_empty() else 1)
