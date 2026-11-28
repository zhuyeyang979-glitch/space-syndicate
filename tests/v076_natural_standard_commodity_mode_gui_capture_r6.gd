extends "res://tests/v076_natural_loop_playability_capture.gd"

## QA leaf only. Formal Main, real pointer/PopupMenu/keyboard routes.
## Scene reload is an explicitly named harness lifecycle step, not a player
## Save/Load, finished-menu restart, full economic loop or fun acceptance.
const ModeProfile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const ModeReady := preload("res://tests/v076_natural_chapter_publication_ready_helper.gd")
const MODE_SELF := "res://tests/v076_natural_standard_commodity_mode_gui_capture_r6.gd"
const ModeCommodityText := preload("res://scripts/ui/v076/v076_candidate_commodity_player_text.gd")
const ModeReadableDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")
const MODE_REPORT_LIMIT := 196608
const MODE_FLAGS := {
	"SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING": "1",
	"V076_PARALLEL_PUBLIC_LANES_EXPERIMENT": "1",
	"SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING": "1",
	"V076_SCREEN_PROJECTION_STEPS": "1",
	"V076_MILITARY_CLAIM_SCOPED_WITHDRAWAL": "1",
	"V076_MILITARY_PROJECTION_CONTINUATION": "1",
	"SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE": "0",
	"V076_MAP_MOTION_CPU_PROFILE": "0",
	"V076_KERNEL_COMPLETE_SUCCESS_VALIDATION": "1",
	"V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER": "1",
	"V076_NATIVE_REGISTRATION_REUSE": "1",
	"V076_MONSTER_MODE_SAME_CALL_STATE_READ": "1",
	"V076_PLANET_STATIC_GEOMETRY_MEMO": "0",
	"V076_MONSTER_SINGLE_CARD_PREBIND_BATCH": "0",
	"V076_KERNEL_COMMAND_HASH_CHAIN_REUSE": "0",
	"V076_NATIVE_PREPARE_LOCAL_READS": "0",
	"V076_NATIVE_PREPARE_LOCAL_FULL_HASH": "0",
	"V076_BOUNDED_PUBLIC_RAIL_RENDER": "0",
	"V076_SINGLE_EMBEDDED_PLANET_PAYLOAD": "0",
	"V076_STATIC_DISTRICT_NODE_REUSE": "0",
	"V076_PLANET_BOUNDED_UI_REFRESH": "0",
	"V076_EXPANDED_PLAYFIELD_LAYOUT": "0",
}

var _mode_dimensions: Array[Dictionary] = []
var _mode_details: Array[Dictionary] = []
var _mode_detail_selections: Array[Dictionary] = []
var _mode_detail_wheel_summary: Dictionary = {}
var _mode_status := "INCOMPLETE"
var _mode_checks := 0
var _mode_passed := 0
var _mode_size := Vector2i(1600, 960)
var _mode_stills_enabled := false
var _mode_stills: Array[Dictionary] = []
var _mode_stages: Array[Dictionary] = []
var _mode_runs: Array[Dictionary] = []
var _mode_reloads: Array[Dictionary] = []
var _mode_intents: Array[Dictionary] = []
var _mode_reason_map: Dictionary = {}
var _mode_source_before: Dictionary = {}
var _mode_source_after: Dictionary = {}
var _mode_readiness: Dictionary = {"rows": [], "maximum_scalar_rows": 32, "authority_writes": 0, "force_hold_release": false, "wait_budget_extended": false}


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 600000
	_loop_phase_budget_ms = 90000
	_loop_players = 4
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	_capture_root = OS.get_environment("V076_STANDARD_MODE_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if _capture_root.is_empty():
		_capture_root = OS.get_environment("V076_LOOP_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	var size_arg := _mode_unique_argument("--loop-window")
	if size_arg == "1280x800":
		_mode_size = Vector2i(1280, 800)
	elif size_arg != "1600x960":
		_fail("GUI mode requires one --loop-window=1600x960 or 1280x800")
	if _mode_unique_argument("--loop-wall-seconds") != "600" or _mode_unique_argument("--loop-phase-seconds") != "90":
		_fail("GUI mode keeps the existing 600-second wall and 90-second publication budgets")
	var still_arg := _loop_argument("--loop-still-images", "false")
	if still_arg not in ["true", "false"]:
		_fail("loop-still-images must be true or false")
	_mode_stills_enabled = still_arg == "true"
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("GUI mode requires explicit guarded E evidence output")
		_capture_root = ""
	if DisplayServer.get_name() == "headless":
		_fail("GUI mode requires the headed renderer")
	if not _failures.is_empty():
		await _finish()
		return
	if FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("refusing to replace an existing GUI mode manifest")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create guarded GUI mode evidence folder")
		await _finish()
		return
	_mode_source_before = _mode_bind_sources()
	if not _mode_expect(bool(_mode_source_before.get("valid", false)), "exact Root-frozen source vector, actual default24 flags and renderer bind before Main"):
		await _finish()
		return
	root.size = _mode_size
	root.content_scale_size = _mode_size
	if not await _mode_load_main("initial_formal_Main"):
		await _finish()
		return
	if not await _mode_menu_action("new_run", "ordinary_menu_default") or not _mode_check_setup("legacy", "ordinary_menu_default"):
		await _finish()
		return
	if not await _mode_return_to_idle_menu("before_candidate_shortcut", "new_run"):
		await _finish()
		return
	if not await _mode_menu_action("new_run_commodity_candidate", "candidate_utility_presets_existing_setup") or not _mode_check_setup(ModeProfile.PROFILE_ID, "candidate_utility_presets_existing_setup"):
		await _finish()
		return
	await _mode_save_still("01-candidate-setup.png", "candidate utility setup")
	if not await _mode_return_to_idle_menu("candidate_to_ordinary_reset", "new_run_commodity_candidate"):
		await _finish()
		return
	if not await _mode_menu_action("new_run", "ordinary_menu_resets_candidate") or not _mode_check_setup("legacy", "ordinary_menu_resets_candidate"):
		await _finish()
		return
	if not _mode_check_reason_constants():
		await _finish()
		return
	var option := _screen.find_child("StandardEconomicModeOption", true, false) as OptionButton
	if not await _loop_select_option(option, 1, "normal_standard_economic_mode_candidate_popup") or not _mode_check_setup(ModeProfile.PROFILE_ID, "ordinary_setup_explicit_popup_native"):
		await _finish()
		return
	if not await _mode_start_and_observe(true, "native_candidate_started"):
		await _finish()
		return
	if not await _mode_verify_commodity_detail(true, "02-native-candidate-detail.png", "native_candidate_rank1_actual_detail"):
		await _finish()
		return
	# Test-only scene teardown/re-instantiation. No terminal menu, Save or Load
	# claim: this isolates a second ordinary entry from the previous real run.
	if not await _mode_load_main("HARNESS_SCENE_RELOAD_after_native_genesis"):
		await _finish()
		return
	if not await _mode_menu_action("new_run", "fresh_Main_ordinary_default") or not _mode_check_setup("legacy", "fresh_Main_ordinary_default"):
		await _finish()
		return
	if not await _mode_start_and_observe(false, "legacy_standard_started_after_harness_reload"):
		await _finish()
		return
	if not await _mode_verify_commodity_detail(false, "03-legacy-standard-detail.png", "legacy_standard_rank1_actual_detail"):
		await _finish()
		return
	if _failures.is_empty() and Time.get_ticks_msec() < _deadline_msec:
		_mode_status = "PASS"
	else:
		_fail("GUI mode did not finish inside its original wall budget")
	await _finish()


func _mode_visible_commodity_source() -> Dictionary:
	var rail := _screen.get("_track_rail") as Control
	var clip := _screen.find_child("TrackScroll", true, false) as Control
	if rail == null or clip == null or not clip.is_visible_in_tree():
		return {}
	# Only already rendered, current own-segment cards. No future rail, public
	# back, anonymous payload, acquisition, or hidden card is reconstructed.
	for child in rail.get_children():
		var source := child as Control
		if source == null or not source.has_method("payload") or not source.is_visible_in_tree() or bool(source.get_meta("track_vacancy", false)):
			continue
		var visible := source.get_global_rect().intersection(clip.get_global_rect()).intersection(root.get_visible_rect())
		if visible.size.x < 20.0 or visible.size.y < 20.0:
			continue
		var payload := source.call("payload") as Dictionary
		if str(payload.get("card_kind", "")) != "commodity_card" or str(payload.get("name", "")) == "匿名牌" or str(payload.get("type", "")) == "牌背":
			continue
		var item := _screen.call("_current_track_item", str(payload.get("instance_id", ""))) as Dictionary
		var definition := str(item.get("commodity_id", item.get("definition_id", item.get("card_definition_id", ""))))
		var level: Variant = item.get("level", 1)
		if item.is_empty() or str(item.get("card_kind", "")) != "commodity_card" or str(item.get("name", "")) == "匿名牌" or str(item.get("type", "")) == "牌背" or not definition.begins_with("commodity.") or not definition.ends_with(".rank_1") or typeof(level) not in [TYPE_INT, TYPE_FLOAT] or float(level) != 1.0:
			continue
		return {"source": source, "clip": clip, "item": item, "payload": payload}
	return {}


func _mode_detail_marker(source: Control) -> Dictionary:
	# Read only the existing narrow own display DTO plus scalar bindings and
	# observed receipt counts. No facility-state/full authority snapshot read.
	var own := _flow.call("local_commodity_display_snapshot") as Dictionary
	var payload := source.call("payload") as Dictionary
	return {"Main": _application.get_instance_id(), "Flow": _flow.get_instance_id(), "Owner": _runtime.get_instance_id(), "phase": _loop_phase(), "batch": _loop_batch(), "own_DTO_sha256": var_to_bytes(own).hex_encode().sha256_text(), "rendered_source_payload_sha256": var_to_bytes(payload).hex_encode().sha256_text(), "application_receipts": _loop_receipts.size(), "resolutions_observed": _loop_resolutions.size(), "start_intents_observed": _mode_intents.size()}


func _mode_verify_commodity_detail(native: bool, filename: String, stage: String) -> bool:
	var layout_initially_enabled := bool(_screen.call("_planet_first_candidate_enabled"))
	# The existing supply-detail handler is reachable through the player's
	# normal layout button. Never force a layout property or execution flag.
	if not layout_initially_enabled:
		var enable := _screen.find_child("PlanetFirstLayoutButton", true, false) as Button
		if not _mode_expect(enable != null and _loop_control_live(enable), stage + ": original layout button is live before real detail-route selection") or not await _loop_click(enable, stage + "_actual_layout_enable"):
			_fail(stage + ": original layout button did not enable the normal supply-detail route")
			return false
		await _frames(4)
	if not _mode_expect(bool(_screen.call("_planet_first_candidate_enabled")), stage + ": current real layout exposes the existing authorized supply right-click route"):
		return false
	var selected := _mode_visible_commodity_source()
	if not _mode_expect(not selected.is_empty(), stage + ": one actually visible authorized own-segment rank-one commodity source exists without claiming it"):
		return false
	var source := selected.get("source") as Control
	var clip := selected.get("clip") as Control
	var item := selected.get("item") as Dictionary
	var payload := selected.get("payload") as Dictionary
	var data := _screen.call("_planet_first_supply_detail_data", item) as Dictionary
	var expected := ModeReadableDetail.authorized_text(data)
	var full_effect := str(data.get("full_effect", ""))
	# The production public getter validates current visible SKU membership,
	# definition/rank/colour, then exposes only Catalog-authored display fields.
	var catalog: Dictionary = ModeCommodityText.catalog_text_for_authorized_visible_commodity(item)
	var catalog_name := str(catalog.get("name", ""))
	var catalog_effect := str(catalog.get("effect", ""))
	# Persist the actual current visible source before any text assertion.
	# SharedSushi's visible item is a different DTO from Catalog/owned-card text.
	# Raw supply effect may remain absent; the actual authorized Catalog fallback
	# must now provide a true SKU name and current-mode use plus the separate legacy catalog reference.
	_mode_detail_selections.append({"stage": stage, "expected_native": native, "selection_scope": "actually rendered own-segment commodity rank1; not acquired", "source_name": str(item.get("name", "")), "primary_color": str(item.get("primary_color", "")), "selected_level": 1, "item_effect_field_present": item.has("effect"), "item_short_effect_field_present": item.has("short_effect"), "actual_item_effect": str(item.get("effect", "")), "actual_item_short_effect": str(item.get("short_effect", "")), "actual_authorized_full_effect": full_effect, "actual_authorized_body_before_pointer": expected, "actual_authorized_Catalog_name": catalog_name, "actual_authorized_Catalog_effect": catalog_effect, "authorized_effect_nonempty": not full_effect.strip_edges().is_empty(), "authored_10_units_per_minute_in_authorized_effect": full_effect.contains("10 单位/分钟"), "candidate_marker_in_authorized_effect": full_effect.contains("商品经济候选") or full_effect.contains("本级基础生产 60 单位/分")})
	if not _mode_expect(not expected.is_empty() and data.get("type") == TranslationServer.translate("商品牌", &"owned_goods"), stage + ": expected complete display text comes only from the existing current-source authorization"):
		return false
	if not _mode_expect(not catalog.is_empty() and not catalog_name.strip_edges().is_empty() and not catalog_name.begins_with("商品 · ") and catalog_name != "匿名牌" and str(data.get("name", "")) == str(TranslationServer.translate(catalog_name, &"deck_zones")) and not catalog_effect.strip_edges().is_empty() and catalog_effect.contains("10 单位/分钟"), stage + ": selected current authorized visible SKU resolves to a true Catalog name and nonempty authored rank-one10 effect"):
		return false
	var is_en := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var expected_effect := PackedStringArray([
		"Install in one of your matching-color facilities. Costs one action and no assets." if is_en else "配置到你的一座同色设施。零资产费，占一个普通行动。",
		"Factory base output: 60/min. Market base demand: 60/min." if is_en else "工厂基础生产 60 单位/分；市场基础需求 60 单位/分。",
		"Throughput, capacity and matching demand affect sales. Only sales count toward GDP." if is_en else "实际产销取决于吞吐、容量和匹配需求。只有售出才计入 GDP。",
	]) if native else PackedStringArray([
		"Merge two of the same good in your five-slot inventory for free." if is_en else "从你的五格商品库存中选择两件相同商品，可免费合成。",
		"Both must be unlocked and available this round. L1 + L1 makes L2. L1 + L2 makes L3." if is_en else "两件都须已解锁且本轮可用。1级＋1级升至2级，1级＋2级升至3级。",
	])
	var actual_lines := full_effect.split("\n", true)
	var checked_rate_line := ""
	if native and actual_lines.size() == 3:
		var formatted := RegEx.new()
		var pattern := "^Factory base output: (60(?:[.]0+)?)/min[.] Market base demand: (60(?:[.]0+)?)/min[.]$" if is_en else "^工厂基础生产 (60(?:[.]0+)?) 单位/分；市场基础需求 (60(?:[.]0+)?) 单位/分。$"
		if formatted.compile(pattern) == OK:
			var pair := formatted.search(actual_lines[1])
			if pair != null and float(pair.get_string(1)) == 60.0 and float(pair.get_string(2)) == 60.0:
				expected_effect[1] = actual_lines[1]
				checked_rate_line = actual_lines[1]
	if not _mode_runs.is_empty():
		var run: Dictionary = _mode_runs.back()
		run["supply_effect_before_assertion"] = {"locale":TranslationServer.get_locale(), "native":native, "definition":item.get("card_definition_id"), "historical_catalog_text":catalog_effect, "actual":full_effect, "checked_rate_line":checked_rate_line}
	if not _mode_expect((not native or not checked_rate_line.is_empty()) and full_effect == "\n".join(expected_effect), stage + ": displayed effect exactly matches the active economy"):
		return false
	var before := _mode_detail_marker(source)
	var deadline := ModeReady.phase_deadline(self, _mode_readiness, "submission")
	if not await _mode_detail_right_click(source, clip, stage):
		return false
	await _frames(5)
	var panel := ModeReadableDetail.active_for(source)
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label if panel != null else null
	var title := panel.find_child("ReadableCardDetailTitle", true, false) as Label if panel != null else null
	var private_free := body != null
	if body != null:
		for key in ["owner_id", "instance_id", "source_instance_id", "card_definition_id", "player_id"]:
			private_free = private_free and not body.text.contains(key)
		for key in ["instance_id", "definition_id", "card_definition_id"]:
			var local_id := str(payload.get(key, ""))
			if local_id.length() >= 6:
				private_free = private_free and not body.text.contains(local_id)
	if not _mode_expect(panel != null and panel.is_visible_in_tree() and body != null and title != null and body.text == expected and private_free and body.get_theme_font_size("font_size") >= 16 and title.get_theme_font_size("font_size") >= 16 and body.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and body.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, stage + ": real RIGHT-down opens complete authorized sixteen-point body with no internal source or player identities"):
		return false
	if not _mode_expect(body.text == expected and body.text.ends_with("\n".join(expected_effect)), stage + ": the real opened body shows the whole active-mode effect"):
		return false
	if not _mode_expect(body.text.get_slice("\n", 0) == str(TranslationServer.translate(catalog_name, &"deck_zones")) and title.text == "卡牌详情 · 滚轮阅读全文", stage + ": actual opened Body first line shows the selected real SKU name; the separate generic detail title stays unchanged"):
		return false
	var hand_clip := _screen.find_child("HandScroll", true, false) as Control
	var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer
	var close := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button
	if not _mode_expect(hand_clip != null and scroll != null and close != null and _loop_control_live(close) and hand_clip.get_global_rect().encloses(panel.get_global_rect()) and root.get_visible_rect().encloses(panel.get_global_rect()), stage + ": actual detail and normal Close stay within hand safe area and viewport"):
		return false
	# Reuse the existing 02/03 slots for actual opened detail, never add captures.
	await _mode_save_still(filename, stage + " actual right-click commodity detail (renderer still, not FPS)")
	var bar := scroll.get_v_scroll_bar()
	_mode_detail_wheel_summary = {"purpose": stage + "_wheel_summary", "route": "normal_Input.parse_input_event wheel factor=1", "maximum_steps": 80, "total_steps": 0, "total_gui_wheel_count": 0, "all_routed_exactly_once": true, "first_two": [], "last_two": [], "initial_value": bar.value, "initial_max": bar.max_value, "initial_page": bar.page}
	_input_trace.append(_mode_detail_wheel_summary)
	for index in range(80):
		if Time.get_ticks_msec() >= deadline or float(scroll.scroll_vertical) >= maxf(0.0, bar.max_value - bar.page) - 1.0:
			break
		if not await _mode_detail_wheel(scroll, MOUSE_BUTTON_WHEEL_DOWN, "mode_detail_%s_scroll_%d" % [stage, index], true):
			return false
		await _frames(2)
	var at_bottom := float(scroll.scroll_vertical) >= maxf(0.0, bar.max_value - bar.page) - 1.0
	_mode_detail_wheel_summary.merge({"final_value": bar.value, "final_scroll_vertical": scroll.scroll_vertical, "final_max": bar.max_value, "final_page": bar.page, "at_bottom": at_bottom})
	if not _mode_expect(Time.get_ticks_msec() < deadline and at_bottom, stage + ": complete actual body is readable to its end using bounded normal wheel gestures inside the unchanged publication deadline"):
		return false
	var witness := {"stage": stage, "expected_native": native, "source_selection": "actually visible current own-segment commodity rank_1; not acquired", "raw_source_name": str(item.get("name", "")), "source_name": catalog_name, "primary_color": str(item.get("primary_color", "")), "selected_level": 1, "actual_authorized_full_effect": full_effect, "actual_authorized_Catalog_effect": catalog_effect, "actual_opened_body": body.text, "actual_body_first_line": body.text.get_slice("\n", 0), "authorized_effect_nonempty": not full_effect.strip_edges().is_empty(), "authored_10_units_per_minute_actually_displayed": body.text.contains("10 单位/分钟"), "legacy_catalog_10_not_assumed": not native, "canonical_equal": body.text == expected, "source_id_text_absent": private_free, "panel_rect": panel.get_global_rect(), "body_font_size": body.get_theme_font_size("font_size"), "title_font_size": title.get_theme_font_size("font_size"), "scroll_at_bottom": at_bottom, "before_readonly_markers": before, "full_authority_snapshot_read": false, "still_slot_reused": filename}
	if not await _loop_click(close, stage + "_normal_detail_close"):
		_fail(stage + ": actual normal Close did not accept the existing pointer helper gesture")
		return false
	await _frames(4)
	var closed_via_gui := ModeReadableDetail.active_for(source) == null
	if not layout_initially_enabled:
		var restore := _screen.find_child("PlanetFirstLayoutButton", true, false) as Button
		if restore == null or not await _loop_click(restore, stage + "_actual_layout_restore"):
			_fail(stage + ": original layout button did not restore the player's prior layout")
			return false
		await _frames(4)
	var layout_restored := bool(_screen.call("_planet_first_candidate_enabled")) == layout_initially_enabled
	var after := _mode_detail_marker(source)
	witness["after_readonly_markers"] = after
	witness["closed_via_actual_GUI"] = closed_via_gui
	witness["initial_layout_enabled"] = layout_initially_enabled
	witness["prior_layout_restored_by_GUI"] = layout_restored
	_mode_details.append(witness)
	return _mode_expect(closed_via_gui and ModeReadableDetail.active_for(source) == null and layout_restored and after == before, stage + ": normal Close and optional layout restore preserve original binding/phase/batch/own DTO/source and receipt markers; no acquisition or rule command")


func _mode_detail_rect4(rect: Rect2) -> Array:
	return [snappedf(rect.position.x, 0.01), snappedf(rect.position.y, 0.01), snappedf(rect.size.x, 0.01), snappedf(rect.size.y, 0.01)]


func _mode_detail_right_click(source: Control, clip: Control, role: String) -> bool:
	if not is_instance_valid(source) or not source.is_visible_in_tree():
		_fail("right-click source is not actually visible: " + role)
		return false
	var rect := source.get_global_rect().intersection(root.get_visible_rect())
	if clip != null:
		rect = rect.intersection(clip.get_global_rect())
	var point := rect.get_center()
	if rect.size.x < 20.0 or rect.size.y < 20.0:
		_fail("right-click source lacks a genuine visible pointer area: " + role)
		return false
	_push_mouse_motion(point, Vector2.ZERO)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	if hovered == null or not (hovered == source or source.is_ancestor_of(hovered)):
		var ancestors: Array[Dictionary] = []
		var cursor: Node = hovered
		for depth in range(3):
			if cursor == null:
				break
			ancestors.append({"path": str(cursor.get_path()).right(100), "rect": _mode_detail_rect4((cursor as Control).get_global_rect()) if cursor is Control else [], "mouse_filter": (cursor as Control).mouse_filter if cursor is Control else -1, "visible": (cursor as Control).is_visible_in_tree() if cursor is Control else true})
			cursor = cursor.get_parent()
		_input_trace.append({"purpose": "mode_detail_" + role + "_right_detail_obstruction", "route": "normal motion then one process_frame; RIGHT not dispatched", "point": point, "mouse_position": root.get_mouse_position(), "source_path": str(source.get_path()).right(140), "source_rect": _mode_detail_rect4(source.get_global_rect()), "visible_click_rect": _mode_detail_rect4(rect), "clip_rect": _mode_detail_rect4(clip.get_global_rect()) if clip != null else [], "hovered_path": str(hovered.get_path()).right(140) if hovered != null else "", "hovered_ancestors_max3": ancestors, "ok": false})
		_fail("another real surface obstructs the detail right-click source: " + role)
		return false
	var observed := {"down": 0, "up": 0}
	var on_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
	hovered.gui_input.connect(on_gui)
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate() as InputEventMouseButton
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame
	if is_instance_valid(hovered):
		hovered.gui_input.disconnect(on_gui)
	# Opening on RIGHT-down may route release to the new panel; do not fabricate
	# a release signal on the old source. The real down and actual detail are required.
	var ok := int(observed["down"]) == 1
	_input_trace.append({"purpose": "mode_detail_" + role + "_right_detail", "route": "normal_Input.parse_input_event RIGHT press/release", "point": point, "observed_gui_down": observed["down"], "observed_gui_up": observed["up"], "ok": ok})
	if not ok:
		_fail("actual right-click source did not receive exactly one down: " + role)
	return ok



func _mode_detail_wheel(control: Control, button_index: int, purpose: String, require_direct_gui: bool) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or not control.get_global_rect().has_area():
		_fail("wheel target is unavailable: " + purpose)
		return false
	var point := control.get_global_rect().get_center()
	if not root.get_visible_rect().has_point(point):
		_fail("wheel target center is outside the viewport: " + purpose)
		return false
	_push_mouse_motion(point, Vector2.ZERO)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	var routed := hovered != null and (hovered == control or control.is_ancestor_of(hovered))
	if not routed:
		_input_trace.append({"purpose": purpose, "route": "normal_Input.parse_input_event wheel", "point": point, "hovered_path": str(hovered.get_path()) if hovered != null else "", "target_path": str(control.get_path()), "ok": false})
		_fail("another real surface obstructs the wheel target: " + purpose)
		return false
	var observed := {"gui_wheel": 0}
	var on_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == button_index:
			observed["gui_wheel"] = int(observed["gui_wheel"]) + 1
	control.gui_input.connect(on_gui)
	var wheel := InputEventMouseButton.new()
	wheel.position = point
	wheel.global_position = point
	wheel.button_index = button_index
	wheel.factor = 1.0
	wheel.pressed = true
	Input.parse_input_event(wheel)
	await process_frame
	wheel = wheel.duplicate() as InputEventMouseButton
	wheel.pressed = false
	Input.parse_input_event(wheel)
	await process_frame
	control.gui_input.disconnect(on_gui)
	var ok := not require_direct_gui or int(observed["gui_wheel"]) == 1
	if purpose.begins_with("mode_detail_"):
		var row := {"purpose": purpose, "point": point, "gui_wheel_count": observed["gui_wheel"], "ok": ok, "wall_msec": Time.get_ticks_msec() - _started_msec}
		_mode_detail_wheel_summary["total_steps"] = int(_mode_detail_wheel_summary.get("total_steps", 0)) + 1
		_mode_detail_wheel_summary["total_gui_wheel_count"] = int(_mode_detail_wheel_summary.get("total_gui_wheel_count", 0)) + int(observed["gui_wheel"])
		_mode_detail_wheel_summary["all_routed_exactly_once"] = bool(_mode_detail_wheel_summary.get("all_routed_exactly_once", true)) and ok and int(observed["gui_wheel"]) == 1
		var first := _mode_detail_wheel_summary.get("first_two", []) as Array
		var last := _mode_detail_wheel_summary.get("last_two", []) as Array
		if first.size() < 2:
			first.append(row)
		last.append(row)
		if last.size() > 2:
			last.pop_front()
	else:
		_input_trace.append({"purpose": purpose, "route": "normal_Input.parse_input_event wheel", "button_index": button_index, "point": point, "gui_wheel_count": observed["gui_wheel"], "target_path": str(control.get_path()), "ok": ok, "wall_msec": Time.get_ticks_msec() - _started_msec})
	if not ok:
		_fail("actual detail ScrollContainer did not receive exactly one wheel gesture: " + purpose)
	return ok



func _mode_wait_exact_dimensions(stage: String) -> bool:
	# Observe native Window/viewport/texture geometry only. No image readback,
	# Window flag/property correction, synthetic resize, or deadline extension.
	var phase := _loop_phase()
	var deadline := ModeReady.phase_deadline(self, _mode_readiness, phase)
	var consecutive := 0
	var total_frames := 0
	while Time.get_ticks_msec() < deadline and consecutive < 6:
		var exact := root.size == _mode_size and root.get_visible_rect().size == Vector2(_mode_size) and Vector2i(root.get_texture().get_size()) == _mode_size
		consecutive = consecutive + 1 if exact else 0
		total_frames += 1
		if consecutive < 6:
			await process_frame
	var window_size := root.size
	var viewport_size := root.get_visible_rect().size
	var texture_size := Vector2i(root.get_texture().get_size())
	var matched := Time.get_ticks_msec() < deadline and consecutive == 6 and window_size == _mode_size and viewport_size == Vector2(_mode_size) and texture_size == _mode_size
	var row := {"stage": stage, "kind": "strict_native_Window_and_root_viewport_dimensions", "requested": [_mode_size.x, _mode_size.y], "actual_Window_size": [window_size.x, window_size.y], "actual_root_viewport_size": [viewport_size.x, viewport_size.y], "actual_root_texture_size": [texture_size.x, texture_size.y], "stable_consecutive_frame_observations": consecutive, "total_frames_observed": total_frames, "phase": phase, "same_existing_phase_deadline_msec": deadline, "wall_msec": Time.get_ticks_msec() - _started_msec, "exact": matched, "pixel_readbacks": 0, "forced_Window_flags_or_extra_resize": false}
	if _mode_dimensions.size() < 16:
		_mode_dimensions.append(row)
	return _mode_expect(matched, stage + ": actual Window.size, root viewport and root texture match the requested size through six stable frame observations inside the existing 600/90 deadlines")


func _mode_unique_argument(prefix: String) -> String:
	var found := ""
	var count := 0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix + "="):
			count += 1
			found = argument.trim_prefix(prefix + "=")
	return found if count == 1 else ""


func _mode_bind_sources() -> Dictionary:
	var result: Dictionary = {"valid": false, "scope": "Root-frozen production100 plus actual harness parents/helper/self; no chapter gate", "authority_writes": 0}
	var path := OS.get_environment("V076_STANDARD_MODE_BINDINGS_PATH").replace("\\", "/")
	var expected := OS.get_environment("V076_STANDARD_MODE_BINDINGS_SHA256").to_lower()
	if not path.is_absolute_path() or not path.to_lower().begins_with("e:/spacesyndicatedata/development/20261004/") or expected.length() != 64 or not FileAccess.file_exists(path):
		result["reason"] = "missing_Root_frozen_E_closed_bindings"
		return result
	result["path"] = path
	result["sha256"] = FileAccess.get_sha256(path)
	if result.sha256 != expected:
		result["reason"] = "external_bindings_hash_mismatch"
		return result
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not decoded is Array or (decoded as Array).size() < 105:
		result["reason"] = "incomplete_production100_and_QA_bindings"
		return result
	var seen: Dictionary = {}
	var rows: Array[Dictionary] = []
	var production_count := 0
	for value in decoded as Array:
		if not value is Dictionary:
			result["reason"] = "binding_row_not_dictionary"
			return result
		var row := value as Dictionary
		var relative := str(row.get("path", "")).replace("\\", "/")
		var sha := str(row.get("sha256", "")).to_lower()
		var size: Variant = row.get("bytes")
		if row.size() != 3 or not row.has("path") or not row.has("sha256") or not row.has("bytes") or relative.is_empty() or relative.is_absolute_path() or relative.contains("..") or relative.contains(":") or relative.begins_with("/") or seen.has(relative) or sha.length() != 64 or typeof(size) not in [TYPE_INT, TYPE_FLOAT] or int(size) <= 0 or float(int(size)) != float(size):
			result["reason"] = "invalid_duplicate_or_open_binding_row"
			return result
		var file := FileAccess.open("res://" + relative, FileAccess.READ)
		if file == null or file.get_length() != int(size) or FileAccess.get_sha256("res://" + relative) != sha:
			result["reason"] = "bound_source_bytes_or_sha_mismatch"
			result["mismatch_path"] = relative
			return result
		file.close()
		seen[relative] = true
		production_count += int(not relative.begins_with("tests/"))
		rows.append({"path": relative, "bytes": int(size), "sha256": sha})
	for required in [MODE_SELF.trim_prefix("res://"), "tests/v076_natural_loop_playability_capture.gd", "tests/v076_natural_combat_animation_capture.gd", "tests/v076_natural_chapter_publication_ready_helper.gd", "scripts/ui/v076/v076_candidate_commodity_player_text.gd", "scripts/ui/v076/v076_readable_card_detail.gd", "tests/v076_natural_planet_first_layout_capture.gd"]:
		if not seen.has(required):
			result["reason"] = "missing_actual_harness_parent_helper_or_self"
			result["mismatch_path"] = required
			return result
	if production_count != 100:
		result["reason"] = "production_vector_not_current_100"
		return result
	var flags: Dictionary = {}
	for key in MODE_FLAGS:
		flags[key] = OS.get_environment(key)
		if flags[key] != MODE_FLAGS[key]:
			result["reason"] = "actual_default_execution_flag_mismatch"
			result["mismatch_flag"] = key
			return result
	if RenderingServer.get_current_rendering_method() != "gl_compatibility" or RenderingServer.get_current_rendering_driver_name() != "opengl3" or OS.get_environment("SPACE_SYNDICATE_SANITY_MODE") == "1":
		result["reason"] = "unsupported_renderer_or_admin_sample_mode"
		return result
	result["rows"] = rows
	result["production_source_count"] = production_count
	result["QA_source_count"] = rows.size() - production_count
	result["actual_default24_flags"] = flags
	result["rendering_method"] = RenderingServer.get_current_rendering_method()
	result["rendering_driver"] = RenderingServer.get_current_rendering_driver_name()
	result["valid"] = true
	return result


func _mode_load_main(stage: String) -> bool:
	var old: Dictionary = {}
	if is_instance_valid(_application):
		old = {"Main": _application.get_instance_id(), "Flow": _flow.get_instance_id(), "Owner": _runtime.get_instance_id()}
		current_scene = null
		_application.queue_free()
		await _frames(4)
		_application = null
		_screen = null
		_flow = null
		_runtime = null
		_surface = null
		_consumer = null
	var packed := load(MAIN_SCENE) as PackedScene
	if not _mode_expect(packed != null, stage + ": actual Main PackedScene loads"):
		return false
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _loop_bind_main():
		return false
	if not await _mode_wait_exact_dimensions(stage + "_formal_Main_dimensions"):
		return false
	if not _mode_expect(_screen.has_signal("application_intent_requested"), stage + ": actual Screen exposes its existing application input observation signal"):
		return false
	_screen.connect("application_intent_requested", _mode_on_intent)
	var fresh: Dictionary = {"Main": _application.get_instance_id(), "Flow": _flow.get_instance_id(), "Owner": _runtime.get_instance_id()}
	if not old.is_empty():
		_mode_reloads.append({"stage": stage, "kind": "explicit_QA_scene_teardown_and_reinstantiate", "player_finished_menu_restart": false, "old_instance_ids": old, "new_instance_ids": fresh})
		if not _mode_expect(fresh.Main != old.Main and fresh.Flow != old.Flow and fresh.Owner != old.Owner, "harness reload constructs truly new Main/Flow/Owner"):
			return false
	if not _mode_expect(str(_flow.call("runtime_phase")) == "idle" and str(_runtime.call("phase")) == "idle", stage + ": fresh formal Main stays idle before confirmation"):
		return false
	var lobby := _mode_lobby()
	if not _mode_expect(lobby != null, stage + ": real root menu is visible"):
		return false
	return _mode_check_save_load_gates(lobby, stage)


func _mode_lobby() -> Control:
	for node in _application.find_children("MainMenuPlanetLobbyPanel", "Control", true, false):
		var lobby := node as Control
		if lobby != null and lobby.is_visible_in_tree() and lobby.has_method("get_action_button"):
			return lobby
	return null


func _mode_menu_action(action: String, stage: String) -> bool:
	var lobby := _mode_lobby()
	if not _mode_expect(lobby != null, stage + ": root lobby is visible before actual pointer input"):
		return false
	var button := lobby.call("get_action_button", action) as Button
	if not _mode_expect(button != null and _loop_control_live(button), stage + ": requested menu action is live and within viewport"):
		return false
	_mode_stages.append({"stage": stage, "action_id": action, "button_text": button.text, "button_rect": button.get_global_rect(), "tooltip": button.tooltip_text})
	if not await _loop_click(button, "mode_menu_" + action):
		_fail(stage + ": actual root pointer release did not activate menu action")
		return false
	await _frames(6)
	return true


func _mode_return_to_idle_menu(stage: String, previous_action: String) -> bool:
	if not _mode_expect(str(_runtime.call("phase")) == "idle", stage + ": no game was started by the setup selection"):
		return false
	var close := _visible_button("StartOverlayClose")
	if close == null or not await _loop_click(close, "mode_setup_return_to_table_" + stage):
		_fail(stage + ": existing StartOverlayClose did not accept real pointer input")
		return false
	await _frames(4)
	var lobby := _mode_lobby()
	var header_used := false
	if lobby == null:
		var menu := _visible_button("CommercialMenuButton")
		if not _loop_control_live(menu) or not await _loop_click(menu, "mode_idle_header_menu_" + stage):
			_fail(stage + ": the original header did not reopen the idle menu")
			return false
		header_used = true
		await _frames(6)
		lobby = _mode_lobby()
	if not _mode_expect(is_instance_valid(lobby), stage + ": actual idle menu has reopened"):
		return false
	var opener := lobby.call("get_action_button", previous_action) as Button
	var flow_phase := str(_flow.call("runtime_phase"))
	var owner_phase := str(_runtime.call("phase"))
	var focused := is_instance_valid(opener) and root.gui_get_focus_owner() == opener
	_mode_stages.append({"stage": stage + "_returned_to_idle_lobby", "lobby": str(lobby.get_path()), "previous_action": previous_action, "opener": str(opener.get_path()) if is_instance_valid(opener) else "", "opener_focused": focused, "header_used": header_used, "flow_phase": flow_phase, "owner_phase": owner_phase})
	return _mode_expect(focused and _loop_control_live(opener) and flow_phase == "idle" and owner_phase == "idle", stage + ": real Close returned to its live originating lobby action with no game started")


func _mode_check_setup(expected_mode: String, stage: String) -> bool:
	var option := _screen.find_child("StandardEconomicModeOption", true, false) as OptionButton
	var hint := _screen.find_child("StandardEconomicModeHint", true, false) as Label
	var persistence := _screen.find_child("PersistenceNotice", true, false) as Label
	var start := _visible_button("StartConfiguredButton")
	if not _mode_expect(option != null and hint != null and persistence != null and start != null, stage + ": original confirmation and explicit mode controls exist"):
		return false
	if not _mode_expect(option.item_count == 2 and option.get_item_metadata(0) is String and option.get_item_metadata(1) is String and option.get_item_metadata(0) == "legacy" and option.get_item_metadata(1) == ModeProfile.PROFILE_ID and option.get_item_metadata(option.selected) == expected_mode, stage + ": native metadata selection and legacy default are exact"):
		return false
	if not _mode_expect(_loop_control_live(option) and _loop_control_live(start) and _mode_readable_label(hint) and _mode_readable_label(persistence), stage + ": mode option, complete hint, persistence notice and Start remain inside viewport and clipping ancestors"):
		return false
	var candidate := expected_mode == ModeProfile.PROFILE_ID
	if not _mode_expect((hint.text.contains("仅支持新局") and hint.text.contains("本局目标") and hint.tooltip_text.contains("GDP不直接判胜") and persistence.text == "候选仅支持新局；暂不支持中途保存/读取。") if candidate else (hint.text.contains("基础经济") and hint.text.contains("区域完整度") and not persistence.text.contains("候选")), stage + ": player explanation preserves real terminal semantics and unsupported Save/Load"):
		return false
	if not _mode_expect(str(_runtime.get("_v076_commodity_policy")) == "legacy_facility_proxy" and _runtime.get("_v076_commodity_core") == null and _runtime.get("_v076_commodity_bridge") == null and str(_runtime.call("phase")) == "idle", stage + ": changing UI draft does not activate the economy or mutate gameplay"):
		return false
	_mode_stages.append({"stage": stage, "selected_metadata": expected_mode, "actual_hint": hint.text, "hint_tooltip": hint.tooltip_text, "persistence_notice": persistence.text, "mode_rect": option.get_global_rect(), "hint_rect": hint.get_global_rect(), "hint_line_count": hint.get_line_count(), "hint_visible_line_count": hint.get_visible_line_count(), "start_rect": start.get_global_rect(), "checks_are_geometry_not_visual_acceptance": true})
	return true


func _mode_readable_label(label: Label) -> bool:
	if label == null or not label.is_visible_in_tree() or label.visible_characters != -1:
		return false
	var rect := label.get_global_rect()
	if not rect.has_area() or not root.get_visible_rect().encloses(rect) or label.get_visible_line_count() != label.get_line_count():
		return false
	var parent := label.get_parent()
	while parent != null:
		if parent is Control and (parent as Control).clip_contents and not (parent as Control).get_global_rect().encloses(rect):
			return false
		parent = parent.get_parent()
	return true


func _mode_check_save_load_gates(lobby: Control, stage: String) -> bool:
	var save := _screen.find_child("SaveButton", true, false) as Button
	var notice := _screen.find_child("SaveNotice", true, false) as Label
	var load_button := lobby.call("get_load_run_button") as Button if lobby.has_method("get_load_run_button") else null
	if not _mode_expect(save != null and not save.visible and save.disabled and notice != null and not notice.visible, stage + ": unsupported in-match Save UI remains hidden and disabled"):
		return false
	if not _mode_expect(load_button != null and load_button.disabled and not load_button.visible, stage + ": lobby Load remains hidden and disabled without a compatible player save"):
		return false
	_mode_stages.append({"stage": stage, "save_visible": save.visible, "save_disabled": save.disabled, "load_disabled": load_button.disabled, "actual_load_tooltip": load_button.tooltip_text, "player_Save_Load_exercised": false})
	return true


func _mode_check_reason_constants() -> bool:
	var constants := (_screen.get_script() as Script).get_script_constant_map()
	var mapping: Variant = constants.get("STANDARD_ECONOMIC_PLAYER_REASONS")
	if not _mode_expect(mapping is Dictionary, "actual current Screen script contains finite candidate reason map"):
		return false
	for reason in ["standard_commodity_mode_invalid", "standard_commodity_candidate_cannot_mix_chapter", "standard_commodity_candidate_setup_invalid"]:
		var message: Variant = (mapping as Dictionary).get(reason)
		if not _mode_expect(message is String and str(message).contains("候选") and not str(message).contains(reason), "current native candidate rejection reason has Chinese player text: " + reason):
			return false
		_mode_reason_map[reason] = message
	# A closed two-option GUI cannot legitimately generate these illegal inputs.
	# The pure contract test covers rejection; this leaf never tampers metadata.
	return true


func _mode_start_and_observe(native: bool, stage: String) -> bool:
	var intent_start := _mode_intents.size()
	if not await _loop_start_normal_game(true):
		return false
	if not await _mode_wait_ready(stage):
		return false
	if not await _loop_set_speed("PauseButton", 0):
		_fail(stage + ": original Pause control did not acknowledge normal GUI input")
		return false
	if not await _mode_wait_ready(stage + "_paused"):
		return false
	var expected_parameters: Dictionary = {"player_count": 4, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
	if native:
		expected_parameters["standard_economic_mode"] = ModeProfile.PROFILE_ID
	var starts: Array[Dictionary] = []
	for index in range(intent_start, _mode_intents.size()):
		starts.append(_mode_intents[index])
	if not _mode_expect(starts.size() == 1 and (starts[0].parameters as Dictionary) == expected_parameters, stage + ": exactly one actual GUI Start sends the original six map/seat parameters plus only explicit native enum"):
		return false
	var chapter := _runtime.call("chapter_runtime_setup_snapshot") as Dictionary
	if not _mode_expect(chapter.get("chapter_id") == "" and chapter.get("match_victory_policy") == "unchanged_runtime_default" and chapter.get("standard_match_rules_changed") == false, stage + ": no gameplay chapter or chapter terminal override is active"):
		return false
	var players := _runtime.call("player_ids") as Array
	var map := _runtime.get("_map_genesis_receipt") as Dictionary
	var request := map.get("request", {}) as Dictionary
	if not _mode_expect(players.size() == 4 and int(_runtime.get("_seed")) == 900626424 and map.get("accepted") == true and int(map.get("map_seed", -1)) == 900626424 and int(map.get("region_count", -1)) == 16 and request.get("geography_complexity") == "STANDARD" and request.get("land_ocean_profile") == "BALANCED", stage + ": real Owner/map genesis retain normal UI map and seat configuration"):
		return false
	var victory_target := int(_runtime.call("_victory_target"))
	if not _mode_expect(victory_target == maxi(6, players.size() * 2) and str(_runtime.call("_runtime_victory_condition_id")) == "v075.public_facility_network_threshold", stage + ": original dynamic facility target and victory condition remain unchanged"):
		return false
	var dto := _flow.call("local_commodity_display_snapshot") as Dictionary
	var witness: Dictionary = {"stage": stage, "Main": _application.get_instance_id(), "Flow": _flow.get_instance_id(), "Owner": _runtime.get_instance_id(), "phase": _runtime.call("phase"), "expected_native": native, "actual_policy": _runtime.get("_v076_commodity_policy"), "actual_Core_valid": is_instance_valid(_runtime.get("_v076_commodity_core")), "actual_Bridge_valid": is_instance_valid(_runtime.get("_v076_commodity_bridge")), "actual_session_nonempty": not str(_runtime.get("_v076_commodity_session")).is_empty(), "actual_enabled": _runtime.call("_v076_commodity_enabled"), "chapter_setup": chapter, "accepted_start_parameters": starts[0].parameters, "dynamic_standard_victory_target": victory_target, "map_scalars": {"accepted": map.get("accepted"), "map_seed": map.get("map_seed"), "region_count": map.get("region_count"), "map_id": map.get("map_id"), "map_fingerprint": map.get("map_fingerprint")}}
	_mode_runs.append(witness)
	if native:
		return await _mode_check_native(dto, witness)
	return _mode_check_legacy(dto, witness)


func _mode_wait_ready(stage: String) -> bool:
	var deadline := ModeReady.phase_deadline(self, _mode_readiness, "submission")
	var observed := ModeReady.observe(self, "submission", deadline)
	ModeReady.note(_mode_readiness, stage + "_entry", observed)
	while Time.get_ticks_msec() < deadline and not bool(observed.get("ready", false)):
		if not bool(observed.get("binding_ready", false)) or not bool(observed.get("fault_free", false)) or str(_runtime.call("phase")) in ["failed", "settled"]:
			break
		await process_frame
		observed = ModeReady.observe(self, "submission", deadline)
	var ok := Time.get_ticks_msec() < deadline and bool(observed.get("ready", false))
	ModeReady.note(_mode_readiness, stage + ("_ready" if ok else "_failed"), observed)
	return _mode_expect(ok, stage + ": actual fixed getters show fully published same Main/Flow/Owner submission, no hold/pending/fault")


func _mode_visible_owner_tooltip(node: Node) -> Label:
	if node is Label:
		var label := node as Label
		if label.get_window() is PopupPanel and label.get_window().visible and label.is_visible_in_tree() and str(label.theme_type_variation).contains("Tooltip"):
			return label
	for child in node.get_children(true):
		var found := _mode_visible_owner_tooltip(child)
		if found != null:
			return found
	return null


func _mode_hover_owner_feedback(tab: Control, witness: Dictionary) -> String:
	var record := {"target":str(tab.get_path()), "label_source":tab.tooltip_text, "locale":TranslationServer.get_locale(), "raw": "", "image":{}}
	witness["own_native_tab_hover"] = record
	if not _loop_control_live(tab):
		return ""
	var initial_intents := _mode_intents.size()
	var initial_receipts := _loop_receipts.size()
	var point := tab.get_global_rect().get_center()
	_push_mouse_motion(Vector2(4, 4), Vector2.ZERO)
	await _frames(3)
	_push_mouse_motion(point, Vector2.ZERO)
	await _frames(2)
	var hit_before := root.gui_get_hovered_control() == tab
	var deadline := Time.get_ticks_msec() + 2200
	var tip: Label
	while Time.get_ticks_msec() < deadline:
		tip = _mode_visible_owner_tooltip(root)
		if tip != null and tip.text == tab.tooltip_text:
			break
		await create_timer(0.06).timeout
	await RenderingServer.frame_post_draw
	tip = _mode_visible_owner_tooltip(root)
	var actual := ""
	if tip != null:
		var popup := tip.get_window()
		actual = tip.tr(tip.text) if tip.can_auto_translate() else tip.text
		var popup_rect := Rect2(Vector2(popup.position), Vector2(popup.size))
		if not popup.is_embedded():
			popup_rect.position -= Vector2(root.position)
		var font := tip.get_theme_font("font")
		var px := tip.get_theme_font_size("font_size")
		var layout := tip.get_theme_stylebox("normal")
		var available := tip.size - layout.get_minimum_size()
		var lines := actual.split("\n")
		var width := 0.0
		for line: String in lines:
			width = maxf(width, font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
		record.merge({"raw":tip.text, "actual":actual,"popup":str(popup.get_path()),"target_under_pointer":root.gui_get_hovered_control() == tab,"popup_in_root":root.get_visible_rect().encloses(popup_rect),"popup_rect":popup_rect,"label_size":tip.size,"text_space":available,"word_width":width,"lines":tip.get_line_count(),"visible_lines":tip.get_visible_line_count(),"point":point,"frame":Engine.get_process_frames(),"intents_before":initial_intents,"intents_after":_mode_intents.size(),"receipts_before":initial_receipts,"receipts_after":_loop_receipts.size()}, true)
		if _mode_stills_enabled:
			var image := popup.get_texture().get_image()
			var filename := _capture_root.path_join("own-goods-tab-tooltip.png")
			if image != null and image.get_size() == popup.size and not FileAccess.file_exists(filename) and image.save_png(filename) == OK:
				record.image = {"path":filename,"sha256":FileAccess.get_sha256(filename),"width":image.get_width(),"height":image.get_height()}
		record["source_hit_before_popup"] = hit_before
		if not hit_before or not record.popup_in_root or tip.get_line_count() != tip.get_visible_line_count() or width > available.x + 1.0 or actual != tab.tooltip_text or (_mode_stills_enabled and record.image.is_empty()) or _mode_intents.size() != initial_intents or _loop_receipts.size() != initial_receipts:
			actual = ""
	_push_mouse_motion(Vector2(4, 4), Vector2.ZERO)
	await _frames(2)
	return actual


func _mode_check_native(dto: Dictionary, witness: Dictionary) -> bool:
	var viewer := str(_runtime.call("local_player_id"))
	var economy := dto.get("commodity_economy", {}) as Dictionary
	if not _mode_expect(witness.actual_policy == ModeProfile.PROFILE_ID and witness.actual_Core_valid and witness.actual_Bridge_valid and witness.actual_session_nonempty and witness.actual_enabled, "actual standard candidate activation uses native policy/Core/Bridge only after real Start"):
		return false
	if not _mode_expect(dto.size() == 8 and dto.get("accepted") == true and dto.get("viewer_id") == viewer and economy.get("accepted") == true and economy.get("owner_id") == viewer and economy.get("economic_policy") == ModeProfile.PROFILE_ID and economy.get("profile_id") == ModeProfile.PROFILE_ID and economy.get("session_id") == dto.get("session_id"), "actual narrow display DTO is native, session-bound and local-owner filtered"):
		return false
	var inventory := economy.get("inventory", {}) as Dictionary
	if not _mode_expect(inventory.get("accepted") == true and inventory.get("owner_id") == viewer and inventory.get("cards") is Array and (inventory.cards as Array).is_empty() and int(inventory.get("free_slots", -1)) == 5, "native new-run inventory starts empty with the original independent five commodity slots"):
		return false
	for count in ["owned_count", "available_count", "escrow_count", "opening_count", "acquired_count", "installed_count", "external_removed_count"]:
		if not _mode_expect(inventory.get(count) is int and int(inventory[count]) == 0, "no runtime commodity injection in native genesis: " + count):
			return false
	var counts: Dictionary = {}
	for field in ["installations", "stocks", "sale_receipts", "locks", "warehouse_buffers", "warehouse_rates", "transfer_receipts"]:
		var values: Variant = economy.get(field)
		if not _mode_expect(values is Array and (values as Array).is_empty(), "own native genesis has no private installation/stock/sale/escrow fixtures: " + field):
			return false
		counts[field] = (values as Array).size()
	for field in ["completed_gdp_milli", "gdp_totals_milli"]:
		var gdp: Variant = economy.get(field)
		if not _mode_expect(gdp is Dictionary and (gdp as Dictionary).size() == ModeProfile.COLORS.size(), "native own GDP retains the six-color contract: " + field):
			return false
		for color in ModeProfile.COLORS:
			if not _mode_expect((gdp as Dictionary).get(color) is int and int((gdp as Dictionary)[color]) == 0, "actual empty native genesis GDP starts at zero: " + field + "/" + color):
				return false
	var screen_dto := _screen.get("_v075_snapshot") as Dictionary
	var screen_economy := screen_dto.get("commodity_economy", {}) as Dictionary
	if not _mode_expect(screen_economy.get("owner_id") == viewer and screen_economy.get("profile_id") == ModeProfile.PROFILE_ID and screen_economy.get("session_id") == dto.get("session_id"), "visible Screen commodity summary is bound to this actual own DTO and session"):
		return false
	var label := _screen.find_child("CommodityHandPreviewLabel", true, false) as Label
	var tab := _screen.get_node("%CommodityHandTabButton") as Button
	var compact := _mode_size.x < 1180 or _mode_size.y < 820
	var is_en := TranslationServer.get_locale().get_slice("_", 0) == "en"
	var marker := "Goods economy" if is_en else "商品经济候选"
	var summary := "Your Industry · Prod 0 / Demand 0 · Stock 0.00 / Sold 0.00" if is_en else "己方工业：生产0项／需求0项｜存0.00／已售0.00"
	var detail := "Your Industry · Production sites 0, demand sites 0\nStock 0.00 · Produced 0.00 · Sold 0.00\nCurrent GDP 0.00 · GDP from all sales 0.00\nGoods move automatically along valid routes. No manual release." if is_en else "己方工业｜生产配置0项，需求配置0项\n现存商品0.00件，累计生产0.00件，累计售出0.00件\n当前GDP 0.00；累计销售贡献 0.00 GDP\n产销与仓库出入按已有合法路线自动进行；没有手动放货操作。"
	var expected := detail
	var surface: Control = label
	if compact:
		surface = tab
		var nav := "Open your goods inventory to see your goods cards." if is_en else "打开商品库存；牌面详情只在库存页显示"
		expected = nav + "\n" + marker + "\n" + detail
	witness["own_feedback_before_assertion"] = {"locale":TranslationServer.get_locale(), "source":"goods_tab" if compact else "visible_preview", "label":label.text, "preview_visible":label.is_visible_in_tree(), "tab":tab.text,"tooltip":surface.tooltip_text, "expected":expected}
	var visible_feedback := await _mode_hover_owner_feedback(surface,witness)
	var mounted_ok := (not label.is_visible_in_tree() and tab.is_visible_in_tree()) if compact else (_mode_readable_label(label) and label.text.contains(marker) and label.text.contains(summary))
	if not _mode_expect(mounted_ok and visible_feedback == expected and not visible_feedback.is_empty(), "actual empty own DTO yields readable finite production/demand/stock/sales feedback without invented release or cash"):
		return false
	if not compact:
		visible_feedback = label.text + "\n" + visible_feedback
	for player in _runtime.call("player_ids") as Array:
		if str(player) != viewer and not _mode_expect(not visible_feedback.contains(str(player)), "visible own feedback does not disclose opponent identity: " + str(player)):
			return false
	witness["own_empty_inventory_counts"] = counts
	witness["native_inventory_free_slots"] = inventory.free_slots
	witness["own_feedback_actual_text"] = tab.text if compact else label.text
	witness["own_feedback_actual_tooltip"] = surface.tooltip_text
	witness["own_feedback_rect"] = surface.get_global_rect()
	witness["privacy_scope"] = "actual empty genesis DTO and own feedback; populated warehouse/receipt privacy is separate contract/route QA"
	return true


func _mode_check_legacy(dto: Dictionary, witness: Dictionary) -> bool:
	if not _mode_expect(witness.actual_policy == "legacy_facility_proxy" and not witness.actual_Core_valid and not witness.actual_Bridge_valid and not witness.actual_session_nonempty and not witness.actual_enabled and dto.is_empty(), "ordinary fresh standard uses legacy policy with no native Core/Bridge/session or display DTO"):
		return false
	var owner_dto := _runtime.call("local_commodity_display_snapshot") as Dictionary
	if not _mode_expect(owner_dto.is_empty(), "legacy Owner narrow getter cannot retain the previous native commodity state"):
		return false
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var economy := snapshot.get("commodity_economy", {}) as Dictionary
	var label := _screen.find_child("CommodityHandPreviewLabel", true, false) as Label
	return _mode_expect(economy.is_empty() and label != null and not label.text.contains("商品经济候选") and label.tooltip_text.is_empty() and not label.text.contains("Goods economy") and not str((_screen.get_node("%CommodityHandTabButton") as Button).tooltip_text).contains("Goods economy") and not str((_screen.get_node("%CommodityHandTabButton") as Button).tooltip_text).contains("商品经济候选"), "fresh ordinary visible commodity panel drops the prior native marker and private tooltip")


func _mode_on_intent(intent: Dictionary) -> void:
	if str(intent.get("intent_kind", "")) != "new_game.start":
		return
	var parameters := intent.get("parameters", {}) as Dictionary
	_mode_intents.append({"intent_id": intent.get("intent_id"), "intent_kind": "new_game.start", "parameters": parameters.duplicate(false), "observed_real_Screen_signal_only": true, "authority_writes": 0})


func _loop_on_receipt(receipt: Dictionary) -> void:
	# Retain only scalar application acknowledgement; no full world/card/map dump.
	_loop_receipts.append({"intent_id": receipt.get("intent_id"), "intent_kind": receipt.get("intent_kind"), "accepted": receipt.get("accepted"), "reason_code": receipt.get("reason_code")})
	if _loop_receipts.size() > 64:
		_loop_receipts.pop_front()


func _loop_on_resolution(_receipt: Dictionary) -> void:
	pass


func _loop_on_settlement(_receipt: Dictionary) -> void:
	_fail("this bounded new-run GUI probe must not reach a match settlement")


func _loop_on_combat_cue(_cue: Dictionary) -> void:
	pass


func _mode_save_still(filename: String, stage: String) -> void:
	if not _mode_stills_enabled or not _failures.is_empty() or _mode_stills.size() >= 3:
		return
	if not await _mode_wait_exact_dimensions(stage + "_before_renderer_PNG"):
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var image_size := Vector2i(image.get_size()) if image != null else Vector2i.ZERO
	var png_exact := image != null and not image.is_empty() and image_size == _mode_size and root.size == _mode_size and root.get_visible_rect().size == Vector2(_mode_size)
	if _mode_dimensions.size() < 16:
		_mode_dimensions.append({"stage": stage, "kind": "strict_actual_renderer_PNG_dimensions_before_save", "requested": [_mode_size.x, _mode_size.y], "actual_Window_size": [root.size.x, root.size.y], "actual_root_viewport_size": [root.get_visible_rect().size.x, root.get_visible_rect().size.y], "actual_PNG_size": [image_size.x, image_size.y], "exact": png_exact, "pixel_readbacks": 1, "image_resized_or_resampled": false})
	if not _mode_expect(png_exact, stage + ": this actual PNG and native Window/root viewport all exactly match the requested dimensions; no resampling"):
		return
	var path := _capture_root.path_join(filename)
	if image == null or FileAccess.file_exists(path) or image.save_png(path) != OK:
		_fail("cannot save unique bounded actual viewport PNG: " + stage)
		return
	_mode_stills.append({"stage": stage, "path": path, "sha256": FileAccess.get_sha256(path), "width": image.get_width(), "height": image.get_height(), "real_renderer_still": true, "requested_width": _mode_size.x, "requested_height": _mode_size.y, "strict_dimensions_verified": true, "image_resized_or_resampled": false, "animation_or_FPS_evidence": false})


func _mode_expect(condition: bool, message: String) -> bool:
	_mode_checks += 1
	if condition:
		_mode_passed += 1
	else:
		_fail(message)
	return condition


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if bool(_mode_source_before.get("valid", false)):
		_mode_source_after = _mode_bind_sources()
		_mode_expect(bool(_mode_source_after.get("valid", false)) and _mode_source_after.get("sha256") == _mode_source_before.get("sha256") and _mode_source_after.get("rows") == _mode_source_before.get("rows"), "all current production/harness sources and default flags remain exactly unchanged after scoped GUI probe")
	if not _failures.is_empty():
		_mode_status = "FAIL"
	var manifest: Dictionary = {
		"schema": "V076NaturalStandardCommodityModeGUIV1", "status": _mode_status,
		"scope": "explicit standard candidate new-run GUI, ordinary reset/isolation, empty own DTO, actual visible commodity right-click named SKU with complete derived60/native versus free inventory merge/legacy, plus the original Catalog10 source check, normal close and strict native Window/root viewport/PNG dimensions; no chapter/full-match/warehouse/FPS/fun acceptance",
		"main_scene": MAIN_SCENE, "driver": MODE_SELF, "process_id": OS.get_process_id(), "window_size": _mode_size,
		"checks": _mode_checks, "passed_checks": _mode_passed, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
		"maximum_wall_seconds": 600, "publication_boundary_seconds": 90,
		"current_source_before": _mode_source_before, "current_source_after": _mode_source_after,
		"normal_pointer_input_trace": _input_trace, "observed_actual_gui_start_intents": _mode_intents,
		"application_acknowledgements": _loop_receipts, "stages": _mode_stages, "runs": _mode_runs,
		"explicit_harness_Main_reloads": _mode_reloads, "readonly_GUI_publication_notes": _mode_readiness,
		"strict_actual_dimension_observations": _mode_dimensions,
		"actual_visible_commodity_selection_before_assertions": _mode_detail_selections,
		"actual_visible_commodity_detail_witnesses": _mode_details,
		"right_click_method_provenance": {"source": "tests/v076_natural_planet_first_layout_capture.gd", "source_sha256": "261025FC5F781EEDB9939B1967CDDA96591241E523F5390D31E7A27F149C6B3E", "methods": ["_pf_right_click:639", "_pf_wheel:335", "_pf_verify_real_detail:586-636"], "full_facility_state_hash_copied": false},
		"actual_chinese_reason_constants": _mode_reason_map, "invalid_closed_mode_GUI_inputs_exercised": false,
		"small_actual_viewport_stills": _mode_stills, "frame_readback_count": _mode_stills.size(), "additional_owner_popup_readbacks": 1 if not _mode_runs.is_empty() and not (_mode_runs[0].get("own_native_tab_hover", {}).get("image", {}) as Dictionary).is_empty() else 0,
		"direct_gameplay_commands": 0, "direct_authority_writes": 0, "injected_cards_or_resources": 0,
		"fixture_receipts_or_fake_progress": 0, "player_Save_Load_verified": false, "player_finished_restart_verified": false,
		"visual_acceptance": false, "battle_FPS_verified": false, "human_fun_proven": false,
		"limitations": ["Chinese reason mapping is read from current production constants; illegal closed-enum inputs belong to the pure contract test", "Detail neutrality uses phase/batch/own narrow DTO/rendered source and receipt markers, not a full authority snapshot/hash", "Raw SharedSushi supply fields may lack authored display text; this R6 requires the authorized public Catalog SKU and historical10 provenance plus the actual native60 or ordinary free-merge use, so empty fallback cannot pass", "Window/root viewport/PNG sizes are strict actual checks; optional PNG disabled means no PNG evidence was collected", "fresh Main step is QA scene reload rather than player Save/Load or terminal menu", "real own DTO privacy check is empty genesis; populated sales/warehouse coverage is separate", "viewport geometry and optional actual PNG are not animation/fluidity or complete visual acceptance", "native gameplay standard terminal remains facility target and facility/assets/seat winner ordering; GDP is not a winner threshold"],
		"failures": _failures,
	}
	var encoded := JSON.stringify(_json_safe(manifest), "\t") + "\n"
	if encoded.to_utf8_buffer().size() > MODE_REPORT_LIMIT:
		_fail("bounded GUI manifest exceeded 192KiB; no report truncation or oversized output")
		_mode_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		var file := FileAccess.open(path, FileAccess.WRITE) if not FileAccess.file_exists(path) else null
		if file == null:
			_fail("cannot persist unique bounded GUI manifest")
			_mode_status = "FAIL"
		else:
			file.store_string(encoded)
			file.close()
	print("V076_NATURAL_STANDARD_COMMODITY_MODE_GUI|status=%s|checks=%d|passed=%d|failures=%d|root=%s|visual=false|FPS=false|fun=false" % [_mode_status, _mode_checks, _mode_passed, _failures.size(), _capture_root])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _mode_status == "PASS" and _failures.is_empty() else 1)
