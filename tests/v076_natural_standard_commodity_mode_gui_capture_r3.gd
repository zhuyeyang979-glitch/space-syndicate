extends "res://tests/v076_natural_loop_playability_capture.gd"

## QA leaf only. Formal Main, real pointer/PopupMenu/keyboard routes.
## Scene reload is an explicitly named harness lifecycle step, not a player
## Save/Load, finished-menu restart, full economic loop or fun acceptance.
const ModeProfile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const ModeReady := preload("res://tests/v076_natural_chapter_publication_ready_helper.gd")
const MODE_SELF := "res://tests/v076_natural_standard_commodity_mode_gui_capture_r3.gd"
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
	if not await _mode_return_to_idle_menu("before_candidate_shortcut"):
		await _finish()
		return
	if not await _mode_menu_action("new_run_commodity_candidate", "candidate_utility_presets_existing_setup") or not _mode_check_setup(ModeProfile.PROFILE_ID, "candidate_utility_presets_existing_setup"):
		await _finish()
		return
	await _mode_save_still("01-candidate-setup.png", "candidate utility setup")
	if not await _mode_return_to_idle_menu("candidate_to_ordinary_reset"):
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
	await _mode_save_still("02-native-candidate-genesis.png", "native candidate own DTO genesis")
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
	await _mode_save_still("03-legacy-standard-genesis.png", "ordinary legacy genesis after harness reload")
	if _failures.is_empty() and Time.get_ticks_msec() < _deadline_msec:
		_mode_status = "PASS"
	else:
		_fail("GUI mode did not finish inside its original wall budget")
	await _finish()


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
	if not decoded is Array or (decoded as Array).size() < 104:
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
	for required in [MODE_SELF.trim_prefix("res://"), "tests/v076_natural_loop_playability_capture.gd", "tests/v076_natural_combat_animation_capture.gd", "tests/v076_natural_chapter_publication_ready_helper.gd", "scripts/ui/v076/v076_candidate_commodity_player_text.gd"]:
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


func _mode_return_to_idle_menu(stage: String) -> bool:
	if not _mode_expect(str(_runtime.call("phase")) == "idle", stage + ": no game was started by the setup selection"):
		return false
	var close := _visible_button("StartOverlayClose")
	if close == null or not await _loop_click(close, "mode_setup_return_to_table_" + stage):
		_fail(stage + ": existing StartOverlayClose did not accept real pointer input")
		return false
	await _frames(4)
	var menu := _visible_button("CommercialMenuButton")
	if menu == null or not await _loop_click(menu, "mode_idle_header_menu_" + stage):
		_fail(stage + ": original header Menu did not accept real pointer input")
		return false
	await _frames(6)
	return _mode_expect(_mode_lobby() != null, stage + ": actual idle menu has reopened")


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
		return _mode_check_native(dto, witness)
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
	if not _mode_expect(_mode_readable_label(label) and label.text.contains("商品经济候选") and label.text.contains("生产0项／需求0项｜存0.00／已售0.00") and label.tooltip_text.contains("当前GDP 0.00；累计销售贡献 0.00 GDP") and label.tooltip_text.contains("没有手动放货操作"), "actual empty own DTO yields readable finite production/demand/stock/sales feedback without invented release or cash"):
		return false
	var visible_feedback := label.text + "\n" + label.tooltip_text
	for player in _runtime.call("player_ids") as Array:
		if str(player) != viewer and not _mode_expect(not visible_feedback.contains(str(player)), "visible own feedback does not disclose opponent identity: " + str(player)):
			return false
	witness["own_empty_inventory_counts"] = counts
	witness["native_inventory_free_slots"] = inventory.free_slots
	witness["own_feedback_actual_text"] = label.text
	witness["own_feedback_actual_tooltip"] = label.tooltip_text
	witness["own_feedback_rect"] = label.get_global_rect()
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
	return _mode_expect(economy.is_empty() and label != null and not label.text.contains("商品经济候选") and label.tooltip_text.is_empty(), "fresh ordinary visible commodity panel drops the prior native marker and private tooltip")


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
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := _capture_root.path_join(filename)
	if image == null or FileAccess.file_exists(path) or image.save_png(path) != OK:
		_fail("cannot save unique bounded actual viewport PNG: " + stage)
		return
	_mode_stills.append({"stage": stage, "path": path, "sha256": FileAccess.get_sha256(path), "width": image.get_width(), "height": image.get_height(), "real_renderer_still": true, "animation_or_FPS_evidence": false})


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
		"scope": "explicit standard candidate new-run GUI, ordinary reset/isolation, empty own DTO and explanation; no chapter/full-match/warehouse/FPS/fun acceptance",
		"main_scene": MAIN_SCENE, "driver": MODE_SELF, "process_id": OS.get_process_id(), "window_size": _mode_size,
		"checks": _mode_checks, "passed_checks": _mode_passed, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
		"maximum_wall_seconds": 600, "publication_boundary_seconds": 90,
		"current_source_before": _mode_source_before, "current_source_after": _mode_source_after,
		"normal_pointer_input_trace": _input_trace, "observed_actual_gui_start_intents": _mode_intents,
		"application_acknowledgements": _loop_receipts, "stages": _mode_stages, "runs": _mode_runs,
		"explicit_harness_Main_reloads": _mode_reloads, "readonly_GUI_publication_notes": _mode_readiness,
		"actual_chinese_reason_constants": _mode_reason_map, "invalid_closed_mode_GUI_inputs_exercised": false,
		"small_actual_viewport_stills": _mode_stills, "frame_readback_count": _mode_stills.size(),
		"direct_gameplay_commands": 0, "direct_authority_writes": 0, "injected_cards_or_resources": 0,
		"fixture_receipts_or_fake_progress": 0, "player_Save_Load_verified": false, "player_finished_restart_verified": false,
		"visual_acceptance": false, "battle_FPS_verified": false, "human_fun_proven": false,
		"limitations": ["Chinese reason mapping is read from current production constants; illegal closed-enum inputs belong to the pure contract test", "fresh Main step is QA scene reload rather than player Save/Load or terminal menu", "real own DTO privacy check is empty genesis; populated sales/warehouse coverage is separate", "viewport geometry and optional actual PNG are not animation/fluidity or complete visual acceptance", "native gameplay standard terminal remains facility target and facility/assets/seat winner ordering; GDP is not a winner threshold"],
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
