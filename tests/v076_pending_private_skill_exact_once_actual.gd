extends SceneTree
# Actual Main + real root.push_input proof for buffered private-skill single-flight.
# The typed UI projection is synthetic and authority remains untouched; RuntimeOwner
# must fail closed after exactly one buffered submission.

const MainScene := preload("res://scenes/main.tscn")
const PRIVATE_SKILL_KIND := "combat.monster_private_skill.request"
const SOURCE_ID := "monster.ui.pending.exact_once.01"
const SKILL_ID := "skill.ui.pending.exact_once.l1"
const COMBAT_SURFACE_NODE_PATH := (
	"V075GameScreen/RootMargin/Shell/TableArea/V075RightSidebar/"
	+ "V075CombatStackHost/"
	+ "V075CombatOverlay/Margin/Rows/SurfaceHost/CombatSurface"
)
const SKILL_DOCK_NODE_PATH := COMBAT_SURFACE_NODE_PATH + "/Rows/PrivateGrid/SkillDock"
const SKILL_CARDS_NODE_PATH := SKILL_DOCK_NODE_PATH + "/Margin/Rows/SkillScroll/SkillCards"

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)


func _intent(flow: Node, kind: String, parameters: Dictionary = {}) -> Dictionary:
	return flow.call(
		"submit_intent",
		flow.call("issue_intent", kind, parameters)
	) as Dictionary


func _run() -> void:
	if OS.get_cmdline_user_args().has("bounded-projection-fault"):
		await _run_bounded_projection_fault()
		return
	var pending_saved := OS.get_environment(
		"SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING"
	)
	var worker_saved := OS.get_environment(
		"SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER"
	)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "1")
	var projection_fault_probe := OS.get_cmdline_user_args().has("projection-fault")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1" if projection_fault_probe else "")
	var main := MainScene.instantiate()
	var flow := main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	for unused in range(4):
		await process_frame
	_expect(bool(_intent(flow, "new_game.start", {
		"player_count": 8,
		"seed": 900627041,
		"map_seed": 900627041,
		"region_count": 16,
		"geography_complexity": "STANDARD",
		"land_ocean_profile": "BALANCED",
	}).get("accepted", false)), "official genesis")
	for unused in range(4):
		await process_frame
	for skip_node in main.find_children("CoachSkipAll", "Button", true, false):
		var skip_button := skip_node as Button
		if skip_button.is_visible_in_tree() and not skip_button.disabled:
			skip_button.emit_signal("pressed")
	for unused in range(6):
		await process_frame
	var menu := main.get_node_or_null(
		"CommercialMenuLifecycleApplicationFlowController"
	)
	_expect(menu != null and bool(menu.call("close_to_table")), "table visible")
	_expect(bool(_intent(flow, "ui.pacing.set", {"multiplier": 1}).get(
		"accepted",
		false
	)), "official 1x")
	for unused in range(3):
		await process_frame

	var owner := flow.get_node("V075RuntimeOwner")
	var screen := main.get_node("V075GameScreen")
	var combat_status := screen.get_node("%Status") as Label
	var surface := main.get_node(COMBAT_SURFACE_NODE_PATH)
	var dock := main.get_node(SKILL_DOCK_NODE_PATH)
	var skill_cards := main.get_node(SKILL_CARDS_NODE_PATH)
	var local_id := str(owner.call("local_player_id"))
	_expect(not local_id.is_empty(), "local owner identity exists")
	var screen_intents: Array[Dictionary] = []
	var owner_receipts: Array[Dictionary] = []
	screen.connect(&"application_intent_requested", func(row: Dictionary) -> void:
		if str(row.get("intent_kind", "")) == PRIVATE_SKILL_KIND:
			screen_intents.append(row.duplicate(true))
	)
	flow.connect(&"owner_private_receipt_ready", func(row: Dictionary) -> void:
		if str(row.get("intent_kind", "")) == PRIVATE_SKILL_KIND:
			owner_receipts.append(row.duplicate(true))
	)

	screen.call("apply_combat_projection", _projection(local_id), SOURCE_ID)
	await process_frame
	var first_button := _skill_button(skill_cards)
	_expect(first_button != null and not first_button.disabled, "real skill button ready")
	var flow_before := flow.call("debug_snapshot") as Dictionary
	var runtime_before := owner.call("debug_snapshot") as Dictionary
	var cash: Object = (owner.get("_cash_by_player") as Dictionary).get(local_id)
	flow.call("_process", 0.05)
	_expect(bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get(
		"consumer_pending",
		false
	)), "pending tick started")
	if OS.get_cmdline_user_args().has("buffer-capacity"):
		var covered := await _verify_capacity_rejection(main, first_button, screen_intents, owner_receipts)
		await _finish_main(
			main, pending_saved, worker_saved,
			"V076_PRIVATE_SKILL_BUFFER_CAPACITY", "|covered=" + str(covered)
		)
		return
	var first_click := await _root_click(first_button, surface)
	_expect(
		int(first_click.get("down", 0)) == 1
		and int(first_click.get("up", 0)) == 1
		and int(first_click.get("activation", 0)) == 1,
		"first request uses real root pointer down/up"
	)
	var first_id := (
		str(screen_intents[0].get("intent_id", ""))
		if screen_intents.size() == 1
		else ""
	)
	var pending_snapshot := flow.call("pending_submission_tick_snapshot") as Dictionary
	var pending_debug := screen.call("combat_debug_snapshot") as Dictionary
	var dock_debug := dock.call("debug_snapshot") as Dictionary
	_expect(
		not first_id.is_empty()
		and int(pending_snapshot.get("buffered_input_count", -1)) == 1
		and bool(pending_debug.get("private_skill_submission_pending", false))
		and not str(screen.get("_private_pending_id")).is_empty(),
		"one private request owns one buffered correlated lease"
	)
	_expect(
		bool(dock_debug.get("submission_pending", false)),
		"dock exposes only the pending boolean"
	)
	if projection_fault_probe:
		var covered := await _verify_projection_fault(main, first_id, screen_intents, owner_receipts)
		await _finish_main(
			main, pending_saved, worker_saved,
			"V076_PRIVATE_SKILL_PROJECTION_FAULT", "|covered=" + str(covered)
		)
		return
	var pending_button := _skill_button(skill_cards)
	_expect(
		pending_button != null
		and pending_button.disabled
		and "请求确认中" in pending_button.tooltip_text,
		"pending card is disabled with concise player feedback"
	)
	var repeat_click := await _root_click(pending_button, surface)
	_expect(
		int(repeat_click.get("injected", 0)) == 3
		and int(repeat_click.get("activation", 0)) == 0,
		"disabled card receives no second pointer activation"
	)
	pending_button.pressed.emit()
	await process_frame
	_expect(
		screen_intents.size() == 1
		and int((flow.call("pending_submission_tick_snapshot") as Dictionary).get(
			"buffered_input_count",
			-1
		)) == 1,
		"defensive pressed guard also preserves exact-once buffering"
	)
	screen.call("apply_combat_projection", _projection(local_id), SOURCE_ID)
	await process_frame
	var refreshed_button := _skill_button(skill_cards)
	_expect(
		refreshed_button != null
		and refreshed_button.disabled
		and bool((dock.call("debug_snapshot") as Dictionary).get(
			"submission_pending",
			false
		)),
		"projection refresh cannot unlock an in-flight private request"
	)
	_expect(combat_status.text == "技能请求已提交，等待结果", "projection refresh preserves waiting text")
	screen.call("apply_owner_private_receipt", {
		"schema": "V075OwnerPrivateApplicationReceiptV1",
		"receipt_scope": "owner_private",
		"owner_player_id": local_id,
		"intent_id": first_id + ".wrong",
		"intent_kind": PRIVATE_SKILL_KIND,
		"accepted": false,
		"reason_code": "private_skill_actor_or_runtime_invalid",
	})
	_expect(bool((screen.call("combat_debug_snapshot") as Dictionary).get(
		"private_skill_submission_pending",
		false
	)) and bool(screen.get("_action_submission_pending")),
		"wrong final intent id cannot unlock either submission guard"
	)
	# The already-running world tick may update assets independently. Drain only
	# that consumer, then bind the no-fee assertion immediately around the one
	# buffered private request.
	await _drain_consumer_tick(flow)
	var cash_before_submit := JSON.stringify(
		cash.call("capture_checkpoint_v1"), "", true
	)
	var assets_before_submit := JSON.stringify(owner.get("_asset_state"), "", true)
	await _drain_until_owner_receipt(flow, owner_receipts, first_id)
	var final_receipt := _receipt_for_id(owner_receipts, first_id)
	var flow_after := flow.call("debug_snapshot") as Dictionary
	var runtime_after := owner.call("debug_snapshot") as Dictionary
	_expect(
		str(final_receipt.get("intent_id", "")) == first_id
		and not bool(final_receipt.get("accepted", true))
		and str(final_receipt.get("reason_code", ""))
			== "private_skill_source_not_owned",
		"one real final receipt retains the exact id and fails closed"
	)
	_expect(
		_counter_delta(flow_before, flow_after, "private_skill_issue_count") == 1
		and _counter_delta(flow_before, flow_after, "private_skill_submit_count") == 1
		and _counter_delta(
			flow_before,
			flow_after,
			"private_skill_owner_receipt_count"
		) == 1
		and _counter_delta(
			runtime_before,
			runtime_after,
			"private_skill_submission_entry_count"
		) == 1,
		"flow and runtime each see exactly one request"
	)
	var final_debug := screen.call("combat_debug_snapshot") as Dictionary
	_expect(
		not bool(final_debug.get("private_skill_submission_pending", true))
		and str(screen.get("_private_pending_id")).is_empty()
		and (screen.get("_v076_buffered_action_context_by_intent") as Dictionary).is_empty()
		and not bool(screen.get("_action_submission_pending")),
		"matching final receipt clears only the correlated UI lease"
	)
	_expect(
		JSON.stringify(cash.call("capture_checkpoint_v1"), "", true) == cash_before_submit,
		"rejected exact-once request changes no fee or authority cash"
	)
	_expect(
		JSON.stringify(owner.get("_asset_state"), "", true) == assets_before_submit,
		"rejected exact-once request changes no six-color asset authority"
	)
	screen.call("apply_combat_projection", _projection(local_id), SOURCE_ID)
	await process_frame
	_expect(
		_skill_button(skill_cards) != null
		and not _skill_button(skill_cards).disabled,
		"fresh projection is requestable after final correlation"
	)

	# A second real request proves exact transport cancellation. Wrong ids do not
	# unlock it; the matching official cancel never enters RuntimeOwner.
	await _wait_for_consumer_pending(flow)
	# The real Flow publishes its own projection while establishing the pending
	# tick. Reapply this test's viewer-private skill projection before exercising
	# the second real pointer input; authority state remains untouched.
	screen.call("apply_combat_projection", _projection(local_id), SOURCE_ID)
	await process_frame
	var cancel_button := _skill_button(skill_cards)
	_expect(
		cancel_button != null and not cancel_button.disabled,
		"cancel probe skill is visible and enabled after pending-tick projection"
	)
	var runtime_before_cancel := owner.call("debug_snapshot") as Dictionary
	var intents_before_cancel := screen_intents.size()
	var cancel_click := await _root_click(cancel_button, surface)
	_expect(int(cancel_click.get("activation", 0)) == 1, "cancel probe uses real skill input")
	var cancel_id := (
		str(screen_intents[screen_intents.size() - 1].get("intent_id", ""))
		if screen_intents.size() == intents_before_cancel + 1
		else ""
	)
	_expect(
		not cancel_id.is_empty()
		and int((flow.call("pending_submission_tick_snapshot") as Dictionary).get(
			"buffered_input_count",
			-1
		)) == 1,
		"second real request is buffered before cancellation probes"
	)
	screen.call("apply_receipt", {
		"schema": "V076BufferedInputCancellationV1",
		"cancelled": true,
		"authority_committed": false,
		"intent_id": cancel_id,
		"intent_kind": "card.queue",
		"reason_code": "mode_cancel",
	})
	_expect(
		bool((screen.call("combat_debug_snapshot") as Dictionary).get(
			"private_skill_submission_pending",
			false
		))
		and (screen.get(
			"_v076_buffered_action_context_by_intent"
		) as Dictionary).has(cancel_id),
		"same id with the wrong cancellation kind cannot alter lease or context"
	)
	var wrong_cancel := _intent(flow, "ui.pending_input.cancel", {
		"intent_id": cancel_id + ".wrong",
	})
	_expect(
		not bool(wrong_cancel.get("cancelled", true))
		and bool((screen.call("combat_debug_snapshot") as Dictionary).get(
			"private_skill_submission_pending",
			false
		)),
		"wrong cancellation id cannot release the lease"
	)
	# Remove only the local UI correlation row to prove that the subsequent
	# exact official cancellation can still release its matching lease. This is
	# presentation state, not RuntimeOwner or gameplay authority mutation.
	(screen.get(
		"_v076_buffered_action_context_by_intent"
	) as Dictionary).erase(cancel_id)
	var exact_cancel := _intent(flow, "ui.pending_input.cancel", {
		"intent_id": cancel_id,
	})
	await process_frame
	_expect(
		bool(exact_cancel.get("cancelled", false))
		and int((flow.call("pending_submission_tick_snapshot") as Dictionary).get(
			"buffered_input_count",
			-1
		)) == 0
		and not bool((screen.call("combat_debug_snapshot") as Dictionary).get(
			"private_skill_submission_pending",
			true
		))
		and not bool((dock.call("debug_snapshot") as Dictionary).get(
			"submission_pending",
			true
		)),
		"matching transport cancellation clears Screen and Dock"
	)
	_expect(combat_status.text == "已取消技能请求", "matching cancellation replaces waiting text")
	var runtime_after_cancel := owner.call("debug_snapshot") as Dictionary
	_expect(
		_counter_delta(
			runtime_before_cancel,
			runtime_after_cancel,
			"private_skill_submission_entry_count"
		) == 0,
		"cancelled buffered request never reaches RuntimeOwner"
	)
	await _drain_pending_tick(flow)

	# Reset contracts are presentation-only checks; no authority state is forged.
	screen.call("_set_private_pending", true, "ui.reset.probe")
	var local_contexts := (
		screen.get("_v076_buffered_action_context_by_intent") as Dictionary
	)
	local_contexts["ui.reset.probe"] = {"mode": "private_skill"}
	local_contexts["ui.other.buffered"] = {"mode": "other"}
	screen.set("_action_submission_pending", true)
	_expect(bool((dock.call("debug_snapshot") as Dictionary).get(
		"submission_pending",
		false
	)), "new-game reset probe begins pending")
	screen.call("_prepare_card_table_surfaces_for_new_game")
	_expect(
		not bool((screen.call("combat_debug_snapshot") as Dictionary).get(
			"private_skill_submission_pending",
			true
		))
		and not local_contexts.has("ui.reset.probe")
		and local_contexts.has("ui.other.buffered")
		and bool(screen.get("_action_submission_pending")),
		"new-game preparation removes only its private context and preserves another buffered lease"
	)
	local_contexts.erase("ui.other.buffered")
	screen.set("_action_submission_pending", false)
	screen.call("_set_private_pending", true, "ui.combat.reset.probe")
	local_contexts["ui.combat.reset.probe"] = {"mode": "private_skill"}
	screen.set("_action_submission_pending", true)
	screen.call("_reset_combat_state")
	_expect(
		not bool((screen.call("combat_debug_snapshot") as Dictionary).get(
			"private_skill_submission_pending",
			true
		))
		and local_contexts.is_empty()
		and not bool(screen.get("_action_submission_pending"))
		and not bool((dock.call("debug_snapshot") as Dictionary).get(
			"submission_pending",
			true
		)),
		"combat reset clears private pending without authority writes"
	)

	await _finish_main(main, pending_saved, worker_saved, "V076_PENDING_PRIVATE_SKILL_EXACT_ONCE_ACTUAL")


func _finish_main(
	main: Node, pending_saved: String, worker_saved: String, marker: String, coverage := ""
) -> void:
	main.queue_free()
	for unused in range(4):
		await process_frame
	OS.set_environment(
		"SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING",
		pending_saved
	)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", worker_saved)
	print(
		"%s|status=%s%s|checks=%d|failures=%s"
		% [
			marker,
			"PASS" if _failures.is_empty() else "FAIL",
			coverage,
			_checks,
			JSON.stringify(_failures),
		]
	)
	quit(0 if _failures.is_empty() else 1)


func _run_bounded_projection_fault() -> void:
	var pending_saved := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING")
	var worker_saved := OS.get_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER")
	var steps_saved := OS.get_environment("V076_SCREEN_PROJECTION_STEPS")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1")
	OS.set_environment("V076_SCREEN_PROJECTION_STEPS", "1")
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	var main := MainScene.instantiate()
	var flow := main.get_node("V075RuntimeComposition")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	for unused in range(4):
		await process_frame
	var started := _intent(flow, "new_game.start", {
		"player_count": 4, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	})
	_expect(started.get("accepted") == true, "official four-seat genesis with bounded Screen")
	await _drain_pending_tick(flow)
	for skip_node in main.find_children("CoachSkipAll", "Button", true, false):
		var skip_button := skip_node as Button
		if skip_button.is_visible_in_tree() and not skip_button.disabled:
			skip_button.emit_signal("pressed")
	for unused in range(6):
		await process_frame
	var menu := main.get_node("CommercialMenuLifecycleApplicationFlowController")
	_expect(bool(menu.call("close_to_table")), "table header available before fault")
	await _drain_pending_tick(flow)
	var covered := await _verify_bounded_projection_fault(main, flow, menu)
	await _finish_main(main, pending_saved, worker_saved,
		"V076_PRIVATE_SKILL_BOUNDED_PROJECTION_FAULT", "|covered=" + str(covered))
	OS.set_environment("V076_SCREEN_PROJECTION_STEPS", steps_saved)


func _verify_bounded_projection_fault(main: Node, flow: Node, menu: Node) -> bool:
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var screen := main.get_node("V075GameScreen")
	var fifo: Array = flow.get("_v076_projection_fifo")
	var bound: bool = flow.call("_v076_bounded_ui_port_valid")
	_expect(bound and fifo.is_empty(), "real bounded Screen bound with no prior FIFO work")
	if not bound or not fifo.is_empty():
		return false
	owner.call("_emit_local_state")
	flow.call("_process", 0.0)
	var sequence: int = flow.call("current_bounded_ui_publication_sequence", screen)
	var head: Dictionary = fifo.front() if not fifo.is_empty() else {}
	var screen_steps: Dictionary = screen.call("screen_projection_steps_snapshot")
	var staged: bool = sequence > 0 and head.get("kind") == "snapshot" \
		and head.get("bounded_ui_sequence") == sequence and screen_steps.get("pending") == true \
		and screen_steps.get("input_hold") == true
	_expect(staged, "UNCOVERED: genuine Owner snapshot must be staged under an admitted Screen token")
	if not staged:
		return false

	var generic_receipts: Array[Dictionary] = []
	var owner_receipts: Array[Dictionary] = []
	var faults: Array[Dictionary] = []
	flow.connect(&"receipt_ready", func(row: Dictionary) -> void:
		generic_receipts.append(row.duplicate(true))
	)
	flow.connect(&"owner_private_receipt_ready", func(row: Dictionary) -> void:
		owner_receipts.append(row.duplicate(true))
	)
	flow.connect(&"runtime_fault_presented", func(row: Dictionary) -> void:
		faults.append(row.duplicate(true))
	)
	# A typed validation refusal uses the real bounded Flow queue behind the snapshot.
	var held: Dictionary = flow.call("issue_intent", PRIVATE_SKILL_KIND, {})
	held["parameters"] = false
	var held_receipt: Dictionary = flow.call("submit_intent", held)
	_expect(fifo.size() == 2 and fifo.back().get("kind") == "private_receipt"
		and fifo.back().get("payload") == held_receipt and owner_receipts.is_empty() and generic_receipts.is_empty(),
		"existing owner-only result is retained behind the bounded Screen head")
	# Exercise the native military publication DTO with a synthetic rejected result.
	var military: Dictionary = flow.call("issue_intent", "combat.military_mission.select", {})
	var held_military: Dictionary = flow.call("_publish_owner_private_military_receipt",
		military["intent_id"], owner.call("local_player_id"), {"accepted": false, "reason_code": "qa_military_refusal"})
	_expect(fifo.size() == 3 and fifo.back().get("kind") == "private_receipt"
		and fifo.back().get("payload") == held_military and held_military.get("receipt_id") == military["intent_id"]
		and held_military.get("schema") == "V076OwnerPrivateMilitaryApplicationReceiptV1"
		and owner_receipts.is_empty() and generic_receipts.is_empty(),
		"military publisher queues its distinct private receipt identity")
	var authority: String = kernel.call("state_fingerprint")
	var clock: int = owner.get("_clock_msec")
	var publication: Dictionary = flow.call("projection_publication_snapshot")
	var bounded: Dictionary = flow.call("bounded_ui_publication_snapshot")
	# Only the admitted FIFO token is changed. The authored Screen stays bound.
	head["bounded_ui_sequence"] = sequence + 1
	var frozen := fifo.duplicate(true)
	flow.call("_process", 0.0)
	var covered: bool = (flow.call("projection_publication_snapshot") as Dictionary).get("fault_reason") \
		== "bounded_ui_port_lost" and bool(flow.call("_v076_bounded_ui_port_valid"))
	_expect(covered and faults.size() == 1 and faults[0].get("reason_code") == "bounded_ui_port_lost",
		"real poll detects mismatched token while the actual Screen port remains bound")
	var status := screen.get_node("%ActionStatus") as Label
	_expect(status.text == "对局运行遇到问题，请重新打开试玩后重试。",
		"bound Screen shows the restart action after presentation fault")
	var reason := "projection_publication_failed_requires_review"
	var ordinary := _intent(flow, "queue.remove", {"action_id": "qa_missing_action"})
	_expect(generic_receipts.size() == 1 and generic_receipts[0] == ordinary
		and ordinary.get("schema") == "V075ApplicationReceiptV1" and ordinary.get("reason_code") == reason,
		"ordinary refusal bypasses the FIFO with the bounded port still valid")
	var private_result := _intent(flow, PRIVATE_SKILL_KIND, {"skill_definition_id": SKILL_ID})
	var diagnostic: Dictionary = (flow.get("_last_receipt") as Dictionary).duplicate(true)
	_expect(owner_receipts.size() == 1 and owner_receipts[0] == private_result and generic_receipts.size() == 1
		and private_result.get("schema") == "V075OwnerPrivateApplicationReceiptV1"
		and private_result.get("receipt_scope") == "owner_private" and private_result.get("reason_code") == reason
		and diagnostic.get("receipt_scope") == "owner_private_redacted" and not diagnostic.has("intent_id"),
		"new private refusal is immediate and owner-only with public redaction")
	var invalid_replay: Dictionary = flow.call("submit_intent", held)
	held["parameters"] = {}
	var replay: Dictionary = flow.call("submit_intent", held)
	_expect(invalid_replay.get("schema") == "V075ApplicationReceiptV1"
		and invalid_replay.get("reason_code") == "typed_intent_identity_invalid"
		and replay.get("schema") == "V075ApplicationReceiptV1" and replay.get("reason_code") == reason
		and owner_receipts.size() == 1 and generic_receipts.size() == 1 and flow.get("_last_receipt") == diagnostic,
		"replays cannot replace the already queued owner-only result")
	held["intent_kind"] = "queue.remove"
	var cross_kind: Dictionary = flow.call("submit_intent", held)
	held["parameters"] = false
	var invalid_cross_kind: Dictionary = flow.call("submit_intent", held)
	_expect(cross_kind.get("schema") == "V075ApplicationReceiptV1" and cross_kind.get("reason_code") == reason
		and invalid_cross_kind.get("schema") == "V075ApplicationReceiptV1"
		and invalid_cross_kind.get("reason_code") == "typed_intent_identity_invalid"
		and owner_receipts.size() == 1 and generic_receipts.size() == 1 and flow.get("_last_receipt") == diagnostic,
		"cross-kind retries cannot publish over the retained owner-only application result")
	var generic_count := generic_receipts.size()
	var owner_count := owner_receipts.size()
	var prior_diagnostic: Dictionary = (flow.get("_last_receipt") as Dictionary).duplicate(true)
	var military_replay: Dictionary = flow.call("submit_intent", military)
	military["parameters"] = false
	var invalid_military: Dictionary = flow.call("submit_intent", military)
	_expect(military_replay.get("schema") == "V075ApplicationReceiptV1"
		and military_replay.get("reason_code") == reason
		and invalid_military.get("reason_code") == "typed_intent_identity_invalid"
		and generic_receipts.size() == generic_count and owner_receipts.size() == owner_count
		and flow.get("_last_receipt") == prior_diagnostic,
		"military retries preserve the queued receipt_id without public or owner replacement")
	var menu_button := screen.find_child("CommercialMenuButton", true, false) as Button
	var click := await _root_click(menu_button, null)
	var menu_state: Dictionary = menu.call("debug_snapshot")
	_expect(click.get("activation") == 1 and menu_state.get("menu_visible") == true
		and menu_state.get("last_shell_kind") == "pause",
		"real header pointer opens the recovery menu while gameplay stays held")
	for unused in range(3):
		flow.call("_process", 0.25)
		await process_frame
	_expect(fifo == frozen and kernel.call("state_fingerprint") == authority and owner.get("_clock_msec") == clock
		and faults.size() == 1 and screen.call("screen_projection_steps_snapshot") == screen_steps
		and bool(screen.call("_v076_screen_steps_blocks_input"))
		and (flow.call("bounded_ui_publication_snapshot") as Dictionary).get("completed_event_count") == bounded.get("completed_event_count")
		and (flow.call("projection_publication_snapshot") as Dictionary).get("delivered_event_count") == publication.get("delivered_event_count"),
		"faulted frames preserve authority and FIFO without exposing the partially rendered controls")
	return covered


func _verify_projection_fault(
	main: Node, first_id: String, skill_intents: Array[Dictionary], owner_receipts: Array[Dictionary]
) -> bool:
	var flow := main.get_node("V075RuntimeComposition")
	var owner := flow.get_node("V075RuntimeOwner")
	var kernel := flow.get_node("V076DeterministicKernel")
	var screen := main.get_node("V075GameScreen")
	var dock := main.get_node(SKILL_DOCK_NODE_PATH)
	var combat_status := screen.get_node("%Status") as Label
	var action_status := screen.get_node("%ActionStatus") as Label
	var generic_receipts: Array[Dictionary] = []
	var faults: Array[Dictionary] = []
	flow.connect(&"receipt_ready", func(row: Dictionary) -> void:
		generic_receipts.append(row.duplicate(true))
	)
	flow.connect(&"runtime_fault_presented", func(row: Dictionary) -> void:
		faults.append(row.duplicate(true))
	)
	var pending_tick: int = kernel.call("current_tick")
	await _drain_consumer_tick(flow)
	var pending: Dictionary = flow.call("pending_submission_tick_snapshot")
	var publication: Dictionary = flow.call("projection_publication_snapshot")
	var fifo: Array = flow.get("_v076_projection_fifo")
	var ready: bool = not first_id.is_empty() and pending.get("buffered_input_count") == 1 \
		and pending.get("consumer_pending") == false and pending.get("fault_reason") == "" \
		and publication.get("fault_reason") == "" and publication.get("capture_active") == false \
		and bool(kernel.get("_tick_consumer_acknowledged")) and kernel.call("current_tick") == pending_tick \
		and owner.get("_v076_last_committed_tick") == pending_tick and not fifo.is_empty() \
		and not bool(flow.call("_v076_bounded_ui_port_valid"))
	_expect(ready, "UNCOVERED: real post-ACK FIFO head and one buffered pointer request required")
	if not ready:
		return false
	var head: Dictionary = fifo.front()
	_expect(head.get("kind") == "captured_projection", "FIFO head is a real captured Owner projection")
	if head.get("kind") != "captured_projection":
		return false

	var authority: String = kernel.call("state_fingerprint")
	var clock: int = owner.get("_clock_msec")
	var assets := JSON.stringify(owner.get("_asset_state"), "", true)
	var runtime_before: Dictionary = owner.call("debug_snapshot")
	var flow_before: Dictionary = flow.call("debug_snapshot")
	# Controlled presentation-only corruption after the real Tick ACK.
	head["kind"] = "qa_invalid_projection_fifo_kind"
	var frozen_fifo := fifo.duplicate(true)
	flow.call("_process", 0.0)
	var covered: bool = (flow.call("projection_publication_snapshot") as Dictionary).get("fault_reason") \
		== "projection_fifo_kind_invalid"
	_expect(covered and faults.size() == 1, "real FIFO drain detects injected invalid kind exactly once")
	var reason := "projection_publication_failed_requires_review"
	var recovery := "对局运行遇到问题，请重新打开试玩后重试。"
	var cancelled := _receipt_for_id(generic_receipts, first_id)
	_expect(generic_receipts.size() == 1 and cancelled == {
		"schema": "V076BufferedInputCancellationV1", "cancelled": true,
		"authority_committed": false, "intent_id": first_id,
		"intent_kind": PRIVATE_SKILL_KIND, "reason_code": reason,
	} and owner_receipts.is_empty(), "unaccepted private request receives one scalar cancellation")
	var dock_state: Dictionary = dock.call("debug_snapshot")
	_expect(not bool(screen.get("_private_pending")) and not bool(screen.get("_action_submission_pending"))
		and not bool(dock_state.get("submission_pending", true))
		and combat_status.text == recovery and action_status.text == recovery,
		"projection fault releases Screen and Dock with restart feedback")
	var count_after_fault := generic_receipts.size()
	var repeat_cancel := _intent(flow, "ui.pending_input.cancel", {"intent_id": first_id})
	_expect(repeat_cancel.get("reason_code") == "buffered_input_not_found"
		and generic_receipts.size() == count_after_fault,
		"repeat cancellation cannot publish a second terminal event")
	# On the failing baseline the explicit cancel above releases the stale lease
	# after its failure is recorded, so the second real pointer can still run.
	var local_id: String = owner.call("local_player_id")
	screen.call("apply_combat_projection", _projection(local_id), SOURCE_ID)
	await process_frame
	var button := _skill_button(main.get_node(SKILL_CARDS_NODE_PATH))
	var click := await _root_click(button, main.get_node(COMBAT_SURFACE_NODE_PATH))
	var fresh_id := str(skill_intents[1].get("intent_id", "")) if skill_intents.size() == 2 else ""
	var refused := _receipt_for_id(owner_receipts, fresh_id)
	_expect(not fresh_id.is_empty() and fresh_id != first_id and click.get("activation") == 1
		and owner_receipts.size() == 1 and refused.get("schema") == "V075OwnerPrivateApplicationReceiptV1"
		and refused.get("receipt_scope") == "owner_private" and refused.get("accepted") == false
		and refused.get("reason_code") == reason and _receipt_for_id(generic_receipts, fresh_id).is_empty(),
		"fresh pointer gets one owner-only projection fault refusal")
	dock_state = dock.call("debug_snapshot")
	_expect(not bool(screen.get("_private_pending")) and not bool(dock_state.get("submission_pending", true))
		and combat_status.text == recovery and action_status.text == recovery,
		"fresh rejected skill clears the lease and explains how to recover")
	var ordinary := _intent(flow, "queue.remove", {"action_id": "qa_missing_action"})
	_expect(ordinary.get("schema") == "V075ApplicationReceiptV1" and ordinary.get("accepted") == false
		and ordinary.get("reason_code") == reason and _receipt_for_id(generic_receipts, ordinary.get("intent_id")) == ordinary,
		"ordinary input receives immediate generic failure instead of a wait acknowledgement")
	for unused in range(3):
		flow.call("_process", 0.25)
		await process_frame
	var flow_after: Dictionary = flow.call("debug_snapshot")
	var runtime_after: Dictionary = owner.call("debug_snapshot")
	var publication_after: Dictionary = flow.call("projection_publication_snapshot")
	_expect(faults.size() == 1 and fifo == frozen_fifo
		and publication_after.get("delivered_event_count") == publication.get("delivered_event_count")
		and (flow.call("pending_submission_tick_snapshot") as Dictionary).get("buffered_input_count") == 0
		and kernel.call("state_fingerprint") == authority and kernel.call("current_tick") == pending_tick
		and owner.get("_clock_msec") == clock and JSON.stringify(owner.get("_asset_state"), "", true) == assets
		and _counter_delta(flow_before, flow_after, "private_skill_submit_count") == 0
		and _counter_delta(runtime_before, runtime_after, "private_skill_submission_entry_count") == 0,
		"faulted frames and new refusals preserve the committed authority and frozen FIFO")
	return covered


func _verify_capacity_rejection(
	main: Node, first_button: Button,
	skill_intents: Array[Dictionary], owner_receipts: Array[Dictionary]
) -> bool:
	var flow := main.get_node("V075RuntimeComposition")
	var pending := flow.call("pending_submission_tick_snapshot") as Dictionary
	if not bool(pending.get("consumer_pending", false)) or first_button == null or first_button.disabled:
		_expect(false, "UNCOVERED: real pending tick and usable skill button required")
		return false
	var owner := flow.get_node("V075RuntimeOwner")
	var screen := main.get_node("V075GameScreen")
	var dock := main.get_node(SKILL_DOCK_NODE_PATH)
	var surface := main.get_node(COMBAT_SURFACE_NODE_PATH)
	var generic_receipts: Array[Dictionary] = []
	flow.connect(&"receipt_ready", func(row: Dictionary) -> void:
		generic_receipts.append(row.duplicate(true))
	)
	var filler_ids: Array[String] = []
	var acknowledged := 0
	for index in range(64):
		# This typed action is buffered but its ACK does not set Screen's
		# global action wait. Track issued IDs independently for cancellation.
		var filler := flow.call("issue_intent", "queue.remove", {
			"action_id": "capacity.fixture.absent.%02d" % index,
		}) as Dictionary
		var intent_id := str(filler.get("intent_id", ""))
		if not intent_id.is_empty() and not filler_ids.has(intent_id):
			filler_ids.append(intent_id)
		var ack := flow.call("submit_intent", filler) as Dictionary
		if (
			ack.get("schema") == "V076BufferedApplicationInputV1" and ack.get("intent_id") == intent_id
			and ack.get("pending") == true and ack.get("authority_committed") == false
			and not ack.has("accepted")
		):
			acknowledged += 1
	pending = flow.call("pending_submission_tick_snapshot") as Dictionary
	var full_pending: bool = (
		filler_ids.size() == 64 and acknowledged == 64
		and int(pending.get("buffered_input_count", -1)) == 64 and pending.get("consumer_pending") == true
	)
	_expect(full_pending, "real pending Flow accepted 64 distinct transport-only inputs")
	_expect(not bool(screen.get("_action_submission_pending")), "filler ACKs leave player input enabled")
	var runtime_before := owner.call("debug_snapshot") as Dictionary
	var flow_before := flow.call("debug_snapshot") as Dictionary
	var publication_before := flow.call("projection_publication_snapshot") as Dictionary
	var click := await _root_click(first_button, surface)
	var request_id := str(skill_intents[0].get("intent_id", "")) if skill_intents.size() == 1 else ""
	var private_result := _receipt_for_id(owner_receipts, request_id)
	var generic_result := _receipt_for_id(generic_receipts, request_id)
	var refusal := private_result if not private_result.is_empty() else generic_result
	var covered: bool = (
		full_pending and int(click.get("down", 0)) == 1 and int(click.get("up", 0)) == 1
		and int(click.get("activation", 0)) == 1 and not request_id.is_empty()
		and refusal.get("accepted") == false and refusal.get("reason_code") == "pending_tick_input_capacity"
	)
	_expect(covered, "UNCOVERED: real 65th skill click must reach Flow capacity rejection")
	_expect(
		owner_receipts.size() == 1 and private_result.get("schema") == "V075OwnerPrivateApplicationReceiptV1"
		and private_result.get("receipt_scope") == "owner_private" and generic_result.is_empty(),
		"fresh private overflow emits one owner-only result and no generic private result"
	)
	var pending_cleared := not bool(screen.get("_private_pending")) \
		and not bool((dock.call("debug_snapshot") as Dictionary).get("submission_pending", true))
	var combat_status := screen.get_node("%Status") as Label
	var action_status := screen.get_node("%ActionStatus") as Label
	_expect(pending_cleared, "capacity refusal clears Screen and Dock waiting")
	_expect(
		combat_status.text == "待处理行动已满，请稍候再试。" and action_status.text == combat_status.text,
		"both labels explain the capacity refusal"
	)
	var flow_after := flow.call("debug_snapshot") as Dictionary
	var publication_after := flow.call("projection_publication_snapshot") as Dictionary
	var last := flow_after.get("last_receipt", {}) as Dictionary
	_expect(
		last == {
			"schema": "V075ApplicationReceiptRedactionV1", "accepted": false,
			"receipt_scope": "owner_private_redacted", "ruleset_id": "v0.7.5",
		},
		"capacity diagnostics redact the rejected private identity"
	)
	pending = flow.call("pending_submission_tick_snapshot") as Dictionary
	_expect(
		int(pending.get("buffered_input_count", -1)) == 64
		and _counter_delta(publication_before, publication_after, "pending_event_count") == 0
		and _counter_delta(publication_before, publication_after, "delivered_event_count") == 0
		and _counter_delta(flow_before, flow_after, "private_skill_submit_count") == 0,
		"capacity refusal adds no input, publication or authority submission"
	)
	var not_buffered := _intent(flow, "ui.pending_input.cancel", {"intent_id": request_id})
	_expect(
		not_buffered.get("cancelled") == false and not_buffered.get("reason_code") == "buffered_input_not_found",
		"rejected 65th skill was never buffered"
	)
	var ordinary := _intent(flow, "queue.remove", {"action_id": "capacity.fixture.overflow"})
	_expect(
		ordinary.get("schema") == "V075ApplicationReceiptV1" and ordinary.get("accepted") == false
		and ordinary.get("reason_code") == "pending_tick_input_capacity"
		and _receipt_for_id(generic_receipts, str(ordinary.get("intent_id", ""))) == ordinary,
		"ordinary overflow keeps its generic rejection"
	)
	if covered and pending_cleared and filler_ids.size() == 64:
		var freed_id := filler_ids.pop_back() as String
		_expect(_cancel_capacity_input(flow, freed_id), "official cancellation frees one buffer slot")
		var next_button := _skill_button(main.get_node(SKILL_CARDS_NODE_PATH))
		var next_click := await _root_click(next_button, surface)
		_expect(
			int(next_click.get("activation", 0)) == 1 and skill_intents.size() == 2,
			"retry with capacity available reaches the real skill button"
		)
		if skill_intents.size() == 2:
			_verify_capacity_replay(flow, screen, skill_intents[1], owner_receipts, generic_receipts)
	var cancelled := 0
	for filler_id in filler_ids:
		if _cancel_capacity_input(flow, filler_id):
			cancelled += 1
	pending = flow.call("pending_submission_tick_snapshot") as Dictionary
	_expect(
		cancelled == filler_ids.size() and int(pending.get("buffered_input_count", -1)) == 0,
		"fixture cancels all buffered inputs through official Flow before drain"
	)
	if int(pending.get("buffered_input_count", -1)) != 0:
		return covered
	await _drain_pending_tick(flow)
	pending = flow.call("pending_submission_tick_snapshot") as Dictionary
	_expect(
		pending.get("consumer_pending") == false and int(pending.get("buffered_input_count", -1)) == 0
		and _counter_delta(runtime_before, owner.call("debug_snapshot"), "private_skill_submission_entry_count") == 0,
		"owned tick drains without any private skill authority entry"
	)
	return covered


func _verify_capacity_replay(
	flow: Node, screen: Node, intent: Dictionary,
	owner_receipts: Array[Dictionary], generic_receipts: Array[Dictionary]
) -> void:
	var intent_id := str(intent.get("intent_id", ""))
	var replay := flow.call("submit_intent", intent) as Dictionary
	_expect(
		replay.get("schema") == "V076BufferedApplicationInputV1"
		and replay.get("intent_id") == intent_id and replay.get("pending") == true,
		"identical private replay receives its existing ACK even when the queue is full"
	)
	var generic_before := generic_receipts.size()
	var owner_before := owner_receipts.size()
	var collision := intent.duplicate(true)
	collision["parameters"] = {"source_instance_id": "capacity.fixture.collision"}
	var result := flow.call("submit_intent", collision) as Dictionary
	_expect(
		result.get("reason_code") == "buffered_intent_identity_collision"
		and owner_receipts.size() == owner_before and generic_receipts.size() == generic_before,
		"private collision is returned to the caller without a replacement receipt"
	)
	var other_kind := intent.duplicate(true)
	other_kind["intent_kind"] = "queue.remove"
	var kind_collision := flow.call("submit_intent", other_kind) as Dictionary
	_expect(
		kind_collision.get("reason_code") == "buffered_intent_identity_collision"
		and owner_receipts.size() == owner_before and generic_receipts.size() == generic_before,
		"another action kind cannot publish a replacement for the buffered private skill"
	)
	collision["intent_id"] = " " + intent_id + " "
	var alias := flow.call("submit_intent", collision) as Dictionary
	_expect(
		alias.get("reason_code") == "pending_tick_input_capacity"
		and owner_receipts.size() == owner_before and generic_receipts.size() == generic_before
		and str(screen.get("_private_pending_id")) == intent_id
		and (screen.get("_v076_buffered_action_context_by_intent") as Dictionary).has(intent_id)
		and int((flow.call("pending_submission_tick_snapshot") as Dictionary).get("buffered_input_count", -1)) == 64,
		"canonical-ID alias cannot release or replace the original buffered skill"
	)
	_expect(
		_cancel_capacity_input(flow, intent_id) and not bool(screen.get("_private_pending")),
		"official cancellation still completes the original private lease"
	)


func _cancel_capacity_input(flow: Node, intent_id: String) -> bool:
	var receipt := _intent(flow, "ui.pending_input.cancel", {"intent_id": intent_id})
	return receipt.get("cancelled") == true and receipt.get("intent_id") == intent_id


func _projection(local_id: String) -> Dictionary:
	return {
		"schema": "V075CombatPlayerProjectionV1",
		"ruleset_id": "v0.7.5",
		"viewer_player_id": local_id,
		"phase": "batch_active",
		"combat_requests_allowed": true,
		"terminal_combat_quiescent": false,
		"public_monsters": [{
			"source_instance_id": SOURCE_ID,
			"source_generation": 1,
			"monster_family_id": "monster.technology.pending_exact_once",
			"owner_player_id": local_id,
			"display_name": "缓冲单次提交校验怪兽",
			"rank": 1,
			"hp": 10,
			"max_hp": 10,
			"armor": 0,
			"preferred_industry_color": "technology",
			"region_id": "region.pending.exact_once",
			"unlocked_skill_count": 1,
			"batch_active_skill_used": false,
			"status": "active",
		}],
		"own_monster_skill_sources": [{
			"source_instance_id": SOURCE_ID,
			"source_generation": 1,
			"owner_player_id": local_id,
			"monster_display_name": "缓冲单次提交校验怪兽",
			"rank": 1,
			"status": "active",
			"batch_active_skill_used": false,
			"skills": [{
				"skill_definition_id": SKILL_ID,
				"display_name": "缓冲单次提交校验技能",
				"state": "READY",
				"can_request": true,
				"asset_cost_by_color": {},
				"target_contract": {"target_kind": "self_source"},
				"target_binding": {
					"target_kind": "monster",
					"target_id": SOURCE_ID,
					"target_monster_source_instance_id": SOURCE_ID,
					"target_source_generation": 1,
				},
				"cooldown_remaining_batches": 0,
				"ultimate": false,
				"required_rank": 1,
				"public_effect_id": "effect.pending.exact_once",
			}],
		}],
		"military_task_options": [],
		"public_monster_count": 1,
		"own_private_skill_source_count": 1,
	}


func _skill_button(skill_cards: Node) -> Button:
	if not is_instance_valid(skill_cards):
		return null
	for child in skill_cards.get_children():
		if child is Button and str(child.name).begins_with("Skill_"):
			return child as Button
	return null


func _root_click(control: Control, surface: Control) -> Dictionary:
	var result := {"down": 0, "up": 0, "activation": 0, "injected": 0}
	if (
		not is_instance_valid(control)
		or control.get_viewport() != root
		or control.get_window() != root
		or not control.is_visible_in_tree()
	):
		return result
	var rect := control.get_global_rect()
	if is_instance_valid(surface) and surface.has_method(
		"_combat_observatory_visible_control_rect"
	):
		rect = surface.call(
			"_combat_observatory_visible_control_rect",
			control
		) as Rect2
	if not rect.has_area() or not root.get_visible_rect().has_point(rect.get_center()):
		return result
	var observer := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				result["down"] = int(result.get("down", 0)) + 1
			else:
				result["up"] = int(result.get("up", 0)) + 1
	var activated := func() -> void:
		result["activation"] = int(result.get("activation", 0)) + 1
	control.gui_input.connect(observer)
	control.pressed.connect(activated)
	var center := rect.get_center()
	var motion := InputEventMouseMotion.new()
	motion.window_id = root.get_window_id()
	motion.position = center
	motion.global_position = center
	root.push_input(motion, true)
	await process_frame
	var down := InputEventMouseButton.new()
	down.window_id = root.get_window_id()
	down.position = center
	down.global_position = center
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	root.push_input(down, true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.window_id = root.get_window_id()
	up.position = center
	up.global_position = center
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	root.push_input(up, true)
	result["injected"] = 3
	await process_frame
	if is_instance_valid(control):
		if control.gui_input.is_connected(observer):
			control.gui_input.disconnect(observer)
		if control.pressed.is_connected(activated):
			control.pressed.disconnect(activated)
	return result


func _wait_for_consumer_pending(flow: Node) -> void:
	var steps := 0
	while not bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get(
		"consumer_pending",
		false
	)) and steps < 2000:
		flow.call("_process", 0.05)
		await process_frame
		steps += 1
	_expect(
		steps < 2000
		and bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get(
			"consumer_pending",
			false
		)),
		"consumer pending tick starts before buffered input"
	)


func _drain_consumer_tick(flow: Node) -> void:
	var steps := 0
	while bool((flow.call("pending_submission_tick_snapshot") as Dictionary).get(
		"consumer_pending",
		false
	)) and steps < 2000:
		flow.call("_process", 0.0)
		await process_frame
		steps += 1
	_expect(steps < 2000, "pending tick drains before buffered dispatch")


func _drain_until_owner_receipt(
	flow: Node,
	receipts: Array[Dictionary],
	intent_id: String
) -> void:
	var steps := 0
	while _receipt_for_id(receipts, intent_id).is_empty() and steps < 2000:
		flow.call("_process", 0.0)
		await process_frame
		steps += 1
	_expect(
		steps < 2000 and not _receipt_for_id(receipts, intent_id).is_empty(),
		"buffered private request reaches one owner-private receipt"
	)


func _drain_pending_tick(flow: Node) -> void:
	await _drain_consumer_tick(flow)
	var publication_steps := 0
	while bool((flow.call("projection_publication_snapshot") as Dictionary).get(
		"pending",
		false
	)) and publication_steps < 2000:
		flow.call("_process", 0.0)
		await process_frame
		publication_steps += 1
	_expect(publication_steps < 2000, "projection publication drains")
	for unused in range(3):
		flow.call("_process", 0.0)
		await process_frame


func _receipt_for_id(rows: Array[Dictionary], intent_id: String) -> Dictionary:
	for row in rows:
		if str(row.get("intent_id", "")) == intent_id:
			return row.duplicate(true)
	return {}


func _counter_delta(before: Dictionary, after: Dictionary, key: String) -> int:
	if not before.has(key) or not after.has(key):
		return -1
	return int(after.get(key, 0)) - int(before.get(key, 0))