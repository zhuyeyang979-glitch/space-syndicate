extends "res://tests/v076_actual_main_initial_menu_input_diagnostic.gd"

# Current source Main entry check. Normal root Viewport input only; no state,
# cards, resources, progress, callbacks, signals, or authority injection.
var _entry_started := false
var _entry_complete := false
var _entry_result: Dictionary = {}
var _batch_result: Dictionary = {}
var _batch_receipts: Array[Dictionary] = []
var _batch_resolutions: Array[Dictionary] = []

func _finish(accepted: bool) -> void:
	if accepted and not _entry_started:
		_entry_started = true
		call_deferred("_check_first_action")
		return
	if accepted and not _entry_complete:
		return
	_report["scope"] = "current_source_Main_initial_menu_setup_genesis_first_hand_target_selection"
	_report["official_new_match_genesis_not_tested"] = not _entry_complete
	_report["first_action_entry"] = _entry_result
	_report["first_batch_continuation"] = _batch_result
	_report["input_method_class"] = "injected_root_Viewport_mouse_events_with_real_GUI_hit_testing"
	_report["direct_control_signal_emission_input_used"] = false
	_report["control_signal_observers_only"] = true
	if OS.get_cmdline_user_args().has("--continue-first-batch"):
		_report["scope"] = "current_source_Main_first_purchase_first_public_batch_and_next_action_only"
	_report["status"] = "PASS" if accepted else "FAIL"
	_report["normal_initial_menu_button_delivery"] = _button_probe
	_report["gesture_dispatch"] = _dispatch
	_disconnect_observers()
	var output: FileAccess = FileAccess.open(_evidence_root + "/current-main-first-action.json", FileAccess.WRITE)
	if output == null:
		print("V076_CURRENT_MAIN_FIRST_ACTION|status=FAIL|report_write_failed=true")
		quit(1)
		return
	output.store_string(JSON.stringify(_report, "\t") + "\n")
	output.flush()
	output.close()
	print("V076_CURRENT_MAIN_FIRST_ACTION|status=%s|scope=current_source_entry_and_first_action|os_input=0" % ("PASS" if accepted else "FAIL"))
	quit(0 if accepted else 1)

func _check_first_action() -> void:
	if OS.get_cmdline_user_args().has("--viewport=1280x800"):
		root.size = Vector2i(1280, 800)
		root.content_scale_size = Vector2i(1280, 800)
		for unused in range(6):
			await process_frame
	_entry_result["viewport"] = {"width": root.size.x, "height": root.size.y}
	var screen: Control = current_scene.get_node_or_null("V075GameScreen") as Control
	var overlay: Control = current_scene.get_node_or_null("V075NewGameLoadingOverlay") as Control
	var start: Button = screen.find_child("StartConfiguredButton", true, false) as Button
	if not is_instance_valid(screen) or not is_instance_valid(start) or not is_instance_valid(overlay):
		_entry_fail("current Main setup controls missing")
		return
	_entry_result["main_scene"] = MAIN_SCENE
	_entry_result["source_version"] = "current_worktree_without_PCK"
	_entry_result["source_sha256"] = {
		"Main": FileAccess.get_sha256(MAIN_SCENE),
		"Screen": FileAccess.get_sha256(screen.get_script().resource_path),
		"TargetRail": FileAccess.get_sha256("res://scripts/ui/v074/v074_virtualized_target_rail.gd"),
		"PlayerFeedback": FileAccess.get_sha256("res://scripts/ui/v076/v076_player_action_feedback.gd"),
		"driver": FileAccess.get_sha256(get_script().resource_path)}
	_entry_result["started_utc_unix"] = int(Time.get_unix_time_from_system())
	var seed: LineEdit = screen.find_child("SeedInput", true, false) as LineEdit
	var players: OptionButton = screen.find_child("PlayerCountOption", true, false) as OptionButton
	var regions: SpinBox = screen.get("_region_count_input") as SpinBox
	_entry_result["settings_unchanged"] = true
	_entry_result["setup"] = {"seed_text": seed.text if seed != null else "",
		"player_count": players.get_item_metadata(players.selected) if players != null and players.selected >= 0 else null,
		"region_count": regions.value if regions != null else null}
	var begin_usec := Time.get_ticks_usec()
	var start_delivery: Dictionary = await _entry_click(start, screen, "normal_start_configured")
	_entry_result["start_delivery"] = start_delivery
	if not bool(start_delivery.get("delivered", false)):
		_entry_fail("StartConfiguredButton did not receive one ordinary GUI click")
		return
	var deadline := Time.get_ticks_msec() + 60000
	var ready := false
	var loader_seen := overlay.is_visible_in_tree()
	while Time.get_ticks_msec() < deadline:
		loader_seen = loader_seen or overlay.is_visible_in_tree()
		var value: Variant = screen.get("_snapshot")
		var snapshot: Dictionary = value as Dictionary if value is Dictionary else {}
		var menu: Control = current_scene.find_child("MenuModalOverlay", true, false) as Control
		var setup: Control = screen.find_child("StartOverlay", true, false) as Control
		if snapshot.get("match_started") == true and snapshot.get("phase") == "submission" and not overlay.is_visible_in_tree() and not setup.is_visible_in_tree() and not menu.is_visible_in_tree():
			ready = true
			break
		await process_frame
	_entry_result["click_to_ready_usec"] = Time.get_ticks_usec() - begin_usec
	_entry_result["loader_visible_observed"] = loader_seen
	_entry_result["first_submission_visible"] = ready
	if not ready:
		var value: Variant = screen.get("_snapshot")
		var snapshot: Dictionary = value as Dictionary if value is Dictionary else {}
		_entry_result["final_phase"] = snapshot.get("phase", "")
		_entry_result["match_started"] = snapshot.get("match_started", false)
		_entry_result["loading_visible"] = overlay.is_visible_in_tree()
		_entry_fail("normal Start did not open the first playable submission")
		return
	for unused in range(6):
		await process_frame
	var rail: Node = screen.get("_hand_rail") as Node
	var starter: Control
	if is_instance_valid(rail):
		for node: Node in rail.get_children():
			var card: Control = node as Control
			if card == null or not card.is_visible_in_tree() or not card.has_method("payload"):
				continue
			var payload: Dictionary = card.call("payload") as Dictionary
			if str(payload.get("definition_id", "")).begins_with("starter."):
				starter = card
				break
	if not is_instance_valid(starter):
		_entry_fail("first submission has no visible real Starter hand card")
		return
	var payload: Dictionary = starter.call("payload") as Dictionary
	_entry_result["starter_definition_id"] = payload.get("definition_id", "")
	_entry_result["starter_instance_id"] = payload.get("instance_id", "")
	var starter_delivery: Dictionary = await _entry_click(starter, screen, "normal_starter_selection")
	_entry_result["starter_delivery"] = starter_delivery
	_entry_result["selected_card_id"] = screen.get("_selected_card_id")
	_entry_result["first_hand_selection_responded"] = str(screen.get("_selected_card_id")) == str(payload.get("instance_id", "")) and int(starter_delivery.get("activation_count", 0)) == 1
	if not bool(_entry_result["first_hand_selection_responded"]):
		_entry_fail("visible Starter selection did not reach the normal action selection")
		return
	if not await _check_first_target(screen, payload):
		return
	if OS.get_cmdline_user_args().has("--continue-first-batch") and not await _continue_first_batch(screen):
		return
	_entry_result["complete_run_or_performance_accepted"] = false
	_entry_complete = true
	_finish(true)

func _entry_click(control: Control, screen: Control, purpose: String, allow_disabled_input: bool = false) -> Dictionary:
	var surface: Control = screen.find_child("CombatSurface", true, false) as Control
	var result: Dictionary = {"purpose": purpose, "gui_press_count": 0, "activation_count": 0, "injected_events": 0, "input_route": "root.push_input"}
	if control.get_viewport() != root or control.get_window() != root or not control.is_visible_in_tree() or surface == null:
		return result
	var rect: Rect2 = surface.call("_combat_observatory_visible_control_rect", control)
	if not rect.has_area() or not root.get_visible_rect().has_point(rect.get_center()):
		return result
	if control is Button and (control as Button).disabled and not allow_disabled_input:
		return result
	var gui_observer := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			result["gui_press_count"] = int(result["gui_press_count"]) + 1
	var activation_observer := func(_payload: Dictionary = {}) -> void:
		result["activation_count"] = int(result["activation_count"]) + 1
	control.gui_input.connect(gui_observer)
	var activation_signal: StringName = &"pressed" if control is Button else &"activated"
	if control.has_signal(activation_signal):
		control.connect(activation_signal, activation_observer)
	var center := rect.get_center()
	var window_id := root.get_window_id()
	var motion := InputEventMouseMotion.new()
	motion.window_id = window_id
	motion.position = center
	motion.global_position = center
	root.push_input(motion, true)
	await process_frame
	var press := InputEventMouseButton.new()
	press.window_id = window_id
	press.position = center
	press.global_position = center
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	var release := InputEventMouseButton.new()
	release.window_id = window_id
	release.position = center
	release.global_position = center
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	root.push_input(release, true)
	await process_frame
	if is_instance_valid(control):
		control.gui_input.disconnect(gui_observer)
		if control.is_connected(activation_signal, activation_observer):
			control.disconnect(activation_signal, activation_observer)
	result["delivered"] = int(result["activation_count"]) == 1
	result["center"] = {"x": center.x, "y": center.y}
	result["injected_events"] = 3
	return result

func _entry_fail(reason: String) -> void:
	_entry_result["failure_reason"] = reason
	_fail(reason)

func _check_first_target(screen: Control, payload: Dictionary) -> bool:
	var rail: Control = screen.get("_virtual_target_rail") as Control
	if not is_instance_valid(rail):
		_entry_fail("selected Starter has no target-list control")
		return false
	if not rail.is_visible_in_tree():
		var host: Node = screen.get("_target_rail") as Node
		var open: Button
		if is_instance_valid(host):
			for node: Node in host.get_children():
				if node is Button and (node as Button).is_visible_in_tree() and not (node as Button).disabled:
					open = node as Button
					break
		if open == null:
			_entry_fail("selected Starter has no normal target-list open button")
			return false
		_entry_result["target_open_label"] = open.text
		var open_delivery: Dictionary = await _entry_click(open, screen, "normal_target_list_open")
		_entry_result["target_open_delivery"] = open_delivery
		if not bool(open_delivery.get("delivered", false)):
			_entry_fail("normal target-list open button did not receive one click")
			return false
		for unused in range(4):
			await process_frame
	if not rail.is_visible_in_tree():
		_entry_fail("normal target-list open action did not show target choices")
		return false
	var title: Label = rail.get("_title_label") as Label
	var toggle: Button = rail.get("_toggle_button") as Button
	_entry_result["collapsed_target_title"] = title.text
	if rail.call("is_collapsed"):
		var delivery: Dictionary = await _entry_click(toggle, screen, "normal_target_list_expand")
		if not bool(delivery.get("delivered", false)):
			_entry_fail("normal target-list toggle did not respond")
			return false
	for unused in range(4):
		await process_frame
	_entry_result["expanded_target_title"] = title.text
	var entries: Array = rail.get("_filtered_entries") as Array
	var pool: Array = rail.get("_row_pool") as Array
	var target: Button
	var public_region_name := ""
	for node: Variant in pool:
		var button: Button = node as Button
		if button == null or not button.is_visible_in_tree() or button.disabled:
			continue
		var index := int(button.get_meta("entry_index", -1))
		if index < 0 or index >= entries.size():
			continue
		var entry: Dictionary = entries[index] as Dictionary
		var binding: Dictionary = entry.get("binding", {}) as Dictionary
		if entry.get("entry_kind") == "target_binding" and binding.get("card_instance_id") == payload.get("instance_id"):
			target = button
			public_region_name = str(entry.get("display_name", ""))
			break
	if target == null:
		_entry_fail("no rendered legal target for selected real Starter")
		return false
	_entry_result["legal_target_label"] = target.text
	var delivery: Dictionary = await _entry_click(target, screen, "normal_legal_starter_target")
	_entry_result["target_delivery"] = delivery
	var binding: Dictionary = screen.get("_pending_confirm_binding") as Dictionary
	var confirm: Button = screen.get("_current_action_confirm_button") as Button
	_entry_result["normal_target_binding_reached"] = not binding.is_empty() and binding.get("card_instance_id") == payload.get("instance_id")
	_entry_result["confirm_visible_and_enabled"] = confirm != null and confirm.is_visible_in_tree() and not confirm.disabled
	_entry_result["first_target_binding"] = {"target_slot_id": binding.get("target_slot_id", ""), "target_region_id": binding.get("target_region_id", ""), "facility_type": binding.get("facility_type", "")}
	_entry_result["target_mode"] = binding.get("facility_action_mode", "")
	_entry_result["target_asset_cost"] = binding.get("asset_cost", -1)
	if not bool(_entry_result["normal_target_binding_reached"]) or not bool(_entry_result["confirm_visible_and_enabled"]):
		_entry_fail("ordinary legal target did not enable normal confirmation")
		return false
	if OS.get_cmdline_user_args().has("--expect-target-player-language"):
		var locale := TranslationServer.get_locale().get_slice("_", 0)
		var english := locale == "en"
		var index_text := public_region_name.trim_prefix("Region ").trim_prefix("区域 ")
		var real_factory: bool = binding.get("facility_type") == "factory" and binding.get("industry_id") == "industry"
		var real_market: bool = binding.get("facility_type") == "market" and binding.get("industry_id") == "shipping"
		var role := ("Factory / Industry" if english else "工厂 / 工业") if real_factory else ("Market / Shipping" if english else "市场 / 航运")
		var expected_title := "Regions and legal targets" if english else "区域与合法目标"
		var expected_row := "%s  |  %s  |  %s" % [("Region " if english else "区域 ") + index_text, role, "Build" if english else "建造"]
		_entry_result["target_language"] = locale
		if locale not in ["en", "zh"] or not (real_factory or real_market) or binding.get("facility_action_mode") != "BUILD_NEW" or not index_text.is_valid_int() or index_text.to_int() < 1 or title.text != expected_title or target.text != expected_row:
			_entry_fail("real starter region, facility, industry, action and title must match its localized binding")
			return false
	if OS.get_cmdline_user_args().has("--capture-entry-still"):
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var path: String = _evidence_root + "/current-first-target.png"
		var error: Error = image.save_png(path)
		_entry_result["local_still"] = {"path": path, "saved": error == OK, "width": image.get_width(), "height": image.get_height(), "real_runtime_still_not_performance": true}
		_report["no_pixels_captured"] = false
		if error != OK:
			_entry_fail("local entry still could not be saved")
			return false
	if OS.get_cmdline_user_args().has("--confirm-first-action") and not await _confirm_first_card(screen, confirm):
		return false
	return true

func _confirm_first_card(screen: Control, confirm: Button) -> bool:
	var flow: Node = current_scene.get_node_or_null("V075RuntimeComposition")
	var receipts: Array[Dictionary] = []
	var observer := func(receipt: Dictionary) -> void:
		if str(receipt.get("intent_kind", "")) == "card.queue":
			receipts.append({"accepted": receipt.get("accepted", false),
				"reason_code": receipt.get("reason_code", ""), "intent_id": receipt.get("intent_id", "")})
	flow.receipt_ready.connect(observer)
	var delivery: Dictionary = await _entry_click(confirm, screen, "normal_first_card_confirm")
	_entry_result["confirm_delivery"] = delivery
	var deadline := Time.get_ticks_msec() + 10000
	while receipts.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	if not bool(delivery.get("delivered", false)) or receipts.size() != 1 or not bool(receipts[0].get("accepted", false)):
		flow.receipt_ready.disconnect(observer)
		_entry_result["normal_card_queue_receipts"] = receipts
		_entry_fail("normal first-card Confirm did not commit exactly one accepted queue receipt")
		return false
	if OS.get_cmdline_user_args().has("--continue-first-batch"):
		for unused in range(6):
			await process_frame
		var disabled_before: bool = confirm.disabled
		var duplicate: Dictionary = await _entry_click(confirm, screen, "ordinary_duplicate_first_confirm_click", true)
		for unused in range(3):
			await process_frame
		_batch_result["duplicate_first_confirm"] = {"disabled_before": disabled_before,
			"normal_input": duplicate, "card_queue_receipt_count_after": receipts.size()}
		if int(duplicate.get("injected_events", 0)) != 3 or int(duplicate.get("activation_count", -1)) != 0 or receipts.size() != 1:
			flow.receipt_ready.disconnect(observer)
			_entry_fail("second ordinary Confirm click was not blocked")
			return false
	flow.receipt_ready.disconnect(observer)
	_entry_result["normal_card_queue_receipts"] = receipts
	return true

func _ui_snapshot(screen: Control) -> Dictionary:
	var value: Variant = screen.get("_v075_snapshot")
	return value as Dictionary if value is Dictionary else {}

func _on_batch_receipt(receipt: Dictionary) -> void:
	var kind := str(receipt.get("intent_kind", ""))
	if kind in ["track.acquire", "submission.lock", "maintenance.finish"]:
		_batch_receipts.append({"kind": kind, "accepted": receipt.get("accepted", false),
			"reason_code": receipt.get("reason_code", ""), "intent_id": receipt.get("intent_id", ""),
			"schema": receipt.get("schema", ""), "destination_zone": receipt.get("destination_zone", "")})

func _on_batch_resolution(receipt: Dictionary) -> void:
	if _batch_resolutions.size() >= 64:
		return
	_batch_resolutions.append({"receipt_id": receipt.get("receipt_id", ""),
		"target_slot_id": receipt.get("target_slot_id", ""), "facility_type": receipt.get("facility_type", ""),
		"outcome_id": receipt.get("outcome_id", ""), "effect_kind": receipt.get("effect_kind", "")})

func _receipt_rows(kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row: Dictionary in _batch_receipts:
		if row.get("kind") == kind and row.get("schema") != "V076BufferedApplicationInputV1":
			result.append(row)
	return result

func _await_receipt(kind: String, start_count: int, timeout_msec: int = 10000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_msec
	while Time.get_ticks_msec() < deadline:
		var rows := _receipt_rows(kind)
		if rows.size() > start_count:
			return bool(rows.back().get("accepted", false))
		await process_frame
	return false

func _continue_first_batch(screen: Control) -> bool:
	var flow: Node = current_scene.get_node_or_null("V075RuntimeComposition")
	flow.receipt_ready.connect(_on_batch_receipt)
	flow.public_resolution_ready.connect(_on_batch_resolution)
	_batch_result["started_utc_unix"] = int(Time.get_unix_time_from_system())
	_batch_result["input_route"] = "injected Viewport mouse events, no pressed.emit or direct callback"
	var first_batch := int(_ui_snapshot(screen).get("batch_number", -1))
	_batch_result["first_batch_number"] = first_batch
	if not await _try_first_normal_purchase(screen):
		return false
	var coach: Button = screen.find_child("CoachSkipAll", true, false) as Button
	if coach != null and coach.is_visible_in_tree() and not coach.disabled:
		_batch_result["optional_coach_skip"] = await _entry_click(coach, screen, "normal_optional_coach_skip")
		for unused in range(6):
			await process_frame
	var pace: Dictionary = screen.get("_pacing_state") as Dictionary
	if int(pace.get("effective_multiplier", 0)) != 1:
		var resume: Button = screen.find_child("Speed1xButton", true, false) as Button
		if resume == null:
			_entry_fail("normal 1x resume control unavailable")
			return false
		_batch_result["normal_resume"] = await _entry_click(resume, screen, "normal_1x_resume")
	var lock: Button = screen.find_child("LockButton", true, false) as Button
	if lock == null or lock.disabled:
		_entry_fail("first queued action has no enabled normal Lock button")
		return false
	_batch_result["lock_delivery"] = await _entry_click(lock, screen, "normal_first_submission_lock")
	if not await _await_receipt("submission.lock", 0):
		_entry_fail("normal first Lock did not receive an accepted receipt")
		return false
	for unused in range(4):
		await process_frame
	var disabled_before := lock.disabled
	var duplicate: Dictionary = await _entry_click(lock, screen, "ordinary_duplicate_lock_click", true)
	for unused in range(3):
		await process_frame
	_batch_result["duplicate_lock"] = {"disabled_before": disabled_before,
		"normal_input": duplicate, "lock_receipts_after": _receipt_rows("submission.lock")}
	if not disabled_before or int(duplicate.get("injected_events", 0)) != 3 or int(duplicate.get("activation_count", -1)) != 0 or _receipt_rows("submission.lock").size() != 1:
		_entry_fail("ordinary second Lock click was not blocked")
		return false
	var phases: Array[Dictionary] = []
	var deadline := Time.get_ticks_msec() + 120000
	var finish_sent := false
	var reached_next := false
	while Time.get_ticks_msec() < deadline:
		var snapshot := _ui_snapshot(screen)
		var phase := str(snapshot.get("phase", ""))
		var batch := int(snapshot.get("batch_number", -1))
		if phases.is_empty() or phases.back().get("phase") != phase or phases.back().get("batch") != batch:
			phases.append({"phase": phase, "batch": batch, "clock_msec": snapshot.get("clock_msec", -1)})
		if phase == "submission" and batch > first_batch and not bool(snapshot.get("submission_locked", true)):
			reached_next = true
			break
		if phase in ["settled", "failed"]:
			break
		if phase == "maintenance" and not finish_sent:
			var finish: Button = screen.find_child("FinishMaintenanceButton", true, false) as Button
			if finish != null and finish.is_visible_in_tree() and not finish.disabled:
				var count := _receipt_rows("maintenance.finish").size()
				_batch_result["maintenance_finish_delivery"] = await _entry_click(finish, screen, "normal_first_maintenance_finish")
				finish_sent = true
				if not await _await_receipt("maintenance.finish", count, 20000):
					_entry_fail("normal maintenance finish did not receive an accepted receipt")
					return false
		await process_frame
	_batch_result["phase_sequence"] = phases
	_batch_result["application_receipts"] = _batch_receipts
	_batch_result["public_resolutions"] = _batch_resolutions
	_batch_result["next_submission_reached"] = reached_next
	if not reached_next:
		_batch_result["last_pacing_state"] = screen.get("_pacing_state")
		_entry_fail("normal locked batch did not reach the next action window")
		return false
	var final_snapshot := _ui_snapshot(screen)
	var viewer := str(final_snapshot.get("viewer_id", ""))
	var own: Array[Dictionary] = []
	var binding: Dictionary = _entry_result["first_target_binding"]
	for value: Variant in (final_snapshot.get("map_player_projection", {}) as Dictionary).get("public_facility_slots", []) as Array:
		if not value is Dictionary:
			continue
		var row: Dictionary = value as Dictionary
		var owner := str(row.get("owner_public_id", row.get("owner_player_id", row.get("owner_id", ""))))
		if owner == viewer and row.get("occupancy") == "occupied":
			own.append({"slot_id": row.get("slot_id", ""), "facility_type": row.get("facility_type", ""),
				"region_id": row.get("region_id", ""), "rank": row.get("rank", -1)})
	var built := false
	for row: Dictionary in own:
		if row.get("slot_id") == binding.get("target_slot_id") and row.get("facility_type") == binding.get("facility_type"):
			built = true
	_batch_result["owned_facilities_in_player_projection"] = own
	_batch_result["first_target_facility_present"] = built
	_batch_result["feedback_after_batch"] = _feedback_text(screen)
	if not built:
		_entry_fail("first targeted facility is absent from the player's completed-batch projection")
		return false
	lock = screen.find_child("LockButton", true, false) as Button
	_batch_result["next_lock_enabled"] = lock != null and not lock.disabled and lock.is_visible_in_tree()
	var hand: Node = screen.get("_hand_rail") as Node
	var next_card: Control
	for node: Node in hand.get_children():
		var card: Control = node as Control
		if card != null and card.is_visible_in_tree() and card.has_method("payload"):
			var payload: Dictionary = card.call("payload") as Dictionary
			if str(payload.get("definition_id", "")).begins_with("starter."):
				next_card = card
				break
	if next_card == null:
		_entry_fail("next action window has no visible Starter to select")
		return false
	var next_payload: Dictionary = next_card.call("payload") as Dictionary
	_batch_result["next_card_delivery"] = await _entry_click(next_card, screen, "normal_next_window_card_selection")
	_batch_result["next_card_selection_responded"] = str(screen.get("_selected_card_id")) == str(next_payload.get("instance_id", ""))
	if not bool(_batch_result["next_lock_enabled"]) or not bool(_batch_result["next_card_selection_responded"]):
		_entry_fail("next action window controls did not recover")
		return false
	if not await _confirm_next_action(screen, next_payload):
		return false
	if OS.get_cmdline_user_args().has("--continue-second-batch") and not await _continue_second_batch(screen):
		return false
	if OS.get_cmdline_user_args().has("--capture-entry-still"):
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var path: String = _evidence_root + "/current-next-action.png"
		_batch_result["local_next_action_still"] = {"path": path, "saved": image.save_png(path) == OK,
			"width": image.get_width(), "height": image.get_height()}
	flow.receipt_ready.disconnect(_on_batch_receipt)
	flow.public_resolution_ready.disconnect(_on_batch_resolution)
	_batch_result["complete_run_human_fun_or_performance_accepted"] = false
	return true

func _feedback_text(screen: Control) -> Dictionary:
	var result: Dictionary = {}
	for name: String in ["_action_status", "_current_action_title", "_current_action_details", "_current_action_reason"]:
		var node: Variant = screen.get(name)
		if is_instance_valid(node) and node is Label:
			result[name] = (node as Label).text
	return result

func _try_first_normal_purchase(screen: Control) -> bool:
	var rail: Node = screen.get("_track_rail") as Node
	var candidate: Control
	var item: Dictionary = {}
	var quotes: Array[Dictionary] = []
	for node: Node in rail.get_children():
		var card: Control = node as Control
		if card == null or not card.is_visible_in_tree() or not card.has_method("payload"):
			continue
		var payload: Dictionary = card.call("payload") as Dictionary
		if payload.get("card_kind") != "normal_card":
			continue
		var quote: Dictionary = screen.call("_own_track_cash_quote", payload) as Dictionary
		quotes.append({"source_id": payload.get("instance_id", ""), "claimable": payload.get("claimable", false),
			"cash_price": quote.get("cash_price", -1), "credits_remaining": quote.get("credits_remaining", -1),
			"credits_affordable": quote.get("credits_affordable", false), "disabled_reason": quote.get("disabled_reason", "")})
		if candidate == null and bool(payload.get("claimable", false)) and bool(quote.get("credits_affordable", false)):
			candidate = card
			item = payload
	_batch_result["initial_normal_purchase_quotes"] = quotes
	if candidate == null:
		_batch_result["first_normal_purchase"] = {"available": false, "not_injected": true}
		return true
	var definition_id := str(item.get("card_definition_id", item.get("definition_id", "")))
	if definition_id.is_empty():
		_entry_fail("test cannot identify current normal offer definition")
		return false
	var before_facts: Dictionary = (_ui_snapshot(screen).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var before_ids: Array[String] = []
	for value: Variant in before_facts.get("discard", []) as Array:
		before_ids.append(str((value as Dictionary).get("instance_id", "")))
	var count := _receipt_rows("track.acquire").size()
	var delivery: Dictionary = await _entry_click(candidate, screen, "normal_first_normal_card_purchase")
	var accepted := await _await_receipt("track.acquire", count)
	var deadline := Time.get_ticks_msec() + 10000
	var added: Array[Dictionary] = []
	while Time.get_ticks_msec() < deadline:
		var facts: Dictionary = (_ui_snapshot(screen).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
		for value: Variant in facts.get("discard", []) as Array:
			var card: Dictionary = value as Dictionary
			if str(card.get("instance_id", "")) not in before_ids and card.get("definition_id") == definition_id:
				added.append({"instance_id": card.get("instance_id", ""), "definition_id": card.get("definition_id", "")})
		if not added.is_empty():
			break
		await process_frame
	_batch_result["first_normal_purchase"] = {"available": true, "source_id": item.get("instance_id", ""),
		"definition_id": definition_id, "normal_input": delivery,
		"accepted": accepted, "new_discard_cards": added, "feedback": _feedback_text(screen)}
	if str((_batch_result["first_normal_purchase"] as Dictionary).get("feedback", {}).get("_action_status", "")).contains("DISCARD"):
		_entry_fail("first purchase status still exposes its internal destination enum")
		return false
	if not accepted or added.size() != 1:
		_entry_fail("normal first purchase did not commit exactly one card into discard")
		return false
	return true

func _confirm_next_action(screen: Control, payload: Dictionary) -> bool:
	var rail: Control = screen.get("_virtual_target_rail") as Control
	if not rail.is_visible_in_tree():
		var host: Node = screen.get("_target_rail") as Node
		for node: Node in host.get_children():
			if node is Button and (node as Button).is_visible_in_tree() and not (node as Button).disabled:
				await _entry_click(node as Button, screen, "normal_next_target_list_open")
				break
	for unused in range(4):
		await process_frame
	var entries: Array = rail.get("_filtered_entries") as Array
	var target: Button
	for node: Variant in rail.get("_row_pool") as Array:
		var button: Button = node as Button
		if button == null or not button.is_visible_in_tree() or button.disabled:
			continue
		var index := int(button.get_meta("entry_index", -1))
		if index < 0 or index >= entries.size():
			continue
		var entry: Dictionary = entries[index] as Dictionary
		var binding: Dictionary = entry.get("binding", {}) as Dictionary
		if entry.get("entry_kind") == "target_binding" and binding.get("card_instance_id") == payload.get("instance_id"):
			target = button
			break
	if target == null:
		_entry_fail("next selected card has no real rendered legal target")
		return false
	_batch_result["next_target_label"] = target.text
	_batch_result["next_target_delivery"] = await _entry_click(target, screen, "normal_next_legal_target")
	var confirm: Button = screen.get("_current_action_confirm_button") as Button
	var deadline := Time.get_ticks_msec() + 10000
	while confirm.disabled and Time.get_ticks_msec() < deadline:
		await process_frame
	var binding: Dictionary = screen.get("_pending_confirm_binding") as Dictionary
	if binding.get("card_instance_id") != payload.get("instance_id") or confirm.disabled:
		_entry_fail("next legal target did not enable ordinary confirmation")
		return false
	_batch_result["next_target_binding"] = {"target_slot_id": binding.get("target_slot_id", ""),
		"facility_action_mode": binding.get("facility_action_mode", ""), "asset_cost": binding.get("asset_cost", -1)}
	var flow: Node = current_scene.get_node_or_null("V075RuntimeComposition")
	var receipts: Array[Dictionary] = []
	var observer := func(receipt: Dictionary) -> void:
		if receipt.get("intent_kind") == "card.queue":
			receipts.append({"accepted": receipt.get("accepted", false), "reason_code": receipt.get("reason_code", ""),
				"intent_id": receipt.get("intent_id", "")})
	flow.receipt_ready.connect(observer)
	_batch_result["next_confirm_delivery"] = await _entry_click(confirm, screen, "normal_next_action_confirm")
	deadline = Time.get_ticks_msec() + 10000
	while receipts.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	flow.receipt_ready.disconnect(observer)
	_batch_result["next_action_queue_receipts"] = receipts
	if receipts.size() != 1 or not bool(receipts[0].get("accepted", false)):
		_entry_fail("next action did not receive one accepted queue receipt")
		return false
	return true

func _cycle_related_windows(screen: Control) -> bool:
	var cycle: Dictionary = {}
	var menu: Button = screen.find_child("CommercialMenuButton", true, false) as Button
	if menu == null:
		_entry_fail("normal table menu control missing")
		return false
	cycle["menu_open"] = await _entry_click(menu, screen, "normal_second_window_pause_menu")
	var overlay: Control = screen.find_child("MenuModalOverlay", true, false) as Control
	for unused in range(4):
		await process_frame
	cycle["menu_visible"] = overlay != null and overlay.is_visible_in_tree()
	var resume: Button = overlay.find_child("MenuContinueButton", true, false) as Button if overlay != null else null
	if not bool(cycle["menu_visible"]) or resume == null or not resume.is_visible_in_tree() or resume.disabled:
		_batch_result["related_window_cycle"] = cycle
		_entry_fail("pause menu did not expose a normal enabled Continue")
		return false
	cycle["menu_continue"] = await _entry_click(resume, screen, "normal_pause_menu_continue")
	for unused in range(4):
		await process_frame
	cycle["menu_closed"] = not overlay.is_visible_in_tree()
	var pause: Button = screen.find_child("PauseButton", true, false) as Button
	cycle["normal_pause_for_window_checks"] = await _entry_click(pause, screen, "normal_pause_for_window_checks")
	var arrangement: Control = screen.get("_central_public_action_arrangement") as Control
	if arrangement == null:
		_entry_fail("normal public arrangement missing")
		return false
	cycle["resolution_active_initial"] = bool(arrangement.get("_resolution_window_active"))
	var drain_started := Time.get_ticks_msec()
	var drain_deadline := drain_started + 30000
	while bool(arrangement.get("_resolution_window_active")) and Time.get_ticks_msec() < drain_deadline:
		await process_frame
	cycle["presentation_drain_wait_msec"] = Time.get_ticks_msec() - drain_started
	cycle["resolution_active_after_wait"] = bool(arrangement.get("_resolution_window_active"))
	if bool(cycle["resolution_active_after_wait"]):
		_batch_result["related_window_cycle"] = cycle
		_entry_fail("public resolution presentation did not naturally drain within window-check budget")
		return false
	var expanded_before: bool = bool(arrangement.get("_popout_expanded"))
	cycle["public_expanded_before"] = expanded_before
	if expanded_before:
		var close: Button = arrangement.get("_popout_toggle") as Button
		cycle["public_collapse"] = await _entry_click(close, screen, "normal_public_arrangement_collapse")
		for unused in range(2):
			await process_frame
	cycle["public_collapsed"] = not bool(arrangement.get("_popout_expanded"))
	var targets: Control = screen.get("_virtual_target_rail") as Control
	cycle["target_list_visible_before_handle"] = targets != null and targets.is_visible_in_tree()
	if targets != null and targets.is_visible_in_tree():
		var target_close: Button = targets.get("_toggle_button") as Button
		cycle["normal_target_list_close"] = await _entry_click(target_close, screen, "normal_target_list_close_to_uncover_public_handle")
		for unused in range(3):
			await process_frame
	cycle["target_list_closed_for_handle"] = targets == null or not targets.is_visible_in_tree()
	var open: Button = arrangement.get("_popout_handle") as Button
	cycle["public_reopen"] = await _entry_click(open, screen, "normal_public_arrangement_reopen")
	for unused in range(2):
		await process_frame
	cycle["public_reopened"] = bool(arrangement.get("_popout_expanded"))
	var toggle: Button = arrangement.get("_popout_toggle") as Button
	cycle["public_recollapse"] = await _entry_click(toggle, screen, "normal_public_arrangement_recollapse")
	for unused in range(2):
		await process_frame
	cycle["public_recollapsed"] = not bool(arrangement.get("_popout_expanded"))
	cycle["batch_still_second"] = int(_ui_snapshot(screen).get("batch_number", -1)) == 2
	_batch_result["related_window_cycle"] = cycle
	if not bool(cycle["menu_closed"]) or not bool(cycle["public_collapsed"]) or not bool(cycle["public_reopened"]) or not bool(cycle["public_recollapsed"]) or not bool(cycle["batch_still_second"]):
		_entry_fail("normal window cycle did not preserve a usable second action window")
		return false
	return true

func _continue_second_batch(screen: Control) -> bool:
	if not await _cycle_related_windows(screen):
		return false
	var second: Dictionary = {}
	var resume: Button = screen.find_child("Speed1xButton", true, false) as Button
	second["normal_resume_after_windows"] = await _entry_click(resume, screen, "normal_1x_resume_after_window_checks")
	var snapshot := _ui_snapshot(screen)
	var batch_before := int(snapshot.get("batch_number", -1))
	var lock: Button = screen.find_child("LockButton", true, false) as Button
	var count := _receipt_rows("submission.lock").size()
	second["lock_after_windows"] = await _entry_click(lock, screen, "normal_second_batch_lock_after_window_cycle")
	if not await _await_receipt("submission.lock", count):
		_entry_fail("second queued action could not lock after window cycle")
		return false
	var deadline := Time.get_ticks_msec() + 120000
	var phases: Array[Dictionary] = []
	var finish_sent := false
	var reached := false
	while Time.get_ticks_msec() < deadline:
		snapshot = _ui_snapshot(screen)
		var phase := str(snapshot.get("phase", ""))
		var batch := int(snapshot.get("batch_number", -1))
		if phases.is_empty() or phases.back().get("phase") != phase or phases.back().get("batch") != batch:
			phases.append({"phase": phase, "batch": batch})
		if phase == "submission" and batch > batch_before and not bool(snapshot.get("submission_locked", true)):
			reached = true
			break
		if phase in ["settled", "failed"]:
			break
		if phase == "maintenance" and not finish_sent:
			var finish: Button = screen.find_child("FinishMaintenanceButton", true, false) as Button
			if finish != null and finish.is_visible_in_tree() and not finish.disabled:
				count = _receipt_rows("maintenance.finish").size()
				second["maintenance_finish"] = await _entry_click(finish, screen, "normal_second_batch_maintenance_finish")
				finish_sent = true
				if not await _await_receipt("maintenance.finish", count, 20000):
					_entry_fail("second maintenance finish did not commit")
					return false
		await process_frame
	second["phase_sequence"] = phases
	second["third_submission_reached"] = reached
	second["new_application_receipts"] = _batch_receipts
	var own_slot := false
	var viewer := str(snapshot.get("viewer_id", ""))
	var expected: Dictionary = _batch_result["next_target_binding"]
	for value: Variant in (snapshot.get("map_player_projection", {}) as Dictionary).get("public_facility_slots", []) as Array:
		var row: Dictionary = value as Dictionary
		if row.get("slot_id") == expected.get("target_slot_id") and row.get("occupancy") == "occupied" and str(row.get("owner_public_id", row.get("owner_player_id", row.get("owner_id", "")))) == viewer:
			own_slot = true
	second["second_target_facility_owned"] = own_slot
	var hand: Node = screen.get("_hand_rail") as Node
	var card: Control
	for node: Node in hand.get_children():
		var control: Control = node as Control
		if control != null and control.is_visible_in_tree() and control.has_method("payload"):
			card = control
			break
	if card != null:
		var payload: Dictionary = card.call("payload") as Dictionary
		second["third_window_card_selection"] = await _entry_click(card, screen, "normal_third_window_card_select_after_second_result")
		second["third_window_card_responded"] = str(screen.get("_selected_card_id")) == str(payload.get("instance_id", ""))
	_batch_result["second_batch_continuation"] = second
	if not reached or not own_slot or not bool(second.get("third_window_card_responded", false)):
		_entry_fail("second action result or third action recovery did not complete")
		return false
	return true
