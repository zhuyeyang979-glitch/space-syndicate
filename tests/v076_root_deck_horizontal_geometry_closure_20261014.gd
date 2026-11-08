extends "res://tests/v076_root_width_negotiation_20261014.gd"

## New E-only QA draft; old root-width/GUI driver remains unchanged.
## Bounded read-only horizontal geometry and real minimum assertions.
## No card text, payload, counts, authority access, UI mutation or pixel reads.
const ROOT_GEOMETRY_MAX_SAMPLES := 12
const ROOT_GEOMETRY_MAX_CHILDREN := 8
const ROOT_GEOMETRY_MAX_BYTES := 32768
const ROOT_GEOMETRY_EPSILON := 1.0

var _root_geometry_samples: Array[Dictionary] = []
var _root_geometry_checks := 0
var _root_geometry_failures := 0
var _root_geometry_report_written := false


func _root_width_sample(stage: String, include_minimum_sources := false) -> void:
	super._root_width_sample(stage, include_minimum_sources)
	if _root_geometry_report_written or not is_instance_valid(_screen) or _root_geometry_samples.size() >= ROOT_GEOMETRY_MAX_SAMPLES:
		return
	var checks_before := _detail_checks
	var failures_before := _failures.size()
	var viewport := root.get_visible_rect()
	var root_margin := _screen.get_node_or_null("RootMargin") as Control
	var deck_wrapper := _screen.find_child("V076DeckLifecyclePresentation", true, false) as Control
	var deck_row := deck_wrapper.get_node_or_null("DeckHudRow") as HBoxContainer if is_instance_valid(deck_wrapper) else null
	_detail_expect(is_instance_valid(root_margin), stage + ": actual RootMargin exists for horizontal geometry")
	_detail_expect(is_instance_valid(deck_wrapper) and is_instance_valid(deck_row), stage + ": actual deck wrapper and HUD row exist")
	var entry: Dictionary = {"stage": stage, "viewport": _json_safe(viewport), "root_available": is_instance_valid(root_margin), "deck_available": is_instance_valid(deck_wrapper) and is_instance_valid(deck_row)}
	if is_instance_valid(root_margin):
		var root_rect := root_margin.get_global_rect()
		var root_min := root_margin.get_combined_minimum_size().x
		var root_enclosed := root_rect.size.x > 0.0 and root_rect.position.x >= viewport.position.x - ROOT_GEOMETRY_EPSILON and root_rect.end.x <= viewport.end.x + ROOT_GEOMETRY_EPSILON
		var root_min_met := root_margin.size.x + ROOT_GEOMETRY_EPSILON >= root_min
		_detail_expect(root_enclosed, stage + ": actual outer root is fully enclosed horizontally by viewport")
		_detail_expect(root_min_met, stage + ": actual outer root width respects its complete combined minimum")
		entry["root"] = {"rect": _json_safe(root_rect), "minimum_width": root_min, "width": root_margin.size.x, "horizontally_enclosed": root_enclosed, "combined_minimum_met": root_min_met}
	if is_instance_valid(deck_wrapper) and is_instance_valid(deck_row):
		var wrapper_rect := deck_wrapper.get_global_rect()
		var row_min := deck_row.get_combined_minimum_size().x
		var row_min_met := deck_row.size.x + ROOT_GEOMETRY_EPSILON >= row_min
		_detail_expect(row_min_met, stage + ": actual deck HUD row width respects its complete combined minimum")
		var rows: Array[Dictionary] = []
		var child_scan_capped := false
		for child: Node in deck_row.get_children():
			if not child is Control or not (child as Control).is_visible_in_tree():
				continue
			if rows.size() >= ROOT_GEOMETRY_MAX_CHILDREN:
				child_scan_capped = true
				break
			var control := child as Control
			var rect := control.get_global_rect()
			var minimum := control.get_combined_minimum_size().x
			var enclosed := rect.size.x > 0.0 and rect.position.x >= wrapper_rect.position.x - ROOT_GEOMETRY_EPSILON and rect.end.x <= wrapper_rect.end.x + ROOT_GEOMETRY_EPSILON
			var minimum_met := control.size.x + ROOT_GEOMETRY_EPSILON >= minimum
			_detail_expect(enclosed, "%s: visible deck child %s is fully enclosed horizontally by its wrapper" % [stage, str(control.name)])
			_detail_expect(minimum_met, "%s: visible deck child %s width respects its complete combined minimum" % [stage, str(control.name)])
			rows.append({"name": str(control.name), "rect": _json_safe(rect), "width": control.size.x, "minimum_width": minimum, "horizontally_enclosed": enclosed, "combined_minimum_met": minimum_met})
		_detail_expect(not child_scan_capped, stage + ": all visible direct deck HUD children checked within bounded scan")
		entry["deck"] = {"wrapper_rect": _json_safe(wrapper_rect), "wrapper_width": deck_wrapper.size.x, "wrapper_minimum_width": deck_wrapper.get_combined_minimum_size().x, "row_rect": _json_safe(deck_row.get_global_rect()), "row_width": deck_row.size.x, "row_minimum_width": row_min, "row_combined_minimum_met": row_min_met, "visible_direct_children_checked": rows.size(), "scan_capped": child_scan_capped, "children": rows}
	var checks_added := _detail_checks - checks_before
	var failures_added := _failures.size() - failures_before
	_root_geometry_checks += checks_added
	_root_geometry_failures += failures_added
	entry["new_checks"] = checks_added
	entry["new_failures"] = failures_added
	_root_geometry_samples.append(entry)


func _finish() -> void:
	if _finished or _root_geometry_report_written:
		return
	_root_width_sample("final_before_parent_finish")
	var checks_before := _detail_checks
	var failures_before := _failures.size()
	var stages: Array[String] = []
	for sample: Dictionary in _root_geometry_samples:
		stages.append(str(sample.get("stage", "")))
	for required in ["cold_requested_size", "resized_other_size", "restored_requested_size"]:
		_detail_expect(stages.has(required), "new horizontal geometry assertions cover actual stage " + required)
	_root_geometry_checks += _detail_checks - checks_before
	_root_geometry_failures += _failures.size() - failures_before
	_root_geometry_report_written = true
	var result := {"schema": "V076RootAndDeckHorizontalMinimumQAClosureV1", "scope": "additional_readonly_horizontal_root_and_visible_deck_child_minimum_assertions_old_GUI_assertions_unchanged", "status": "PASS" if _root_geometry_failures == 0 else "FAIL", "new_checks": _root_geometry_checks, "new_failures": _root_geometry_failures, "new_passed_checks": _root_geometry_checks - _root_geometry_failures, "required_stages": ["cold_requested_size", "resized_other_size", "restored_requested_size"], "samples": _root_geometry_samples, "horizontal_tolerance_pixels": ROOT_GEOMETRY_EPSILON, "button_enabled_or_card_count_required": false, "card_text_or_payload_read": false, "UI_or_authority_mutation_added": false, "pixel_readback_added": 0, "human_green": false, "visual_acceptance": false}
	if not _capture_root.is_empty():
		var encoded := JSON.stringify(_json_safe(result), "\t") + "\n"
		var path := _capture_root.path_join("root-deck-horizontal-geometry-closure.json")
		if encoded.to_utf8_buffer().size() > ROOT_GEOMETRY_MAX_BYTES or FileAccess.file_exists(path):
			_fail("new bounded horizontal geometry evidence refused oversized or existing output")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("new bounded horizontal geometry evidence output unavailable")
			else:
				output.store_string(encoded)
				output.close()
	print("V076_ROOT_DECK_GEOMETRY_CLOSURE|status=%s|new_checks=%d|new_failures=%d|samples=%d|old_GUI_assertions_unchanged=true" % [result["status"], _root_geometry_checks, _root_geometry_failures, _root_geometry_samples.size()])
	await super._finish()
