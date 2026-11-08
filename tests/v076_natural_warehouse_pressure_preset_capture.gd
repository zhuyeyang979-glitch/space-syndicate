extends "res://tests/v076_natural_second_chapter_commodity_chain_capture.gd"

# Root is the only MCP writer and engine runner. Real Main/pointer operations
# and read-only own Native receipts only. E-only prepared source is not PASS.
const PressurePreset := preload("res://scripts/v076/chapter/v076_chapter_warehouse_pressure_preset.gd")
var _pressure_with_warehouse := true
var _pressure_start: Dictionary = {}
var _pressure_warehouse_id := ""
var _pressure_cash_before_purchase: Variant = null
var _pressure_samples: Array[Dictionary] = []
var _pressure_surplus: Dictionary = {}
var _pressure_delayed: Dictionary = {}
var _pressure_native_consumes: Array[Dictionary] = []


func _run() -> void:
	var warehouse_argument := _loop_argument("--pressure-warehouse", "true")
	if warehouse_argument not in ["true", "false"]:
		_fail("pressure-warehouse must be true or false")
		await _finish()
		return
	_pressure_with_warehouse = warehouse_argument == "true"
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
	if not await _chapter_start_selected() or not await _pressure_drive():
		await _finish()
		return
	if not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_baseline_progress, "independent pressure practice never awards a chapter completion or rewrites saved progress"):
		await _finish()
		return
	var abort := _chapter_coordinator.call("abort_button") as Button
	if abort == null or not await _loop_click(abort, "pressure_normal_EndPractice"):
		_goods_fail("practice EndPractice normal pointer unavailable")
		await _finish()
		return
	await _frames(3)
	var chapters := _chapter_coordinator.call("get_result_button", "chapters") as Button
	if chapters == null or not await _chapter_click_result(chapters, "pressure_normal_exit_to_chapters"):
		_goods_fail("practice exit confirmation normal chapters pointer unavailable")
		await _finish()
		return
	await _frames(12)
	_application = current_scene
	if not _chapter_bind_main() or not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_baseline_progress, "fresh actual Main preserves the exact pre-practice saved progress"):
		await _finish()
		return
	_chapter_status = "PASS"
	await _finish()


func _chapter_start_selected() -> bool:
	if not await _goods_reveal_second_start_with_wheel():
		return false
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var start := selector.call("get_chapter_variant_start_button", SECOND_ID, PressurePreset.VARIANT_ID) as Button
	# Reveal the actual variant with native wheel input if its row is clipped.
	for unused in range(12):
		if start != null and _loop_control_live(start):
			break
		var scroll := selector.find_child("ChapterScroll", true, false) as ScrollContainer
		if start == null or scroll == null:
			return _goods_fail("actual warehouse practice variant button is missing")
		var point := scroll.get_global_rect().get_center()
		_push_mouse_motion(point, Vector2.ZERO)
		await process_frame
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_DOWN
		event.position = point
		event.global_position = point
		event.pressed = true
		Input.parse_input_event(event)
		await process_frame
		event.pressed = false
		Input.parse_input_event(event)
		await _frames(2)
		_input_trace.append({"purpose": "pressure_variant_actual_wheel_reveal", "route": "normal_Input.parse_input_event_wheel_not_OS", "wheel_pressed": 1, "wheel_released": 1, "ok": _loop_control_live(start)})
	var receipt_start := _loop_receipts.size()
	if start == null or not await _loop_click(start, "pressure_actual_variant_start") or not await _loop_wait_receipt(receipt_start, "new_game.start"):
		return _goods_fail("normal practice preset pointer did not receive actual new_game.start receipt")
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline and _loop_phase() != "submission":
		await process_frame
	var coach := _visible_button("CoachSkipAll")
	if coach != null and not await _loop_click(coach, "pressure_optional_coach_skip"):
		return false
	if not await _loop_set_speed("PauseButton", 0):
		return false
	var assets := _chapter_local_assets()
	_pressure_start = {"actual_start_receipts": _loop_receipts.slice(receipt_start), "actual_snapshot_variant": _chapter_snapshot().get("active_variant_id", ""), "actual_main_instance_id": _application.get_instance_id(), "actual_assets": assets, "actual_empty_facilities": _loop_owned_facilities().is_empty()}
	_goods_product = PressurePreset.PRODUCT_ID
	_goods_color = PressurePreset.PRIMARY_COLOR
	_second_color = _goods_color
	return _chapter_expect(_loop_phase() == "submission" and _chapter_snapshot().get("active_variant_id") == PressurePreset.VARIANT_ID and int(assets.get("sum", -1)) == 0 and _loop_owned_facilities().is_empty(), "normal fixed-seed variant enters an actual zero-asset empty-facility new game")


func _goods_goal_pending() -> bool:
	return _chapter_expect(str(_chapter_snapshot().get("status", "")) == "playing" and (_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_baseline_progress and _loop_phase() != "settled", "pressure practice remains live with original progress unchanged")


func _loop_choose_facility(options: Array[Dictionary]) -> Dictionary:
	if options.is_empty() or str(options[0].get("industry_id", "")) != _goods_color:
		return super._loop_choose_facility(options)
	var filtered: Array[Dictionary] = []
	for option in options:
		if str(option.get("facility_action_mode", "")) == "BUILD_NEW" and (_goods_region.is_empty() or option.get("target_region_id") == _goods_region):
			filtered.append(option)
	return super._loop_choose_facility(filtered)


func _pressure_counts(view: Dictionary) -> Dictionary:
	var counts := {"production": 0, "demand": 0}
	for row in view.get("installations", []) as Array:
		if row.get("product_id") == _goods_product and row.get("status") == "active":
			counts[str(row.get("mode"))] = int(counts.get(str(row.get("mode")), 0)) + 1
	return counts


func _pressure_view() -> Dictionary:
	return _goods_private(str(_runtime.call("local_player_id")))


func _pressure_buy_warehouse() -> bool:
	if not await _pressure_wait_published():
		return false
	var rail := _screen.find_child("TrackRail", true, false) as Control
	var chosen: Control
	var source: Dictionary = {}
	for child in (rail.get_children() if rail != null else []):
		if not child is Control or not child.has_method("payload"):
			continue
		var payload := child.call("payload") as Dictionary
		if payload.get("claimable") == true and payload.get("card_definition_id", payload.get("definition_id")) == "facility.warehouse." + _goods_color + ".rank_1" and _loop_control_live(child as Control):
			chosen = child as Control
			source = payload.duplicate(true)
			break
	if chosen == null:
		return _goods_fail("fixed-seed actual own visible rank-one warehouse unavailable; no supply fallback")
	var ids: Array[String] = []
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for card in facts.get("discard", []) as Array:
		ids.append(str((card as Dictionary).get("instance_id", "")))
	source["_loop_destination_ids_before"] = ids
	var start := _loop_receipts.size()
	_pressure_cash_before_purchase = _goods_cash_remaining(str(_runtime.call("local_player_id")))
	if not await _loop_click(chosen, "human_track_purchase_pressure_paid_warehouse", false, "", {}, source, start) or not await _loop_wait_receipt(start, "track.acquire"):
		return false
	var proof := _loop_purchase_commit_evidence(source, start)
	var acquired := proof.get("actual_new_destination_instance_ids", []) as Array
	if not _chapter_expect(bool(proof.get("verified", false)) and proof.get("destination_zone") == "personal_discard" and acquired.size() == 1, "normal paid warehouse enters the real discard as exactly one fresh Native instance"):
		return false
	_second_card_id = str(acquired[0])
	_second_purchase = {"batch": _loop_batch(), "source": source, "source_transition_evidence": proof, "actual_receipts": _loop_receipts.slice(start), "cash_before": _pressure_cash_before_purchase, "cash_after": _goods_cash_remaining(str(_runtime.call("local_player_id")))}
	return true


func _pressure_drive() -> bool:
	_goods_core_instance = _goods_core().get_instance_id()
	_goods_session = str(_runtime.get("_v076_commodity_session"))
	for unused in range(5):
		if not await _goods_claim_visible():
			return _goods_fail("fixed-seed opening cannot naturally claim all five independent same-SKU sources")
	if not _chapter_expect(_goods_claims.size() == 5 and _goods_owned_cards().size() == 5, "five actual own offers fill the original Native five-slot commodity inventory"):
		return false
	if _pressure_with_warehouse and not await _pressure_buy_warehouse():
		return false
	# Clear ordinary Starter cards through normal facility play until the two
	# same-colour Starter capabilities exist. Nothing is prebuilt or granted.
	for unused_batch in range(12):
		if not await _loop_wait_for_submission() or not await _loop_set_speed("PauseButton", 0):
			return false
		var can_produce := false
		var can_demand := false
		for option in (_screen.get("_v075_snapshot") as Dictionary).get("commodity_install_actions", []) as Array:
			if option.get("commodity_id") == _goods_product and option.get("target_region_id") == _goods_region:
				can_produce = can_produce or option.get("commodity_mode") == "production"
				can_demand = can_demand or option.get("commodity_mode") == "demand"
		if can_produce and can_demand:
			if not await _goods_install_visible("production") or not await _goods_install_visible("production") or not await _goods_install_visible("demand"):
				return _goods_fail("actual same-facility options cannot queue two supply/one demand")
			if not await _goods_lock_and_resolve("pressure_2P1D_install", false):
				return false
			break
		var before := _loop_plays.size()
		for unused_play in range(5):
			if not await _pressure_wait_published():
				return false
			var accepted_before := _loop_plays.size()
			if not await _goods_try_preparation_play(_loop_batch()):
				break
			# _loop_try_play reports an attempted interaction as true, including
			# a cancelled stale/unaffordable target. Never invent a played card.
			if _loop_plays.size() == accepted_before:
				continue
			var play := _loop_plays.back() as Dictionary
			if _goods_region.is_empty() and play.get("actual_primary_color") == _goods_color:
				_goods_region = str((play.get("target", {}) as Dictionary).get("target_region_id", ""))
		if not _chapter_expect(_loop_plays.size() > before, "bounded Starter preparation contains actual legal played cards") or not await _goods_lock_and_resolve("pressure_starter_capabilities", false):
			return false
	if not _chapter_expect(_pressure_counts(_pressure_view()) == {"production": 2, "demand": 1}, "two independent Native supply installs and one demand install are committed on actual same-colour Starter facilities"):
		return false
	if not await _loop_wait_for_submission() or not await _loop_set_speed("Speed4xButton", 4):
		return false
	var sale_deadline := mini(_deadline_msec, Time.get_ticks_msec() + 10000)
	while Time.get_ticks_msec() < sale_deadline and int((_pressure_view().get("completed_gdp_milli", {}) as Dictionary).get(_goods_color, 0)) < GoodsAsset.DEFAULT_GDP_MILLI_PER_ASSET:
		await process_frame
	if not await _loop_set_speed("PauseButton", 0):
		return false
	# Both routes earn the asset by actual sale. The warehouse route later
	# consumes it; the no-warehouse route retains cash/asset opportunity value.
	await _goods_try_preparation_play(_loop_batch())
	if not await _goods_lock_and_resolve("pressure_real_sale_asset_refresh", true):
		return false
	if _pressure_with_warehouse:
		_goods_running = false
		for unused_batch in range(12):
			if not await _loop_wait_for_submission() or not await _loop_set_speed("PauseButton", 0):
				return false
			_second_observe_draw()
			var before := _loop_plays.size()
			for unused_play in range(5):
				if not await _pressure_wait_published():
					return false
				if not await _loop_try_play(_loop_batch()):
					break
			if not _chapter_expect(_loop_plays.size() > before, "warehouse draw preparation uses actual ordinary played cards") or not await _goods_lock_and_resolve("pressure_paid_warehouse_draw_build", false):
				return false
			for fact in _pressure_view().get("warehouse_buffers", []) as Array:
				if fact.get("industry_id") == _goods_color and fact.get("region_id") == _goods_region:
					_pressure_warehouse_id = str(fact.get("facility_id"))
			if not _pressure_warehouse_id.is_empty():
				break
		if not _chapter_expect(not _pressure_warehouse_id.is_empty() and _second_draw_batch > int(_second_purchase.get("batch", 0)) and not _second_paid_changes.is_empty(), "actual purchased discard card draws later, pays one existing asset and commits a same-region warehouse"):
			return false
	if not await _loop_wait_for_submission() or not await _loop_set_speed("PauseButton", 0):
		return false
	if not await _pressure_observe("surplus_buffer", 500):
		return false
	await _chapter_capture_still("pressure_surplus_buffer")
	if not await _goods_install_visible("demand") or not await _goods_install_visible("demand") or not await _goods_lock_and_resolve("pressure_late_two_demands", false):
		return false
	if not _chapter_expect(_pressure_counts(_pressure_view()) == {"production": 2, "demand": 3}, "two initially held independent product cards normally install into real market demand after the surplus interval") or not await _loop_wait_for_submission() or not await _loop_set_speed("PauseButton", 0):
		return false
	if not await _pressure_observe("delayed_sale", 500) or not _pressure_verify_native_consumes():
		return false
	await _chapter_capture_still("pressure_delayed_sale")
	return true


func _pressure_verify_native_consumes() -> bool:
	var native := ((_runtime.get("_dbg_by_player") as Dictionary).get(str(_runtime.call("local_player_id"))) as Object).call("core_authority_snapshot") as Dictionary
	var history := (native.get("state", {}) as Dictionary).get("commodity_install_history", []) as Array
	for claim in _goods_claims:
		var card_id := str((claim.get("owned_card", {}) as Dictionary).get("instance_id"))
		var found := 0
		for row in history:
			if (row.get("expected_card", {}) as Dictionary).get("instance_id") == card_id and (row.get("transition", {}) as Dictionary).get("remove") == true:
				found += 1
				_pressure_native_consumes.append((row as Dictionary).duplicate(true))
		if not _chapter_expect(found == 1, "each of the five independently acquired Native cards consumes exactly once through real installation"):
			return false
	return _chapter_expect(_goods_owned_cards().is_empty(), "all five real source cards are consumed without copied or fixture identities")


func _pressure_sample(stage: String) -> Dictionary:
	var view := _pressure_view()
	var config := _goods_core().get("_config") as Object
	var actual_definition := config.call("definition_for", _goods_product, 1) as Dictionary
	var state := _goods_core().get("_state") as Object
	var facility_facts := state.get("facilities") as Dictionary
	var actual_factory_facts: Array = []
	for fact in facility_facts.values():
		if fact.get("owner_id") == str(_runtime.call("local_player_id")) and fact.get("industry_id") == _goods_color and fact.get("region_id") == _goods_region:
			actual_factory_facts.append((fact as Dictionary).duplicate(true))
	var stocks: Array[Dictionary] = []
	var totals := {"produced": 0, "sold": 0, "destroyed": 0, "received": 0, "transferred": 0, "warehouse_available": 0, "factory_available": 0, "warehouse_sold": 0}
	for stock in view.get("stocks", []) as Array:
		if stock.get("product_id") != _goods_product:
			continue
		stocks.append((stock as Dictionary).duplicate(true))
		for key in ["produced", "sold", "destroyed", "received", "transferred"]:
			totals[key] = int(totals[key]) + int(stock.get(key + "_quanta", 0))
		var ware: bool = stock.get("facility_id") == _pressure_warehouse_id and not _pressure_warehouse_id.is_empty()
		totals["warehouse_available" if ware else "factory_available"] += int(stock.get("available_quanta", 0))
		if ware:
			totals.warehouse_sold += int(stock.get("sold_quanta", 0))
		_chapter_expect(int(stock.get("produced_quanta", 0)) + int(stock.get("received_quanta", 0)) == int(stock.get("available_quanta", 0)) + int(stock.get("sold_quanta", 0)) + int(stock.get("destroyed_quanta", 0)) + int(stock.get("transferred_quanta", 0)), "actual per-stock physical conservation including internal warehouse transfers")
	var native_facilities: Array = []
	for fact in _runtime.get("_facility_slots") as Array:
		if fact.get("owner_id") == str(_runtime.call("local_player_id")) and fact.get("industry_id") == _goods_color and fact.get("region_id") == _goods_region:
			var limited: Dictionary = {}
			for field in ["facility_id", "facility_type", "rank", "industry_id", "region_id", "occupancy", "capacity", "ingress_throughput", "egress_throughput", "base_ingress_throughput", "base_egress_throughput", "solar_efficiency_state"]:
				if fact.has(field):
					limited[field] = fact[field]
			native_facilities.append(limited)
	var sale_samples: Array = []
	for sale in view.get("sale_receipts", []) as Array:
		if sale.get("product_id") == _goods_product and sale.get("source_facility_id") == _pressure_warehouse_id and sale_samples.size() < 4:
			sale_samples.append((sale as Dictionary).duplicate(true))
	return {"stage": stage, "world_tick": view.get("world_tick"), "batch": _loop_batch(), "counts": _pressure_counts(view), "totals": totals, "stocks": stocks, "facilities": native_facilities, "actual_product_definition": actual_definition, "actual_owned_facility_facts": actual_factory_facts, "warehouse_facts": view.get("warehouse_buffers", []), "warehouse_rates": view.get("warehouse_rates", []), "actual_warehouse_sale_samples": sale_samples, "seller_gdp_milli": (view.get("gdp_totals_milli", {}) as Dictionary).get(_goods_color, 0), "cash": _goods_cash_remaining(str(_runtime.call("local_player_id"))), "assets": _chapter_local_assets()}


func _pressure_observe(stage: String, requested_ticks: int) -> bool:
	var start := _pressure_sample(stage + "_start")
	_pressure_samples.append(start)
	var start_tick := int(start.get("world_tick", -1))
	if not await _loop_set_speed("Speed4xButton", 4):
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	var sample_after := start_tick + 100
	while Time.get_ticks_msec() < deadline:
		if _loop_phase() != "submission":
			return _goods_fail("pressure observation left normal submission before requested world interval")
		if _pressure_counts(_pressure_view()) != start.get("counts"):
			return _goods_fail("actual supply/demand capability changed during the pressure observation")
		var tick := int(_pressure_view().get("world_tick", -1))
		if tick >= sample_after:
			_pressure_samples.append(_pressure_sample(stage + "_actual_tick"))
			sample_after = tick + 100
		if tick - start_tick >= requested_ticks:
			break
		if float((_screen.get("_v075_snapshot") as Dictionary).get("submission_seconds_remaining", 0.0)) <= 2.0:
			return _goods_fail("bounded pressure interval cannot fit the original submission; no timer override")
		await process_frame
	if not await _loop_set_speed("PauseButton", 0):
		return false
	var ending := _pressure_sample(stage + "_end")
	_pressure_samples.append(ending)
	if not _chapter_expect(int(ending.get("world_tick", -1)) - start_tick >= requested_ticks, "actual world ticks complete the declared observation interval"):
		return false
	var sold_delta := int((ending.totals as Dictionary).get("sold", 0)) - int((start.totals as Dictionary).get("sold", 0))
	var gdp_delta := int(ending.get("seller_gdp_milli", 0)) - int(start.get("seller_gdp_milli", 0))
	if not _chapter_expect(gdp_delta == sold_delta, "actual seller GDP equals physical sales under unchanged one-to-one product conversion; warehouse transfer earns no GDP"):
		return false
	if stage == "surplus_buffer":
		_pressure_surplus = {"start": start, "end": ending, "requested_ticks": requested_ticks, "actual_ticks": int(ending.world_tick) - start_tick}
		if _pressure_with_warehouse:
			return _chapter_expect(int((ending.totals as Dictionary).get("warehouse_available", 0)) > 1000 and int((ending.totals as Dictionary).get("received", 0)) > int((start.totals as Dictionary).get("received", 0)), "real surplus enters the native warehouse at unchanged canonical rates")
		return _chapter_expect(int((ending.totals as Dictionary).get("factory_available", 0)) >= 19900, "no-warehouse actual factory approaches its unchanged twenty-unit capacity")
	_pressure_delayed = {"start": start, "end": ending, "requested_ticks": requested_ticks, "actual_ticks": int(ending.world_tick) - start_tick}
	if _pressure_with_warehouse:
		return _chapter_expect(int((ending.totals as Dictionary).get("warehouse_sold", 0)) > int((start.totals as Dictionary).get("warehouse_sold", 0)) and not (ending.get("actual_warehouse_sale_samples", []) as Array).is_empty(), "delayed real market demand first draws factory stock then sells saved warehouse stock through actual SaleReceipt")
	return true


func _pressure_report_fields(source: Dictionary, keys: Array) -> Dictionary:
	var result: Dictionary = {}
	for key in keys:
		if source.has(key):
			result[str(key)] = source[key]
	return result


func _pressure_report_receipts(rows: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row in rows:
		if row is Dictionary:
			result.append(_pressure_report_fields(row as Dictionary, ["schema", "intent_id", "intent_kind", "accepted", "reason_code", "ruleset_id", "match_id", "active_match_id", "chapter_id", "variant_id", "configuration_fingerprint", "chapter_start_fingerprint", "card_kind", "card_instance_id", "destination_zone", "batch_id", "receipt_id", "source_receipt_id", "source_receipt_fingerprint", "owner_player_id", "current_player_authorized", "command_id", "action_id"]))
	return result


func _pressure_report_acquisition(row: Dictionary) -> Dictionary:
	var result: Dictionary = _pressure_report_fields(row, ["batch", "cash_before", "cash_after"])
	result["source"] = _pressure_report_fields(row.get("source", {}) as Dictionary, ["instance_id", "card_definition_id", "definition_id", "card_kind", "level", "primary_color", "local_slot_index", "track_revision", "claimable", "claimability_state", "claimable_from_scroll_sequence", "_loop_destination_ids_before"])
	var proof: Dictionary = _pressure_report_fields(row.get("source_transition_evidence", {}) as Dictionary, ["verified", "expected_source_instance_id", "expected_definition_id", "expected_local_slot_index", "source_absent", "source_slot_empty", "destination_zone", "destination_new_identity_matches", "actual_new_destination_instance_ids", "destination_ids_before", "new_destination_count", "track_revision_before", "track_revision_after", "track_revision_advanced", "receipt_identity_fields_were_not_invented"])
	var accepted: Array[Dictionary] = _pressure_report_receipts([(row.get("source_transition_evidence", {}) as Dictionary).get("actual_accepted_receipt", {})])
	if not accepted.is_empty():
		proof["actual_accepted_receipt"] = accepted[0]
	result["source_transition_evidence"] = proof
	result["actual_receipts"] = _pressure_report_receipts(row.get("actual_receipts", []) as Array)
	if row.has("owned_card"):
		result["owned_card"] = _pressure_report_fields(row["owned_card"] as Dictionary, ["instance_id", "commodity_id", "card_definition_id", "definition_id", "product_id", "primary_color", "level", "industry_id", "authority_zone", "locked", "legality_state", "available_from_batch_id", "source_receipt_id", "source_track_instance_id"])
	return result


func _pressure_report_trace() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row in _input_trace:
		if row is Dictionary:
			result.append(_pressure_report_fields(row as Dictionary, ["purpose", "path", "node_path", "window_path", "route", "mouse_down", "mouse_up", "mouse_release_dispatched", "pressed", "button_down", "button_up", "live_hover_and_lease_before_down", "live_hover_and_lease_before_up", "live_hover_before_down", "live_hover_before_up", "retired_purchase_verified", "production_root_routed_release", "option_popup_routed_release", "option_popup_visible_after_down", "option_popup_visible_after_up", "wheel_pressed", "wheel_released", "ok", "wall_msec", "separate_frame_motion_press_release", "source", "drop", "position", "root_position", "actual_window_input_events"]))
	return result


func _pressure_report_lifecycle() -> Array[Dictionary]:
	var wanted: Dictionary = {}
	if not _second_card_id.is_empty():
		wanted[_second_card_id] = true
	for claim in _goods_claims:
		wanted[str((claim.get("owned_card", {}) as Dictionary).get("instance_id", ""))] = true
	var result: Array[Dictionary] = []
	for row in _second_lifecycle:
		if wanted.has(str(row.get("card_instance_id", ""))):
			# These rows were already recorded from real authorized Native events.
			result.append((row as Dictionary).duplicate(true))
	return result


func _pressure_report_section_bytes(report: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in report:
		result[str(key)] = JSON.stringify(_json_safe(report[key])).to_utf8_buffer().size()
	return result


func _pressure_report_bounded_failures() -> Array[String]:
	var result: Array[String] = []
	for failure in _failures:
		if result.size() < 8:
			result.append(str(failure).left(512))
	return result


func _pressure_bounded_report(raw: Dictionary) -> Dictionary:
	var report: Dictionary = raw.duplicate(false)
	var claims: Array[Dictionary] = []
	for claim in _goods_claims:
		claims.append(_pressure_report_acquisition(claim))
	report["actual_free_claims"] = claims
	var queues: Array[Dictionary] = []
	for queue in _goods_queues:
		var row: Dictionary = _pressure_report_fields(queue, ["batch", "mode", "card_instance_id", "product_id", "expected_ui_binding"])
		row["actual_receipts"] = _pressure_report_receipts(queue.get("actual_receipts", []) as Array)
		queues.append(row)
	report["actual_install_queues"] = queues
	report["actual_native_consumes"] = _pressure_native_consumes
	report["actual_commodity_session"] = _goods_session
	report["actual_purchase"] = _pressure_report_acquisition(_second_purchase) if not _second_purchase.is_empty() else {}
	var start: Dictionary = _pressure_start.duplicate(true)
	start["actual_start_receipts"] = _pressure_report_receipts(start.get("actual_start_receipts", []) as Array)
	report["actual_start"] = start
	var paid: Dictionary = _second_paid_changes.duplicate(true)
	if paid.has("actual_before_confirm"):
		var before: Dictionary = paid["actual_before_confirm"] as Dictionary
		var facilities: Array[Dictionary] = []
		for facility in before.get("owned_facilities", []) as Array:
			facilities.append(_pressure_report_fields(facility as Dictionary, ["facility_id", "facility_type", "industry_id", "region_id", "rank", "owner_public_id", "owner_player_id", "owner_id", "occupancy", "capacity", "ingress_throughput", "egress_throughput"]))
		before["owned_facilities"] = facilities
	report["actual_paid_changes"] = paid
	report["actual_pointer_input_receipts"] = _pressure_report_receipts(_loop_receipts)
	report["actual_pointer_trace"] = _pressure_report_trace()
	report["actual_native_lifecycle"] = _pressure_report_lifecycle()
	var samples: Array[Dictionary] = []
	for sample in _pressure_samples:
		# Interval start/end remain complete in their original interval sections.
		# Retain intermediate actual rows once, with a fixed diagnostic row bound.
		if str(sample.get("stage", "")).ends_with("_actual_tick") and samples.size() < 8:
			samples.append(sample)
	report["actual_samples"] = samples
	report["report_budget"] = {
		"maximum_bytes": MAX_REPORT_BYTES,
		"raw_section_bytes": _pressure_report_section_bytes(raw),
		"retained_section_bytes": _pressure_report_section_bytes(report),
		"raw_pointer_input_receipt_count": _loop_receipts.size(),
		"retained_pointer_input_receipt_count": (report["actual_pointer_input_receipts"] as Array).size(),
		"raw_pointer_trace_count": _input_trace.size(),
		"retained_pointer_trace_count": (report["actual_pointer_trace"] as Array).size(),
		"raw_native_lifecycle_count": _second_lifecycle.size(),
		"retained_native_lifecycle_count": (report["actual_native_lifecycle"] as Array).size(),
		"raw_pressure_sample_count": _pressure_samples.size(),
		"retained_intermediate_sample_count": samples.size(),
		"interval_start_end_preserved_complete": true,
		"compression_policy": "actual identity/status/fee/input fields only; omit repeated GUI diagnostics and unrelated Starter draws; preserve original interval endpoints and all five Native consume rows",
	}
	return report

func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var raw_report: Dictionary = {"schema": "V076NaturalWarehousePressurePresetCaptureV1", "status": _chapter_status, "warehouse_choice": _pressure_with_warehouse, "evidence_class": "PRODUCTION_MAIN_CHAPTER2_FIXED_SEED_OPTIONAL_WAREHOUSE_NORMAL_POINTER", "main_scene": MAIN_SCENE, "variant_id": PressurePreset.VARIANT_ID, "seed": PressurePreset.SEED, "map_seed": PressurePreset.MAP_SEED, "product_id": _goods_product, "region_id": _goods_region, "requested_counts": {"supply": 2, "early_demand": 1, "late_demand_total": 3}, "actual_start": _pressure_start, "actual_free_claims": _goods_claims, "actual_install_queues": _goods_queues, "actual_purchase": _second_purchase, "actual_draw_batch": _second_draw_batch, "actual_paid_changes": _second_paid_changes, "actual_sale_asset_refresh": _goods_refresh_proof, "actual_surplus_interval": _pressure_surplus, "actual_delayed_sale_interval": _pressure_delayed, "actual_samples": _pressure_samples, "actual_pointer_input_receipts": _loop_receipts, "actual_pointer_trace": _input_trace, "actual_native_lifecycle": _second_lifecycle, "actual_progress_preserved": (_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_baseline_progress, "fixture_cards": 0, "fixture_assets": 0, "runtime_authority_writes": 0, "direct_gameplay_commands": 0, "os_input_count": 0, "small_actual_viewport_stills": _chapter_stills, "checks": _chapter_checks, "passed": _chapter_passed_checks, "failures": _failures, "limitations": ["one route is not a counterfactual comparison; root must compare separate same-preset route reports", "cash, one asset, one action slot and altered draw timing are warehouse opportunity costs", "factory capacity-blocked output is foregone production, not destroyed stock or GDP", "requested vs actual effective-tick intervals and Native sunlight facts must be matched before an incremental-benefit claim", "automation does not prove human fun or production readiness"]}
	var report: Dictionary = _pressure_bounded_report(raw_report)
	var encoded: String = JSON.stringify(_json_safe(report)) + "\n"
	var compact_bytes: int = encoded.to_utf8_buffer().size()
	if compact_bytes > MAX_REPORT_BYTES:
		_failures.append("bounded pressure report exceeds inherited 192KiB limit after field projection")
		_chapter_status = "FAIL"
		# Always persist a small explicit FAIL manifest with measured section sizes.
		report = {"schema": "V076NaturalWarehousePressurePresetCaptureV1", "status": "FAIL", "warehouse_choice": _pressure_with_warehouse, "variant_id": PressurePreset.VARIANT_ID, "seed": PressurePreset.SEED, "map_seed": PressurePreset.MAP_SEED, "product_id": _goods_product, "region_id": _goods_region, "reason_code": "pressure_report_over_budget", "compact_report_bytes": compact_bytes, "report_budget": report.get("report_budget", {}), "actual_claim_count": _goods_claims.size(), "actual_queue_count": _goods_queues.size(), "checks": _chapter_checks, "passed": _chapter_passed_checks, "failure_count": _failures.size(), "failures": _pressure_report_bounded_failures(), "actual_progress_preserved": raw_report.get("actual_progress_preserved", false), "fixture_cards": 0, "fixture_assets": 0, "runtime_authority_writes": 0, "direct_gameplay_commands": 0, "os_input_count": 0, "limitations": ["complete route evidence could not fit the unchanged report cap; this FAIL manifest proves no route PASS"]}
		encoded = JSON.stringify(_json_safe(report)) + "\n"
	if not _capture_root.is_empty():
		var output := FileAccess.open(_capture_root.path_join("manifest.json"), FileAccess.WRITE)
		if output == null:
			_failures.append("actual pressure manifest FileAccess.open failed")
			_chapter_status = "FAIL"
		else:
			output.store_string(encoded)
			output.close()
	print("V076_NATURAL_WAREHOUSE_PRESSURE|status=%s|warehouse=%s|claims=%d|queues=%d|checks=%d|passed=%d|bytes=%d" % [_chapter_status, str(_pressure_with_warehouse), _goods_claims.size(), _goods_queues.size(), _chapter_checks, _chapter_passed_checks, encoded.to_utf8_buffer().size()])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)


func _goods_claim_visible() -> bool:
	if not await _pressure_wait_published():
		return false
	if _goods_claims.size() >= 5:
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


func _goods_install_visible(mode: String) -> bool:
	if not await _pressure_wait_published():
		return false
	var count_before := int(_pressure_counts(_pressure_view()).get(mode, 0))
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
	if not _chapter_expect(_goods_queue_size() == queue_before + 1 and int(_pressure_counts(_pressure_view()).get(mode, 0)) == count_before, "accepted confirmation only appends one pending action; it is not already installation success"):
		return false
	_goods_queues.append({"batch": _loop_batch(), "mode": mode, "card_instance_id": expected.card_instance_id, "product_id": _goods_product, "expected_ui_binding": expected, "actual_receipts": _loop_receipts.slice(start), "native_consumed": false})
	return true



func _pressure_wait_published() -> bool:
	# A real ready point needs both the authority tick consumer and its published
	# projection. Do not retry commands, force ticks, or refresh the GUI.
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	var last: Dictionary = {}
	while Time.get_ticks_msec() < deadline:
		var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
		var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
		var screen_pending := bool(_screen.get("_v076_publication_controls_pending"))
		last = {
			"consumer_pending": pending.get("consumer_pending") == true,
			"current_tick": int(pending.get("current_tick", -1)),
			"pending_nonce": str(pending.get("pending_nonce", "")),
			"buffered_input_count": int(pending.get("buffered_input_count", 0)),
			"publication_pending": publication.get("pending") == true,
			"screen_pending": screen_pending,
		}
		if not str(pending.get("fault_reason", "")).is_empty():
			return _goods_fail("actual pending tick fault before the next warehouse-practice choice")
		if not str(publication.get("fault_reason", "")).is_empty():
			return _goods_fail("actual publication fault before the next warehouse-practice choice")
		if not last.consumer_pending and int(last.buffered_input_count) == 0 and not last.publication_pending and not screen_pending:
			return true
		await process_frame
	return _goods_fail("bounded real ready wait expired before the next warehouse-practice choice: " + JSON.stringify(last))

func _goods_lock_and_resolve(purpose: String, require_income: bool) -> bool:
	if not await _pressure_wait_published():
		return false
	return await super._goods_lock_and_resolve(purpose, require_income)
