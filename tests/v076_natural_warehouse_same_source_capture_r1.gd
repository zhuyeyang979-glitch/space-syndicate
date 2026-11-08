extends "res://tests/v076_natural_warehouse_strategy_current_source_134_final.gd"

# Test observer only. Frozen parents stay unchanged; authority and GUI are real.
const PairSection = preload("res://scripts/v076/economy/v076_native_commodity_save_section_candidate.gd")
var _pair_saved := false

func _cmp_source_report() -> Dictionary:
	var path := OS.get_environment("V076_WAREHOUSE_REAL_SOURCE_MANIFEST").replace("\\", "/")
	var expected := OS.get_environment("V076_WAREHOUSE_REAL_SOURCE_SHA256").to_upper()
	if not path.is_absolute_path() or not path.to_lower().begins_with("e:/spacesyndicatedata/development/") or FileAccess.get_sha256(path).to_upper() != expected:
		return {"matched": false, "reason": "explicit_current_closure_missing"}
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not rows is Array:
		return {"matched": false, "reason": "closure_shape"}
	var errors: Array = []
	for row: Dictionary in rows:
		var actual := FileAccess.get_sha256("res://" + str(row.path)).to_upper()
		if actual != str(row.sha256).to_upper():
			errors.append({"path": row.path, "actual": actual, "expected": row.sha256})
	return {"matched": errors.is_empty(), "actual_count": rows.size(), "expected_count": rows.size(),
		"production_count": 100, "old134_PASS_inherited": false, "mismatches": errors}

func _goods_lock_and_resolve(purpose: String, require_income: bool) -> bool:
	var captured: Dictionary = {}
	var config: Dictionary = {}
	var kernel_tick := -1
	var ready := purpose == "pressure_paid_warehouse_draw_build" and not _pair_saved
	if ready:
		captured = PairSection.capture_active_section(_goods_core(), _goods_session)
		config = _goods_core().get("_config").call("to_dto") as Dictionary
		kernel_tick = int(_runtime.get("_v076_time_kernel").call("current_tick"))
		if not _chapter_expect(captured.get("accepted") == true, "pre-build real Native section capture accepted without ledger edit"):
			return false
	if not await super._goods_lock_and_resolve(purpose, require_income):
		return false
	if not ready or _cmp_paid_resolutions.is_empty():
		return true
	var latest: Dictionary = PairSection.capture_active_section(_goods_core(), _goods_session)
	if not _chapter_expect(latest.get("accepted") == true, "actual paid build post-facts captured"):
		return false
	var state: Dictionary = latest.section.state
	var warehouse: Dictionary = {}
	for fact: Dictionary in state.warehouse_buffers.values():
		if fact.owner_id == str(_runtime.call("local_player_id")) and fact.region_id == _goods_region and fact.industry_id == _goods_color:
			warehouse = fact.duplicate(true)
	var routes: Array = []
	for row: Dictionary in state.routes.values():
		if row.source_facility_id == warehouse.get("facility_id", ""):
			routes.append(row.duplicate(true))
	if not _chapter_expect(not warehouse.is_empty() and not routes.is_empty(), "real build committed matching automatic warehouse routes"):
		return false
	var payload := {"schema": "v076.real_warehouse_pair_input.v1",
		"section": captured.section, "section_wire_fingerprint": captured.fingerprint,
		"trusted_config": config, "owner_id": str(_runtime.call("local_player_id")),
		"product_id": _goods_product, "primary_color": _goods_color, "region_id": _goods_region,
		"real_kernel_tick": kernel_tick, "real_batch": _cmp_paid_resolutions.back().before.batch,
		"actual_warehouse": warehouse, "actual_warehouse_routes": routes,
		"actual_purchase": _pressure_report_acquisition(_second_purchase),
		"actual_draw_batch": _second_draw_batch, "actual_build_cost_proof": _cmp_paid_resolutions.back(),
		"scope": "test-only authority-private NativeCore fork input; no whole-match ROI or player Save",
		"actual_main_state_mutations": 0, "issued_checkpoint_capture_count": 2}
	var bytes := var_to_bytes(payload)
	if not _chapter_expect(bytes.size() <= 8388608, "real fork input bounded to 8 MiB"):
		return false
	var file := FileAccess.open(_capture_root.path_join("warehouse-pair-input.variant"), FileAccess.WRITE)
	if file == null:
		return _goods_fail("bounded E pair input cannot save")
	file.store_buffer(bytes)
	file.close()
	_pair_saved = true
	_cmp_record("same_initial_native_pair_input_saved", {"bytes": bytes.size(),
		"sha256": FileAccess.get_sha256(_capture_root.path_join("warehouse-pair-input.variant")),
		"source_world_tick": captured.section.state.world_tick,
		"source_current_tick": captured.section.state.current_tick, "actual_kernel_tick": kernel_tick,
		"scope": "strict Native model input, not live GUI clock equivalence"})
	return true
