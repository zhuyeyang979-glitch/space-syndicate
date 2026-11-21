extends RefCounted

# Player display only. These strings never replace authority reasons, payloads,
# receipt identity, fingerprints, gameplay state, or public outcome mappings.
const ACCEPTED_TEXT := {
	"military_dispatch_ordered": "军队已派遣，等待攻击结果。",
	"military_withdrawal_completed": "军队已完成撤退。",
	"v076_production_military_direct_action_submitted": "军队直接行动已提交，等待攻击结果。",
	"submission_locked_with_full_asset_reservation": "行动已锁定，等待结算。",
	"submission_already_locked": "行动已锁定，等待结算。",
	"card_action_prebound": "行动已提交，等待结算。",
	"v075_combat_card_action_prebound": "行动已提交，等待结算。",
	"local_action_order_changed_before_lock": "行动顺序已调整。",
	"queued_action_removed": "行动已撤回，卡牌返回手牌。",
	"normal_card_purchased_to_discard": "购买完成，卡牌已进入弃牌堆。",
	"commodity_claimed": "商品已领取。",
	"unified_track_acquisition_committed": "卡牌获取完成。",
	"maintenance_already_finished": "维护已完成，等待下一阶段。",
	"v075_combat_maintenance_resolved": "维护已完成。",
	"final_settlement_committed_exact_once": "本局结算已完成。",
	"sample_match_completed": "本局已结束。",
	"v075_new_game_application_flow_committed": "对局已开始，请选择行动。",
}

const REJECTED_TEXT := {
	"track_replacement_locked_until_next_scroll": "该供牌位暂未开放，等供牌轨移动后再试。",
	"source_not_in_actor_visible_segment": "这张卡已不在你的可见供牌区，请重新选卡。",
	"v076_production_military_direct_action_not_ready": "军队行动尚未准备完成，请稍候再试。",
	"v076_production_military_submission_window_closed": "军队行动尚不可用，请等待对局准备完成或进入出牌阶段。",
	"v076_production_military_option_stale": "这项军队选择已失效，请重新选择卡牌和合法目标。",
	"v076_production_military_card_not_in_hand": "军队牌已不在手牌，请重新选择可用卡牌。",
	"v076_production_military_card_already_dispatched": "这张军队牌已有派遣任务，请等待本次攻击结束。",
	"available_unreserved_assets_insufficient": "可用资产不足（已预留的资产不能重复使用），请选择其他卡牌。",
	"combat_target_binding_invalid_or_stale": "卡牌或目标选择已失效，请重新选择。",
	"initialization_failed_and_cleanup_failed": "对局准备未完成，请关闭并重新打开试玩。",
	"fixed_purchase_credit_unavailable": "现金不足，暂时不能购买普通牌。",
	"participant_prepare_rejected.cash.fixed_purchase_credit_unavailable": "现金不足，暂时不能购买普通牌。",
	"full_queue_unaffordable": "资产不足，卡牌保留在手牌中。",
	"participant_prepare_rejected.commodity_slot.commodity_inventory_full": "商品库存已满（5/5），暂时不能免费领取新商品。",
	"insufficient_assets": "资产不足，请选择其他卡牌。",
	"submission_window_not_open": "当前不能提交行动，请等待出牌阶段。",
	"track_acquisition_outside_submission": "当前阶段不能取得卡牌",
	"track_item_not_claimable": "这张卡暂时不能领取，请选择其他卡牌。",
	"source_not_owned": "这项操作只能使用你的卡牌。",
	"queue_order_locked": "行动已锁定，暂时不能调整顺序。",
	"queue_binding_locked": "行动已锁定，暂时不能撤回或更改。",
	"local_queue_full": "行动栏已满，请先撤回一项行动。",
	"card_already_queued": "这张卡已提交，等待结算。",
	"card_or_target_missing": "请选择卡牌和合法目标。",
	"target_not_legal_for_card": "这张卡不能作用于该目标，请重新选择。",
	"target_not_legal": "该目标不可用，请重新选择。",
	"target_invalid": "目标已变化，请重新选择。",
	"target_binding_invalid": "目标已变化，请重新选择。",
	"private_skill_has_no_legal_target": "该技能目前没有合法目标。",
	"queued_action_missing": "这项行动已变化，请重新选择。",
	"queue_index_invalid": "行动顺序已变化，请重新选择。",
	"submission_card_identity_invalid": "卡牌状态已变化，请重新选择。",
	"merge_outside_maintenance": "请在维护阶段合成卡牌。",
	"maintenance_not_active": "当前不在维护阶段，请等待下一阶段。",
	"projection_publication_pending": "正在呈现已结算的行动，请稍候再操作",
	"projection_publication_failed_requires_review": "对局运行遇到问题，请重新打开试玩后重试。",
	"pending_tick_input_capacity": "待处理行动已满，请稍候再试。",
	"v075_runtime_composition_not_ready": "对局尚未准备完成，请稍候。",
	"v075_new_game_transaction_in_progress": "正在准备对局，请稍候。",
}


static func text_for_reason(reason_code: String, accepted: bool, intent_kind: String = "") -> String:
	if accepted:
		if intent_kind == "combat.monster_private_skill.request" and reason_code == "private_skill_request_accepted":
			return "技能请求已接受。"
		if intent_kind == "card.queue":
			return "行动已入队，待本批锁定。"
		if ACCEPTED_TEXT.has(reason_code):
			return ACCEPTED_TEXT.get(reason_code) as String
		return {
			"submission.lock": "行动已锁定，等待结算。",
			"track.acquire": "卡牌获取完成。",
			"queue.remove": "行动已撤回，请查看手牌。",
			"queue.reorder": "行动顺序已调整。",
			"maintenance.finish": "维护已完成，等待下一阶段。",
			"merge.normal": "合成已完成，请查看手牌。",
			"new_game.start": "对局已开始，请选择行动。",
		}.get(intent_kind, "操作已受理。") as String
	if intent_kind == "combat.monster_private_skill.request":
		match reason_code:
			"available_unreserved_assets_insufficient":
				return "可用资产不足，已预留的资产不能重复使用。"
			"pending_tick_failed_requires_review", "manual_macro_failed_requires_review":
				return "对局运行遇到问题，请重新打开试玩后重试。"
	if REJECTED_TEXT.has(reason_code):
		return REJECTED_TEXT.get(reason_code) as String
	return {
		"card.queue": "卡牌或目标状态已变化，请重新选择。",
		"track.acquire": "暂时无法获取这张卡，请重新选择。",
		"submission.lock": "暂时无法锁定，请检查行动和可用资产。",
		"runtime.fault": "对局运行遇到问题，请重新打开试玩后重试。",
	}.get(intent_kind, "暂时无法执行，请检查当前行动和目标。") as String


static func display_message(message: String, positive: bool) -> String:
	# Only normalize the existing authored success template. Receipt zones and
	# arbitrary player-visible names/messages retain their exact original data.
	if positive and message.begins_with("购买成功 ·"):
		message = message.replace(
			" · 去向 DISCARD · 已进入弃牌堆，后续洗牌后可抽到",
			" · 已进入弃牌堆，后续洗牌后可抽到"
		)
	return text_for_reason(message, positive) if _is_reason_code(message) else message


static func _is_reason_code(message: String) -> bool:
	if message.is_empty():
		return false
	for index in range(message.length()):
		var code := message.unicode_at(index)
		if not ((code >= 65 and code <= 90) or (code >= 97 and code <= 122) or (code >= 48 and code <= 57) or code in [45, 46, 58, 95]):
			return false
	return message.contains("_") or message.contains(".") or message == message.to_lower()


# A public resolution has no actor. Only a local queue binding and a matching
# owner-private discard can connect it to this viewer.
static func opening_build_binding(receipt: Dictionary, batch: String, viewer: String) -> Dictionary:
	if receipt.get("schema") != "V075ApplicationReceiptV1" or receipt.get("ruleset_id") != "v0.7.5" \
			or receipt.get("accepted") != true or receipt.get("intent_kind") != "card.queue" \
			or receipt.get("actor_id") != viewer:
		return {}
	var binding := receipt.get("binding", {}) as Dictionary
	var action := str(binding.get("action_id", ""))
	if viewer.is_empty() or batch.is_empty() or binding.get("actor_id") != viewer \
			or not action.begins_with("action." + batch + "." + viewer + "."):
		return {}
	# Retain the identity of other accepted plays too. Multiple distinct cards
	# in the opening batch have no single result that can summarize the batch.
	var subject := {"action": action}
	var definition := str(binding.get("card_definition_id", ""))
	var parts := definition.split(".")
	if receipt.get("queue_size") != 1 or receipt.get("reason_code") != "card_action_prebound" \
			or parts.size() != 5 or parts[0] != "starter" or parts[1] != "facility" \
			or parts[2] not in ["factory", "market"] or parts[4] != "rank_1" \
			or binding.get("authority_zone") != "committed_escrow" or binding.get("target_bound") != true \
			or binding.get("facility_action_mode") != "BUILD_NEW" \
			or binding.get("card_reservation_request_id") != "intent.reserve." + action:
		return subject
	var region := str(binding.get("target_region_id", ""))
	var card := str(binding.get("card_instance_id", ""))
	var slot := str(binding.get("target_slot_id", ""))
	if not region.begins_with("region.") or card.is_empty() or slot != "slot.%s.%s.%s" % [region, parts[2], parts[3]]:
		return subject
	subject.merge({"card": card, "definition": definition, "facility": parts[2], "industry": parts[3], "slot": slot, "region": region})
	return subject


static func opening_discard_public_id(r: Dictionary, subject: Dictionary, batch: String, viewer: String) -> String:
	if not subject.has("card") or r.get("schema") != "V076OwnerPrivateCardLifecyclePresentationReceiptV1" \
			or r.get("receipt_scope") != "owner_private" or r.get("event_kind") != "CARD_DISCARD" \
			or r.get("accepted") != true or r.get("current_player_authorized") != true or r.get("owner_player_id") != viewer \
			or r.get("batch_id") != batch or r.get("card_instance_id") != subject.card or r.get("card_definition_id") != subject.definition \
			or r.get("source_zone") != "committed_escrow" or r.get("target_zone") != "discard" or r.get("destination_zone") != "discard":
		return ""
	var play := "intent.play." + str(subject.action)
	var id := str(r.get("source_public_receipt_id", ""))
	if r.get("source_authority_receipt_id") != play or r.get("source_receipt_id") != play \
			or r.get("public_resolution_receipt_id") != id or not id.begins_with("receipt." + batch + ".anonymous."):
		return ""
	return id


static func opening_public_result(history: Array, id: String, subject: Dictionary, batch: String) -> String:
	if id.is_empty() or not subject.has("card"):
		return ""
	var matched := {}
	for row in history:
		if not row is Dictionary or row.get("combat_receipt_id") != id:
			continue
		if not matched.is_empty() and matched != row:
			return ""
		matched = row
	var anonymous := str(matched.get("anonymous_action_id", ""))
	if not anonymous.begins_with("anonymous.") or not id.begins_with("receipt.%s.%s." % [batch, anonymous]) \
			or matched.get("accepted") != true or matched.get("action_domain") != "facility" \
			or matched.has("actor_id") or matched.has("card_instance_id") or matched.get("facility_action_mode") != "BUILD_NEW" \
			or matched.get("target_region_id") != subject.region or matched.get("target_slot_id") != subject.slot \
			or matched.get("facility_type") != subject.facility or matched.get("industry_id") != subject.industry \
			or matched.get("normal_card_destination") != "discard" or matched.get("action_slot_refunded") != false:
		return ""
	match [matched.get("outcome_id"), matched.get("reason_code"), matched.get("facility_created"), matched.get("asset_reservation_released")]:
		["facility_action_resolved", "facility_action_resolved", true, false]:
			return "built"
		["facility_action_fizzled", "facility_target_invalid_slot_occupied", false, true]:
			return "occupied"
	return ""
