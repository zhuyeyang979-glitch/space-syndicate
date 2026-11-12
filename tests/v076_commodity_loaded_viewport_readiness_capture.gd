extends "res://tests/v076_commodity_loaded_viewport_test.gd"

const TABLE := "RootMargin/Shell/TableArea"
const DOCK := "RootMargin/Shell/DockPanel"
const SIDEBAR := TABLE + "/V075RightSidebar"
const COMMAND := DOCK + "/DockMargin/DockRows/CommandRow"
const READY_BUDGET_MSEC := 20000


func _click(control: Control) -> void:
	var screen := control.find_parent("V075GameScreen") as Control if is_instance_valid(control) else null
	if screen == null:
		await super._click(control)
		return
	var flow := screen.get_parent().get_node("V075RuntimeComposition")
	if control.name == &"CoachSkipAll":
		await super._click(control)
		if await _wait_for_published_view(screen, flow, 0):
			_record_geometry(screen, flow, "coach_ready")
		return
	var rail := control.get_parent()
	if rail.name != &"TrackRail" or not control.has_method("payload"):
		await super._click(control)
		return
	var source := control.call("payload") as Dictionary
	if source.get("card_kind") != "commodity_card" or source.get("claimable") != true:
		await super._click(control)
		return
	if await _wait_for_published_view(screen, flow, 0):
		await _claim_visible_source(screen, flow, rail, source)


func _claim_visible_source(screen: Control, flow: Node, rail: Node, source: Dictionary) -> void:
	# Reacquire the same rendered source after the publication fence releases.
	var source_id := str(source.get("instance_id", ""))
	var definition := str(source.get("card_definition_id", source.get("definition_id", "")))
	var current := screen.call("_current_track_item", source_id) as Dictionary
	var target: Control
	if not source_id.is_empty() and not definition.is_empty() and current.get("claimable") == true \
			and str(current.get("card_definition_id", current.get("definition_id", ""))) == definition:
		for child in rail.get_children():
			if child is Control and child.is_visible_in_tree() and not child.is_queued_for_deletion() \
					and child.has_method("payload"):
				var shown := child.call("payload") as Dictionary
				if shown.get("instance_id") == source_id and shown.get("claimable") == true \
						and str(shown.get("card_definition_id", shown.get("definition_id", ""))) == definition:
					target = child as Control
					break
	_expect(target != null, "published viewport still presents the exact own commodity offer")
	if target == null:
		return
	_record_geometry(screen, flow, "pre_claim_ready")
	var requests: Array[String] = []
	var replies: Array[Dictionary] = []
	var on_request := func(intent: Dictionary) -> void:
		var parameters := intent.get("parameters", {}) as Dictionary
		if intent.get("intent_kind") == "track.acquire" and parameters.get("source_instance_id") == source_id:
			requests.append(str(intent.get("intent_id", "")))
	var on_receipt := func(receipt: Dictionary) -> void:
		if receipt.get("intent_kind") == "track.acquire" and receipt.get("schema") == "V075ApplicationReceiptV1":
			replies.append(receipt.duplicate(true))
	screen.connect("application_intent_requested", on_request)
	flow.connect("receipt_ready", on_receipt)
	await super._click(target)
	var loaded := await _wait_for_published_view(screen, flow, 1)
	screen.disconnect("application_intent_requested", on_request)
	flow.disconnect("receipt_ready", on_receipt)
	var accepted := 0
	var intent_id := ""
	if requests.size() == 1:
		intent_id = requests[0]
		for receipt in replies:
			if not intent_id.is_empty() and receipt.get("intent_id") == intent_id \
					and receipt.get("accepted") == true and receipt.get("destination_zone") == "commodity_inventory":
				accepted += 1
	_expect(accepted == 1, "one normal pointer to the own offer receives one accepted track.acquire")
	if not loaded:
		return
	var inventory := _facts(flow).get("commodity_inventory", []) as Array
	var added: Dictionary = inventory[0] if inventory.size() == 1 else {}
	var added_id := str(added.get("instance_id", ""))
	var source_absent := (screen.call("_current_track_item", source_id) as Dictionary).is_empty()
	_expect(source_absent and not added_id.is_empty() \
		and str(added.get("definition_id", added.get("card_definition_id", ""))) == definition,
		"the selected offer leaves Track and one matching instance enters actual inventory")
	print("V076_LOADED_VIEWPORT_CLAIM|%s" % JSON.stringify({
		"width": root.size.x, "height": root.size.y, "source_id": source_id,
		"source_definition": definition, "intent_id": intent_id, "requests": requests.size(),
		"accepted_receipts": accepted, "inventory_instance_id": added_id, "source_absent": source_absent,
	}))
	_record_geometry(screen, flow, "post_claim_ready")
	_save_short_viewport_still()


func _save_short_viewport_still() -> void:
	var path := OS.get_environment("V076_LOADED_VIEWPORT_STILL_PATH")
	if path.is_empty() or root.size != Vector2i(1366, 768):
		return
	if not path.begins_with("E:/SpaceSyndicateData/evidence/") or FileAccess.file_exists(path):
		push_error("Viewport still requires a new file in the E: evidence directory")
		return
	var image := root.get_texture().get_image()
	if image == null or image.get_size() != root.size or image.save_png(path) != OK:
		push_error("Could not capture the settled compact viewport")



func _wait_for_published_view(screen: Control, flow: Node, inventory_count: int) -> bool:
	var loader := screen.get_parent().get_node("V075NewGameLoadingOverlay") as Control
	var deadline := Time.get_ticks_msec() + READY_BUDGET_MSEC
	var previous := ""
	while Time.get_ticks_msec() < deadline:
		var gates := _publication_gates(screen, flow, loader)
		if not str(gates["fault"]).is_empty():
			break
		if gates["ready"]:
			var published := flow.call("local_snapshot") as Dictionary
			var shown := screen.get("_v075_snapshot") as Dictionary
			var published_facts := (published.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
			var shown_facts := (shown.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
			if published.get("match_started") == true and published.get("phase") == "submission" \
					and shown.get("phase") == "submission" and published.get("match_id") == shown.get("match_id") \
					and published_facts.get("commodity_inventory_count") == inventory_count \
					and shown_facts.get("commodity_inventory_count") == inventory_count:
				var signature := _roundtrip_layout_signature(screen)
				if signature == previous:
					return true
				previous = signature
				await process_frame
				continue
		previous = ""
		await process_frame
	_expect(false, "viewport readiness timed out or faulted for inventory count %d" % inventory_count)
	_record_geometry(screen, flow, "readiness_failed")
	return false


func _publication_gates(screen: Control, flow: Node, loader: Control) -> Dictionary:
	var publication := flow.call("projection_publication_snapshot") as Dictionary
	var steps := screen.call("screen_projection_steps_snapshot") as Dictionary
	var loading := loader.call("debug_snapshot") as Dictionary
	var tween: Variant = screen.get("_track_handoff_tween")
	var handoff := tween is Tween and is_instance_valid(tween) and (tween as Tween).is_running()
	var gates := {
		"loader_visible": loader.is_visible_in_tree(), "loader_stage": loading.get("stage_id"),
		"loader_active": loading.get("active", true), "flow_pending": publication.get("pending", true),
		"fault": str(publication.get("fault_reason", "")), "screen_pending": steps.get("pending", true),
		"screen_input_hold": steps.get("input_hold", true), "screen_controls_pending": screen.get("_v076_publication_controls_pending"),
		"coach_fence": screen.get("_coach_close_fence_active"), "coach_pace": screen.get("_coach_pacing_gate_active"),
		"action_pending": screen.get("_action_submission_pending"), "track_handoff": handoff,
		"dock_settle_pending": screen.get("_v076_dock_minimum_settle_scheduled")
			or screen.get("_v076_dock_minimum_settle_in_progress") or screen.get("_v076_dock_minimum_settle_reschedule_required"),
	}
	gates["ready"] = gates["loader_stage"] == "first_playable" and not gates["loader_visible"] \
		and not gates["loader_active"] and not gates["flow_pending"] and not gates["screen_pending"] \
		and not gates["screen_input_hold"] and not gates["screen_controls_pending"] \
		and not gates["coach_fence"] and not gates["coach_pace"] and not gates["action_pending"] \
		and not gates["track_handoff"] and not gates["dock_settle_pending"] and str(gates["fault"]).is_empty()
	return gates


func _assert_table(screen: Control, dimensions: Vector2i, phase: String, record_legacy: bool = true) -> Dictionary:
	var result := super._assert_table(screen, dimensions, phase, record_legacy)
	if phase in ["start_initial", "empty", "loaded"]:
		_record_geometry(screen, screen.get_parent().get_node("V075RuntimeComposition"), phase)
	return result


func _record_geometry(screen: Control, flow: Node, stage: String) -> void:
	var loader := screen.get_parent().get_node("V075NewGameLoadingOverlay") as Control
	var controls := {}
	for path in [TABLE, TABLE + "/RosterPanel", TABLE + "/PlanetBoard", SIDEBAR,
			SIDEBAR + "/V075CombatStackHost", SIDEBAR + "/V075CombatStackHost/V075CombatOverlay",
			SIDEBAR + "/PublicActionFeedPanel", DOCK, COMMAND,
			COMMAND + "/LockButton", COMMAND + "/FinishMaintenanceButton"]:
		var node := screen.get_node_or_null(path) as Control
		if node == null:
			controls[path] = {"missing": true}
			continue
		var row := {
			"visible": node.is_visible_in_tree(), "actual_y": node.size.y,
			"intrinsic_y": node.get_minimum_size().y, "combined_y": node.get_combined_minimum_size().y,
			"custom_y": node.custom_minimum_size.y,
		}
		if node is Button:
			row["disabled"] = (node as Button).disabled
		controls[str(node.name)] = row
	print("V076_LOADED_VIEWPORT_LAUNCHER_GEOMETRY|%s" % JSON.stringify({
		"stage": stage, "width": root.size.x, "height": root.size.y, "frame": Engine.get_process_frames(),
		"gates": _publication_gates(screen, flow, loader), "combat_collapsed": screen.get("_combat_collapsed"),
		"native_dock_cap": screen.call("_v076_dock_available_height"), "controls": controls,
	}))
