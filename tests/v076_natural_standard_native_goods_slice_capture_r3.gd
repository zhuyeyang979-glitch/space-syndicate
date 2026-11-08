extends "res://tests/v076_natural_warehouse_pressure_preset_capture.gd"

# R3 E proposal: normal players4/6 + actual public paired-slot strategy.
# R1/190 and R2/198 failures remain immutable; no economic or terminal change.
# Root performs MCP write/readback and guarded engine runs.
# Only normal Main/GUI and existing Native claim/install/pay helpers are reused.
# No chapter selection/preset, runtime injection, supply override or numeric edit.
const SN_PROFILE_ID := "commodity_chain_candidate_v1"
const SN_CANDIDATE_ID := "standard_commodity_chain_candidate_v1"
const SN_PRODUCT := "commodity.titanium_shell_clam.rank_1"
const SN_PARENTS := [
    "tests/v076_natural_warehouse_pressure_preset_capture.gd",
    "tests/v076_natural_second_chapter_commodity_chain_capture.gd",
    "tests/v076_natural_second_chapter_capture.gd",
    "tests/v076_natural_first_chapter_capture.gd",
    "tests/v076_natural_loop_playability_capture.gd",
    "tests/v076_natural_combat_animation_capture.gd",
]
const SN_FILE_LIMIT := 196608
const SN_TOTAL_LIMIT := 1048576
var _sn_status: String = "INCOMPLETE"
var _sn_phase_deadline: int = 0
var _sn_readings: Array[Dictionary] = []
var _sn_source_refs: Array[Dictionary] = []
var _sn_genesis: Dictionary = {}
var _sn_end: Dictionary = {}
var _sn_pair_passed: bool = false
var _sn_sale_passed: bool = false
var _sn_production_interval_read: bool = false
var _sn_paid_built: bool = false
var _sn_warehouse_sale: bool = false
var _sn_refresh_required: bool = false
var _sn_phase_count: int = 0
var _sn_finalizing: bool = false
var _sn_menu_route: String = "new_run"
var _sn_bindings_path: String = ""
var _sn_bindings_sha: String = ""
var _sn_epoch: String = ""
var _sn_artifact_bytes: int = 0
var _sn_artifact_count: int = 0
var _sn_seed: int = 900626424
var _sn_seed_text: String = "900626424"
var _sn_player_text: String = "4"
var _sn_strategy_decisions: Array[Dictionary] = []
var _sn_extra_demand_proof: Dictionary = {}


func _run() -> void:
    _started_msec = Time.get_ticks_msec()
    _deadline_msec = _started_msec + 600000
    _loop_phase_budget_ms = 90000
    _loop_mode = "one_batch"
    _loop_strategy = "economy"
    _sn_player_text = _loop_argument("--standard-players", "4")
    if _sn_player_text not in ["4", "6"]:
        _goods_fail("standard-players accepts only actual normal player options4/6")
    _loop_players = int(_sn_player_text)
    _loop_max_batches = clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 12)
    _no_frame_readback = true
    _loop_save_still_images = false
    _accept_new_captures = false
    _goods_product = SN_PRODUCT # Strategy preference, not a Native item.
    _goods_color = "industry"
    _second_color = "industry"
    _pressure_with_warehouse = true
    _sn_seed_text = _loop_argument("--standard-seed", "900626424")
    if not _sn_seed_text.is_valid_int():
        _goods_fail("standard-seed must be an exact positive integer")
    _sn_seed = int(_sn_seed_text)
    if _sn_seed < 1 or _sn_seed > 2147483647:
        _goods_fail("standard-seed must remain within positive32-bit normal setup seeds")
    _sn_menu_route = _loop_argument("--standard-menu-action", "new_run")
    _sn_epoch = _loop_argument("--standard-source-epoch", "")
    _sn_bindings_path = _loop_argument("--standard-source-bindings-path", "").replace("\\", "/")
    _sn_bindings_sha = _loop_argument("--standard-source-bindings-sha256", "").to_upper()
    _capture_root = OS.get_environment("V076_STANDARD_NATIVE_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
    if _capture_root.is_empty():
        _capture_root = OS.get_environment("V076_LOOP_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
    var window: String = _loop_argument("--loop-window", "1280x800")
    if window == "1280x800":
        _chapter_visual_size = Vector2i(1280, 800)
    elif window == "1600x960":
        _chapter_visual_size = Vector2i(1600, 960)
    else:
        _goods_fail("standard slice supports only 1280x800/1600x960")
    if _loop_argument("--loop-wall-seconds", "600") != "600" or _loop_argument("--loop-phase-seconds", "90") != "90":
        _goods_fail("fixed original 600s global/90s phase budgets required")
    if DisplayServer.get_name() == "headless" or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
        _goods_fail("headed fresh guarded E evidence output required")
    if _sn_menu_route not in ["new_run", "new_run_commodity_candidate"]:
        _goods_fail("only formal standard Main NewRun actions allowed")
    if FileAccess.file_exists(_capture_root.path_join("manifest.json")):
        _capture_root = ""
        _goods_fail("refusing to overwrite existing standard slice manifest")
    if not _failures.is_empty():
        await _finish()
        return
    if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS] or not _sn_source_gate("before"):
        await _finish()
        return
    root.size = _chapter_visual_size
    root.content_scale_size = _chapter_visual_size
    var packed: PackedScene = load(MAIN_SCENE) as PackedScene
    if packed == null:
        _goods_fail("formal Main cannot load")
        await _finish()
        return
    _application = packed.instantiate()
    root.add_child(_application)
    current_scene = _application
    await _frames(12)
    if not _loop_bind_main():
        await _finish()
        return
    if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready"):
        _goods_fail("owner-private real acquire/draw lifecycle signal absent")
        await _finish()
        return
    _flow.connect("deck_lifecycle_presentation_receipt_ready", _second_on_lifecycle)
    _sn_new_phase()
    if not await _sn_start_normal_candidate() or not _sn_check_genesis():
        await _finish()
        return
    _sn_record("actual_standard_candidate_genesis")
    if await _sn_drive() and _failures.is_empty():
        _sn_status = "PASS"
    elif _failures.is_empty():
        _goods_fail("slice ended without all declared milestones")
    await _finish()


func _sn_new_phase() -> void:
    _sn_phase_deadline = mini(_deadline_msec, Time.get_ticks_msec() + 90000)
    _loop_phase_budget_ms = maxi(1, _sn_phase_deadline - Time.get_ticks_msec())
    _sn_phase_count += 1


func _sn_remaining(purpose: String) -> bool:
    var remaining: int = mini(_sn_phase_deadline, _deadline_msec) - Time.get_ticks_msec()
    if remaining <= 0:
        _sn_record("bounded_phase_failure_" + purpose)
        return _goods_fail("90s phase/600s total deadline expired: " + purpose)
    _loop_phase_budget_ms = remaining
    return true


func _sn_start_normal_candidate() -> bool:
    var lobby: Control = _application.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
    if lobby == null or not lobby.is_visible_in_tree() or not lobby.has_method("get_action_button"):
        return _goods_fail("formal standard menu unavailable")
    var button: Button = lobby.call("get_action_button", _sn_menu_route) as Button
    if button == null or not await _loop_click(button, "standard_normal_menu_" + _sn_menu_route):
        return _goods_fail("formal standard NewRun did not receive normal pointer release")
    await _frames(6)
    var mode: OptionButton = _screen.find_child("StandardEconomicModeOption", true, false) as OptionButton
    if mode == null or not mode.is_visible_in_tree():
        return _goods_fail("formal StandardEconomicModeOption unavailable; no direct intent fallback")
    var index: int = -1
    for item in range(mode.item_count):
        if typeof(mode.get_item_metadata(item)) == TYPE_STRING and mode.get_item_metadata(item) == SN_PROFILE_ID:
            index = item
    if index < 0 or not await _loop_select_option(mode, index, "standard_actual_native_mode_option"):
        return _goods_fail("normal setup cannot select exact Native candidate metadata")
    # Inherited restarted path uses normal setup + StartConfiguredButton, no emit.
    if not _sn_remaining("normal_configured_start") or not await _loop_start_normal_game(true):
        return _goods_fail("formal configured standard start failed")
    if not await _sn_ready(_sn_phase_deadline, "PauseButton") or not await _loop_set_speed("PauseButton", 0):
        return false
    return _chapter_expect(mode.get_item_metadata(mode.selected) == SN_PROFILE_ID, "actual setup retains selected explicit standard Native profile")


func _sn_check_genesis() -> bool:
    var actor: String = str(_runtime.call("local_player_id"))
    var view: Dictionary = _pressure_view()
    var snap: Dictionary = _screen.get("_v075_snapshot") as Dictionary
    var setup: Dictionary = _runtime.get("_v076_commodity_requested_setup") as Dictionary
    var chapter: Dictionary = _runtime.get("_v076_chapter_start_contract") as Dictionary
    var assets: Dictionary = _chapter_local_assets()
    _sn_genesis = {"normal_configuration": _normal_configuration, "owner": actor,
        "economic_policy": str(_runtime.get("_v076_commodity_policy")), "setup": setup,
        "chapter_contract_empty": chapter.is_empty(), "cash": _goods_cash_remaining(actor),
        "assets": assets, "owned_facility_count": _loop_owned_facilities().size(),
        "commodity_count": _goods_owned_cards().size(), "world_tick": view.get("world_tick"),
        "session_id": str(_runtime.get("_v076_commodity_session")),
        "snapshot_viewer": snap.get("viewer_id"), "native_profile": (snap.get("commodity_economy", {}) as Dictionary).get("profile_id")}
    if not _chapter_expect(chapter.is_empty() and setup == {"economic_policy": SN_PROFILE_ID, "profile_id": SN_PROFILE_ID, "standard_candidate_id": SN_CANDIDATE_ID}, "nonchapter explicit standard setup uses typed three-field contract"):
        return false
    if not _chapter_expect(_normal_configuration == {"players": _loop_players, "seed": str(_sn_seed), "regions": 16, "complexity": "STANDARD", "profile": "BALANCED", "changed_by_normal_pointer_and_popup_keyboard": true}, "formal standard controls retain actual%d players16region GUI seed%d" % [_loop_players, _sn_seed]):
        return false
    if not _chapter_expect(bool(assets.get("valid", false)) and int(assets.get("sum", -1)) == 0 and _loop_owned_facilities().is_empty() and _goods_owned_cards().is_empty(), "candidate starts without injected assets/facilities/commodity items"):
        return false
    return _sn_verify_local_dto("genesis")


func _sn_ready(deadline: int, control_name: String = "") -> bool:
    var loading: Control = _application.find_child("V075NewGameLoadingOverlay", true, false) as Control
    if loading == null or not loading.has_method("debug_snapshot"):
        return _goods_fail("formal first-playable loading witness absent")
    var last: Dictionary = {}
    while Time.get_ticks_msec() < deadline and Time.get_ticks_msec() < _deadline_msec:
        var owner_phase: String = str(_runtime.get("_phase"))
        if owner_phase in ["settled", "failed"]:
            _sn_record("actual_owner_terminal_before_next_GUI")
            return _goods_fail("actual standard owner ended before next GUI action; pending published projection is not a new playable phase")
        var pending: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
        var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
        var timing: Dictionary = loading.call("debug_snapshot") as Dictionary
        var screen_pending: bool = bool(_screen.get("_v076_publication_controls_pending"))
        var ready: bool = pending.get("consumer_pending") != true and int(pending.get("buffered_input_count", 0)) == 0 and publication.get("pending") != true and not screen_pending
        var loaded: bool = not loading.is_visible_in_tree() and timing.get("active") == false and timing.get("stage_id") == "first_playable" and timing.get("receipt_accepted") == true and timing.get("presentation_fixture_active") == false
        var control: Button = _visible_button(control_name) if not control_name.is_empty() else null
        var controls: bool = control_name.is_empty() or _loop_control_live(control)
        last = {"phase": _loop_phase(), "batch": _loop_batch(), "pending_tick": pending, "publication": publication,
            "loading": timing, "loading_visible": loading.is_visible_in_tree(), "screen_pending": screen_pending,
            "requested_control": control_name, "control_live": controls, "pace": (_screen.get("_pacing_state") as Dictionary).duplicate(true)}
        if not str(pending.get("fault_reason", "")).is_empty() or not str(publication.get("fault_reason", "")).is_empty() or not str(timing.get("last_failure_reason", "")).is_empty():
            return _goods_fail("normal Main readiness fault: " + JSON.stringify(last))
        if ready and loaded and controls:
            return true
        await process_frame
    return _goods_fail("bounded actual Main/publication readiness expired: " + JSON.stringify(last))


func _loop_set_speed(name: String, multiplier: int) -> bool:
    if not _sn_remaining("normal_speed_" + name) or not await _sn_ready(_sn_phase_deadline, name):
        return false
    var global_deadline: int = _deadline_msec
    _deadline_msec = mini(global_deadline, _sn_phase_deadline)
    var accepted: bool = await super._loop_set_speed(name, multiplier)
    _deadline_msec = global_deadline
    if not _sn_remaining("normal_speed_after_" + name):
        return false
    return accepted


func _loop_wait_receipt(start: int, kind: String, id: String = "") -> bool:
    if not _sn_remaining("actual_receipt_" + kind):
        return false
    var global_deadline: int = _deadline_msec
    _deadline_msec = mini(global_deadline, _sn_phase_deadline)
    var accepted: bool = await super._loop_wait_receipt(start, kind, id)
    _deadline_msec = global_deadline
    if not _sn_remaining("actual_receipt_after_" + kind):
        return false
    return accepted


func _loop_wait_batch_resolved(batch: int) -> bool:
    if not _sn_remaining("actual_full_batch"):
        return false
    var global_deadline: int = _deadline_msec
    _deadline_msec = mini(global_deadline, _sn_phase_deadline)
    var accepted: bool = await super._loop_wait_batch_resolved(batch)
    _deadline_msec = global_deadline
    if not _sn_remaining("actual_full_batch_after"):
        return false
    return accepted


func _loop_save_public_action_input(_batch: int) -> void:
    pass # No diagnostic authority .var dump; bounded own/public facts suffice.


func _loop_save_screen_input() -> void:
    pass # No performance snapshot/experiment in this economy slice.


func _loop_wait_for_submission() -> bool:
    _sn_new_phase()
    var maintenance_finished: bool = false
    var resumed: bool = false
    while _sn_remaining("next_submission"):
        var phase: String = _loop_phase()
        if phase == "submission":
            return await _sn_ready(_sn_phase_deadline, "PauseButton")
        if phase in ["settled", "failed"]:
            _sn_record("standard_terminal_before_slice_complete")
            return _goods_fail("formal standard match ended before slice milestones; no goal override")
        if not await _sn_ready(_sn_phase_deadline):
            return false
        if phase == "maintenance":
            var pacing: Dictionary = _screen.get("_pacing_state") as Dictionary
            if int(pacing.get("requested_multiplier", -1)) == 0 and not resumed:
                if not await _loop_set_speed("Speed4xButton", 4):
                    return false
                resumed = true
            var finish: Button = _visible_button("FinishMaintenanceButton")
            if not maintenance_finished and finish != null and _loop_control_live(finish):
                var receipt_start: int = _loop_receipts.size()
                if not await _loop_click(finish, "standard_normal_maintenance_finish_once") or not await _loop_wait_receipt(receipt_start, "maintenance.finish"):
                    return _goods_fail("normal standard maintenance finish not accepted")
                maintenance_finished = true
        await process_frame
    return false


func _goods_goal_pending() -> bool:
    var chapter: Dictionary = _runtime.get("_v076_chapter_start_contract") as Dictionary
    var phase: String = _loop_phase()
    if phase in ["settled", "failed"]:
        _sn_record("standard_terminal_boundary")
    return _chapter_expect(chapter.is_empty() and phase not in ["settled", "failed"], "explicit standard remains nonchapter under unchanged standard victory rules")


func _chapter_record(stage: String) -> void:
    _sn_record(stage) # Observe standard own state, never chapter progress/coordinator.


func _sn_visible_warehouse() -> bool:
    var rail: Control = _screen.find_child("TrackRail", true, false) as Control
    for child in (rail.get_children() if rail != null else []):
        if child is Control and child.has_method("payload"):
            var payload: Dictionary = child.call("payload") as Dictionary
            if payload.get("claimable") == true and payload.get("card_definition_id", payload.get("definition_id")) == "facility.warehouse.industry.rank_1" and _loop_control_live(child as Control):
                return true
    return false


func _sn_install_available(mode: String) -> bool:
    if _goods_queue_size() >= 5:
        return false
    for value in (_screen.get("_v075_snapshot") as Dictionary).get("commodity_install_actions", []) as Array:
        var option: Dictionary = value as Dictionary
        if option.get("commodity_id") == SN_PRODUCT and option.get("commodity_mode") == mode and option.get("target_region_id") == _goods_region:
            return true
    return false


func _sn_drive() -> bool:
    var core: Object = _goods_core()
    if not is_instance_valid(core):
        return _goods_fail("explicit standard candidate did not create a Native Core")
    _goods_core_instance = core.get_instance_id()
    _goods_session = str(_runtime.get("_v076_commodity_session"))
    for unused_batch in range(_loop_max_batches):
        if _loop_phase() != "submission" and not await _loop_wait_for_submission():
            return false
        _sn_new_phase()
        if not await _loop_set_speed("PauseButton", 0) or not _goods_goal_pending():
            return false
        _second_observe_draw()
        if _second_purchase.is_empty() and _sn_visible_warehouse():
            if not _sn_remaining("normal_paid_warehouse_purchase") or not await _pressure_buy_warehouse():
                return false
            _sn_record("warehouse_actual_bought_to_discard")
        for claim in range(2):
            if _goods_claims.size() >= 2:
                break
            if not _sn_remaining("visible_matching_claim") or not await _goods_claim_visible():
                break
        if not _failures.is_empty():
            return false
        var counts: Dictionary = _pressure_counts(_pressure_view())
        if int(counts.get("production", 0)) >= 1 and not _sn_production_interval_read:
            if not await _sn_observe("actual_production_interval_before_demand", 200):
                return false
            _sn_production_interval_read = true
        if int(counts.get("production", 0)) >= 1 and int(counts.get("demand", 0)) >= 1 and not _sn_sale_passed:
            _sn_pair_passed = _sn_verify_pair_and_consumes()
            if not _sn_pair_passed or not await _sn_observe("actual_matching_sales_before_asset_refresh", 200):
                return false
            var completed: Dictionary = _pressure_view().get("completed_gdp_milli", {}) as Dictionary
            _sn_sale_passed = _chapter_expect(int(completed.get("industry", 0)) >= GoodsAsset.DEFAULT_GDP_MILLI_PER_ASSET and _sn_matching_sales_exist(), "real product sales earn unchanged asset threshold before lock")
            _sn_refresh_required = _sn_sale_passed
            if not _sn_sale_passed:
                return false
        # A third same-SKU is optional and still comes from the real own rail.
        # The original two-card matching/consumption proof must pass first.
        # No third offer is invented; equal1P1D never promises warehouse sale.
        if _sn_pair_passed and _goods_claims.size() == 2:
            if not _sn_remaining("optional_actual_third_same_SKU_claim"):
                return false
            var previous_claims: int = _goods_claims.size()
            await _goods_claim_visible()
            if not _failures.is_empty():
                return false
            if _goods_claims.size() > previous_claims:
                _sn_record("optional_third_same_SKU_actually_claimed")
        if _sn_pair_passed and _goods_claims.size() == 3 and _goods_queues.size() == 2 and _sn_install_available("demand"):
            if not _sn_remaining("optional_normal_second_demand_install") or not await _goods_install_visible("demand"):
                return false
        if int(counts.get("production", 0)) < 1 and _sn_install_available("production"):
            if not _sn_remaining("normal_production_install") or not await _goods_install_visible("production"):
                return false
        # Read the actual production interval first; zero stock is not called a buffer.
        if int(counts.get("production", 0)) >= 1 and _sn_production_interval_read and int(counts.get("demand", 0)) < 1 and _sn_install_available("demand"):
            if not _sn_remaining("normal_demand_install") or not await _goods_install_visible("demand"):
                return false
        for unused_play in range(5):
            if _goods_queue_size() >= 5:
                break
            if not _sn_remaining("actual_starter_or_paid_facility_choice") or not await _pressure_wait_published():
                return false
            var play_before: int = _loop_plays.size()
            var income_ready: bool = _sn_sale_passed and int((_chapter_local_assets().get("values", {}) as Dictionary).get("industry", 0)) >= 1
            var attempted: bool = false
            if income_ready:
                attempted = await _loop_try_play(_loop_batch())
            else:
                attempted = await _goods_try_preparation_play(_loop_batch())
            if not attempted:
                break
            if _loop_plays.size() > play_before:
                var play: Dictionary = _loop_plays.back()
                if _goods_region.is_empty() and play.get("actual_primary_color") == "industry" and (play.get("target", {}) as Dictionary).get("facility_type") in ["factory", "market"]:
                    _goods_region = str((play.get("target", {}) as Dictionary).get("target_region_id", ""))
        if not _chapter_expect(_goods_queue_size() > 0, "every preparation resolves genuine legal action, not empty random-supply wait"):
            _sn_record("actual_no_legal_preparation_action")
            return false
        if not _sn_remaining("normal_fixed_lock_and_full_batch") or not await _goods_lock_and_resolve("standard_native_nonempty", _sn_refresh_required):
            return false
        _sn_refresh_required = false
        _loop_completed_batches += 1
        if _goods_queues.size() == 3 and _sn_extra_demand_proof.is_empty() and not _sn_verify_extra_demand():
            return false
        for value in _pressure_view().get("warehouse_buffers", []) as Array:
            var fact: Dictionary = value as Dictionary
            if fact.get("owner_id") == str(_runtime.call("local_player_id")) and fact.get("industry_id") == "industry" and fact.get("region_id") == _goods_region:
                _pressure_warehouse_id = str(fact.get("facility_id", ""))
        _sn_record("actual_standard_nonempty_batch_complete")
        if not _pressure_warehouse_id.is_empty():
            _sn_paid_built = _sn_verify_paid_warehouse()
            if not _sn_paid_built or not await _loop_wait_for_submission():
                return false
            _sn_new_phase()
            if not await _loop_set_speed("PauseButton", 0) or not await _sn_observe("actual_automatic_warehouse_in_out", 500):
                return false
            _sn_warehouse_sale = _sn_verify_warehouse_flow()
            if not _sn_warehouse_sale:
                return false
            return _sn_remaining("final_slice_boundary") and _sn_pair_passed and _sn_sale_passed and _sn_verify_local_dto("final_same_viewer")
    _sn_record("bounded_standard_supply_draw_end")
    return _goods_fail("bounded slice lacks matching goods/paid warehouse before normal end; inspect supply/draw/payment milestones")


func _sn_observe(stage: String, requested_ticks: int) -> bool:
    if not _sn_remaining(stage) or not await _pressure_wait_published():
        return false
    var start: Dictionary = _pressure_sample(stage + "_start")
    _pressure_samples.append(start)
    _sn_record(stage + "_paused_start")
    var tick: int = int(start.get("world_tick", -1))
    if not await _loop_set_speed("Speed4xButton", 4):
        return false
    var deadline: int = mini(_sn_phase_deadline, Time.get_ticks_msec() + 20000)
    while Time.get_ticks_msec() < deadline:
        if _loop_phase() != "submission":
            _sn_record(stage + "_normal_phase_changed")
            return _goods_fail("normal standard phase/terminal interrupted observation; no timer override: " + stage)
        if int(_pressure_view().get("world_tick", -1)) - tick >= requested_ticks:
            break
        if float((_screen.get("_v075_snapshot") as Dictionary).get("submission_seconds_remaining", 0.0)) <= 2.0:
            return _goods_fail("actual tick interval cannot fit remaining standard submission: " + stage)
        await process_frame
    if not await _loop_set_speed("PauseButton", 0):
        return false
    var ending: Dictionary = _pressure_sample(stage + "_end")
    _pressure_samples.append(ending)
    _sn_record(stage + "_paused_end")
    if not _chapter_expect(int(ending.get("world_tick", -1)) - tick >= requested_ticks, "actual committed ticks cover declared observation: " + stage):
        return false
    var sold_delta: int = int((ending.get("totals", {}) as Dictionary).get("sold", 0)) - int((start.get("totals", {}) as Dictionary).get("sold", 0))
    var gdp_delta: int = int(ending.get("seller_gdp_milli", 0)) - int(start.get("seller_gdp_milli", 0))
    return _chapter_expect(sold_delta == gdp_delta, "own physical product sales equal own sale GDP at unchanged candidate conversion; transfers are not GDP")


func _sn_matching_sales_exist() -> bool:
    var actor: String = str(_runtime.call("local_player_id"))
    for value in _pressure_view().get("sale_receipts", []) as Array:
        var sale: Dictionary = value as Dictionary
        if sale.get("seller_owner_id") == actor and sale.get("product_id") == SN_PRODUCT and int(sale.get("quantity_quanta", 0)) > 0 and int(sale.get("gdp_milli", 0)) > 0:
            return true
    return false


func _sn_verify_pair_and_consumes() -> bool:
    if not _chapter_expect(_goods_claims.size() == 2 and _pressure_counts(_pressure_view()) == {"production": 1, "demand": 1}, "two actual same-SKU owned sources independently commit one production/one demand"):
        return false
    return _goods_verify_consumes()


func _sn_verify_paid_warehouse() -> bool:
    if not _chapter_expect(_second_draw_batch > int(_second_purchase.get("batch", -1)) and _second_hand_visible_batch >= _second_draw_batch and not _second_paid_changes.is_empty(), "real bought discard instance reaches later draw/hand and one-asset reservation"):
        return false
    var state: Dictionary = _runtime.get("_facility_state") as Dictionary
    var queue: Array = state.get("authority_queue", []) as Array
    var receipts: Array = state.get("resolution_receipts", []) as Array
    if not _chapter_expect(state.get("status") == "resolved" and queue.size() == receipts.size(), "actual full facility batch authority/receipt order is paired"):
        return false
    for index in range(queue.size()):
        var action: Dictionary = (queue[index] as Dictionary).get("action", {}) as Dictionary
        var receipt: Dictionary = receipts[index] as Dictionary
        if action.get("source_card_instance_id") != _second_card_id:
            continue
        var identity: bool = not str(action.get("action_id", "")).is_empty() and action.get("action_id") == receipt.get("action_id") and action.get("facility_action_mode") == "BUILD_NEW" and action.get("facility_type") == "warehouse" and action.get("origin_class") == "standard" and receipt.get("outcome_id") == "facility_action_resolved" and receipt.get("facility_created") == true and receipt.get("asset_reservation_consumed") == true
        var played: bool = false
        for value in _loop_plays:
            var play: Dictionary = value as Dictionary
            var target: Dictionary = play.get("target", {}) as Dictionary
            if play.get("card_instance_id") == _second_card_id and play.get("accepted") == true and int(play.get("actual_primary_asset_cost", -1)) == 1 and target.get("target_region_id") == _goods_region and target.get("target_slot_id") == action.get("target_slot_id") and target.get("facility_type") == "warehouse" and target.get("facility_action_mode") == "BUILD_NEW":
                played = true
        var owned: Dictionary = {}
        for value in _loop_owned_facilities():
            var slot: Dictionary = value as Dictionary
            if slot.get("slot_id") == action.get("target_slot_id") and slot.get("facility_id") == _pressure_warehouse_id and slot.get("facility_type") == "warehouse" and slot.get("region_id") == _goods_region and slot.get("industry_id") == "industry":
                owned = slot.duplicate(true)
        _second_resolution_evidence = {"source_card_instance_id": _second_card_id, "action_id": action.get("action_id"), "target_slot_id": action.get("target_slot_id"), "reserved_assets": action.get("reserved_assets"), "actual_resolution_receipt": receipt.duplicate(true), "actual_owned_slot": owned}
        return _chapter_expect(identity and played and not owned.is_empty(), "matching ordinary warehouse source/action/slot/owned-facility/full receipt consumes one reserved asset and creates real same-region warehouse")
    return _goods_fail("actual standard warehouse full-batch payment receipt absent")


func _sn_verify_warehouse_flow() -> bool:
    var view: Dictionary = _pressure_view()
    var received: int = 0
    var sold: int = 0
    for value in view.get("stocks", []) as Array:
        var stock: Dictionary = value as Dictionary
        if stock.get("facility_id") == _pressure_warehouse_id and stock.get("product_id") == SN_PRODUCT:
            received += int(stock.get("received_quanta", 0))
            sold += int(stock.get("sold_quanta", 0))
    var matched: bool = false
    for value in view.get("sale_receipts", []) as Array:
        var sale: Dictionary = value as Dictionary
        if sale.get("seller_owner_id") == str(_runtime.call("local_player_id")) and sale.get("product_id") == SN_PRODUCT and sale.get("source_facility_id") == _pressure_warehouse_id and int(sale.get("quantity_quanta", 0)) > 0 and int(sale.get("gdp_milli", 0)) > 0:
            matched = true
    return _chapter_expect(received > 0 and sold > 0 and matched, "actual automatic warehouse receives and later sells real product; no surplus is a real failed milestone")


func _sn_verify_local_dto(stage: String) -> bool:
    var actor: String = str(_runtime.call("local_player_id"))
    var snap: Dictionary = _screen.get("_v075_snapshot") as Dictionary
    var dto: Dictionary = _flow.call("local_commodity_display_snapshot") as Dictionary
    var economy: Dictionary = dto.get("commodity_economy", {}) as Dictionary
    var ok: bool = dto.get("accepted") == true and dto.get("schema") == "v076.local_commodity_display.v1" and dto.get("viewer_id") == actor and economy.get("owner_id") == actor and dto.get("session_id") == str(_runtime.get("_v076_commodity_session")) and dto.get("session_id") == economy.get("session_id") and dto.get("match_id") == snap.get("match_id") and dto.get("phase") == snap.get("phase") and dto.get("batch_id") == snap.get("batch_id") and economy.get("profile_id") == SN_PROFILE_ID and economy.get("economic_policy") == SN_PROFILE_ID
    for field in ["stocks", "installations", "warehouse_buffers"]:
        for value in economy.get(field, []) as Array:
            if value is Dictionary and (value as Dictionary).has("owner_id"):
                ok = ok and (value as Dictionary).get("owner_id") == actor
    return _chapter_expect(ok, "same-session/viewer/phase/batch local Native DTO preserves own-stock privacy: " + stage)


func _sn_record(stage: String) -> void:
    if not is_instance_valid(_runtime) or not is_instance_valid(_screen):
        return
    var sample: Dictionary = _pressure_sample(stage) if is_instance_valid(_goods_core()) else {}
    var snap: Dictionary = _screen.get("_v075_snapshot") as Dictionary
    var preview: Label = _screen.get("_commodity_hand_preview_label") as Label
    var details: Label = _screen.find_child("CurrentActionDetails", true, false) as Label
    var feedback: Label = _screen.get("_action_status") as Label
    var hand: Array = ((snap.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("hand", []) as Array
    var hand_seen: bool = false
    for value in hand:
        hand_seen = hand_seen or (value as Dictionary).get("instance_id") == _second_card_id
    _sn_readings.append({"stage": stage, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
        "published_phase": _loop_phase(), "actual_owner_phase": str(_runtime.get("_phase")), "batch": _loop_batch(), "own_sample": sample,
        "warehouse_timechain": {"purchased": not _second_purchase.is_empty(), "purchase_batch": _second_purchase.get("batch", -1), "draw_batch": _second_draw_batch, "hand_visible_batch": _second_hand_visible_batch, "actual_card_in_current_hand": hand_seen, "own_assets": _chapter_local_assets(), "normal_pay_quote": (snap.get("submission_asset_affordability_by_card", {}) as Dictionary).get(_second_card_id, {}), "actual_paid_changes": _second_paid_changes, "used": not _pressure_warehouse_id.is_empty()},
        "local_UI": {"preview_text": preview.text if preview != null else "", "preview_tooltip": preview.tooltip_text if preview != null else "", "details_text": details.text if details != null else "", "feedback": feedback.text if feedback != null else "", "pace": (_screen.get("_pacing_state") as Dictionary).duplicate(true)},
        "milestones": {"pair": _sn_pair_passed, "sale": _sn_sale_passed, "paid_build": _sn_paid_built, "warehouse_sale": _sn_warehouse_sale}})


func _sn_source_gate(stage: String) -> bool:
    if not _sn_epoch.begins_with("standard-native-") or not _sn_bindings_path.to_lower().begins_with("e:/spacesyndicatedata/development/") or _sn_bindings_sha.length() != 64:
        return _goods_fail("fresh standard-native epoch/exact E bindings SHA required; no old1172/warehouse pins")
    if not FileAccess.file_exists(_sn_bindings_path) or FileAccess.get_sha256(_sn_bindings_path).to_upper() != _sn_bindings_sha:
        return _goods_fail("actual new bindings file absent/SHA mismatch")
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_sn_bindings_path))
    if not data is Array or (data as Array).size() < 107:
        return _goods_fail("full current production plus six parents and this leaf bindings required")
    var seen: Dictionary = {}
    var observed: Array[Dictionary] = []
    var mismatches: Array[String] = []
    for value in data as Array:
        if not value is Dictionary:
            return _goods_fail("binding row must be closed path/sha256 dictionary")
        var row: Dictionary = value as Dictionary
        if row.size() != 2 or typeof(row.get("path")) != TYPE_STRING or typeof(row.get("sha256")) != TYPE_STRING:
            return _goods_fail("binding row schema invalid")
        var relative: String = str(row.path).trim_prefix("res://")
        var expected: String = str(row.sha256).to_upper()
        if relative.is_empty() or relative.contains("..") or relative.contains(":") or seen.has(relative) or expected.length() != 64:
            return _goods_fail("binding path/duplicate/SHA invalid")
        var actual: String = FileAccess.get_sha256("res://" + relative).to_upper()
        seen[relative] = true
        observed.append({"path": relative, "expected_sha256": expected, "actual_sha256": actual, "matched": actual == expected})
        if actual != expected:
            mismatches.append(relative)
    var self_path: String = str(get_script().resource_path).trim_prefix("res://")
    for required in SN_PARENTS + ["scenes/main.tscn", self_path,
            "scripts/v075_runtime/v075_application_flow.gd", "scripts/v075_runtime/v075_runtime_owner.gd",
            "scripts/v076/economy/v076_standard_commodity_candidate_contract.gd",
            "scripts/v076/economy/v076_commodity_chain_candidate_profile.gd",
            "scripts/v076/economy/v076_commodity_runtime_core.gd",
            "scripts/ui/v075/v075_sample_game_screen.gd", "scripts/ui/v076/v076_candidate_commodity_player_text.gd", "scenes/ui/v075/V075SampleGameScreen.tscn"]:
        if not seen.has(required):
            mismatches.append("missing_required:" + str(required))
    var report: Dictionary = {"schema": "V076StandardNativeSourceGateV1", "epoch": _sn_epoch, "stage": stage,
        "bindings_sha256": _sn_bindings_sha, "count": observed.size(), "self_path": self_path,
        "mismatches": mismatches, "bindings": observed}
    var reference: Dictionary = _sn_write_artifact("source-" + stage + ".json", report, 65536)
    _sn_source_refs.append(reference)
    return _chapter_expect(mismatches.is_empty() and bool(reference.get("readback_equal", false)), "new full source before/after bindings match actual leaf: " + stage)


func _sn_write_artifact(name: String, value: Variant, limit: int = SN_FILE_LIMIT) -> Dictionary:
    var text: String = JSON.stringify(value)
    var bytes: PackedByteArray = text.to_utf8_buffer()
    if bytes.size() > limit or _sn_artifact_count >= 5 or _sn_artifact_bytes + bytes.size() > SN_TOTAL_LIMIT:
        _goods_fail("finite standard artifact cap exceeded: " + name)
        return {"accepted": false, "name": name, "bytes": bytes.size(), "limit": limit}
    var path: String = _capture_root.path_join(name)
    var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        _goods_fail("E artifact cannot write: " + name)
        return {"accepted": false}
    file.store_buffer(bytes)
    file.close()
    var readback: PackedByteArray = FileAccess.get_file_as_bytes(path)
    var equal: bool = readback == bytes and readback.get_string_from_utf8() == text
    if not equal:
        _goods_fail("complete UTF8 artifact readback differs: " + name)
    _sn_artifact_count += 1
    _sn_artifact_bytes += bytes.size()
    return {"accepted": equal, "name": name, "path": path, "bytes": bytes.size(), "sha256": FileAccess.get_sha256(path), "row_count": value.size() if value is Array else 1, "readback_equal": equal}


func _finish() -> void:
    if _sn_finalizing:
        return
    _sn_finalizing = true
    if not _capture_root.is_empty():
        if is_instance_valid(_runtime):
            _sn_record("actual_final_or_failure_boundary")
            _sn_end = {"published_phase": _loop_phase(), "actual_owner_phase": str(_runtime.get("_phase")), "batch": _loop_batch(), "own_assets": _chapter_local_assets(), "public_progress_points": (_screen.get("_v075_snapshot") as Dictionary).get("public_progress_points"), "published_standard_settlement": (_screen.get("_v075_snapshot") as Dictionary).get("final_settlement", {}), "current_tick_gate": _flow.call("pending_submission_tick_snapshot"), "publication_gate": _flow.call("projection_publication_snapshot"), "actual_own_world_tick": _pressure_view().get("world_tick", -1), "warehouse_purchase_batch": _second_purchase.get("batch", -1), "warehouse_draw_batch": _second_draw_batch, "warehouse_hand_visible_batch": _second_hand_visible_batch, "warehouse_built": _sn_paid_built, "warehouse_sale": _sn_warehouse_sale}
        if not _sn_bindings_path.is_empty() and _sn_source_refs.size() == 1:
            _sn_source_gate("after")
        var inputs: Dictionary = _sn_write_artifact("normal-inputs.json", _input_trace)
        var receipts: Dictionary = _sn_write_artifact("local-receipts.json", _loop_receipts)
        # One finite own-evidence payload, rather than duplicating these arrays
        # in both the main manifest and many repeated stage snapshots.
        var own_data: Dictionary = {"schema": "V076StandardNativeOwnEvidenceV1",
            "readings": _sn_readings, "actual_own_supply": _goods_supply,
            "actual_acquisitions": _goods_claims, "actual_warehouse_purchase": _second_purchase,
            "actual_effective_facility_choices": _sn_strategy_decisions, "actual_optional_extra_demand": _sn_extra_demand_proof,
            "actual_owner_private_lifecycle": _second_lifecycle, "actual_install_queues": _goods_queues,
            "actual_selection_proofs": _goods_selection_proofs, "actual_paid_resolution": _second_resolution_evidence,
            "actual_native_consumptions": _goods_native_consumes,
            "actual_GDP_lock_refresh": _goods_refresh_proof, "actual_batches": _goods_batches,
            "actual_plays": _loop_plays, "physical_samples": _pressure_samples}
        var readings: Dictionary = _sn_write_artifact("own-readings.json", own_data)
        readings["component_counts"] = {"readings": _sn_readings.size(), "own_supply": _goods_supply.size(),
            "claims": _goods_claims.size(), "lifecycle": _second_lifecycle.size(),
            "install_queues": _goods_queues.size(), "native_consumptions": _goods_native_consumes.size(),
            "selection_proofs": _goods_selection_proofs.size(),
            "batches": _goods_batches.size(), "plays": _loop_plays.size(), "physical_samples": _pressure_samples.size()}
        if _sn_status == "PASS" and (Time.get_ticks_msec() >= _deadline_msec or Time.get_ticks_msec() >= _sn_phase_deadline):
            _goods_fail("final source/readback boundary exceeded original90s/600s budgets")
        if not _failures.is_empty():
            _sn_status = "FAIL"
        var manifest: Dictionary = {"schema": "V076NaturalStandardNativeGoodsSliceV1", "status": _sn_status,
            "source_epoch": _sn_epoch, "source_before_after": _sn_source_refs,
            "checks": _chapter_checks, "passed_checks": _chapter_passed_checks,
            "actual_Main": MAIN_SCENE, "window_size": {"width": _chapter_visual_size.x, "height": _chapter_visual_size.y},
            "normal_UI_candidate_mode": SN_PROFILE_ID, "normal_menu_action": _sn_menu_route, "chapter": false,
            "seed": _sn_seed, "player_count": _loop_players, "region_count": 16, "normal_configuration": _normal_configuration,
            "actual_genesis": _sn_genesis, "actual_final": _sn_end,
            "driver_revision": "r3_normal_players_paired_site", "requested_standard_seed": _sn_seed_text, "actual_normal_seed": _sn_seed,
            "requested_standard_players": _sn_player_text, "actual_standard_players": _loop_players,
            "actual_full_batch_count": _goods_batches.size(), "actual_stage_count": _sn_phase_count,
            "milestones": {"production_matching": _sn_pair_passed, "real_sale_GDP": _sn_sale_passed, "paid_warehouse": _sn_paid_built, "warehouse_in_out_sale": _sn_warehouse_sale},
            "normal_inputs": inputs, "local_receipts": receipts, "own_readings": readings,
            "wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_wall_seconds": 600, "maximum_phase_seconds": 90,
            "maximum_nonempty_batches": _loop_max_batches, "artifact_count": _sn_artifact_count, "artifact_total_bytes": _sn_artifact_bytes,
            "direct_gameplay_command_count": 0, "runtime_state_injection_count": 0, "fixture_progress_count": 0,
            "frame_readback_count": 0, "realtime_video_count": 0, "human_fun_proven": false, "FPS_acceptance": false,
            "standard_terminal_qualified": false, "cross_instance_save_restore_qualified": false,
            "strict_same_tick_causal_comparison": false, "net_warehouse_profit_proven": false,
            "limits": ["initial pure seed/DBG discovery is fixture only; real own-visible sources decide", "standard facility-action threshold/winner ordering unchanged; terminal-before-warehouse is real FAIL", "original two exact-SKU matching proof plus optional real third same-SKU demand; no guaranteed surplus/no forced warehouse sales", "players4/6 are actual existing setup options; six-player natural result is distinct from failed4p190/198", "candidate rates unchanged; no new Sun/cross-region logistics", "new-run-only; rollback is not player Save/Continue", "no rival private state exported or used for decisions"],
            "failures": _failures}
        var text: String = JSON.stringify(manifest)
        if text.to_utf8_buffer().size() > SN_FILE_LIMIT or _sn_artifact_bytes + text.to_utf8_buffer().size() > SN_TOTAL_LIMIT:
            _goods_fail("finite manifest exceeded192KiB cap; actual sidecars preserved")
            manifest = {"schema": "V076NaturalStandardNativeGoodsSliceV1", "status": "FAIL", "source_epoch": _sn_epoch, "actual_final": _sn_end, "source_before_after": _sn_source_refs, "normal_inputs": inputs, "local_receipts": receipts, "own_readings": readings, "original_manifest_bytes": text.to_utf8_buffer().size(), "failures": _failures}
            text = JSON.stringify(manifest)
            _sn_status = "FAIL"
        var file: FileAccess = FileAccess.open(_capture_root.path_join("manifest.json"), FileAccess.WRITE)
        if file == null:
            _goods_fail("manifest E write failed")
            _sn_status = "FAIL"
        else:
            file.store_string(text)
            file.close()
            if FileAccess.get_file_as_string(_capture_root.path_join("manifest.json")) != text:
                _goods_fail("manifest full UTF8 readback mismatch")
                _sn_status = "FAIL"
    else:
        _sn_status = "FAIL"
    print("STANDARD_NATIVE_SLICE|status=%s|checks=%d|passed=%d|failures=%d|source_epoch=%s|pair=%s|sale=%s|warehouse=%s|ware_sale=%s" % [_sn_status, _chapter_checks, _chapter_passed_checks, _failures.size(), _sn_epoch, _sn_pair_passed, _sn_sale_passed, _sn_paid_built, _sn_warehouse_sale])
    await _frames(2)
    quit(0 if _sn_status == "PASS" else 1)


# Exact inherited normal setup gestures, with only the GUI seed text configurable.
func _loop_start_normal_game(restarted: bool) -> bool:
    if not restarted:
        var lobby := _application.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
        if lobby == null or not lobby.is_visible_in_tree() or not lobby.has_method("get_action_button"):
            _fail("formal initial menu has no visible New Run")
            return false
        if not await _loop_click(lobby.call("get_action_button", "new_run") as Button, "normal_menu_new_run"):
            _fail("New Run did not receive a normal pointer release")
            return false
        await _frames(6)
    var players := _screen.find_child("PlayerCountOption", true, false) as OptionButton
    var seed := _screen.find_child("SeedInput", true, false) as LineEdit
    var regions := _screen.find_child("RegionCountSpinBox", true, false) as SpinBox
    if players == null or seed == null or regions == null:
        _fail("normal New Game setup controls are absent")
        return false
    var player_index := -1
    for index in range(players.item_count):
        if players.get_item_text(index).strip_edges() == str(_loop_players):
            player_index = index
    if player_index < 0:
        _fail("normal PlayerCountOption has no item for %d players" % _loop_players)
        return false
    if not await _loop_select_option(players, player_index, "normal_setup_player_count"):
        return false
    if seed.text != str(_sn_seed) and not await _loop_replace_text(seed, str(_sn_seed)):
        return false
    if int(regions.value) != 16 and not await _loop_replace_text(regions.get_line_edit(), "16"):
        return false
    for row in [{"name": "GeographyComplexityOption", "metadata": "STANDARD"}, {"name": "LandOceanProfileOption", "metadata": "BALANCED"}]:
        var option := _screen.find_child(str(row["name"]), true, false) as OptionButton
        if option == null:
            _fail("normal setup is missing %s" % str(row["name"]))
            return false
        var selected := -1
        for index in range(option.item_count):
            if str(option.get_item_metadata(index)) == str(row["metadata"]):
                selected = index
        if selected < 0:
            _fail("normal %s has no metadata item %s" % [str(row["name"]), str(row["metadata"])])
            return false
        if not await _loop_select_option(option, selected, "normal_setup_%s" % str(row["name"])):
            return false
    _normal_configuration = {"players": _loop_players, "seed": seed.text, "regions": int(regions.value), "complexity": "STANDARD", "profile": "BALANCED", "changed_by_normal_pointer_and_popup_keyboard": true}
    if players.selected != player_index or seed.text != str(_sn_seed) or int(regions.value) != 16:
        _fail("normal setup controls did not retain selected configuration")
        return false
    var receipt_start := _loop_receipts.size()
    var start_accepted := false
    for attempt in range(3):
        # Reacquire the live button after a failed normal press. Never repeat an
        # accepted start or inject a command to compensate for pointer delivery.
        for index in range(receipt_start, _loop_receipts.size()):
            var receipt := _loop_receipts[index]
            if str(receipt.get("intent_kind", "")) == "new_game.start" and bool(receipt.get("accepted", false)):
                start_accepted = true
        if start_accepted or _loop_phase() == "submission":
            break
        var start := _visible_button("StartConfiguredButton")
        if start == null:
            break
        var delivered := await _loop_click(start, "normal_configured_start_attempt_%d" % (attempt + 1))
        if delivered:
            start_accepted = await _loop_wait_receipt(receipt_start, "new_game.start")
        await _frames(4)
    for index in range(receipt_start, _loop_receipts.size()):
        var receipt := _loop_receipts[index]
        if str(receipt.get("intent_kind", "")) == "new_game.start" and bool(receipt.get("accepted", false)):
            start_accepted = true
    if not start_accepted:
        _fail("normal configured Start did not accept new_game.start")
        return false
    if not await _wait_match_started(30000):
        _fail("normal new match did not present its initial projection")
        return false
    var skip := _visible_button("CoachSkipAll")
    if skip != null:
        if not await _loop_click(skip, "normal_coach_skip_all"):
            _fail("visible CoachSkipAll did not accept its normal pointer gesture")
            return false
        await _frames(4)
    return true


func _sn_public_site(region: String) -> Array[Dictionary]:
    var rows: Array[Dictionary] = []
    var snapshot: Dictionary = _screen.get("_v075_snapshot") as Dictionary
    for value in (snapshot.get("map_player_projection", {}) as Dictionary).get("public_facility_slots", []) as Array:
        if not value is Dictionary:
            continue
        var row: Dictionary = value as Dictionary
        if str(row.get("region_id", "")) != region or row.get("industry_id") != _goods_color or row.get("facility_type") not in ["factory", "market", "warehouse"]:
            continue
        rows.append({"slot_id": row.get("slot_id"), "region_id": row.get("region_id"), "facility_type": row.get("facility_type"),
            "industry_id": row.get("industry_id"), "occupancy": row.get("occupancy"),
            "owner_id": row.get("owner_public_id", row.get("owner_player_id", row.get("owner_id", ""))),
            "facility_id": row.get("facility_id"), "rank": row.get("rank"), "slot_generation": row.get("slot_generation")})
    return rows


func _sn_public_site_available(region: String) -> bool:
    var slots: Array[Dictionary] = _sn_public_site(region)
    if slots.size() != 3:
        return false # Missing public data is not an assumed empty slot.
    var seen: Dictionary = {}
    var actor: String = str(_runtime.call("local_player_id"))
    for slot in slots:
        var type: String = str(slot.get("facility_type", ""))
        if seen.has(type) or (slot.get("occupancy") != "empty" and not (slot.get("occupancy") == "occupied" and slot.get("owner_id") == actor)):
            return false
        seen[type] = true
    return seen.has("factory") and seen.has("market") and seen.has("warehouse")


func _loop_choose_facility(options: Array[Dictionary]) -> Dictionary:
    if options.is_empty() or str(options[0].get("industry_id", "")) != _goods_color:
        return super._loop_choose_facility(options)
    var eligible: Array[Dictionary] = []
    for option in options:
        var region: String = str(option.get("target_region_id", ""))
        if option.get("facility_action_mode") != "BUILD_NEW" or (not _goods_region.is_empty() and region != _goods_region):
            continue
        if _goods_region.is_empty() and not _sn_public_site_available(region):
            continue
        eligible.append(option)
    # Prefer an already-owned counterpart; otherwise prefer publicly uncontested
    # paired sites. No future AI choice or hidden queue is inspected/guaranteed.
    var paired: Array[Dictionary] = []
    var public_clear: Array[Dictionary] = []
    var actor: String = str(_runtime.call("local_player_id"))
    for option in eligible:
        var region: String = str(option.get("target_region_id", ""))
        var opposite: String = "market" if option.get("facility_type") == "factory" else "factory"
        for slot in _sn_public_site(region):
            if slot.get("facility_type") == opposite and slot.get("occupancy") == "occupied" and slot.get("owner_id") == actor:
                paired.append(option)
                break
        if not _loop_region_has_enemy(region):
            public_clear.append(option)
    return super._loop_choose_facility(paired if not paired.is_empty() else public_clear if not public_clear.is_empty() else eligible)


func _second_hold_other_keys(keys: Array[String], selected: String) -> void:
    if not selected.begins_with("play:"):
        super._second_hold_other_keys(keys, selected)
        return
    # The original selector scores pre-filtered UI options. Choose from its same
    # live owned hand, but prove a nonempty effective target BEFORE drag/attempt.
    var snapshot: Dictionary = _screen.get("_v075_snapshot") as Dictionary
    var hand: Array = ((snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("hand", []) as Array
    var rail: Control = _screen.find_child("HandRail", true, false) as Control
    var live_ids: Dictionary = {}
    for child in (rail.get_children() if rail != null else []):
        if child is Control and child.has_method("payload") and _loop_control_live(child as Control):
            var payload: Dictionary = child.call("payload") as Dictionary
            live_ids[str(payload.get("instance_id", ""))] = true
    var chosen: String = ""
    var chosen_target: Dictionary = {}
    var best: int = -1
    var candidates: Array[Dictionary] = []
    for value in hand:
        var card: Dictionary = value as Dictionary
        var id: String = str(card.get("instance_id", ""))
        var key: String = "play:%d:%s" % [_loop_batch(), id]
        if not keys.has(key) or not live_ids.has(id) or int(_loop_attempts.get(key, 0)) >= 2:
            continue
        var definition: Dictionary = LoopRegistry.definition(str(card.get("definition_id", "")))
        if definition.get("card_type") not in ["factory", "market", "warehouse"]:
            continue
        var options: Array[Dictionary] = _loop_card_options(id, "facility")
        var target: Dictionary = _loop_choose_facility(options)
        var affordable: bool = ((snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary).get(id, {}) as Dictionary).get("accepted") == true
        var score: int = -1
        if affordable and not target.is_empty():
            if id == _second_card_id and target.get("facility_action_mode") == "BUILD_NEW" and _loop_batch() > int(_second_purchase.get("batch", 0)):
                score = 1000
            elif definition.get("origin_class") == "starter_bootstrap" and int(definition.get("primary_asset_cost", -1)) == 0:
                score = 100 if definition.get("primary_color") == _second_color else 1
                if definition.get("card_type") == "factory":
                    score += 30
        candidates.append({"card_instance_id": id, "definition_id": card.get("definition_id"), "raw_legal_option_count": options.size(),
            "effective_target_available": not target.is_empty(), "affordable": affordable, "strategy_score": score})
        if score > best:
            best = score
            chosen = key
            chosen_target = target.duplicate(true)
    var region: String = str(chosen_target.get("target_region_id", _goods_region))
    if _sn_strategy_decisions.size() >= 60:
        _goods_fail("bounded effective-target strategy report exceeds original12batches*5choices")
        chosen = ""
    else:
        _sn_strategy_decisions.append({"batch": _loop_batch(), "original_selected_key": selected, "actual_effective_selected_key": chosen,
            "current_goods_region": _goods_region, "candidates": candidates,
            "effective_target": {"card_instance_id": chosen_target.get("card_instance_id"), "target_region_id": chosen_target.get("target_region_id"),
                "target_slot_id": chosen_target.get("target_slot_id"), "facility_type": chosen_target.get("facility_type"), "facility_action_mode": chosen_target.get("facility_action_mode")},
            "related_actual_public_slots": _sn_public_site(region), "data_source": "actual local hand/legal actions and public map slots only",
            "empty_effective_target_is_held_without_drag": chosen.is_empty(), "original_rules_targets_and_costs_unchanged": true})
    super._second_hold_other_keys(keys, chosen)


func _sn_verify_extra_demand() -> bool:
    if not _chapter_expect(_sn_pair_passed and _goods_claims.size() == 3 and _goods_queues.size() == 3 and _pressure_counts(_pressure_view()) == {"production": 1, "demand": 2}, "optional third actually acquired same-SKU commits a second real same-region demand after original pair proof"):
        return false
    var queue: Dictionary = _goods_queues[2]
    var binding: Dictionary = queue.get("expected_ui_binding", {}) as Dictionary
    var id: String = str(queue.get("card_instance_id", ""))
    if not _chapter_expect(not id.is_empty() and id != str(_goods_queues[0].card_instance_id) and id != str(_goods_queues[1].card_instance_id) and queue.get("mode") == "demand" and binding.get("target_region_id") == _goods_region and binding.get("facility_type") == "market", "optional demand retains its actual third identity/immutable market target"):
        return false
    var actor: String = str(_runtime.call("local_player_id"))
    var core: Object = ((_runtime.get("_dbg_by_player") as Dictionary).get(actor) as Object)
    var actual: Dictionary = core.call("core_authority_snapshot") as Dictionary
    var matches: Array[Dictionary] = []
    for value in (actual.get("state", {}) as Dictionary).get("commodity_install_history", []) as Array:
        var row: Dictionary = value as Dictionary
        if (row.get("expected_card", {}) as Dictionary).get("instance_id") == id and (row.get("transition", {}) as Dictionary).get("remove") == true:
            matches.append(row.duplicate(true))
    if not _chapter_expect(matches.size() == 1 and _goods_native_consumes.size() == 2, "optional third native identity is consumed once independently; original two-card proof remains intact"):
        return false
    queue["native_consumed"] = true
    _goods_native_consumes.append(matches[0])
    _sn_extra_demand_proof = {"batch": _loop_batch(), "world_tick": _pressure_view().get("world_tick"), "actual_third_claim": _goods_claims[2],
        "actual_queue": queue, "actual_native_history": matches[0], "original_pair_proof_kept": true, "new_rule_or_resource_injection": false}
    return true
