extends "res://tests/v076_natural_card_detail_readability_capture.gd"

## Fresh production Main -> real chapter selector -> first chapter -> Pause.
## One own visible normal-track purchase and optional existing free commodity.
## No direct Flow submits, Core intents/commits, card/resource injections,
## full-batch replay, desktop input, build, or realtime video recording.
const CashAuthoritySource := preload("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
const ActualTrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const LifecycleIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const PURCHASE_REPORT_LIMIT := 65536

var _price_checks := 0
var _price_status := "INCOMPLETE"
var _price_views: Array[Dictionary] = []
var _resting_balances: Array[Dictionary] = []
var _price_transactions: Array[Dictionary] = []
var _price_hover_trace: Array[Dictionary] = []
var _price_actual_intents: Array[Dictionary] = []
var _price_actual_lifecycle: Array[Dictionary] = []
var _price_stills: Array[Dictionary] = []
var _price_before: Dictionary = {}
var _price_after: Dictionary = {}
var _price_commodity_coverage := {"covered": false, "reason": "not_attempted"}
var _price_cash: RefCounted
var _price_core: RefCounted
var _price_port: RefCounted


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 90000
	_loop_phase_budget_ms = 10000
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	var requested := _loop_argument("--loop-window", "1600x960")
	if requested not in ["1600x960", "1280x800"]:
		_fail("purchase window must be 1600x960 or 1280x800")
		await _finish()
		return
	_chapter_visual_size = Vector2i(1280, 800) if requested == "1280x800" else Vector2i(1600, 960)
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("explicit guarded E evidence path required")
		_capture_root = ""
		await _finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("real UI hover and pointer purchase require a headed viewport")
		await _finish()
		return
	if FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("refusing to overwrite an existing evidence manifest")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("evidence directory unavailable")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main scene unavailable")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	# Inherit the FBFE actual Tab/follow_focus scroll path, not the old offscreen
	# direct selector attempt. These methods use normal Input events only.
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu() or not await _chapter_start_selected():
		await _finish()
		return
	var viewer_id := str(_runtime.call("local_player_id"))
	_price_cash = (_runtime.get("_cash_by_player") as Dictionary).get(viewer_id) as RefCounted
	_price_core = _runtime.get("_track_core") as RefCounted
	_price_port = _runtime.get("_track_port") as RefCounted
	if not _price_expect(_price_cash != null and _price_core != null and _price_port != null, "formal own cash/track/port authorities are bound"):
		await _finish()
		return
	_screen.connect("application_intent_requested", _price_observe_actual_intent)
	_flow.connect("deck_lifecycle_presentation_receipt_ready", _price_observe_actual_lifecycle)
	_price_before = _price_read_state()
	await _check_resting_track_balance("opening", int(_price_before.credits))
	_price_expect(int(_price_before.get("credits", -1)) == 24, "normal first-chapter own cash begins at the actual 24 credits")
	_price_expect(_loop_phase() == "submission" and int((_screen.get("_pacing_state") as Dictionary).get("effective_multiplier", -1)) == 0, "real Pause preserves the normal chapter genesis action window")
	var chapter_view := _screen.get("_v075_snapshot") as Dictionary
	var end_progress := _screen.find_child("PublicEndProgressLabel", true, false) as Label
	var chapter_goal := _chapter_coordinator.get("_goal_text") as Label
	var goal_layout := _chapter_coordinator.get("_goal_readable_layout") as Control
	var goal_toggle: Button
	if is_instance_valid(goal_layout):
		goal_toggle = goal_layout.find_child("ChapterGoalToggleButton", true, false) as Button
	var chapter_title := str(ChapterCatalog.definition(FIRST_ID).get("title", ""))
	_price_expect(not chapter_view.has("standard_end_progress_state"),
		"the real first-chapter player projection exposes no standard end-progress state")
	_price_expect(end_progress != null and not end_progress.is_visible_in_tree(),
		"the standard end-progress label stays hidden on the actual chapter table")
	_price_expect(_loop_control_live(goal_toggle) and chapter_goal != null and not chapter_title.is_empty()
		and goal_toggle.text.begins_with(chapter_title) and chapter_goal.text.begins_with(chapter_title + "\n")
		and not bool(_screen.call("_planet_first_candidate_enabled")),
		"the original default-layout chapter goal remains fully visible and reachable without a standard progress overlay")
	_validate_actual_track_seals("before_any_purchase")
	var ordinary := _find_actual_track_source("normal_card")
	if not _price_expect(not ordinary.is_empty(), "current own visible segment has a real live claimable ordinary offer"):
		_price_status = "BLOCKED_NO_ORDINARY_IN_ACTUAL_GENESIS"
		await _finish()
		return
	if not await _buy_actual_source(ordinary, false):
		await _finish()
		return
	var commodity := _find_actual_track_source("commodity_card")
	if commodity.is_empty():
		_price_commodity_coverage = {"covered": false, "reason": "no_existing_live_claimable_commodity_in_actual_own_segment; no random waits or supply injection"}
	else:
		_price_commodity_coverage = {"covered": await _buy_actual_source(commodity, true), "reason": "optional_actual_visible_free_commodity_comparison"}
	_price_after = _price_read_state()
	_price_expect(_loop_phase() == "submission" and int(_price_after.get("batch", -1)) == int(_price_before.get("batch", -2)), "purchases stay in the same paused legal action window")
	_price_expect(_chapter_local_assets() == _price_before.get("assets", {}) and _loop_plays.is_empty() and _loop_resolutions.is_empty(), "no asset grants/card plays/batch or battle resolution were used")
	_price_expect(_chapter_snapshot().get("progress", {}) == _price_before.get("progress", {}), "purchase verification does not manufacture chapter completion or progress")
	_price_status = "PASS" if _failures.is_empty() else "FAIL"
	await _finish()


func _find_actual_track_source(kind: String) -> Dictionary:
	var rail := _screen.get("_track_rail") as Control
	if rail == null:
		return {}
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var own_items := ((snapshot.get("unified_track", {}) as Dictionary).get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
	for child in rail.get_children():
		if not (child is Control) or not child.has_method("payload") or not _loop_control_live(child as Control):
			continue
		var payload: Dictionary = child.call("payload")
		if str(payload.get("card_kind", "")) != kind or not bool(payload.get("claimable", false)):
			continue
		for item_variant in own_items:
			var item := item_variant as Dictionary
			if str(item.get("instance_id", "")) == str(payload.get("instance_id", "")) and str(item.get("card_kind", "")) == kind and bool(item.get("claimable", false)):
				return {"control": child, "actual_payload": payload.duplicate(true), "canonical_item": item.duplicate(true)}
	return {}


func _buy_actual_source(candidate: Dictionary, commodity: bool) -> bool:
	var control := candidate.get("control") as Control
	var item := candidate.get("canonical_item", {}) as Dictionary
	var payload := candidate.get("actual_payload", {}) as Dictionary
	var source_id := str(item.get("instance_id", ""))
	var before_state := _price_read_state()
	var before_core := _price_authority_state()
	var before_journal := _price_port.call("capture_receipt_journal_v1") as Dictionary
	var before_cash := _price_cash.call("capture_checkpoint_v1") as Dictionary
	var before_source_quote := _price_cash.call("normal_card_cash_quote_v1") as Dictionary
	var title := control.get("_title") as Label
	var cost := control.get("_meta") as Label
	if not _price_expect(title != null and cost != null and not title.text.is_empty(), "selected real track button has visible name and acquisition text"):
		return false
	var price_quote := payload.get("normal_card_cash_quote", {}) as Dictionary
	var name_text := title.text
	var cost_text := cost.text
	var tooltip := control.tooltip_text
	_price_measure_track_label(title, name_text, control, "own track card name")
	_price_measure_track_label(cost, cost_text, control, "own track acquisition fee")
	if commodity:
		_price_expect(price_quote.is_empty(), "actual commodity payload has no ordinary cash-price quote")
		_price_expect(tooltip.contains("商品库存"), "actual commodity tooltip explains its inventory destination")
	else:
		_price_expect(price_quote == before_source_quote and _price_cash.call("capture_checkpoint_v1") == before_cash, "button quote equals the real own CashParticipant getter without mutating checkpoint")
		_price_expect(int(price_quote.get("cash_price", -1)) == CashAuthoritySource.CashParticipant.NORMAL_CARD_PURCHASE_CASH_PRICE and int(price_quote.get("cash_price", -1)) == 1, "actual displayed price uses the shared current authority constant of one cash")
		_price_expect(int(price_quote.get("credits_remaining", -1)) == int(before_cash.get("credits", -2)) and int(before_cash.get("credits", -1)) == 24, "actual offer exposes its own initial 24 credits")
		_price_expect(cost_text.contains("现金 %d" % int(price_quote.get("cash_price", -1))) and tooltip.contains("余款 %d" % int(before_cash.get("credits", -1))) and tooltip.contains("弃牌堆") and tooltip.contains("洗牌抽回") and tooltip.contains("打出资产费另计"), "real visible button/tooltip explain cash price, credits and discard-before-draw route")
	var hovered := await _hover_actual_offer(control, source_id, commodity)
	if not hovered:
		return false
	var action_title := _screen.find_child("CurrentActionTitle", true, false) as Label
	var action_details := _screen.find_child("CurrentActionDetails", true, false) as Label
	_price_expect(action_title != null and action_details != null and action_title.is_visible_in_tree() and action_details.is_visible_in_tree(), "current action preview uses actual visible player Labels")
	if action_details != null:
		_price_expect(action_details.text.contains("免费取得" if commodity else "现金 %d（余款 %d）" % [int(price_quote.get("cash_price", -1)), int(before_cash.get("credits", -1))]) and action_details.text.contains("商品库存" if commodity else "弃牌堆，之后洗牌抽回"), "real hover makes current action cost and acquisition destination readable before purchase")
	_price_views.append({"kind": "commodity_card" if commodity else "normal_card", "source_instance_id": source_id, "own_definition_id": item.get("card_definition_id"), "actual_name_label": name_text, "actual_fee_label": cost_text, "actual_tooltip": tooltip, "actual_price_quote": price_quote, "actual_cash_source_quote": before_source_quote if not commodity else {}, "current_action_title": action_title.text if action_title != null else "", "current_action_details": action_details.text if action_details != null else "", "actual_button_rect": str(control.get_global_rect())})
	if not commodity:
		await _price_small_still("ordinary_price_preview_before_click")
	# Exercise pure preview removal and reopening with normal mouse motion.
	_push_mouse_motion(Vector2(-32, -32), Vector2.ZERO)
	await _frames(4)
	_price_expect(str(_screen.get("_track_purchase_hover_source_id")).is_empty() and str(_screen.get("_current_action_mode")) == "idle", "actual mouse exit clears only the pure purchase preview")
	_price_expect(_price_read_state() == before_state and _price_cash.call("capture_checkpoint_v1") == before_cash, "hover/exit have not bought/reserved cards or changed game authority/progress")
	if not await _hover_actual_offer(control, source_id, commodity):
		return false
	var feed := _screen.find_child("PublicActionFeed", true, false) as RichTextLabel
	if not _price_expect(feed != null and feed.is_visible_in_tree() and feed.get_global_rect().has_area(), "the public action feed is on the chapter table"):
		return false
	var feedback_sequence := int(_screen.get("_local_feedback_sequence"))
	var feed_before := feed.get_parsed_text()
	var receipt_start := _loop_receipts.size()
	var intent_start := _price_actual_intents.size()
	var lifecycle_start := _price_actual_lifecycle.size()
	var destination := "commodity_inventory" if commodity else "discard"
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var before_ids: Array[String] = []
	for card_variant in facts.get(destination, []) as Array:
		before_ids.append(str((card_variant as Dictionary).get("instance_id", "")))
	var click_source := item.duplicate(true)
	click_source["_loop_destination_ids_before"] = before_ids
	var observer_id := ""
	var observer_before := ""
	if not commodity:
		for seat in _runtime.call("player_ids") as Array:
			if not str(seat).is_empty() and seat != _runtime.call("local_player_id"):
				observer_id = str(seat)
				break
		observer_before = _price_observer_projection(observer_id)
		if not _price_expect(not source_id.is_empty() and not observer_before.is_empty() and not observer_before.contains(source_id),
			"another registered viewer has a valid projection that excludes the buyer's ordinary offer before the click"):
			return false
	var clicked := await _loop_click(control, "human_track_purchase_price_%s" % ("commodity" if commodity else "ordinary"), false, "", {}, click_source, receipt_start)
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 8000)
	var transition: Dictionary = {}
	while Time.get_ticks_msec() < deadline:
		transition = _loop_purchase_commit_evidence(click_source, receipt_start)
		if bool(transition.get("verified", false)) or _new_acquisition_receipts(receipt_start).size() > 0:
			break
		await process_frame
	await _frames(4)
	transition = _loop_purchase_commit_evidence(click_source, receipt_start)
	var after_core := _price_authority_state()
	var after_journal := _price_port.call("capture_receipt_journal_v1") as Dictionary
	var after_cash := _price_cash.call("capture_checkpoint_v1") as Dictionary
	var acquisition_rows := _new_acquisition_receipts(receipt_start)
	var actual_intents := _actual_matching_intents(intent_start, source_id)
	var actual_intake := _actual_matching_intakes(lifecycle_start, source_id)
	if not commodity:
		var owned_id := str(actual_intake[0].get("card_instance_id", "")) if actual_intake.size() == 1 else ""
		var observer_after := _price_observer_projection(observer_id)
		if not _price_expect(not owned_id.is_empty() and owned_id != source_id and not observer_after.is_empty()
				and not observer_before.contains(owned_id) and not observer_after.contains(source_id) and not observer_after.contains(owned_id),
			"the same observer projection exposes neither the buyer's track instance nor the new personal card after purchase"):
			return false
	await _frames(3)
	await RenderingServer.frame_post_draw
	var public_feedback := _check_purchase_feedback(item, commodity, feedback_sequence, feed_before, feed)
	var records := _new_own_acquisition_records(before_core, after_core, actual_intake)
	var composite := _actual_matching_composite(after_journal, records)
	_price_expect(clicked, "one real pointer purchase receives the existing normal GUI/retired-source transaction evidence")
	_price_expect(acquisition_rows.size() == 1 and bool((acquisition_rows[0] as Dictionary).get("accepted", false)), "one real card click produces exactly one accepted application track.acquire receipt")
	_price_expect(actual_intents.size() == 1 and str(actual_intents[0].get("intent_kind", "")) == "track.acquire", "real player Screen emits one actual typed intent bound to this owned source ID")
	if acquisition_rows.size() == 1 and actual_intents.size() == 1:
		_price_expect(acquisition_rows[0].get("intent_id") == actual_intents[0].get("intent_id")
				and acquisition_rows[0].get("destination_zone") == ("commodity_inventory" if commodity else "personal_discard"),
			"the clicked source's application receipt retains its authoritative destination code")
	_price_expect(actual_intake.size() == 1 and _actual_intake_seal_valid(actual_intake[0]) and str(actual_intake[0].get("target_zone", "")) == ("commodity_inventory" if commodity else "discard"), "one real owner-private CARD_ACQUIRE receipt binds this source to the actual owned destination")
	_price_expect(records.size() == 1 and str((records[0] as Dictionary).get("action_id", "")) == (ActualTrackCore.ACTION_CLAIM_VISIBLE_COMMODITY if commodity else ActualTrackCore.ACTION_PURCHASE_VISIBLE_NORMAL_CARD), "actual Core records exactly one matching own acquisition for the clicked source")
	_price_expect((after_journal.get("composite_receipts", []) as Array).size() == (before_journal.get("composite_receipts", []) as Array).size() + 1 and not composite.is_empty(), "actual acquisition Port adds one matching composite receipt")
	_price_expect(_composite_exact_once(composite, commodity), "actual Port finalizes each required participant exactly once with a valid receipt seal")
	_price_expect(bool(transition.get("verified", false)) and bool(transition.get("source_absent", false)) and bool(transition.get("source_slot_empty", false)), "selected source leaves a real vacant track slot without immediate refill")
	var vacancy := _actual_source_vacancy(int(item.get("local_slot_index", -1)))
	_price_expect(not vacancy.is_empty() and bool(vacancy.get("visible", false)), "the actual production track renders a visible vacancy at the purchased local slot")
	_price_expect(bool(transition.get("destination_new_identity_matches", false)) and str(transition.get("destination_zone", "")) == ("commodity_inventory" if commodity else "personal_discard"), "exactly one matching fresh owned card reaches the authoritative destination")
	var after_state := _price_read_state()
	if commodity:
		_price_expect(after_cash == before_cash and int(after_state.get("credits", -1)) == int(before_state.get("credits", -2)), "actual free commodity acquisition preserves the entire own cash checkpoint")
		_price_expect(int(after_state.get("commodity_count", -1)) == int(before_state.get("commodity_count", -1)) + 1 and int(after_state.get("hand_count", -1)) == int(before_state.get("hand_count", -2)), "free commodity enters its independent inventory without normal hand growth")
	else:
		var delta := int(before_cash.get("credits", -1)) - int(after_cash.get("credits", -1))
		_price_expect(delta == int(price_quote.get("cash_price", -2)) and delta == int(before_source_quote.get("cash_price", -3)) and delta == CashAuthoritySource.CashParticipant.NORMAL_CARD_PURCHASE_CASH_PRICE and int(after_cash.get("credits", -1)) == 23, "actual debit equals both displayed and authoritative quote; own cash is 23")
		_price_expect((after_cash.get("commits", {}) as Dictionary).size() == (before_cash.get("commits", {}) as Dictionary).size() + 1, "actual own cash authority records one new committed debit")
		_price_expect(int(after_state.get("discard_count", -1)) == int(before_state.get("discard_count", -1)) + 1 and int(after_state.get("hand_count", -1)) == int(before_state.get("hand_count", -2)), "ordinary purchase grows discard by one and leaves the current hand unchanged")
	_validate_actual_track_seals("after_commodity" if commodity else "after_ordinary")
	_price_expect(str(_screen.get("_track_purchase_hover_source_id")).is_empty() and not bool(_screen.get("_action_submission_pending")), "real purchase retires its preview marker and pending action normally")
	# Read-only steady frames verify no delayed extra receipt/debit, never replay
	# or directly call the actual transaction APIs from this natural-input test.
	var steady_cash := after_cash.duplicate(true)
	var steady_core := after_core.duplicate(true)
	var steady_journal := after_journal.duplicate(true)
	await _frames(8)
	_price_expect(_price_cash.call("capture_checkpoint_v1") == steady_cash and _price_authority_state() == steady_core and _price_port.call("capture_receipt_journal_v1") == steady_journal and _new_acquisition_receipts(receipt_start).size() == 1 and _actual_matching_intakes(lifecycle_start, source_id).size() == 1, "normal visual/event drain causes no duplicate acquisition or debit")
	_price_transactions.append({"kind": "commodity_card" if commodity else "normal_card", "source_instance_id": source_id, "actual_definition_id": item.get("card_definition_id"), "pointer_click_verified": clicked, "application_receipts": acquisition_rows, "public_purchase_feedback": public_feedback, "actual_screen_intents": actual_intents, "actual_card_acquire_receipts": actual_intake, "new_owned_core_records": records, "actual_port_composite": composite, "actual_source_transition": transition, "actual_vacancy": vacancy, "before": before_state, "after": after_state, "credits_before": before_cash.get("credits"), "credits_after": after_cash.get("credits"), "actual_cash_commit_count_before": (before_cash.get("commits", {}) as Dictionary).size(), "actual_cash_commit_count_after": (after_cash.get("commits", {}) as Dictionary).size(), "direct_transaction_calls": 0})
	await _check_resting_track_balance("after_free" if commodity else "after_paid", int(after_state.credits))
	if not commodity:
		await _price_small_still("ordinary_purchase_vacancy_and_discard")
	return _failures.is_empty()


func _check_purchase_feedback(item: Dictionary, commodity: bool, sequence_before: int, feed_before: String, feed: RichTextLabel) -> Dictionary:
	var action := "取得" if commodity else "购买"
	var destination := "商品库存" if commodity else "弃牌堆"
	var subject := str(_screen.call("_track_item_public_name", item))
	var new_rows: Array[Dictionary] = []
	for entry: Dictionary in _screen.get("_local_public_feedback"):
		var identity := str(entry.get("public_receipt_identity", ""))
		if identity.begins_with("local:") and identity.trim_prefix("local:").to_int() > sequence_before:
			if entry.get("actor_label") == "你" and entry.get("action_label") == action and entry.get("subject_label") == subject:
				new_rows.append(entry)
	if not _price_expect(new_rows.size() == 1, "one newly numbered local public action names the clicked offer"):
		return {}
	var row := new_rows[0]
	_price_expect(row.get("target_label") == destination, "the local action names the player-facing purchase destination")
	# RichTextLabel's parsed text keeps paragraph breaks, irrespective of visual wrapping.
	# Count just this local row prefix so history or another actor cannot supply the evidence.
	var prefix := "你 · %s · %s → %s · " % [action, subject, destination]
	var before_count := ("\n" + feed_before).count("\n" + prefix)
	var after_count := ("\n" + feed.get_parsed_text()).count("\n" + prefix)
	_price_expect(feed.is_visible_in_tree() and after_count == before_count + 1, "the visible feed adds the localized destination to the clicked offer's paragraph")
	var scroll := feed.get_parent() as ScrollContainer
	if not _price_expect(scroll != null and scroll.is_visible_in_tree() and feed.is_finished(), "the actual public feed has completed native text layout inside its ScrollContainer"):
		return {}
	var paragraphs := feed.get_parsed_text().split("\n")
	var queued := _screen.call("_live_owned_card_queue_feedback") as Dictionary
	var leading: Dictionary = row if queued.is_empty() else queued
	var leading_prefix := "%s · %s · %s → %s · " % [
		_screen.call("_bbcode_safe", str(leading.get("actor_label", ""))),
		_screen.call("_bbcode_safe", str(leading.get("action_label", ""))),
		_screen.call("_bbcode_safe", str(leading.get("subject_label", ""))),
		_screen.call("_bbcode_safe", str(leading.get("target_label", ""))),
	]
	var purchase_index := 0 if queued.is_empty() else 1
	_price_expect(paragraphs.size() > purchase_index and paragraphs[0].begins_with(leading_prefix)
		and paragraphs[purchase_index].begins_with(prefix), "the actual leading paragraph preserves pending queue priority and the current purchase order")
	var paragraph_count := feed.get_paragraph_count()
	var paragraph_top := feed.get_paragraph_offset(0)
	var paragraph_end := 0.0
	if paragraph_count > 1:
		paragraph_end = feed.get_paragraph_offset(1)
	else:
		var last_line := feed.get_line_count() - 1
		if not _price_expect(last_line >= 0, "a single actual paragraph has native wrapped lines to measure"):
			return {}
		paragraph_end = feed.get_line_offset(last_line) + feed.get_line_height(last_line)
	var style := feed.get_theme_stylebox("normal")
	var origin := feed.get_global_rect().position
	var inner_scroll := feed.get_v_scroll_bar().value
	var paragraph_y := origin.y + style.get_margin(SIDE_TOP) + paragraph_top - inner_scroll
	var paragraph_bottom := paragraph_y + paragraph_end - paragraph_top
	var vbar := scroll.get_v_scroll_bar()
	# This regression measures vertical clipping. The native standalone layout
	# probe separately checks full rectangles, adjacent panels and target controls.
	var visible := root.get_visible_rect().intersection(scroll.get_global_rect()).intersection(feed.get_global_rect())
	var ancestor: Node = scroll.get_parent()
	while ancestor != null:
		if ancestor is Control and ((ancestor as Control).clip_contents or ancestor is ScrollContainer):
			visible = visible.intersection((ancestor as Control).get_global_rect())
		ancestor = ancestor.get_parent()
	var page_top := origin.y + vbar.value
	var visible_top := maxf(visible.position.y, page_top)
	var visible_bottom := minf(visible.end.y, page_top + vbar.page)
	_price_expect(paragraph_count > 0 and paragraph_end > paragraph_top and visible.has_area()
		and is_zero_approx(vbar.value) and is_zero_approx(inner_scroll)
		and paragraph_y >= visible_top - 0.01 and paragraph_bottom <= visible_bottom + 0.01,
		"the entire first native wrapped paragraph fits vertically inside the real unscrolled feed page")
	return {"public_receipt_identity": row.get("public_receipt_identity"), "sequence_before": sequence_before,
		"target_label": row.get("target_label"), "parsed_prefix": prefix, "matches_before": before_count, "matches_after": after_count,
		"first_paragraph": paragraphs[0], "purchase_paragraph_index": purchase_index, "paragraph_count": paragraph_count,
		"paragraph_offsets": [paragraph_top, paragraph_end], "first_paragraph_vertical_bounds": [paragraph_y, paragraph_bottom],
		"visible_scroll_vertical_bounds": [visible_top, visible_bottom], "ancestor_clipped_scroll_rect": str(visible),
		"remaining_below_first_paragraph": visible_bottom - paragraph_bottom, "geometry_scope": "vertical_native_first_paragraph"}


func _check_resting_track_balance(stage: String, credits: int) -> void:
	_push_mouse_motion(Vector2(8, 10), Vector2.ZERO)
	await _frames(2)
	var heading := _screen.find_child("TrackTitle", true, false) as Label
	var track := _screen.get("_track_rail") as Control
	var outside := not track.get_global_rect().has_point(root.get_mouse_position())
	_price_expect(outside and heading != null and heading.is_visible_in_tree(), "resting table has a visible track heading: " + stage)
	if heading != null:
		_price_expect(heading.text == "统一卡牌轨 · 现金 %d" % credits, "resting track balance matches the account: " + stage)
		_resting_balances.append({"stage":stage, "text":heading.text, "credits":credits, "outside_rail":outside})


func _price_observer_projection(observer_id: String) -> String:
	if observer_id.is_empty() or observer_id == _runtime.call("local_player_id"):
		return ""
	var snapshot := _runtime.call("player_snapshot", observer_id) as Dictionary
	var track := snapshot.get("unified_track", {}) as Dictionary
	var private_deck := snapshot.get("personal_dbg", {}) as Dictionary
	var local := _screen.get("_v075_snapshot") as Dictionary
	if snapshot.get("viewer_id") != observer_id or track.get("viewer_actor_id") != observer_id \
			or private_deck.get("visibility_scope") != "viewer_private" or not (private_deck.get("facts") is Dictionary) \
			or str(snapshot.get("match_id", "")).is_empty() or snapshot.get("match_id") != local.get("match_id") \
			or snapshot.get("phase") != "submission" or snapshot.get("batch_number") != _loop_batch():
		return ""
	# Scan in memory. The report exposes only the assertions, never this viewer's private cards.
	return JSON.stringify(snapshot)


func _hover_actual_offer(control: Control, source_id: String, commodity: bool) -> bool:
	if not is_instance_valid(control) or not _loop_control_live(control):
		_fail("offer is not currently pointer-live")
		return false
	var observed := {"hover": 0}
	var on_hover := func(actual: Dictionary) -> void:
		if str(actual.get("instance_id", "")) == source_id:
			observed["hover"] = int(observed["hover"]) + 1
	control.connect("hover_summary", on_hover)
	_push_mouse_motion(Vector2(-32, -32), Vector2.ZERO)
	await _frames(2)
	_push_mouse_motion(control.get_global_rect().get_center(), Vector2.ZERO)
	await _frames(6)
	var actual_hovered := root.gui_get_hovered_control()
	var ready := is_instance_valid(actual_hovered) and (actual_hovered == control or control.is_ancestor_of(actual_hovered))
	if is_instance_valid(control) and control.is_connected("hover_summary", on_hover):
		control.disconnect("hover_summary", on_hover)
	var preview_matches := str(_screen.get("_track_purchase_hover_source_id")) == source_id and str(_screen.get("_current_action_mode")) == "purchase" and str(_screen.get("_current_action_source_surface")) == "track_hover_preview"
	_price_hover_trace.append({"purpose": "real_commodity_hover" if commodity else "real_ordinary_hover", "route": "Input.parse_input_event mouse motion", "source_instance_id": source_id, "actual_hover_summary_count": observed["hover"], "root_hovered_is_actual_source": ready, "actual_preview_matches": preview_matches, "pending_binding_empty": (_screen.get("_pending_confirm_binding") as Dictionary).is_empty(), "selected_hand_id_empty": str(_screen.get("_selected_card_id")).is_empty(), "normal_preview_helper_direct_calls": 0})
	return _price_expect(ready and int(observed["hover"]) >= 1 and preview_matches, "real owned-card hover signal opens price preview without a direct show_action call")


func _price_read_state() -> Dictionary:
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var private_track := (snapshot.get("unified_track", {}) as Dictionary).get("viewer_private_facts", {}) as Dictionary
	var cash := _price_cash.call("capture_checkpoint_v1") as Dictionary if _price_cash != null else {}
	return {"credits": cash.get("credits", -1), "cash_commit_count": (cash.get("commits", {}) as Dictionary).size(), "hand_count": (facts.get("hand", []) as Array).size(), "discard_count": (facts.get("discard", []) as Array).size(), "commodity_count": (facts.get("commodity_inventory", []) as Array).size(), "hand_sha256": JSON.stringify(facts.get("hand", [])).sha256_text(), "own_track_sha256": JSON.stringify(private_track.get("own_segment_items", [])).sha256_text(), "pending_binding": (_screen.get("_pending_confirm_binding") as Dictionary).duplicate(true), "selected_hand_id": _screen.get("_selected_card_id"), "assets": _chapter_local_assets(), "phase": _loop_phase(), "batch": _loop_batch(), "objective": _chapter_snapshot().get("objective", {}), "progress": _chapter_snapshot().get("progress", {})}


func _price_authority_state() -> Dictionary:
	return ((_price_core.call("core_authority_v1") as Dictionary).get("authority_state", {}) as Dictionary).duplicate(true)


func _new_own_acquisition_records(before: Dictionary, after: Dictionary, actual_intake: Array[Dictionary]) -> Array[Dictionary]:
	var old_records := before.get("processed_requests", {}) as Dictionary
	var result: Array[Dictionary] = []
	if actual_intake.size() != 1:
		return result
	# Core records intentionally do not contain actor/source-instance fields.
	# Bind the new record using the real local CARD_ACQUIRE source receipt ID.
	var actual_source_receipt_id := str(actual_intake[0].get("source_receipt_id", ""))
	for request_id in (after.get("processed_requests", {}) as Dictionary).keys():
		if old_records.has(request_id):
			continue
		var record := (after.get("processed_requests", {}) as Dictionary).get(request_id, {}) as Dictionary
		if actual_source_receipt_id.is_empty() or str(record.get("receipt_id", "")) != actual_source_receipt_id:
			continue
		var copy := record.duplicate(true)
		copy["request_id"] = str(request_id)
		result.append(copy)
	return result


func _price_observe_actual_intent(intent: Dictionary) -> void:
	if str(intent.get("intent_kind", "")) == "track.acquire":
		_price_actual_intents.append(intent.duplicate(true))


func _price_observe_actual_lifecycle(receipt: Dictionary) -> void:
	if str(receipt.get("event_kind", "")) == "CARD_ACQUIRE" and str(receipt.get("owner_player_id", "")) == str(_runtime.call("local_player_id")) and str(receipt.get("receipt_scope", "")) == "owner_private":
		_price_actual_lifecycle.append(receipt.duplicate(true))


func _actual_matching_intents(start: int, source_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in range(maxi(start, 0), _price_actual_intents.size()):
		var intent := _price_actual_intents[index]
		if str((intent.get("parameters", {}) as Dictionary).get("source_instance_id", "")) == source_id:
			result.append(intent.duplicate(true))
	return result


func _actual_matching_intakes(start: int, source_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in range(maxi(start, 0), _price_actual_lifecycle.size()):
		var receipt := _price_actual_lifecycle[index]
		if str(receipt.get("source_track_instance_id", "")) == source_id:
			result.append(receipt.duplicate(true))
	return result


func _actual_intake_seal_valid(receipt: Dictionary) -> bool:
	var copy := receipt.duplicate(true)
	var fingerprint := str(copy.get("receipt_fingerprint", ""))
	copy.erase("receipt_fingerprint")
	return bool(receipt.get("accepted", false)) and fingerprint == LifecycleIdentity.canonical_sha256(copy)


func _actual_source_vacancy(local_slot: int) -> Dictionary:
	for child_variant in (_screen.get("_track_rail") as Control).get_children():
		var child := child_variant as Control
		if child != null and bool(child.get_meta("track_vacancy", false)) and int(child.get_meta("track_local_slot_index", -2)) == local_slot:
			return {"local_slot_index": local_slot, "visible": child.is_visible_in_tree(), "rect": str(child.get_global_rect()), "accessibility_text": child.get_meta("accessibility_label", ""), "vacancy_identity": child.get_meta("track_vacancy_identity", "")}
	return {}


func _new_acquisition_receipts(start: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in range(maxi(start, 0), _loop_receipts.size()):
		var receipt := _loop_receipts[index]
		if str(receipt.get("intent_kind", "")) == "track.acquire":
			result.append(receipt.duplicate(true))
	return result


func _actual_matching_composite(journal: Dictionary, records: Array[Dictionary]) -> Dictionary:
	if records.size() != 1:
		return {}
	var request_id := str(records[0].get("request_id", ""))
	for receipt_variant in journal.get("composite_receipts", []) as Array:
		var receipt := receipt_variant as Dictionary
		if str(receipt.get("request_id", "")) == request_id:
			return receipt.duplicate(true)
	return {}


func _composite_exact_once(receipt: Dictionary, commodity: bool) -> bool:
	if receipt.is_empty() or not bool(receipt.get("accepted", false)) or not bool(receipt.get("external_participants_finalized", false)) or str(receipt.get("receipt_fingerprint", "")) != ActualTrackCore.fingerprint(receipt, "receipt_fingerprint"):
		return false
	var roles: Array[String] = []
	for commit_variant in receipt.get("participant_commits", []) as Array:
		var commit := commit_variant as Dictionary
		var role := str(commit.get("participant_role", ""))
		if int(commit.get("finalize_count", -1)) != 1 or roles.has(role):
			return false
		roles.append(role)
	roles.sort()
	return roles == (["commodity_slot"] if commodity else ["cash", "personal_discard"])


func _validate_actual_track_seals(stage: String) -> void:
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var viewer_id := str(_runtime.call("local_player_id"))
	var actual_core_projection := _price_core.call("player_projection_v1", viewer_id) as Dictionary
	var ui_canonical_track := snapshot.get("unified_track", {}) as Dictionary
	_price_expect(ui_canonical_track == actual_core_projection and str(actual_core_projection.get("projection_fingerprint", "")) == ActualTrackCore.fingerprint(actual_core_projection, "projection_fingerprint"), stage + " retains the untouched current signed Core projection")
	var canonical_track := (snapshot.get("canonical_player_projection", {}) as Dictionary).get("unified_track", {}) as Dictionary
	_price_expect(canonical_track == actual_core_projection, stage + " canonical player projection also preserves its actual Core source")
	var no_private_price_in_core := true
	for item_variant in (actual_core_projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array:
		no_private_price_in_core = no_private_price_in_core and not (item_variant as Dictionary).has("normal_card_cash_quote")
	_price_expect(no_private_price_in_core and not JSON.stringify(actual_core_projection.get("public_facts", {})).contains("credits_remaining"), stage + " price and own cash stay outside signed/public track facts")


func _price_measure_track_label(label: Label, expected: String, card: Control, context: String) -> void:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	_price_expect(label.is_visible_in_tree() and not expected.is_empty() and font != null and font_size > 0, context + " has actual visible text and font")
	if font == null:
		return
	var text_width := font.get_string_size(expected, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_price_expect(text_width <= label.size.x + 1.0 and card.get_global_rect().grow(1.0).encloses(label.get_global_rect()), context + " complete string fits its current real card rectangle")


func _price_expect(value: bool, message: String) -> bool:
	_price_checks += 1
	if not value:
		_fail(message)
	return value


func _price_small_still(stage: String) -> void:
	if _loop_argument("--purchase-stills", "false") != "true" or _price_stills.size() >= 2:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("actual viewport still unavailable")
		return
	var path := _capture_root.path_join(stage + ".png")
	if FileAccess.file_exists(path) or image.save_png(path) != OK:
		_fail("actual viewport still cannot be saved without replacement")
		return
	var bytes := FileAccess.get_file_as_bytes(path)
	_price_stills.append({"stage": stage, "path": path, "bytes": bytes.size(), "width": image.get_width(), "height": image.get_height(), "evidence_kind": "actual_viewport_static_still_not_video"})


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty() and _price_status != "BLOCKED_NO_ORDINARY_IN_ACTUAL_GENESIS":
		_price_status = "FAIL"
	var manifest := {"schema": "V076NaturalTrackCashPurchaseV1", "status": _price_status, "scope": "first_chapter_genesis_one_actual_normal_purchase_optional_existing_free_commodity", "main_scene": MAIN_SCENE, "window_size": _chapter_visual_size, "headed": DisplayServer.get_name() != "headless", "normal_main_entry": true, "normal_pointer_automation": true, "natural_complete_loop": false, "visual_acceptance": false, "performance_acceptance": false, "human_green": false, "production_green": false, "fixture_card_count": 0, "resource_injection_count": 0, "direct_gameplay_command_count": 0, "direct_authority_write_count": 0, "direct_transaction_replay_count": 0, "operating_system_input_count": 0, "checks": _price_checks + _chapter_checks, "passed_checks": _price_checks + _chapter_checks - _failures.size(), "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "resting_balances": _resting_balances, "actual_own_offer_views": _price_views, "actual_purchase_transactions": _price_transactions, "actual_commodity_coverage": _price_commodity_coverage, "hover_input": _price_hover_trace, "selector_tab_input": _detail_input_trace, "main_pointer_input": _input_trace, "before": _price_before, "after": _price_after, "actual_viewport_stills": _price_stills, "failures": _failures}
	var encoded := JSON.stringify(_json_safe(manifest), "\t") + "\n"
	if encoded.to_utf8_buffer().size() > PURCHASE_REPORT_LIMIT:
		_fail("purchase report exceeds small-file cap")
		_price_status = "FAIL"
	elif not _capture_root.is_empty():
		var output := FileAccess.open(_capture_root.path_join("manifest.json"), FileAccess.WRITE)
		if output == null:
			_fail("purchase report unavailable")
			_price_status = "FAIL"
		else:
			output.store_string(encoded)
			output.close()
	print("V076_NATURAL_TRACK_PRICE|status=%s|checks=%d|failures=%d|window=%s|elapsed_msec=%d|visual_acceptance=false|human_green=false" % [_price_status, _price_checks + _chapter_checks, _failures.size(), str(_chapter_visual_size), Time.get_ticks_msec() - _started_msec])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _price_status == "PASS" and _failures.is_empty() else 1)
