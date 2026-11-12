extends "res://tests/v076_natural_second_chapter_capture.gd"

# E-only formal Main driver. Root must promote dependencies, parse and run it.
# All gameplay uses the inherited virtual pointer / PopupMenu input route.
# Authority reads below prove outcomes only; they never choose from rival data.
# No fixture inventory/assets, gameplay commands, OS input, video or large dump.
const GoodsProfile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const GoodsAsset := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const GoodsNative := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
var _goods_running := true
var _goods_verified := false
var _goods_product := ""
var _goods_color := ""
var _goods_region := ""
var _goods_claims: Array[Dictionary] = []
var _goods_queues: Array[Dictionary] = []
var _goods_selection_proofs: Array[Dictionary] = []
var _goods_batches: Array[Dictionary] = []
var _goods_timeline: Array[Dictionary] = []
var _goods_supply: Array[Dictionary] = []
var _goods_native_consumes: Array[Dictionary] = []
var _goods_ai_proof: Array[Dictionary] = []
var _goods_sale_proof: Dictionary = {}
var _goods_refresh_proof: Dictionary = {}
var _goods_reset_proof: Dictionary = {}
var _goods_core_instance := 0
var _goods_session := ""
var _goods_observe_reset_genesis := false
var _goods_reset_genesis: Dictionary = {}
var _goods_start_diagnostics: Array[Dictionary] = []
var _goods_goal_diagnostics: Array[Dictionary] = []
var _goods_track_pointer_diagnostics: Array[Dictionary] = []


func _chapter_start_selected() -> bool:
	var receipt_start := _loop_receipts.size()
	var trace_start := _input_trace.size()
	var before := _goods_start_diagnostic("before_parent_start", receipt_start)
	var revealed := await _goods_reveal_second_start_with_wheel()
	var accepted := false
	if revealed:
		accepted = await super._chapter_start_selected()
	var after := _goods_start_diagnostic("after_parent_start", receipt_start)
	_goods_start_diagnostics.append({"parent_returned": accepted, "before": before, "after": after, "actual_pointer_trace_delta": _input_trace.size() - trace_start, "actual_receipt_delta": _loop_receipts.size() - receipt_start, "diagnostic_reads_only": true, "normal_wheel_reveal_accepted": revealed, "parent_start_interface_changed": false})
	if _goods_start_diagnostics.size() > 3:
		_goods_start_diagnostics.pop_front()
	return accepted


func _goods_reveal_second_start_with_wheel() -> bool:
	# The panel defaults to the next unfinished lesson. A deliberate replay may
	# target an earlier completed lesson; reveal it through real wheel input.
	# Never set scroll offsets, focus a target programmatically or emit pressed.
	for gesture in range(32):
		var selector: Variant = _chapter_coordinator.call("selection_panel")
		if not is_instance_valid(selector) or not selector is Control:
			return _goods_fail("normal second selector is unavailable while revealing its start")
		var start: Variant = selector.call("get_chapter_start_button", SECOND_ID)
		if not is_instance_valid(start) or not start is Button or (start as Button).disabled:
			return _goods_fail("normal second start is missing or disabled; scrolling cannot unlock it")
		if _loop_control_live(start as Button):
			return true
		var scroll := (selector as Control).find_child("ChapterScroll", true, false) as ScrollContainer
		if not is_instance_valid(scroll) or not scroll.is_visible_in_tree():
			return _goods_fail("normal second ChapterScroll is unavailable")
		var clip := scroll.get_global_rect()
		var target := (start as Button).get_global_rect()
		var direction := MOUSE_BUTTON_WHEEL_UP if target.position.y < clip.position.y else MOUSE_BUTTON_WHEEL_DOWN
		if target.position.y >= clip.position.y and target.end.y <= clip.end.y:
			return _goods_fail("normal second button is vertically visible but blocked by another live/clipping condition")
		var point := clip.get_center()
		_push_mouse_motion(point, Vector2.ZERO)
		await process_frame
		var hovered := root.gui_get_hovered_control()
		if not is_instance_valid(hovered) or not (hovered == scroll or scroll.is_ancestor_of(hovered)):
			return _goods_fail("normal chapter wheel point is owned by an overlay rather than ChapterScroll")
		var before_scroll := scroll.scroll_vertical
		var press := InputEventMouseButton.new()
		press.button_index = direction
		press.factor = 1.0
		press.position = point
		press.global_position = point
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		var release := press.duplicate() as InputEventMouseButton
		release.pressed = false
		Input.parse_input_event(release)
		await _frames(2)
		if not is_instance_valid(scroll):
			return _goods_fail("chapter scroll was replaced during a normal wheel gesture")
		_input_trace.append({"purpose": "normal_second_chapter_scroll_to_target", "route": "normal_Input.parse_input_event_wheel_not_OS", "wheel_index": direction, "wheel_pressed": 1, "wheel_released": 1, "actual_scroll_before": before_scroll, "actual_scroll_after": scroll.scroll_vertical, "actual_gesture_index": gesture, "ok": scroll.scroll_vertical != before_scroll, "wall_msec": Time.get_ticks_msec() - _started_msec})
		if scroll.scroll_vertical == before_scroll:
			return _goods_fail("actual chapter wheel did not change its scroll; no synthetic reveal fallback")
	return _goods_fail("normal second target remained outside the viewport after bounded wheel gestures")


func _goods_control_diagnostic(control: Variant) -> Dictionary:
	if not is_instance_valid(control) or not (control is Control):
		return {"exists": false}
	var node := control as Control
	var rect := node.get_global_rect()
	var result := {"exists": true, "name": str(node.name), "class": node.get_class(), "path": str(node.get_path()) if node.is_inside_tree() else "", "visible": node.visible, "visible_in_tree": node.is_visible_in_tree(), "inside_tree": node.is_inside_tree(), "queued_for_deletion": node.is_queued_for_deletion(), "mouse_filter": node.mouse_filter, "global_rect": {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}, "global_center": {"x": rect.get_center().x, "y": rect.get_center().y}, "viewport_contains_rect": root.get_visible_rect().encloses(rect), "viewport_contains_center": root.get_visible_rect().has_point(rect.get_center()), "normal_pointer_live": _loop_control_live(node)}
	if node is Button:
		result["disabled"] = (node as Button).disabled
		result["text"] = (node as Button).text.left(256)
		result["tooltip_text"] = (node as Button).tooltip_text.left(512)
	var clips: Array[Dictionary] = []
	var ancestor := node.get_parent()
	while is_instance_valid(ancestor) and clips.size() < 10:
		if ancestor is Control and (ancestor as Control).clip_contents:
			var ancestor_control := ancestor as Control
			var clip_rect := ancestor_control.get_global_rect()
			var clip := {"path": str(ancestor.get_path()), "class": ancestor.get_class(), "visible_in_tree": ancestor_control.is_visible_in_tree(), "contains_button_rect": clip_rect.encloses(rect), "contains_button_center": clip_rect.has_point(rect.get_center()), "rect": {"x": clip_rect.position.x, "y": clip_rect.position.y, "width": clip_rect.size.x, "height": clip_rect.size.y}}
			if ancestor is ScrollContainer:
				clip["scroll_vertical"] = (ancestor as ScrollContainer).scroll_vertical
				clip["scroll_horizontal"] = (ancestor as ScrollContainer).scroll_horizontal
			clips.append(clip)
		ancestor = ancestor.get_parent()
	result["clipping_ancestors"] = clips
	return result


func _goods_initialization_failure_reasons(value: Variant) -> Dictionary:
	return _goods_initialization_reason_node(value, 0, [8])


func _goods_initialization_reason_node(value: Variant, depth: int, budget: Array) -> Dictionary:
	# Owner abort resets its current transaction after returning a sanitized
	# detail; Flow preserves that public reason tree. Retain codes, never native
	# rows, definitions, inventory, checkpoints, private identity or whole debug.
	if not value is Dictionary or int(budget[0]) <= 0:
		return {}
	budget[0] = int(budget[0]) - 1
	var source := value as Dictionary
	var result: Dictionary = {}
	for field in ["schema", "reason_code", "failed_stage", "failed_cleanup_stage", "transaction_stage"]:
		if typeof(source.get(field)) == TYPE_STRING:
			result[field] = str(source[field]).left(256)
	for field in ["accepted", "success"]:
		if typeof(source.get(field)) == TYPE_BOOL:
			result[field] = source[field]
	if depth < 3:
		for field in ["detail", "primary_initialization_failure", "cleanup_failure", "cleanup"]:
			if source.has(field):
				var child := _goods_initialization_reason_node(source[field], depth + 1, budget)
				if not child.is_empty():
					result[field] = child
	return result


func _goods_start_diagnostic(stage: String, receipt_start: int) -> Dictionary:
	var selector: Variant = _chapter_coordinator.call("selection_panel") if is_instance_valid(_chapter_coordinator) else null
	var selector_view: Dictionary = {}
	var button: Variant = null
	if is_instance_valid(selector) and selector is Control:
		if selector.has_method("public_view_snapshot"):
			selector_view = selector.call("public_view_snapshot") as Dictionary
		if selector.has_method("get_chapter_start_button"):
			button = selector.call("get_chapter_start_button", SECOND_ID)
	var row := _chapter_find_row(selector_view)
	var row_public: Dictionary = {}
	for field in ["chapter_id", "title", "objective", "unlocked", "completed", "attempted", "lock_reason"]:
		if row.has(field):
			row_public[field] = str(row[field]).left(768) if typeof(row[field]) == TYPE_STRING else row[field]
	var latest_start_receipts: Array[Dictionary] = []
	for index in range(maxi(0, receipt_start), _loop_receipts.size()):
		var receipt: Dictionary = _loop_receipts[index]
		if str(receipt.get("intent_kind", "")) != "new_game.start":
			continue
		var limited: Dictionary = {}
		for field in ["schema", "intent_id", "intent_kind", "accepted", "success", "reason_code", "failed_stage", "transaction_stage", "player_message"]:
			if receipt.has(field):
				limited[field] = str(receipt[field]).left(768) if typeof(receipt[field]) == TYPE_STRING else receipt[field]
		limited["actual_initialization_failure_reasons"] = _goods_initialization_failure_reasons(receipt)
		latest_start_receipts.append(limited)
	if latest_start_receipts.size() > 3:
		latest_start_receipts = latest_start_receipts.slice(latest_start_receipts.size() - 3)
	var chapter := _chapter_snapshot() if is_instance_valid(_chapter_coordinator) else {}
	var chapter_public: Dictionary = {}
	for field in ["active_chapter_id", "status", "save_message", "progress_load_count", "last_objective_observation_reason"]:
		if chapter.has(field):
			chapter_public[field] = str(chapter[field]).left(768) if typeof(chapter[field]) == TYPE_STRING else chapter[field]
	var objective := chapter.get("objective", {}) as Dictionary
	var objective_public: Dictionary = {}
	for field in ["schema", "status", "completed", "failed", "reason_code", "chapter_id"]:
		if objective.has(field):
			objective_public[field] = objective[field]
	chapter_public["objective_status"] = objective_public
	var feedback: Dictionary = {}
	if is_instance_valid(_screen):
		for name in ["CurrentActionBanner", "CurrentActionTitle", "CurrentActionDetails", "CurrentActionReason"]:
			var label := _screen.find_child(name, true, false)
			if label is Label and is_instance_valid(label):
				feedback[name] = (label as Label).text.left(768)
		var status: Variant = _screen.get("_action_status")
		if status is Label and is_instance_valid(status):
			feedback["existing_action_status"] = (status as Label).text.left(768)
	var mouse := root.get_mouse_position()
	var button_state := _goods_control_diagnostic(button)
	var hovered := root.gui_get_hovered_control()
	return {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "selector": _goods_control_diagnostic(selector), "selector_pending_chapter_id": str(selector_view.get("pending_chapter_id", "")).left(96), "selector_status_text": str(selector_view.get("status_text", "")).left(768), "selector_validation": selector_view.get("validation", {}), "actual_second_public_row": row_public, "actual_start_button": button_state, "actual_current_mouse_position": {"x": mouse.x, "y": mouse.y}, "actual_current_mouse_owner": _goods_control_diagnostic(hovered), "mouse_owner_at_button_center_observed": is_instance_valid(button) and button is Control and mouse.distance_to((button as Control).get_global_rect().get_center()) <= 1.0, "mouse_not_moved_by_diagnostic": true, "actual_latest_start_receipts": latest_start_receipts, "chapter_public_status": chapter_public, "screen_feedback": feedback}


func _goods_extra_preparation_step(_batch: int) -> bool:
	return true


func _chapter_drive_goal(attempt: int) -> bool:
	var core := _goods_core()
	if not _chapter_expect(is_instance_valid(core) and str(_runtime.get("_v076_commodity_policy")) == GoodsProfile.PROFILE_ID, "real second Main has the explicit candidate economy; no fixture or legacy proxy substitute"):
		return false
	_goods_core_instance = core.get_instance_id()
	_goods_session = str(_runtime.get("_v076_commodity_session"))
	var maximum := clampi(int(_loop_argument("--goods-max-preparation-batches", "8")), 1, 8)
	for unused_batch in range(maximum):
		if Time.get_ticks_msec() >= _deadline_msec or not _failures.is_empty():
			return false
		if _loop_phase() != "submission" and not await _loop_wait_for_submission():
			return false
		if not await _loop_set_speed("PauseButton", 0) or not _goods_goal_pending():
			return false
		var batch := _loop_batch()
		_goods_record("preparation_submission")
		for unused_claim in range(2):
			if not await _goods_claim_visible():
				if not _failures.is_empty():
					return false
				break
		if not await _goods_extra_preparation_step(batch):
			return false
		# A real early ordinary purchase enters discard while Starter actions
		# create actual draw spaces. Keep only the matching sale colour, and
		# avoid every later purchase. No card/asset/supply state is written.
		if _second_purchase.is_empty() and not _goods_color.is_empty():
			if not await _goods_wait_for_input_publication("ordinary Track purchase"):
				return false
			await super._loop_try_purchase(batch)
			if not _failures.is_empty():
				return false
		# Existing facilities can accept a real install before hand-clearing uses
		# the other slots. Future queued facilities are never legal install targets.
		for mode in ["production", "demand"]:
			if _goods_queue_size() < 5 and not _goods_has_install(mode):
				if not await _goods_install_visible(mode) and not _failures.is_empty():
					return false
		# Same-colour Starter first, then other actual legal Starter consumption
		# keeps DBG cycling toward the matching market and the bought ordinary card.
		for unused_play in range(5):
			if _goods_queue_size() >= 5 or not await _goods_try_preparation_play(batch):
				break
			if not _loop_plays.is_empty():
				var play: Dictionary = _loop_plays.back()
				if _goods_region.is_empty() and str(play.get("actual_primary_color", "")) == _goods_color:
					_goods_region = str((play.get("target", {}) as Dictionary).get("target_region_id", ""))
		if not _goods_goal_pending():
			return false
		if not _chapter_expect(_goods_queue_size() > 0, "preparation contains a genuine legal action; no passive empty wait for random supply"):
			return false
		if not await _goods_lock_and_resolve("preparation", false):
			return false
		_second_batches += 1
		if _goods_has_install("production") and _goods_has_install("demand"):
			break
	if not _chapter_expect(_goods_has_install("production") and _goods_has_install("demand"), "bounded actual visible supply plus Starter draws produce an exact-product same-region pair; otherwise the manifest records a supply/draw blocker"):
		return false
	if not _goods_verify_consumes():
		return false
	await _chapter_capture_still("goods_native_pair_installed")
	# Resolving and maintenance freeze world time. Resume a real submission,
	# let actual sales reach conversion, pause, then freeze that completed GDP.
	if not await _loop_wait_for_submission() or not await _loop_set_speed("Speed4xButton", 4):
		return false
	var sale_deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	var next_observation := 0
	while Time.get_ticks_msec() < sale_deadline:
		if Time.get_ticks_msec() < next_observation:
			await process_frame
			continue
		next_observation = Time.get_ticks_msec() + 100
		if _loop_phase() != "submission" or not _goods_goal_pending():
			return _goods_fail("submission left before the actual sale/GDP observation")
		var view := _goods_private(str(_runtime.call("local_player_id")))
		if int((view.get("completed_gdp_milli", {}) as Dictionary).get(_goods_color, 0)) >= GoodsAsset.DEFAULT_GDP_MILLI_PER_ASSET:
			break
		await process_frame
	if not await _loop_set_speed("PauseButton", 0) or not _goods_verify_sale():
		return false
	await _chapter_capture_still("goods_actual_sale_and_gdp")
	if not await _goods_lock_and_resolve("completed_gdp_probe", true):
		return false
	_second_batches += 1
	# AI outcome evidence is mandatory, not replaced with hand-count counters.
	# Further batches contain actual legal Starter actions while the ordinary
	# goal is held. Failure after two is reported, not retried indefinitely.
	for response_attempt in range(3):
		_goods_ai_proof = _goods_observe_ai()
		if not _goods_ai_proof.is_empty():
			break
		if response_attempt == 2 or not await _loop_wait_for_submission() or not await _loop_set_speed("PauseButton", 0):
			break
		var before_plays := _loop_plays.size()
		for unused_play in range(5):
			if not await _goods_try_preparation_play(_loop_batch()):
				break
		if not _chapter_expect(_loop_plays.size() > before_plays and _goods_goal_pending(), "AI response comparison advances through actual legal Starter decisions, not injected goods or empty loops"):
			return false
		if not await _goods_lock_and_resolve("ai_response", false):
			return false
		_second_batches += 1
	if not _chapter_expect(not _goods_ai_proof.is_empty(), "at least one actual AI has own track claims, Native installation consumption and a seller SaleReceipt; legal action counts alone do not pass"):
		return false
	_goods_verified = true
	_goods_running = false
	_goods_record("real_goods_slice_verified_before_original_goal")
	# Now exercise the unchanged real purchase-discard-draw-pay-build objective,
	# its disk save, fresh Main reload and ordinary root/menu recovery.
	return await super._chapter_drive_goal(attempt)

func _goods_try_preparation_play(batch: int) -> bool:
	if not await _goods_wait_for_input_publication("preparation card play"):
		return false
	# This is a bounded strategy choice, not a disabled product action: hold
	# the one bought goal until the genuine sale/asset observation completes.
	# Other legal Starter cards still use the original live controls/receipts.
	var goal_key := "play:%d:%s" % [batch, _second_card_id]
	var had_key := _loop_attempts.has(goal_key)
	var previous_attempts := int(_loop_attempts.get(goal_key, 0))
	if not _second_card_id.is_empty():
		_loop_attempts[goal_key] = 2
	var attempted := await super._loop_try_play(batch)
	if had_key:
		_loop_attempts[goal_key] = previous_attempts
	else:
		_loop_attempts.erase(goal_key)
	return attempted


func _loop_choose_facility(options: Array[Dictionary]) -> Dictionary:
	if not _goods_running or _goods_color.is_empty() or options.is_empty() or str(options[0].get("industry_id", "")) != _goods_color:
		return super._loop_choose_facility(options)
	var filtered: Array[Dictionary] = []
	for option in options:
		if str(option.get("facility_action_mode", "")) == "BUILD_NEW" and (_goods_region.is_empty() or str(option.get("target_region_id", "")) == _goods_region):
			filtered.append(option)
	return super._loop_choose_facility(filtered)


func _second_support_score(color: String) -> int:
	# A built Starter is not a GDP source in this candidate. Buy the paid card
	# in the colour actually earned by sales, rather than the old slot proxy.
	if _goods_verified or (_goods_running and not _goods_color.is_empty()):
		if color != _goods_color:
			return -1
		var actor := str(_runtime.call("local_player_id"))
		var player := ((_runtime.get("_asset_state") as Dictionary).get("players", {}) as Dictionary).get(actor, {}) as Dictionary
		if _goods_verified and int((player.get("assets", {}) as Dictionary).get(color, 0)) < 1:
			return -1
		return 10000 + super._second_support_score(color)
	return super._second_support_score(color)


func _goods_core() -> Object:
	var value: Variant = _runtime.get("_v076_commodity_core") if is_instance_valid(_runtime) else null
	return value as Object if value is Object and is_instance_valid(value) else null


func _goods_private(actor: String) -> Dictionary:
	var core := _goods_core()
	if not is_instance_valid(core):
		return {}
	var result: Variant = core.call("private_snapshot", str(_runtime.get("_v076_commodity_session")), actor)
	return result as Dictionary if result is Dictionary else {}


func _goods_owned_cards() -> Array:
	return (((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("commodity_inventory", []) as Array


func _goods_cash_remaining(actor: String) -> Variant:
	# _cash_by_player stores the CashParticipant, not an integer. The existing
	# viewer-scoped pure quote is the actual purchase cash source; never guess.
	var quote: Variant = _runtime.call("_normal_card_cash_quote_for_viewer", actor)
	return (quote as Dictionary).get("credits_remaining") if quote is Dictionary else null


func _goods_goal_pending() -> bool:
	var state := _chapter_snapshot()
	var objective := state.get("objective", {}) as Dictionary
	var progress := state.get("progress", {}) as Dictionary
	var status := str(state.get("status", ""))
	var phase := _loop_phase()
	var completed := bool(objective.get("completed", true))
	var unchanged := progress == _chapter_baseline_progress
	var reason := "original_paid_goal_pending"
	if completed:
		reason = "paid_goal_prematurely_completed_during_goods_preparation"
	elif not unchanged:
		reason = "chapter_progress_changed_during_goods_preparation"
	elif phase == "settled":
		reason = "default_match_terminal_before_goods_or_paid_goal"
	elif status != "playing":
		reason = "chapter_not_playing_during_goods_preparation"
	var feedback := ""
	var feedback_value: Variant = _screen.get("_action_status")
	if is_instance_valid(feedback_value) and feedback_value is Label:
		feedback = (feedback_value as Label).text.left(512)
	var completed_ids: Array = (progress.get("completed_by_chapter", {}) as Dictionary).keys()
	completed_ids.sort()
	var latest_receipts: Array[Dictionary] = []
	for index in range(maxi(0, _loop_receipts.size() - 3), _loop_receipts.size()):
		var receipt := _loop_receipts[index] as Dictionary
		var limited: Dictionary = {}
		for field in ["intent_kind", "accepted", "reason_code", "failed_stage"]:
			if typeof(receipt.get(field)) in [TYPE_STRING, TYPE_BOOL]:
				limited[field] = str(receipt[field]).left(256) if typeof(receipt[field]) == TYPE_STRING else receipt[field]
		latest_receipts.append(limited)
	# These scalar witnesses distinguish a genuine sample-match terminal from
	# objective/save corruption. Never export completion proofs or a full Owner.
	_goods_goal_diagnostics.append({"batch": _loop_batch(), "wall_msec": Time.get_ticks_msec() - _started_msec, "reason": reason, "actual_owner_phase": phase, "actual_chapter_status": status, "actual_active_chapter_id": str(state.get("active_chapter_id", "")), "actual_goal_completed": completed, "actual_goal_committed_action_count": int(objective.get("committed_action_count", 0)), "actual_goal_last_observation_reason": str(state.get("last_objective_observation_reason", "")).left(256), "actual_progress_unchanged": unchanged, "actual_progress_revision": int(progress.get("revision", -1)), "baseline_progress_revision": int(_chapter_baseline_progress.get("revision", -1)), "actual_completed_chapter_ids": completed_ids, "actual_public_progress_points": int(_runtime.get("_public_progress_points")), "actual_public_progress_target": int(_runtime.call("_victory_target")), "actual_runtime_error_count": int(_runtime.get("_runtime_error_count")), "actual_last_receipts": latest_receipts, "actual_screen_feedback": feedback})
	if _goods_goal_diagnostics.size() > 4:
		_goods_goal_diagnostics = _goods_goal_diagnostics.slice(_goods_goal_diagnostics.size() - 4)
	return _chapter_expect(status == "playing" and not completed and unchanged, "original paid goal and progress remain pending during goods preparation: " + reason)


func _goods_queue_size() -> int:
	return ((_runtime.get("_queued_by_player") as Dictionary).get(str(_runtime.call("local_player_id")), []) as Array).size()


func _loop_control_live(control: Control) -> bool:
	if super._loop_control_live(control):
		return true
	# Only own claimable commodity Track widgets may use a clipped border with
	# an exposed centre. All other controls retain the inherited whole-rect rule.
	# The inherited normal click still requires actual centre hover/down/release,
	# and the source-vacancy/Native/receipt proof remains mandatory afterwards.
	return not _goods_track_handoff_active() and _goods_track_offer_center_live(control)


func _goods_track_handoff_active() -> bool:
	if not is_instance_valid(_screen):
		return false
	var tween: Variant = _screen.get("_track_handoff_tween")
	return tween is Tween and is_instance_valid(tween) and (tween as Tween).is_valid() and (tween as Tween).is_running()


func _goods_wait_track_offer_settled(card: Control) -> bool:
	# Authoritative slot 0 starts one real rail pitch to the left during its
	# handoff. Pause affects world pacing, not this UI Tween. Observe normal
	# frames for at most 1.5 wall seconds; never custom_step, mutate or skip it.
	var started := Time.get_ticks_msec()
	var deadline := mini(_deadline_msec, started + 1500)
	_goods_record_track_pointer("before_bounded_actual_handoff_wait", card)
	if not is_instance_valid(card) or not card.has_method("payload"):
		return _goods_fail("actual own Track source has no live widget before its presentation wait")
	var source: Dictionary = card.call("payload")
	while Time.get_ticks_msec() <= deadline:
		if not is_instance_valid(card) or not card.is_inside_tree() or card.is_queued_for_deletion():
			return _goods_fail("actual own Track widget retired during its bounded presentation wait")
		var current: Dictionary = card.call("payload")
		if current.get("instance_id") != source.get("instance_id") or current.get("card_definition_id", current.get("definition_id")) != source.get("card_definition_id", source.get("definition_id")) or current.get("claimable") != true:
			return _goods_fail("actual own Track source changed or stopped being claimable during presentation wait")
		if not _goods_track_handoff_active():
			_goods_record_track_pointer("after_actual_handoff_settled", card)
			if super._loop_control_live(card) or _goods_track_offer_center_live(card):
				return true
			return _goods_fail("settled own Track offer has no reachable actual centre; geometry diagnostics retained")
		await process_frame
	_goods_record_track_pointer("actual_handoff_wait_timeout", card)
	return _goods_fail("actual Track presentation did not settle within 1500 wall milliseconds; no animation skip fallback")


func _goods_track_offer_center_live(control: Control) -> bool:
	if not is_instance_valid(_screen) or not is_instance_valid(control) \
			or not control.is_inside_tree() or not control.is_visible_in_tree() \
			or control.is_queued_for_deletion() or not control.has_method("payload") \
			or control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	if control is Button and (control as Button).disabled:
		return false
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if not is_instance_valid(rail) or not rail.is_ancestor_of(control):
		return false
	var payload: Dictionary = control.call("payload")
	if payload.get("card_kind") != "commodity_card" or payload.get("claimable") != true:
		return false
	var actual_own_source := false
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var track := snapshot.get("unified_track", {}) as Dictionary
	var private_track := track.get("viewer_private_facts", {}) as Dictionary
	for value in private_track.get("own_segment_items", []) as Array:
		var item := value as Dictionary
		if item.get("instance_id") == payload.get("instance_id") \
				and item.get("card_definition_id") == payload.get("card_definition_id", payload.get("definition_id")) \
				and item.get("card_kind") == "commodity_card" and item.get("claimable") == true:
			actual_own_source = true
			break
	if not actual_own_source:
		return false
	var rect := control.get_global_rect()
	var centre := rect.get_center()
	if not rect.has_area() or not root.get_visible_rect().has_point(centre):
		return false
	var ancestor := control.get_parent()
	while is_instance_valid(ancestor):
		if ancestor is Control and (ancestor as Control).clip_contents \
				and not (ancestor as Control).get_global_rect().has_point(centre):
			return false
		ancestor = ancestor.get_parent()
	return true


func _goods_record_track_pointer(stage: String, card: Control) -> void:
	if _goods_track_pointer_diagnostics.size() >= 8:
		return
	var geometry := _goods_control_diagnostic(card)
	geometry["stage"] = stage
	geometry["batch"] = _loop_batch()
	geometry["wall_msec"] = Time.get_ticks_msec() - _started_msec
	geometry["full_rectangle_live"] = super._loop_control_live(card) if is_instance_valid(card) else false
	geometry["own_source_centre_eligible"] = _goods_track_offer_center_live(card)
	var hovered := root.gui_get_hovered_control()
	geometry["actual_mouse_owner_path"] = str(hovered.get_path()) if is_instance_valid(hovered) and hovered.is_inside_tree() else ""
	geometry["actual_mouse_position"] = {"x": root.get_mouse_position().x, "y": root.get_mouse_position().y}
	geometry["actual_centre_hover"] = is_instance_valid(card) and root.get_mouse_position().distance_to(card.get_global_rect().get_center()) <= 1.0 and is_instance_valid(hovered) and (hovered == card or card.is_ancestor_of(hovered))
	geometry["actual_engine_time_scale"] = Engine.time_scale
	geometry["actual_scene_tree_paused"] = root.get_tree().paused
	geometry["actual_track_handoff_active"] = _goods_track_handoff_active()
	geometry["actual_track_transition_generation"] = _screen.get("_track_transition_generation")
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if is_instance_valid(rail):
		geometry["actual_rail_position"] = {"x": rail.position.x, "y": rail.position.y}
	var tween: Variant = _screen.get("_track_handoff_tween")
	if tween is Tween and is_instance_valid(tween) and (tween as Tween).is_valid():
		geometry["actual_tween_elapsed_seconds"] = (tween as Tween).get_total_elapsed_time()
	if is_instance_valid(card) and card.has_method("payload"):
		var payload: Dictionary = card.call("payload")
		geometry["actual_own_source_id"] = payload.get("instance_id")
		geometry["actual_local_slot_index"] = payload.get("local_slot_index")
	var scroll := _screen.find_child("TrackScroll", true, false) as ScrollContainer
	if is_instance_valid(scroll):
		var clip := scroll.get_global_rect()
		geometry["actual_track_scroll"] = {"horizontal_mode": scroll.horizontal_scroll_mode, "vertical_mode": scroll.vertical_scroll_mode, "horizontal": scroll.scroll_horizontal, "vertical": scroll.scroll_vertical, "hscroll_max": scroll.get_h_scroll_bar().max_value, "hscroll_page": scroll.get_h_scroll_bar().page, "clip_rect": {"x": clip.position.x, "y": clip.position.y, "width": clip.size.x, "height": clip.size.y}}
		geometry["track_clip_contains_full_rect"] = is_instance_valid(card) and clip.encloses(card.get_global_rect())
		geometry["track_clip_contains_centre"] = is_instance_valid(card) and clip.has_point(card.get_global_rect().get_center())
	_goods_track_pointer_diagnostics.append(geometry)


func _goods_wait_for_input_publication(action: String) -> bool:
	# Pausing or committing an action can leave an earlier projection queued.
	# Check the input fence before taking a lease on rendered controls.
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	while Time.get_ticks_msec() < deadline:
		var publication := _flow.call("projection_publication_snapshot") as Dictionary
		if not str(publication.get("fault_reason", "")).is_empty():
			return _goods_fail("%s encountered a failed publication" % action)
		var steps := _screen.call("screen_projection_steps_snapshot") as Dictionary
		if not bool(publication.get("pending", false)) and not bool(steps.get("input_hold", false)):
			return true
		await process_frame
	return _goods_fail("%s stayed behind the publication fence" % action)


func _goods_claim_visible() -> bool:
	if _goods_claims.size() >= 2 or not await _goods_wait_for_input_publication("own-visible commodity claim"):
		return false
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if rail == null:
		return _goods_fail("real TrackRail is unavailable")
	var chosen: Dictionary = {}
	var offers: Array = []
	var best_score := -1
	var matching_offer_counts: Dictionary = {}
	# Prefer a pair in the actual own rendered offers over an isolated colour.
	# Both acquisitions still use the normal live pointer and Native receipts.
	for child in rail.get_children():
		if not child is Control or not child.has_method("payload") or not (child as Control).is_visible_in_tree():
			continue
		var candidate: Dictionary = child.call("payload")
		if candidate.get("card_kind") == "commodity_card" and bool(candidate.get("claimable", false)):
			var candidate_id := str(candidate.get("card_definition_id", candidate.get("definition_id", "")))
			matching_offer_counts[candidate_id] = int(matching_offer_counts.get(candidate_id, 0)) + 1
	for child in rail.get_children():
		if not child is Control or not child.has_method("payload"):
			continue
		var payload: Dictionary = child.call("payload")
		if str(payload.get("card_kind", "")) != "commodity_card":
			continue
		var id := str(payload.get("card_definition_id", payload.get("definition_id", "")))
		var catalog: Dictionary = GoodsNative.CARD_RUNTIME_CATALOG_V06.card_snapshot(id)
		var color := str((catalog.get("machine", {}) as Dictionary).get("industry_id", ""))
		var score := 100 if color == "industry" else 50 if color == "shipping" else 10
		if _goods_product.is_empty() and int(matching_offer_counts.get(id, 0)) >= 2:
			score += 1000
		var allowed := bool(payload.get("claimable", false)) and (child as Control).is_visible_in_tree() and not child.is_queued_for_deletion() and (_goods_product.is_empty() or id == _goods_product)
		offers.append({"source_instance_id": payload.get("instance_id"), "definition_id": id, "color": color, "claimable": payload.get("claimable", false), "pointer_live": _loop_control_live(child as Control), "matches_chosen_product": _goods_product.is_empty() or id == _goods_product})
		if allowed and score > best_score:
			best_score = score
			chosen = {"control": child, "payload": payload.duplicate(true), "color": color}
	_goods_supply.append({"batch": _loop_batch(), "actual_own_visible_offers": offers, "chosen_product": _goods_product, "policy": "prefer two actual own claimable same-SKU offers, then industry/shipping; after first claim exact same product only; bounded normal presentation settle then actual centre hover/click; no hidden source is queried"})
	if chosen.is_empty():
		return false
	if not await _goods_wait_track_offer_settled(chosen.control as Control):
		return false
	var source: Dictionary = chosen.payload
	var ids: Array[String] = []
	for card in _goods_owned_cards():
		ids.append(str(card.get("instance_id", "")))
	source["_loop_destination_ids_before"] = ids
	var actor := str(_runtime.call("local_player_id"))
	var before_cash: Variant = _goods_cash_remaining(actor)
	var start := _loop_receipts.size()
	_goods_record_track_pointer("before_normal_centre_motion", chosen.control as Control)
	_push_mouse_motion((chosen.control as Control).get_global_rect().get_center(), Vector2.ZERO)
	await process_frame
	_goods_record_track_pointer("after_actual_centre_motion_before_normal_click", chosen.control as Control)
	if not await _loop_click(chosen.control as Control, "human_track_purchase_commodity", false, "", {}, source, start) or not await _loop_wait_receipt(start, "track.acquire"):
		return _goods_fail("free own-visible commodity click did not receive accepted acquisition")
	var proof := _loop_purchase_commit_evidence(source, start)
	var new_ids := proof.get("actual_new_destination_instance_ids", []) as Array
	if not _chapter_expect(bool(proof.get("verified", false)) and str(proof.get("destination_zone", "")) == "commodity_inventory" and new_ids.size() == 1 and typeof(before_cash) == TYPE_INT and int(before_cash) >= 0 and _goods_cash_remaining(actor) == before_cash, "actual source leaves its own slot and a fresh commodity enters own inventory without spending known actual cash"):
		return false
	var native_card: Dictionary = {}
	for card in _goods_owned_cards():
		if str(card.get("instance_id", "")) == str(new_ids[0]):
			native_card = (card as Dictionary).duplicate(true)
	if not _chapter_expect(not native_card.is_empty() and int(native_card.get("level", 0)) == 1 and typeof(native_card.get("commodity_id")) == TYPE_STRING and str(native_card.get("commodity_id")) == str(source.get("card_definition_id", source.get("definition_id", ""))) and str(native_card.get("commodity_id")).begins_with("commodity.") and native_card.get("primary_color") in GoodsProfile.COLORS, "fresh real commodity matches its actual visible source product, colour and independent Native level"):
		return false
	if _goods_product.is_empty():
		_goods_product = str(native_card.get("commodity_id", ""))
		_goods_color = str(native_card.get("primary_color", ""))
		_second_color = _goods_color
	if not _chapter_expect(str(native_card.get("commodity_id", "")) == _goods_product, "both actual owned commodities retain the exact product identity rather than a same-colour substitution"):
		return false
	_goods_claims.append({"batch": _loop_batch(), "source": source, "source_transition_evidence": proof, "owned_card": native_card, "cash_before": before_cash, "cash_after": _goods_cash_remaining(actor), "actual_receipts": _loop_receipts.slice(start)})
	return true


func _goods_has_install(mode: String) -> bool:
	var view := _goods_private(str(_runtime.call("local_player_id")))
	for row in view.get("installations", []) as Array:
		if str(row.get("status", "")) == "active" and str(row.get("product_id", "")) == _goods_product and str(row.get("mode", "")) == mode:
			for facility in _loop_owned_facilities():
				if str(facility.get("facility_id", "")) == str(row.get("facility_id", "")) and str(facility.get("region_id", "")) == _goods_region:
					return true
	return false


func _goods_install_visible(mode: String) -> bool:
	if not await _goods_wait_for_input_publication("commodity installation"):
		return false
	var expected: Dictionary = {}
	for option in (_screen.get("_v075_snapshot") as Dictionary).get("commodity_install_actions", []) as Array:
		if str(option.get("commodity_id", "")) == _goods_product and str(option.get("commodity_mode", "")) == mode and str(option.get("target_region_id", "")) == _goods_region:
			expected = (option as Dictionary).duplicate(true)
			break
	if expected.is_empty():
		return false
	var tab := _visible_button("CommodityHandTabButton")
	if tab == null or (not tab.button_pressed and not await _loop_click(tab, "normal_goods_inventory_tab")):
		return _goods_fail("commodity inventory tab is not a usable actual control")
	await _frames(3)
	if not await _goods_wait_for_input_publication("owned commodity selection"):
		return false
	var rail := _screen.find_child("HandRail", true, false) as Control
	var face: Control
	var commodity_control: Control
	for child in (rail.get_children() if rail != null else []):
		if child is Control and child.has_method("payload") and str((child.call("payload") as Dictionary).get("instance_id", "")) == str(expected.card_instance_id):
			commodity_control = child as Control
			face = child.get_node_or_null("CardFace") as Control
			if face == null:
				face = child as Control
	if face == null or not await _goods_select_owned_card(commodity_control, face, expected):
		return _goods_fail("actual commodity card face did not accept pointer selection")
	if not _chapter_expect(str((_screen.get("_selected_commodity_item") as Dictionary).get("instance_id", "")) == str(expected.card_instance_id) and str(_screen.get("_current_action_mode")) == "commodity_info", "real own card selection opens the production/demand details without installing it"):
		return false
	var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	var menu: OptionButton
	var choose: Button
	var index := -1
	for row in (choices.get_children() if choices != null else []):
		var row_menu: OptionButton
		var row_button: Button
		for child in row.get_children():
			if child is OptionButton:
				row_menu = child as OptionButton
			elif child is Button:
				row_button = child as Button
		if row_menu == null or row_button == null:
			continue
		for item in range(row_menu.item_count):
			if row_menu.get_item_metadata(item) == expected:
				menu = row_menu
				choose = row_button
				index = item
	if menu == null or choose == null or not await _loop_select_option(menu, index, "normal_goods_" + mode + "_target_menu") or not await _loop_click(choose, "normal_goods_" + mode + "_target_choice"):
		return _goods_fail("real same-colour owned facility target cannot be selected")
	var pending := (_screen.get("_pending_confirm_binding") as Dictionary).duplicate(true)
	var details := _screen.find_child("CurrentActionDetails", true, false) as Control
	var details_text := str(details.get("text")) if details != null else ""
	var cost: Dictionary = expected.get("asset_cost", {})
	var zero_fee := cost.size() == 7
	for value in cost.values():
		zero_fee = zero_fee and typeof(value) == TYPE_INT and int(value) == 0
	if not _chapter_expect(pending == expected and zero_fee and int(expected.get("action_slot_cost", 0)) == 1 and details != null and details_text.contains("零资产") and details_text.contains("1个"), "actual UI confirms the immutable target, zero asset fee and exactly one ordinary slot"):
		return false
	var queue_before := _goods_queue_size()
	var start := _loop_receipts.size()
	var confirm := _visible_button("CurrentActionConfirmButton")
	if confirm == null or not await _loop_click(confirm, "normal_goods_fixed_confirm") or not await _loop_wait_receipt(start, "commodity.queue"):
		return _goods_fail("production commodity confirmation did not receive accepted commodity.queue")
	if not _chapter_expect(_goods_queue_size() == queue_before + 1 and not _goods_has_install(mode), "accepted confirmation only appends one pending action; it is not already installation success"):
		return false
	_goods_queues.append({"batch": _loop_batch(), "mode": mode, "card_instance_id": expected.card_instance_id, "product_id": _goods_product, "expected_ui_binding": expected, "actual_receipts": _loop_receipts.slice(start), "native_consumed": false})
	return true


func _goods_select_owned_card(widget: Control, face: Control, expected: Dictionary) -> bool:
	if not is_instance_valid(widget) or not is_instance_valid(face) or not widget.has_signal("activated"):
		return false
	var card_id := str(expected.get("card_instance_id", ""))
	var queue_before := _goods_queue_size()
	var trace_start := _input_trace.size()
	var observed := {"activated": 0, "card_instance_id": ""}
	var on_activated := func(payload: Dictionary) -> void:
		observed["activated"] = int(observed["activated"]) + 1
		observed["card_instance_id"] = str(payload.get("instance_id", ""))
	widget.connect("activated", on_activated)
	# Production activates inventory on mouse-down and immediately redraws its
	# row. Use the existing normal Input down/release gesture; the old face can
	# retire before release. Never manufacture Button.pressed or emit a signal.
	var original_gesture_ok := await _loop_click(face, "normal_goods_owned_card_select", false)
	if is_instance_valid(widget) and widget.is_connected("activated", on_activated):
		widget.disconnect("activated", on_activated)
	var trace: Dictionary = _input_trace.back() if _input_trace.size() == trace_start + 1 else {}
	var selected := _screen.get("_selected_commodity_item") as Dictionary
	var popup_value: Variant = _screen.get("_region_popup")
	var popup_live := is_instance_valid(popup_value) and popup_value is Control and (popup_value as Control).is_visible_in_tree()
	var exact_live_target := false
	var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	for row in (choices.get_children() if is_instance_valid(choices) else []):
		for child in row.get_children():
			if child is OptionButton and (child as OptionButton).is_visible_in_tree():
				for index in range((child as OptionButton).item_count):
					if (child as OptionButton).get_item_metadata(index) == expected:
						exact_live_target = true
	var own_card_still_available := false
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for row in facts.get("commodity_inventory", []) as Array:
		if row is Dictionary and str((row as Dictionary).get("instance_id", "")) == card_id and not bool((row as Dictionary).get("locked", true)):
			own_card_still_available = true
	var retired := not is_instance_valid(face) or not face.is_inside_tree() or face.is_queued_for_deletion()
	var verified := (
		str(trace.get("purpose", "")) == "normal_goods_owned_card_select"
		and str(trace.get("route", "")) == "normal_Input.parse_input_event"
		and bool(trace.get("live_hover_and_lease_before_down", false))
		and int(trace.get("mouse_down", 0)) == 1
		and bool(trace.get("mouse_release_dispatched", false))
		and int(observed["activated"]) == 1 and str(observed["card_instance_id"]) == card_id
		and not card_id.is_empty() and str(selected.get("instance_id", "")) == card_id
		and str(_screen.get("_current_action_mode")) == "commodity_info"
		and (_screen.get("_pending_confirm_binding") as Dictionary).is_empty()
		and popup_live and exact_live_target and own_card_still_available
		and _goods_queue_size() == queue_before and (original_gesture_ok or retired)
	)
	# Preserve observed down/up/pressed counts. This narrow exception proves
	# only selection; queue, lock, Native consumption and sale remain mandatory.
	_goods_selection_proofs.append({"batch": _loop_batch(), "card_instance_id": card_id, "mode": str(expected.get("commodity_mode", "")), "actual_activated": observed, "original_gesture_ok": original_gesture_ok, "original_face_retired": retired, "actual_mouse_down": trace.get("mouse_down"), "actual_mouse_up": trace.get("mouse_up"), "normal_mouse_release_dispatched": trace.get("mouse_release_dispatched", false), "actual_button_pressed": trace.get("pressed"), "actual_selected_instance_id": str(selected.get("instance_id", "")), "actual_mode": str(_screen.get("_current_action_mode")), "actual_popup_live": popup_live, "actual_exact_target_visible": exact_live_target, "actual_native_card_still_available": own_card_still_available, "actual_queue_unchanged": _goods_queue_size() == queue_before, "selection_only_verified": verified})
	return verified


func _loop_wait_receipt(start: int, kind: String, id: String = "") -> bool:
	var accepted := await super._loop_wait_receipt(start, kind, id)
	if not accepted or kind != "maintenance.finish":
		return accepted
	# A local Finish can be accepted while the other seats still need maintenance
	# ticks. Wait for publication here so the outer loop cannot submit it again.
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	var resumed := false
	while Time.get_ticks_msec() < deadline:
		var phase := _loop_phase()
		var publication := _flow.call("projection_publication_snapshot") as Dictionary
		if phase == "failed" or not str(publication.get("fault_reason", "")).is_empty():
			return _goods_fail("accepted maintenance Finish encountered a failed publication")
		var steps := _screen.call("screen_projection_steps_snapshot") as Dictionary
		var ready: bool = not bool(publication.get("pending", false)) and not bool(steps.get("input_hold", false))
		if ready and phase in ["submission", "settled"]:
			return true
		if ready and not resumed and str(_runtime.call("phase")) == "maintenance" \
				and int(_flow.get("_effective_playtest_pace_multiplier")) == 0:
			var pace := _screen.get("_pacing_state") as Dictionary
			if int(pace.get("effective_multiplier", -1)) == 0:
				if not await _loop_set_speed("Speed1xButton", 1):
					return _goods_fail("normal 1x input could not resume remaining maintenance")
				resumed = true
		await process_frame
	return _goods_fail("accepted maintenance Finish did not reach the next published phase")


func _goods_lock_and_resolve(purpose: String, require_income: bool) -> bool:
	if not await _goods_wait_for_input_publication("submission lock"):
		return false
	var actor := str(_runtime.call("local_player_id"))
	var batch := _loop_batch()
	var before := (_runtime.get("_asset_state") as Dictionary).duplicate(true)
	var completed := (_goods_private(actor).get("completed_gdp_milli", {}) as Dictionary).duplicate(true)
	var button := _visible_button("LockButton")
	var start := _loop_receipts.size()
	if button == null or not await _loop_click(button, "normal_goods_" + purpose + "_lock") or not await _loop_wait_receipt(start, "submission.lock"):
		return _goods_fail("actual submission lock was rejected: " + purpose)
	var locked := (_runtime.get("_asset_state") as Dictionary).duplicate(true)
	var own_locked := (locked.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
	if not _chapter_expect(own_locked.get("frozen_gdp_milli", {}) == completed, "the real AssetCore lock binds the exact completed-sale GDP quote once"):
		return false
	if require_income and not _chapter_expect(int(completed.get(_goods_color, 0)) >= GoodsAsset.DEFAULT_GDP_MILLI_PER_ASSET, "GDP was earned before lock, not injected or added to its snapshot after lock"):
		return false
	if not await _loop_set_speed("Speed4xButton", 4) or not await _loop_wait_batch_resolved(batch) or not await _loop_set_speed("PauseButton", 0):
		return _goods_fail("actual commodity/public batch did not settle within the bounded phase budget")
	var after := (_runtime.get("_asset_state") as Dictionary).duplicate(true)
	var refresh_count := 0
	for receipt in after.get("receipts", []) as Array:
		if str(receipt.get("operation_id", "")) == "refresh_assets_after_batch" and bool(receipt.get("accepted", false)):
			refresh_count += 1
	if not _chapter_expect(bool(after.get("refresh_applied", false)) and refresh_count == 1, "actual batch refresh is recorded exactly once"):
		return false
	var own_after := (after.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
	if require_income:
		var expected_refresh := GoodsAsset.refresh_assets_after_batch(after.duplicate(true))
		var own_before := (before.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
		var conversion := int(after.get("gdp_milli_per_asset", 0))
		var exact_delta := conversion > 0
		for color in (own_after.get("assets", {}) as Dictionary).keys():
			var milli := int((own_before.get("remainders_milli", {}) as Dictionary).get(color, 0)) + int(completed.get(color, 0))
			var earned := mini(int(milli / maxi(1, conversion)), int(after.get("max_asset_refresh_per_color_per_batch", GoodsAsset.MAX_ASSET_REFRESH_PER_COLOR_PER_BATCH)))
			var expected_assets := mini(GoodsAsset.ASSET_CAP, int((own_before.get("assets", {}) as Dictionary).get(color, 0)) + earned)
			exact_delta = exact_delta and int((own_after.get("assets", {}) as Dictionary).get(color, -1)) == expected_assets and int((own_after.get("remainders_milli", {}) as Dictionary).get(color, -1)) == milli % maxi(1, conversion)
		if not _chapter_expect(exact_delta and int((own_after.get("assets", {}) as Dictionary).get(_goods_color, 0)) >= 1 and not bool(expected_refresh.get("accepted", true)) and str(expected_refresh.get("reason_code", "")) == "refresh_already_applied", "real post-batch assets/remainders exactly follow frozen GDP; pure double-refresh quote rejects already applied authority state"):
			return false
		_goods_refresh_proof = {"batch": batch, "completed_before_lock": completed, "frozen_at_lock": own_locked.get("frozen_gdp_milli"), "actual_before_assets": ((before.get("players", {}) as Dictionary).get(actor, {}) as Dictionary).get("assets"), "actual_after_assets": own_after.get("assets"), "refresh_receipt_count": refresh_count, "double_refresh_quote_reason": expected_refresh.get("reason_code"), "quote_did_not_write_authority": true}
	_goods_batches.append({"purpose": purpose, "batch": batch, "frozen_gdp_milli": own_locked.get("frozen_gdp_milli"), "after_assets": own_after.get("assets"), "refresh_receipt_count": refresh_count})
	_goods_record("full_batch_" + purpose)
	return _goods_goal_pending()


func _goods_verify_consumes() -> bool:
	var actor := str(_runtime.call("local_player_id"))
	var native := ((_runtime.get("_dbg_by_player") as Dictionary).get(actor) as Object).call("core_authority_snapshot") as Dictionary
	var state := native.get("state", {}) as Dictionary
	var used: Dictionary = {}
	for queue in _goods_queues:
		var matches: Array = []
		for history in state.get("commodity_install_history", []) as Array:
			var card: Dictionary = history.get("expected_card", {})
			var transition: Dictionary = history.get("transition", {})
			if card.get("instance_id") == queue.card_instance_id and transition.get("remove") == true:
				matches.append((history as Dictionary).duplicate(true))
		if not _chapter_expect(matches.size() == 1 and not used.has(queue.card_instance_id), "each actual queued commodity identity is consumed exactly once by the real Native ledger"):
			return false
		used[queue.card_instance_id] = true
		queue["native_consumed"] = true
		_goods_native_consumes.append(matches[0])
	return _chapter_expect(used.size() == 2, "the pair consumes two independently acquired native cards, not a copied identity")


func _goods_verify_sale() -> bool:
	var actor := str(_runtime.call("local_player_id"))
	var view := _goods_private(actor)
	var sales: Array = []
	for row in view.get("sale_receipts", []) as Array:
		if row.get("seller_owner_id") == actor and row.get("product_id") == _goods_product and int(row.get("quantity_quanta", 0)) > 0 and int(row.get("gdp_milli", 0)) > 0:
			sales.append((row as Dictionary).duplicate(true))
	if not _chapter_expect(not sales.is_empty() and int((view.get("completed_gdp_milli", {}) as Dictionary).get(_goods_color, 0)) >= GoodsAsset.DEFAULT_GDP_MILLI_PER_ASSET, "positive actual SaleReceipt and seller completed GDP are produced by true world ticks"):
		return false
	var matched_stock := false
	for stock in view.get("stocks", []) as Array:
		if stock.get("product_id") != _goods_product:
			continue
		matched_stock = true
		if not _chapter_expect(int(stock.get("produced_quanta", 0)) > 0 and int(stock.get("sold_quanta", 0)) > 0 and int(stock.get("produced_quanta", -1)) == int(stock.get("available_quanta", 0)) + int(stock.get("sold_quanta", 0)) + int(stock.get("destroyed_quanta", 0)), "real produced stock is conserved across sale consumption and remaining inventory"):
			return false
	if not _chapter_expect(matched_stock, "actual product stock exists; an empty stock array cannot satisfy conservation vacuously"):
		return false
	_goods_sale_proof = {"world_tick": view.get("world_tick"), "stocks": view.get("stocks"), "sample_actual_sale_receipts": sales.slice(0, 4), "actual_sale_receipt_count": sales.size(), "seller_completed_gdp_milli": view.get("completed_gdp_milli"), "seller_total_gdp_milli": view.get("gdp_totals_milli"), "actual_native_consumptions": _goods_native_consumes}
	return true


func _goods_observe_ai() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var local := str(_runtime.call("local_player_id"))
	for actor in _runtime.get("_player_ids") as Array:
		if actor == local:
			continue
		var native := ((_runtime.get("_dbg_by_player") as Dictionary).get(actor) as Object).call("core_authority_snapshot") as Dictionary
		var state := native.get("state", {}) as Dictionary
		var view := _goods_private(str(actor))
		var consumed: Array = []
		for history in state.get("commodity_install_history", []) as Array:
			if (history.get("transition", {}) as Dictionary).get("remove") == true:
				var card := history.get("expected_card", {}) as Dictionary
				var has_claim := false
				for claim in state.get("commodity_claim_history", []) as Array:
					if claim.get("commodity_instance_id") == card.get("instance_id") and not str(claim.get("track_instance_id", "")).is_empty() and not str(claim.get("claim_receipt_id", "")).is_empty():
						has_claim = true
				if has_claim and card.get("owner_player_id") == actor:
					consumed.append((history as Dictionary).duplicate(true))
		var sales: Array = []
		for sale in view.get("sale_receipts", []) as Array:
			if sale.get("seller_owner_id") == actor and int(sale.get("quantity_quanta", 0)) > 0 and int(sale.get("gdp_milli", 0)) > 0:
				sales.append((sale as Dictionary).duplicate(true))
		if consumed.size() >= 2 and not sales.is_empty():
			result.append({"actor_id": actor, "actual_claim_history_count": (state.get("commodity_claim_history", []) as Array).size(), "actual_claim_backed_native_consumptions": consumed.slice(0, 4), "actual_installations": view.get("installations"), "sample_actual_seller_sale_receipts": sales.slice(0, 4), "seller_gdp_milli": view.get("gdp_totals_milli"), "authority_read_for_after_action_assertions_only": true, "rival_private_data_used_to_choose_human_actions": false})
	return result


func _goods_record(stage: String) -> void:
	var view := _goods_private(str(_runtime.call("local_player_id")))
	_goods_timeline.append({"stage": stage, "batch": _loop_batch(), "phase": _loop_phase(), "world_tick": view.get("world_tick"), "product_id": _goods_product, "region_id": _goods_region, "owned_commodity_count": _goods_owned_cards().size(), "installations": view.get("installations"), "stocks": view.get("stocks"), "completed_gdp_milli": view.get("completed_gdp_milli"), "local_assets": _chapter_local_assets(), "wall_msec": Time.get_ticks_msec() - _started_msec})


func _goods_fail(message: String) -> bool:
	_fail(message)
	return false


func _loop_on_receipt(receipt: Dictionary) -> void:
	super._loop_on_receipt(receipt)
	if not _goods_observe_reset_genesis or not bool(receipt.get("accepted", false)) or str(receipt.get("intent_kind", "")) != "new_game.start":
		return
	# This is the actual synchronous publication of the completed new-game
	# transaction, before the next process tick lets AI acquire or lock again.
	# Reads only: never pause AI, clear a ledger or replace a player snapshot.
	var core := _goods_core()
	var views: Array[Dictionary] = []
	for actor in _runtime.get("_player_ids") as Array:
		var view := _goods_private(str(actor))
		var inventory := view.get("inventory", {}) as Dictionary
		views.append({"actor_id": actor, "accepted": view.get("accepted", false), "actual_card_count": (inventory.get("cards", []) as Array).size(), "actual_owned_count": inventory.get("owned_count", -1), "actual_free_slots": inventory.get("free_slots", -1), "actual_opening_count": inventory.get("opening_count", -1), "actual_installation_count": (view.get("installations", []) as Array).size(), "actual_stock_count": (view.get("stocks", []) as Array).size(), "actual_sale_receipt_count": (view.get("sale_receipts", []) as Array).size(), "actual_lock_count": (view.get("locks", []) as Array).size(), "actual_gdp_totals_milli": view.get("gdp_totals_milli", {}), "actual_completed_gdp_milli": view.get("completed_gdp_milli", {})})
	_goods_reset_genesis = {"actual_accepted_start_receipt": receipt.duplicate(true), "core_instance_id": core.get_instance_id() if is_instance_valid(core) else 0, "session_id": _runtime.get("_v076_commodity_session"), "all_owner_economic_counts_at_start_publication": views, "same_call_before_next_process_tick": true}


func _goods_verify_fresh_reopen() -> bool:
	if not await _chapter_open_from_root_menu():
		return false
	_goods_observe_reset_genesis = true
	# The replay creates a new Main and must wait for its first playable input.
	_loop_first_pause_pending = true
	var started := await _chapter_start_selected()
	_goods_observe_reset_genesis = false
	if not started:
		return false
	var fresh := _goods_core()
	if not _chapter_expect(is_instance_valid(fresh) and fresh.get_instance_id() != _goods_core_instance and int(_goods_reset_genesis.get("core_instance_id", 0)) == fresh.get_instance_id(), "reopen constructs and observes a genuinely fresh economy instance; match/seed strings are not a cache reset substitute"):
		return false
	var owners := _goods_reset_genesis.get("all_owner_economic_counts_at_start_publication", []) as Array
	var cleared := owners.size() == (_runtime.get("_player_ids") as Array).size() and not owners.is_empty()
	for view in owners:
		cleared = cleared and bool(view.get("accepted", false))
		for field in ["actual_card_count", "actual_owned_count", "actual_opening_count", "actual_installation_count", "actual_stock_count", "actual_sale_receipt_count", "actual_lock_count"]:
			cleared = cleared and int(view.get(field, -1)) == 0
		cleared = cleared and int(view.get("actual_free_slots", -1)) == 5
		for field in ["actual_gdp_totals_milli", "actual_completed_gdp_milli"]:
			var values := view.get(field, {}) as Dictionary
			cleared = cleared and values.size() == GoodsProfile.COLORS.size()
			for value in values.values():
				cleared = cleared and int(value) == 0
	if not _chapter_expect(cleared and (_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "fresh same chapter keeps saved completion but carries no prior inventory/stock/sale/GDP/lock ledger"):
		return false
	_goods_reset_proof = {"old_core_instance_id": _goods_core_instance, "fresh_core_instance_id": fresh.get_instance_id(), "old_session_id": _goods_session, "fresh_session_id": _runtime.get("_v076_commodity_session"), "actual_new_game_publication_genesis": _goods_reset_genesis, "new_ai_actions_after_genesis_allowed": true, "same_existing_chapter_seed": true, "old_economic_ledgers_absent": cleared, "actual_saved_progress_preserved": true, "cross_process_game_Save_import_claimed": false}
	return true


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if _goods_verified and _failures.is_empty() and _chapter_status == "PASS":
		if not await _goods_verify_fresh_reopen():
			_chapter_status = "FAIL"
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var trace: Array = []
	for row in _input_trace:
		var limited := {"purpose": row.get("purpose"), "route": row.get("route"), "mouse_down": row.get("mouse_down"), "mouse_up": row.get("mouse_up"), "pressed": row.get("pressed"), "ok": row.get("ok"), "wall_msec": row.get("wall_msec")}
		for field in ["wheel_index", "wheel_pressed", "wheel_released", "actual_scroll_before", "actual_scroll_after", "actual_gesture_index"]:
			if row.has(field):
				limited[field] = row[field]
		trace.append(limited)
	var manifest := {"schema": "V076NaturalSecondChapterCommodityChainCaptureV1", "status": _chapter_status, "evidence_class": "PRODUCTION_MAIN_SECOND_CHAPTER_REAL_GOODS_NORMAL_POINTER_AUTOMATION", "main_scene": MAIN_SCENE, "chapter_id": SECOND_ID, "window_size": _chapter_visual_size, "candidate_policy": GoodsProfile.PROFILE_ID, "natural_gameplay_automation": true, "human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "os_input_count": 0, "video_count": 0, "native_diagnostic_capture_count": 0, "small_viewport_stills": _chapter_stills, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_preparation_batches": 8, "bounded_ai_response_batches": 2, "product_id": _goods_product, "primary_color": _goods_color, "same_region_id": _goods_region, "real_goods_chain_verified": _goods_verified, "actual_visible_supply": _goods_supply, "actual_track_pointer_geometry": _goods_track_pointer_diagnostics, "actual_free_claims": _goods_claims, "actual_install_queues": _goods_queues, "actual_commodity_selection_proofs": _goods_selection_proofs, "actual_goal_pending_diagnostics": _goods_goal_diagnostics, "actual_batches": _goods_batches, "actual_sale_and_stock": _goods_sale_proof, "actual_batch_gdp_refresh": _goods_refresh_proof, "actual_ai_claim_install_sale_response": _goods_ai_proof, "actual_second_start_readonly_diagnostics": _goods_start_diagnostics, "actual_same_chapter_fresh_reset": _goods_reset_proof, "original_unchanged_goal": {"ordinary_sole_purchase": _second_purchase, "ordinary_owned_card_id": _second_card_id, "draw_batch": _second_draw_batch, "hand_visible_batch": _second_hand_visible_batch, "completion": _second_completion, "actual_paid_resolution": _second_resolution_evidence, "actual_changes": _second_paid_changes, "actual_lifecycle": _second_lifecycle}, "actual_saved_progress": _chapter_first_progress, "actual_fresh_main_progress_readback": _second_reloaded_progress, "goods_timeline": _goods_timeline, "normal_pointer_input_trace": trace, "failures": _failures, "limits": ["automation is not human fun or dynamic visual acceptance", "AI observations are after-action proof only; no rival hidden data informs human choices", "same-instance joint checkpoints are not cross-process game saves", "source-backed supply predictions are not actual acquisitions", "candidate rates/window/layout remain provisional and standard mode remains legacy"]}
	var encoded := JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("goods-chain JSON exceeds the existing 192 KiB cap")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite a goods-chain manifest")
			_chapter_status = "FAIL"
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("small E goods-chain manifest cannot be written")
				_chapter_status = "FAIL"
			else:
				file.store_string(encoded)
				file.close()
	print("V076_NATURAL_SECOND_GOODS|status=%s|checks=%d|passed=%d|goods_claims=%d|goods_queues=%d|real_sale=%s|AI=%d|bytes=%d|root=%s|human_fun_proven=false" % [_chapter_status, _chapter_checks, _chapter_passed_checks, _goods_claims.size(), _goods_queues.size(), str(_goods_verified), _goods_ai_proof.size(), encoded.to_utf8_buffer().size(), _capture_root])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _goods_verified and _failures.is_empty() else 1)
