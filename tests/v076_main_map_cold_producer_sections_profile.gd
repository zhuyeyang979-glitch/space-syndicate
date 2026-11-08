extends "res://tests/v076_natural_combat_projection_sections_profile.gd"

# Narrow actual Main source profile; never runs a match to wait for combat.
# No production edits, resources/hand/World injection or pixel readback.
const MapSource := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const ColdWire := preload("res://scripts/semantic/semantic_wire_v1.gd")
const ColdPopup := preload("res://scripts/v074/player/v074_region_popup_dto_v1.gd")
var _read_checks: int = 0
var _read_rows: Array = []
var _read_live_tick: int = -1
var _cold_resolution_count: int = 0


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + 60000
	_no_frame_readback = true
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_fail("explicit guarded E evidence root required")
		_capture_root = ""
		_finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("normal Main pointer entry needs the Hidden headed renderer")
		_finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create E evidence directory")
		_finish()
		return
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	_application = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node if _flow != null else null
	_surface = _screen.find_child("CombatSurface", true, false) as Control if _screen != null else null
	if _screen == null or _flow == null or _runtime == null or _surface == null:
		_fail("formal Main bindings missing")
		_finish()
		return
	_runtime.connect("resolution_presented", _cold_on_resolution)
	if not await _start_from_normal_menu() or not await _wait_match_started(20000):
		_fail("normal legal setup/start input did not produce Main match")
		_finish()
		return
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		_read_expect(await _click_button(skip, "snapshot_readset_skip_coach"), "existing coach skip is a real button input")
	await _frames(8)
	# A real legal lock click, followed by ordinary Kernel/AI processing only.
	# Sampling follows at least one observed public resolution, not an injected
	# phase/tick and not the initial 80-legal-action submission state.
	var lock := _visible_button("LockSubmitButton")
	if lock == null:
		lock = _visible_button("LockButton")
	if lock == null or lock.disabled or not await _click_button(lock, "map_cold_normal_local_submission_lock"):
		_fail("normal local submission lock button unavailable or unclicked")
		_finish()
		return
	var observed_resolution := false
	while Time.get_ticks_msec() < _deadline_msec:
		var observed_phase := str(_runtime.get("_phase"))
		if observed_phase == "failed":
			_fail("real Kernel entered failed while awaiting first resolution")
			break
		if _cold_resolution_count > 0 and observed_phase in ["resolving", "maintenance"]:
			observed_resolution = true
			break
		await process_frame
	_read_expect(observed_resolution, "real Kernel/AI reached at least one public resolution after legal local lock")
	if not observed_resolution:
		_finish()
		return
	_read_live_tick = int(_flow.get_node("V076DeterministicKernel").call("current_tick"))
	# Stop this owned test's frame source during synchronous component sampling.
	# No rule-state field or authority DTO is replaced. Reads stay event-current.
	_flow.process_mode = Node.PROCESS_MODE_DISABLED
	var viewer := str(_runtime.call("local_player_id"))
	var authority_before := _read_authority_bytes()
	var snapshot := _runtime.call("player_snapshot", viewer) as Dictionary
	_read_expect(not snapshot.is_empty() and int(snapshot.get("region_count", -1)) == 16 and (_runtime.call("player_ids") as Array).size() == 8, "real Main generated eight-player/sixteen-region snapshot")
	var receipt := _runtime.call("_player_map_receipt", true) as Dictionary
	var facilities := _runtime.call("_public_facility_slots") as Array
	var legal := _runtime.call("_player_map_legal_actions", snapshot, viewer) as Array
	_read_expect(var_to_bytes(legal) == var_to_bytes(snapshot.get("legal_actions", [])), "V074 uses same-call authorized legal actions without a second query")
	_read_expect(legal.is_empty() and str(snapshot.get("phase", "")) in ["resolving", "maintenance"], "real resolution/maintenance source has zero legal targets before sampling")
	var actual_adapter := _runtime.call("_player_map_adapter", viewer) as RefCounted
	var compound_selected: bool = actual_adapter.has_method("adapt_with_read_model_identity")
	var expected_projection: Dictionary = actual_adapter.call("adapt", viewer, receipt, facilities, legal) as Dictionary
	_read_measure("map.cold_complete_producer", func() -> Variant:
		var reader: RefCounted = MapSource.new()
		return reader.call("adapt", viewer, receipt, facilities, legal), 3)
	_profile_map_cold_components(viewer, receipt, facilities, legal, expected_projection)
	_read_expect(Time.get_ticks_msec() <= _deadline_msec, "component remained inside original sixty-second wall deadline")
	_read_expect(_read_authority_bytes() == authority_before, "read-only component operations preserve actual Core, DBG, map, asset, fee, RNG and Kernel authority bytes")
	_read_rows.append({"source": "actual_Main_normal_menu_entry", "committed_tick": _read_live_tick, "phase": str(snapshot.get("phase", "")), "facility_rows": facilities.size(), "legal_rows": legal.size(), "observed_public_resolution_count": _cold_resolution_count, "sampling_phase": str(snapshot.get("phase", "")), "production_compound_identity_selected": compound_selected, "component_only": true, "natural_combat": false, "fluidity_proven": false})
	_finish()


func _read_measure(label: String, operation: Callable, samples: int) -> void:
	var elapsed: Array = []
	for index in range(samples):
		var began := Time.get_ticks_usec()
		operation.call()
		elapsed.append(Time.get_ticks_usec() - began)
	_read_rows.append({"section": label, "samples": samples, "median_usec": _read_median(elapsed), "samples_usec": elapsed})


func _read_median(values: Array) -> int:
	var sorted := values.duplicate()
	sorted.sort()
	return int(sorted[sorted.size() >> 1])


func _read_authority_bytes() -> PackedByteArray:
	var dbg: Dictionary = {}
	for actor_variant in (_runtime.get("_dbg_by_player") as Dictionary).keys():
		var actor := str(actor_variant)
		dbg[actor] = ((_runtime.get("_dbg_by_player") as Dictionary).get(actor) as RefCounted).call("core_authority_snapshot")
	var track := _runtime.get("_track_core") as RefCounted
	return var_to_bytes({"map": _runtime.get("_map_genesis_receipt"), "sun": _runtime.get("_current_sun_direction"), "asset": _runtime.get("_asset_state"), "facility": _runtime.get("_facility_state"), "solar": _runtime.get("_solar_state"), "region_sunlit": _runtime.get("_region_sunlit"), "batch": _runtime.get("_batch_number"), "queued": _runtime.get("_queued_by_player"), "locks": _runtime.get("_locked_by_player"), "track": track.get("_state"), "dbg": dbg, "tick": int(_flow.get_node("V076DeterministicKernel").call("current_tick"))})


func _read_expect(ok: bool, label: String) -> void:
	_read_checks += 1
	if not ok:
		_failures.append(label)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	var report := {"status": "PASS" if _failures.is_empty() else "FAIL", "scope": "actual_Main_normal_menu_generated_input_component_profile", "full_match": false, "natural_combat": false, "animation_fluidity_proven": false, "fixture_world_injection_count": 0, "pixel_readback_count": 0, "checks": _read_checks, "failures": _failures, "elapsed_msec": Time.get_ticks_msec() - _started_msec, "input_trace": _input_trace, "rows": _read_rows}
	if not _capture_root.is_empty():
		var handle := FileAccess.open(_capture_root.path_join("main-map-cold-producer-sections-report.json"), FileAccess.WRITE)
		if handle != null:
			handle.store_string(JSON.stringify(report, "\t"))
		else:
			_failures.append("cannot save E-only profile evidence")
	print("V076_MAIN_MAP_COLD_PRODUCER_SECTIONS|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _read_checks, JSON.stringify(_failures)])
	print("V076_MAIN_MAP_COLD_PRODUCER_SECTIONS_TIMINGS|%s" % JSON.stringify(_read_rows))
	quit(0 if _failures.is_empty() else 1)


# These inclusive component samples overlap deliberately. full_report includes
# closed-data, all popup reports, privacy, and outer fingerprint. Do not add
# nested component medians to the full report or claim a natural combat gain.
func _profile_map_cold_components(viewer: String, receipt: Dictionary, facilities: Array, legal: Array, expected: Dictionary) -> void:
	var region_ids: Array = MapSource._region_ids(receipt.get("region_ids", []))
	var map_fingerprint := str(receipt.get("map_fingerprint", ""))
	_read_measure("cold.input_gate_and_encode", func() -> Variant: return MapSource._read_memo_input_bytes_for(viewer, receipt, facilities, legal), 3)
	_read_measure("cold.facility_public_allowlist_construct_288", func() -> Variant: return MapSource._safe_facility_rows(facilities, region_ids, receipt), 3)
	var safe_facilities: Array = MapSource._safe_facility_rows(facilities, region_ids, receipt)
	_read_measure("cold.region_construct_and_full_slot_scans", func() -> Variant: return MapSource._build_regions(receipt, region_ids, safe_facilities), 3)
	var regions: Array = MapSource._build_regions(receipt, region_ids, safe_facilities)
	_read_measure("cold.all_popup_build_seal_and_self_validation", func() -> Variant: return _cold_popup_models(regions, safe_facilities, map_fingerprint), 3)
	var popups: Dictionary = _cold_popup_models(regions, safe_facilities, map_fingerprint)
	_read_measure("cold.safe_legal_allowlist_construct", func() -> Variant: return MapSource._safe_legal_actions(legal, region_ids), 3)
	var safe_legal: Array = MapSource._safe_legal_actions(legal, region_ids)
	_read_measure("cold.all_bindings_build_seal_and_self_validation", func() -> Variant: return MapSource._bindings_by_card(safe_legal, "target_rail"), 3)
	var bindings: Dictionary = MapSource._bindings_by_card(safe_legal, "target_rail")
	_read_measure("cold.region_rail_construct", func() -> Variant: return MapSource._region_entries(regions), 3)
	var region_entries: Array = MapSource._region_entries(regions)
	_read_measure("cold.target_rail_construct_with_binding_copies", func() -> Variant: return MapSource._target_entries(bindings, regions), 3)
	var target_entries: Array = MapSource._target_entries(bindings, regions)
	_read_measure("cold.outer_unsealed_construct_with_popup_copy", func() -> Variant: return _cold_unsealed(viewer, receipt, region_ids, regions, safe_facilities, popups, bindings, region_entries, target_entries), 3)
	var unsealed: Dictionary = _cold_unsealed(viewer, receipt, region_ids, regions, safe_facilities, popups, bindings, region_entries, target_entries)
	_read_measure("cold.outer_seal_closed_depth_copy_sorted_json_sha", func() -> Variant: return ColdWire.sealed_copy(unsealed, "projection_fingerprint"), 3)
	var projection: Dictionary = ColdWire.sealed_copy(unsealed, "projection_fingerprint")
	_read_expect(var_to_bytes(projection) == var_to_bytes(expected), "manually split cold pipeline exactly matches real producer ordering, privacy, seals, targets and values")
	_read_expect(bool(MapSource.validation_report(projection).get("valid", false)), "split cold pipeline passes unchanged complete external validation")
	_read_measure("cold.full_adapter_validation_inclusive", func() -> Variant: return MapSource.validation_report(projection), 3)
	_read_measure("validation.only_full_closed_data_recursive", func() -> Variant: return ColdWire.is_closed_data(projection), 3)
	_read_measure("validation.all_popup_full_reports_inclusive", func() -> Variant: return _cold_popup_reports(popups), 3)
	_read_measure("validation.only_full_private_key_scan", func() -> Variant: return ColdWire.contains_key_recursive(projection, MapSource.PRIVATE_KEYS), 3)
	_read_measure("validation.only_outer_fingerprint_depth_copy_sorted_json_sha", func() -> Variant: return ColdWire.fingerprint(projection, "projection_fingerprint"), 3)
	var model: Array = [projection, popups, safe_legal]
	_read_measure("cold.output_fresh_type_budget_unicode_gate_only", func() -> Variant: return MapSource._read_memo_type_gate(model, [MapSource.READ_MEMO_MAX_NODES, MapSource.READ_MEMO_MAX_OUTPUT_BYTES], 0), 3)
	_read_measure("cold.output_fresh_gate_plus_native_encode", func() -> Variant: return MapSource._read_memo_output_bytes_for(model), 3)
	_read_measure("cold.output_native_encode_only", func() -> Variant: return var_to_bytes(model), 3)
	_read_measure("cold.final_outward_projection_detached_copy", func() -> Variant: return projection.duplicate(true), 3)
	var binding_count := 0
	for values_variant in bindings.values():
		binding_count += (values_variant as Array).size()
	_read_rows.append({"section": "actual_input_shape", "facility_source_rows": facilities.size(), "safe_facility_rows": safe_facilities.size(), "region_count": regions.size(), "legal_source_rows": legal.size(), "safe_legal_rows": safe_legal.size(), "binding_count": binding_count, "popup_count": popups.size(), "region_rail_entries": region_entries.size(), "target_rail_entries": target_entries.size(), "input_encoded_bytes": MapSource._read_memo_input_bytes_for(viewer, receipt, facilities, legal).size(), "output_encoded_bytes": var_to_bytes(model).size(), "component_only": true, "natural_combat": false, "inclusive_sections_overlap": true})


func _cold_popup_models(regions: Array, facilities: Array, map_fingerprint: String) -> Dictionary:
	var result: Dictionary = {}
	for region_variant in regions:
		var region := region_variant as Dictionary
		result[str(region.get("region_id", ""))] = ColdPopup.build(region, facilities, map_fingerprint)
	return result


func _cold_popup_reports(popups: Dictionary) -> Array:
	var reports: Array = []
	for region_id_variant in popups.keys():
		reports.append(ColdPopup.validation_report(popups.get(region_id_variant)))
	return reports


func _cold_unsealed(viewer: String, receipt: Dictionary, region_ids: Array, regions: Array, facilities: Array, popups: Dictionary, bindings: Dictionary, region_entries: Array, target_entries: Array) -> Dictionary:
	return {
		"schema_version": MapSource.SCHEMA_VERSION,
		"projection_id": MapSource.PROJECTION_ID,
		"adapter_id": MapSource.ADAPTER_ID,
		"ruleset_id": MapSource.RULESET_ID,
		"visibility_scope_id": "viewer_authorized_plus_public_map",
		"viewer_id": viewer,
		"map_id": str(receipt.get("map_id", "map.v074")),
		"map_seed": int(receipt.get("map_seed", 0)),
		"map_profile_id": str(receipt.get("map_profile_id", "map.profile.custom")),
		"map_fingerprint": str(receipt.get("map_fingerprint", "")),
		"region_count": int(receipt.get("region_count", region_ids.size())),
		"region_ids": region_ids,
		"regions": regions,
		"public_facility_slots": facilities,
		"region_popup_by_id": popups.duplicate(true),
		"legal_target_bindings_by_card_instance": bindings,
		"target_rail_region_entries": region_entries,
		"target_rail_target_entries": target_entries,
		"planet_primary_target_selection_surface": true,
		"target_rail_primary_surface": false,
		"target_rail_virtualized": true,
	}

func _cold_on_resolution(_receipt: Dictionary) -> void:
	_cold_resolution_count += 1