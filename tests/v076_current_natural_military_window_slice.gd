extends "res://tests/v076_natural_loop_playability_capture.gd"

# Current-source Main, legal player input, owner-private military ACK observer.
# This is a bounded battle slice; it never claims full-loop or visual acceptance.
var _battle_private: Array[Dictionary] = []
var _battle_private_start := 0
var _battle_markers: Array[Dictionary] = []
var _battle_draws: Array[Dictionary] = []
var _battle_last_draw := 0
var _battle_receipt := ""
var _battle_cue: Dictionary = {}
var _battle_window_ops: Array[Dictionary] = []
var _battle_collect := true
var _battle_stills := 0
var _battle_payment_reads: Array[Dictionary] = []
var _battle_payment_verification: Dictionary = {}

func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 240000
	_capture_root = OS.get_environment("V076_LOOP_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	_no_frame_readback = true
	_loop_save_still_images = false
	_loop_strategy = "combat"
	_loop_mode = "battle_slice"
	_loop_players = 4
	_loop_phase_budget_ms = 60000
	if not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DisplayServer.get_name() == "headless":
		_fail("headed renderer and explicit E evidence are required")
		await _finish()
		return
	DirAccess.make_dir_recursive_absolute(_capture_root)
	var size_arg := _loop_argument("--battle-viewport", "1600x960")
	root.size = Vector2i(1280, 800) if size_arg == "1280x800" else TEST_VIEWPORT
	root.content_scale_size = root.size
	var packed := load(MAIN_SCENE) as PackedScene
	_application = packed.instantiate() if packed != null else null
	if _application == null:
		_fail("official Main could not load")
		await _finish()
		return
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _loop_bind_main() or not await _loop_start_normal_game(false):
		await _finish()
		return
	_flow.owner_private_receipt_ready.connect(_battle_owner_receipt)
	_surface.combat_observatory_animation_finished.connect(_on_animation_finished)
	RenderingServer.frame_post_draw.connect(_battle_on_draw)
	_loop_observe("genesis")
	for _batch_index in range(4):
		if not await _loop_wait_for_submission() or _loop_phase() != "submission":
			break
		var batch := _loop_batch()
		if not await _battle_wait_pause_ready() or not await _loop_set_speed("PauseButton", 0):
			_fail("normal Pause was unavailable")
			break
		_loop_observe("before_human_decision")
		for _gesture in range(12):
			if not await _loop_try_purchase(batch):
				break
		for _gesture in range(5):
			if not await _loop_try_play(batch) or int(_loop_roles.get("military", 0)) > 0:
				break
		_loop_observe("queued_human_decision")
		if int(_loop_roles.get("military", 0)) > 0:
			break
		var start := _loop_receipts.size()
		var lock := _visible_button("LockButton")
		if lock == null:
			lock = _visible_button("LockSubmitButton")
		if not await _loop_click(lock, "normal_submission_lock") or not await _loop_wait_receipt(start, "submission.lock"):
			_fail("normal Lock did not commit")
			break
		await _loop_set_speed("Speed4xButton", 4)
		if not await _loop_wait_batch_resolved(batch):
			break
		_loop_completed_batches += 1
		_loop_observe("after_batch_resolution")
	if int(_loop_roles.get("military", 0)) != 1:
		_fail("bounded legal early-purchase strategy did not dispatch military")
	else:
		_battle_mark("resume_for_actual_military")
		await _loop_set_speed("Speed1xButton", 1)
		var wait_end := mini(_deadline_msec, Time.get_ticks_msec() + 60000)
		while Time.get_ticks_msec() < wait_end:
			if not _battle_receipt.is_empty() and int(_finish_counts.get(_battle_receipt, 0)) == 1 and _battle_withdrawn():
				break
			await process_frame
		if _battle_receipt.is_empty() or int(_finish_counts.get(_battle_receipt, 0)) != 1 or not _battle_withdrawn():
			_fail("actual military attack/withdrawal/animation did not complete once")
		else:
			_battle_mark("attack_completed")
			await _loop_set_speed("PauseButton", 0)
			await _battle_verify_windows()
			await _battle_verify_recovery()
	_battle_collect = false
	if OS.get_environment("V076_VERIFY_MILITARY_PAYMENT") == "1":
		_battle_capture_payment("after_withdrawal_and_recovery")
		_battle_verify_actual_payment()
	if _failures.is_empty():
		_loop_status = "PASS"
	await _finish()

func _battle_wait_pause_ready() -> bool:
	var wait_end := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < wait_end:
		var pause := _visible_button("PauseButton")
		if is_instance_valid(pause) and not pause.disabled:
			return true
		await process_frame
	return false

func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	if purpose == "normal_military_fixed_confirm":
		_battle_private_start = _battle_private.size()
		_battle_mark("before_military_confirm")
		_battle_capture_payment("before_military_confirm")
	var accepted := await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	if purpose == "normal_military_fixed_confirm":
		_battle_mark("after_military_confirm_gesture")
	return accepted

func _loop_wait_receipt(start: int, kind: String, id: String = "") -> bool:
	if kind != "combat.military_mission.select":
		return await super._loop_wait_receipt(start, kind, id)
	var end := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	while Time.get_ticks_msec() < end:
		for index in range(_battle_private_start, _battle_private.size()):
			var row := _battle_private[index] as Dictionary
			if str(row.get("schema", "")) == "V076OwnerPrivateMilitaryApplicationReceiptV1":
				return bool(row.get("accepted", false))
		await process_frame
	return false

func _battle_owner_receipt(receipt: Dictionary) -> void:
	if str(receipt.get("schema", "")) != "V076OwnerPrivateMilitaryApplicationReceiptV1":
		return
	var row := receipt.duplicate(true)
	row["observed_wall_msec"] = Time.get_ticks_msec() - _started_msec
	_battle_private.append(row)
	_battle_capture_payment("owner_private_ack_" + str(row.get("event_kind", "")))
	_battle_mark("owner_private_military_ack")

func _loop_on_combat_cue(cue: Dictionary) -> void:
	super._loop_on_combat_cue(cue)
	if str(cue.get("event_kind", "")) == "military_region_assault" and _battle_receipt.is_empty():
		_battle_cue = cue.duplicate(true)
		_battle_receipt = str(cue.get("presentation_receipt_id", ""))
		_battle_mark("actual_military_attack_cue")

func _battle_withdrawn() -> bool:
	for row in _public_cues:
		if str(row.get("event_kind", "")) == "military_withdrawn" and str(row.get("source_receipt_id", "")) == str(_battle_cue.get("source_receipt_id", "")):
			return true
	return false

func _battle_mark(label: String) -> void:
	_battle_markers.append({"label": label, "wall_msec": Time.get_ticks_msec() - _started_msec, "phase": _loop_phase()})

func _battle_on_draw() -> void:
	if not _battle_collect:
		return
	var now := Time.get_ticks_usec()
	if _battle_last_draw > 0 and _battle_draws.size() < 16000:
		_battle_draws.append({"wall_msec": float(now) / 1000.0 - _started_msec, "draw_gap_ms": float(now - _battle_last_draw) / 1000.0, "process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0})
	_battle_last_draw = now

func _battle_record() -> Dictionary:
	return (_surface.get("_combat_observatory_windows") as Dictionary).get(_battle_receipt, {}) as Dictionary

func _battle_verify_windows() -> void:
	var record := _battle_record()
	var panel := record.get("panel") as Control
	var stage := record.get("attack_stage") as Control
	if not is_instance_valid(panel) or not is_instance_valid(stage):
		_fail("actual military popup is missing")
		return
	for name in ["SelectWindow", "PinWindow", "ExpandWindow", "ExpandWindow", "CloseWindow"]:
		var current_panel := _battle_record().get("panel") as Control
		var button := current_panel.find_child(name, true, false) as Button if is_instance_valid(current_panel) else null
		var received := await _battle_pointer(button, "actual_popup_" + name)
		var current := _battle_record()
		_battle_window_ops.append({"control": name, "received": received, "hidden": current.get("hidden"), "expanded": current.get("expanded"), "same_panel": current.get("panel") == panel, "same_stage": current.get("attack_stage") == stage, "finish_count": int(_finish_counts.get(_battle_receipt, 0))})
		if received and name == "ExpandWindow" and bool(current.get("expanded", false)) and _loop_argument("--battle-stills", "false") == "true":
			await _battle_save_still("actual-military-expanded.png")
		if not received:
			_fail("actual popup did not receive " + name)
			return
	if bool(_screen.get("_combat_collapsed")):
		var details := _screen.get("_combat_collapse_button") as Button
		if not await _loop_click(details, "normal_combat_details_expand_for_reopen"):
			_fail("normal combat details could not expand for Reopen")
			return
		await _frames(4)
	var reopen := _surface.get("_observatory_reopen_button") as MenuButton
	var ancestors: Array[Dictionary] = []
	var ancestor: Node = reopen
	while is_instance_valid(ancestor):
		ancestors.append({"path": str(ancestor.get_path()), "visible": (ancestor as CanvasItem).visible if ancestor is CanvasItem else true, "visible_in_tree": (ancestor as CanvasItem).is_visible_in_tree() if ancestor is CanvasItem else true, "rect": _json_safe((ancestor as Control).get_global_rect()) if ancestor is Control else {}})
		ancestor = ancestor.get_parent()
	_input_trace.append({"purpose": "reopen_actual_control_observation", "exists": is_instance_valid(reopen), "disabled": reopen.disabled if is_instance_valid(reopen) else true, "menu_items": reopen.get_popup().item_count if is_instance_valid(reopen) else 0, "ancestors": ancestors})
	if not await _battle_reveal_in_scroll(reopen):
		if _loop_argument("--battle-stills", "false") == "true":
			await _battle_save_still("actual-reopen-unavailable.png")
		_fail("normal combat details could not reveal Reopen")
		return
	if not await _battle_pointer(reopen, "actual_popup_reopen_menu"):
		_fail("actual Reopen menu did not receive pointer")
		return
	var popup := reopen.get_popup()
	var selected := -1
	for index in range(popup.item_count):
		if str(popup.get_item_metadata(index)) == _battle_receipt:
			selected = index
	if selected < 0 or not popup.visible:
		_fail("actual closed receipt is missing from Reopen menu")
		return
	var selection := {"ids": []}
	var on_item := func(item_id: int) -> void: (selection["ids"] as Array).append(item_id)
	popup.id_pressed.connect(on_item)
	await _normal_popup_select_index(popup, selected)
	await _frames(4)
	if is_instance_valid(popup) and popup.id_pressed.is_connected(on_item):
		popup.id_pressed.disconnect(on_item)
	_input_trace.append({"purpose": "actual_reopen_popup_item_selection", "selected_index": selected, "observed_item_ids": selection["ids"], "popup_still_visible": popup.visible})
	var current := _battle_record()
	_battle_window_ops.append({"control": "ReopenMenuItem", "received": not bool(current.get("hidden", true)), "same_panel": current.get("panel") == panel, "same_stage": current.get("attack_stage") == stage, "finish_count": int(_finish_counts.get(_battle_receipt, 0)), "route": "real_popup_keyboard_input"})
	if bool(current.get("hidden", true)) or current.get("panel") != panel or current.get("attack_stage") != stage or int(_finish_counts.get(_battle_receipt, 0)) != 1:
		_fail("Reopen changed completion or failed to restore the same window")
	if _loop_argument("--battle-stills", "false") == "true":
		var expanded := (current.get("panel") as Control).find_child("ExpandWindow", true, false) as Button
		if not bool(current.get("expanded", false)):
			await _battle_pointer(expanded, "actual_popup_expand_after_reopen")
		await _battle_save_still("actual-military-reopened.png")
	await _battle_pointer((current.get("panel") as Control).find_child("CloseWindow", true, false) as Button, "actual_popup_close_before_next_action")

func _battle_reveal_in_scroll(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree():
		return false
	var ancestor := control.get_parent()
	while ancestor != null and not ancestor is ScrollContainer:
		ancestor = ancestor.get_parent()
	if not ancestor is ScrollContainer:
		return true
	var scroll := ancestor as ScrollContainer
	for _gesture in range(32):
		if scroll.get_global_rect().grow(-2).encloses(control.get_global_rect()):
			return true
		var before := scroll.scroll_vertical
		var area := scroll.get_global_rect().intersection(root.get_visible_rect())
		if not area.has_area():
			return false
		var motion := InputEventMouseMotion.new()
		motion.position = area.get_center()
		motion.global_position = motion.position
		Input.parse_input_event(motion)
		await process_frame
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN if control.get_global_rect().position.y > area.position.y else MOUSE_BUTTON_WHEEL_UP
		wheel.position = area.get_center()
		wheel.global_position = wheel.position
		wheel.pressed = true
		Input.parse_input_event(wheel)
		await _frames(2)
		_input_trace.append({"purpose": "normal_combat_details_scroll_to_reopen", "route": "actual_mouse_wheel", "before": before, "after": scroll.scroll_vertical})
		if scroll.scroll_vertical == before:
			_input_trace.append({"purpose": "normal_combat_details_scroll_no_change", "rect": _json_safe(control.get_global_rect()), "scroll_rect": _json_safe(scroll.get_global_rect()), "scroll_max": scroll.get_v_scroll_bar().max_value, "scroll_page": scroll.get_v_scroll_bar().page, "hover": str(root.gui_get_hovered_control().get_path()) if is_instance_valid(root.gui_get_hovered_control()) else ""})
			return false
	return false

func _battle_pointer(control: Control, purpose: String) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or (control is BaseButton and (control as BaseButton).disabled):
		_input_trace.append({"purpose": purpose, "guard": "missing_hidden_or_disabled", "control_exists": is_instance_valid(control), "visible": control.is_visible_in_tree() if is_instance_valid(control) else false})
		return false
	var vp := control.get_viewport()
	var rect := control.get_global_rect()
	var event_rect := rect
	var owning_window := vp as Window
	var embedded := is_instance_valid(owning_window) and owning_window != root and owning_window.is_embedded()
	if embedded:
		event_rect.position += Vector2(owning_window.position)
	if not vp.get_visible_rect().encloses(rect) or (embedded and not root.get_visible_rect().encloses(event_rect)):
		_input_trace.append({"purpose": purpose, "guard": "outside_viewport", "rect": _json_safe(rect), "event_rect": _json_safe(event_rect), "viewport_rect": _json_safe(vp.get_visible_rect())})
		return false
	var observed := {"down": 0, "up": 0, "pressed": 0}
	var gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
	var press := func() -> void: observed["pressed"] = int(observed["pressed"]) + 1
	control.gui_input.connect(gui)
	if control is BaseButton:
		(control as BaseButton).pressed.connect(press)
	var motion := InputEventMouseMotion.new()
	motion.position = event_rect.get_center()
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await process_frame
	var hover := vp.gui_get_hovered_control()
	if is_instance_valid(hover) and (hover == control or control.is_ancestor_of(hover)):
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = event_rect.get_center()
			event.global_position = event.position
			event.button_index = MOUSE_BUTTON_LEFT
			event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
			event.pressed = pressed
			Input.parse_input_event(event)
			await process_frame
	await _frames(2)
	if is_instance_valid(control):
		control.gui_input.disconnect(gui)
		if control is BaseButton:
			(control as BaseButton).pressed.disconnect(press)
	var menu_open := control is MenuButton and (control as MenuButton).get_popup().visible
	var ok := int(observed["down"]) == 1 and ((int(observed["up"]) == 1 and int(observed["pressed"]) == 1) or menu_open)
	_input_trace.append({"purpose": purpose, "record": {"popped_out": _battle_record().get("popped_out"), "expanded": _battle_record().get("expanded"), "hidden": _battle_record().get("hidden")}, "route": "root_input_with_embedded_window_offset", "observed": observed, "ok": ok, "menu_open": menu_open, "root_mouse_release_sent": true, "path": str(control.get_path()) if is_instance_valid(control) else "retired", "rect": _json_safe(rect), "event_rect": _json_safe(event_rect), "viewport": str(vp.get_path()), "viewport_rect": _json_safe(vp.get_visible_rect()), "hovered": str(hover.get_path()) if is_instance_valid(hover) else ""})
	if not ok and _loop_argument("--battle-stills", "false") == "true":
		await _battle_save_still("failed-popup-input.png")
	return ok

func _battle_save_still(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image != null and not image.is_empty() and image.save_png(_capture_root + "/" + filename) == OK:
		_battle_stills += 1

func _battle_popup_key(popup: PopupMenu, key: int) -> void:
	await _normal_popup_key(popup, key)

func _battle_verify_recovery() -> void:
	_battle_mark("before_post_battle_operation")
	var commodity := _visible_button("CommodityHandTabButton")
	if not await _loop_click(commodity, "post_battle_commodity_tab"):
		_fail("commodity hand tab failed after battle")
		return
	var general := _visible_button("GeneralHandTabButton")
	if not await _loop_click(general, "post_battle_general_tab"):
		_fail("general hand tab failed after battle")
		return
	var start := _loop_receipts.size()
	if not await _loop_try_play(_loop_batch()):
		_fail("no normal legal next card after battle")
		return
	var accepted := false
	for index in range(start, _loop_receipts.size()):
		var receipt := _loop_receipts[index] as Dictionary
		if str(receipt.get("intent_kind", "")) == "card.queue" and bool(receipt.get("accepted", false)):
			accepted = true
	if not accepted:
		_fail("next legal card did not obtain its authority receipt")
	_battle_mark("post_battle_card_accepted" if accepted else "post_battle_card_failed")

func _finish() -> void:
	if _finished:
		return
	if RenderingServer.frame_post_draw.is_connected(_battle_on_draw):
		RenderingServer.frame_post_draw.disconnect(_battle_on_draw)
	_battle_collect = false
	var telemetry := {"schema": "V076CurrentNaturalMilitaryWindowSliceV1", "status": "PASS" if _failures.is_empty() and _loop_status == "PASS" else "FAIL", "main_scene": MAIN_SCENE, "normal_ui_configuration": _normal_configuration, "viewport": str(root.size), "whole_loop_acceptance": false, "human_green": false, "visual_acceptance": false, "frame_readback_count": _battle_stills, "per_frame_diagnostic_snapshot_count": 0, "direct_gameplay_command_count": 0, "private_military_receipts": _battle_private, "actual_military_cue": _battle_cue, "withdrawn": _battle_withdrawn(), "finish_count": int(_finish_counts.get(_battle_receipt, 0)), "window_operations": _battle_window_ops, "markers": _battle_markers, "draw_frames": _battle_draws, "failures": _failures}
	if is_instance_valid(_screen) and _screen.has_method("combat_ui_performance_snapshot"):
		telemetry["ui_totals_at_finish"] = _screen.call("combat_ui_performance_snapshot")
	if is_instance_valid(_flow) and _flow.has_method("combat_frame_performance_snapshot"):
		telemetry["flow_totals_at_finish"] = _flow.call("combat_frame_performance_snapshot")
		var input_owner := _flow.get("_v076_private_direct_action_owner") as Node
		if is_instance_valid(input_owner) and input_owner.has_method("private_completion_stage_performance_snapshot"):
			telemetry["private_completion_stages_at_finish"] = input_owner.call("private_completion_stage_performance_snapshot")
	if is_instance_valid(_runtime) and _runtime.has_method("v076_consume_stage_performance_snapshot"):
		telemetry["runtime_consume_stages_at_finish"] = _runtime.call("v076_consume_stage_performance_snapshot")
	if is_instance_valid(_runtime) and _runtime.has_method("combat_projection_performance_snapshot"):
		telemetry["runtime_full_scalar_timings_at_finish"] = _runtime.call("combat_projection_performance_snapshot")
	telemetry["actual_payment_verification"] = _battle_payment_verification
	telemetry["bounded_authority_payment_reads"] = _battle_payment_reads
	telemetry["controlled_experiment_arm"] = OS.get_environment("V076_REPORT_REUSE_ARM")
	if is_instance_valid(_runtime):
		var owner_script: Script = _runtime.get_script() as Script
		var owner_source: String = owner_script.source_code
		var declared: String = str(owner_script.get_script_constant_map().get("_V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST", ""))
		var normalized: String = owner_source.replace('const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := "%s"' % declared, 'const _V076_UNUSED_FACILITY_REFRESH_SOURCE_DIGEST := ""')
		telemetry["loaded_runtime_qualification"] = {"path": owner_script.resource_path, "source_sha256": owner_source.sha256_text().to_upper(), "source_bytes": owner_source.to_utf8_buffer().size(), "declared_digest": declared, "loaded_normalized_digest": normalized.sha256_text().to_upper(), "digest_clause_passes": normalized.sha256_text().to_upper() == declared, "live_guard_result_at_finish": bool(_runtime.call("_v076_can_omit_unused_facility_refresh")), "read_after_draw_collection_stopped": true}
		telemetry["authority_state_at_finish"] = {"public_batch": _runtime.get("_facility_state"), "bridge": _runtime.get("_facility_damage_bridge_state"), "processed_damage": _runtime.get("_processed_facility_damage_intents"), "commit_witness": _runtime.get("_facility_effect_commit_witness"), "duplicate_commit_count": _runtime.get("_facility_effect_duplicate_commit_count"), "identity_collision_count": _runtime.get("_facility_effect_identity_collision_count"), "public_receipts": _loop_receipts}
	var public_program: Script = load("res://scripts/v075/runtime/v075_public_action_batch_core.gd") as Script
	telemetry["loaded_core_sha256"] = public_program.source_code.sha256_text().to_upper()
	for method: Dictionary in public_program.get_script_method_list():
		if str(method.get("name", "")) == "facility_report_reuse_performance_snapshot":
			telemetry["same_call_report_counters"] = public_program.call("facility_report_reuse_performance_snapshot")
	if not _capture_root.is_empty():
		_write_json_evidence(_capture_root + "/military-window-slice.json", telemetry)
	print("V076_CURRENT_MILITARY_WINDOW_SLICE|status=%s|military=%d|finish=%d|withdrawn=%s|draw_frames=%d|pixels=%d|errors=%s" % [telemetry["status"], int(_loop_roles.get("military", 0)), int(_finish_counts.get(_battle_receipt, 0)), str(_battle_withdrawn()), _battle_draws.size(), _battle_stills, JSON.stringify(_failures)])
	await super._finish()

# Authority observation only. No reserve/consume/release call or payment-state write.
func _battle_capture_payment(label: String) -> void:
	if OS.get_environment("V076_VERIFY_MILITARY_PAYMENT") != "1" or not is_instance_valid(_runtime) or _battle_payment_reads.size() >= 8:
		return
	var state: Dictionary = _runtime.get("_asset_state") as Dictionary
	var player: Dictionary = (state.get("players", {}) as Dictionary).get("player.local", {}) as Dictionary
	var witness: Dictionary = _runtime.get("_v076_last_asset_consequence_witness") as Dictionary
	var reservations: Dictionary = _runtime.get("_v076_production_asset_reservations") as Dictionary
	var owned: Dictionary = {}
	for id: Variant in reservations:
		var entry: Dictionary = reservations.get(id, {}) as Dictionary
		if str((entry.get("reservation_receipt", {}) as Dictionary).get("owner_player_id", "")) == "player.local":
			owned[str(id)] = entry.duplicate(true)
	var settlement_id: String = str(witness.get("settlement_receipt_id", ""))
	var journal: Array = []
	if not settlement_id.is_empty():
		for receipt: Variant in state.get("receipts", []) as Array:
			if receipt is Dictionary and str((receipt as Dictionary).get("receipt_id", "")) == settlement_id:
				journal.append((receipt as Dictionary).duplicate(true))
	_battle_payment_reads.append({"label": label, "wall_msec": Time.get_ticks_msec() - _started_msec, "actor_id": "player.local", "authority_source": "RuntimeOwner._asset_state.players.player.local", "asset_revision": state.get("revision"), "quantities": (player.get("assets", {}) as Dictionary).duplicate(true), "reserved_totals": (player.get("reserved_totals", {}) as Dictionary).duplicate(true), "production_reservations": owned, "last_asset_consequence_witness": witness.duplicate(true), "matching_settlement_journal": journal, "observation_only": true})

func _battle_verify_actual_payment() -> void:
	var errors: Array[String] = []
	var before: Dictionary = {}
	var after: Dictionary = {}
	for row: Dictionary in _battle_payment_reads:
		if str(row.get("label", "")) == "before_military_confirm":
			before = row
		if str(row.get("label", "")) == "after_withdrawal_and_recovery":
			after = row
	var witness: Dictionary = after.get("last_asset_consequence_witness", {}) as Dictionary
	var reservation_id: String = str(witness.get("reservation_id", ""))
	var settled: Dictionary = (after.get("production_reservations", {}) as Dictionary).get(reservation_id, {}) as Dictionary
	var reserve_receipt: Dictionary = settled.get("reservation_receipt", {}) as Dictionary
	var debit_receipt: Dictionary = settled.get("settlement_receipt", {}) as Dictionary
	var journal: Array = after.get("matching_settlement_journal", []) as Array
	var cost: Dictionary = witness.get("reserved_asset_cost_by_color", {}) as Dictionary
	var before_assets: Dictionary = before.get("quantities", {}) as Dictionary
	var after_assets: Dictionary = after.get("quantities", {}) as Dictionary
	if before.is_empty() or after.is_empty():
		errors.append("before/after authority reads missing")
	if str(witness.get("schema", "")) != "V076AssetConsequenceAuthorityWitnessV1" or str(witness.get("owner_player_id", "")) != "player.local" or str(witness.get("action", "")) != "commit" or str(witness.get("outcome", "")) != "consumed":
		errors.append("actual local authority debit witness missing")
	if int(before_assets.get("life", -1)) != 3 or int(after_assets.get("life", -1)) != 1 or int(cost.get("life", -1)) != 2:
		errors.append("actual life3->life1 with sealed life2 cost was not observed")
	for color: String in ["life", "energy", "industry", "technology", "commerce", "shipping"]:
		if int(before_assets.get(color, -1)) - int(after_assets.get(color, -1)) != int(cost.get(color, -1)):
			errors.append("unexpected authority balance delta: " + color)
	if witness.get("asset_quantities_before", {}) != before_assets or witness.get("asset_quantities_after", {}) != after_assets or int(witness.get("asset_debit_count", -1)) != 1:
		errors.append("independent balance reads disagree with the single-debit witness")
	if str(settled.get("outcome", "")) != "consumed" or not bool(debit_receipt.get("accepted", false)) or str(debit_receipt.get("operation_id", "")) != "commit_private_direct_action_assets" or str(debit_receipt.get("outcome_id", "")) != "assets_debited":
		errors.append("accepted actual consumed reservation/debit receipt missing")
	if str(reserve_receipt.get("receipt_fingerprint", "")) != str(witness.get("reservation_receipt_fingerprint", "")) or str(debit_receipt.get("receipt_fingerprint", "")) != str(witness.get("settlement_receipt_fingerprint", "")) or str(debit_receipt.get("receipt_id", "")) != str(witness.get("settlement_receipt_id", "")):
		errors.append("payment receipt/witness identity binding mismatch")
	if journal.size() != 1 or (not journal.is_empty() and journal[0] != debit_receipt):
		errors.append("authority asset journal does not contain exactly this one debit receipt")
	if not bool(witness.get("consequence_bound", false)) or not _battle_withdrawn() or int(_finish_counts.get(_battle_receipt, 0)) != 1:
		errors.append("actual debit not bound to this completed battle")
	_battle_payment_verification = {"status": "PASS" if errors.is_empty() else "FAIL", "natural_gameplay": true, "direct_payment_mutations": 0, "actual_before_quantities": before_assets, "actual_after_quantities": after_assets, "actual_cost_by_color": cost, "reservation_id": reservation_id, "reservation_receipt": reserve_receipt, "debit_receipt": debit_receipt, "authority_witness": witness, "matching_journal_count": journal.size(), "errors": errors, "scope": "one real local military mission on restored production source; not all payment/rollback/privacy cases"}
	for error: String in errors:
		_fail("actual payment: " + error)
