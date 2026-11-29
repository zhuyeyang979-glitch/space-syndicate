extends "res://tests/v076_natural_first_chapter_capture.gd"

# E-only draft: root must MCP-write/readback and use the guarded entry to run.
# Candidate holds below affect harness retry bookkeeping only, never game state.
const SecondBatchCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const SECOND_ID := "chapter.02.normal_paid_facility"
const SECOND_EVIDENCE := "PRODUCTION_MAIN_SECOND_CHAPTER_NORMAL_POINTER_AUTOMATION"

var _second_purchase: Dictionary = {}
var _second_color := ""
var _second_card_id := ""
var _second_draw_batch := -1
var _second_hand_visible_batch := -1
var _second_lifecycle: Array[Dictionary] = []
var _second_policy_holds: Dictionary = {}
var _second_decisions: Array[Dictionary] = []
var _second_completion: Dictionary = {}
var _second_resolution_evidence: Dictionary = {}
var _second_paid_changes: Dictionary = {}
var _second_reloaded_progress: Dictionary = {}
var _second_batches := 0


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + clampi(int(_loop_argument("--loop-wall-seconds", "600")), 120, 600) * 1000
	_loop_phase_budget_ms = clampi(int(_loop_argument("--loop-phase-seconds", "90")), 30, 120) * 1000
	_loop_mode = "one_batch"
	_loop_strategy = "economy"
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	var window := _loop_argument("--loop-window", "1600x960")
	if window == "1280x800":
		_chapter_visual_size = Vector2i(1280, 800)
	elif window != "1600x960":
		_fail("second chapter supports only 1280x800 or 1600x960")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("explicit guarded E evidence output is required")
		_capture_root = ""
		await _finish()
		return
	if DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("headed fresh evidence directory is required")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("E evidence directory cannot be created")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main cannot load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu():
		await _finish()
		return
	_chapter_baseline_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var firsts := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(bool(ChapterProgress.validation_report(_chapter_baseline_progress).get("valid", false)) and firsts.has(FIRST_ID) and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1, "second starts only after the actual E profile restored a valid existing first completion") or not _chapter_check_saved_progress("second_prerequisite_actual_disk_load"):
		await _finish()
		return
	if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready"):
		_fail("production owner-private card lifecycle signal is absent")
		await _finish()
		return
	_flow.connect("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle)
	if not await _chapter_start_selected() or not await _chapter_drive_goal(1):
		await _finish()
		return
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var completed := _chapter_first_progress.get("completed_by_chapter", {}) as Dictionary
	var expected_revision := int(_chapter_baseline_progress.get("revision", -1)) + (0 if firsts.has(SECOND_ID) else 1)
	if not _chapter_expect(completed.has(SECOND_ID) and completed.get(FIRST_ID) == firsts.get(FIRST_ID) and int(_chapter_first_progress.get("revision", -2)) == expected_revision, "real second completion preserves exact first result and adds its revision only once") or not _chapter_check_saved_progress("second_real_goal_saved"):
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("chapters", "completed_selector_reloaded"):
		await _finish()
		return
	_second_reloaded_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(_second_reloaded_progress == _chapter_first_progress and (_second_reloaded_progress.get("completed_by_chapter", {}) as Dictionary).has(SECOND_ID), "fresh formal Main reads back the real second completion"):
		await _finish()
		return
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var row := _chapter_find_row(selector.call("public_view_snapshot") as Dictionary)
	if not _chapter_expect(bool(row.get("completed", false)) and bool(row.get("unlocked", false)), "restored second is visibly completed and replayable"):
		await _finish()
		return
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_second_selector_close_to_free_root"):
		_fail("normal selector close did not restore the free menu")
		await _finish()
		return
	await _frames(4)
	var lobby := _chapter_visible_lobby()
	var free_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	_chapter_expect(free_run != null and _loop_control_live(free_run) and not free_run.disabled and _loop_phase() == "idle", "free New Run remains independent after second completion and disk reload")
	if _failures.is_empty():
		_chapter_status = "PASS"
	await _finish()


func _chapter_find_row(view: Dictionary) -> Dictionary:
	return _second_row(view, SECOND_ID)


func _second_row(view: Dictionary, id: String) -> Dictionary:
	for value in ((view.get("projection", {}) as Dictionary).get("chapters", []) as Array):
		if value is Dictionary and str((value as Dictionary).get("chapter_id", "")) == id:
			return (value as Dictionary).duplicate(true)
	return {}


func _chapter_check_selector(stage: String) -> bool:
	var selector := _chapter_coordinator.call("selection_panel") as Control
	if not _chapter_expect(root.size == _chapter_visual_size and root.content_scale_size == _chapter_visual_size and selector != null and selector.is_visible_in_tree(), "normal formal selector uses the requested active viewport"):
		return false
	var view: Dictionary = selector.call("public_view_snapshot")
	var first := _second_row(view, FIRST_ID)
	var second := _chapter_find_row(view)
	if not _chapter_expect(bool(first.get("completed", false)) and bool(first.get("unlocked", false)) and bool(second.get("unlocked", false)) and not (second.get("initial_setup_lines", []) as Array).is_empty(), "actual saved first completion unlocks the declared second chapter without injected progress"):
		return false
	_chapter_record(stage)
	return true


func _chapter_start_selected() -> bool:
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var start := selector.call("get_chapter_start_button", SECOND_ID) as Button
	var locale := TranslationServer.get_locale()
	var practice := selector.call("get_chapter_variant_start_button", SECOND_ID, "warehouse_pressure_v1") as Button
	if not _chapter_expect(is_instance_valid(practice) and not practice.disabled, "unlocked lesson offers optional warehouse practice"):
		return false
	var practice_title := practice.text
	var practice_details := practice.tooltip_text
	if locale.begins_with("en") and not _chapter_expect(practice_title.contains("Warehouse") and practice_details.contains("does not count toward chapter completion"), "English practice states its purpose and progress policy"):
		return false
	if locale.begins_with("zh") and not _chapter_expect(practice_title.contains("仓储") and practice_details.contains("不记录章节完成"), "Chinese practice states its purpose and progress policy"):
		return false
	var receipt_start := _loop_receipts.size()
	if start == null or not await _loop_click(start, "normal_second_chapter_start") or not await _loop_wait_receipt(receipt_start, "new_game.start"):
		_fail("normal second start did not receive an accepted production start receipt")
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline:
		if str(_chapter_snapshot().get("status", "")) == "playing" and _loop_phase() == "submission":
			break
		await process_frame
	if not _chapter_expect(str(_chapter_snapshot().get("active_chapter_id", "")) == SECOND_ID and str(_chapter_snapshot().get("status", "")) == "playing" and _loop_phase() == "submission", "normal second chapter enters production submission"):
		return false
	var coach := _visible_button("CoachSkipAll")
	var guide_body := ""
	if coach != null:
		var body := _screen.find_child("CoachBody", true, false) as Label
		if not _chapter_expect(is_instance_valid(body) and body.is_visible_in_tree(), "opening guide has a visible instruction"):
			return false
		guide_body = body.text
		if locale.begins_with("en") and not _chapter_expect(guide_body.contains("same product") and guide_body.contains("facility you bought"), "English guide teaches the paid facility objective"):
			return false
		if locale.begins_with("zh") and not _chapter_expect(guide_body.contains("同一商品") and guide_body.contains("付费建造"), "Chinese guide teaches the paid facility objective"):
			return false
	_write_json_evidence(_capture_root.path_join("chapter-opening-guide.json"), {
		"locale": locale, "practice_title": practice_title, "practice_details": practice_details,
		"guide_visible": coach != null, "guide_body": guide_body,
	})
	if coach != null and not await _loop_click(coach, "normal_second_optional_coach_skip"):
		_fail("legacy coach prevents the second normal path")
		return false
	await _frames(3)
	if not await _loop_set_speed("PauseButton", 0):
		_fail("normal Pause cannot preserve second genesis")
		return false
	var assets := _chapter_local_assets()
	if not _chapter_expect(bool(assets.get("valid", false)) and int(assets.get("sum", -1)) == 0 and _loop_owned_facilities().is_empty() and _chapter_occupied_slots() == 0, "second genesis has zero assets and empty facilities without a grant"):
		return false
	var objective := _chapter_snapshot().get("objective", {}) as Dictionary
	if not _chapter_expect(not bool(objective.get("completed", true)) and int(objective.get("committed_action_count", -1)) == 0, "second objective starts empty despite the already saved first goal"):
		return false
	_chapter_play_start = _loop_plays.size()
	_chapter_resolution_start = _loop_resolutions.size()
	_chapter_record("second_genesis")
	await _chapter_capture_still("second_genesis")
	return true


func _second_restore_policy() -> void:
	for key in _second_policy_holds:
		_loop_attempts[key] = int(_second_policy_holds[key])
	_second_policy_holds.clear()


func _second_hold_other_keys(keys: Array[String], selected: String) -> void:
	for key in keys:
		if key != selected:
			_second_policy_holds[key] = int(_loop_attempts.get(key, 0))
			_loop_attempts[key] = 2


func _loop_try_purchase(batch: int) -> bool:
	_second_restore_policy()
	if not _second_purchase.is_empty():
		return false
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if rail == null:
		return false
	var selected: Dictionary = {}
	var best_score := -1
	var keys: Array[String] = []
	var alternatives: Array[Dictionary] = []
	for control in rail.get_children():
		if not control is Control or not control.has_method("payload"):
			continue
		var payload: Dictionary = control.call("payload")
		var key := "%d:%s" % [batch, str(payload.get("instance_id", ""))]
		keys.append(key)
		var id := str(payload.get("card_definition_id", payload.get("definition_id", "")))
		var definition := LoopRegistry.definition(id)
		var valid := str(definition.get("origin_class", "")) == "standard" and str(definition.get("card_type", "")) in ["factory", "market", "warehouse"] and int(definition.get("level", -1)) == 1 and int(definition.get("primary_asset_cost", -1)) == 1
		var color := str(definition.get("primary_color", ""))
		var score := _second_support_score(color)
		alternatives.append({"track_id": payload.get("instance_id"), "definition_id": id, "paid_rank1_facility": valid, "claimable": payload.get("claimable", false), "primary_color": color, "support_score": score, "cash_price": _public_offer_cash_price(payload)})
		if valid and _loop_control_live(control as Control) and bool(payload.get("claimable", false)) and int(_loop_attempts.get(key, 0)) < 2 and score > best_score:
			selected = {"key": key, "color": color}
			best_score = score
	_second_decisions.append({"batch": batch, "decision": "early_single_paid_purchase", "alternatives": alternatives, "selected_key": selected.get("key", ""), "policy": "buy one paid rank1 facility; prefer visible same-color Starter support; hold every later purchase to avoid deck dilution"})
	if selected.is_empty():
		return false
	_second_hold_other_keys(keys, str(selected["key"]))
	var purchase_start := _loop_purchases.size()
	var attempted := await super._loop_try_purchase(batch)
	_second_restore_policy()
	if _loop_purchases.size() > purchase_start:
		_second_purchase = _loop_purchases.back().duplicate(true)
		_second_color = str(selected["color"])
		var evidence := _second_purchase.get("source_transition_evidence", {}) as Dictionary
		var ids := evidence.get("actual_new_destination_instance_ids", []) as Array
		if not _chapter_expect(_loop_purchases.size() == 1 and bool(evidence.get("verified", false)) and str(evidence.get("destination_zone", "")) == "personal_discard" and ids.size() == 1, "exactly one normal pointer purchase commits a new owned instance to personal discard"):
			return false
		_second_card_id = str(ids[0])
		_chapter_record("second_paid_card_bought_to_personal_discard")
	return attempted


func _second_support_score(color: String) -> int:
	var score := 0
	for owned in _loop_owned_facilities():
		if str(owned.get("industry_id", "")) == color:
			score += 100 if str(owned.get("facility_type", "")) == "factory" else 25
	var hand := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for value in hand.get("hand", []) as Array:
		var card := value as Dictionary
		var definition := LoopRegistry.definition(str(card.get("definition_id", "")))
		if str(definition.get("origin_class", "")) == "starter_bootstrap" and str(definition.get("primary_color", "")) == color and not _loop_card_options(str(card.get("instance_id", "")), "facility").is_empty():
			score += 50 if str(definition.get("card_type", "")) == "factory" else 10
	return score


func _loop_try_play(batch: int) -> bool:
	_second_restore_policy()
	var general := _visible_button("GeneralHandTabButton")
	if general != null and not general.button_pressed and not await _loop_click(general, "normal_second_general_hand"):
		return false
	var rail := _screen.find_child("HandRail", true, false) as Control
	if rail == null:
		return false
	var selected := ""
	var best_score := -1
	var keys: Array[String] = []
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	for control in rail.get_children():
		if not control is Control or not control.has_method("payload"):
			continue
		var payload: Dictionary = control.call("payload")
		var id := str(payload.get("instance_id", ""))
		var key := "play:%d:%s" % [batch, id]
		keys.append(key)
		if not _loop_control_live(control as Control) or int(_loop_attempts.get(key, 0)) >= 2:
			continue
		var definition := LoopRegistry.definition(str(payload.get("definition_id", "")))
		if str(definition.get("card_type", "")) not in ["factory", "market", "warehouse"]:
			continue
		var options := _loop_card_options(id, "facility")
		var has_build := false
		for option in options:
			if str(option.get("facility_action_mode", "")) == "BUILD_NEW":
				has_build = true
		var affordability := (snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary).get(id, {}) as Dictionary
		if options.is_empty() or not bool(affordability.get("accepted", false)):
			continue
		var score := -1
		if id == _second_card_id and has_build and batch > int(_second_purchase.get("batch", 0)):
			score = 1000
		elif str(definition.get("origin_class", "")) == "starter_bootstrap" and int(definition.get("primary_asset_cost", -1)) == 0:
			score = 100 if str(definition.get("primary_color", "")) == _second_color else 1
			if str(definition.get("card_type", "")) == "factory":
				score += 30
		if score > best_score:
			best_score = score
			selected = key
	if selected.is_empty():
		return false
	_second_hold_other_keys(keys, selected)
	var before := _loop_plays.size()
	var actual_before := {"assets": _chapter_local_assets(), "owned_facilities": _loop_owned_facilities()}
	var attempted := await super._loop_try_play(batch)
	_second_restore_policy()
	if _loop_plays.size() > before:
		var play: Dictionary = _loop_plays.back()
		if str(play.get("card_instance_id", "")) == _second_card_id:
			_second_paid_changes = {"batch": batch, "actual_before_confirm": actual_before, "actual_after_reservation_assets": _chapter_local_assets()}
			_chapter_expect(int(play.get("actual_primary_asset_cost", -1)) == 1 and str((play.get("target", {}) as Dictionary).get("facility_action_mode", "")) == "BUILD_NEW", "sole purchased paid card queues the actual required one-asset BUILD_NEW mode")
		_second_decisions.append({"batch": batch, "decision": "real_facility_confirmed", "card_id": play.get("card_instance_id"), "definition_id": play.get("definition_id"), "primary_color": play.get("actual_primary_color"), "primary_asset_cost": play.get("actual_primary_asset_cost"), "target": play.get("target"), "goal_card": str(play.get("card_instance_id", "")) == _second_card_id, "assets_after_reservation": _chapter_local_assets(), "policy": "paid goal when affordable; same-color Starter first; other legal Starter clears retained hand for later DBG draws"})
	return attempted


func _loop_choose_facility(options: Array[Dictionary]) -> Dictionary:
	if not _second_card_id.is_empty() and not options.is_empty() and str(options[0].get("card_instance_id", "")) == _second_card_id:
		var builds: Array[Dictionary] = []
		for option in options:
			if str(option.get("facility_action_mode", "")) == "BUILD_NEW":
				builds.append(option)
		return super._loop_choose_facility(builds)
	return super._loop_choose_facility(options)

func _second_on_lifecycle(receipt: Dictionary) -> void:
	var kind := str(receipt.get("event_kind", ""))
	if kind not in ["CARD_ACQUIRE", "CARD_DRAW"] or not bool(receipt.get("current_player_authorized", false)):
		return
	var cards: Array = receipt.get("drawn_card_projections", []) as Array if kind == "CARD_DRAW" else [receipt.get("card_projection", {})]
	for index in range(cards.size()):
		if not cards[index] is Dictionary:
			continue
		var card := cards[index] as Dictionary
		var compact: Dictionary = {"observed_batch": _loop_batch(), "wall_msec": Time.get_ticks_msec() - _started_msec, "actual_card_projection_ordinal": index, "card_instance_id": card.get("instance_id"), "card_definition_id": card.get("definition_id", card.get("card_definition_id"))}
		for key in ["schema", "event_kind", "accepted", "owner_player_id", "batch_id", "source_zone", "target_zone", "source_track_instance_id", "source_authority_receipt_id", "source_receipt_id", "source_receipt_fingerprint", "receipt_id", "receipt_fingerprint", "refill_count", "reshuffle_count", "drawn_card_count"]:
			compact[key] = receipt.get(key)
		_second_lifecycle.append(compact)
		if kind == "CARD_DRAW" and str(compact.get("card_instance_id", "")) == _second_card_id and _second_draw_batch < 0:
			_second_draw_batch = int(compact.get("observed_batch", -1))


func _second_observe_draw() -> void:
	if _second_card_id.is_empty() or _second_hand_visible_batch >= 0:
		return
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for value in facts.get("hand", []) as Array:
		if str((value as Dictionary).get("instance_id", "")) == _second_card_id:
			_second_hand_visible_batch = _loop_batch()
			_chapter_expect(_second_draw_batch > int(_second_purchase.get("batch", -1)) and _second_hand_visible_batch >= _second_draw_batch, "purchased discard instance has an earlier real draw receipt and is available in a later submission")
			_chapter_record("second_purchased_instance_actually_in_later_hand")
			return


func _chapter_drive_goal(_attempt: int) -> bool:
	var maximum := clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12)
	while Time.get_ticks_msec() < _deadline_msec and _second_batches < maximum and _failures.is_empty():
		if _loop_phase() != "submission" and not await _loop_wait_for_submission():
			return false
		if _loop_phase() != "submission" or not await _loop_set_speed("PauseButton", 0):
			_fail("second stopped before a paused legal submission")
			return false
		var batch := _loop_batch()
		_second_observe_draw()
		for gesture in range(2):
			if not await _loop_try_purchase(batch) or not _second_purchase.is_empty():
				break
		var plays_before := _loop_plays.size()
		for gesture in range(5):
			if not await _loop_try_play(batch):
				break
		if not _chapter_expect(_loop_plays.size() > plays_before, "every resolved second batch contains an actual accepted human card action"):
			return false
		var before_lock := _chapter_snapshot()
		if not _chapter_expect(not bool((before_lock.get("objective", {}) as Dictionary).get("completed", true)) and (before_lock.get("progress", {}) as Dictionary) == _chapter_baseline_progress, "purchase, draw, reservation and queue alone cannot complete or save the second"):
			return false
		_chapter_record("second_nonempty_submission_before_full_batch")
		var lock := _visible_button("LockButton")
		var receipt_start := _loop_receipts.size()
		if lock == null or not await _loop_click(lock, "normal_second_nonempty_submission_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock") or not await _loop_set_speed("PauseButton", 1) or not await _loop_wait_batch_resolved(batch):
			_fail("normal second Lock/resume/full resolution failed")
			return false
		_second_batches += 1
		_chapter_record("second_full_batch_resolved")
		if str(_chapter_snapshot().get("status", "")) == "completed":
			break
		if str(_chapter_snapshot().get("status", "")) == "failed":
			_fail("actual second chapter failed after resolution")
			return false
	var result := _chapter_snapshot()
	var objective := result.get("objective", {}) as Dictionary
	_second_completion = (objective.get("completion", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(str(result.get("status", "")) == "completed" and bool(objective.get("completed", false)), "real second paid goal completes within 12 nonempty batches and 600 seconds"):
		return false
	var proofs := _second_completion.get("acquisition_proofs", []) as Array
	var paid := _second_completion.get("paid_action_evidence", []) as Array
	if not _chapter_expect(_loop_purchases.size() == 1 and _second_draw_batch > int(_second_purchase.get("batch", -1)) and proofs.size() >= 1 and paid.size() == proofs.size(), "goal includes a real sole purchase, a later owned hand draw and paired production payment proofs"):
		return false
	var matched := false
	for index in range(proofs.size()):
		var proof := proofs[index] as Dictionary
		var evidence := paid[index] as Dictionary
		if str(proof.get("card_instance_id", "")) == _second_card_id and str(proof.get("source_track_instance_id", "")) == str(_second_purchase.get("source_instance_id", "")) and str(evidence.get("card_instance_id", "")) == _second_card_id and bool(evidence.get("asset_reservation_consumed", false)) and int((evidence.get("reserved_assets", {}) as Dictionary).get(_second_color, -1)) == 1:
			matched = true
	var draw_receipt_found := false
	for receipt in _second_lifecycle:
		if str(receipt.get("card_instance_id", "")) == _second_card_id and str(receipt.get("event_kind", "")) == "CARD_DRAW" and str(receipt.get("schema", "")) == "V076OwnerPrivateCardLifecyclePresentationReceiptV1" and bool(receipt.get("accepted", false)) and str(receipt.get("owner_player_id", "")) == str(_runtime.call("local_player_id")) and str(receipt.get("source_zone", "")) == "draw_pile" and str(receipt.get("target_zone", "")) == "hand" and int(receipt.get("observed_batch", -1)) == _second_draw_batch:
			draw_receipt_found = true
	if not _chapter_expect(matched and draw_receipt_found and _second_hand_visible_batch >= _second_draw_batch and _loop_batch() >= _second_hand_visible_batch and _second_paid_owned_receipt(), "matching track-owned-card, actual CARD_DRAW, paid asset consumption and owned slot back the goal"):
		return false
	if not _chapter_expect(str(_second_completion.get("completion_boundary", "")) == "full_public_batch_resolved" and str(_second_completion.get("completion_scope", "")) == "chapter_only" and not bool(_second_completion.get("world_state_written", true)) and not bool(_second_completion.get("match_victory_rules_changed", true)), "second completes only at full public batch without changing world or match victory"):
		return false
	_chapter_attempts.append({"attempt": 1, "chapter_id": SECOND_ID, "batches": _second_batches, "bought_batch": _second_purchase.get("batch"), "actual_hand_draw_batch": _second_draw_batch, "actual_hand_visible_submission_batch": _second_hand_visible_batch, "owned_card_instance_id": _second_card_id, "primary_color": _second_color, "completion": _second_completion})
	await _chapter_capture_still("second_completed")
	return true


func _second_paid_owned_receipt() -> bool:
	var state := _runtime.get("_facility_state") as Dictionary
	if not bool(SecondBatchCore.validation_report(state).get("valid", false)) or str(state.get("status", "")) != "resolved" or str(state.get("batch_id", "")) != str(_second_completion.get("completed_batch_id", "")):
		return false
	var queue := state.get("authority_queue", []) as Array
	var receipts := state.get("resolution_receipts", []) as Array
	if queue.size() != receipts.size():
		return false
	for index in range(queue.size()):
		var action := (queue[index] as Dictionary).get("action", {}) as Dictionary
		var receipt := receipts[index] as Dictionary
		if str(action.get("source_card_instance_id", "")) != _second_card_id or str(action.get("facility_action_mode", "")) != "BUILD_NEW" or str(action.get("origin_class", "")) != "standard" or str(receipt.get("outcome_id", "")) != "facility_action_resolved" or not bool(receipt.get("facility_created", false)) or not bool(receipt.get("asset_reservation_consumed", false)):
			continue
		if str(action.get("action_id", "")) != str(receipt.get("action_id", "")):
			continue
		# Authority receipt binds the action id; target fields are in that action, not the receipt.
		var accepted_play_found := false
		for play in _loop_plays.slice(_chapter_play_start):
			var target := play.get("target", {}) as Dictionary
			if bool(play.get("accepted", false)) and str(play.get("card_instance_id", "")) == _second_card_id and int(play.get("batch", -1)) == _loop_batch() and int(play.get("actual_primary_asset_cost", -1)) == 1 and str(target.get("facility_action_mode", "")) == "BUILD_NEW" and str(target.get("target_slot_id", "")) == str(action.get("target_slot_id", "")):
				accepted_play_found = true
		var paid_identity_found := false
		for value in _second_completion.get("paid_action_evidence", []) as Array:
			var paid := value as Dictionary
			if str(paid.get("card_instance_id", "")) == _second_card_id and str(paid.get("action_id", "")) == str(action.get("action_id", "")) and str(paid.get("facility_receipt_id", "")) == str(receipt.get("receipt_id", "")):
				paid_identity_found = true
		if not accepted_play_found or not paid_identity_found:
			continue
		for slot in _loop_owned_facilities():
			if str(slot.get("slot_id", "")) == str(action.get("target_slot_id", "")) and str(slot.get("facility_type", "")) == str(action.get("facility_type", "")):
				_second_paid_changes["actual_after_full_batch"] = {"assets": _chapter_local_assets(), "owned_facilities": _loop_owned_facilities()}
				_second_resolution_evidence = {"full_batch_id": state.get("batch_id"), "full_batch_state_fingerprint": state.get("state_fingerprint"), "full_batch_status": state.get("status"), "source_card_instance_id": action.get("source_card_instance_id"), "action_id": action.get("action_id"), "facility_action_mode": action.get("facility_action_mode"), "reserved_assets": action.get("reserved_assets"), "actual_authoritative_resolution_receipt": receipt.duplicate(true), "actual_owned_public_slot": slot.duplicate(true)}
				return true
	return false

func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var input_summary: Array[Dictionary] = []
	for row in _input_trace:
		input_summary.append({"purpose": row.get("purpose"), "route": row.get("route"), "mouse_down": row.get("mouse_down"), "mouse_up": row.get("mouse_up"), "pressed": row.get("pressed"), "ok": row.get("ok"), "separate_frame_motion_press_release": row.get("separate_frame_motion_press_release"), "wall_msec": row.get("wall_msec")})
	var manifest := {"schema": "V076NaturalSecondChapterCaptureV1", "status": _chapter_status, "evidence_class": SECOND_EVIDENCE, "main_scene": MAIN_SCENE, "chapter_id": SECOND_ID, "scope": "single_second_chapter_normal_paid_facility_not_role_or_five_chapter_acceptance", "window_size": _chapter_visual_size, "process_id": OS.get_process_id(), "normal_pointer_navigation_automation": true, "natural_gameplay_automation": true, "human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "video_count": 0, "native_diagnostic_capture_count": 0, "small_viewport_stills": _chapter_stills, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_wall_seconds": 600, "maximum_nonempty_batches": 12, "resolved_nonempty_batches": _second_batches, "prerequisite_actual_loaded_progress": _chapter_baseline_progress, "saved_progress_after_goal": _chapter_first_progress, "fresh_main_readback": _second_reloaded_progress, "fresh_main_reloads": _chapter_reloads, "sole_purchase": _second_purchase, "owned_card_id": _second_card_id, "actual_hand_draw_batch": _second_draw_batch, "actual_hand_visible_submission_batch": _second_hand_visible_batch, "completion": _second_completion, "actual_paid_build_resolution": _second_resolution_evidence, "actual_paid_action_changes": _second_paid_changes, "known_counterexamples": [{"free_starter_alternative": "zero-asset Starter can establish the same-color occupied facility GDP source", "current_owner_GDP_model": "own occupied facility primary color plus sunlight; factory/market/warehouse/rank/damage/throughput are not distinguished", "production_sales_linkage_implemented": false, "paid_rank1_incremental_immediate_benefit_proven": false, "meaning": "chapter teaches actual purchase-discard-draw-pay-build lifecycle only; required quest completion is not economic necessity or human fun evidence"}], "opportunity_cost": {"cash_purchase": _second_purchase.get("cash_price", {}), "actual_purchase_receipts": _second_purchase.get("actual_receipts", []), "primary_color_consumed": _second_color, "quantity": 1 if not _second_completion.is_empty() else null, "later_purchases_held": true, "policy": "one early ordinary purchase to avoid deck dilution; same-color Starter sources before paid build; consume legal cards to keep actual DBG draws available"}, "timeline": _chapter_timeline, "decisions": _second_decisions, "actual_owner_private_card_lifecycle": _second_lifecycle, "normal_pointer_input_trace": input_summary, "failures": _failures}
	var encoded := JSON.stringify(_json_safe(manifest), "\t") + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("second JSON exceeds 192 KiB; no oversized report written")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite a second chapter manifest")
			_chapter_status = "FAIL"
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("small second manifest cannot be persisted")
				_chapter_status = "FAIL"
			else:
				output.store_string(encoded)
				output.close()
	print("V076_NATURAL_SECOND_CHAPTER|status=%s|passed=%d|checks=%d|failures=%d|nonempty_batches=%d|purchases=%d|draw_batch=%d|json_bytes=%d|root=%s|human_fun_proven=false|human_green=false" % [_chapter_status, _chapter_passed_checks, _chapter_checks, _failures.size(), _second_batches, _loop_purchases.size(), _second_draw_batch, encoded.to_utf8_buffer().size(), _capture_root])
	if is_instance_valid(current_scene):
		var ending_scene := current_scene
		current_scene = null
		ending_scene.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)