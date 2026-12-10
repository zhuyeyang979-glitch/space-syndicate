extends SceneTree

const Feedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")
const SurfaceScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const InteractiveCardScene := preload("res://scenes/ui/v075/V075InteractiveCardFace.tscn")
const ProductionTrackButton := preload("res://scripts/ui/v074/v074_track_card_button.gd")
const IntentBuilder := preload("res://scripts/v075_runtime/v075_application_flow.gd")

var _checks := 0
var _failures: Array[String] = []
var _intents: Array[Dictionary] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	# The isolated fixture does not run the normal lobby language bootstrap.
	if TranslationServer.get_locale().get_slice("_", 0) not in ["en", "zh"]:
		TranslationServer.set_locale("en")
	_expect(Feedback.text_for_reason("submission_locked_with_full_asset_reservation", true, "submission.lock") == "行动已锁定，等待结算。", "lock success explains waiting instead of exposing the reservation reason")
	_expect(Feedback.text_for_reason("card_action_prebound", true, "card.queue") == "行动已入队，待本批锁定。" and Feedback.text_for_reason("v075_combat_card_action_prebound", true, "card.queue") == "行动已入队，待本批锁定。", "accepted normal card queue receipts explain that the batch still needs to lock")
	_expect(Feedback.text_for_reason("submission_already_locked", true, "submission.lock") == "行动已锁定，等待结算。", "repeated lock retains its existing state explanation")
	_expect(Feedback.text_for_reason("queue_binding_locked", false).contains("暂时不能"), "locked actions explain why edits are unavailable")
	_expect(Feedback.text_for_reason("full_queue_unaffordable", false, "card.queue").contains("资产不足") and Feedback.text_for_reason("full_queue_unaffordable", false, "card.queue").contains("手牌"), "asset shortage explains the retained card")
	_expect(Feedback.text_for_reason("target_not_legal_for_card", false).contains("重新选择"), "illegal target gives the player a next step")
	_expect(Feedback.text_for_reason("track_acquisition_outside_submission", false) == "当前阶段不能取得卡牌", "unavailable acquisition preserves the current production phase feedback")
	var full_slot_reason := "participant_prepare_rejected.commodity_slot.commodity_inventory_full"
	var full_slot_text := "商品库存已满（5/5），暂时不能免费领取新商品。"
	_expect(Feedback.text_for_reason(full_slot_reason, false, "track.acquire") == full_slot_text, "actual natural019 full commodity rejection explains five free slots without inventing a release mechanism")
	_expect(Feedback.text_for_reason("normal_card_purchased_to_discard", true).contains("弃牌堆"), "known purchase destination is retained")
	_expect(Feedback.text_for_reason("maintenance_already_finished", true).contains("下一阶段"), "post-combat maintenance explains the next step")
	_expect(Feedback.text_for_reason("future_private_failure_code", false, "track.acquire").contains("重新选择") and not Feedback.text_for_reason("future_private_failure_code", false, "track.acquire").contains("future_private"), "unknown acquisition failures use safe player feedback")
	_expect(Feedback.text_for_reason("future_accepted_reason", true) == "操作已受理。", "unknown acceptance does not invent completed damage or settlement")
	var authored := "区域 region.012 当前不可用，请重新选择。"
	_expect(Feedback.display_message(authored, false) == authored, "already authored Chinese feedback is preserved")
	_expect(not Feedback.display_message("v075_runtime_composition_not_ready", false).contains("v075_"), "inherited raw toasts receive player text")
	# Reasons below come from the current normal V076 military bridge, not
	# from synthetic aliases or obsolete V075 public-batch military actions.
	var current_paths: Array[Dictionary] = [
		{"reason": "v076_production_military_direct_action_not_ready", "hint": "准备完成"},
		{"reason": "v076_production_military_submission_window_closed", "hint": "出牌阶段"},
		{"reason": "v076_production_military_option_stale", "hint": "重新选择"},
		{"reason": "v076_production_military_card_not_in_hand", "hint": "不在手牌"},
		{"reason": "v076_production_military_card_already_dispatched", "hint": "已有派遣任务"},
		{"reason": "available_unreserved_assets_insufficient", "hint": "可用资产不足"},
		{"reason": "combat_target_binding_invalid_or_stale", "hint": "重新选择"},
	]
	for path in current_paths:
		var reason := str(path.get("reason"))
		var message := Feedback.text_for_reason(reason, false, "combat.military_mission.select")
		_expect(message.contains(str(path.get("hint"))) and not message.contains(reason), "current military rejection explains next step: " + reason)
	var military_submitted := "v076_production_military_direct_action_submitted"
	_expect(Feedback.text_for_reason(military_submitted, true).contains("等待攻击结果") and not Feedback.text_for_reason(military_submitted, true).contains("已命中"), "direct action acceptance does not claim damage or completed settlement")
	root.size = Vector2i(1600, 960)
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void:
		_intents.append(intent.duplicate(true))
	)
	var locked_receipt := {
		"intent_kind": "submission.lock",
		"accepted": true,
		"reason_code": "submission_locked_with_full_asset_reservation",
		"actor_id": "player.local",
		"action_count": 2,
	}
	var original_receipt := JSON.stringify(locked_receipt)
	var authority_view_before := JSON.stringify(screen.get("_v075_snapshot"))
	screen.call("apply_receipt", locked_receipt)
	var status := screen.get("_action_status") as Label
	_expect(status.text == "行动已锁定，等待结算。", "the actual inherited receipt path cannot restore raw status after localized toast")
	_expect(JSON.stringify(locked_receipt) == original_receipt, "display does not rewrite caller receipt or reason")
	_expect(JSON.stringify(screen.get("_v075_snapshot")) == authority_view_before and _intents.is_empty(), "feedback does not change authority view or submit another intent")
	var withdrawal := {"intent_kind": "queue.remove", "accepted": true, "reason_code": "queued_action_removed"}
	screen.call("apply_receipt", withdrawal)
	_expect(status.text == "已撤回提交，卡牌返回手牌", "ordinary withdrawal reports the returned hand card")
	var goods_withdrawal := withdrawal.merged({"player_message": "配置已撤回，商品仍在库存"})
	screen.call("apply_receipt", goods_withdrawal)
	_expect(status.text == "配置已撤回，商品仍在库存", "commodity withdrawal reports inventory on the production status label")
	var full_slot_receipt := {"intent_kind": "track.acquire", "accepted": false, "reason_code": full_slot_reason, "intent_id": "feedback.fixture.commodity-full"}
	var original_full_slot_receipt := JSON.stringify(full_slot_receipt)
	screen.call("apply_receipt", full_slot_receipt)
	_expect(status.text == full_slot_text and not status.text.contains("participant_prepare_rejected"), "actual screen receipt path explains the full commodity inventory without leaking the nested enum")
	_expect(JSON.stringify(full_slot_receipt) == original_full_slot_receipt and JSON.stringify(screen.get("_v075_snapshot")) == authority_view_before and _intents.is_empty(), "full-slot display preserves the original receipt and authority view without sending an intent")
	_expect(str(screen.call("_purchase_rejection_text", full_slot_reason)) == full_slot_text, "the fixed purchase tray uses the same full-slot explanation")

	var unavailable_supply: Array[Dictionary] = [
		{"reason": "track_replacement_locked_until_next_scroll", "text": "该供牌位暂未开放，等供牌轨移动后再试。"},
		{"reason": "source_not_in_actor_visible_segment", "text": "这张卡已不在你的可见供牌区，请重新选卡。"},
	]
	for supply_case in unavailable_supply:
		var supply_reason: String = str(supply_case["reason"])
		var supply_text: String = str(supply_case["text"])
		_expect(Feedback.text_for_reason(supply_reason, false, "track.acquire") == supply_text, "current supply rejection has a specific player instruction: " + supply_reason)
		var supply_receipt := {"intent_kind": "track.acquire", "accepted": false, "reason_code": supply_reason,
			"intent_id": "feedback.fixture.supply", "detail": {"hidden_card_id": "SECRET_SUPPLY_CARD", "hidden_owner": "SECRET_SUPPLY_OWNER"}}
		var supply_before := JSON.stringify(supply_receipt)
		screen.call("apply_receipt", supply_receipt)
		_expect(status.text == supply_text and not status.text.contains(supply_reason) and not status.text.contains("SECRET_SUPPLY"), "actual receipt display preserves supply privacy and explains its rejection")
		_expect(str(screen.call("_purchase_rejection_text", supply_reason)) == supply_text, "fixed purchase tray shares the same supply explanation")
		_expect(JSON.stringify(supply_receipt) == supply_before and JSON.stringify(screen.get("_v075_snapshot")) == authority_view_before and _intents.is_empty(), "supply feedback preserves receipt and authority state without another intent")

	screen.call("_show_toast", "target_not_legal", false)
	_expect(status.text == "该目标不可用，请重新选择。", "inherited target-feedback callback localizes its toast")
	_expect(not str(screen.call("_purchase_rejection_text", "future_private_failure_code")).contains("future"), "purchase fallback cannot expose spaced internal vocabulary")
	_expect(str(screen.call("_submission_asset_rejection_text", "full_queue_unaffordable")).contains("手牌"), "existing affordability UI still explains the card's location")
	var military_receipt := {"intent_kind": "combat.military_mission.select", "accepted": true, "reason_code": military_submitted}
	var original_military := JSON.stringify(military_receipt)
	screen.call("apply_receipt", military_receipt)
	_expect(status.text == "军队直接行动已提交，等待攻击结果。", "actual application receipt path shows direct action submitted instead of generic acceptance")
	_expect(JSON.stringify(military_receipt) == original_military and JSON.stringify(screen.get("_v075_snapshot")) == authority_view_before and _intents.is_empty(), "military acceptance display keeps original receipt and authority view without sending intent")
	var stale_receipt := {"intent_kind": "combat.military_mission.select", "accepted": false, "reason_code": "v076_production_military_option_stale"}
	screen.call("apply_receipt", stale_receipt)
	_expect(status.text.contains("重新选择") and not status.text.contains("v076_"), "actual military stale selection gives reselection instruction")
	var fault_receipt := {"reason_code": "future_private_fault_code", "detail": {"hidden_card_id": "hidden.fixture.card", "target_id": "hidden.fixture.target"}}
	var original_fault := JSON.stringify(fault_receipt)
	screen.call("present_runtime_fault", fault_receipt)
	_expect(status.text == "对局运行遇到问题，请重新打开试玩后重试。" and not status.text.contains("future_private") and not status.text.contains("hidden.fixture"), "actual runtime fault status cannot expose a raw enum or nested private detail")
	_expect(JSON.stringify(fault_receipt) == original_fault and JSON.stringify(screen.get("_v075_snapshot")) == authority_view_before and _intents.is_empty(), "fault display leaves immutable diagnostic receipt and authority view unchanged without sending intent")
	screen.call("present_runtime_fault", {"reason_code": "initialization_failed_and_cleanup_failed"})
	_expect(status.text == "对局准备未完成，请关闭并重新打开试玩。", "confirmed cleanup failure offers restart instruction without exposing internal enum")
	await _test_purchase_click_flow(screen)
	screen.queue_free()
	await process_frame
	await _test_acquisition_action_status()
	await _test_standard_supply_rotation()
	await _test_crowded_purchase_feed()
	await _test_concealed_seat_presentation()
	await _test_standard_end_progress()
	await _test_opening_resolution_feedback()
	await _test_market_footer_lifecycle_feedback()
	await _test_hand_budget_feedback()
	print("V076_PLAYER_ACTION_FEEDBACK_UI|fixture_class=UI_FEEDBACK_FIXTURE|passed=%d|total=%d|natural_gameplay=false|human_green=false|production_green=false|details=%s" % [_checks - _failures.size(), _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _test_hand_budget_feedback() -> void:
	var screen := SurfaceScene.instantiate() as Control
	var face := InteractiveCardScene.instantiate() as Control
	root.add_child(screen)
	root.add_child(face)
	await process_frame
	var card := {"instance_id": "hand.budget.b", "definition_id": "facility.warehouse.industry.rank_1",
		"card_type": "facility", "primary_color": "industry", "primary_asset_cost": 1}
	var queued := {"actor_id": "player.local", "action_id": "action.budget.a", "card_instance_id": "escrow.budget.a",
		"authority_zone": "committed_escrow"}
	var earlier := {"instance_id": "escrow.budget.a", "primary_color": "industry", "primary_asset_cost": 1}
	var option := {"card_instance_id": card.instance_id, "target_slot_id": "slot.budget", "target_region_id": "region.001"}
	var reason := "full_queue_unaffordable"
	var wallet_text := "资产不足，卡牌保留在手牌中。"
	var budget_text := "队列预算不足。可先撤回占用同色资产的行动，再打出这张手牌。"
	var snapshot := {
		"viewer_id": "player.local", "phase": "submission", "submission_locked": false, "queued_actions": [queued],
		"personal_dbg": {"facts": {"hand": [card], "committed_escrow": [earlier]}},
		"six_color_assets": {"own_available_assets": {"industry": 1}},
		"submission_asset_affordability_by_card": {card.instance_id: {"accepted": false, "reason_code": reason}},
		"legal_actions": [option],
	}
	screen.set("_v075_snapshot", snapshot)
	var status := screen.get("_action_status") as Label
	var data := screen.call("_general_card_face_data", card) as Dictionary
	face.call("configure", card, data, true)
	var english := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var expected_budget_chip := "Over budget" if english else "预算不足"
	var expected_budget_recovery := "Not enough assets for the queue. Withdraw an action that uses the same color to free assets for this card." if english else budget_text
	var has_budget_chip := false
	for child in face.find_children("*", "Label", true, false):
		if (child as Label).tr((child as Label).text) == expected_budget_chip and (child as Label).is_visible_in_tree():
			has_budget_chip = true
	_expect(has_budget_chip and data.get("disabled") == true and data.get("legality_state") == "预算不足",
		"same-color queue competition labels the actual disabled hand card")
	_expect(data.get("disabled_reason") == budget_text and face.tooltip_text.contains(expected_budget_recovery),
		"the hand tooltip includes the queue-specific recovery visible in full card details")
	screen.set("_selected_card_id", card.instance_id)
	screen.set("_selected_card_definition_id", card.definition_id)
	screen.set("_current_action_mode", "card_play")
	screen.set("_pending_confirm_binding", option)
	screen.call("_update_current_action_panel")
	_expect((screen.get("_current_action_confirm_button") as Button).disabled and (screen.get("_current_action_reason") as Label).text == budget_text,
		"selected card confirmation remains disabled with the queue-specific recovery")
	var receipt := {"intent_kind": "card.queue", "accepted": false, "reason_code": reason}
	screen.call("apply_receipt", receipt)
	_expect(status.text == budget_text, "a current card queue rejection preserves the matching budget guidance")
	snapshot.six_color_assets.own_available_assets.industry = 0
	data = screen.call("_general_card_face_data", card)
	_expect(data.get("legality_state") == "资产不足" and data.get("disabled_reason") == wallet_text,
		"an individually unaffordable card reports an asset shortage even with a paid queue row")
	snapshot.six_color_assets.own_available_assets.industry = 1
	for alternative in [earlier.merged({"primary_color": "life"}, true), earlier.merged({"primary_asset_cost": 0}, true),
			earlier.merged({"instance_id": "different.escrow"}, true)]:
		snapshot.personal_dbg.facts.committed_escrow = [alternative]
		data = screen.call("_general_card_face_data", card)
		_expect(data.get("disabled_reason") == wallet_text and data.get("legality_state") == "不可用",
			"unrelated, free or unmatched escrow cannot imply that withdrawing releases the required budget")
	snapshot.personal_dbg.facts.committed_escrow = [earlier]
	snapshot.submission_locked = true
	data = screen.call("_general_card_face_data", card)
	_expect(data.get("disabled_reason") == "本轮已锁定", "locked queues keep their existing feedback")
	snapshot.submission_locked = false
	snapshot.queued_actions = []
	snapshot.personal_dbg.facts.committed_escrow = []
	data = screen.call("_general_card_face_data", card)
	_expect(data.get("disabled_reason") == wallet_text, "unexplained refusal with an empty queue cannot advise withdrawal")
	snapshot.submission_asset_affordability_by_card[card.instance_id] = {"accepted": true, "reason_code": "none"}
	data = screen.call("_general_card_face_data", card)
	_expect(data.get("legality_state") == "可出牌" and data.get("disabled") == false and data.get("disabled_reason") == "",
		"the same hand card clears budget guidance when the owner allows it again")
	face.queue_free()
	screen.queue_free()
	await process_frame


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _purchase_snapshot(item: Dictionary, affordable: bool = true, scroll_sequence: int = 1) -> Dictionary:
	var source_id: String = str(item.get("instance_id", ""))
	return {
		"phase": "submission", "viewer_id": "player.local", "batch_number": 1,
		"unified_track": {"viewer_actor_id": "player.local", "public_facts": {"scroll_sequence": scroll_sequence},
			"viewer_private_facts": {"own_segment_items": [] if item.is_empty() else [item.duplicate(true)]}},
		"v076_own_track_purchase_quotes": {"schema_version": "v076.own_track_purchase_quotes.v1", "viewer_id": "player.local",
			"quotes_by_source_id": {source_id: {"schema_version": "v076.normal_card_cash_quote.v1", "cash_price": 1,
				"credits_remaining": 1 if affordable else 0, "credits_affordable": affordable, "disabled_reason": "" if affordable else "fixed_purchase_credit_unavailable"}}},
	}

func _test_acquisition_action_status() -> void:
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	var label := screen.get_node("%ActionStatus") as Label
	var intents: Array[Dictionary] = []
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void: intents.append(intent.duplicate(true)))
	var locale := TranslationServer.get_locale()
	var english := locale.get_slice("_", 0) == "en"
	var claim := ["已免费领取，放入商品库存。", "Claimed for free → Inventory."]
	var discard := ["已购入，放入弃牌堆。洗牌后才可能抽到。", "Bought → Discard. May be drawn after a reshuffle."]
	var monster := ["怪兽牌已入弃牌堆。维护补手时，抽牌堆为空才会洗回，之后可能抽到。", "Monster → Discard. If your draw pile is empty at maintenance, reshuffle for a chance to draw it."]
	var generic := ["已取得卡牌。", "Card acquired."]
	var neutral_discard := ["已放入弃牌堆。", "Added to discard."]
	var neutral_hand := ["已加入手牌。", "Added to your hand."]
	var neutral_inventory := ["已放入商品库存。", "Added to your goods inventory."]
	var shortage := ["现金不足，暂时不能购买普通牌。", "You need more cash to buy this card."]
	var phase := ["当前阶段不能取得卡牌", "Cards cannot be claimed in this phase."]
	var cases: Array[Dictionary] = [
		{"case": "free", "kind": "commodity_card", "zone": "commodity_inventory", "cash": 0, "expected": claim},
		{"case": "free_with_wallet", "kind": "commodity_card", "zone": "commodity_inventory", "cash": 923, "expected": claim},
		{"case": "normal", "kind": "normal_card", "zone": "personal_discard", "cash": 31, "expected": discard},
		{"case": "normal_unknown_debit", "kind": "normal_card", "zone": "personal_discard", "cash": 7, "delta": {"amount_known": false, "amount": 979}, "expected": discard},
		{"case": "monster", "kind": "normal_card", "zone": "personal_discard", "domain": "monster", "cash": 28, "expected": monster},
		{"case": "military", "kind": "normal_card", "zone": "personal_discard", "domain": "military", "cash": 41, "expected": discard},
		{"case": "wrong_goods_zone", "kind": "commodity_card", "zone": "personal_discard", "cash": 11, "expected": neutral_discard},
		{"case": "wrong_normal_zone", "kind": "normal_card", "zone": "commodity_inventory", "cash": 42, "expected": neutral_inventory},
		{"case": "unknown_kind", "kind": "fixture.kind", "zone": "commodity_inventory", "cash": 23, "expected": neutral_inventory},
		{"case": "unknown_zone", "kind": "normal_card", "zone": "fixture.zone", "domain": "monster", "cash": 6, "expected": generic},
		{"case": "other_discard_receipt", "kind": "normal_card", "zone": "discard", "cash": 2, "expected": neutral_discard},
		{"case": "casefolded_zone", "kind": "normal_card", "zone": "PERSONAL_DISCARD", "cash": 7, "expected": neutral_discard},
		{"case": "personal_hand", "kind": "normal_card", "zone": "personal_hand", "cash": 7, "expected": neutral_hand},
		{"case": "legacy_hand", "kind": "commodity_card", "zone": "hand", "cash": 2, "expected": neutral_hand},
		{"case": "missing_kind", "zone": "personal_discard", "cash": 35, "expected": neutral_discard},
		{"case": "missing_zone", "kind": "commodity_card", "cash": 9, "expected": generic},
		{"case": "reject_cash", "kind": "normal_card", "zone": "personal_discard", "cash": 0, "reason": "fixed_purchase_credit_unavailable", "expected": shortage},
		{"case": "reject_phase", "kind": "commodity_card", "zone": "commodity_inventory", "cash": 9, "reason": "track_acquisition_outside_submission", "expected": phase},
	]
	for entry in cases:
		var tag := str(entry["case"])
		var source := {"instance_id": "track.fixture.intake", "card_kind": "normal_card", "primary_color": "energy", "claimable": true, "cost": 893}
		var view := _purchase_snapshot(source)
		var quote: Dictionary = view.v076_own_track_purchase_quotes.quotes_by_source_id[source.instance_id]
		quote["cash_price"] = 17
		quote["credits_remaining"] = entry.cash
		quote["credits_affordable"] = int(entry.cash) >= 17
		quote["disabled_reason"] = "" if int(entry.cash) >= 17 else "fixed_purchase_credit_unavailable"
		screen.call("apply_snapshot", view)
		screen.set("_selected_track_item", source.duplicate(true))
		var receipt := {"schema": "V075ApplicationReceiptV1", "intent_kind": "track.acquire", "intent_id": "feedback.fixture.intake." + tag,
				"accepted": not entry.has("reason"), "reason_code": entry.get("reason", "unified_track_acquisition_committed")}
		if entry.has("kind"):
			receipt["card_kind"] = entry.kind
		if entry.has("zone"):
			receipt["destination_zone"] = entry.zone
		if entry.has("domain"):
			receipt["combat_card_domain"] = entry.domain
		if entry.has("delta"):
			receipt["cash_delta"] = entry.delta.duplicate(true)
		var raw_before := receipt.duplicate(true)
		var view_before: Dictionary = (screen.get("_v075_snapshot") as Dictionary).duplicate(true)
		screen.call("apply_receipt", receipt)
		var shown := label.tr(label.text) if label.can_auto_translate() else label.text
		var expected: Array = entry.expected
		_expect(label.can_auto_translate() and label.text == expected[0] and shown == expected[1 if english else 0], "exact receipt-based acquisition status and locale for " + tag)
		_expect(receipt == raw_before and screen.get("_v075_snapshot") == view_before and intents.is_empty(), "rendering preserves receipt, wallet and authority for " + tag)
		print("V076_ACQUISITION_ACTION_STATUS|case=%s|locale=%s|cash=%d|accepted=%s|raw=%s|visible=%s" % [tag, locale, entry.cash, receipt.accepted, label.text, shown])
	screen.queue_free()
	await process_frame


func _test_concealed_seat_presentation() -> void:
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	var arrangement := screen.get("_central_public_action_arrangement") as V075PublicActionArrangement
	var origins := {}
	arrangement.card_transition_started.connect(func(_id: String, event: Dictionary) -> void:
		var entry: Dictionary = event.get("entry", {})
		if entry.get("source_anchor") == V075PublicActionArrangement.PUBLIC_QUEUE_ANCHOR:
			origins[entry.id] = event.source_rect
	)
	var entries: Array[Dictionary] = []
	for seat in [1, 3]:
		entries.append({"id": "pending.fixture.%d" % seat, "presentation_correlation_id": "public.fixture.%d" % seat,
			"lane": "queue", "state": "QUEUED", "projection_role": "public_pending_card", "authority_zone": "pending_public_submission",
			"seat_label": "AI玩家 %d" % seat, "owner_hint": "匿名", "source_anchor": "ai_seat_%02d" % seat,
			"tooltip": "AI玩家 %d：公开牌已进入排列。" % seat, "card_face_mode": "back", "viewer_owned": false})
	entries.append({"id": "owned.fixture", "lane": "queue", "state": "QUEUED", "viewer_owned": true, "seat_label": "你",
		"source_anchor": "local_hand", "projection_role": "public_pending_card", "card_face_mode": "face", "card_definition_id": "starter.facility.factory.energy.rank_1"})
	var original := entries.duplicate(true)
	var snapshot := _purchase_snapshot({})
	snapshot["v076_public_action_arrangement"] = {"schema": "V076PublicActionArrangementProjectionV1", "phase": "submission", "entries": entries}
	screen.call("apply_snapshot", snapshot)
	screen.call("_sync_public_arrangement_source_anchors")
	for frame in 25:
		await process_frame
		if origins.size() == 2:
			break
	var shown: Array = arrangement.get("_last_entries")
	_expect(shown.size() == 3 and original == entries, "two public backs and the owner's face retain their order without changing the authoritative projection")
	if shown.size() == 3:
		for entry: Dictionary in shown.slice(0, 2):
			var face: Dictionary = arrangement.call("_face_data_for_entry", entry)
			_expect(face.route == screen.tr("匿名") and entry.seat_label == "匿名" and not str(entry.tooltip).contains("AI")
				and entry.source_anchor == V075PublicActionArrangement.PUBLIC_QUEUE_ANCHOR, "drawer, detail, and flight use the same anonymous projection")
		_expect(shown[2].card_face_mode == "face" and shown[2].source_anchor == "local_hand" and shown[2].card_definition_id == original[2].card_definition_id,
			"the owner's authorized card still has its normal identity and hand origin")
	var first: Rect2 = origins.get("pending.fixture.1", Rect2())
	var second: Rect2 = origins.get("pending.fixture.3", Rect2())
	_expect(first.has_area() and first.is_equal_approx(second), "both actual card transitions start from the same neutral table rectangle: " + str(origins))
	screen.queue_free()
	await process_frame


func _test_crowded_purchase_feed() -> void:
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	var feed := screen.get_node("%PublicActionFeed") as RichTextLabel
	var item := {"instance_id": "track.fixture.feed", "card_definition_id": "facility.factory.energy.rank_1",
		"card_kind": "normal_card", "primary_color": "energy", "claimable": true}
	var snapshot := {"phase": "submission", "viewer_id": "player.local", "batch_number": 1, "match_id": "match.fixture.feed"}
	var public_rows: Array[Dictionary] = []
	var ai_rows: Array[Dictionary] = []
	for index in range(6):
		public_rows.append({"receipt_id": "public.%d" % index, "outcome_id": "facility_action_resolved",
			"public_card_name": "公开设施%d" % index})
		ai_rows.append({"receipt_id": "ai.%d" % index, "actor_label": "AI玩家 %d" % (index + 1), "public_card": true, "card_face_mode": "back", "status": "QUEUED", "source_anchor": "ai_seat_%02d" % (index + 1)})
	var private_requests := [
		{"receipt_id": "skipped", "actor_label": "AI玩家 7", "public_card": false, "status": "PASS"},
		{"receipt_id": "private", "actor_label": "AI玩家 8", "public_card": false, "card_face_mode": "none", "status": "QUEUED", "direct_action_public_effect": true},
	]
	for request: Dictionary in private_requests:
		ai_rows.append(request)
		_expect((screen.call("_ai_public_action_feed_entry", request) as Dictionary).is_empty(), "a private request or pass creates no public history row")
	snapshot["public_history"] = public_rows
	snapshot["v076_public_action_arrangement"] = {"ai_public_action_receipts": ai_rows}
	var chinese := TranslationServer.get_locale().get_slice("_", 0) == "zh"
	var purchase := "你 · 购买 · 工厂 · 能源 → 弃牌堆 · " if chinese else "You · Buy · Factory · Energy → Discard pile · "
	var resolved_purchase := purchase + ("已结算" if chinese else "Resolved")
	var queue_prefix := "你 · 入队 · " if chinese else "You · Queue · "
	var receipt := {"intent_kind": "track.acquire", "accepted": true, "card_kind": "normal_card",
		"destination_zone": "personal_discard", "reason_code": "unified_track_acquisition_committed"}
	# Re-establish a current receipt for each transition so one expiry cannot mask another.
	for changed: Dictionary in [{"batch_number": 2}, {"phase": "maintenance"}, {"viewer_id": "player.other"}, {"match_id": "match.other"}]:
		screen.set("_viewer_player_id", snapshot.viewer_id)
		screen.call("apply_snapshot", snapshot)
		screen.set("_selected_track_item", item)
		screen.call("apply_receipt", receipt)
		var text := feed.get_parsed_text()
		var rows := text.split("\n", false)
		var anonymous_play := "匿名玩家 · 出牌 · 一张匿名牌" if chinese else "Anonymous player · Play card · Face-down card"
		_expect(text.contains(anonymous_play) and not text.contains("AI") and not text.contains("ai_seat"), "face-down submissions stay visible without identifying the submitting seat")
		print("V076_FEEDBACK_FEED|edge=%s|locale=%s|rows=%d|first=%s|purchase_count=%d" % [changed.keys()[0], TranslationServer.get_locale(), rows.size(), rows[0] if not rows.is_empty() else "", text.count(purchase)])
		_expect(rows.size() == 10 and rows[0] == resolved_purchase and text.count(purchase) == 1,
			"the current purchase appears once at the top of a full public feed before changing " + str(changed.keys()[0]))
		var next := snapshot.merged(changed, true)
		screen.set("_viewer_player_id", next.viewer_id)
		screen.call("apply_snapshot", next)
		var expired := feed.get_parsed_text()
		print("V076_FEEDBACK_EXPIRY|edge=%s|rows=%d|purchase_count=%d" % [changed.keys()[0], expired.split("\n", false).size(), expired.count(purchase)])
		_expect(expired.split("\n", false).size() == 10 and not expired.contains(purchase),
			"the older purchase yields its reserved place to public history after changing " + str(changed.keys()[0]))

	var queued := {"action_id": "queue.fixture.feed", "actor_id": snapshot.viewer_id}
	snapshot["queued_actions"] = [queued]
	screen.set("_viewer_player_id", snapshot.viewer_id)
	screen.call("apply_snapshot", snapshot)
	screen.set("_selected_card_id", "hand.fixture.feed")
	screen.set("_selected_card_definition_id", "facility.market.technology.rank_1")
	screen.call("apply_receipt", {"intent_kind": "card.queue", "accepted": true, "binding": queued})
	screen.set("_selected_track_item", item)
	screen.call("apply_receipt", receipt)
	var both := feed.get_parsed_text()
	var queued_rows := both.split("\n", false)
	print("V076_FEEDBACK_ORDER|locale=%s|first_two=%s|queue_count=%d|purchase_count=%d" % [TranslationServer.get_locale(), JSON.stringify(queued_rows.slice(0, 2)), both.count(queue_prefix), both.count(purchase)])
	_expect(queued_rows.size() == 10 and queued_rows[0].begins_with(queue_prefix) and queued_rows[1] == resolved_purchase
			and both.count(queue_prefix) == 1 and both.count(purchase) == 1,
		"a still-live owned queue leads the purchase, each appearing once within the ten-row feed")
	screen.queue_free()
	await process_frame


func _track_interruption_state(screen: Control) -> Dictionary:
	var arrangement := screen.get("_central_public_action_arrangement") as Control
	var region_popup := screen.get("_region_popup") as Control
	return {
		"selected_card_id": str(screen.get("_selected_card_id")),
		"selected_card_definition_id": str(screen.get("_selected_card_definition_id")),
		"selected_card_color": str(screen.get("_selected_card_color")),
		"selected_card_type": str(screen.get("_selected_card_type")),
		"selected_track_item": (screen.get("_selected_track_item") as Dictionary).duplicate(true),
		"selected_commodity_item": (screen.get("_selected_commodity_item") as Dictionary).duplicate(true),
		"pending_confirm_binding": (screen.get("_pending_confirm_binding") as Dictionary).duplicate(true),
		"pending_target_event": (screen.get("_pending_target_event") as Dictionary).duplicate(true),
		"selected_region_id": str(screen.get("_selected_region_id")),
		"facility_context": (screen.get("_v076_facility_target_context") as Dictionary).duplicate(true),
		"facility_generation": int(screen.get("_v076_facility_target_generation")),
		"facility_resume_scheduled": bool(screen.get("_v076_facility_target_resume_scheduled")),
		"current_action_mode": str(screen.get("_current_action_mode")),
		"current_action_source_surface": str(screen.get("_current_action_source_surface")),
		"action_submission_pending": bool(screen.get("_action_submission_pending")),
		"region_popup_visible": region_popup.visible,
		"monster_mode_popup_card_id": str(screen.get("_monster_mode_popup_card_id")),
		"target_selection_collapse_active": bool(arrangement.get("_target_selection_collapse_active")),
		"track_card_activation_count": int(screen.get("_track_card_activation_count")),
		"track_purchase_hover_source_id": str(screen.get("_track_purchase_hover_source_id")),
		"last_public_ui_surface": str(screen.get("_last_public_ui_surface")),
	}


func _test_targeted_hand_interrupted_by_track_input(
	screen: Control,
	click: InputEventMouseButton
) -> void:
	var initial_checks := _checks
	var initial_failures := _failures.size()
	var canonical_item := {
		"instance_id": "track.fixture.canonical",
		"definition_id": "facility.factory.energy.rank_1",
		"card_kind": "normal_card",
		"primary_color": "energy",
		"claimable": true,
	}
	screen.call("apply_snapshot", _purchase_snapshot(canonical_item, true, 4))
	var binding := {
		"card_instance_id": "hand.fixture.targeted",
		"card_definition_id": "facility.market.technology.rank_1",
		"target_slot_id": "slot.region.001.market.technology",
		"target_region_id": "region.001",
		"facility_type": "market",
		"industry_id": "technology",
		"facility_action_mode": "BUILD_NEW",
	}
	screen.set("_selected_card_id", binding.get("card_instance_id"))
	screen.set("_selected_card_definition_id", binding.get("card_definition_id"))
	screen.set("_selected_card_color", "technology")
	screen.set("_selected_card_type", "market")
	screen.set("_pending_confirm_binding", binding.duplicate(true))
	screen.set("_pending_target_event", {
		"card_definition_id": binding.get("card_definition_id"),
		"region_id": binding.get("target_region_id"),
		"source_surface": "planet_map",
	})
	screen.set("_selected_region_id", binding.get("target_region_id"))
	screen.set("_v076_facility_target_context", {
		"binding": binding.duplicate(true),
		"option": binding.duplicate(true),
		"source_surface": "planet_map",
	})
	screen.set("_v076_facility_target_resume_scheduled", true)
	screen.set("_current_action_mode", "card_play")
	screen.set("_current_action_source_surface", "planet_map")
	screen.set("_action_submission_pending", false)
	screen.set("_track_purchase_hover_source_id", "track.fixture.hover")
	screen.set("_monster_mode_popup_card_id", "hand.fixture.stale-popup")
	var region_popup := screen.get("_region_popup") as Control
	region_popup.visible = true
	var arrangement := screen.get("_central_public_action_arrangement") as Control
	arrangement.call("collapse_for_target_selection")
	screen.call("_update_current_action_panel")
	var presentation_events: Array[Dictionary] = []
	var event_sink := func(event_type: String, payload: Dictionary) -> void:
		presentation_events.append({
			"event_type": event_type,
			"payload": payload.duplicate(true),
		})
	screen.playtest_presentation_event.connect(event_sink)
	var track_button := ProductionTrackButton.new()
	track_button.activated.connect(Callable(screen, "_on_track_card_activated"))
	root.add_child(track_button)
	await process_frame
	var invalid_payloads: Array[Dictionary] = [
		{
			"instance_id": "track.fixture.stale",
			"definition_id": "SECRET_STALE_DEFINITION",
			"card_kind": "normal_card",
			"primary_color": "SECRET_STALE_COLOR",
			"claimable": true,
		},
		{
			"instance_id": "track.fixture.foreign",
			"definition_id": "SECRET_FOREIGN_DEFINITION",
			"card_kind": "normal_card",
			"primary_color": "SECRET_FOREIGN_COLOR",
			"claimable": true,
			"owner_id": "player.other",
		},
		{
			"instance_id": "",
			"definition_id": "SECRET_EMPTY_ID_DEFINITION",
			"card_kind": "normal_card",
			"primary_color": "SECRET_EMPTY_ID_COLOR",
			"claimable": true,
		},
		{},
	]
	for invalid_payload in invalid_payloads:
		track_button.call(
			"configure",
			invalid_payload,
			"过期供牌",
			"当前投影外",
			null,
			Color("#64748b"),
			""
		)
		var state_before := JSON.stringify(_track_interruption_state(screen))
		var intents_before := _intents.size()
		var events_before := presentation_events.size()
		track_button.call("_gui_input", click)
		_expect(
			JSON.stringify(_track_interruption_state(screen)) == state_before
			and _intents.size() == intents_before
			and presentation_events.size() == events_before,
			"stale, foreign and empty-id production track input preserves the complete active target state"
		)
	var stale_payload := canonical_item.duplicate(true)
	stale_payload["definition_id"] = "SECRET_STALE_DEFINITION"
	stale_payload["primary_color"] = "SECRET_STALE_COLOR"
	stale_payload["private_owner_id"] = "SECRET_PRIVATE_OWNER"
	track_button.call(
		"configure",
		stale_payload,
		"缓存供牌",
		"字段将重校验",
		null,
		Color("#64748b"),
		""
	)
	var activation_before := int(screen.get("_track_card_activation_count"))
	var intents_before_valid := _intents.size()
	presentation_events.clear()
	track_button.call("_gui_input", click)
	var selected_track := screen.get("_selected_track_item") as Dictionary
	var pending_contexts := screen.get("_pending_deck_acquisition_contexts") as Dictionary
	var pending_context := pending_contexts.get(
		canonical_item.get("instance_id"),
		{}
	) as Dictionary
	var pending_projection := pending_context.get("card_projection", {}) as Dictionary
	var track_event := screen.get("_pending_track_event") as Dictionary
	var seen_event := {}
	for event in presentation_events:
		if str(event.get("event_type", "")) == "track_offer_seen":
			seen_event = event.get("payload", {}) as Dictionary
	_expect(
		str(screen.get("_selected_card_id")).is_empty()
		and (screen.get("_pending_confirm_binding") as Dictionary).is_empty()
		and (screen.get("_pending_target_event") as Dictionary).is_empty()
		and str(screen.get("_selected_region_id")).is_empty()
		and (screen.get("_v076_facility_target_context") as Dictionary).is_empty()
		and not bool(screen.get("_v076_facility_target_resume_scheduled"))
		and not region_popup.visible
		and str(screen.get("_monster_mode_popup_card_id")).is_empty()
		and not bool(arrangement.get("_target_selection_collapse_active")),
		"a valid production track click clears every old hand-target and popup state and restores the public arrangement"
	)
	_expect(
		int(screen.get("_track_card_activation_count")) == activation_before + 1
		and _intents.size() == intents_before_valid + 1
		and str(_intents.back().get("intent_kind", "")) == "track.acquire"
		and str((_intents.back().get("parameters", {}) as Dictionary).get("source_instance_id", "")) == str(canonical_item.get("instance_id")),
		"the valid switch counts one activation and emits exactly one acquisition for the canonical source"
	)
	_expect(
		str(selected_track.get("definition_id", "")) == str(canonical_item.get("definition_id"))
		and str(selected_track.get("primary_color", "")) == str(canonical_item.get("primary_color"))
		and str(pending_projection.get("definition_id", "")) == str(canonical_item.get("definition_id"))
		and str(track_event.get("card_definition_id", "")) == str(canonical_item.get("definition_id"))
		and str(seen_event.get("card_definition_id", "")) == str(canonical_item.get("definition_id"))
		and not JSON.stringify([selected_track, pending_projection, track_event, seen_event]).contains("SECRET_"),
		"a stale-but-still-present payload is accepted only through the canonical own-segment projection without private-field leakage"
	)
	var purchase_intent_id := str(_intents.back().get("intent_id", ""))
	screen.call("apply_receipt", {
		"intent_kind": "track.acquire",
		"intent_id": purchase_intent_id,
		"accepted": false,
		"reason_code": "source_not_in_actor_visible_segment",
	})
	var intents_after_rejection := _intents.size()
	screen.call("_confirm_current_action")
	_expect(
		_intents.size() == intents_after_rejection
		and str(screen.get("_current_action_mode")) == "idle"
		and (screen.get("_selected_track_item") as Dictionary).is_empty(),
		"direct Confirm after acquisition rejection cannot replay the cleared hand target"
	)
	if screen.playtest_presentation_event.is_connected(event_sink):
		screen.playtest_presentation_event.disconnect(event_sink)
	track_button.queue_free()
	await process_frame
	print("V076_TRACK_TARGET_INTERRUPTION|checks=%d|failures=%d|real_track_button=true|authority_mutation=false" % [_checks - initial_checks, _failures.size() - initial_failures])


func _test_public_stance_controls(screen: Control) -> void:
	var increase := screen.get_node("%IncreaseOption") as OptionButton
	var decrease := screen.get_node("%DecreaseOption") as OptionButton
	var apply := screen.get_node("%ApplyStanceButton") as Button
	var status := screen.get_node("%ActionStatus") as Label
	screen.call("apply_snapshot", _purchase_snapshot({}))
	var colors := ["life", "energy", "industry", "technology", "commerce", "shipping"]
	var locale := TranslationServer.get_locale()
	var en := locale.get_slice("_", 0) == "en"
	var names := ["Life", "Energy", "Industry", "Tech", "Commerce", "Shipping"] if en else ["生命", "能源", "工业", "科技", "商业", "航运"]
	var up := "Raise %s" if en else "上调 %s"
	var down := "Lower %s" if en else "下调 %s"
	var error_text := "Choose two different colors." if en else "轨道升降颜色必须不同"
	var success := "Preference recorded. At cycle end, votes set the next refill mix." if en else "供给意向已记录。周期结束时汇总投票，决定下轮补牌比重。"
	var heading := apply.get_parent().get_node("StanceLabel") as Label
	_expect(heading.tr(heading.text) == ("Supply preference" if en else "供给意向") and apply.text == ("Confirm" if en else "确认"), "supply preference has its own translated heading and confirmation")
	_expect(increase.tooltip_text == ("Propose a larger share of refills for this color next cycle." if en else "提议在下个颜色周期提高这种颜色的补牌比重。") and decrease.tooltip_text == ("Propose a smaller share of refills for this color next cycle." if en else "提议在下个颜色周期降低这种颜色的补牌比重。") and apply.tooltip_text == ("Record this choice for the next color cycle." if en else "记录本次选择，参与下个颜色周期的补牌决策。"), "direction and confirmation tooltips explain next-cycle timing")
	_expect(increase.item_count == colors.size() and decrease.item_count == colors.size(),
		"both public stance pickers offer the six track colors")
	if increase.item_count != colors.size() or decrease.item_count != colors.size():
		return
	_expect(increase.selected == 0 and decrease.selected == 1 and not apply.disabled,
		"submission begins with the original distinct stance choices and confirmation enabled")
	_expect(increase.text == up % names[0] and decrease.text == down % names[1],
		"closed public stance controls identify both their direction and their current color")
	var ids_match := true
	var increase_text_matches := true
	var decrease_text_matches := true
	for i in range(colors.size()):
		ids_match = ids_match and increase.get_item_metadata(i) == colors[i] and decrease.get_item_metadata(i) == colors[i]
		increase_text_matches = increase_text_matches and increase.get_item_text(i) == up % names[i]
		decrease_text_matches = decrease_text_matches and decrease.get_item_text(i) == down % names[i]
	_expect(ids_match, "both stance menus retain the same six ordered canonical color identities")
	_expect(increase_text_matches, "every increase menu entry exposes its direction and its localized color")
	_expect(decrease_text_matches, "every decrease menu entry exposes its direction and its localized color")
	var before := _intents.size()
	increase.select(4)
	decrease.select(5)
	_expect(increase.text == up % names[4] and decrease.text == down % names[5],
		"each changed selection keeps its direction visible with the popup closed")
	increase.grab_focus()
	var original_focus := screen.get_viewport().gui_get_focus_owner()
	TranslationServer.set_locale("zh_Hans" if en else "en")
	screen.call("_refresh_stance_copy")
	_expect(increase.text == ("上调 商业" if en else "Raise Commerce") and decrease.text == ("下调 航运" if en else "Lower Shipping") and increase.item_count == 6 and decrease.item_count == 6, "language change updates both closed controls in place")
	_expect(increase.get_item_metadata(increase.selected) == "commerce" and decrease.get_item_metadata(decrease.selected) == "shipping" and original_focus == increase and screen.get_viewport().gui_get_focus_owner() == original_focus and _intents.size() == before, "language refresh preserves selection, focus and zero submissions")
	TranslationServer.set_locale(locale)
	screen.call("_refresh_stance_copy")
	apply.pressed.emit()
	var last: Dictionary = {} if _intents.size() == before else _intents.back()
	_expect(_intents.size() == before + 1 and last.get("schema") == "V075ApplicationIntentV1"
		and last.get("intent_kind") == "track.set_stance" and not str(last.get("intent_id", "")).is_empty()
		and last.get("parameters") == {"increase_color":"commerce", "decrease_color":"shipping"},
		"applying separate colors preserves the directed typed track stance request")
	var before_equal := _intents.size()
	decrease.select(4)
	apply.pressed.emit()
	_expect(_intents.size() == before_equal and status.tr(status.text) == error_text,
		"equal colors display the existing rejection without dispatching a stance request")
	var id := str(last.get("intent_id", ""))
	var recorded := {"schema": "V075ApplicationReceiptV1", "intent_kind": "track.set_stance", "accepted": true, "action_id": "color_cycle.set_stance", "reason_code": "accepted", "public_facts": {"stance_recorded": true}, "intent_id": id, "request_id": "intent.stance.application." + id.sha256_text(), "receipt_id": "test.stance.terminal"}
	for changed: Dictionary in [{"intent_id": "test.foreign"}, {"public_facts": {}}, {"action_id": "track.acquire"}, {"request_id": "test.stale"}]:
		screen.call("apply_receipt", recorded.merged(changed, true))
		_expect(status.tr(status.text) == error_text, "unmatched stance receipt cannot replace current player feedback")
	screen.call("apply_receipt", recorded)
	_expect(status.tr(status.text) == success and _intents.size() == before_equal, "only a matching recorded stance reports next-cycle timing without another intent")
	apply.pressed.emit()
	screen.call("apply_receipt", recorded)
	_expect(status.tr(status.text) == error_text, "replayed terminal receipt cannot acknowledge another choice")
	decrease.select(5)
	apply.pressed.emit()
	var second := _intents.back() as Dictionary
	var second_id := str(second.get("intent_id", ""))
	var transport := {"schema": "V076BufferedApplicationInputV1", "intent_id": second_id, "intent_kind": "track.set_stance", "authority_committed": false, "pending": true, "buffered": true}
	screen.call("apply_receipt", transport)
	_expect(second_id != id and status.tr(status.text) != success, "buffering a new local input cannot mark it recorded")
	screen.call("apply_receipt", transport.merged({"schema": "V076BufferedInputCancellationV1", "cancelled": true}, true))
	screen.call("apply_receipt", recorded.merged({"intent_id": second_id, "request_id": "intent.stance.application." + second_id.sha256_text()}, true))
	_expect(status.tr(status.text) != success, "cancelled transport cannot complete a later matching receipt")
	print("V076_SUPPLY_PREFERENCE|locale=%s|items=%d|up=%s|down=%s|same=%s|recorded=%s" % [locale, increase.item_count, up % names[4], down % names[5], error_text, success])
	increase.select(0)
	decrease.select(1)


func _test_purchase_click_flow(screen: Control) -> void:
	# Use the original typed intent builder; it has no configured rules owner here.
	var builder := IntentBuilder.new()
	screen.set("_flow", builder)
	_test_public_stance_controls(screen)
	var initial_checks := _checks
	var initial_failures := _failures.size()
	_intents.clear()
	var item := {"instance_id": "track.fixture.purchase", "card_kind": "normal_card", "primary_color": "energy", "claimable": true}
	var face := InteractiveCardScene.instantiate() as Control
	root.add_child(face)
	face.call("configure", item, {"name": "测试供牌", "type": "设施", "cost": "现金1", "effect": "购买交互控件验证"}, false)
	face.connect("activated", Callable(screen, "_on_track_card_activated"))
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(12, 12)
	screen.call("apply_snapshot", _purchase_snapshot(item))
	face.call("_gui_input", click)
	_expect(_intents.size() == 1 and _intents[0].get("intent_kind") == "track.acquire", "real card input adapter emits one purchase intent")
	_expect(bool(screen.get("_action_submission_pending")), "purchase enters waiting before a final receipt")
	face.call("_gui_input", click)
	_expect(_intents.size() == 1, "second click while pending does not emit another purchase")
	var first_id: String = str(_intents[0].get("intent_id", "")) if not _intents.is_empty() else ""
	screen.call("apply_receipt", {"intent_kind": "track.acquire", "intent_id": first_id, "accepted": false, "reason_code": "source_not_in_actor_visible_segment"})
	_expect(not bool(screen.get("_action_submission_pending")) and str(screen.get("_current_action_mode")) == "idle", "final rejection restores idle interaction")
	_expect((screen.get("_selected_track_item") as Dictionary).is_empty() and (screen.get("_pending_deck_acquisition_contexts") as Dictionary).is_empty(), "rejection clears the old source and pending presentation context")
	face.call("_gui_input", click)
	_expect(_intents.size() == 2 and str(_intents[1].get("intent_id", "")) != first_id, "retry uses a new intent rather than replaying the rejected request")
	var retry_id: String = str(_intents[1].get("intent_id", "")) if _intents.size() > 1 else ""
	screen.call("apply_receipt", {"intent_kind": "track.acquire", "intent_id": retry_id, "accepted": false, "reason_code": "fixed_purchase_credit_unavailable"})
	screen.call("apply_snapshot", _purchase_snapshot(item, false))
	face.call("_gui_input", click)
	_expect(_intents.size() == 2 and not bool(screen.get("_action_submission_pending")), "displayed cash shortage blocks acquisition without creating a request")
	var hint := screen.get("_current_action_reason") as Label
	var expected_price := "Price 1 cash · You have 0 · Need 1 more" if TranslationServer.get_locale().get_slice("_", 0) == "en" else "需要¥1｜现有¥0｜还差¥1"
	_expect(
		hint.text == expected_price,
		"purchase tray displays the authoritative price, current cash and shortfall"
	)
	screen.call("apply_snapshot", _purchase_snapshot(item, true, 2))
	_expect(hint.text != Feedback.text_for_reason("fixed_purchase_credit_unavailable", false), "new affordable projection removes the old shortage hint")
	screen.call("apply_snapshot", _purchase_snapshot({}, true, 3))
	_expect(str(screen.get("_current_action_mode")) == "idle" and (screen.get("_selected_track_item") as Dictionary).is_empty() and not hint.visible, "supply leaving the visible segment clears old selection and actionable hint")
	var before_stale_click := _intents.size()
	face.call("_gui_input", click)
	_expect(_intents.size() == before_stale_click and not bool(screen.get("_action_submission_pending")), "stale card payload cannot buy a source missing from the current projection")
	await _test_targeted_hand_interrupted_by_track_input(screen, click)
	face.queue_free()
	await process_frame
	_intents.clear()
	screen.set("_flow", null)
	builder.free()
	print("V076_PURCHASE_CLICK_FLOW|checks=%d|failures=%d|natural_gameplay=false|authority_mutation=false" % [_checks - initial_checks, _failures.size() - initial_failures])


func _test_standard_end_progress() -> void:
	root.size = Vector2i(1280, 800)
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	var label := screen.find_child("PublicEndProgressLabel", true, false) as Label
	if label == null:
		_expect(false, "the authored player surface owns its dedicated public end-progress label")
		screen.queue_free()
		await process_frame
		return
	var status := screen.get("_action_status") as Label
	var banner := screen.get_node("%CurrentActionBanner") as Label
	var phase := screen.get_node("%PhaseLabel") as Label
	var title := screen.find_child("FeedTitle", true, false) as Label
	var original_title := title.text
	var finish := screen.get_node("%FinishMaintenanceButton") as Button
	var en_goal := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var wanted_tip := "Each facility build, upgrade or repair by any player adds 1 to the table goal.\nOnce the goal is met, settlement is checked after upkeep. Every seat must have led a round and all queued actions must be resolved.\nThe results show each player's facilities and total assets across all six colors." if en_goal else "全桌任何玩家完成一次设施建造、升级或修复，进度加 1。\n达标后，所有席位都领过一轮、待办行动已结清时，才会在维护结束后结算。\n结算面板列出每位玩家的设施数和六色资产总量。"
	var waiting := "当前：等待公开行动" if TranslationServer.get_locale().get_slice("_", 0) == "zh" else "Waiting for a public action"
	var emitted: Array[Dictionary] = []
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void: emitted.append(intent.duplicate(true)))
	# These are the real player-projection fields consumed through apply_snapshot.
	# The state marker is supplied only by the standard-match authority path.
	var base := {"ruleset_id": "v0.7.5", "match_id": "match.ui.end-progress.standard", "match_started": true,
		"viewer_id": "player.local", "local_player_id": "player.local", "phase": "submission",
		"batch_number": 1, "batch_id": "batch.match.ui.end-progress.standard.0001",
		"public_progress_points": 0, "public_progress_target": 8, "standard_end_progress_state": "tracking",
		"queued_actions": [], "public_history": [], "final_settlement": {}, "submission_locked": false, "maintenance_done": false}
	var cases: Array[Dictionary] = [
		{"name": "new standard match", "patch": {}, "text": "Table goal · Facility actions 0/8" if en_goal else "全场目标 · 设施行动 0/8"},
		{"name": "threshold alone grants no qualification", "patch": {"public_progress_points": 13}, "text": "Table goal · Facility actions 13/8 · Check after upkeep" if en_goal else "全场目标 · 设施行动 13/8 · 维护后检查"},
		{"name": "authority-confirmed qualification", "patch": {"public_progress_points": 13, "standard_end_progress_state": "qualified"}, "text": "Table goal · Facility actions 13/8 · Settlement pending" if en_goal else "全场目标 · 设施行动 13/8 · 等待终局结算"},
		{"name": "same-match next batch", "patch": {"public_progress_points": 14, "standard_end_progress_state": "qualified", "batch_number": 2,
			"batch_id": "batch.match.ui.end-progress.standard.0002"}, "text": "Table goal · Facility actions 14/8 · Settlement pending" if en_goal else "全场目标 · 设施行动 14/8 · 等待终局结算"},
		{"name": "qualified maintenance stays pending", "patch": {"public_progress_points": 14, "standard_end_progress_state": "qualified", "phase": "maintenance",
			"batch_number": 2, "batch_id": "batch.match.ui.end-progress.standard.0002"}, "text": "Table goal · Facility actions 14/8 · Settlement pending" if en_goal else "全场目标 · 设施行动 14/8 · 等待终局结算"},
		{"name": "fresh-match progress resets", "patch": {"match_id": "match.ui.end-progress.fresh", "batch_id": "batch.match.ui.end-progress.fresh.0001"}, "text": "Table goal · Facility actions 0/8" if en_goal else "全场目标 · 设施行动 0/8"},
		{"name": "missing standard marker", "patch": {}, "erase": "standard_end_progress_state", "text": ""},
		{"name": "missing points", "patch": {}, "erase": "public_progress_points", "text": ""},
		{"name": "missing target", "patch": {}, "erase": "public_progress_target", "text": ""},
		{"name": "zero target", "patch": {"public_progress_target": 0}, "text": ""},
		{"name": "tutorial counts grant no standard marker", "patch": {"match_id": "match.ui.end-progress.chapter", "batch_id": "batch.match.ui.end-progress.chapter.0001", "public_progress_points": 13},
			"erase": "standard_end_progress_state", "text": ""},
		{"name": "idle surface", "patch": {"phase": "idle", "match_started": false, "match_id": ""}, "text": ""},
		{"name": "terminal drain hides a stale qualified marker", "patch": {
			"phase": "terminal_draining", "public_progress_points": 14, "standard_end_progress_state": "qualified",
			"batch_number": 4, "batch_id": "batch.match.ui.end-progress.standard.0004"}, "text": ""},
		{"name": "terminal drain without a standard marker", "patch": {
			"phase": "terminal_draining", "public_progress_points": 14,
			"batch_number": 4, "batch_id": "batch.match.ui.end-progress.standard.0004"},
			"erase": "standard_end_progress_state", "text": ""},
		{"name": "failed state hides a retained qualified marker", "patch": {
			"phase": "failed", "public_progress_points": 14, "standard_end_progress_state": "qualified"}, "text": ""},
		{"name": "failed state without a standard marker", "patch": {"phase": "failed"},
			"erase": "standard_end_progress_state", "text": ""},
		{"name": "final settlement uses its existing surface", "patch": {"phase": "settled", "public_progress_points": 14, "standard_end_progress_state": "qualified",
			"final_settlement": {"accepted": true}}, "text": ""},
		{"name": "at the exact threshold during resolution", "goal_only": true, "patch": {"phase": "resolving", "public_progress_points": 8}, "text": "Table goal · Facility actions 8/8 · Check after upkeep" if en_goal else "全场目标 · 设施行动 8/8 · 维护后检查"},
		{"name": "finish your own maintenance after reaching the goal", "goal_only": true, "patch": {"phase": "maintenance", "public_progress_points": 11}, "text": "Table goal · Facility actions 11/8 · Finish Maintenance" if en_goal else "全场目标 · 设施行动 11/8 · 完成维护", "finishing": true},
		{"name": "your upkeep is complete; do not request a second finish", "goal_only": true, "patch": {"phase": "maintenance", "public_progress_points": 11, "maintenance_done": true}, "text": "Table goal · Facility actions 11/8 · Waiting for upkeep to end" if en_goal else "全场目标 · 设施行动 11/8 · 等待维护结束", "finishing": false},
		{"name": "a missing local upkeep flag gives no finish instruction", "goal_only": true, "patch": {"phase": "maintenance", "public_progress_points": 11}, "text": "Table goal · Facility actions 11/8 · Waiting for upkeep to end" if en_goal else "全场目标 · 设施行动 11/8 · 等待维护结束", "erase": "maintenance_done"},
		{"name": "eight seat goal", "goal_only": true, "patch": {"public_progress_target": 16, "public_progress_points": 9}, "text": "Table goal · Facility actions 9/16" if en_goal else "全场目标 · 设施行动 9/16"},
		{"name": "eight seat qualified", "goal_only": true, "patch": {"public_progress_target": 16, "public_progress_points": 19, "standard_end_progress_state": "qualified"}, "text": "Table goal · Facility actions 19/16 · Settlement pending" if en_goal else "全场目标 · 设施行动 19/16 · 等待终局结算"},
		{"name": "confirmed goal before the fourth seat has led", "seats": 4, "goal_only": true, "patch": {"batch_number": 2, "public_progress_points": 10, "standard_end_progress_state": "qualified"}, "text": "Goal met (10/8) · Round 2 of at least 4" if en_goal else "目标已达成（10/8）· 第 2 轮，至少需 4 轮"},
		{"name": "eight-seat minimum comes from the public roster", "seats": 8, "goal_only": true, "patch": {"batch_number": 2, "public_progress_target": 16, "public_progress_points": 19, "standard_end_progress_state": "qualified"}, "text": "Goal met (19/16) · Round 2 of at least 8" if en_goal else "目标已达成（19/16）· 第 2 轮，至少需 8 轮"},
		{"name": "minimum reached while actions can still be pending", "seats": 4, "goal_only": true, "patch": {"batch_number": 4, "public_progress_points": 20, "standard_end_progress_state": "qualified"}, "text": "Goal met (20/8) · Settlement check after upkeep" if en_goal else "目标已达成（20/8）· 维护后检查结算"},
		{"name": "ignore a noninteger target", "goal_only": true, "patch": {"public_progress_target": "8"}, "text": ""},
		{"name": "ignore a negative public count", "goal_only": true, "patch": {"public_progress_points": -1}, "text": ""},
		{"name": "ignore an unknown standard marker", "goal_only": true, "patch": {"standard_end_progress_state": "unverified"}, "text": ""},
	]
	var phase_text := {
		"submission": "提交窗口", "resolving": "匿名轮转结算", "maintenance": "手牌维护", "idle": "待命", "settled": "终局结算",
		"terminal_draining": "正在结算剩余行动", "failed": "运行故障",
	}
	for case: Dictionary in cases:
		var snapshot := base.merged(case["patch"] as Dictionary, true)
		if case.has("seats"):
			var roster: Array = []
			for seat in range(int(case.seats)):
				var actor_id := "player.local" if seat == 0 else "player.ai.%d" % seat
				roster.append({"player_id": actor_id, "display_name": actor_id, "public_order_index": seat, "is_local_player": seat == 0, "is_ai": seat != 0})
			snapshot["roster"] = roster
		if case.has("erase"):
			snapshot.erase(case["erase"])
		var checksum := JSON.stringify(snapshot).sha256_text()
		screen.set("_viewer_player_id", "player.local")
		status.text = "保留原有行动反馈"
		screen.call("apply_snapshot", snapshot)
		await process_frame
		await process_frame
		var expected := str(case["text"])
		_expect(label.visible == (not expected.is_empty()) and (expected.is_empty() or label.text == expected),
			"dedicated end-progress text follows the real public state: " + str(case["name"]))
		_expect(JSON.stringify(snapshot).sha256_text() == checksum and screen.get("_v075_snapshot") == snapshot and emitted.is_empty(),
			"end-progress presentation preserves the caller checksum, exact match/batch snapshot and intent count: " + str(case["name"]))
		if not expected.is_empty():
			var drawn_width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			_expect(label.is_visible_in_tree() and label.tr(label.tooltip_text) == wanted_tip and label.get_line_count() == 1 and drawn_width <= label.size.x + 0.5,
				"the complete caption fits beside the actual controls and the complete rule help is localized")
		if case.has("finishing"):
			_expect(finish.is_visible_in_tree() and (not finish.disabled) == bool(case["finishing"]), "the local finish instruction matches the real action button")
		print("V076_STANDARD_END_PROGRESS_CASE|case=%s|locale=%s|phase=%s|marker=%s|points=%s|target=%s|finish_enabled=%s|visible=%s|caption=%s|help=%s" % [case["name"], TranslationServer.get_locale(), snapshot.get("phase"), snapshot.get("standard_end_progress_state"), snapshot.get("public_progress_points"), snapshot.get("public_progress_target"), finish.is_visible_in_tree() and not finish.disabled, label.is_visible_in_tree(), JSON.stringify(label.text), JSON.stringify(label.tr(label.tooltip_text)) if not expected.is_empty() else ""])
		var wanted_phase := phase.tr(str(phase_text[snapshot["phase"]]), &"phase_clock")
		if not case.get("goal_only", false):
			print("V076_FEEDBACK_END_PHASE|case=%s|locale=%s|phase=%s|banner=%s|feed=%s|action_status=%s" % [case["name"], TranslationServer.get_locale(), phase.text, banner.text, title.text, status.text])
		_expect(phase.text == wanted_phase and banner.text == waiting and title.text == original_title
			and status.text == "保留原有行动反馈", "end-progress leaves existing phase, action, feed heading and receipt feedback text intact: " + str(case["name"]))
	screen.queue_free()
	await process_frame


func _test_opening_resolution_feedback() -> void:
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	var local := "player.local"
	var match_id := "match.ui.opening"
	var batch := "batch." + match_id + ".0001"
	var action := "action." + batch + "." + local + ".000016"
	var card := "dbg.player.local.000005"
	var definition := "starter.facility.factory.industry.rank_1"
	var region := "region.000"
	var slot := "slot.region.000.factory.industry"
	var id := "receipt." + batch + ".anonymous.000000.5521a215a28aba55"
	var play := "intent.play." + action
	var queue := {"schema": "V075ApplicationReceiptV1", "ruleset_id": "v0.7.5", "intent_kind": "card.queue", "intent_id": "intent.fixture.1", "accepted": true, "reason_code": "card_action_prebound", "actor_id": local, "queue_size": 1,
		"binding": {"action_id": action, "actor_id": local, "card_instance_id": card, "card_definition_id": definition, "target_bound": true, "target_region_id": region, "target_slot_id": slot, "authority_zone": "committed_escrow", "facility_action_mode": "BUILD_NEW", "card_reservation_request_id": "intent.reserve." + action}}
	var private_discard := {"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1", "receipt_scope": "owner_private", "owner_player_id": local, "current_player_authorized": true, "accepted": true, "event_kind": "CARD_DISCARD", "batch_id": batch, "card_instance_id": card, "card_definition_id": definition, "source_zone": "committed_escrow", "target_zone": "discard", "destination_zone": "discard", "source_authority_receipt_id": play, "source_receipt_id": play, "source_public_receipt_id": id, "public_resolution_receipt_id": id}
	var built := {"combat_receipt_id": id, "anonymous_action_id": "anonymous.000000", "accepted": true, "action_domain": "facility", "facility_action_mode": "BUILD_NEW", "facility_created": true, "facility_type": "factory", "industry_id": "industry", "target_region_id": region, "target_slot_id": slot, "normal_card_destination": "discard", "action_slot_refunded": false, "asset_reservation_released": false, "outcome_id": "facility_action_resolved", "reason_code": "facility_action_resolved"}
	var taken := built.duplicate(true)
	taken.merge({"facility_created": false, "asset_reservation_released": true, "outcome_id": "facility_action_fizzled", "reason_code": "facility_target_invalid_slot_occupied"}, true)
	var opening := {"ruleset_id": "v0.7.5", "match_id": match_id, "match_started": true, "viewer_id": local, "local_player_id": local,
		"batch_id": batch, "batch_number": 1, "phase": "submission", "submission_locked": false, "maintenance_done": false, "standard_end_progress_state": "tracking", "public_history": [], "queued_actions": [],
		"map_player_projection": {"region_popup_by_id": {region: {"display_name": "区域 01"}}}}
	var next := opening.duplicate(true)
	next.merge({"batch_number": 2, "batch_id": "batch." + match_id + ".0002", "public_history": [built]}, true)
	var finished := {"schema": "V075ApplicationReceiptV1", "ruleset_id": "v0.7.5", "intent_kind": "maintenance.finish", "accepted": true, "actor_id": local, "intent_id": "intent.fixture.upkeep", "reason_code": "maintenance_already_finished"}
	var subject := Feedback.opening_build_binding(queue, batch, local)
	var waiting := "维护已完成，等待下一阶段。"
	var en := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var generic := "Plan your next action." if en else "请选择下一项行动。"
	var success := "Your factory was built in Region 01. Plan your next action." if en else "你的工厂已在区域 01建成。请选择下一项行动。"
	var occupied := "Your factory was not built. The slot in Region 01 was taken. Plan your next action." if en else "你的工厂未建成。区域 01的槽位已被占用。请选择下一项行动。"
	var status := screen.get_node("%ActionStatus") as Label
	var intents: Array = []
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void: intents.append(intent.duplicate(true)))
	var input_digest := JSON.stringify([queue, private_discard, built, taken])
	for invalid: Dictionary in [{"owner_player_id": "player.other"}, {"current_player_authorized": false}, {"batch_id": "batch.foreign.0001"}, {"card_instance_id": "different"}, {"source_receipt_id": "unrelated"}, {"source_authority_receipt_id": "unrelated"}, {"receipt_scope": "public"}, {"target_zone": "hand"}, {"public_resolution_receipt_id": "other"}]:
		var r := private_discard.duplicate(true)
		r.merge(invalid, true)
		_expect(Feedback.opening_discard_public_id(r, subject, batch, local).is_empty(), "opening discard refuses unrelated provenance " + str(invalid.keys()[0]))
	_expect(Feedback.opening_discard_public_id(private_discard, subject, batch, local) == id, "authorized discard binds the committed card to its anonymous public receipt")
	_expect(Feedback.opening_build_binding(queue, "batch.other.0001", local).is_empty() and Feedback.opening_build_binding(queue, batch, "player.other").is_empty(), "wrong match and viewer cannot register an opening play")
	_expect(Feedback.opening_public_result([built, built], id, subject, batch) == "built" and Feedback.opening_public_result([taken], id, subject, batch) == "occupied", "identical public replay keeps its one outcome and occupied is distinct")
	_expect(Feedback.opening_public_result([built, taken], id, subject, batch).is_empty(), "conflicting public receipt with identical ID never attributes an outcome")
	for invalid: Dictionary in [{"target_slot_id": "other"}, {"target_region_id": "other"}, {"industry_id": "other"}, {"facility_type": "market"}, {"actor_id": "other"}, {"combat_receipt_id": id + "x"}, {"reason_code": "facility_target_invalid_generation_changed"}, {"action_slot_refunded": true}]:
		var r := taken.duplicate(true)
		r.merge(invalid, true)
		_expect(Feedback.opening_public_result([r], id, subject, batch).is_empty(), "public opening result refuses incompatible aftermath " + str(invalid.keys()[0]))
	screen.call("apply_snapshot", opening)
	screen.call("apply_receipt", queue)
	screen.call("apply_receipt", queue)
	screen.call("apply_deck_lifecycle_receipt", private_discard)
	var maintenance := opening.duplicate(true)
	maintenance.phase = "maintenance"
	maintenance.public_history = [built]
	screen.call("apply_receipt", {"intent_kind": "submission.lock", "accepted": true, "reason_code": "submission_locked_with_full_asset_reservation"})
	screen.call("apply_snapshot", maintenance)
	_expect(status.text == "维护阶段：可合成卡牌或点击「完成维护」。", "locking a real action displays the upkeep instruction while upkeep is active")
	screen.call("apply_snapshot", next)
	_expect(status.text == success, "a new actionable round replaces the old upkeep instruction with the owner's verified result before a finish receipt arrives")
	screen.call("apply_snapshot", maintenance)
	screen.call("apply_receipt", finished)
	_expect(status.text == waiting, "prior upkeep still waits before a new submission window")
	var locked := next.duplicate(true)
	locked.submission_locked = true
	screen.call("apply_snapshot", locked)
	_expect(status.text == waiting, "a locked second submission does not invite planning")
	screen.call("apply_snapshot", next)
	_expect(status.text == success, "a real second open submission shows one person's joined factory result")
	print("V076_OPENING_RESOLUTION|case=built|locale=%s|display=%s" % [TranslationServer.get_locale(), status.text])
	var alternative := next.duplicate(true)
	alternative.public_history = [taken]
	screen.call("apply_snapshot", alternative)
	_expect(status.text == occupied, "a verified lost slot shows the affected local factory and next action")
	print("V076_OPENING_RESOLUTION|case=occupied|locale=%s|display=%s" % [TranslationServer.get_locale(), status.text])
	alternative.public_history = [built, taken]
	screen.call("apply_snapshot", alternative)
	_expect(status.text == generic, "two incompatible public results leave only the next-action cue")
	screen.call("apply_receipt", {"intent_kind": "combat.monster_private_skill.request", "accepted": true, "reason_code": "private_skill_request_accepted"})
	var newer := status.text
	screen.call("apply_receipt", finished)
	screen.call("apply_snapshot", next)
	_expect(not newer.is_empty() and newer != generic and status.text == newer, "old maintenance replay does not override a newer skill status")
	screen.call("apply_snapshot", opening)
	var other := queue.duplicate(true)
	other.queue_size = 2
	other.binding.action_id = action + "2"
	screen.call("apply_receipt", other)
	screen.call("apply_snapshot", maintenance)
	screen.call("apply_receipt", finished)
	screen.call("apply_snapshot", next)
	_expect(status.text == generic, "multiple different local cards never produce a single-card batch result")
	print("V076_OPENING_RESOLUTION|case=multiple|locale=%s|display=%s" % [TranslationServer.get_locale(), status.text])
	var fresh := next.duplicate(true)
	fresh.match_id = "match.fresh"
	fresh.batch_id = "batch.match.fresh.0002"
	screen.call("apply_snapshot", fresh)
	screen.call("apply_receipt", finished)
	_expect(status.text == generic and (screen.get("_opening_play") as Dictionary).is_empty(), "a new match clears receipt linkage")
	_expect(intents.is_empty() and JSON.stringify([queue, private_discard, built, taken]) == input_digest, "opening status emits no game intent and preserves authority receipt inputs")
	screen.queue_free()
	await process_frame


func _test_standard_supply_rotation() -> void:
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	var en := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var meta := screen.get_node("%TrackMeta") as Label
	var intents: Array = []
	screen.application_intent_requested.connect(func(value: Dictionary) -> void: intents.append(value))
	var view := _purchase_snapshot({"instance_id": "item.test.supply", "card_kind": "normal_card", "claimable": true, "primary_color": "energy"}, true, 0)
	var match_id := "match.fixture.supply"
	var first := "batch." + match_id + ".0001"
	view.merge({"ruleset_id": "v0.7.5", "match_started": true, "match_id": match_id, "batch_id": first, "local_player_id": "player.local", "standard_end_progress_state": "tracking", "maintenance_done": false})
	view.unified_track.public_facts["card_kind_ratio_basis_points"] = {"normal_card": 6000, "commodity_card": 4000}
	view.unified_track.viewer_private_facts["own_pending_stance"] = {"private_name": "PRIVATE_STANCE_SENTINEL"}
	var before := JSON.stringify(view)
	screen.call("apply_snapshot", view)
	var current := "Available this batch · 1/10" if en else "本批可取 · 1/10"
	var upkeep := "Upkeep · Supply closed · 1/10" if en else "维护中 · 暂停取牌 · 1/10"
	var rotated := "Supply rotated · 1/10" if en else "供给已轮换 · 1/10"
	var stats := "Offers shown 1/10 · Empty slots 9 · Rotation 0" if en else "当前可见 1/10 · 空位 9 · 轮换序号 0"
	var pool := "The generation pool contains 60% normal cards and 40% goods." if en else "生成牌池含 60% 普通牌、40% 商品。"
	var direction := "Each rotation moves the supply one space to the right." if en else "每次轮换，供给沿轨道向右移一格。"
	var initial_guide := "Buy a normal card at its shown price or claim available goods for free. The supply rotates if another batch begins." if en else "可购买标价的普通牌，或免费领取可取商品。若进入下一批，供给会先轮换。"
	var upkeep_guide := "You can’t take offers during upkeep. If another batch begins, the supply rotates after everyone finishes upkeep." if en else "维护中不能取牌。若还有下一批，全桌结束维护后供给会轮换。"
	var next_guide := "Choose from the offers now available. Check each card for its price." if en else "请从当前可取牌中选择，价格以牌上显示为准。"
	var changed_stats := "Offers shown 1/10 · Empty slots 9 · Rotation 1" if en else "当前可见 1/10 · 空位 9 · 轮换序号 1"
	_expect(meta.text == current and meta.tooltip_text == "\n".join([initial_guide, stats, pool, direction]) and meta.mouse_filter == Control.MOUSE_FILTER_PASS, "own currently available offer has accurate counts, generation rules and pointer help")
	screen.call("_advance_track_presentation", 0.016)
	_expect(meta.text == current and before == JSON.stringify(view), "ordinary rail updates preserve the localized text and projections")
	print("V076_SUPPLY_ROTATION|case=initial|locale=%s|text=%s" % [TranslationServer.get_locale(), meta.text])
	var empty := view.duplicate(true)
	empty.unified_track.viewer_private_facts.own_segment_items = []
	screen.call("apply_snapshot", empty)
	_expect(meta.text == ("No offers available · 0/10" if en else "目前无可取牌 · 0/10") and meta.tooltip_text.contains("0/10") and not meta.tooltip_text.contains("PRIVATE_STANCE_SENTINEL"), "same-sequence removal leaves ten vacancies and publishes no rotation or private stance")
	var maintenance := view.duplicate(true)
	maintenance.phase = "maintenance"
	screen.call("apply_snapshot", maintenance)
	_expect(meta.text == upkeep and meta.tooltip_text == "\n".join([upkeep_guide, stats, pool, direction]), "maintenance states its actual restriction and conditional continuation")
	print("V076_SUPPLY_ROTATION|case=maintenance|locale=%s|text=%s" % [TranslationServer.get_locale(), meta.text])
	var next := view.duplicate(true)
	next.batch_number = 2
	next.batch_id = "batch." + match_id + ".0002"
	next.unified_track.public_facts.scroll_sequence = 1
	var request := "intent.track.advance.1"
	var receipt := V07UnifiedCardTrackCore.sealed_copy({"interface_id": V07UnifiedCardTrackCore.RECEIPT_INTERFACE_ID, "accepted": true, "request_id": request, "receipt_id": "receipt." + request.sha256_text().left(32), "action_id": "unified_track.advance", "public_facts": {"advanced_steps": 1, "track_revision": 2}}, "receipt_fingerprint")
	receipt.public_facts["authoritative_scroll_sequence"] = 1
	receipt["presentation_source_batch_id"] = first
	var receipt_before := JSON.stringify(receipt)
	screen.call("apply_snapshot", next)
	_expect(meta.text == current, "a changed sequence and new batch alone do not claim a confirmed handoff")
	var bad := receipt.duplicate(true)
	bad.presentation_source_batch_id = "batch.match.foreign.0001"
	screen.call("_remember_standard_supply_advance", bad, 1)
	_expect(meta.text == current, "foreign match replay with identical sequence and request cannot claim rotation")
	bad = receipt.duplicate(true)
	bad.public_facts.track_revision = 8
	screen.call("_remember_standard_supply_advance", bad, 1)
	_expect(meta.text == current, "a modified signed receipt cannot claim a handoff")
	screen.call("_remember_standard_supply_advance", receipt, 1)
	_expect(meta.text == rotated and meta.tooltip_text == "\n".join([next_guide, changed_stats, pool, direction]), "only matching batch, sealed advance and same visible sequence explain the new offers")
	screen.call("_advance_track_presentation", 0.016)
	screen.call("_remember_standard_supply_advance", receipt, 1)
	_expect(meta.text == rotated and JSON.stringify(receipt) == receipt_before and intents.is_empty(), "duplicate presentation is idempotent and emits no action")
	print("V076_SUPPLY_ROTATION|case=rotated|locale=%s|text=%s" % [TranslationServer.get_locale(), meta.text])
	var fresh := next.duplicate(true)
	fresh.match_id = "match.fresh"
	fresh.batch_id = "batch.match.fresh.0002"
	screen.call("apply_snapshot", fresh)
	screen.call("_remember_standard_supply_advance", receipt, 1)
	_expect(meta.text == current and (screen.get("_standard_supply_advance") as Dictionary).is_empty(), "new match clears the old source even when the new sequence is numerically identical")
	var unaffordable := fresh.duplicate(true)
	unaffordable.v076_own_track_purchase_quotes.quotes_by_source_id["item.test.supply"].credits_affordable = false
	screen.call("apply_snapshot", unaffordable)
	_expect(meta.text == ("No offers available · 1/10" if en else "目前无可取牌 · 1/10"), "visible unaffordable stock never receives the available headline")
	screen.queue_free()
	await process_frame


func _test_market_footer_lifecycle_feedback() -> void:
	var original_locale := TranslationServer.get_locale()
	for locale_code: String in ["en", "zh_Hans"]:
		TranslationServer.set_locale(locale_code)
		await _run_market_footer_lifecycle_cases(locale_code == "en")
	TranslationServer.set_locale(original_locale)


func _run_market_footer_lifecycle_cases(en: bool) -> void:
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	var local := "player.local"
	var match_id := "match.ui.market.lifecycle"
	var queued_text := "行动已入队，待本批锁定。"
	var locked_text := "行动已锁定，等待结算。"
	var generic := "Plan your next action." if en else "请选择下一项行动。"
	var r1_factory_built := "Your factory was built in Region 01. Plan your next action." if en else "你的工厂已在区域 01建成。请选择下一项行动。"
	var r2_market_built := "Your market was built in Region 01. Plan your next action." if en else "你的市场已在区域 01建成。请选择下一项行动。"
	var r2_market_taken := "Your market was not built. The slot in Region 01 was taken. Plan your next action." if en else "你的市场未建成。区域 01的槽位已被占用。请选择下一项行动。"
	var r2_dual_expected := (
		"Your market was not built. The slot in Region 01 was taken. Your market was built in Region 02. Plan your next action."
		if en else
		"你的市场未建成。区域 01的槽位已被占用。你的市场已在区域 02建成。请选择下一项行动。"
	)
	var status := screen.get_node("%ActionStatus") as Label
	var lock_btn := screen.get_node("%LockButton") as Button
	var intents: Array = []
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void: intents.append(intent.duplicate(true)))
	var regions := {
		"region.000": {"display_name": "区域 01"},
		"region.001": {"display_name": "区域 02"},
		"region.002": {"display_name": "区域 03"},
	}
	var make_snap := func(mid: String, num: int, phase: String, locked: bool, queue_arr: Array, history_arr: Array) -> Dictionary:
		return {
			"ruleset_id": "v0.7.5", "match_id": mid, "match_started": true,
			"viewer_id": local, "local_player_id": local,
			"batch_id": "batch.%s.%04d" % [mid, num], "batch_number": num,
			"phase": phase, "submission_locked": locked, "maintenance_done": false,
			"standard_end_progress_state": "tracking",
			"public_history": history_arr.duplicate(true),
			"queued_actions": queue_arr.duplicate(true),
			"map_player_projection": {"region_popup_by_id": regions.duplicate(true)},
		}
	var make_queue := func(batch: String, seq: String, card_id: String, def_id: String, region: String, facility: String, industry: String, qsize: int = 1) -> Dictionary:
		var action_id := "action.%s.%s.%s" % [batch, local, seq]
		return {
			"schema": "V075ApplicationReceiptV1", "ruleset_id": "v0.7.5",
			"intent_kind": "card.queue", "intent_id": "intent.queue." + seq,
			"accepted": true, "reason_code": "card_action_prebound", "actor_id": local, "queue_size": qsize,
			"binding": {
				"action_id": action_id, "actor_id": local,
				"card_instance_id": card_id, "card_definition_id": def_id,
				"target_bound": true, "target_region_id": region,
				"target_slot_id": "slot.%s.%s.%s" % [region, facility, industry],
				"authority_zone": "committed_escrow", "facility_action_mode": "BUILD_NEW",
				"card_reservation_request_id": "intent.reserve." + action_id,
			},
		}
	var make_discard := func(batch: String, action_id: String, card_id: String, def_id: String, pub_id: String) -> Dictionary:
		var play := "intent.play." + action_id
		return {
			"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1",
			"receipt_scope": "owner_private", "owner_player_id": local, "current_player_authorized": true,
			"accepted": true, "event_kind": "CARD_DISCARD", "batch_id": batch,
			"card_instance_id": card_id, "card_definition_id": def_id,
			"source_zone": "committed_escrow", "target_zone": "discard", "destination_zone": "discard",
			"source_authority_receipt_id": play, "source_receipt_id": play,
			"source_public_receipt_id": pub_id, "public_resolution_receipt_id": pub_id,
		}
	var make_public := func(batch: String, anon: String, suffix: String, region: String, facility: String, industry: String, built: bool) -> Dictionary:
		var pub_id := "receipt.%s.%s.%s" % [batch, anon, suffix]
		return {
			"combat_receipt_id": pub_id, "anonymous_action_id": anon, "accepted": true,
			"action_domain": "facility", "facility_action_mode": "BUILD_NEW",
			"facility_created": built, "facility_type": facility, "industry_id": industry,
			"target_region_id": region, "target_slot_id": "slot.%s.%s.%s" % [region, facility, industry],
			"normal_card_destination": "discard", "action_slot_refunded": false,
			"asset_reservation_released": not built,
			"outcome_id": "facility_action_resolved" if built else "facility_action_fizzled",
			"reason_code": "facility_action_resolved" if built else "facility_target_invalid_slot_occupied",
		}

	# Case 1: R1 factory -> R2 shipping market -> natural R3 (no new order), including LockButton temporarily disabled
	var b1 := "batch.%s.0001" % match_id
	var b2 := "batch.%s.0002" % match_id
	var b3 := "batch.%s.0003" % match_id
	var b4 := "batch.%s.0004" % match_id
	var q1: Dictionary = make_queue.call(b1, "000001", "card.r1.fac", "starter.facility.factory.industry.rank_1", "region.000", "factory", "industry", 1)
	var p1: Dictionary = make_public.call(b1, "anonymous.000000", "a1", "region.000", "factory", "industry", true)
	var d1: Dictionary = make_discard.call(b1, str(q1.binding.action_id), "card.r1.fac", "starter.facility.factory.industry.rank_1", str(p1.combat_receipt_id))
	screen.call("apply_snapshot", make_snap.call(match_id, 1, "submission", false, [], []))
	screen.call("apply_receipt", q1)
	_expect(status.text == queued_text, "R1 factory queue sets queued footer (" + ("en" if en else "zh") + ")")
	screen.call("apply_deck_lifecycle_receipt", d1)
	screen.call("apply_snapshot", make_snap.call(match_id, 2, "submission", false, [], [p1]))
	_expect(status.text == r1_factory_built, "R1->R2 regression preserves verified factory result (" + ("en" if en else "zh") + ")")

	# R2 shipping market queued -> settles naturally into R3 WITHOUT private discard first
	var q2: Dictionary = make_queue.call(b2, "000002", "card.r2.mkt", "starter.facility.market.shipping.rank_1", "region.000", "market", "shipping", 1)
	var p2: Dictionary = make_public.call(b2, "anonymous.000007", "b2", "region.000", "market", "shipping", true)
	var d2: Dictionary = make_discard.call(b2, str(q2.binding.action_id), "card.r2.mkt", "starter.facility.market.shipping.rank_1", str(p2.combat_receipt_id))
	screen.call("apply_receipt", q2)
	_expect(status.text == queued_text, "R2 shipping market queue sets queued footer (" + ("en" if en else "zh") + ")")
	screen.call("apply_snapshot", make_snap.call(match_id, 2, "submission", false, [{"action_id": q2.binding.action_id, "actor_id": local}], [p1]))
	_expect(status.text == queued_text, "R2 snapshot refresh keeps active R2 queued footer (" + ("en" if en else "zh") + ")")
	# Simulate R3 opening while LockButton is temporarily disabled (publication draining) with no R2 discard
	lock_btn.disabled = true
	screen.call("apply_snapshot", make_snap.call(match_id, 3, "submission", false, [], [p1, p2]))
	_expect(status.text == generic, "R3 open clears stale R2 queued footer immediately even without private discard or enabled lock button (" + ("en" if en else "zh") + ")")
	# Once exact private discard arrives for R2, R3 upgrades from neutral to verified market build
	screen.call("apply_deck_lifecycle_receipt", d2)
	screen.call("apply_deck_lifecycle_receipt", d2)
	_expect(status.text == r2_market_built, "R3 upgrades cleanly once exact R2 private discard arrives and stays idempotent on replay (" + ("en" if en else "zh") + ")")

	# Case 2: R3 new legal order stays queued across view refresh, detail popup open/close, tab switch, and late R2 receipts
	var q3: Dictionary = make_queue.call(b3, "000003", "card.r3.mkt", "starter.facility.market.energy.rank_1", "region.001", "market", "energy", 1)
	var p3: Dictionary = make_public.call(b3, "anonymous.000009", "c3", "region.001", "market", "energy", true)
	var d3: Dictionary = make_discard.call(b3, str(q3.binding.action_id), "card.r3.mkt", "starter.facility.market.energy.rank_1", str(p3.combat_receipt_id))
	var r3_queued_row := {"action_id": q3.binding.action_id, "actor_id": local}
	screen.call("apply_receipt", q3)
	_expect(status.text == queued_text, "R3 new order sets queued footer (" + ("en" if en else "zh") + ")")
	# Refresh before queued_actions populates AND after queued_actions populates
	screen.call("apply_snapshot", make_snap.call(match_id, 3, "submission", false, [], [p1, p2]))
	_expect(status.text == queued_text, "R3 new order survives transient snapshot before queued_actions syncs (" + ("en" if en else "zh") + ")")
	screen.call("apply_snapshot", make_snap.call(match_id, 3, "submission", false, [r3_queued_row], [p1, p2]))
	_expect(status.text == queued_text, "R3 new order persists on live snapshot refresh (" + ("en" if en else "zh") + ")")
	# Open & close detail popup, switch hand tabs, replay late R2 maintenance & discard
	(screen.get("_region_popup") as Control).visible = true
	screen.call("_refresh_opening_feedback")
	(screen.get("_region_popup") as Control).visible = false
	screen.call("_on_region_popup_closed_for_action")
	screen.set("_active_hand_category", "commodity")
	screen.call("_refresh_opening_feedback")
	screen.set("_active_hand_category", "general")
	screen.call("apply_receipt", {"schema": "V075ApplicationReceiptV1", "ruleset_id": "v0.7.5", "intent_kind": "maintenance.finish", "accepted": true, "actor_id": local, "reason_code": "maintenance_already_finished"})
	screen.call("apply_deck_lifecycle_receipt", d2)
	_expect(status.text == queued_text, "R3 new queued footer survives detail open/close, tab switch, late maintenance and old R2 discard (" + ("en" if en else "zh") + ")")
	# R3 locks then settles into R4 -> stale R3 locked/queued clears
	screen.call("apply_receipt", {"intent_kind": "submission.lock", "accepted": true, "reason_code": "submission_locked_with_full_asset_reservation", "actor_id": local})
	_expect(status.text == locked_text, "R3 lock sets locked footer (" + ("en" if en else "zh") + ")")
	screen.call("apply_deck_lifecycle_receipt", d3)
	screen.call("apply_snapshot", make_snap.call(match_id, 4, "submission", false, [], [p1, p2, p3]))
	_expect(status.text == ("Your market was built in Region 02. Plan your next action." if en else "你的市场已在区域 02建成。请选择下一项行动。"), "R4 open clears R3 locked footer and shows verified R3 market result (" + ("en" if en else "zh") + ")")

	# Case 3: Same-slot contention (anonymous rival builds slot, local same-slot fizzles; single and dual local cards)
	var cm := "match.ui.contention"
	var cb2 := "batch.%s.0002" % cm
	var rival_built: Dictionary = make_public.call(cb2, "anonymous.000001", "rv1", "region.000", "market", "commerce", true)
	var local_fizzle: Dictionary = make_public.call(cb2, "anonymous.000004", "lf1", "region.000", "market", "commerce", false)
	var local_other_built: Dictionary = make_public.call(cb2, "anonymous.000005", "lb2", "region.001", "market", "energy", true)
	var cq1: Dictionary = make_queue.call(cb2, "000010", "card.c1", "starter.facility.market.commerce.rank_1", "region.000", "market", "commerce", 1)
	var cq2: Dictionary = make_queue.call(cb2, "000011", "card.c2", "starter.facility.market.energy.rank_1", "region.001", "market", "energy", 2)
	var cd1: Dictionary = make_discard.call(cb2, str(cq1.binding.action_id), "card.c1", "starter.facility.market.commerce.rank_1", str(local_fizzle.combat_receipt_id))
	var cd2: Dictionary = make_discard.call(cb2, str(cq2.binding.action_id), "card.c2", "starter.facility.market.energy.rank_1", str(local_other_built.combat_receipt_id))
	var contention_digest := JSON.stringify([rival_built, local_fizzle, local_other_built, cq1, cq2, cd1, cd2])
	# 3a: Single local card on contested slot -> never misattributed to rival's build
	screen.call("apply_snapshot", make_snap.call(cm, 2, "submission", false, [], []))
	screen.call("apply_receipt", cq1)
	screen.call("apply_snapshot", make_snap.call(cm, 3, "submission", false, [], [rival_built, local_fizzle]))
	_expect(status.text == generic, "same-slot contention without local discard stays neutral instead of crediting rival build (" + ("en" if en else "zh") + ")")
	screen.call("apply_deck_lifecycle_receipt", cd1)
	_expect(status.text == r2_market_taken, "same-slot contention with exact local discard reports local failure, not rival build (" + ("en" if en else "zh") + ")")
	# 3b: Dual local orders (Card 1 fizzled on contested slot + Card 2 succeeded elsewhere)
	var cm2 := "match.ui.contention.dual"
	var cb2d := "batch.%s.0002" % cm2
	var rb_d: Dictionary = make_public.call(cb2d, "anonymous.000001", "rv1", "region.000", "market", "commerce", true)
	var lf_d: Dictionary = make_public.call(cb2d, "anonymous.000004", "lf1", "region.000", "market", "commerce", false)
	var lb_d: Dictionary = make_public.call(cb2d, "anonymous.000005", "lb2", "region.001", "market", "energy", true)
	var dq1: Dictionary = make_queue.call(cb2d, "000010", "card.d1", "starter.facility.market.commerce.rank_1", "region.000", "market", "commerce", 1)
	var dq2: Dictionary = make_queue.call(cb2d, "000011", "card.d2", "starter.facility.market.energy.rank_1", "region.001", "market", "energy", 2)
	var dd1: Dictionary = make_discard.call(cb2d, str(dq1.binding.action_id), "card.d1", "starter.facility.market.commerce.rank_1", str(lf_d.combat_receipt_id))
	var dd2: Dictionary = make_discard.call(cb2d, str(dq2.binding.action_id), "card.d2", "starter.facility.market.energy.rank_1", str(lb_d.combat_receipt_id))
	screen.call("apply_snapshot", make_snap.call(cm2, 2, "submission", false, [], []))
	screen.call("apply_receipt", dq1)
	screen.call("apply_receipt", dq2)
	screen.call("apply_deck_lifecycle_receipt", dd2)
	screen.call("apply_snapshot", make_snap.call(cm2, 3, "submission", false, [], [rb_d, lf_d, lb_d]))
	_expect(status.text == generic, "multi-order batch with incomplete provenance stays neutral instead of summarizing one card (" + ("en" if en else "zh") + ")")
	screen.call("apply_deck_lifecycle_receipt", dd1)
	_expect(status.text == r2_dual_expected, "multi-order same-slot contention distinguishes exact local failure and separate local success (" + ("en" if en else "zh") + ")")
	_expect(JSON.stringify([rival_built, local_fizzle, local_other_built, cq1, cq2, cd1, cd2]) == contention_digest, "UI leaves authoritative refund/discard fields untouched (" + ("en" if en else "zh") + ")")

	# Case 4: Cross-batch same slot, queue withdrawal, cancel selection, language switch, and new_game restart
	var cm3 := "match.ui.crossbatch"
	var xb1 := "batch.%s.0001" % cm3
	var xb2 := "batch.%s.0002" % cm3
	var xq1: Dictionary = make_queue.call(xb1, "000021", "card.x1", "starter.facility.market.shipping.rank_1", "region.000", "market", "shipping", 1)
	var xp1: Dictionary = make_public.call(xb1, "anonymous.000001", "x1", "region.000", "market", "shipping", false)
	var xd1: Dictionary = make_discard.call(xb1, str(xq1.binding.action_id), "card.x1", "starter.facility.market.shipping.rank_1", str(xp1.combat_receipt_id))
	screen.call("apply_snapshot", make_snap.call(cm3, 1, "submission", false, [], []))
	screen.call("apply_receipt", xq1)
	screen.call("apply_deck_lifecycle_receipt", xd1)
	screen.call("apply_snapshot", make_snap.call(cm3, 2, "submission", false, [], [xp1]))
	# In R2, queue same slot then withdraw, then queue a different card in Region 03
	var xq2_drop: Dictionary = make_queue.call(xb2, "000022", "card.x2a", "starter.facility.market.shipping.rank_1", "region.000", "market", "shipping", 1)
	var xq2_keep: Dictionary = make_queue.call(xb2, "000023", "card.x2b", "starter.facility.factory.commerce.rank_1", "region.002", "factory", "commerce", 1)
	var xp2_keep: Dictionary = make_public.call(xb2, "anonymous.000002", "x2", "region.002", "factory", "commerce", true)
	var xd2_keep: Dictionary = make_discard.call(xb2, str(xq2_keep.binding.action_id), "card.x2b", "starter.facility.factory.commerce.rank_1", str(xp2_keep.combat_receipt_id))
	screen.call("apply_receipt", xq2_drop)
	screen.call("apply_receipt", {"intent_kind": "queue.remove", "accepted": true, "reason_code": "queued_action_removed", "action_id": xq2_drop.binding.action_id})
	screen.call("apply_receipt", xq2_keep)
	# Replaying R1's same-slot discard cannot bind to R2
	screen.call("apply_deck_lifecycle_receipt", xd1)
	screen.call("apply_deck_lifecycle_receipt", xd2_keep)
	screen.call("apply_snapshot", make_snap.call(cm3, 3, "submission", false, [], [xp1, xp2_keep]))
	var expected_r3_fac := "Your factory was built in Region 03. Plan your next action." if en else "你的工厂已在区域 03建成。请选择下一项行动。"
	_expect(status.text == expected_r3_fac, "withdrawn same-slot card and prior-batch discard do not pollute next batch attribution (" + ("en" if en else "zh") + ")")
	# Language switch re-renders resolved feedback into the other locale cleanly
	var other_locale := "zh_Hans" if en else "en"
	TranslationServer.set_locale(other_locale)
	screen.call("_refresh_opening_feedback")
	var switched_expected := "你的工厂已在区域 03建成。请选择下一项行动。" if en else "Your factory was built in Region 03. Plan your next action."
	_expect(status.text == switched_expected, "language switch refreshes resolved footer into target locale (" + ("en" if en else "zh") + ")")
	TranslationServer.set_locale("en" if en else "zh_Hans")
	screen.call("_refresh_opening_feedback")
	# Cancelling card selection preserves cancel notice across refresh
	screen.set("_current_action_mode", "card_play")
	screen.call("_cancel_current_action")
	screen.call("apply_snapshot", make_snap.call(cm3, 3, "submission", false, [], [xp1, xp2_keep]))
	_expect(status.text == "已取消当前行动", "cancel selection notice is not overwritten by earlier batch feedback (" + ("en" if en else "zh") + ")")
	# Restarting match clears linkage completely
	screen.call("apply_receipt", {"intent_kind": "new_game.start", "accepted": true, "reason_code": "v075_new_game_application_flow_committed"})
	_expect((screen.get("_opening_play") as Dictionary).is_empty(), "new_game.start clears batch linkage (" + ("en" if en else "zh") + ")")
	_expect(intents.is_empty(), "market footer lifecycle emits no game intent (" + ("en" if en else "zh") + ")")
	screen.queue_free()
	await process_frame
