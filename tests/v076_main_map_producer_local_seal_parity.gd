extends "res://tests/v076_natural_combat_projection_sections_profile.gd"

# Narrow actual Main source profile; never runs a match to wait for combat.
# No production edits, resources/hand/World injection or pixel readback.
const MapSource := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const ColdWire := preload("res://scripts/semantic/semantic_wire_v1.gd")
const ReferenceMapSource := preload("res://tests/v076_map_producer_local_seal_reference.gd")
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
	_pair_map_input("actual_normal_Main_first_resolution", viewer, receipt, facilities, legal)
	_read_measure("cold.complete_original", func() -> Variant:
		var reader: RefCounted = ReferenceMapSource.new()
		return reader.call("adapt", viewer, receipt, facilities, legal), 3)
	_read_measure("cold.complete_candidate", func() -> Variant:
		var reader: RefCounted = MapSource.new()
		return reader.call("adapt", viewer, receipt, facilities, legal), 3)
	var original: RefCounted = ReferenceMapSource.new()
	var expected: Dictionary = original.call("adapt", viewer, receipt, facilities, legal) as Dictionary
	_read_measure("external.full_report_original", func() -> Variant: return ReferenceMapSource.validation_report(expected), 3)
	_read_measure("external.full_report_candidate", func() -> Variant: return MapSource.validation_report(expected), 3)
	_pair_external_corruption(expected)
	var changed_receipt := receipt.duplicate(true)
	var names := changed_receipt.get("display_name_by_region", {}) as Dictionary
	var first_region := str((receipt.get("region_ids", []) as Array)[0])
	names[first_region] = "首区·中文合法名称"
	changed_receipt["display_name_by_region"] = names
	_pair_map_input("same_fingerprint_region_display_change", viewer, changed_receipt, facilities, legal)
	var changed_facilities := facilities.duplicate(true)
	(changed_facilities[0] as Dictionary)["damage_points"] = 3
	(changed_facilities[0] as Dictionary)["damage_revision"] = 1
	_pair_map_input("same_receipt_facility_damage_change", viewer, receipt, changed_facilities, legal)
	_pair_map_input("invalid_viewer", "viewer invalid", receipt, facilities, legal)
	changed_receipt = receipt.duplicate(true)
	changed_receipt["region_count"] = int(receipt.get("region_count", 0)) + 1
	_pair_map_input("invalid_region_count", viewer, changed_receipt, facilities, legal)
	changed_receipt = receipt.duplicate(true)
	changed_receipt["_unused_extra"] = RefCounted.new()
	_pair_map_input("unknown_input_unused_value_preserves_original_uncached_path", viewer, changed_receipt, facilities, legal)
	_read_rows.append({"section": "actual_input_shape", "source": "normal_menu_and_local_lock_then_observed_public_resolution", "facility_rows": facilities.size(), "region_count": int(snapshot.get("region_count", -1)), "legal_rows": legal.size(), "committed_tick": _read_live_tick, "phase": str(snapshot.get("phase", "")), "observed_resolution_count": _cold_resolution_count, "later_army_history_reproduced": false, "component_only": true, "natural_combat": false, "fluidity_proven": false})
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
	var report := {"status": "PASS" if _failures.is_empty() else "FAIL", "scope": "actual_Main_normal_menu_generated_input_component_profile", "full_match": false, "natural_combat": false, "animation_fluidity_proven": false, "fixture_world_injection_count": 0, "pixel_readback_count": 0, "checks": _read_checks, "failures": _failures, "elapsed_msec": Time.get_ticks_msec() - _started_msec, "input_trace": _input_trace, "bounded_ui_diagnostic": _driver_ui_diagnostic(), "rows": _read_rows}
	if not _capture_root.is_empty():
		var handle := FileAccess.open(_capture_root.path_join("main-map-producer-local-seal-parity-report.json"), FileAccess.WRITE)
		if handle != null:
			handle.store_string(JSON.stringify(report, "\t"))
		else:
			_failures.append("cannot save E-only profile evidence")
	print("V076_MAIN_MAP_PRODUCER_LOCAL_SEAL_PARITY|status=%s|checks=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _read_checks, JSON.stringify(_failures)])
	print("V076_MAIN_MAP_PRODUCER_LOCAL_SEAL_PARITY_TIMINGS|%s" % JSON.stringify(_read_rows))
	quit(0 if _failures.is_empty() else 1)


func _cold_on_resolution(_receipt: Dictionary) -> void:
	_cold_resolution_count += 1

func _pair_map_input(label: String, viewer: String, receipt: Dictionary, facilities: Array, legal: Array) -> void:
	var reference: RefCounted = ReferenceMapSource.new()
	var candidate: RefCounted = MapSource.new()
	var before := var_to_bytes([receipt, facilities, legal]) if not label.begins_with("unknown_input") else PackedByteArray()
	var old_projection: Dictionary = reference.call("adapt", viewer, receipt, facilities, legal) as Dictionary
	var new_projection: Dictionary = candidate.call("adapt", viewer, receipt, facilities, legal) as Dictionary
	_read_expect(var_to_bytes(new_projection) == var_to_bytes(old_projection), "%s producer output ordering, seal, targets and privacy exact" % label)
	_read_expect(var_to_bytes(candidate.call("_read_model_values")) == var_to_bytes(reference.call("_read_model_values")), "%s all three detached model roots exact" % label)
	_read_expect(str(candidate.get("_last_reason_code")) == str(reference.get("_last_reason_code")), "%s diagnostic reason order exact" % label)
	_read_expect(var_to_bytes(MapSource.validation_report(new_projection)) == var_to_bytes(ReferenceMapSource.validation_report(old_projection)), "%s unchanged external full validation exact" % label)
	if not old_projection.is_empty():
		_read_expect(bool(MapSource.validation_report(new_projection).get("valid", false)), "%s accepted result passes full external digest recomputation" % label)
	if label.begins_with("unknown_input"):
		_read_expect((candidate.get("_read_memo_input_bytes") as PackedByteArray).is_empty() and (reference.get("_read_memo_input_bytes") as PackedByteArray).is_empty(), "unknown input cannot acquire input memo eligibility")
	else:
		_read_expect(before == var_to_bytes([receipt, facilities, legal]), "%s input detached/unmutated" % label)
	_read_rows.append({"case": label, "projection_accepted": not new_projection.is_empty(), "reason": str(candidate.get("_last_reason_code")), "output_bytes": var_to_bytes(new_projection).size()})


func _pair_external_report(label: String, projection: Dictionary) -> void:
	var original := ReferenceMapSource.validation_report(projection)
	var selected := MapSource.validation_report(projection)
	_read_expect(var_to_bytes(selected) == var_to_bytes(original), "%s external validator exact reason and validity" % label)
	_read_expect(not bool(selected.get("valid", false)), "%s external corruption still rejected" % label)


func _pair_external_corruption(expected: Dictionary) -> void:
	var altered := expected.duplicate(true)
	altered["map_seed"] = int(altered.get("map_seed", 0)) + 1
	_pair_external_report("unresealed_outer_content", altered)
	altered = expected.duplicate(true)
	((altered.get("regions", []) as Array)[0] as Dictionary)["rng_state"] = "forbidden"
	altered.erase("projection_fingerprint")
	altered = ColdWire.sealed_copy(altered, "projection_fingerprint")
	_pair_external_report("resealed_nested_private_key", altered)
	altered = expected.duplicate(true)
	var popups := altered.get("region_popup_by_id", {}) as Dictionary
	var first_region := str((altered.get("region_ids", []) as Array)[0])
	(popups.get(first_region) as Dictionary)["display_name"] = "tampered child"
	altered.erase("projection_fingerprint")
	altered = ColdWire.sealed_copy(altered, "projection_fingerprint")
	_pair_external_report("outer_resealed_child_unresealed", altered)
	altered = expected.duplicate(true)
	altered["schema_version"] = 9
	altered.erase("projection_fingerprint")
	altered = ColdWire.sealed_copy(altered, "projection_fingerprint")
	_pair_external_report("resealed_wrong_schema", altered)

# The inherited helper already dispatches one normal motion/down/up gesture.
# Add exact control observations and a NARROW causal proof when production
# replaces the old button during a real route; never replay or emit pressed.
func _click_button(button: Button, purpose: String) -> bool:
	if not is_instance_valid(button):
		_input_trace.append({"purpose": purpose, "route": "normal_Input.parse_input_event", "diagnostic": "button_missing_before_gesture", "ui": _driver_ui_diagnostic()})
		return false
	var leased_id := button.get_instance_id()
	var leased_path := str(button.get_path()) if button.is_inside_tree() else "not_inside_tree"
	var setup_before := _driver_setup_state()
	var match_before := bool((_screen.get("_snapshot") as Dictionary).get("match_started", false))
	var observed := {"mouse_down": 0, "mouse_up": 0, "button_down": 0, "button_up": 0}
	var observe_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var field := "mouse_down" if (event as InputEventMouseButton).pressed else "mouse_up"
			observed[field] = int(observed[field]) + 1
	var observe_down := func() -> void: observed["button_down"] = int(observed["button_down"]) + 1
	var observe_up := func() -> void: observed["button_up"] = int(observed["button_up"]) + 1
	button.gui_input.connect(observe_gui)
	button.button_down.connect(observe_down)
	button.button_up.connect(observe_up)
	var trace_start := _input_trace.size()
	var pressed_observed := await super._click_button(button, purpose)
	if is_instance_valid(button):
		if button.gui_input.is_connected(observe_gui):
			button.gui_input.disconnect(observe_gui)
		if button.button_down.is_connected(observe_down):
			button.button_down.disconnect(observe_down)
		if button.button_up.is_connected(observe_up):
			button.button_up.disconnect(observe_up)
	var trace: Dictionary = _input_trace.back() if _input_trace.size() == trace_start + 1 else {}
	var setup_after := _driver_setup_state()
	var match_after := bool((_screen.get("_snapshot") as Dictionary).get("match_started", false))
	# This source's trace is appended only AFTER the single release dispatch
	# and two frames; early pre-dispatch exits have no such completed trace.
	var exact_dispatch := (
		str(trace.get("purpose", "")) == purpose
		and bool(trace.get("separate_frame_motion_press_release", false))
		and str(trace.get("hovered_control_at_press", "")) == leased_path
		and int(observed["mouse_down"]) == 1
		and int(observed["mouse_up"]) <= 1
	)
	var menu_transition := purpose == "main_menu_new_run" \
		and not bool(setup_before.get("ready", false)) \
		and bool(setup_after.get("ready", false)) and exact_dispatch
	var start_transition := purpose == "normal_new_game_start" \
		and bool(setup_before.get("ready", false)) and not match_before \
		and match_after and exact_dispatch
	var causal_accepted := not pressed_observed and (menu_transition or start_transition)
	var retired := not is_instance_valid(button) or not button.is_inside_tree() or button.is_queued_for_deletion()
	var evidence := {"purpose": purpose, "route": "normal_Input.parse_input_event", "leased_instance_id": leased_id, "leased_path": leased_path, "observed_events": observed, "completed_single_release_dispatched": bool(trace.get("separate_frame_motion_press_release", false)), "exact_hover_and_down_dispatch": exact_dispatch, "original_pressed_observed": pressed_observed, "original_button_retired": retired, "setup_before": setup_before, "setup_after": setup_after, "match_before": match_before, "match_after": match_after, "menu_transition_proven": menu_transition, "configured_start_transition_proven": start_transition, "causal_acceptance_only_for_replaced_menu_route": causal_accepted, "current_gui": _driver_ui_diagnostic()}
	if not trace.is_empty():
		trace["normal_gesture_diagnostic"] = evidence
	else:
		_input_trace.append({"purpose": purpose, "route": "normal_Input.parse_input_event", "normal_gesture_diagnostic": evidence})
	return pressed_observed or causal_accepted


func _driver_setup_state() -> Dictionary:
	var start := _visible_button("StartConfiguredButton")
	var players := _screen.find_child("PlayerCountOption", true, false) as OptionButton if is_instance_valid(_screen) else null
	var seed := _screen.find_child("SeedInput", true, false) as LineEdit if is_instance_valid(_screen) else null
	return {"ready": is_instance_valid(start) and is_instance_valid(players) and players.is_visible_in_tree() and not players.disabled and is_instance_valid(seed) and seed.is_visible_in_tree(), "start_visible_enabled": is_instance_valid(start), "player_option_visible": is_instance_valid(players) and players.is_visible_in_tree(), "seed_visible": is_instance_valid(seed) and seed.is_visible_in_tree(), "start_path": str(start.get_path()) if is_instance_valid(start) else "", "seed_text": seed.text if is_instance_valid(seed) else "", "player_selected": players.get_item_text(players.selected) if is_instance_valid(players) and players.selected >= 0 else ""}


func _driver_ui_diagnostic() -> Dictionary:
	var controls: Array = []
	if is_instance_valid(_application):
		for requested_name in ["MainMenuPlanetLobbyPanel", "StartConfiguredButton", "PlayerCountOption", "SeedInput", "RegionCountSpinBox", "CoachSkipAll", "LockSubmitButton", "LockButton"]:
			var count := 0
			for value in _application.find_children(requested_name, "Control", true, false):
				if count >= 2:
					break
				var control := value as Control
				controls.append({"requested_name": requested_name, "path": str(control.get_path()), "instance_id": control.get_instance_id(), "visible": control.is_visible_in_tree(), "queued_for_deletion": control.is_queued_for_deletion(), "disabled": (control as BaseButton).disabled if control is BaseButton else false, "mouse_filter": control.mouse_filter, "rect": _json_safe(control.get_global_rect())})
				count += 1
	var hovered := root.gui_get_hovered_control()
	return {"window_id": root.get_window_id(), "root_visible": root.visible, "root_has_focus": root.has_focus(), "root_rect": _json_safe(root.get_visible_rect()), "hovered_path": str(hovered.get_path()) if is_instance_valid(hovered) and hovered.is_inside_tree() else "", "engine_left_button_held": Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), "controls": controls}