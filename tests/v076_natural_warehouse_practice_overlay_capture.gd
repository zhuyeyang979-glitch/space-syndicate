extends "res://tests/v076_natural_warehouse_pressure_preset_capture.gd"

## Test-only observer of the selected production Main practice overlay.
## All gameplay, input, costs, effective-tick budgets and exit remain inherited.
## Root must MCP-select/read back this driver before its first engine run.
const OVERLAY_REPORT_LIMIT := 65536
const OVERLAY_OBSERVATION_LIMIT := 24
const OVERLAY_STILL_STAGES := ["pressure_overlay_after_start", "pressure_surplus_buffer", "pressure_delayed_sale"]
var _overlay_observations: Array[Dictionary] = []
var _overlay_checkpoints: Dictionary = {}
var _overlay_report_saved := false


func _chapter_start_selected() -> bool:
	if not await super._chapter_start_selected():
		return false
	# The inherited start already pressed the real Pause button. Waiting for the
	# normal one-second presentation Timer neither refreshes nor changes authority.
	await _chapter_capture_still("pressure_overlay_after_start")
	return _failures.is_empty()


func _pressure_sample(stage: String) -> Dictionary:
	var actual: Dictionary = super._pressure_sample(stage)
	_overlay_record(stage, actual, false)
	return actual


func _overlay_control() -> Control:
	if not is_instance_valid(_chapter_coordinator):
		return null
	return _chapter_coordinator.find_child("WarehousePracticeReadOnlyOverlay", true, false) as Control


func _overlay_snapshot() -> Dictionary:
	var overlay := _overlay_control()
	if overlay == null or not overlay.has_method("readonly_practice_snapshot"):
		return {}
	var actual: Variant = overlay.call("readonly_practice_snapshot")
	return actual as Dictionary if actual is Dictionary else {}


func _overlay_effective_rect(control: Control) -> Rect2:
	if not is_instance_valid(control):
		return Rect2()
	var visible := control.get_global_rect().intersection(Rect2(Vector2.ZERO, Vector2(root.size)))
	var parent := control.get_parent()
	var depth := 0
	while parent != null and depth < 32:
		if parent is Control and (parent as Control).clip_contents:
			visible = visible.intersection((parent as Control).get_global_rect())
		parent = parent.get_parent()
		depth += 1
	return visible


func _overlay_goal_panel(overlay: Control) -> PanelContainer:
	var parent: Node = overlay.get_parent() if overlay != null else null
	for unused in range(8):
		if parent == null:
			break
		if parent is PanelContainer and parent.name == "ChapterGoal":
			return parent as PanelContainer
		parent = parent.get_parent()
	return null


func _overlay_goal_content(panel: PanelContainer) -> Rect2:
	if panel == null:
		return Rect2()
	var actual := panel.get_global_rect()
	var style := panel.get_theme_stylebox("panel")
	return actual.grow_individual(-style.get_content_margin(SIDE_LEFT), -style.get_content_margin(SIDE_TOP),
		-style.get_content_margin(SIDE_RIGHT), -style.get_content_margin(SIDE_BOTTOM))


func _overlay_rect(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {"present": false}
	var actual := control.get_global_rect()
	var viewport := Rect2(Vector2.ZERO, Vector2(root.size))
	var visible := actual.intersection(viewport)
	var effective := _overlay_effective_rect(control)
	return {"present": true, "path": str(control.get_path()),
		"visible_in_tree": control.is_visible_in_tree(),
		"rect": {"x": actual.position.x, "y": actual.position.y,
			"width": actual.size.x, "height": actual.size.y},
		"viewport_visible_rect": {"x": visible.position.x, "y": visible.position.y,
			"width": visible.size.x, "height": visible.size.y},
		"after_ancestor_clip_rect": {"x": effective.position.x, "y": effective.position.y,
			"width": effective.size.x, "height": effective.size.y},
		"fully_unclipped_by_ancestors": effective.encloses(actual),
		"fully_inside_viewport": viewport.encloses(actual),
		"mouse_filter": control.mouse_filter}


func _overlay_native_inventory_counts() -> Dictionary:
	# Read only this player's original Native inventory, independent of GUI DTO.
	var core: Object = _goods_core()
	var inventory: Object = core.get("_inventory") as Object if core != null else null
	if inventory == null:
		return {"available": false}
	var state: Object = inventory.get("_state") as Object
	if state == null:
		return {"available": false}
	var all_cards: Variant = state.get("cards")
	var actor: String = str(_runtime.call("local_player_id"))
	if not all_cards is Dictionary or not all_cards.has(actor) or not all_cards[actor] is Dictionary:
		return {"available": false}
	var cards: Dictionary = all_cards[actor]
	var held := 0
	var locked := 0
	for card in cards.values():
		if not card is Dictionary or card.get("owner_player_id") != actor:
			return {"available": false}
		if card.get("commodity_id") != _goods_product:
			continue
		if card.get("locked") == true:
			locked += 1
		else:
			held += 1
	return {"available": true, "held_product_cards": held, "locked_product_cards": locked}

func _overlay_matches_actual(current: Dictionary, actual: Dictionary) -> bool:
	if current.get("available") != true or current.get("world_tick") != actual.get("world_tick"):
		return false
	var native_inventory := _overlay_native_inventory_counts()
	if native_inventory.get("available") != true \
			or current.get("held_product_cards") != native_inventory.get("held_product_cards") \
			or current.get("locked_product_cards") != native_inventory.get("locked_product_cards"):
		return false
	var totals: Dictionary = actual.get("totals", {}) as Dictionary
	var counts: Dictionary = actual.get("counts", {}) as Dictionary
	for pair in [
		["factory_stock_units", float(totals.get("factory_available", -1)) / 1000.0],
		["warehouse_stock_units", float(totals.get("warehouse_available", -1)) / 1000.0],
		["warehouse_sold_units", float(totals.get("warehouse_sold", -1)) / 1000.0],
		["sale_gdp_units", float(actual.get("seller_gdp_milli", -1)) / 1000.0],
		["nominal_production_units_per_second", float(counts.get("production", -1))],
		["own_nominal_demand_units_per_second", float(counts.get("demand", -1))],
	]:
		if not current.has(pair[0]) or absf(float(current[pair[0]]) - float(pair[1])) > 0.000001:
			return false
	return true


func _overlay_record(stage: String, actual: Dictionary, require_exact: bool) -> bool:
	if _overlay_observations.size() >= OVERLAY_OBSERVATION_LIMIT:
		return true if not require_exact else _chapter_expect(false, "overlay observer exceeded its fixed sample cap")
	var overlay := _overlay_control()
	var snapshot := _overlay_snapshot()
	var current: Dictionary = snapshot.get("current", {}) as Dictionary
	var scroll: Control = overlay.find_child("PracticeNumbersScroll", true, false) as Control if overlay != null else null
	var numbers: Label = overlay.find_child("PracticeNumbers", true, false) as Label if overlay != null else null
	var abort: Button = _chapter_coordinator.call("abort_button") as Button if is_instance_valid(_chapter_coordinator) else null
	var same_tick: bool = current.get("available") == true and current.get("world_tick") == actual.get("world_tick")
	var totals: Dictionary = actual.get("totals", {}) as Dictionary
	var counts: Dictionary = actual.get("counts", {}) as Dictionary
	var actual_quantities_match: bool = _overlay_matches_actual(current, actual)
	var quantities := {"world_tick": actual.get("world_tick"), "counts": counts,
		"factory_available_quanta": totals.get("factory_available"),
		"warehouse_available_quanta": totals.get("warehouse_available"),
		"warehouse_sold_quanta": totals.get("warehouse_sold"),
		"actual_sale_gdp_milli": actual.get("seller_gdp_milli")}
	if not require_exact:
		# Intermediate samples retain age and actual quantities only. Full GUI
		# strings, baseline and bounds are bounded to the three paused checkpoints.
		_overlay_observations.append({"stage": stage, "critical_paused_checkpoint": false,
			"actual_own_physical_quantities": quantities,
			"overlay_available": current.get("available", false), "overlay_world_tick": current.get("world_tick"),
			"same_effective_tick": same_tick, "actual_quantities_match": actual_quantities_match})
		return true
	var overlay_bounds := _overlay_rect(overlay)
	var scroll_bounds := _overlay_rect(scroll)
	var goal := _overlay_goal_panel(overlay)
	var goal_content := _overlay_goal_content(goal)
	var overlay_visible := _overlay_effective_rect(overlay)
	var scroll_visible := _overlay_effective_rect(scroll)
	var vertical_bar: VScrollBar = (scroll as ScrollContainer).get_v_scroll_bar() if scroll is ScrollContainer else null
	var text_requires_scroll: bool = numbers != null and scroll != null \
		and numbers.get_global_rect().size.y > scroll_visible.size.y
	var overflow_accessible: bool = not text_requires_scroll or (vertical_bar != null \
		and vertical_bar.is_visible_in_tree() and vertical_bar.max_value > vertical_bar.page)
	var font_size: int = numbers.get_theme_font_size("font_size") if numbers != null else 0
	var controls_separated := overlay != null and abort != null \
		and not overlay.get_global_rect().intersects(abort.get_global_rect())
	var readable := overlay != null and numbers != null and scroll != null \
		and overlay.is_visible_in_tree() and scroll.is_visible_in_tree() \
		and Rect2(Vector2.ZERO, Vector2(root.size)).encloses(overlay.get_global_rect()) \
		and overlay_visible.encloses(overlay.get_global_rect()) \
		and goal != null and goal_content.encloses(overlay.get_global_rect()) \
		and scroll_visible.size.x >= 220.0 and scroll_visible.size.y >= 48.0 \
		and font_size >= 12 and controls_separated and overflow_accessible
	_overlay_observations.append({"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec,
		"critical_paused_checkpoint": require_exact, "snapshot": snapshot,
		"actual_own_physical_quantities": quantities, "same_effective_tick": same_tick,
		"actual_quantities_match": actual_quantities_match,
		"overlay_bounds": overlay_bounds, "numbers_scroll_bounds": scroll_bounds,
		"goal_panel_bounds": _overlay_rect(goal),
		"goal_content_rect": {"x": goal_content.position.x, "y": goal_content.position.y,
			"width": goal_content.size.x, "height": goal_content.size.y},
		"overlay_fits_actual_goal_content": goal != null and overlay != null \
			and goal_content.encloses(overlay.get_global_rect()),
		"numbers_text_requires_vertical_scroll": text_requires_scroll,
		"numbers_overflow_has_visible_scrollbar": overflow_accessible,
		"all_number_lines_currently_visible": numbers != null \
			and _overlay_effective_rect(numbers).encloses(numbers.get_global_rect()),
		"vertical_scroll": {"present": vertical_bar != null,
			"value": vertical_bar.value if vertical_bar != null else 0.0,
			"page": vertical_bar.page if vertical_bar != null else 0.0,
			"maximum": vertical_bar.max_value if vertical_bar != null else 0.0},
		"numbers_content_bounds": _overlay_rect(numbers), "abort_bounds": _overlay_rect(abort),
		"numbers_font_size": font_size, "abort_not_overlapped": controls_separated,
		"bounded_readable_surface": readable,
		"authority_writes": 0, "gameplay_commands": 0, "forced_ui_refreshes": 0})
	var ok: bool = _chapter_expect(snapshot.get("schema") == "v076.warehouse_practice_readonly.v1" \
		and snapshot.get("candidate") == true and snapshot.get("available") == true,
		"actual Main exposes the selected candidate overlay and its available read-only snapshot")
	ok = _chapter_expect(snapshot.get("authority_or_save_writes") == false \
		and snapshot.get("gameplay_intents") == 0 and current.get("global_or_rival_demand_observed") == false,
		"overlay reports no gameplay/save writes and only this player's nominal demand") and ok
	ok = _chapter_expect(actual_quantities_match,
		"paused overlay stock, sold quantity, GDP and own nominal rates match actual same-tick Native commodity state") and ok
	ok = _chapter_expect(readable and not str(snapshot.get("actual_gui_numbers", "")).is_empty(),
		"actual requested-size overlay fits the goal content, survives ancestor clips, exposes scroll overflow and leaves EndPractice unobstructed") and ok
	_overlay_checkpoints[stage] = {"verified": ok, "world_tick": actual.get("world_tick"),
		"warehouse_stock_units": current.get("warehouse_stock_units"),
		"warehouse_sold_units": current.get("warehouse_sold_units"),
		"held_product_cards": current.get("held_product_cards"), "locked_product_cards": current.get("locked_product_cards"),
		"sale_gdp_units": current.get("sale_gdp_units")}
	return ok


func _chapter_capture_still(stage: String) -> void:
	if stage not in OVERLAY_STILL_STAGES or _loop_argument("--loop-small-stills", "false") != "true":
		return
	for previous in _chapter_stills:
		if previous.get("stage") == stage:
			return
	if _chapter_stills.size() >= OVERLAY_STILL_STAGES.size():
		return
	var actual: Dictionary = super._pressure_sample(stage + "_overlay_native")
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 1500)
	while Time.get_ticks_msec() < deadline:
		var current: Dictionary = _overlay_snapshot().get("current", {}) as Dictionary
		if _overlay_matches_actual(current, actual):
			break
		await process_frame
	_overlay_record(stage, actual, true)
	await super._chapter_capture_still(stage)
	if not _chapter_stills.is_empty() and _chapter_stills.back().get("stage") == stage:
		var row: Dictionary = _chapter_stills.back()
		row["actual_viewport_size"] = {"width": root.size.x, "height": root.size.y}
		row["actual_viewport_matches_requested"] = root.size == _chapter_visual_size
		row["png_sha256"] = FileAccess.get_sha256(str(row.get("path", "")))


func _finish() -> void:
	if _finished:
		return
	if _chapter_status == "PASS" and _failures.is_empty():
		for stage in OVERLAY_STILL_STAGES:
			_chapter_expect((_overlay_checkpoints.get(stage, {}) as Dictionary).get("verified") == true,
				"every declared paused Main overlay checkpoint was actually verified: " + stage)
		_chapter_expect(_chapter_stills.size() == 3 and root.size == _chapter_visual_size,
			"three bounded actual requested-size viewport stills were saved without per-frame pixel capture")
	var report := {"schema": "v076.warehouse_practice_overlay_actual.v1",
		"status": "PASS" if _chapter_status == "PASS" and _failures.is_empty() else "FAIL",
		"production_scene": MAIN_SCENE, "base_driver": "res://tests/v076_natural_warehouse_pressure_preset_capture.gd",
		"base_gameplay_route_unchanged": true, "observer_only": true,
		"requested_viewport": {"width": _chapter_visual_size.x, "height": _chapter_visual_size.y},
		"observations": _overlay_observations, "paused_checkpoints": _overlay_checkpoints,
		"stills": _chapter_stills, "per_frame_pixel_captures": 0,
		"fixture_progress": 0, "fixture_assets": 0, "runtime_authority_writes": 0,
		"direct_gameplay_commands": 0, "forced_ui_refreshes": 0,
		"limitations": ["optional warehouse route only, not a matched economic comparison",
			"readable geometry plus actual stills requires human visual review",
			"cumulative sale GDP is not cash, warehouse transfers do not earn GDP",
			"no real paid L2 upgrade, human fun or FPS qualification is inferred"]}
	var encoded := JSON.stringify(_json_safe(report)) + "\n"
	if encoded.to_utf8_buffer().size() > OVERLAY_REPORT_LIMIT:
		_fail("bounded overlay observer report exceeded 64 KiB")
	elif not _capture_root.is_empty():
		var output := FileAccess.open(_capture_root.path_join("overlay-observation.json"), FileAccess.WRITE)
		if output == null:
			_fail("actual overlay observation file cannot be written")
		else:
			output.store_string(encoded)
			output.close()
			_overlay_report_saved = true
	await super._finish()


func _pressure_bounded_report(raw: Dictionary) -> Dictionary:
	var report: Dictionary = super._pressure_bounded_report(raw)
	report["actual_overlay_observer"] = {"path": _capture_root.path_join("overlay-observation.json"),
		"saved": _overlay_report_saved, "observation_count": _overlay_observations.size(),
		"checkpoint_count": _overlay_checkpoints.size(), "stills_maximum": 3,
		"observer_only": true, "per_frame_pixel_captures": 0,
		"authority_writes": 0, "gameplay_commands": 0}
	return report
