extends "res://tests/v076_temporary_card_detail_layout_20261014.gd"

## E-only draft. Root may install a new test through its approved MCP path.
## Reuses the parent's actual GUI routes and assertions without changing them.
## Run --layout-mode=baseline and do not pass --layout-skip-resize=true.
## No production mutation, authority command, physical input, or pixel polling.
const ROOT_WIDTH_OBSERVER_MAX_BYTES := 131072
const ROOT_WIDTH_OBSERVER_MAX_CONTROLS := 128
const ROOT_WIDTH_OBSERVER_MAX_DEPTH := 7
const ROOT_WIDTH_OBSERVER_KEEP_ROWS := 20
const ROOT_WIDTH_SCREEN_PATH := "res://scripts/ui/v075/v075_sample_game_screen.gd"
var _root_width_samples: Array[Dictionary] = []
var _root_width_clicks: Array[Dictionary] = []
var _root_width_observer_written := false
var _root_width_extra_stills := 0


func _layout_measure_geometry(panel: PanelContainer, hand: Control, stage: String, require_compact_gain := true) -> void:
	super._layout_measure_geometry(panel, hand, stage, require_compact_gain)
	_root_width_sample(stage, true)
	if stage == "restored_requested_size" and _loop_argument("--root-resize-still", "false") == "true":
		_small_still("actual_root_after_resize")


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	var observed_target := is_instance_valid(control) and str(control.name) in ["CommodityHandTabButton", "CurrentActionConfirmButton"]
	var before: Dictionary = _root_width_control_row(control) if observed_target else {}
	if observed_target:
		_root_width_sample("before_actual_click:" + purpose)
	var accepted := await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	if observed_target:
		_root_width_clicks.append({"purpose": purpose, "before": before, "normal_gui_click_returned": accepted, "after": _root_width_control_row(control), "authority_command_added_by_observer": false})
	return accepted


func _root_width_control_row(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {"available": false}
	var rect := control.get_global_rect()
	var viewport := root.get_visible_rect()
	var geometry_enclosed := rect.has_area() and viewport.encloses(rect)
	var clipped_by: Array[String] = []
	var cursor: Node = control.get_parent()
	while cursor != null:
		if cursor is Control and (cursor as Control).clip_contents and not (cursor as Control).get_global_rect().encloses(rect):
			geometry_enclosed = false
			clipped_by.append(str(cursor.get_path()))
		cursor = cursor.get_parent()
	return {
		"available": true,
		"path": str(control.get_path()),
		"class": control.get_class(),
		"visible_in_tree": control.is_visible_in_tree(),
		"rect": _json_safe(rect),
		"position": _json_safe(control.position),
		"size": _json_safe(control.size),
		"combined_minimum_size": _json_safe(control.get_combined_minimum_size()),
		"intrinsic_minimum_size": _json_safe(control.get_minimum_size()),
		"custom_minimum_size": _json_safe(control.custom_minimum_size),
		"geometry_entirely_enclosed_ignoring_disabled": geometry_enclosed,
		"entire_control_live": _loop_control_live(control),
		"button_disabled": (control as BaseButton).disabled if control is BaseButton else false,
		"clip_contents": control.clip_contents,
		"clipped_by": clipped_by,
		"horizontal_size_flags": control.size_flags_horizontal,
		"vertical_size_flags": control.size_flags_vertical,
	}


func _root_width_primary_minimum_sources(root_margin: Control) -> Dictionary:
	if not is_instance_valid(root_margin):
		return {"available": false, "rows": []}
	# Bounded structural breadth-first observation; no card text/DTO/payload is
	# read. The source rows state actual minima, not a guessed causal diagnosis.
	var pending: Array[Dictionary] = [{"node": root_margin, "depth": 0}]
	var scanned := 0
	var rows: Array[Dictionary] = []
	while not pending.is_empty() and scanned < ROOT_WIDTH_OBSERVER_MAX_CONTROLS:
		var work: Dictionary = pending.pop_front()
		var node := work.get("node") as Node
		var depth := int(work.get("depth", 0))
		if not is_instance_valid(node):
			continue
		if node is Control:
			scanned += 1
			var control := node as Control
			var child_min_sum := 0.0
			var child_min_max := 0.0
			var visible_control_children := 0
			for child: Node in control.get_children():
				if child is Control and (child as Control).is_visible_in_tree():
					var child_width := (child as Control).get_combined_minimum_size().x
					child_min_sum += child_width
					child_min_max = maxf(child_min_max, child_width)
					visible_control_children += 1
			rows.append({"path": str(node.get_path()), "parent_path": str(node.get_parent().get_path()) if is_instance_valid(node.get_parent()) else "", "class": node.get_class(), "structural_depth": depth, "visible_in_tree": control.is_visible_in_tree(), "current_width": control.size.x, "minimum_width": control.get_combined_minimum_size().x, "intrinsic_minimum_width": control.get_minimum_size().x, "custom_minimum_width": control.custom_minimum_size.x, "visible_direct_control_children": visible_control_children, "visible_child_minimum_width_sum": child_min_sum, "visible_child_minimum_width_max": child_min_max, "hbox_separation": control.get_theme_constant("separation") if control is HBoxContainer else 0})
		if depth >= ROOT_WIDTH_OBSERVER_MAX_DEPTH:
			continue
		for child: Node in node.get_children():
			if pending.size() + scanned >= ROOT_WIDTH_OBSERVER_MAX_CONTROLS:
				break
			pending.append({"node": child, "depth": depth + 1})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["minimum_width"]) > float(b["minimum_width"]))
	if rows.size() > ROOT_WIDTH_OBSERVER_KEEP_ROWS:
		rows.resize(ROOT_WIDTH_OBSERVER_KEEP_ROWS)
	return {"available": true, "control_rows_scanned": scanned, "scan_capped": not pending.is_empty(), "max_depth": ROOT_WIDTH_OBSERVER_MAX_DEPTH, "rows_sorted_by_actual_combined_minimum_width": rows, "interpretation": "HBox child widths and separation may add together; these observations do not prove one child caused the outer minimum."}


func _root_width_sample(stage: String, include_minimum_sources := false) -> void:
	if not is_instance_valid(_screen) or _root_width_samples.size() >= 12:
		return
	var root_margin := _screen.get_node_or_null("RootMargin") as Control
	var profile := _screen.get("_layout_profile") as Dictionary
	var named: Dictionary = {}
	for name in ["CommodityHandTabButton", "GeneralHandTabButton", "CurrentActionConfirmButton", "TargetPanel", "HandScroll", "TrackPanel", "PublicArrangementDrawerHandle"]:
		named[name] = _root_width_control_row(_screen.find_child(name, true, false) as Control)
	var entry: Dictionary = {
		"stage": stage,
		"wall_msec": Time.get_ticks_msec() - _started_msec,
		"viewport": _json_safe(root.get_visible_rect()),
		"window_size": _json_safe(root.size),
		"content_scale_size": _json_safe(root.content_scale_size),
		"layout_content_rect": _json_safe(profile.get("content_rect", Rect2())),
		"root_margin": _root_width_control_row(root_margin),
		"shell": _root_width_control_row(_screen.get_node_or_null("RootMargin/Shell") as Control),
		"named_controls": named,
	}
	if is_instance_valid(root_margin):
		entry["actual_minimum_exceeds_viewport_width"] = root_margin.get_combined_minimum_size().x > root.get_visible_rect().size.x + 1.0
		entry["current_width_exceeds_actual_minimum"] = root_margin.size.x > root_margin.get_combined_minimum_size().x + 1.0
	if include_minimum_sources:
		entry["primary_minimum_sources"] = _root_width_primary_minimum_sources(root_margin)
	_root_width_samples.append(entry)


func _root_width_hidden_hand_result() -> Dictionary:
	for item: Dictionary in _layout_lifecycle:
		if str(item.get("case", "")) != "whole_hand_visibility":
			continue
		var passed := bool(item.get("closed", false)) and bool(item.get("open_blocked", false)) and bool(item.get("ui_only_mutation_restored", false))
		return {"covered": true, "status": "PASS" if passed else "FAIL", "closed_when_hand_hidden": bool(item.get("closed", false)), "hidden_hand_open_blocked": bool(item.get("open_blocked", false)), "ui_mutation_restored": bool(item.get("ui_only_mutation_restored", false)), "natural_player_gesture": false, "authority_write": false, "parent_baseline_exemption_is_not_a_privacy_pass": true, "detail_source_is_intentionally_restored_original_not_modified_by_this_scope": true}
	return {"covered": false, "status": "NOT_COVERED", "parent_baseline_exemption_is_not_a_privacy_pass": true}


func _finish() -> void:
	if _finished or _root_width_observer_written:
		return
	_root_width_observer_written = true
	_root_width_sample("final_before_parent_finish")
	var hidden := _root_width_hidden_hand_result()
	var parent_passed := _failures.is_empty() and _detail_status == "PASS"
	var mode_ok := _layout_mode == "baseline" and _loop_argument("--layout-skip-resize", "false") != "true"
	var observer := {
		"schema": "V076RootWidthReadOnlyObserverV1",
		"scope": "temporary_outer_screen_width_experiment_with_original_detail",
		"requested_window": _json_safe(_chapter_visual_size),
		"required_driver_mode_and_resize_coverage_valid": mode_ok,
		"parent_gui_assertions_status": "PASS" if parent_passed else "FAIL",
		"hidden_hand_privacy_check": hidden,
		"combined_status": "PASS" if parent_passed and mode_ok and str(hidden.get("status", "")) == "PASS" else "FAIL",
		"parent_baseline_exit_code_alone_does_not_cover_hidden_hand_privacy": true,
		"source_hashes": {
			"screen_disk": FileAccess.get_sha256(ROOT_WIDTH_SCREEN_PATH).to_upper(),
			"screen_loaded": (_screen.get_script() as Script).source_code.sha256_text().to_upper() if is_instance_valid(_screen) else "",
			"detail_disk": FileAccess.get_sha256("res://scripts/ui/v076/v076_readable_card_detail.gd").to_upper(),
			"detail_loaded": (ActualDetail as Script).source_code.sha256_text().to_upper(),
		},
		"samples": _root_width_samples,
		"actual_target_click_observations": _root_width_clicks,
		"reading_lifecycle": _layout_lifecycle,
		"legal_target_recovery_after_close": _layout_recovery,
		"failures": _failures,
		"pixel_readback_added_by_observer": _root_width_extra_stills,
		"direct_gameplay_commands_added_by_observer": 0,
		"direct_authority_writes_added_by_observer": 0,
		"physical_input_added_by_observer": 0,
		"visual_acceptance": false,
		"human_green": false,
	}
	if not _capture_root.is_empty():
		var path := _capture_root.path_join("root-width-observer.json")
		var encoded := JSON.stringify(_json_safe(observer), "\t") + "\n"
		if encoded.to_utf8_buffer().size() > ROOT_WIDTH_OBSERVER_MAX_BYTES or FileAccess.file_exists(path):
			_fail("root width observer refused oversized or existing evidence output")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("root width observer output unavailable")
			else:
				output.store_string(encoded)
				output.close()
	print("V076_ROOT_WIDTH_OBSERVER|parent_status=%s|hidden_hand_status=%s|combined_status=%s|samples=%d|no_privacy_pass_from_baseline=true" % [observer["parent_gui_assertions_status"], hidden.get("status", "NOT_COVERED"), observer["combined_status"], _root_width_samples.size()])
	# Parent owns its finished flag, existing manifest, scene disposal and quit.
	# Save this independent observer before awaiting that disposal path.
	await super._finish()

func _small_still(stage: String) -> void:
	if _loop_argument("--root-resize-still", "false") == "true":
		# Use one of the parent's bounded two image slots for the actual resize.
		if stage != "actual_root_after_resize":
			return
		var previous := _detail_stills.size()
		await super._small_still(stage)
		_root_width_extra_stills += _detail_stills.size() - previous
		return
	await super._small_still(stage)