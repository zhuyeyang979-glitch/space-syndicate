extends "res://tests/v076_natural_second_chapter_commodity_chain_capture.gd"

# E-only source: root is the sole MCP writer and engine runner.
# Preserve the two primary claims/Native consumes and unchanged paid objective.
# The optional third acquisition uses only actual own rendered TrackRail offers.
# No source prediction, native/authority write, synthetic signal or OS input.
const WAREHOUSE_REPORT_CAP := 32768
const WAREHOUSE_BATCH_CAP := 12
const WAREHOUSE_OBSERVATION_TICKS := 400
const WarehousePolicy := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
var _extra_claims: Array[Dictionary] = []
var _warehouse_extra_attempted := false
var _warehouse_extra_offer: Dictionary = {}
var _warehouse_extra_queue: Dictionary = {}
var _warehouse_extra_consumption: Dictionary = {}
var _warehouse_pressure_reason := "third_same_sku_not_observed_in_batch_3"
var _warehouse_pressure_covered := false
var _warehouse_ingress_binding_observed := false
var _warehouse_basic_verified := false
var _warehouse_resume_done := false
var _warehouse_fresh_verified := false
var _warehouse_fresh_genesis: Dictionary = {}
var _warehouse_report_written := false
var _warehouse_id := ""
var _warehouse_fact: Dictionary = {}
var _warehouse_current_native: Dictionary = {}
var _warehouse_continue_proof: Dictionary = {}
var _warehouse_exit_proof: Dictionary = {}
var _warehouse_observations: Array[Dictionary] = []
var _warehouse_transfer_samples: Array[Dictionary] = []
var _warehouse_seen_transfers: Dictionary = {}
var _warehouse_last_view: Dictionary = {}
var _warehouse_baseline: Dictionary = {}
var _warehouse_ingress_bound_checks := 0
var _warehouse_capacity_checks := 0
var _warehouse_gdp_checks := 0
var _warehouse_peak_available := 0
var _warehouse_ui_projection_verified := false
var _warehouse_ui_final_proof: Dictionary = {}
var _warehouse_visible_label_verified := false
var _warehouse_visible_label_proof: Dictionary = {}


func _goods_extra_preparation_step(batch: int) -> bool:
	if batch != 3 or _warehouse_extra_attempted:
		return true
	_warehouse_extra_attempted = true
	if _goods_claims.size() != 2 or _goods_product.is_empty():
		_warehouse_pressure_reason = "primary_pair_not_yet_claimed_at_only_batch_3_probe"
		return true
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if not is_instance_valid(rail):
		return _goods_fail("warehouse batch-3 probe has no actual TrackRail")
	var chosen: Control
	var source: Dictionary = {}
	var offers: Array[Dictionary] = []
	for child in rail.get_children():
		if not child is Control or not child.has_method("payload") or not (child as Control).is_visible_in_tree():
			continue
		var payload: Dictionary = child.call("payload")
		if payload.get("card_kind") != "commodity_card":
			continue
		var id := str(payload.get("card_definition_id", payload.get("definition_id", "")))
		offers.append({"source_instance_id": payload.get("instance_id"), "definition_id": id, "claimable": payload.get("claimable", false), "same_primary_sku": id == _goods_product})
		if chosen == null and id == _goods_product and payload.get("claimable") == true and not child.is_queued_for_deletion():
			chosen = child as Control
			source = payload.duplicate(true)
	_warehouse_extra_offer = {"batch": batch, "actual_own_rendered_offers": offers, "actual_chosen_source_id": source.get("instance_id", ""), "source_prediction_used": false, "rival_private_choice_input": false, "probe_count": 1}
	if chosen == null:
		_warehouse_pressure_reason = "no_actual_own_claimable_third_same_sku_at_batch_3; AI_or_supply_pressure_not_inferred"
		return true
	var presentation_deadline := mini(_deadline_msec, Time.get_ticks_msec() + 1500)
	while _goods_track_handoff_active() and Time.get_ticks_msec() < presentation_deadline:
		if not _warehouse_same_offer(chosen, source):
			_warehouse_pressure_reason = "actual_optional_offer_retired_or_no_longer_claimable_before_mouse_down"
			return true
		await process_frame
	if not _warehouse_same_offer(chosen, source) or _goods_track_handoff_active() or not _goods_track_offer_center_live(chosen):
		_warehouse_pressure_reason = "actual_optional_offer_unavailable_or_unreachable_after_bounded_presentation_wait"
		return true
	var destination_ids: Array[String] = []
	for card in _goods_owned_cards():
		destination_ids.append(str(card.get("instance_id", "")))
	source["_loop_destination_ids_before"] = destination_ids
	var actor := str(_runtime.call("local_player_id"))
	var before_cash: Variant = _goods_cash_remaining(actor)
	var start := _loop_receipts.size()
	_push_mouse_motion(chosen.get_global_rect().get_center(), Vector2.ZERO)
	await process_frame
	if not _warehouse_same_offer(chosen, source):
		_warehouse_pressure_reason = "actual_optional_offer_changed_during_normal_hover_before_mouse_down"
		return true
	if not await _loop_click(chosen, "normal_warehouse_extra_own_track_claim", false, "", {}, source, start) or not await _loop_wait_receipt(start, "track.acquire"):
		return _goods_fail("actual optional third commodity pointer acquisition was not accepted")
	var proof := _loop_purchase_commit_evidence(source, start)
	var new_ids: Array = proof.get("actual_new_destination_instance_ids", []) as Array
	if not _chapter_expect(bool(proof.get("verified", false)) and proof.get("destination_zone") == "commodity_inventory" and new_ids.size() == 1 and typeof(before_cash) == TYPE_INT and int(before_cash) >= 0 and _goods_cash_remaining(actor) == before_cash, "third actual own source creates exactly one fresh Native commodity identity and spends zero actual cash"):
		return false
	var native: Dictionary = {}
	for card in _goods_owned_cards():
		if str(card.get("instance_id", "")) == str(new_ids[0]):
			native = (card as Dictionary).duplicate(true)
	var independent: bool = not native.is_empty() and native.get("commodity_id") == _goods_product and native.get("primary_color") == _goods_color and int(native.get("level", 0)) == 1
	for primary in _goods_claims:
		independent = independent and (primary.get("owned_card", {}) as Dictionary).get("instance_id") != native.get("instance_id")
	if not _chapter_expect(independent, "optional third commodity is the exact primary SKU with an independent real rank-one Native identity"):
		return false
	_extra_claims.append({"batch": batch, "source_instance_id": source.get("instance_id"), "source_definition_id": _goods_product, "owned_card": native, "source_transition_evidence": proof, "cash_before": before_cash, "cash_after": _goods_cash_remaining(actor), "accepted_receipts": _loop_receipts.slice(start)})
	_warehouse_pressure_reason = "actual_third_claim_acquired; awaiting_real_second_production_install_after_original_goal"
	return true


func _warehouse_same_offer(control: Control, source: Dictionary) -> bool:
	if not is_instance_valid(control) or not control.is_inside_tree() or control.is_queued_for_deletion() or not control.is_visible_in_tree():
		return false
	var current: Dictionary = control.call("payload")
	return current.get("instance_id") == source.get("instance_id") and current.get("card_definition_id", current.get("definition_id")) == _goods_product and current.get("claimable") == true


func _loop_wait_for_submission() -> bool:
	var reached := await super._loop_wait_for_submission()
	if reached and _loop_batch() > WAREHOUSE_BATCH_CAP:
		return _goods_fail("natural warehouse driver exceeded twelve actual batches")
	return reached


func _chapter_capture_still(stage: String) -> void:
	# Retain a single final actual viewport still; the parent's four-image cap
	# otherwise fills before the completed lesson can continue into the buffer.
	if stage == "warehouse_actual_final_buffer":
		await super._chapter_capture_still(stage)
		# Read the actual Label immediately after the existing final PNG save.
		# No intervening await, new input, authority write or forced refresh.
		_warehouse_verify_actual_visible_label(stage)


func _chapter_click_result_and_rebind(action: String, stage: String) -> bool:
	if action == "chapters" and stage == "completed_selector_reloaded" and not _warehouse_resume_done:
		if not await _warehouse_resume_and_observe():
			return false
	return await super._chapter_click_result_and_rebind(action, stage)


func _warehouse_resume_and_observe() -> bool:
	if not _chapter_expect(_goods_verified and str(_chapter_snapshot().get("status", "")) == "completed" and _goods_claims.size() == 2 and _goods_native_consumes.size() == 2, "warehouse continuation begins after the unchanged real paid goal and independent primary pair have passed"):
		return false
	var old_main := _application.get_instance_id()
	var old_core := _goods_core_instance
	var before_progress := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var continue_button := _chapter_coordinator.call("get_result_button", "continue") as Button
	await _frames(3)
	var trace_start := _input_trace.size()
	if continue_button == null or not await _chapter_click_result(continue_button, "normal_warehouse_completed_continue"):
		return _goods_fail("actual completed result Continue pointer route was unavailable")
	await _frames(3)
	var continued: bool = str(_chapter_snapshot().get("status", "")) == "completed_continuing" and _application.get_instance_id() == old_main and is_instance_valid(_goods_core()) and _goods_core().get_instance_id() == old_core and (_chapter_snapshot().get("progress", {}) as Dictionary) == before_progress
	if not _chapter_expect(continued, "real result Continue retains the old Main/economy and saved goal without awarding another completion"):
		return false
	_warehouse_continue_proof = {"actual_same_main_instance_id": old_main, "actual_same_core_instance_id": old_core, "actual_status": _chapter_snapshot().get("status"), "actual_phase_after_continue": _loop_phase(), "saved_goal_preserved": true, "actual_pointer_trace": _input_trace.slice(trace_start)}
	if not await _loop_set_speed("Speed4xButton", 4) or not await _loop_wait_for_submission() or not await _loop_set_speed("PauseButton", 0):
		return _goods_fail("actual Continue maintenance did not reach a bounded normal submission")
	if not _chapter_expect(_loop_phase() == "submission" and _loop_batch() <= WAREHOUSE_BATCH_CAP, "normal maintenance Finish reaches submission within the twelve-batch limit"):
		return false
	if not _extra_claims.is_empty():
		if not await _warehouse_queue_second_production() or not await _warehouse_resolve_second_production():
			return false
	if not await _warehouse_observe_current_submission():
		return false
	var abort := _chapter_coordinator.call("abort_button") as Button
	trace_start = _input_trace.size()
	if abort == null or not await _loop_click(abort, "normal_warehouse_hud_EndPractice"):
		return _goods_fail("real HUD EndPractice did not accept the normal pointer")
	await _frames(3)
	var chapters := _chapter_coordinator.call("get_result_button", "chapters") as Button
	if not _chapter_expect(str(_chapter_snapshot().get("status", "")) == "exit_confirmation" and chapters != null and _chapter_result_control_live(chapters) and (_chapter_snapshot().get("progress", {}) as Dictionary) == before_progress, "actual EndPractice shows its normal exit confirmation and preserves the already saved original goal"):
		return false
	_warehouse_exit_proof = {"actual_status": _chapter_snapshot().get("status"), "actual_main_instance_id_before_confirm": _application.get_instance_id(), "saved_goal_preserved": true, "actual_EndPractice_trace": _input_trace.slice(trace_start), "confirmation_action": "normal result chapters pointer, followed by inherited fresh-Main progress readback"}
	_warehouse_resume_done = true
	return true


func _warehouse_queue_second_production() -> bool:
	var card_id := str((_extra_claims[0].get("owned_card", {}) as Dictionary).get("instance_id", ""))
	var original_factory := ""
	for queue in _goods_queues:
		if queue.get("mode") == "production":
			original_factory = str((queue.get("expected_ui_binding", {}) as Dictionary).get("target_facility_id", ""))
	var expected: Dictionary = {}
	for option in (_screen.get("_v075_snapshot") as Dictionary).get("commodity_install_actions", []) as Array:
		if option.get("card_instance_id") == card_id and option.get("commodity_id") == _goods_product and option.get("commodity_mode") == "production" and option.get("target_facility_id") == original_factory and option.get("target_region_id") == _goods_region:
			expected = (option as Dictionary).duplicate(true)
			break
	if expected.is_empty():
		return _goods_fail("actual independently acquired third SKU has no legal second-production option on the original same-region factory")
	var tab := _visible_button("CommodityHandTabButton")
	if tab == null or (not tab.button_pressed and not await _loop_click(tab, "normal_warehouse_extra_inventory_tab")):
		return _goods_fail("actual third commodity inventory tab unavailable")
	await _frames(3)
	var rail := _screen.find_child("HandRail", true, false) as Control
	var widget: Control
	var face: Control
	for child in (rail.get_children() if is_instance_valid(rail) else []):
		if child is Control and child.has_method("payload") and (child.call("payload") as Dictionary).get("instance_id") == card_id:
			widget = child as Control
			face = child.get_node_or_null("CardFace") as Control
			if face == null:
				face = widget
	if face == null or not await _goods_select_owned_card(widget, face, expected):
		return _goods_fail("actual third commodity face did not select through normal viewport down/release")
	var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	var menu: OptionButton
	var choose: Button
	var index := -1
	for row in (choices.get_children() if is_instance_valid(choices) else []):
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
	if menu == null or choose == null or not await _loop_select_option(menu, index, "normal_warehouse_extra_production_target_menu") or not await _loop_click(choose, "normal_warehouse_extra_production_target_choice"):
		return _goods_fail("actual third production target menu/choice route unavailable")
	var cost: Dictionary = expected.get("asset_cost", {})
	var zero_fee := cost.size() == 7
	for value in cost.values():
		zero_fee = zero_fee and typeof(value) == TYPE_INT and int(value) == 0
	if not _chapter_expect((_screen.get("_pending_confirm_binding") as Dictionary) == expected and zero_fee and int(expected.get("action_slot_cost", 0)) == 1, "third production uses the exact actual same-factory UI binding, zero asset fee and one ordinary action slot"):
		return false
	var before_queue := _goods_queue_size()
	var start := _loop_receipts.size()
	var confirm := _visible_button("CurrentActionConfirmButton")
	if confirm == null or not await _loop_click(confirm, "normal_warehouse_extra_production_confirm") or not await _loop_wait_receipt(start, "commodity.queue"):
		return _goods_fail("actual third production confirmation was not accepted")
	if not _chapter_expect(_goods_queue_size() == before_queue + 1 and _goods_claims.size() == 2 and _goods_queues.size() == 2, "extra real queue is independent of the unchanged two primary claim/queue records"):
		return false
	_warehouse_extra_queue = {"batch": _loop_batch(), "card_instance_id": card_id, "expected_ui_binding": expected, "actual_receipts": _loop_receipts.slice(start)}
	return true


func _warehouse_resolve_second_production() -> bool:
	var batch := _loop_batch()
	if batch >= WAREHOUSE_BATCH_CAP:
		return _goods_fail("third production cannot resolve beyond the twelve-batch bound")
	var start := _loop_receipts.size()
	var lock := _visible_button("LockButton")
	if lock == null or not await _loop_click(lock, "normal_warehouse_extra_production_lock") or not await _loop_wait_receipt(start, "submission.lock"):
		return _goods_fail("real third-production submission lock unavailable")
	if not await _loop_set_speed("Speed4xButton", 4) or not await _loop_wait_batch_resolved(batch) or not await _loop_wait_for_submission() or not await _loop_set_speed("PauseButton", 0):
		return _goods_fail("real third-production batch or maintenance did not complete within the phase budget")
	var actor := str(_runtime.call("local_player_id"))
	var native := ((_runtime.get("_dbg_by_player") as Dictionary).get(actor) as Object).call("core_authority_snapshot") as Dictionary
	var matches: Array[Dictionary] = []
	for history in (native.get("state", {}) as Dictionary).get("commodity_install_history", []) as Array:
		if (history.get("expected_card", {}) as Dictionary).get("instance_id") == _warehouse_extra_queue.card_instance_id and (history.get("transition", {}) as Dictionary).get("remove") == true:
			matches.append((history as Dictionary).duplicate(true))
	var counts := _warehouse_install_counts(_goods_private(actor))
	if not _chapter_expect(matches.size() == 1 and int(counts.production) == 2 and int(counts.demand) == 1 and _loop_phase() == "submission" and _loop_batch() <= WAREHOUSE_BATCH_CAP and (_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "real extra Native card is consumed exactly once and actual same-region installations form supply two/demand one after the unchanged saved goal"):
		return false
	_warehouse_extra_consumption = matches[0]
	_warehouse_extra_queue["actual_resolved_batch"] = batch
	_warehouse_pressure_reason = "actual_second_production_consumed; awaiting_real_ingress_pressure"
	return true


func _warehouse_install_counts(view: Dictionary) -> Dictionary:
	var own_ids: Dictionary = {}
	for facility in _loop_owned_facilities():
		if facility.get("region_id") == _goods_region:
			own_ids[str(facility.get("facility_id", ""))] = true
	var counts := {"production": 0, "demand": 0}
	for row in view.get("installations", []) as Array:
		if row.get("status") == "active" and row.get("product_id") == _goods_product and own_ids.has(str(row.get("facility_id", ""))) and counts.has(str(row.get("mode", ""))):
			counts[str(row.mode)] = int(counts[str(row.mode)]) + 1
	return counts


func _warehouse_observe_current_submission() -> bool:
	var actor := str(_runtime.call("local_player_id"))
	var initial := _goods_private(actor)
	for fact in initial.get("warehouse_buffers", []) as Array:
		if fact.get("owner_id") == actor and fact.get("region_id") == _goods_region and fact.get("industry_id") == _goods_color:
			_warehouse_fact = (fact as Dictionary).duplicate(true)
			_warehouse_id = str(fact.get("facility_id", ""))
			break
	if not _chapter_expect(not _warehouse_id.is_empty() and int(_warehouse_fact.get("rank", 0)) == 1 and int(_warehouse_fact.get("capacity_quanta", 0)) == 200000 and int(_warehouse_fact.get("rate_denominator", 0)) == 1200, "real originally paid warehouse retains canonical rank-one 200-unit capacity and native per-minute rate conversion"):
		return false
	if not _warehouse_sync_actual_fact(initial):
		return false
	_warehouse_baseline = _warehouse_compact_view(initial, "real_resumed_submission_before_world_ticks")
	_warehouse_last_view = initial.duplicate(true)
	_warehouse_observations.append(_warehouse_baseline)
	if not _warehouse_check_actual_view(initial):
		return false
	var start_tick := int(initial.get("world_tick", -1))
	var observation_deadline := mini(_deadline_msec, Time.get_ticks_msec() + 15000)
	var next_sample_tick := start_tick + 80
	var next_poll_msec := Time.get_ticks_msec()
	if not await _loop_set_speed("Speed4xButton", 4):
		return _goods_fail("real resumed submission speed control unavailable")
	while Time.get_ticks_msec() < observation_deadline:
		if Time.get_ticks_msec() < next_poll_msec:
			await process_frame
			continue
		next_poll_msec = Time.get_ticks_msec() + 80
		if _loop_phase() != "submission" or str(_chapter_snapshot().get("status", "")) != "completed_continuing" or _loop_batch() > WAREHOUSE_BATCH_CAP:
			return _goods_fail("warehouse observation left the real continued submission; no passive empty-batch retry")
		var view := _goods_private(actor)
		if not _warehouse_check_actual_view(view):
			return false
		var tick := int(view.get("world_tick", -1))
		if tick >= next_sample_tick and _warehouse_observations.size() < 6:
			_warehouse_observations.append(_warehouse_compact_view(view, "actual_world_tick_observation"))
			next_sample_tick = tick + 80
		if tick - start_tick >= WAREHOUSE_OBSERVATION_TICKS:
			break
		var remaining := float((_screen.get("_v075_snapshot") as Dictionary).get("submission_seconds_remaining", 0.0))
		if remaining <= 2.0:
			break
		await process_frame
	if not await _loop_set_speed("PauseButton", 0):
		return _goods_fail("real warehouse observation Pause control unavailable")
	var final := _goods_private(actor)
	if not _warehouse_check_actual_view(final):
		return false
	if not await _warehouse_verify_actual_ui_projection(final):
		return false
	_warehouse_observations.append(_warehouse_compact_view(final, "actual_final_paused_buffer"))
	var totals := _warehouse_stock_totals(final)
	var start_totals := _warehouse_baseline.get("stock_totals", {}) as Dictionary
	var actual_ticks := int(final.get("world_tick", -1)) - start_tick
	_warehouse_basic_verified = actual_ticks > 0 and int(totals.received) > 0 and not _warehouse_transfer_samples.is_empty() and _warehouse_ingress_bound_checks > 0 and _warehouse_gdp_checks > 0 and _warehouse_capacity_checks > 0
	if not _chapter_expect(_warehouse_basic_verified and (_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "real resumed world ticks produce physical warehouse transfer receipts, conserved own stocks, canonical bounds and sale-only GDP while the saved original goal stays unchanged"):
		return false
	if not _extra_claims.is_empty():
		var counts := _warehouse_install_counts(final)
		var received_delta := int(totals.received) - int(start_totals.get("received", 0))
		var produced_delta := int(totals.produced) - int(start_totals.get("produced", 0))
		var sold_delta := int(totals.sold) - int(start_totals.get("sold", 0))
		_warehouse_pressure_covered = int(counts.production) == 2 and int(counts.demand) == 1 and actual_ticks > 0 and received_delta > 0 and produced_delta > sold_delta
		_warehouse_ingress_binding_observed = produced_delta > sold_delta + received_delta
		if not _chapter_expect(_warehouse_pressure_covered, "actual independently installed supply two/demand one creates real surplus and physical warehouse transfers under the actual native solar-adjusted rate"):
			return false
		_warehouse_pressure_reason = "actual_supply_2_demand_1_surplus_transfers; ingress_binding_observed=%s; native_sunlight_rate_preserved" % str(_warehouse_ingress_binding_observed)
	await _chapter_capture_still("warehouse_actual_final_buffer")
	return _warehouse_visible_label_verified


func _warehouse_stock_totals(view: Dictionary) -> Dictionary:
	var totals := {"produced": 0, "sold": 0, "received": 0, "transferred": 0, "warehouse_available": 0, "factory_available": 0}
	for row in view.get("stocks", []) as Array:
		if row.get("product_id") != _goods_product:
			continue
		for field in ["produced", "sold", "received", "transferred"]:
			totals[field] = int(totals[field]) + int(row.get(field + "_quanta", 0))
		var available_field := "warehouse_available" if str(row.get("facility_id", "")) == _warehouse_id else "factory_available"
		totals[available_field] = int(totals[available_field]) + int(row.get("available_quanta", 0))
	return totals


func _warehouse_check_actual_view(view: Dictionary) -> bool:
	if not _warehouse_sync_actual_fact(view):
		return false
	var actor := str(_runtime.call("local_player_id"))
	var all_sold_color := 0
	var all_received := 0
	var all_transferred := 0
	var warehouse_available := 0
	for row in view.get("stocks", []) as Array:
		if row.get("owner_id") != actor or int(row.get("produced_quanta", 0)) + int(row.get("received_quanta", 0)) != int(row.get("available_quanta", 0)) + int(row.get("sold_quanta", 0)) + int(row.get("destroyed_quanta", 0)) + int(row.get("transferred_quanta", 0)):
			return _goods_fail("real own commodity stock violates produced+received=available+sold+destroyed+transferred")
		if row.get("primary_color") == _goods_color:
			all_sold_color += int(row.get("sold_quanta", 0))
		if row.get("product_id") == _goods_product:
			all_received += int(row.get("received_quanta", 0))
			all_transferred += int(row.get("transferred_quanta", 0))
		if row.get("facility_id") == _warehouse_id:
			warehouse_available += int(row.get("available_quanta", 0))
			if int(row.get("produced_quanta", -1)) != 0 or int(row.get("transferred_quanta", -1)) != 0:
				return _goods_fail("warehouse stock manufactured production or outgoing transfer credit")
	if all_received != all_transferred or warehouse_available > int(_warehouse_fact.capacity_quanta):
		return _goods_fail("real warehouse ownership conservation or aggregate capacity bound failed")
	_warehouse_capacity_checks += 1
	_warehouse_peak_available = maxi(_warehouse_peak_available, warehouse_available)
	# The unchanged explicit profile sells one GDP milli per physical quantum.
	# Lifetime sold counters avoid incorrectly summing a bounded receipt window.
	if int((view.get("gdp_totals_milli", {}) as Dictionary).get(_goods_color, -1)) != all_sold_color:
		return _goods_fail("real own lifetime GDP differs from actual physical sales; no reward is allowed for transfer")
	for sale in view.get("sale_receipts", []) as Array:
		if sale.get("seller_owner_id") != actor or int(sale.get("quantity_quanta", 0)) <= 0 or int(sale.get("gdp_milli", -1)) != int(sale.get("quantity_quanta", 0)):
			return _goods_fail("real seller SaleReceipt does not match the unchanged candidate sale value")
	_warehouse_gdp_checks += 1
	if not _warehouse_last_view.is_empty():
		var elapsed := int(view.get("world_tick", -1)) - int(_warehouse_last_view.get("world_tick", -1))
		var prior_received := 0
		var current_received := 0
		for row in _warehouse_last_view.get("stocks", []) as Array:
			if row.get("facility_id") == _warehouse_id:
				prior_received += int(row.get("received_quanta", 0))
		for row in view.get("stocks", []) as Array:
			if row.get("facility_id") == _warehouse_id:
				current_received += int(row.get("received_quanta", 0))
		var remainder := 0
		for rate in _warehouse_last_view.get("warehouse_rates", []) as Array:
			if rate.get("warehouse_id") == _warehouse_id:
				remainder = int(rate.get("ingress_remainder", 0))
		var prior_numerator := int(_warehouse_fact.ingress_rate_numerator)
		for prior_fact in _warehouse_last_view.get("warehouse_buffers", []) as Array:
			if prior_fact.get("facility_id") == _warehouse_id:
				prior_numerator = int(prior_fact.get("ingress_rate_numerator", 0))
		# A genuine solar transition may fall inside this short sampled interval.
		# Its actual endpoint maximum is a conservative bound, not fabricated 50.
		var numerator := maxi(prior_numerator, int(_warehouse_fact.ingress_rate_numerator))
		var budget := int((elapsed * numerator + remainder) / int(_warehouse_fact.rate_denominator))
		if elapsed < 0 or current_received < prior_received or current_received - prior_received > budget:
			return _goods_fail("real warehouse cumulative ingress exceeds its canonical rate with actual fixed-point carry")
		_warehouse_ingress_bound_checks += 1
	for receipt in view.get("transfer_receipts", []) as Array:
		if receipt.get("warehouse_id") != _warehouse_id:
			continue
		if receipt.get("owner_id") != actor or int(receipt.get("quantity_quanta", 0)) <= 0 or receipt.has("gdp_milli") or int(receipt.get("warehouse_generation", -1)) != int(_warehouse_fact.facility_generation):
			return _goods_fail("real TransferReceipt lost identity, positive physical quantity or GDP-free transfer semantics")
		var id := str(receipt.get("transfer_id", ""))
		if not _warehouse_seen_transfers.has(id):
			_warehouse_seen_transfers[id] = true
			if _warehouse_transfer_samples.size() < 4:
				_warehouse_transfer_samples.append((receipt as Dictionary).duplicate(true))
	_warehouse_last_view = view.duplicate(true)
	return true


func _warehouse_sync_actual_fact(view: Dictionary) -> bool:
	var fact: Dictionary = {}
	for row in view.get("warehouse_buffers", []) as Array:
		if row.get("facility_id") == _warehouse_id:
			fact = row as Dictionary
			break
	var native: Dictionary = {}
	var actor := str(_runtime.call("local_player_id"))
	for row in _runtime.get("_facility_slots") as Array:
		if row.get("facility_id") == _warehouse_id and row.get("owner_id") == actor:
			native = row as Dictionary
			break
	if fact.is_empty() or native.is_empty():
		return _goods_fail("actual warehouse economic fact or its authorized Native slot disappeared")
	var canonical := WarehousePolicy.rank_profile(1)
	var solar := str(native.get("solar_efficiency_state", ""))
	var expected := WarehousePolicy.runtime_facts(1, solar)
	if int(canonical.get("capacity", 0)) != 200 or int(canonical.get("ingress_throughput", 0)) != 50 or int(canonical.get("egress_throughput", 0)) != 50 or expected.is_empty() or native.get("capacity") != expected.get("capacity") or native.get("ingress_throughput") != expected.get("ingress_throughput") or native.get("egress_throughput") != expected.get("egress_throughput") or fact.get("facility_generation") != native.get("facility_generation") or int(fact.get("capacity_quanta", 0)) != int(native.get("capacity", 0)) * GoodsProfile.QUANTITY_SCALE or int(fact.get("ingress_rate_numerator", 0)) != int(native.get("ingress_throughput", 0)) * GoodsProfile.QUANTITY_SCALE or int(fact.get("egress_rate_numerator", 0)) != int(native.get("egress_throughput", 0)) * GoodsProfile.QUANTITY_SCALE:
		return _goods_fail("real warehouse candidate conversion differs from the unchanged canonical Native slot with its actual sunlight multiplier")
	_warehouse_fact = fact.duplicate(true)
	_warehouse_current_native = {"facility_id": native.get("facility_id"), "facility_generation": native.get("facility_generation"), "rank": native.get("rank"), "capacity": native.get("capacity"), "base_ingress_throughput": native.get("base_ingress_throughput"), "base_egress_throughput": native.get("base_egress_throughput"), "ingress_throughput": native.get("ingress_throughput"), "egress_throughput": native.get("egress_throughput"), "solar_efficiency_state": solar}
	return true


func _warehouse_ui_stocks(economy: Dictionary) -> Array[Dictionary]:
	var stocks: Array[Dictionary] = []
	for row in economy.get("stocks", []) as Array:
		if row.get("facility_id") == _warehouse_id:
			stocks.append((row as Dictionary).duplicate(true))
	return stocks


func _warehouse_verify_actual_ui_projection(captured: Dictionary) -> bool:
	# Pause was acknowledged through the real pace button. Wait only for the
	# production one-second presentation edge; never force emit/apply/refresh.
	var actor := str(_runtime.call("local_player_id"))
	var expected := {"owner_id": actor, "facility_id": _warehouse_id, "facility_generation": _warehouse_fact.get("facility_generation"), "capacity_quanta": _warehouse_fact.get("capacity_quanta"), "stock_available_quanta": 0, "stock_received_quanta": 0, "stock_sold_quanta": 0, "stock_destroyed_quanta": 0}
	for row in _warehouse_ui_stocks(captured):
		for field in ["available_quanta", "received_quanta", "sold_quanta", "destroyed_quanta"]:
			expected["stock_" + field] = int(expected["stock_" + field]) + int(row.get(field, 0))
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 2500)
	while Time.get_ticks_msec() < deadline:
		var publication := _flow.call("projection_publication_snapshot") as Dictionary
		var screen_view := _screen.get("_v075_snapshot") as Dictionary
		var economy := screen_view.get("commodity_economy", {}) as Dictionary
		var summary := (economy.get("facility_status_by_id", {}) as Dictionary).get(_warehouse_id, {}) as Dictionary
		_warehouse_ui_final_proof = {"captured_core_world_tick": captured.get("world_tick"), "actual_screen_economy_world_tick": economy.get("world_tick"), "actual_projection_publication": publication, "expected_same_capture_warehouse_summary": expected, "actual_screen_warehouse_summary": summary.duplicate(true), "actual_screen_warehouse_stocks": _warehouse_ui_stocks(economy), "actual_captured_core_warehouse_stocks": _warehouse_ui_stocks(captured), "actual_refresh_timing": _warehouse_commodity_refresh_timing(), "driver_forced_refresh": false}
		if not bool(publication.get("pending", true)) and economy.get("world_tick") == captured.get("world_tick"):
			var matches: bool = screen_view.get("viewer_id") == actor and economy.get("owner_id") == actor and economy.get("accepted") == true
			for field in expected:
				matches = matches and summary.get(field) == expected[field]
			matches = matches and _warehouse_ui_stocks(economy) == _warehouse_ui_stocks(captured)
			_warehouse_ui_projection_verified = _chapter_expect(matches, "actual Screen economy and own warehouse summary exactly match the same captured Core world tick after the normal publication barrier and presentation edge")
			return _warehouse_ui_projection_verified
		await process_frame
	return _goods_fail("normal production warehouse UI projection did not reach the paused captured Core world tick within 2500 milliseconds")


func _warehouse_commodity_refresh_timing() -> Dictionary:
	var performance := _screen.call("v076_projection_section_performance_snapshot") as Dictionary
	var metric := (performance.get("sections", {}) as Dictionary).get("v075_commodity_economy_refresh", {}) as Dictionary
	return {"v075_commodity_economy_refresh": metric.duplicate(true)}


func _warehouse_verify_actual_visible_label(stage: String) -> bool:
	var saved_still: Dictionary = {}
	for still in _chapter_stills:
		if str(still.get("stage", "")) == stage:
			saved_still = (still as Dictionary).duplicate(true)
			break
	var stills_enabled := _loop_argument("--loop-small-stills", "false") == "true"
	var still_saved: bool = not saved_still.is_empty() and int(saved_still.get("save_error", -1)) == OK and FileAccess.file_exists(str(saved_still.get("path", "")))
	var label := _screen.find_child("CommodityHandPreviewLabel", true, false) as Label
	_warehouse_visible_label_proof = {"stage": stage, "actual_saved_still": saved_still, "actual_still_saved": still_saved, "existing_small_stills_enabled": stills_enabled, "actual_label_found": is_instance_valid(label), "sampling": "synchronous Label read immediately after inherited final PNG capture returns; no intervening await", "driver_forced_refresh": false, "driver_added_input": false}
	if not is_instance_valid(label):
		return _chapter_expect(false, "actual final warehouse inventory Label exists at the existing final capture")
	var actor := str(_runtime.call("local_player_id"))
	var current_core := _goods_private(actor)
	var screen_view := _screen.get("_v075_snapshot") as Dictionary
	var economy := screen_view.get("commodity_economy", {}) as Dictionary
	var summaries := economy.get("facility_status_by_id", {}) as Dictionary
	var summary := summaries.get(_warehouse_id, {}) as Dictionary
	var publication := _flow.call("projection_publication_snapshot") as Dictionary
	var same_tick: bool = _warehouse_ui_projection_verified and not bool(publication.get("pending", true)) and current_core.get("world_tick") == _warehouse_ui_final_proof.get("captured_core_world_tick") and economy.get("world_tick") == current_core.get("world_tick") and summary == (_warehouse_ui_final_proof.get("actual_screen_warehouse_summary", {}) as Dictionary) and _warehouse_ui_stocks(economy) == _warehouse_ui_stocks(current_core)
	var first_warehouse_id := ""
	var ids: Array = summaries.keys()
	ids.sort()
	for id in ids:
		if not summaries[id] is Dictionary:
			continue
		var row := summaries[id] as Dictionary
		if row.get("owner_id") == actor and row.get("facility_type") == "warehouse" and float(row.get("quantity_scale", 0)) > 0.0 and float(row.get("rate_denominator", 0)) > 0.0 and float(row.get("ticks_per_minute", 0)) > 0.0:
			first_warehouse_id = str(id)
			break
	var scale := float(summary.get("quantity_scale", 0))
	var denominator := float(summary.get("rate_denominator", 0))
	var ticks_per_minute := float(summary.get("ticks_per_minute", 0))
	var units_valid: bool = scale == float(GoodsProfile.QUANTITY_SCALE) and scale > 0.0 and denominator > 0.0 and ticks_per_minute > 0.0
	var available_units := -1.0
	var capacity_units := -1.0
	var ingress_per_minute := -1.0
	var egress_per_minute := -1.0
	var stock_capacity_token := ""
	var rate_token := ""
	if units_valid:
		available_units = float(summary.get("stock_available_quanta", -1)) / scale
		capacity_units = float(summary.get("capacity_quanta", -1)) / scale
		ingress_per_minute = float(summary.get("ingress_rate_numerator", -1)) * ticks_per_minute / (denominator * scale)
		egress_per_minute = float(summary.get("egress_rate_numerator", -1)) * ticks_per_minute / (denominator * scale)
		stock_capacity_token = "%.2f/%.2f" % [available_units, capacity_units]
		rate_token = "%.1f/%.1f" % [ingress_per_minute, egress_per_minute]
	var lines := label.text.split("\n")
	var warehouse_line := str(lines[1]) if lines.size() > 1 else ""
	var own_identity: bool = screen_view.get("viewer_id") == actor and economy.get("owner_id") == actor and economy.get("accepted") == true and summary.get("owner_id") == actor and summary.get("facility_type") == "warehouse" and first_warehouse_id == _warehouse_id
	var numeric_match: bool = units_valid and available_units >= 0.0 and capacity_units == float(_warehouse_current_native.get("capacity", -1)) and summary.get("ingress_rate_numerator") == _warehouse_fact.get("ingress_rate_numerator") and summary.get("egress_rate_numerator") == _warehouse_fact.get("egress_rate_numerator") and summary.get("rate_denominator") == _warehouse_fact.get("rate_denominator") and warehouse_line.contains(stock_capacity_token) and warehouse_line.contains(rate_token)
	var rect := label.get_global_rect()
	var viewport_rect := label.get_viewport().get_visible_rect()
	var fully_in_viewport: bool = rect.size.x > 0.0 and rect.size.y > 0.0 and viewport_rect.encloses(rect)
	var clipping_ancestors: Array[Dictionary] = []
	var fully_in_clipping_ancestors := true
	var ancestor := label.get_parent()
	while ancestor != null:
		if ancestor is Control and (ancestor as Control).clip_contents:
			var clip_rect := (ancestor as Control).get_global_rect()
			var enclosed := clip_rect.encloses(rect)
			clipping_ancestors.append({"path": str(ancestor.get_path()), "rect": clip_rect, "fully_encloses_label": enclosed})
			fully_in_clipping_ancestors = fully_in_clipping_ancestors and enclosed
		ancestor = ancestor.get_parent()
	var visible: bool = label.visible and label.is_visible_in_tree() and label.is_inside_tree() and not label.is_queued_for_deletion()
	var matches: bool = same_tick and own_identity and numeric_match and visible and fully_in_viewport and fully_in_clipping_ancestors and (not stills_enabled or still_saved)
	_warehouse_visible_label_proof.merge({
		"actual_label_path": str(label.get_path()), "actual_label_text": label.text, "actual_label_warehouse_line": warehouse_line,
		"actual_label_visible": label.visible, "actual_label_visible_in_tree": label.is_visible_in_tree(),
		"actual_label_rect": rect, "actual_viewport_rect": viewport_rect, "actual_viewport_size": viewport_rect.size,
		"actual_label_fully_in_viewport": fully_in_viewport, "actual_label_clipping_ancestors": clipping_ancestors,
		"actual_label_fully_in_clipping_ancestors": fully_in_clipping_ancestors,
		"actual_label_clip_text": label.clip_text, "actual_label_visible_characters": label.visible_characters,
		"actual_label_line_count": label.get_line_count(), "actual_label_visible_line_count": label.get_visible_line_count(),
		"actual_process_frame_at_label_sample": Engine.get_process_frames(),
		"original_captured_core_world_tick": _warehouse_ui_final_proof.get("captured_core_world_tick"),
		"actual_capture_core_world_tick": current_core.get("world_tick"), "actual_capture_screen_world_tick": economy.get("world_tick"),
		"actual_same_tick_sources_match": same_tick, "actual_projection_pending": publication.get("pending", true),
		"actual_displayed_first_own_warehouse_id": first_warehouse_id, "actual_expected_warehouse_id": _warehouse_id,
		"actual_stock_available_quanta": summary.get("stock_available_quanta"), "actual_quantity_scale": scale,
		"actual_stock_units": available_units, "actual_capacity_units": capacity_units,
		"actual_native_capacity_units": _warehouse_current_native.get("capacity"),
		"actual_ingress_per_minute": ingress_per_minute, "actual_egress_per_minute": egress_per_minute,
		"expected_stock_capacity_token_from_actual_summary": stock_capacity_token,
		"expected_rate_token_from_actual_summary": rate_token, "actual_label_numeric_values_match": numeric_match,
		"observed_requested_case_100q_0p10_cap200_rate100_per_minute": int(summary.get("stock_available_quanta", -1)) == 100 and available_units == 0.10 and capacity_units == 200.0 and ingress_per_minute == 100.0 and egress_per_minute == 100.0,
	}, true)
	_warehouse_ui_final_proof["actual_refresh_timing"] = _warehouse_commodity_refresh_timing()
	_warehouse_visible_label_verified = _chapter_expect(matches, "actual final saved viewport inventory Label is visible, wholly inside viewport and clipping ancestors, and its own warehouse stock/capacity/rates match the same paused Core/Screen tick")
	_warehouse_visible_label_proof["verified"] = _warehouse_visible_label_verified
	return _warehouse_visible_label_verified


func _warehouse_compact_view(view: Dictionary, stage: String) -> Dictionary:
	var stocks: Array[Dictionary] = []
	for row in view.get("stocks", []) as Array:
		if row.get("product_id") == _goods_product:
			stocks.append((row as Dictionary).duplicate(true))
	var screen_view := _screen.get("_v075_snapshot") as Dictionary
	var economy := screen_view.get("commodity_economy", {}) as Dictionary
	var summary := (economy.get("facility_status_by_id", {}) as Dictionary).get(_warehouse_id, {}) as Dictionary
	return {"stage": stage, "batch": _loop_batch(), "phase": _loop_phase(), "world_tick": view.get("world_tick"), "actual_install_counts": _warehouse_install_counts(view), "stock_totals": _warehouse_stock_totals(view), "actual_primary_sku_stocks": stocks, "actual_screen_economy_world_tick": economy.get("world_tick"), "actual_screen_warehouse_stocks": _warehouse_ui_stocks(economy), "actual_owner_warehouse_ui_projection": summary.duplicate(true), "actual_native_solar_adjusted_warehouse": _warehouse_current_native.duplicate(true), "actual_gdp_totals_milli": view.get("gdp_totals_milli", {}), "actual_completed_gdp_milli": view.get("completed_gdp_milli", {}), "wall_msec": Time.get_ticks_msec() - _started_msec}


func _goods_verify_fresh_reopen() -> bool:
	if not _chapter_expect(_warehouse_resume_done and _warehouse_basic_verified and _warehouse_ui_projection_verified and _goods_claims.size() == 2 and _goods_native_consumes.size() == 2, "actual old-Main continuation/buffer/exit proof is complete before the inherited fresh economy reset"):
		_warehouse_write_report("FAIL")
		return false
	var reopened := await super._goods_verify_fresh_reopen()
	if reopened:
		reopened = _chapter_expect(int(_warehouse_fresh_genesis.get("warehouse_buffer_count", -1)) == 0 and int(_warehouse_fresh_genesis.get("transfer_receipt_count", -1)) == 0 and int(_warehouse_fresh_genesis.get("warehouse_rate_count", -1)) == 0, "fresh accepted new-game publication clears the previous warehouse buffers, transfer receipts and fractional rate state")
	_warehouse_fresh_verified = reopened
	_warehouse_write_report("PASS" if reopened and _failures.is_empty() else "FAIL")
	return reopened and _failures.is_empty()


func _loop_on_receipt(receipt: Dictionary) -> void:
	super._loop_on_receipt(receipt)
	if not _goods_observe_reset_genesis or receipt.get("accepted") != true or receipt.get("intent_kind") != "new_game.start":
		return
	var own := _goods_private(str(_runtime.call("local_player_id")))
	_warehouse_fresh_genesis = {"warehouse_buffer_count": (own.get("warehouse_buffers", []) as Array).size(), "transfer_receipt_count": (own.get("transfer_receipts", []) as Array).size(), "warehouse_rate_count": (own.get("warehouse_rates", []) as Array).size(), "same_synchronous_actual_start_publication": true}


func _warehouse_write_report(status: String) -> void:
	if _warehouse_report_written or _capture_root.is_empty():
		return
	var report := {"schema": "V076NaturalSecondChapterWarehouseResumeCaptureV1", "status": status, "evidence_class": "PRODUCTION_MAIN_SECOND_CHAPTER_REAL_WAREHOUSE_CONTINUE_NORMAL_POINTER_AUTOMATION", "main_scene": MAIN_SCENE, "chapter_id": SECOND_ID, "candidate_policy": GoodsProfile.PROFILE_ID, "product_id": _goods_product, "region_id": _goods_region, "primary_pair_claim_count": _goods_claims.size(), "primary_pair_native_consume_count": _goods_native_consumes.size(), "original_paid_goal_completed": not _second_completion.is_empty(), "original_goods_report": "manifest.json", "basic_buffer_integration_verified": _warehouse_basic_verified, "pressure_case_covered": _warehouse_pressure_covered, "pressure_case_reason": _warehouse_pressure_reason, "actual_ingress_binding_observed": _warehouse_ingress_binding_observed, "capacity_saturation_observed": not _warehouse_fact.is_empty() and _warehouse_peak_available == int(_warehouse_fact.get("capacity_quanta", -1)), "warehouse_sale_pressure_comparison_naturally_covered": false, "actual_optional_batch3_visible_offer_probe": _warehouse_extra_offer, "actual_independent_extra_claims": _extra_claims, "actual_independent_extra_queue": _warehouse_extra_queue, "actual_independent_extra_native_consumption": _warehouse_extra_consumption, "actual_continue": _warehouse_continue_proof, "actual_canonical_warehouse_fact": _warehouse_fact, "actual_world_observations": _warehouse_observations, "actual_transfer_receipt_samples": _warehouse_transfer_samples, "actual_unique_transfer_receipts_seen": _warehouse_seen_transfers.size(), "actual_capacity_bound_checks": _warehouse_capacity_checks, "actual_ingress_fixed_point_bound_checks": _warehouse_ingress_bound_checks, "actual_sale_only_gdp_checks": _warehouse_gdp_checks, "actual_peak_warehouse_available_quanta": _warehouse_peak_available, "actual_EndPractice_exit_confirmation": _warehouse_exit_proof, "actual_ui_projection_verified": _warehouse_ui_projection_verified, "actual_ui_final_same_tick_proof": _warehouse_ui_final_proof, "actual_visible_warehouse_label_verified": _warehouse_visible_label_verified, "actual_visible_warehouse_label_at_final_still": _warehouse_visible_label_proof, "actual_fresh_economy_reset_verified": _warehouse_fresh_verified, "actual_fresh_warehouse_genesis": _warehouse_fresh_genesis, "actual_old_core_instance_id": _goods_reset_proof.get("old_core_instance_id"), "actual_fresh_core_instance_id": _goods_reset_proof.get("fresh_core_instance_id"), "same_chapter_saved_goal_preserved": _goods_reset_proof.get("actual_saved_progress_preserved", false), "small_actual_viewport_stills": _chapter_stills, "maximum_batches": WAREHOUSE_BATCH_CAP, "maximum_wall_seconds": 600, "observation_world_tick_target": WAREHOUSE_OBSERVATION_TICKS, "no_passive_empty_batch_retry": true, "fixture_resources": 0, "authority_state_writes": 0, "direct_gameplay_commands": 0, "os_input_count": 0, "video_count": 0, "human_fun_proven": false, "production_green": false, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "failures": _failures, "limits": ["PASS proves basic natural transfer and original paid goal; pressure coverage is its own explicit flag", "same-run stock accounting is no counterfactual no-warehouse run", "canonical capacity bound does not imply natural capacity saturation", "warehouse delayed-sale comparison remains component evidence, not a claimed natural comparison", "standard legacy, goal, prices, saved progress and candidate parameters are unchanged"]}
	var encoded := JSON.stringify(_json_safe(report)) + "\n"
	var path := _capture_root.path_join("warehouse-natural-report.json")
	if encoded.to_utf8_buffer().size() >= WAREHOUSE_REPORT_CAP or FileAccess.file_exists(path):
		_goods_fail("warehouse natural report exceeds strict 32 KiB bound or would overwrite evidence")
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_goods_fail("warehouse natural report cannot be written to its guarded E evidence directory")
		return
	file.store_string(encoded)
	file.close()
	_warehouse_report_written = true
	print("V076_NATURAL_SECOND_WAREHOUSE_RESUME|status=%s|basic_buffer=%s|pressure_case=%s|extra_claims=%d|observed_transfers=%d|fresh_reset=%s|bytes=%d|root=%s|human_fun_proven=false" % [status, str(_warehouse_basic_verified), str(_warehouse_pressure_covered), _extra_claims.size(), _warehouse_seen_transfers.size(), str(_warehouse_fresh_verified), encoded.to_utf8_buffer().size(), _capture_root])


func _finish() -> void:
	if _finished:
		return
	if not (_goods_verified and _failures.is_empty() and _chapter_status == "PASS"):
		_warehouse_write_report("FAIL" if not _failures.is_empty() else "INCOMPLETE")
	await super._finish()


var _warehouse_ui_blocker_captured: bool = false


func _goods_fail(message: String) -> bool:
	if not _warehouse_ui_blocker_captured and not _capture_root.is_empty():
		_warehouse_ui_blocker_captured = true
		var pause: Control = _screen.find_child("PauseButton", true, false) as Control if is_instance_valid(_screen) else null
		var screen_snapshot: Dictionary = _screen.get("_v075_snapshot") as Dictionary if is_instance_valid(_screen) else {}
		var screen_pacing: Dictionary = {} # Current interface has no screen pacing member; Flow below is authoritative.
		var flow_snapshot: Dictionary = _flow.call("local_snapshot") as Dictionary if is_instance_valid(_flow) else {}
		var flow_pacing: Dictionary = _flow.call("pacing_snapshot") as Dictionary if is_instance_valid(_flow) else {}
		var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary if is_instance_valid(_flow) else {}
		var hovered: Control = root.gui_get_hovered_control()
		var traces: Array = _input_trace.slice(maxi(0, _input_trace.size() - 3))
		var still_path: String = _capture_root.path_join("warehouse-ui-blocker.png")
		var still: Dictionary = {"path": still_path, "count": 0, "error": ERR_UNAVAILABLE, "sampling": "single synchronous actual viewport image at the first real failure; outside performance measurement; no input or gameplay mutation"}
		if not FileAccess.file_exists(still_path):
			var texture: ViewportTexture = root.get_texture()
			var image: Image = texture.get_image() if texture != null else null
			if image != null and not image.is_empty():
				still["error"] = image.save_png(still_path)
				still["count"] = 1 if int(still.error) == OK else 0
				still["width"] = image.get_width()
				still["height"] = image.get_height()
		var report: Dictionary = {"schema": "V076WarehouseFirstUIBlockerV1", "failure_message": message, "wall_msec": Time.get_ticks_msec() - _started_msec, "batch": _loop_batch(), "actual_screen_phase": screen_snapshot.get("phase"), "actual_flow_snapshot_phase": flow_snapshot.get("phase"), "actual_flow_snapshot_batch": flow_snapshot.get("batch_id"), "actual_owner_phase": _runtime.call("phase") if is_instance_valid(_runtime) else "unavailable", "actual_owner_world_tick": _runtime.get("_v076_commodity_world_tick") if is_instance_valid(_runtime) else -1, "actual_screen_pacing": screen_pacing, "actual_flow_pacing": flow_pacing, "actual_flow_publication": publication, "actual_PauseButton": _goods_control_diagnostic(pause), "actual_root_hovered_control": _goods_control_diagnostic(hovered), "actual_root_window_size": root.size, "actual_root_visible_rect": root.get_visible_rect(), "last_three_full_input_trace": _json_safe(traces), "first_failure_viewport_still": still, "source": "real inherited _goods_fail; read-only diagnostics preserve original failure", "driver_forced_refresh": false, "driver_added_input": false, "report_cap_bytes": 16384}
		var encoded: String = JSON.stringify(_json_safe(report)) + "\n"
		if encoded.to_utf8_buffer().size() > 16384:
			# Retain all three complete safe traces losslessly if a purchase proof
			# makes the ordinary JSON exceed the fixed small-report cap.
			var trace_json: String = JSON.stringify(_json_safe(traces))
			report["last_three_full_input_trace"] = {"encoding": "zstd_base64_utf8_json", "uncompressed_utf8_bytes": trace_json.to_utf8_buffer().size(), "payload": Marshalls.raw_to_base64(trace_json.to_utf8_buffer().compress(FileAccess.COMPRESSION_ZSTD)), "trace_count": traces.size()}
			encoded = JSON.stringify(_json_safe(report)) + "\n"
		var path: String = _capture_root.path_join("warehouse-ui-blocker.json")
		var written: bool = false
		if encoded.to_utf8_buffer().size() <= 16384 and not FileAccess.file_exists(path):
			var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_string(encoded)
				file.close()
				written = true
		print("V076_WAREHOUSE_UI_BLOCKER|written=%s|bytes=%d|still=%d|root=%s" % [str(written), encoded.to_utf8_buffer().size(), int(still.count), _capture_root])
	return super._goods_fail(message)


