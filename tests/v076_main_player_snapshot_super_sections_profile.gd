extends "res://tests/v076_natural_combat_projection_sections_profile.gd"

# Narrow actual Main source profile; never runs a match to wait for combat.
# No production edits, resources/hand/World injection or pixel readback.
const MapSource := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
var _read_checks: int = 0
var _read_rows: Array = []
var _read_live_tick: int = -1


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
	if not await _start_from_normal_menu() or not await _wait_match_started(20000):
		_fail("normal legal setup/start input did not produce Main match")
		_finish()
		return
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		_read_expect(await _click_button(skip, "snapshot_readset_skip_coach"), "existing coach skip is a real button input")
	await _frames(8)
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
	var actual_adapter := _runtime.call("_player_map_adapter", viewer) as RefCounted
	var compound_selected: bool = actual_adapter.has_method("adapt_with_read_model_identity")
	_read_measure("owner.canonical_fresh", func() -> Variant: return _runtime.call("_canonical_player_projection", viewer), 3)
	_read_measure("owner.snapshot_fresh_same_authority", func() -> Variant:
		# Invalidate only presentation caches, not authority or rules. This
		# repeats the existing cache-miss producer for the identical live state.
		_runtime.call("_invalidate_v075_snapshot_caches")
		return _runtime.call("player_snapshot", viewer), 3)
	var canonical: Dictionary = _runtime.call("_canonical_player_projection", viewer) as Dictionary
	_read_measure("v073.snapshot_five_source_detached_copies", func() -> Variant:
		return {
			"unified_track": (canonical.get("unified_track", {}) as Dictionary).duplicate(true),
			"personal_dbg": (canonical.get("personal_dbg", {}) as Dictionary).duplicate(true),
			"six_color_assets": (canonical.get("six_color_assets", {}) as Dictionary).duplicate(true),
			"card_batch": (canonical.get("card_batch", {}) as Dictionary).duplicate(true),
			"facility_contention": (canonical.get("facility_contention", {}) as Dictionary).duplicate(true),
		}, 5)
	_read_measure("v073.public_roster_eight_full_slot_scans", func() -> Variant: return _runtime.call("_public_roster", viewer), 5)
	_read_measure("v073.legal_actions", func() -> Variant: return _runtime.call("legal_card_actions", viewer), 5)
	_read_measure("v073.region_solar", func() -> Variant: return _runtime.call("_region_solar_projection"), 5)
	_read_measure("v074.genesis_summary", func() -> Variant: return _runtime.call("_map_genesis_summary"), 5)
	_read_measure("v074.map_receipt_source", func() -> Variant: return _runtime.call("_player_map_receipt", true), 5)
	_read_measure("v075.public_facility_rows_detached", func() -> Variant: return _runtime.call("_public_facility_slots"), 5)
	# Measure direct production Map calls against the same actual Main inputs;
	# cold fixture is a fresh identical producer, not an injected authority.
	var expected_projection: Dictionary = actual_adapter.call("adapt", viewer, receipt, facilities, legal) as Dictionary
	var cold_adapter: RefCounted = MapSource.new()
	var cold_projection: Dictionary = cold_adapter.call("adapt", viewer, receipt, facilities, legal) as Dictionary
	_read_expect(var_to_bytes(cold_projection) == var_to_bytes(expected_projection), "fresh/cached production Map byte ordering, seals, privacy and target data exact")
	_read_measure("map.cold_complete_producer", func() -> Variant:
		var reader: RefCounted = MapSource.new()
		return reader.call("adapt", viewer, receipt, facilities, legal), 3)
	_read_measure("map.warm_complete_producer", func() -> Variant: return actual_adapter.call("adapt", viewer, receipt, facilities, legal), 5)
	_read_measure("map.second_identity_complete_packet_decode", func() -> Variant: return actual_adapter.call("read_model_identity"), 5)
	_read_measure("map.input_type_budget_unicode_gate_and_encode", func() -> Variant: return MapSource._read_memo_input_bytes_for(viewer, receipt, facilities, legal), 5)
	var model: Array = actual_adapter.call("_read_model_values") as Array
	_read_expect(model.size() == 3, "source model is current validated producer packet")
	if model.size() == 3:
		_read_measure("map.output_type_budget_unicode_gate_only", func() -> Variant: return MapSource._read_memo_type_gate(model, [MapSource.READ_MEMO_MAX_NODES, MapSource.READ_MEMO_MAX_OUTPUT_BYTES], 0), 3)
		_read_measure("map.output_type_gate_plus_native_encode", func() -> Variant: return MapSource._read_memo_output_bytes_for(model), 3)
		_read_measure("map.output_native_encode_only", func() -> Variant: return var_to_bytes(model), 5)
		_read_measure("map.output_native_decode_only", func() -> Variant: return actual_adapter.call("_read_model_values"), 5)
	_read_expect(_read_authority_bytes() == authority_before, "read-only component operations preserve actual Core, DBG, map, asset, fee, RNG and Kernel authority bytes")
	_read_rows.append({"source": "actual_Main_normal_menu_entry", "committed_tick": _read_live_tick, "phase": str(snapshot.get("phase", "")), "facility_rows": facilities.size(), "legal_rows": legal.size(), "production_compound_identity_selected": compound_selected, "component_only": true, "natural_combat": false, "fluidity_proven": false})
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
		var handle := FileAccess.open(_capture_root.path_join("main-player-snapshot-super-sections-report.json"), FileAccess.WRITE)
		if handle != null:
			handle.store_string(JSON.stringify(report, "\t"))
		else:
			_failures.append("cannot save E-only profile evidence")
	print("V076_MAIN_PLAYER_SNAPSHOT_SUPER_SECTIONS|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _read_checks, JSON.stringify(_failures)])
	print("V076_MAIN_PLAYER_SNAPSHOT_SUPER_SECTIONS_TIMINGS|%s" % JSON.stringify(_read_rows))
	quit(0 if _failures.is_empty() else 1)

