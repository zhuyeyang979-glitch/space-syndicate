extends SceneTree

# Contract fixtures + a real normal-genesis acquisition through Composition/Flow.
# No natural input, full-loop, visual, performance, or player-fun acceptance.
const CASH_OWNER_PATH := "res://scripts/v073_runtime/v073_sample_runtime_owner.gd"
const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
const TrackButton := preload("res://scripts/ui/v074/v074_track_card_button.gd")
const Feedback := preload("res://scripts/ui/v076/v076_player_action_feedback.gd")
const COMPOSITION_SCENE := "res://scenes/runtime/V075RuntimeComposition.tscn"
const TrackCore := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures.append(message)


func _run() -> void:
	_test_cash_authority()
	await _test_private_display_contract()
	await _test_formal_purchase()
	print(JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks,
		"failures": _failures,
		"test_kind": "own_track_cash_quote_contract_and_formal_acquisition",
		"natural_gameplay": false,
		"visual_acceptance": false,
		"performance_acceptance": false,
		"human_fun_proven": false,
	}))
	quit(0 if _failures.is_empty() else 1)


func _expected_stock_copy(chinese: String, english: String) -> String:
	return english if TranslationServer.get_locale().get_slice("_", 0) == "en" else chinese


func _test_cash_authority() -> void:
	var cash: Variant = _new_original_cash_participant("player.quote.unit")
	var checkpoint: Dictionary = cash.capture_checkpoint_v1()
	var quote: Dictionary = cash.normal_card_cash_quote_v1()
	var unit_price: int = int(quote.get("cash_price", -1))
	_expect(unit_price > 0 and int(quote.get("credits_remaining", -1)) == 24, "quote_exposes_authoritative_cash_price_and_own_credits")
	_expect(bool(quote.get("credits_affordable", false)) and str(quote.get("acquisition_route", "")) == "personal_discard", "quote_is_cash_affordable_and_states_discard_route")
	quote["cash_price"] = 99
	_expect(int(cash.normal_card_cash_quote_v1().get("cash_price", -1)) == unit_price and cash.normal_card_cash_quote_v1() == cash.normal_card_cash_quote_v1() and cash.capture_checkpoint_v1() == checkpoint, "repeated_quote_and_consumer_mutation_leave_authority_checkpoint_unchanged")
	var affordable_buys: int = 24 / maxi(1, unit_price)
	for index in range(affordable_buys):
		var before: Dictionary = cash.capture_checkpoint_v1()
		var live_quote: Dictionary = cash.normal_card_cash_quote_v1()
		var prepared: Dictionary = cash.prepare_acquisition_v1({"participant_role": "cash", "transaction_id": "quote.unit.%d" % index})
		if not bool(prepared.get("accepted", false)):
			_expect(false, "existing_cash_budget_allows_purchase_%d" % index)
			return
		var reservation_id := str(prepared.get("reservation_id", ""))
		var committed: Dictionary = cash.commit_prepared_acquisition_v1(reservation_id, {"receipt_fingerprint": "quote.unit.track.%d" % index})
		var after: Dictionary = cash.capture_checkpoint_v1()
		_expect(bool(committed.get("accepted", false)) and int(before.get("credits", -1)) - int(after.get("credits", -1)) == int(live_quote.get("cash_price", -2)), "commit_%d_debits_exact_displayed_quote" % index)
		var repeated: Dictionary = cash.commit_prepared_acquisition_v1(reservation_id, {"receipt_fingerprint": "quote.unit.track.%d" % index})
		_expect(repeated == committed and cash.capture_checkpoint_v1() == after, "commit_%d_replay_is_exact_once" % index)
	var empty_quote: Dictionary = cash.normal_card_cash_quote_v1()
	_expect(int(empty_quote.get("credits_remaining", -1)) == (24 % maxi(1, unit_price)) and not bool(empty_quote.get("credits_affordable", true)), "exhausted_cash_quote_reports_unaffordable")
	_expect(str(empty_quote.get("disabled_text", "")).contains("现金不足") and str(empty_quote.get("disabled_reason", "")) == "fixed_purchase_credit_unavailable", "cash_disabled_reason_has_specific_player_text")
	var rejected: Dictionary = cash.prepare_acquisition_v1({"participant_role": "cash", "transaction_id": "quote.unit.empty"})
	_expect(not bool(rejected.get("accepted", true)) and str(rejected.get("reason_code", "")) == str(empty_quote.get("disabled_reason", "")), "existing_prepare_rejection_matches_quote_without_new_fee_semantics")
	_expect(Feedback.text_for_reason(str(empty_quote.get("disabled_reason", "")), false, "track.acquire").contains("现金不足") and Feedback.text_for_reason("participant_prepare_rejected.cash.fixed_purchase_credit_unavailable", false, "track.acquire").contains("现金不足"), "direct_and_router_cash_rejections_are_readable")


func _test_private_display_contract() -> void:
	var viewer_id := "player.quote.own"
	var rival_id := "player.quote.rival"
	var cash: Variant = _new_original_cash_participant(viewer_id)
	var rival_cash: Variant = _new_original_cash_participant(rival_id)
	var owner := Owner.new()
	var player_ids: Array[String] = [viewer_id, rival_id]
	owner.set("_player_ids", player_ids)
	owner.set("_cash_by_player", {viewer_id: cash, rival_id: rival_cash})
	var normal := {"instance_id": "own.normal", "card_kind": "normal_card", "card_definition_id": "monster.blue_edge_knight.life.rank_4", "primary_asset_cost": 5, "claimable": true}
	var commodity := {"instance_id": "own.commodity", "card_kind": "commodity_card", "claimable": true}
	var snapshot := {
		"viewer_id": viewer_id,
		"phase": "submission",
		"unified_track": {
			"viewer_actor_id": viewer_id,
			"projection_fingerprint": "untouched.core.seal",
			"source_projection_fingerprint": "untouched.core.source.seal",
			"public_facts": {"hidden_track_items": ["hidden.face"]},
			"viewer_private_facts": {"own_segment_items": [normal, commodity]},
		},
	}
	var before := snapshot.duplicate(true)
	var authority_before: Dictionary = cash.capture_checkpoint_v1()
	var sidecar := owner.call("_v076_own_track_purchase_quotes", viewer_id, snapshot) as Dictionary
	_expect(snapshot == before and cash.capture_checkpoint_v1() == authority_before, "quote_sidecar_does_not_mutate_signed_projection_or_cash_authority")
	var quotes := sidecar.get("quotes_by_source_id", {}) as Dictionary
	_expect(quotes.size() == 1 and quotes.has("own.normal") and not quotes.has("own.commodity") and not quotes.has("hidden.face"), "quote_keys_are_only_normal_items_in_viewers_visible_own_segment")
	_expect((owner.call("_v076_own_track_purchase_quotes", rival_id, snapshot) as Dictionary).is_empty() and (owner.call("_v076_own_track_purchase_quotes", "unknown.viewer", snapshot) as Dictionary).is_empty(), "mismatched_and_unknown_viewers_get_no_private_quote")
	snapshot["v076_own_track_purchase_quotes"] = sidecar
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	var screen := main.get_node("V075GameScreen") as Control
	screen.set("_v075_snapshot", snapshot)
	_test_track_cash_heading(owner, screen, snapshot, viewer_id, rival_id)
	_test_offer_inspection_copy(screen, snapshot)
	var local_quote := screen.call("_own_track_cash_quote", normal) as Dictionary
	var price_v: int = int(local_quote.get("cash_price", -1))
	_expect(price_v > 0 and price_v != int(normal.get("primary_asset_cost", -1)) and int(normal.get("primary_asset_cost", -1)) == 5, "cash_purchase_price_is_not_the_five_asset_play_cost")
	_expect(str(screen.call("_own_track_purchase_cost_text", local_quote)) == screen.tr("现金 %d（余款 %d）", &"supply_action") % [price_v, 24], "affordable_quote_keeps_concise_authoritative_price_and_current_cash")
	var exact_cash_quote := local_quote.duplicate(true)
	exact_cash_quote["credits_remaining"] = price_v
	exact_cash_quote["credits_affordable"] = true
	_expect(str(screen.call("_own_track_purchase_cost_text", exact_cash_quote)) == screen.tr("现金 %d（余款 %d）", &"supply_action") % [price_v, price_v], "exact_cash_quote_has_no_false_shortfall")
	var surplus_cash_quote := local_quote.duplicate(true)
	surplus_cash_quote["credits_remaining"] = price_v + 9
	surplus_cash_quote["credits_affordable"] = true
	_expect(str(screen.call("_own_track_purchase_cost_text", surplus_cash_quote)) == screen.tr("现金 %d（余款 %d）", &"supply_action") % [price_v, price_v + 9], "surplus_cash_quote_has_no_false_shortfall")
	var refreshed_failed_quote := local_quote.duplicate(true)
	refreshed_failed_quote["cash_price"] = 4
	refreshed_failed_quote["credits_remaining"] = 1
	refreshed_failed_quote["credits_affordable"] = false
	_expect(str(screen.call("_own_track_purchase_cost_text", refreshed_failed_quote)) == screen.tr("需要¥%d｜现有¥%d｜还差¥%d", &"supply_action") % [4, 1, 3], "refreshed_failed_quote_recomputes_exact_shortfall_from_new_authoritative_fields")
	_expect((screen.call("_own_track_cash_quote", {"instance_id": "rival.normal", "card_kind": "normal_card"}) as Dictionary).is_empty(), "screen_rejects_quote_lookup_for_non_own_source")
	var original_track := (snapshot.get("unified_track", {}) as Dictionary).duplicate(true)
	var compatible := screen.call("_parent_compatibility_snapshot", snapshot) as Dictionary
	var display_track := compatible.get("unified_track", {}) as Dictionary
	var display_items := (display_track.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
	var display_normal := display_items[0] as Dictionary
	_expect((display_normal.get("normal_card_cash_quote", {}) as Dictionary) == local_quote and not (display_items[1] as Dictionary).has("normal_card_cash_quote"), "retained_card_renderer_receives_own_normal_quote_without_commodity_cash_fee")
	_expect((snapshot.get("unified_track", {}) as Dictionary) == original_track and not display_track.has("projection_fingerprint") and str(display_track.get("presentation_source_projection_fingerprint", "")) == "untouched.core.seal", "display_copy_is_not_presented_as_a_new_signed_core_projection")
	(display_normal.get("normal_card_cash_quote", {}) as Dictionary)["cash_price"] = 777
	_expect(int(((sidecar.get("quotes_by_source_id", {}) as Dictionary).get("own.normal", {}) as Dictionary).get("cash_price", -1)) == price_v and (snapshot.get("unified_track", {}) as Dictionary) == original_track, "renderer_quote_mutation_cannot_change_owner_or_canonical_projection")
	var button := TrackButton.new()
	var display_payload := normal.duplicate(true)
	display_payload["normal_card_cash_quote"] = local_quote
	button.configure(display_payload, "蓝锋骑士", "5 生命资产", null, Color.WHITE, "L4")
	_expect((button.get("_meta") as Label).text == _expected_stock_copy("现金 %d · 弃牌堆" % price_v, "%d cash · Discard" % price_v) and not (button.get("_meta") as Label).text.contains("5 生命资产"), "actual_track_button_face_uses_cash_price_from_own_payload")
	_expect(button.tooltip_text.contains(_expected_stock_copy("购买费用：现金 %d（余款 24）。" % price_v, "Price: %d cash. Current balance: 24." % price_v)) and button.tooltip_text.contains(_expected_stock_copy("先进入弃牌堆，之后洗牌抽回", "Goes to your discard pile. Draw it after reshuffling.")) and button.tooltip_text.contains(_expected_stock_copy("打出资产费另计", "Its play cost is separate.")), "track_tooltip_makes_price_and_dbg_acquisition_route_readable")
	var exhausted: Dictionary = cash.capture_checkpoint_v1()
	exhausted["credits"] = 0
	cash.rollback_v1(exhausted) # Explicit fixture only; no production/gameplay grant.
	snapshot["v076_own_track_purchase_quotes"] = owner.call("_v076_own_track_purchase_quotes", viewer_id, snapshot)
	screen.set("_v075_snapshot", snapshot)
	_expect(str(screen.call("_track_acquisition_rejection_reason", normal)) == "fixed_purchase_credit_unavailable", "current_action_explains_existing_cash_unaffordability")
	display_payload["normal_card_cash_quote"] = screen.call("_own_track_cash_quote", normal)
	var exhausted_quote := display_payload.get("normal_card_cash_quote", {}) as Dictionary
	var exact_shortfall_text := str(screen.call("_own_track_purchase_cost_text", exhausted_quote))
	_expect(exact_shortfall_text == screen.tr("需要¥%d｜现有¥%d｜还差¥%d", &"supply_action") % [price_v, 0, price_v], "exhausted_quote_formats_exact_needed_current_and_shortfall")
	button.configure(display_payload, "蓝锋骑士", "", null, Color.WHITE, "L4")
	_expect(button.tooltip_text.contains(_expected_stock_copy("现金不足，暂时不能购买普通牌。", "You need more cash to buy this card.")) and (button.get("_meta") as Label).text == _expected_stock_copy("现金 %d · 现金不足" % price_v, "%d cash · Low cash" % price_v) and str(button.get_meta("human_claimability_label", "")) == "不可取得", "retained_card_refresh_shows_specific_cash_disabled_feedback")
	_check_legacy_supply_copy(display_payload, local_quote)
	var action_details := screen.get("_current_action_details") as Label
	var action_reason := screen.get("_current_action_reason") as Label
	var action_confirm := screen.get("_current_action_confirm_button") as Button
	screen.set("_selected_track_item", normal)
	screen.set("_current_action_mode", "purchase")
	screen.call("_update_current_action_panel")
	_expect(action_details.text.contains(exact_shortfall_text) and action_reason.text == exact_shortfall_text and action_confirm.disabled, "normal_player_action_panel_shows_exact_shortfall_and_keeps_purchase_disabled")
	_expect(not action_details.text.contains("fixed_purchase_credit_unavailable") and not action_reason.text.contains("fixed_purchase_credit_unavailable"), "normal_player_action_panel_hides_developer_reason_codes")
	snapshot["phase"] = "maintenance"
	screen.set("_v075_snapshot", snapshot)
	_expect(str(screen.call("_track_acquisition_rejection_reason", normal)) == "track_acquisition_outside_submission", "phase_rejection_keeps_precedence_over_cash_readout")
	button.free()
	main.queue_free()
	owner.free()
	await process_frame


func _test_track_cash_heading(owner: Node, screen: Control, snapshot: Dictionary, viewer: String, rival: String) -> void:
	var heading := screen.find_child("TrackTitle", true, false) as Label
	var bound_viewer := str(screen.get("_viewer_player_id"))
	screen.set("_viewer_player_id", viewer)
	var view_key := "v076_own_track_purchase_quotes"
	var sample := snapshot.duplicate(true)
	var private_track: Dictionary = sample["unified_track"]["viewer_private_facts"]
	for items in [[], [{"instance_id":"only.commodity", "card_kind":"commodity_card"}]]:
		private_track["own_segment_items"] = items
		sample[view_key] = owner.call("_v076_own_track_purchase_quotes", viewer, sample)
		screen.call("_refresh_track_cash_heading", sample)
		_expect(heading.text == _expected_stock_copy("统一卡牌轨 · 现金 24", "Shared supply · Cash 24") and sample[view_key]["quotes_by_source_id"].is_empty(), "balance is independent of ordinary offers")
	var quote: Dictionary = sample[view_key]
	quote["credits_remaining"] = 0
	screen.call("_refresh_track_cash_heading", sample)
	_expect(heading.text == _expected_stock_copy("统一卡牌轨 · 现金 0", "Shared supply · Cash 0"), "zero is a real account balance")
	for malformed in [null, -1, "0"]:
		quote["credits_remaining"] = malformed
		screen.call("_refresh_track_cash_heading", sample)
		_expect(heading.text == _expected_stock_copy("统一卡牌轨", "Shared supply"), "malformed balance is hidden")
	quote.erase("credits_remaining")
	screen.call("_refresh_track_cash_heading", sample)
	_expect(heading.text == _expected_stock_copy("统一卡牌轨", "Shared supply"), "legacy quote without a balance is hidden")
	quote["credits_remaining"] = 24
	screen.call("_refresh_track_cash_heading", sample)
	screen.set("_viewer_player_id", rival)
	screen.call("_refresh_track_cash_heading", sample)
	_expect(heading.text == _expected_stock_copy("统一卡牌轨", "Shared supply"), "one seat cannot retain another seat's cash")
	screen.set("_viewer_player_id", viewer)
	for field in ["schema_version", "viewer_id"]:
		var original: Variant = quote[field]
		quote[field] = "unrelated"
		screen.call("_refresh_track_cash_heading", sample)
		_expect(heading.text == _expected_stock_copy("统一卡牌轨", "Shared supply"), "unrelated private quote is hidden")
		quote[field] = original
	sample["unified_track"].erase("viewer_private_facts")
	screen.call("_refresh_track_cash_heading", sample)
	_expect(heading.text == _expected_stock_copy("统一卡牌轨", "Shared supply") and (owner.call("_v076_own_track_purchase_quotes", viewer, sample) as Dictionary).is_empty(), "a public-only track cannot authorize the cash balance")
	screen.set("_viewer_player_id", bound_viewer)


func _check_legacy_supply_copy(display: Dictionary, local_quote: Dictionary) -> void:
	var button := TrackButton.new()
	var copy := display.duplicate(true)
	var quote := local_quote.duplicate(true)
	quote.erase("credits_remaining")
	quote.erase("acquisition_route")
	copy["normal_card_cash_quote"] = quote
	var legacy_price := int(quote.get("cash_price", 10))
	button.configure(copy, "蓝锋骑士", "5 生命资产", null, Color.WHITE, "L4")
	_expect((button.get("_meta") as Label).text == _expected_stock_copy("现金 %d · 弃牌堆" % legacy_price, "%d cash · Discard" % legacy_price) and button.tooltip_text.contains(_expected_stock_copy("购买费用：现金 %d。" % legacy_price, "Price: %d cash." % legacy_price)) and not button.tooltip_text.contains(_expected_stock_copy("余款", "balance:")), "legacy_known_price_omits_missing_balance")
	_expect((button.get("_badge") as Label).text == "L4", "nonrail_configure_keeps_callers_badge")
	for incomplete in [{}, {"schema_version":"v076.normal_card_cash_quote.v1"}, {"schema_version":"v076.normal_card_cash_quote.v1","cash_price":"1"}, {"schema_version":"v076.normal_card_cash_quote.v1","cash_price":-1}]:
		copy["normal_card_cash_quote"] = incomplete
		button.configure(copy, "蓝锋骑士", "5 生命资产", null, Color.WHITE, "L4")
		_expect((button.get("_meta") as Label).text == _expected_stock_copy("购买价待确认", "Price pending") and not button.tooltip_text.contains(_expected_stock_copy("现金 0", "0 cash")), "unquoted_or_malformed_price_remains_unknown")
	var rejected := local_quote.duplicate(true)
	rejected["credits_remaining"] = 0
	rejected["credits_affordable"] = false
	rejected["disabled_text"] = "specific published reason"
	copy["normal_card_cash_quote"] = rejected
	button.configure(copy, "蓝锋骑士", "5 生命资产", null, Color.WHITE, "L4")
	_expect(button.tooltip_text.contains("specific published reason") and str(button.get_meta("human_claimability_label")) == "不可取得", "supplied_rejection_survives_retained_card_refresh")
	button.free()


func _test_formal_purchase() -> void:
	var composition := load(COMPOSITION_SCENE) as PackedScene
	if composition == null:
		_expect(false, "real composition scene loads for the acquisition test")
		return
	var flow := composition.instantiate()
	root.add_child(flow)
	await process_frame
	var started := _submit(flow, "new_game.start", {"player_count": 4, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_expect(bool(started.get("accepted", false)), "formal_normal_genesis_starts_without_track_cash_or_card_injection")
	if not bool(started.get("accepted", false)):
		flow.queue_free()
		await process_frame
		return
	var runtime := flow.get_node("V075RuntimeOwner")
	var viewer_id := str(runtime.call("local_player_id"))
	var snapshot := runtime.call("player_snapshot", viewer_id) as Dictionary
	var core := runtime.get("_track_core") as RefCounted
	var cash := (runtime.get("_cash_by_player") as Dictionary).get(viewer_id) as RefCounted
	var before_core_projection := core.call("player_projection_v1", viewer_id) as Dictionary
	_expect((snapshot.get("unified_track", {}) as Dictionary) == before_core_projection and TrackCore.fingerprint(before_core_projection, "projection_fingerprint") == str(before_core_projection.get("projection_fingerprint", "")), "price_sidecar_leaves_actual_core_projection_and_seal_valid")
	var own_items := (before_core_projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
	var ordinary := {}
	var commodity := {}
	for item_variant in own_items:
		var item := item_variant as Dictionary
		if not bool(item.get("claimable", false)):
			continue
		if str(item.get("card_kind", "")) == "normal_card" and ordinary.is_empty():
			ordinary = item
		if str(item.get("card_kind", "")) == "commodity_card" and commodity.is_empty():
			commodity = item
	_expect(not ordinary.is_empty() and not commodity.is_empty(), "known_normal_genesis_exposes_real_normal_and_commodity_acquisitions")
	if ordinary.is_empty() or commodity.is_empty():
		flow.queue_free()
		await process_frame
		return
	var quotes := (snapshot.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("quotes_by_source_id", {}) as Dictionary
	var ordinary_id := str(ordinary.get("instance_id", ""))
	var displayed_quote := quotes.get(ordinary_id, {}) as Dictionary
	var before_cash := cash.call("capture_checkpoint_v1") as Dictionary
	var before_hand := _private_dbg_counts(snapshot)
	var bought := _submit(flow, "track.acquire", {"source_instance_id": ordinary_id})
	var after_cash := cash.call("capture_checkpoint_v1") as Dictionary
	var after_snapshot := runtime.call("player_snapshot", viewer_id) as Dictionary
	var after_hand := _private_dbg_counts(after_snapshot)
	_expect(bool(bought.get("accepted", false)) and not displayed_quote.is_empty() and int(before_cash.get("credits", -1)) - int(after_cash.get("credits", -1)) == int(displayed_quote.get("cash_price", -2)), "actual_formal_normal_purchase_debits_exact_displayed_one_cash_quote")
	_expect(int(after_hand.get("discard", -1)) == int(before_hand.get("discard", -1)) + 1 and int(after_hand.get("hand", -1)) == int(before_hand.get("hand", -1)), "actual_cash_purchase_enters_discard_without_filling_hand")
	var after_quotes := (after_snapshot.get("v076_own_track_purchase_quotes", {}) as Dictionary).get("quotes_by_source_id", {}) as Dictionary
	_expect(not after_quotes.has(ordinary_id), "purchase_invalidation_removes_consumed_source_from_cached_own_quotes")
	for quote_variant in after_quotes.values():
		_expect(int((quote_variant as Dictionary).get("credits_remaining", -1)) == int(after_cash.get("credits", -2)), "remaining_own_quotes_refresh_after_real_cash_commit")
	var before_commodity_cash := cash.call("capture_checkpoint_v1") as Dictionary
	var claimed := _submit(flow, "track.acquire", {"source_instance_id": str(commodity.get("instance_id", ""))})
	_expect(bool(claimed.get("accepted", false)) and (cash.call("capture_checkpoint_v1") as Dictionary) == before_commodity_cash, "formal_commodity_acquisition_remains_free_and_preserves_cash_checkpoint")
	_check_followup_cash_purchase(flow, runtime, cash, viewer_id)
	var public_after := runtime.call("player_snapshot", viewer_id) as Dictionary
	_expect(not (public_after.get("canonical_player_projection", {}) as Dictionary).has("v076_own_track_purchase_quotes") and not JSON.stringify((public_after.get("unified_track", {}) as Dictionary).get("public_facts", {})).contains("credits_remaining"), "private_price_and_cash_do_not_enter_canonical_or_public_facts")
	flow.queue_free()
	await process_frame


func _check_followup_cash_purchase(flow: Node, runtime: Node, cash: RefCounted, viewer_id: String) -> void:
	var after_one := _probe_current_normal_offer(runtime, viewer_id)
	if after_one.is_empty():
		print("ECONOMY_FOLLOWUP|second_offer=unobserved")
		return
	var wallet_one := cash.call("capture_checkpoint_v1") as Dictionary
	var quote_one := cash.call("normal_card_cash_quote_v1") as Dictionary
	var prior_view := runtime.call("player_snapshot", viewer_id) as Dictionary
	var second := _submit(flow, "track.acquire", {"source_instance_id": after_one.get("instance_id", "")})
	var wallet_two := cash.call("capture_checkpoint_v1") as Dictionary
	var next_view := runtime.call("player_snapshot", viewer_id) as Dictionary
	var prior_counts := _private_dbg_counts(prior_view)
	var next_counts := _private_dbg_counts(next_view)
	var credit_one := int(wallet_one.get("credits", -1))
	var credit_two := int(wallet_two.get("credits", -1))
	_expect(bool(second.get("accepted", false)) and credit_one - credit_two == int(quote_one.get("cash_price", -1)), "second_current_ordinary_offer_charges_exact_live_price")
	_expect(next_counts.discard == prior_counts.discard + 1 and next_counts.hand == prior_counts.hand, "second_paid_card_enters_discard_not_hand")
	var third_offer := _probe_current_normal_offer(runtime, viewer_id)
	var third_status := "unobserved_no_live_offer"
	if not third_offer.is_empty():
		var quote_two := cash.call("normal_card_cash_quote_v1") as Dictionary
		third_status = "not_probed_affordable"
		if not bool(quote_two.get("credits_affordable", true)):
			var third := _submit(flow, "track.acquire", {"source_instance_id": third_offer.get("instance_id", "")})
			var after_third := runtime.call("player_snapshot", viewer_id) as Dictionary
			var rejected_cleanly := not bool(third.get("accepted", true)) and (cash.call("capture_checkpoint_v1") as Dictionary) == wallet_two and _private_dbg_counts(after_third) == next_counts
			_expect(rejected_cleanly, "live_ordinary_offer_above_balance_rejects_without_debit_or_acquisition")
			third_status = "rejected_cleanly" if rejected_cleanly else "unexpected"
	print("ECONOMY_FOLLOWUP|wallet_one=%d|wallet_two=%d|third=%s" % [credit_one, credit_two, third_status])


func _probe_current_normal_offer(runtime: Node, viewer_id: String) -> Dictionary:
	var owner_view := runtime.call("player_snapshot", viewer_id) as Dictionary
	var track := owner_view.get("unified_track", {}) as Dictionary
	var private_view := track.get("viewer_private_facts", {}) as Dictionary
	for item_variant in private_view.get("own_segment_items", []) as Array:
		var item := item_variant as Dictionary
		if bool(item.get("claimable", false)) and str(item.get("card_kind", "")) == "normal_card":
			return item
	return {}


func _private_dbg_counts(snapshot: Dictionary) -> Dictionary:
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	return {"hand": (facts.get("hand", []) as Array).size(), "discard": (facts.get("discard", []) as Array).size()}


func _submit(flow: Node, kind: String, parameters: Dictionary) -> Dictionary:
	return flow.call("submit_intent", flow.call("issue_intent", kind, parameters)) as Dictionary


func _test_offer_inspection_copy(screen: Control, snapshot: Dictionary) -> void:
	var viewer := str(snapshot.viewer_id)
	var previous_viewer: String = screen.get("_viewer_player_id")
	var original := snapshot.duplicate(true)
	var source := snapshot.duplicate(true)
	var normal: Dictionary = source.unified_track.viewer_private_facts.own_segment_items[0]
	normal["primary_color"] = "life"
	source["match_id"] = "match.stock.supply_detail"
	var goods := {"instance_id": "own.goods.detail", "card_kind": "commodity_card", "card_definition_id": "commodity.titanium_shell_clam.rank_1", "primary_color": "industry", "level": 1, "claimable": true}
	source.unified_track.viewer_private_facts.own_segment_items.append(goods)
	screen.set("_viewer_player_id", viewer)
	screen.set("_v075_snapshot", source)
	var inspect := func(id: String) -> Dictionary:
		return screen.call("_planet_first_supply_detail_data", {"instance_id": id})
	var column: Dictionary = inspect.call(str(normal.instance_id))
	var offer_price := int(source.v076_own_track_purchase_quotes.quotes_by_source_id[normal.instance_id].get("cash_price", 10))
	var cost := _expected_stock_copy("购买：%d 现金\n打出所需生命资产：5" % offer_price, "Buy: %d cash\nPlay cost in Life assets: 5" % offer_price)
	_expect(column.get("cost") == cost and column.get("name") == _expected_stock_copy("蓝锋骑士", "Blue Edge Knight"), "authorized offer separates the one cash price from five life assets")
	_expect(column.get("use_case") == _expected_stock_copy("购买后进入弃牌堆；洗牌并抽到手中后才可打出。", "Goes to your discard pile. You can play it after a reshuffle draws it into your hand."), "ordinary purchase cannot promise an immediate draw")
	var quote: Dictionary = source.v076_own_track_purchase_quotes.quotes_by_source_id[normal.instance_id]
	for invalid in [-1, "1", null]:
		quote["cash_price"] = invalid
		var invalid_row: Dictionary = inspect.call(str(normal.instance_id))
		_expect(invalid_row.get("cost") == _expected_stock_copy("购买价待确认\n打出所需生命资产：5", "Price pending\nPlay cost in Life assets: 5") and invalid_row.get("legality_state") == _expected_stock_copy("待确认", "Unconfirmed"), "malformed price never becomes a zero cash offer")
	quote["cash_price"] = 1
	quote["credits_remaining"] = 23
	var stale: Dictionary = inspect.call(str(normal.instance_id))
	_expect(stale.get("cost") == _expected_stock_copy("购买价待确认\n打出所需生命资产：5", "Price pending\nPlay cost in Life assets: 5") and stale.get("legality_state") == _expected_stock_copy("待确认", "Unconfirmed"), "stale per-offer quote cannot survive a different current account balance")
	quote["credits_remaining"] = source.v076_own_track_purchase_quotes.credits_remaining
	source["phase"] = "maintenance"
	var waiting: Dictionary = inspect.call(str(normal.instance_id))
	_expect(waiting.get("legality_state") == _expected_stock_copy("暂不可取", "Unavailable") and waiting.get("disabled_reason") == _expected_stock_copy("当前阶段不能取得卡牌", "Cards cannot be claimed in this phase."), "maintenance retains the quote but forbids a current purchase")
	source["phase"] = "submission"
	var standard: Dictionary = inspect.call(str(goods.instance_id))
	var merge := _expected_stock_copy("从你的五格商品库存中选择两件相同商品，可免费合成。", "Merge two of the same good in your five-slot inventory for free.")
	_expect(standard.get("name") == _expected_stock_copy("钛壳贝", "Titanium Shell Clam") and standard.get("cost") == _expected_stock_copy("免费领取", "Claim for free") and str(standard.get("full_effect")).begins_with(merge + "\n"), "recognized ordinary goods name, no cash charge, and current inventory use")
	source["commodity_economy"] = {"economic_policy": "commodity_chain_candidate_v1", "profile_id": "commodity_chain_candidate_v1", "owner_id": viewer}
	var installed: Dictionary = inspect.call(str(goods.instance_id))
	_expect(_stock_has_base_rates(str(installed.get("full_effect")), 60.0, 60.0) and not str(installed.get("full_effect")).contains(merge), "selected candidate profile independently confirms production and demand")
	source.unified_track.viewer_private_facts.own_segment_items[2]["anonymous"] = true
	_expect((inspect.call(str(goods.instance_id)) as Dictionary).is_empty() and (inspect.call("other.seat.hidden") as Dictionary).is_empty(), "no details for back or missing rival source")
	source.unified_track["viewer_actor_id"] = "other.seat"
	_expect((inspect.call(str(normal.instance_id)) as Dictionary).is_empty(), "wrong viewer cannot inspect a matching card id")
	screen.set("_viewer_player_id", previous_viewer)
	screen.set("_v075_snapshot", snapshot)
	_expect(original == snapshot, "read-only fixture never edits the starting track or cash quote")
	print("V076_SUPPLY_INSPECTION|locale=%s|normal=%s|legacy_goods=%s|native_goods=%s" % [TranslationServer.get_locale(), str(column.get("cost")).replace("\n", " / "), standard.get("name"), installed.get("full_effect")])

func _stock_has_base_rates(effect: String, production: float, demand: float) -> bool:
	var pattern := _expected_stock_copy(
		r"^工厂基础生产 ([0-9]+(?:[.][0-9]+)?) 单位/分；市场基础需求 ([0-9]+(?:[.][0-9]+)?) 单位/分。$",
		r"^Factory base output: ([0-9]+(?:[.][0-9]+)?)/min[.] Market base demand: ([0-9]+(?:[.][0-9]+)?)/min[.]$"
	)
	var rates := RegEx.new()
	if rates.compile(pattern) != OK:
		return false
	var matches := 0
	for line: String in effect.split("\n"):
		var values := rates.search(line)
		if values == null:
			continue
		if values.get_string(1).to_float() != production or values.get_string(2).to_float() != demand:
			return false
		matches += 1
	return matches == 1

func _new_original_cash_participant(viewer: String) -> RefCounted:
	var original := load(CASH_OWNER_PATH) as GDScript
	var participant := original.get_script_constant_map().get("CashParticipant") as GDScript
	return participant.new(viewer) as RefCounted
