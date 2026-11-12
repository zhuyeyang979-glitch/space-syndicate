extends "res://tests/v076_pending_private_skill_exact_once_actual.gd"
# Reuses the actual Main and pointer helpers. The UI
# combat projection is synthetic and does not create an owned monster. A real
# Flow/Kernel tick must produce the barrier and Flow must produce the rejection;
# no receipt, barrier flag, game authority or outcome is injected.
var barrier_click_covered := false

func _run() -> void:
	var old_worker := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	var old_ai := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "")
	_expect(OS.get_environment("V076_SCREEN_PROJECTION_STEPS") != "1", "screen projection input hold is not forced by the fixture")
	var main := MainScene.instantiate()
	var flow := main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	for unused in range(4):
		await process_frame
	var started := _intent(flow, "new_game.start", {"player_count": 4, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_expect(bool(started.get("accepted", false)), "real flow starts game")
	if not bool(started.get("accepted", false)):
		await _barrier_finish(main, flow, old_worker, old_ai)
		return
	for skip_node in main.find_children("CoachSkipAll", "Button", true, false):
		var skip := skip_node as Button
		if skip.is_visible_in_tree() and not skip.disabled:
			skip.pressed.emit()
	for unused in range(6):
		await process_frame
	var menu := main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	_expect(menu != null and bool(menu.call("close_to_table")), "table is open")
	var initial := flow.call("local_snapshot") as Dictionary
	var queued := false
	for option_variant in initial.get("legal_actions", []) as Array:
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "facility")) != "facility":
			continue
		var queued_receipt := _intent(flow, "card.queue", {"card_instance_id": str(option.get("card_instance_id", "")), "target_slot_id": str(option.get("target_slot_id", ""))})
		if bool(queued_receipt.get("accepted", false)):
			queued = true
			break
	_expect(queued, "actual legal card queues without injected assets")
	var locked := _intent(flow, "submission.lock")
	_expect(bool(locked.get("accepted", false)), "actual local lock")
	var pace := _intent(flow, "ui.pacing.set", {"multiplier": 1})
	_expect(bool(pace.get("accepted", false)), "actual one-times pace")
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var screen := main.get_node("V075GameScreen")
	var local_id := str(owner.call("local_player_id"))
	var surface := main.get_node(COMBAT_SURFACE_NODE_PATH)
	var cards := main.get_node(SKILL_CARDS_NODE_PATH)
	# Only the typed presentation snapshot is synthetic; no gameplay owner or
	# asset/monster state is changed. This cannot prove a naturally owned skill.
	screen.call("apply_combat_projection", _projection(local_id), SOURCE_ID)
	await process_frame
	var button := _skill_button(cards)
	_expect(button != null and not button.disabled, "synthetic presentation gives an enabled real skill control")
	var accepted_intents: Array[Dictionary] = []
	var public_receipts: Array[Dictionary] = []
	var private_receipts: Array[Dictionary] = []
	screen.connect("application_intent_requested", func(row: Dictionary) -> void:
		if str(row.get("intent_kind", "")) == PRIVATE_SKILL_KIND:
			accepted_intents.append(row.duplicate(true))
	)
	flow.connect("receipt_ready", func(row: Dictionary) -> void:
		public_receipts.append(row.duplicate(true))
	)
	flow.connect("owner_private_receipt_ready", func(row: Dictionary) -> void:
		if str(row.get("intent_kind", "")) == PRIVATE_SKILL_KIND:
			private_receipts.append(row.duplicate(true))
	)
	var next_us := int(kernel.call("next_tick_elapsed_input_us"))
	_expect(next_us > 0, "real kernel has an elapsed quantum")
	if next_us > 0:
		flow.call("_process", float(next_us) / 1000000.0)
	var barrier := bool(flow.call("_v076_projection_barrier_active"))
	_expect(barrier, "actual production tick opened projection barrier")
	# Re-read after the actual tick: the old Control may have been rebuilt.
	button = _skill_button(cards)
	if barrier and (not is_instance_valid(button) or not button.is_visible_in_tree()):
		_expect(false, "UNCOVERED: skill control absent or not visible after barrier")
	elif barrier and button.disabled:
		var dock := main.get_node(SKILL_DOCK_NODE_PATH)
		var justified := bool(dock.get("_submission_pending")) or not bool(dock.get("_requests_allowed")) or str(button.get_meta("skill_state", "")) != "READY"
		_expect(justified, "disabled skill control reflects its existing dock guard")
		_expect(false, "UNCOVERED: skill control disabled during barrier; no forced click")
	elif barrier:
		var fifo_before := flow.call("projection_publication_snapshot") as Dictionary
		var runtime_before := owner.call("debug_snapshot") as Dictionary
		var flow_before := flow.call("debug_snapshot") as Dictionary
		var click := await _root_click(button, surface)
		_expect(
			int(click.get("down", 0)) == 1 and int(click.get("up", 0)) == 1
			and int(click.get("activation", 0)) == 1,
			"root pointer activated real skill control"
		)
		var public_skill := public_receipts.any(func(row: Dictionary) -> bool:
			return str(row.get("intent_kind", "")) == PRIVATE_SKILL_KIND
		)
		_expect(
			accepted_intents.size() == 1 and private_receipts.size() == 1 and not public_skill,
			"one skill input receives exactly one owner-private receipt and no public receipt"
		)
		if accepted_intents.size() == 1 and private_receipts.size() == 1:
			var receipt := private_receipts[0]
			barrier_click_covered = (
				int(click.get("activation", 0)) == 1
				and str(receipt.get("schema", "")) == "V075OwnerPrivateApplicationReceiptV1"
				and str(receipt.get("receipt_scope", "")) == "owner_private"
				and receipt.get("accepted") == false
				and str(receipt.get("reason_code", "")) == "projection_publication_pending"
				and str(receipt.get("intent_id", "")) == str(accepted_intents[0].get("intent_id", ""))
			)
			_expect(barrier_click_covered, "real Flow creates matching barrier rejection")
			var pending := screen.call("combat_debug_snapshot") as Dictionary
			var dock := main.get_node(SKILL_DOCK_NODE_PATH)
			_expect(
				not bool(pending.get("private_skill_submission_pending", true))
				and not bool((dock.call("debug_snapshot") as Dictionary).get("submission_pending", true)),
				"matching real rejection clears Screen and Dock pending"
			)
			var status := screen.get_node("%Status") as Label
			var action := screen.get_node("%ActionStatus") as Label
			_expect(
				status.text == "正在呈现已结算的行动，请稍候再操作" and action.text == status.text,
				"both labels explain real barrier rejection"
			)
		var flow_after := flow.call("debug_snapshot") as Dictionary
		var last := flow_after.get("last_receipt", {}) as Dictionary
		_expect(
			last == {
				"schema": "V075ApplicationReceiptRedactionV1", "accepted": false,
				"receipt_scope": "owner_private_redacted", "ruleset_id": "v0.7.5",
			},
			"public Flow diagnostics redact private intent and source identity"
		)
		var fifo_after := flow.call("projection_publication_snapshot") as Dictionary
		var runtime_after := owner.call("debug_snapshot") as Dictionary
		_expect(
			_counter_delta(fifo_before, fifo_after, "pending_event_count") == 0
			and _counter_delta(fifo_before, fifo_after, "delivered_event_count") == 0,
			"immediate rejection neither extends nor drains the publication FIFO"
		)
		_expect(
			_counter_delta(flow_before, flow_after, "private_skill_submit_count") == 0
			and _counter_delta(runtime_before, runtime_after, "private_skill_submission_entry_count") == 0,
			"barrier rejection never enters private skill authority"
		)
		var public_before := public_receipts.size()
		var ordinary := _intent(flow, "track.acquire", {"source_instance_id": "barrier-probe"})
		_expect(
			str(ordinary.get("schema", "")) == "V075ApplicationReceiptV1"
			and ordinary.get("accepted") == false
			and str(ordinary.get("reason_code", "")) == "projection_publication_pending"
			and str(ordinary.get("player_message", "")) == "正在呈现已结算的行动，请稍候再操作"
			and public_receipts.size() == public_before + 1 and public_receipts.back() == ordinary,
			"ordinary action still receives the immediate generic barrier rejection"
		)
	await _barrier_finish(main, flow, old_worker, old_ai)

func _barrier_finish(main: Node, flow: Node, old_worker: String, old_ai: String) -> void:
	var deadline := Time.get_ticks_msec() + 20000
	while is_instance_valid(flow) and bool(flow.call("_v076_projection_barrier_active")) and Time.get_ticks_msec() < deadline:
		flow.call("_process", 0.0)
		await process_frame
	var drained := is_instance_valid(flow) and not bool(flow.call("_v076_projection_barrier_active"))
	_expect(drained, "owned production barrier drained before teardown")
	if not drained:
		push_error("Owned barrier remains active; preserving scene, do not force teardown")
		return
	main.queue_free()
	for unused in range(4):
		await process_frame
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", old_worker)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", old_ai)
	_expect(barrier_click_covered, "UNCOVERED: no verified barrier click and matching real rejection")
	print("SPACE_PRIVATE_SKILL_REAL_BARRIER_COMPONENT_V2|status=%s|covered=%s|passed=%d|total=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", str(barrier_click_covered), _checks - _failures.size(), _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
