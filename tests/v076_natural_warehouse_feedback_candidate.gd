extends "res://tests/v076_natural_warehouse_strategy_current_source_134_final.gd"

## Real GUI leaf: isolated presentation candidate; original authority/rules,
## legitimate pressure route and deadlines are inherited unchanged.
## Root alone imports/runs this E-only proposal. No private pair save/export.
const FEEDBACK_MAIN := "res://scenes/candidates/V076WarehouseFeedbackMain.tscn"
const FEEDBACK_OVERLAY := "res://scripts/ui/v076/v076_warehouse_practice_feedback_readonly_candidate.gd"
const FEEDBACK_REPORT_CAP := 131072
var _feedback_rows: Array[Dictionary] = []
var _feedback_lifecycle: Array[Dictionary] = []
var _feedback_progress_path := ""
var _feedback_progress_bytes := PackedByteArray()
var _feedback_progress_proofs: Array[Dictionary] = []


func _cmp_source_report() -> Dictionary:
	var path := OS.get_environment("V076_WAREHOUSE_REAL_SOURCE_MANIFEST").replace("\\", "/")
	var expected := OS.get_environment("V076_WAREHOUSE_REAL_SOURCE_SHA256").to_upper()
	if not path.is_absolute_path() or not path.to_lower().begins_with("e:/spacesyndicatedata/development/") \
			or expected.length() != 64 or FileAccess.get_sha256(path).to_upper() != expected:
		return {"matched": false, "reason": "explicit_current_closure_missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > 1048576:
		return {"matched": false, "reason": "explicit_current_closure_unreadable_or_over_cap"}
	var rows: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not rows is Array or rows.size() < 100:
		return {"matched": false, "reason": "explicit_current_closure_shape"}
	var errors: Array[Dictionary] = []
	for value: Variant in rows:
		if not value is Dictionary:
			return {"matched": false, "reason": "explicit_current_closure_row_shape"}
		var row := value as Dictionary
		var relative := str(row.get("path", ""))
		if relative.is_absolute_path() or relative.is_empty() or relative.contains("..") or relative.begins_with("res://"):
			return {"matched": false, "reason": "explicit_current_closure_path_shape"}
		var actual := FileAccess.get_sha256("res://" + relative).to_upper()
		if actual != str(row.get("sha256", "")).to_upper() and errors.size() < 8:
			errors.append({"path": relative, "actual_sha256": actual})
	return {"matched": errors.is_empty(), "actual_count": rows.size(), "expected_count": rows.size(),
		"production_count": 100, "old134_PASS_inherited": false, "mismatches": errors}


func _run() -> void:
	_cmp_source_before = _cmp_source_report()
	if _cmp_source_before.get("matched") != true:
		_fail("explicit current warehouse feedback closure mismatch")
		await _finish()
		return
	if _loop_argument("--pressure-warehouse", "true") != "true" or _loop_argument("--loop-small-stills", "false") != "true":
		_fail("feedback GUI requires the legitimate paid warehouse route and three small actual stills")
		await _finish()
		return
	_pressure_with_warehouse = true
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
		_fail("feedback GUI supports only 1280x800 or 1600x960")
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
	# Explicit load is required: overriding a parent const cannot replace its lexical load.
	var packed := load(FEEDBACK_MAIN) as PackedScene
	if packed == null:
		_fail("isolated feedback candidate Main cannot load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _chapter_bind_main() or not _feedback_candidate_scene("initial_main") or not await _chapter_open_from_root_menu():
		await _finish()
		return
	_chapter_baseline_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	_chapter_first_progress = _chapter_baseline_progress.duplicate(true)
	var firsts := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(bool(ChapterProgress.validation_report(_chapter_baseline_progress).get("valid", false)) \
			and firsts.has(FIRST_ID) and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1,
			"optional practice requires an actual restored first completion") \
			or not _chapter_check_saved_progress("feedback_existing_progress") or not _feedback_bind_progress():
		await _finish()
		return
	if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready"):
		_fail("normal owner-private lifecycle signal is absent")
		await _finish()
		return
	_flow.connect("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle)
	if not await _chapter_start_selected() or not await _pressure_drive() or not await _feedback_exit_restore_retry():
		await _finish()
		return
	if not _feedback_progress_unchanged("final_root_menu"):
		await _finish()
		return
	_chapter_status = "PASS"
	await _finish()


func _feedback_candidate_scene(stage: String) -> bool:
	return _chapter_expect(is_instance_valid(_application) and _application.scene_file_path == FEEDBACK_MAIN,
		"actual active Main is the isolated feedback scene: " + stage)


func _feedback_bind_progress() -> bool:
	_feedback_progress_path = str(_chapter_snapshot().get("save_path", "")).replace("\\", "/")
	if not _feedback_progress_path.is_absolute_path() or not _feedback_progress_path.to_lower().begins_with("e:/spacesyndicatedata/profiles/"):
		return _goods_fail("feedback progress path is outside the guarded actual E profile")
	var file := FileAccess.open(_feedback_progress_path, FileAccess.READ)
	if file == null or file.get_length() <= 0 or file.get_length() > 1048576:
		return _goods_fail("feedback actual chapter progress is missing or over the original cap")
	_feedback_progress_bytes = file.get_buffer(file.get_length())
	file.close()
	return _feedback_progress_unchanged("before_practice")


func _feedback_progress_unchanged(stage: String) -> bool:
	var path := str(_chapter_snapshot().get("save_path", "")).replace("\\", "/")
	var file := FileAccess.open(path, FileAccess.READ) if path == _feedback_progress_path else null
	if file == null or file.get_length() != _feedback_progress_bytes.size():
		return _goods_fail("actual progress path or byte length changed: " + stage)
	var bytes := file.get_buffer(file.get_length())
	file.close()
	var same := bytes == _feedback_progress_bytes \
		and (_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_baseline_progress
	_feedback_progress_proofs.append({"stage": stage, "equal_actual_original_bytes": same,
		"byte_length": bytes.size(), "sha256": FileAccess.get_sha256(path).to_upper()})
	return _chapter_expect(same, "optional practice preserves exact on-disk progress bytes: " + stage)


func _cmp_prepare_segmented_reading(stage: String, deadline: int) -> bool:
	# The first paused repaint can still show a newly observed sale window.
	# Wait for its ordinary historical presentation before measuring the exact Label text.
	var ready := false
	while Time.get_ticks_msec() < deadline:
		var snapshot := _overlay_snapshot()
		var current := snapshot.get("current", {}) as Dictionary
		var sale_window := snapshot.get("own_observed_warehouse_sale", {}) as Dictionary
		ready = current.get("available") == true and int(current.get("world_tick", -1)) == _cmp_tick() \
			and current.get("observed_production_rate_known") == false and sale_window.get("fresh_sample") == false
		if ready:
			break
		await process_frame
	if not ready:
		return _goods_fail("ordinary paused Timer did not settle the warehouse sale-window text before scrolling")
	if not await super._cmp_prepare_segmented_reading(stage, deadline):
		return false
	if not _feedback_first_screen_check(stage):
		return false
	return await _feedback_actual_ui(stage, deadline)


func _feedback_first_screen_check(stage: String) -> bool:
	var overlay: Control = _overlay_control()
	var numbers: Label = overlay.find_child("PracticeNumbers", true, false) as Label if overlay != null else null
	if numbers == null or numbers.get_line_count() < 3:
		return _goods_fail("actual first-screen feedback Label has fewer than three lines")
	var summary: Dictionary = _cmp_scroll_by_stage.get(stage, {}) as Dictionary
	var proof: Dictionary = {}
	for row: Dictionary in _cmp_scroll_proofs:
		if str(row.get("stage", "")) == stage:
			proof = row
			break
	var top: Dictionary = proof.get("top", {}) as Dictionary
	var slice: Dictionary = top.get("numbers_slice", {}) as Dictionary
	var font: Font = numbers.get_theme_font("font")
	if font == null:
		return _goods_fail("actual first-screen feedback font is missing")
	var font_size: int = numbers.get_theme_font_size("font_size")
	var row_height: float = font.get_height(font_size) * 3.0 \
		+ maxf(0.0, float(numbers.get_theme_constant("line_spacing"))) * 2.0
	var lines: PackedStringArray = numbers.text.split("\n")
	var visible: Dictionary = (top.get("numbers_content", {}) as Dictionary).get("visible_rect", {}) as Dictionary
	var first_three_unwrapped: bool = lines.size() >= 3
	if first_three_unwrapped:
		for line: int in range(3):
			first_three_unwrapped = first_three_unwrapped \
				and font.get_string_size(lines[line], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= float(visible.get("width", 0.0))
	var valid: bool = summary.get("verified") == true and top.get("inner_value") == 0.0 \
		and float(slice.get("start", -1.0)) == 0.0 and float(slice.get("end", 0.0)) >= row_height \
		and row_height > 0.0 and first_three_unwrapped and lines[0].begins_with("工厂库存 ") \
		and lines[1].begins_with("本方配置：生产 ") and lines[2].begins_with("仓库同款已售累计 ")
	summary["first_screen_stock_supply_demand_sales_visible"] = valid
	summary["first_screen_required_three_row_height"] = row_height
	summary["first_screen_actual_numbers_slice"] = slice.duplicate(true)
	return _chapter_expect(valid, "actual compact first-screen slice shows all three rows of stock, own supply/demand and cumulative warehouse sales")


func _feedback_actual_ui(stage: String, deadline: int) -> bool:
	var overlay := _overlay_control()
	var outer := _chapter_coordinator.find_child("ChapterGoalScroll", true, false) as ScrollContainer
	var inner := overlay.find_child("PracticeNumbersScroll", true, false) as ScrollContainer if overlay != null else null
	var numbers := overlay.find_child("PracticeNumbers", true, false) as Label if overlay != null else null
	var hint := overlay.find_child("PracticeHint", true, false) as Label if overlay != null else null
	var toggle := overlay.find_child("PracticeDetailsToggle", true, false) as Button if overlay != null else null
	if overlay == null or outer == null or inner == null or numbers == null or hint == null or toggle == null:
		return _goods_fail("actual feedback GUI nodes are absent")
	var script := overlay.get_script() as Script
	if not _chapter_expect(script != null and script.resource_path == FEEDBACK_OVERLAY,
			"actual Main instantiated the selected new presentation subclass"):
		return false
	var snapshot := _overlay_snapshot()
	var current := snapshot.get("current", {}) as Dictionary
	var window := snapshot.get("own_observed_warehouse_sale", {}) as Dictionary
	var text := numbers.text
	var codes := snapshot.get("own_feedback_reason_codes", []) as Array
	var allowed := ["no_own_production_configured", "no_own_warehouse", "observed_actual_warehouse_sales",
		"warehouse_stock_waiting_for_residual_demand", "factory_has_priority_stock",
		"factory_stock_waiting_for_warehouse_ingress", "no_current_selected_SKU_stock",
		"own_configured_production_exceeds_own_demand", "own_nominal_supply_equals_own_demand",
		"own_configured_demand_exceeds_own_production", "warehouse_capacity_and_port_bounds_visible",
		"shared_warehouse_capacity_full", "warehouse_ingress_zero", "warehouse_egress_zero",
		"real_owned_card_choice_available", "past_actual_warehouse_sales_recorded",
		"warehouse_sale_window_unknown", "same_world_tick_cached_sale_window"]
	var seen: Dictionary = {}
	var closed_codes := not codes.is_empty()
	for code: Variant in codes:
		closed_codes = closed_codes and code is String and allowed.has(code) and not seen.has(code)
		seen[code] = true
	var actual_text := hint.text == str(snapshot.get("actual_gui_hint", "")) \
		and hint.tooltip_text == str(snapshot.get("actual_gui_details", "")) \
		and numbers.text == str(snapshot.get("actual_gui_numbers", "")) \
		and numbers.text.contains(str(snapshot.get("actual_gui_details", ""))) \
		and not str(snapshot.get("actual_gui_details", "")).is_empty() \
		and inner.visible == bool(snapshot.get("actual_gui_details_visible", false)) \
		and toggle.text == str(snapshot.get("actual_gui_toggle", ""))
	var required_words := ["仅本方配置，不含对手与全场需求", "仓售是销售贡献，非建仓增量或利润",
		"本方生命商品 GDP 累计", "1 现金买入普通仓库牌 → 弃牌堆",
		"经过 DBG 抽回 → 手中可出牌", "建造需 1 生命资产 + 1 行动槽",
		"库存未售出不计 GDP", "GDP 不是现金利润"]
	for words: String in required_words:
		actual_text = actual_text and text.contains(words)
	if not _chapter_expect(actual_text and snapshot.get("presentation_schema") == "v076.warehouse_own_feedback_presentation.v1",
			"actual rendered hint, tooltip, full detail Label and costs match the candidate snapshot") \
			or not _chapter_expect(closed_codes and snapshot.get("new_authority_reads") == 0 \
				and snapshot.get("global_or_rival_demand_observed") == false \
				and snapshot.get("warehouse_sales_are_not_incremental_profit") == true,
				"feedback uses the closed player reason vocabulary and explicit own-view/non-profit scope"):
		return false
	var production := int(current.get("nominal_production_units_per_second", -1))
	var demand := int(current.get("own_nominal_demand_units_per_second", -1))
	if production == 0 and not _chapter_expect(codes.has("no_own_production_configured"), "zero configured production is explained without hiding existing stock sales"):
		return false
	if production > demand and not _chapter_expect(codes.has("own_configured_production_exceeds_own_demand"), "actual own 2P1D surplus configuration has an explicit own-only explanation"):
		return false
	if demand > production and not _chapter_expect(codes.has("own_configured_demand_exceeds_own_production"), "actual own 2P3D demand increase has an explicit explanation"):
		return false
	if int(current.get("warehouse_count", 0)) > 0 and not _chapter_expect(codes.has("warehouse_capacity_and_port_bounds_visible"), "owned warehouse explains shared capacity and ingress/egress limits"):
		return false
	if float(current.get("warehouse_sold_units", 0.0)) > 0.0 and not _chapter_expect(codes.has("observed_actual_warehouse_sales") or codes.has("past_actual_warehouse_sales_recorded"), "actual cumulative warehouse sales are explained as actual sales rather than incremental profit"):
		return false
	if window.get("known") == true and not _chapter_expect(int(window.get("world_ticks", 0)) > 0 \
			and float(window.get("warehouse_sold_gain_units", -1.0)) >= 0.0 \
			and absf(float(window.get("world_seconds", -1.0)) - float(window.get("world_ticks", 0)) / GoodsProfile.TICKS_PER_SECOND) < 0.000001,
			"known own warehouse sale windows use actual distinct world ticks, not timer seconds"):
		return false
	var original_outer := outer.get_v_scroll_bar().value
	var original_inner := inner.get_v_scroll_bar().value
	var poses: Array[Dictionary] = []
	if not await _cmp_normal_wheel_to(outer.get_v_scroll_bar(), 0.0, "feedback_toggle_reveal_" + stage,
			deadline, overlay, outer, inner, numbers, poses):
		return false
	if not inner.visible or not await _loop_click(toggle, "feedback_normal_collapse_" + stage):
		return _goods_fail("actual feedback details did not accept the normal collapse pointer")
	await _frames(3)
	var collapsed: bool = not inner.visible and toggle.text == "详情" and _overlay_snapshot().get("actual_gui_details_visible") == false
	if not _chapter_expect(collapsed, "normal Details button hides the actual ScrollContainer without rewriting gameplay") \
			or not await _loop_click(toggle, "feedback_normal_expand_" + stage):
		return false
	await _frames(3)
	if not _chapter_expect(inner.visible and toggle.text == "收起" and _overlay_snapshot().get("actual_gui_details_visible") == true,
			"normal Details button reopens the complete actual text"):
		return false
	if not await _cmp_normal_wheel_to(inner.get_v_scroll_bar(), original_inner, "feedback_inner_restore_" + stage,
			deadline, overlay, outer, inner, numbers, poses) \
			or not await _cmp_normal_wheel_to(outer.get_v_scroll_bar(), original_outer, "feedback_outer_restore_" + stage,
				deadline, overlay, outer, inner, numbers, poses):
		return false
	var tick := _cmp_tick()
	var stable_begin := _overlay_snapshot()
	var cached_before := stable_begin.get("own_observed_warehouse_sale", {}) as Dictionary
	var wait_until := mini(deadline, Time.get_ticks_msec() + 1250)
	while Time.get_ticks_msec() < wait_until:
		await process_frame
	if Time.get_ticks_msec() >= deadline:
		return _goods_fail("feedback ordinary Timer check exceeded the original reading deadline")
	var stable_end := _overlay_snapshot()
	var cached_after := stable_end.get("own_observed_warehouse_sale", {}) as Dictionary
	var same_window: bool = _cmp_tick() == tick and stable_end.get("current") == stable_begin.get("current")
	for key: String in ["known", "warehouse_sold_gain_units", "world_ticks", "world_seconds"]:
		same_window = same_window and cached_after.get(key) == cached_before.get(key)
	if not _chapter_expect(same_window, "same-tick normal presentation repaint retains the last valid sales interval without inventing another sale"):
		return false
	if cached_after.get("known") == true and not _chapter_expect(cached_after.get("fresh_sample") == false \
			and (stable_end.get("own_feedback_reason_codes", []) as Array).has("same_world_tick_cached_sale_window"),
			"paused cached window is explicitly marked as history"):
		return false
	_feedback_rows.append({"stage": stage, "world_tick": tick, "actual_hint": hint.text,
		"actual_details": str(stable_end.get("actual_gui_details", "")), "actual_numbers": numbers.text,
		"actual_reason_codes": stable_end.get("own_feedback_reason_codes"),
		"actual_sale_window": cached_after, "actual_details_toggle_checked": collapsed and inner.visible,
		"same_tick_window_preserved": same_window, "actual_full_scroll_proof": _cmp_scroll_by_stage.get(stage),
		"overlay_script": script.resource_path, "own_presentation_only": true})
	return _feedback_progress_unchanged(stage)


func _feedback_end_dialog(stage: String) -> bool:
	var abort := _chapter_coordinator.call("abort_button") as Button
	if abort == null or not await _loop_click(abort, "feedback_normal_EndPractice_" + stage):
		return _goods_fail("normal EndPractice button unavailable: " + stage)
	await _frames(3)
	var pace := _flow.call("pacing_snapshot") as Dictionary
	var tick := _cmp_tick()
	await _frames(4)
	if not _chapter_expect(_chapter_snapshot().get("status") == "exit_confirmation" \
			and int(pace.get("multiplier", -1)) == 0 and int(pace.get("effective_multiplier", -1)) == 0 \
			and _cmp_tick() == tick, "actual EndPractice confirmation pauses the original live match"):
		return false
	_feedback_lifecycle.append({"stage": stage + "_exit_confirmation", "main_instance": _application.get_instance_id(),
		"world_tick": tick, "pace": pace, "status": _chapter_snapshot().get("status")})
	return _feedback_progress_unchanged(stage + "_exit_confirmation")


func _feedback_exit_restore_retry() -> bool:
	if not _feedback_progress_unchanged("completed_real_pressure") or not await _loop_set_speed("Speed1xButton", 1):
		return false
	var match_id := str(_runtime.get("_match_id"))
	var main_id := _application.get_instance_id()
	var owner_id := _runtime.get_instance_id()
	if not await _feedback_end_dialog("before_continue"):
		return false
	var continue_button := _chapter_coordinator.call("get_result_button", "continue") as Button
	if continue_button == null or not await _chapter_click_result(continue_button, "feedback_normal_continue"):
		return _goods_fail("actual result Continue button did not accept the embedded-window pointer")
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	var resumed := false
	var frozen_tick := _cmp_tick()
	while Time.get_ticks_msec() < deadline:
		var pace := _flow.call("pacing_snapshot") as Dictionary
		resumed = _chapter_snapshot().get("status") == "playing" \
			and int(pace.get("multiplier", -1)) == 1 and int(pace.get("effective_multiplier", -1)) == 1 \
			and _cmp_tick() > frozen_tick
		if resumed:
			break
		await process_frame
	if not _chapter_expect(resumed and _application.get_instance_id() == main_id \
			and str(_runtime.get("_match_id")) == match_id,
			"normal Continue resumes original pace and a real subsequent tick in the same match") \
			or not _feedback_progress_unchanged("continue_same_match"):
		return false
	_feedback_lifecycle.append({"stage": "continued_same_match", "main_instance": main_id, "same_match_identity": true,
		"actual_world_tick": _cmp_tick(), "restored_multiplier": 1})
	if not await _feedback_end_dialog("before_fresh_chapters") \
			or not await _chapter_click_result_and_rebind("chapters", "feedback_fresh_selector") \
			or not _feedback_candidate_scene("fresh_selector") \
			or not _feedback_progress_unchanged("fresh_selector"):
		return false
	var fresh_main_id := _application.get_instance_id()
	# A normal re-selection of the same optional variant is the actual retry.
	# Existing old-driver claims, cards, fees and Native histories are not injected.
	if not await _chapter_start_selected():
		return false
	if not _chapter_expect(_application.get_instance_id() == fresh_main_id \
			and _runtime.get_instance_id() != owner_id \
			and int(_chapter_local_assets().get("sum", -1)) == 0 \
			and _loop_owned_facilities().is_empty() \
			and _goods_cash_remaining(str(_runtime.call("local_player_id"))) == 24,
			"actual retry creates a fresh normal preset runtime with zero assets, no facilities and declared cash24") \
			or not _feedback_progress_unchanged("normal_retry_zero_assets"):
		return false
	_feedback_lifecycle.append({"stage": "normal_retry", "fresh_main_instance": fresh_main_id,
		"fresh_runtime_instance": true, "zero_assets": true, "owned_facility_count": 0, "preset_cash": 24})
	if not await _feedback_end_dialog("retry_before_exit") \
			or not await _chapter_click_result_and_rebind("chapters", "feedback_final_selector") \
			or not _feedback_candidate_scene("final_selector") \
			or not _feedback_progress_unchanged("final_selector"):
		return false
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var close := selector.find_child("ChapterCloseButton", true, false) as Button if selector != null else null
	if close == null or not await _loop_click(close, "feedback_normal_selector_close"):
		return _goods_fail("actual chapter selector Close pointer unavailable")
	await _frames(4)
	var lobby := _chapter_visible_lobby()
	var normal_new := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	var normal_chapters := lobby.call("get_action_button", "tutorial_chapters") as Button if lobby != null else null
	return _chapter_expect(_loop_phase() == "idle" and selector != null and not selector.is_visible_in_tree() \
		and lobby != null and normal_new != null and not normal_new.disabled \
		and normal_chapters != null and not normal_chapters.disabled,
		"normal selector Close returns to the original MainMenu with free-game and chapter entries available")


func _pressure_bounded_report(raw: Dictionary) -> Dictionary:
	var corrected := raw.duplicate(true)
	corrected["main_scene"] = FEEDBACK_MAIN
	var report: Dictionary = super._pressure_bounded_report(corrected)
	report["main_scene"] = FEEDBACK_MAIN
	return report


func _cmp_save_complete_sidecar(key: String, payload: Variant, row_count: int) -> Dictionary:
	if key != "pointer-trace":
		return super._cmp_save_complete_sidecar(key, payload, row_count)
	# Long natural runs retain every pointer row within the inherited file budgets.
	var original := JSON.stringify(_json_safe(payload))
	var original_bytes := original.to_utf8_buffer()
	var sequence_sha := original.sha256_text().to_upper()
	var encoded := original_bytes.compress(FileAccess.COMPRESSION_DEFLATE)
	var envelope := {
		"schema": "v076.warehouse_pointer_trace_deflate.v1",
		"codec": "deflate+base64",
		"uncompressed_utf8_bytes": original_bytes.size(),
		"decoded_sequence_sha256": sequence_sha,
		"data_base64": Marshalls.raw_to_base64(encoded),
	}
	var reference := super._cmp_save_complete_sidecar(key, envelope, row_count)
	if reference.is_empty():
		return {}
	var document := JSON.parse_string(FileAccess.get_file_as_string(str(reference.path))) as Dictionary
	var stored := document.get("payload", {}) as Dictionary
	var restored := Marshalls.base64_to_raw(str(stored.get("data_base64", ""))).decompress(
		original_bytes.size(), FileAccess.COMPRESSION_DEFLATE)
	var rows: Variant = JSON.parse_string(restored.get_string_from_utf8())
	if restored != original_bytes or not rows is Array or rows.size() != row_count:
		_goods_fail("complete warehouse pointer trace lost original bytes, count or order after decompression")
		return {}
	reference["payload_codec"] = envelope.codec
	reference["uncompressed_utf8_bytes"] = original_bytes.size()
	reference["decoded_sequence_sha256"] = sequence_sha
	reference["decoded_payload_matches_original"] = true
	return reference


func _finish() -> void:
	if _finished:
		return
	_cmp_source_after = _cmp_source_report()
	if _chapter_status == "PASS" and _failures.is_empty():
		_chapter_expect(_cmp_source_after.get("matched") == true, "explicit current closure stayed frozen across feedback GUI and retry")
		_chapter_expect(_feedback_rows.size() == 3, "all three natural pressure checkpoints checked actual new feedback text and controls")
	var report := {"schema": "v076.natural_warehouse_feedback_candidate.v1",
		"status": "PASS" if _chapter_status == "PASS" and _failures.is_empty() else "FAIL",
		"actual_scene": FEEDBACK_MAIN, "actual_overlay_script": FEEDBACK_OVERLAY,
		"window": {"width": root.size.x, "height": root.size.y},
		"source_before": _cmp_source_before, "source_after": _cmp_source_after,
		"actual_feedback_checkpoints": _feedback_rows, "actual_lifecycle": _feedback_lifecycle,
		"actual_progress_byte_proofs": _feedback_progress_proofs,
		"checks": _chapter_checks, "passed": _chapter_passed_checks, "failures": _failures,
		"original_authority_rules_costs_and_deadlines_unchanged": true,
		"normal_pointer_only": true, "fixture_cards": 0, "fixture_assets": 0,
		"runtime_authority_writes": 0, "direct_gameplay_commands": 0, "private_pair_variant_exports": 0,
		"whole_run_save_or_continue_claim": false, "causal_incremental_profit_claim": false,
		"limitations": ["one legitimate optional practice route; its two physical observation intervals remain in inherited report",
			"progress bytes are actual chapter progress, not a full match Save",
			"GUI input/scroll tests do not prove human fun, FPS or every undisplayed reason branch",
			"small viewport stills and complete scroll evidence need human visual review"]}
	var encoded := JSON.stringify(_json_safe(report)) + "\n"
	if encoded.to_utf8_buffer().size() > FEEDBACK_REPORT_CAP:
		_fail("bounded actual feedback report exceeds 128KiB")
	elif not _capture_root.is_empty():
		var file := FileAccess.open(_capture_root.path_join("warehouse-feedback-candidate.json"), FileAccess.WRITE)
		if file == null:
			_fail("cannot persist actual feedback GUI report on guarded E evidence path")
		else:
			file.store_string(encoded)
			file.close()
	await super._finish()



func _cmp_normal_wheel_to(bar: VScrollBar, target: float, purpose: String, deadline: int,
		overlay: Control, outer: ScrollContainer, inner: ScrollContainer, numbers: Label, poses: Array[Dictionary]) -> bool:
	if Time.get_ticks_msec() >= deadline:
		return _goods_fail("original paused reading deadline expired at normal wheel boundary: " + purpose)
	var maximum: float = maxf(0.0, bar.max_value - bar.page)
	# A float scrollbar just below an integer edge still floors ScrollContainer
	# one pixel early. A real endpoint must clamp exactly; coverage stays strict.
	var exact_edge: bool = target == 0.0 or target == maximum
	var reached: bool = bar.value == target if exact_edge else absf(bar.value - target) <= 0.5
	if reached:
		poses.append(_cmp_scroll_pose(overlay, outer, inner, numbers))
		return true
	var previous_delta: float = 0.0
	for attempt in range(64):
		if Time.get_ticks_msec() >= deadline:
			return _goods_fail("original paused reading deadline expired before normal wheel: " + purpose)
		var visible: Rect2 = _overlay_effective_rect(bar)
		if not bar.is_visible_in_tree() or not visible.has_area():
			return _goods_fail("actual native warehouse reading scrollbar is not visible: " + purpose)
		var point: Vector2 = visible.get_center()
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = point
		motion.global_position = point
		root.push_input(motion, true)
		await process_frame
		var hovered: Control = root.gui_get_hovered_control()
		if hovered != bar and (hovered == null or not bar.is_ancestor_of(hovered)):
			return _goods_fail("normal warehouse reading wheel hover missed native scrollbar: " + purpose)
		var before: float = bar.value
		var remaining: float = absf(target - before)
		var content: Control = numbers if bar == inner.get_v_scroll_bar() else overlay
		var readable_height: float = _overlay_effective_rect(content).size.y
		if readable_height <= 0.0:
			return _goods_fail("actual wheel reading content has no visible height: " + purpose)
		# Calibrate one normal wheel. Afterwards every actual move retains at
		# least half a visible viewport of overlap; use its clipped height.
		var factor: float = 1.0
		if previous_delta > 0.5:
			var readable_step: float = minf(remaining, readable_height * 0.5)
			factor = minf(8.0, readable_step / previous_delta)
			# Avoid a sub-float endpoint nudge: one real wheel clamps the edge.
			if exact_edge and remaining <= previous_delta:
				factor = 1.0
		var direction: int = MOUSE_BUTTON_WHEEL_DOWN if target > before else MOUSE_BUTTON_WHEEL_UP
		var observed: Dictionary = {"pressed": 0, "released": 0}
		var on_gui: Callable = func(event: InputEvent) -> void:
			if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == direction:
				var key: String = "pressed" if (event as InputEventMouseButton).pressed else "released"
				observed[key] = int(observed[key]) + 1
		bar.gui_input.connect(on_gui)
		for pressed: bool in [true, false]:
			var event: InputEventMouseButton = InputEventMouseButton.new()
			event.position = point
			event.global_position = point
			event.button_index = direction
			event.pressed = pressed
			event.factor = factor
			root.push_input(event, true)
			await process_frame
		if bar.gui_input.is_connected(on_gui):
			bar.gui_input.disconnect(on_gui)
		var after: float = bar.value
		_input_trace.append({"purpose": purpose, "path": str(bar.get_path()), "position": _json_safe(point),
			"wheel_pressed": observed["pressed"], "wheel_released": observed["released"],
			"normal_wheel_direction": int(direction), "normal_wheel_factor": factor,
			"actual_value_before": before, "actual_value_after": after,
			"wall_msec": Time.get_ticks_msec() - _started_msec, "ok": int(observed["pressed"]) > 0 and after != before})
		poses.append(_cmp_scroll_pose(overlay, outer, inner, numbers))
		if Time.get_ticks_msec() >= deadline:
			return _goods_fail("original paused reading deadline expired after actual wheel: " + purpose)
		if int(observed["pressed"]) == 0:
			return _goods_fail("normal warehouse reading wheel did not reach native scrollbar: " + purpose)
		reached = after == target if exact_edge else absf(after - target) <= 0.5
		if reached:
			return true
		if absf(after - before) <= 0.01:
			return _goods_fail("normal warehouse reading wheel did not change native scrollbar: " + purpose)
		previous_delta = absf(after - before) / maxf(0.001, factor)
	return _goods_fail("normal warehouse reading wheel exceeded bounded sixty-four gestures per edge: " + purpose)


func _loop_set_speed(name: String, multiplier: int) -> bool:
	if is_instance_valid(_flow) and is_instance_valid(_screen) and _loop_phase() == "submission":
		var beginning: int = Time.get_ticks_msec()
		var ready_deadline: int = mini(_deadline_msec, beginning + _loop_phase_budget_ms)
		_cmp_speed_ready_wait_calls += 1
		var ready: bool = await _cmp_wait_normal_main_ready(ready_deadline, "feedback_before_normal_" + name, name)
		_cmp_speed_ready_wait_msec += Time.get_ticks_msec() - beginning
		if not ready:
			return false
	# Effective zero during startup/modal pause is not a requested Pause.
	# Read the normal pacing DTO and use the real button when either differs.

	# The original Coach close restores its saved pace after a normal-frame fence.
	# Observe that lifecycle before a user speed gesture; never cancel/force it.
	var coach_deadline: int = mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	while Time.get_ticks_msec() < coach_deadline:
		var coach_busy: bool = bool(_screen.get("_coach_pacing_gate_active")) or bool(_screen.get("_coach_pacing_saved")) \
			or bool(_screen.get("_coach_pacing_request_pending")) or bool(_screen.get("_coach_close_fence_active"))
		if not coach_busy:
			break
		await process_frame
	if Time.get_ticks_msec() >= coach_deadline:
		return _goods_fail("normal Coach close/pace restore did not finish before " + name)

	var pace: Dictionary = _flow.call("pacing_snapshot") as Dictionary
	if int(pace.get("multiplier", -1)) != multiplier or int(pace.get("effective_multiplier", -1)) != multiplier:
		var button: Button = _visible_button(name)
		if button == null or not await _loop_click(button, "feedback_normal_" + name):
			return _goods_fail("actual pacing button did not accept normal pointer: " + name)
	var deadline: int = mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	while Time.get_ticks_msec() < deadline:
		pace = _flow.call("pacing_snapshot") as Dictionary
		var screen_pace: Dictionary = _screen.get("_pacing_state") as Dictionary
		if int(pace.get("multiplier", -1)) == multiplier and int(pace.get("effective_multiplier", -1)) == multiplier \
				and int(screen_pace.get("multiplier", -1)) == multiplier and int(screen_pace.get("effective_multiplier", -1)) == multiplier:
			return true
		await process_frame
	return _goods_fail("normal requested/effective pace confirmation expired: " + name)
