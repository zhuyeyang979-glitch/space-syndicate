extends "res://tests/v076_temporary_card_detail_layout_20261014.gd"

const ROOT_REPORT_LIMIT := 24 * 1024
const ROOT_CONTROLS := [
	"RootMargin", "RootMargin/Shell", "RootMargin/Shell/Header", "RootMargin/Shell/TrackPanel",
	"RootMargin/Shell/TableArea", "RootMargin/Shell/TargetPanel", "RootMargin/Shell/DockPanel",
	"RootMargin/Shell/DockPanel/DockMargin/DockRows",
	"RootMargin/Shell/DockPanel/DockMargin/DockRows/DockBody",
	"RootMargin/Shell/DockPanel/DockMargin/DockRows/CommandRow",
]

var _root_resize_rows: Array[Dictionary] = []
var _wheel_completion: Dictionary = {}


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 90000
	_loop_phase_budget_ms = 30000
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	_layout_mode = "baseline"
	var requested := _loop_argument("--loop-window", "1280x800")
	_chapter_visual_size = Vector2i(1600, 960) if requested == "1600x960" else Vector2i(1280, 800)
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.begins_with("E:/SpaceSyndicateData/evidence/") or DisplayServer.get_name() == "headless":
		_fail("resize recovery needs a real viewport and a fresh guarded E evidence path")
		_capture_root = ""
		await _finish()
		return
	if FileAccess.file_exists(_capture_root.path_join("manifest.json")) or DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("resize recovery evidence destination unavailable")
		_capture_root = ""
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu() or not await _chapter_start_selected():
		await _finish()
		return
	await _frames(6)
	_detail_state_before = _read_only_state()
	await _exercise_detail_roundtrip()
	_detail_status = "PASS" if _failures.is_empty() else "FAIL"
	await _finish()


func _exercise_detail_roundtrip() -> void:
	var source := _find_actual_own_card()
	if not _detail_expect(is_instance_valid(source), "normal Chapter 1 hand offers an actual own Starter"):
		return
	var face := source.call("card_face") as Control
	if not _detail_expect(await _right_click_actual(face, "normal_readable_detail_before_resize"), "ordinary right click opens the actual reader"):
		return
	await _frames(6)
	var panel := ActualDetail.active_for(source) as PanelContainer
	if not _detail_expect(is_instance_valid(panel) and panel.is_visible_in_tree(), "the current owner has a visible reader"):
		return
	var original_size := root.size
	var original_scale := root.content_scale_size
	_capture_root_layout("cold_requested_size")
	_save_resize_still("cold_requested_size")
	var other := Vector2i(1600, 960) if original_size == Vector2i(1280, 800) else Vector2i(1280, 800)
	root.size = other
	root.content_scale_size = other
	await _frames(10)
	_capture_root_layout("resized_other_size")
	root.size = original_size
	root.content_scale_size = original_scale
	await _frames(10)
	_capture_root_layout("restored_requested_size")
	_save_resize_still("restored_requested_size")
	_detail_expect(root.size == original_size and root.content_scale_size == original_scale, "native viewport and logical size return to the same values")
	_detail_expect(is_instance_valid(panel) and ActualDetail.active_for(source) == panel and root.get_visible_rect().grow(1.0).encloses(panel.get_global_rect()), "the same reader remains visible within the restored viewport")
	if _loop_argument("--verify-detail-wheel", "false") == "true":
		await _verify_real_detail_wheel(panel)
	var commodity := _visible_button("CommodityHandTabButton")
	var general := _visible_button("GeneralHandTabButton")
	if not _detail_expect(is_instance_valid(commodity) and await _loop_click(commodity, "normal_commodity_tab_after_resize"), "ordinary Commodity tab click works after resize"):
		return
	await _frames(6)
	_detail_expect(not is_instance_valid(panel), "the normal tab switch releases the prior detail owner")
	if not _detail_expect(is_instance_valid(general) and await _loop_click(general, "normal_general_tab_after_resize"), "ordinary General tab returns to the owned hand"):
		return
	await _frames(6)
	_detail_expect(is_instance_valid(_find_actual_own_card()), "the rebuilt private hand exposes a live Starter")
	_detail_state_after = _read_only_state()
	_detail_expect(_detail_state_before == _detail_state_after, "reading and resizing preserve the actual hand, assets, queue, objective and progress")
	_capture_root_layout("before_starter_recovery")
	await _layout_legal_recovery_after_close()


func _verify_real_detail_wheel(panel: PanelContainer) -> void:
	var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer
	var body := panel.find_child("ReadableCardDetailBody", true, false) as Label
	if not _detail_expect(is_instance_valid(scroll) and is_instance_valid(body), "the restored reader exposes its body and scroll viewport"):
		return
	var bar := scroll.get_v_scroll_bar()
	var start := scroll.scroll_vertical
	var steps := 0
	if not _detail_expect(float(start) < bar.max_value - bar.page - 2.0, "the restored reader has content below the opening page"):
		return
	while steps < 32 and float(scroll.scroll_vertical) < bar.max_value - bar.page - 2.0:
		var before := scroll.scroll_vertical
		await _wheel_down_actual(scroll)
		steps += 1
		if scroll.scroll_vertical <= before:
			break
	await _frames(3)
	var limit := bar.max_value - bar.page
	var final := scroll.scroll_vertical
	var body_end := body.get_global_rect().end.y
	var viewport_end := scroll.get_global_rect().end.y
	_wheel_completion = {
		"real_input_steps": steps, "start": start, "final": final, "limit": limit,
		"range_max": bar.max_value, "page": bar.page,
		"body_end_y": body_end, "scroll_viewport_end_y": viewport_end,
	}
	_detail_expect(final > start and absf(float(final) - limit) <= 2.0, "real wheel events reach the restored reader's last page")
	_detail_expect(body_end <= viewport_end + 2.0, "the restored reader's final line is within the scroll viewport")
	_save_resize_still("wheel_final_page")


func _capture_root_layout(stage: String) -> void:
	if not is_instance_valid(_screen):
		return
	var controls: Dictionary = {}
	for path: String in ROOT_CONTROLS:
		var control := _screen.get_node_or_null(path) as Control
		if is_instance_valid(control):
			controls[str(control.name)] = _control_layout(control)
	for name: String in ["CommodityHandTabButton", "CurrentActionConfirmButton"]:
		var control := _screen.find_child(name, true, false) as Control
		if is_instance_valid(control):
			controls[name] = _control_layout(control)
	var profile := _screen.get("_layout_profile") as Dictionary
	var content := profile.get("content_rect", Rect2()) as Rect2
	_root_resize_rows.append({
		"stage": stage, "viewport": _resize_rect(root.get_visible_rect()), "profile_content": _resize_rect(content),
		"controls": controls,
	})


func _control_layout(control: Control) -> Dictionary:
	var minimum := control.get_combined_minimum_size()
	var custom := control.custom_minimum_size
	return {
		"rect": _resize_rect(control.get_global_rect()),
		"combined_minimum": [minimum.x, minimum.y], "custom_minimum": [custom.x, custom.y],
		"visible": control.is_visible_in_tree(),
	}


func _resize_rect(rect: Rect2) -> Array[float]:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func _save_resize_still(stage: String) -> void:
	if not OS.get_cmdline_args().has("--readability-stills=true") and not OS.get_cmdline_user_args().has("--readability-stills=true"):
		return
	var path := _capture_root.path_join("actual-%s.png" % stage)
	if not path.begins_with("E:/SpaceSyndicateData/evidence/") or FileAccess.file_exists(path):
		_fail("resize comparison screenshot path differs")
		return
	var image := root.get_texture().get_image()
	if image == null or image.get_size() != root.size or image.save_png(path) != OK:
		_fail("resize comparison screenshot could not be recorded")


func _finish() -> void:
	if _finished:
		return
	var cold: Dictionary = {}
	var restored: Dictionary = {}
	for row: Dictionary in _root_resize_rows:
		if row["stage"] == "cold_requested_size":
			cold = row
		elif row["stage"] == "restored_requested_size":
			restored = row
	var same_width := false
	var expected_width := 0.0
	if not cold.is_empty() and not restored.is_empty():
		var before := (cold["controls"] as Dictionary).get("RootMargin", {}) as Dictionary
		var after := (restored["controls"] as Dictionary).get("RootMargin", {}) as Dictionary
		if not before.is_empty() and not after.is_empty():
			expected_width = maxf(float(restored["profile_content"][2]), float(after["combined_minimum"][0]))
			same_width = absf(float(before["rect"][2]) - float(after["rect"][2])) <= 1.0 \
				and absf(float(after["rect"][2]) - expected_width) <= 1.0 \
				and absf(float(before["rect"][0]) - float(after["rect"][0])) <= 1.0
	var assert_refit := OS.get_cmdline_args().has("--assert-viewport-refit=true") or OS.get_cmdline_user_args().has("--assert-viewport-refit=true")
	if assert_refit:
		_detail_expect(same_width, "restored root width returns to the actual cold profile and respects its current combined minimum")
		_detail_expect(bool(_layout_recovery.get("accepted", false)), "real Starter Confirm accepts after resize and detail close")
	if not _capture_root.is_empty():
		var report := {
			"schema": "V076CardDetailRootResizeV1", "driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"scope": "normal detail open, native resize, ordinary tab clicks and legal Starter Confirm",
			"assert_refit": assert_refit, "same_expected_width": same_width, "restored_expected_width": expected_width,
			"stages": _root_resize_rows, "wheel_completion": _wheel_completion,
		}
		var path := _capture_root.path_join("root-resize-proof.json")
		var encoded := JSON.stringify(report) + "\n"
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > ROOT_REPORT_LIMIT:
			_fail("bounded root resize evidence cannot be persisted")
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				_fail("root resize evidence path unavailable")
			else:
				file.store_string(encoded)
				file.close()
	await super._finish()
