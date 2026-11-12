extends "res://tests/v076_natural_first_chapter_capture.gd"

# E-only formal Main driver candidate. Real first-four progress is required.
# Root must MCP-write/readback, parse, and run through the guarded Hidden entry.
const FifthObjective := preload("res://scripts/v076/chapter/v076_integrated_chapter_objective.gd")
const FifthSourceCore := preload("res://scripts/v075/monster/v075_monster_source_core.gd")
const FifthCapacityPort := preload("res://scripts/v075/monster/v075_character_monster_capacity_port.gd")
const FifthIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const FifthDrawEvidence := preload("res://scripts/v076/chapter/v076_military_chapter_objective.gd")
const FIFTH_ID := "chapter.05.economy_monster_frontier"
const FIFTH_PREREQUISITES := [FIRST_ID, "chapter.02.normal_paid_facility", "chapter.03.twin_monster_families", "chapter.04.first_military_assault"]
const FIFTH_PREFERRED_DEFINITION := "monster.mirror_hunter.technology.rank_1"
const FIFTH_MAX_NONEMPTY_BATCHES_PER_ATTEMPT := 12
const FIFTH_MAX_NONEMPTY_BATCHES_TOTAL := 25
var _fifth_purchases: Array[Dictionary] = []
var _fifth_owned_by_id: Dictionary = {}
var _fifth_draw_by_id: Dictionary = {}
var _fifth_acquire_by_id: Dictionary = {}
var _fifth_native_draw_by_id: Dictionary = {}
var _fifth_visible_by_id: Dictionary = {}
var _fifth_lifecycle: Array[Dictionary] = []
var _fifth_holds: Dictionary = {}
var _fifth_decisions: Array[Dictionary] = []
var _fifth_completions: Array[Dictionary] = []
var _fifth_capacity_evidence: Array[Dictionary] = []
var _fifth_source_evidence: Array[Dictionary] = []
var _fifth_input_diagnostics: Array[Dictionary] = []
var _fifth_free_start_evidence: Dictionary = {}
var _fifth_batch_count := 0
var _fifth_retry_genesis_verified := false
var _fifth_goal_replay_verified := false
var _fifth_standard_reset_verified := false
var _fifth_post_goal_public_step: Dictionary = {}
var _fifth_post_goal := false
var _fifth_attempt_identity: Dictionary = {}
var _fifth_execution_evidence: Dictionary = {}
var _fifth_post_goal_action_attempts: Array[Dictionary] = []
var _fifth_post_goal_target_waits: Array[Dictionary] = []
var _fifth_failed_confirm_coverage: Array[Dictionary] = []
var _fifth_confirm_window_docks: Array[Dictionary] = []
var _fifth_post_goal_confirm_gestures: Array[Dictionary] = []
var _fifth_covering_window_dock_enabled := false


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + clampi(int(_loop_argument("--loop-wall-seconds", "600")), 120, 600) * 1000
	_loop_phase_budget_ms = clampi(int(_loop_argument("--loop-phase-seconds", "90")), 30, 120) * 1000
	_loop_mode = "chapter_integrated_economy_monster"
	_loop_strategy = "combat"
	_loop_players = 4
	_fifth_execution_evidence = _fifth_actual_execution_evidence()
	_no_frame_readback = true
	_loop_save_still_images = false
	_accept_new_captures = false
	for flag in ["--loop-saved-only", "--loop-fifth-replay", "--loop-small-stills", "--loop-fifth-covering-window-dock"]:
		if _loop_argument(flag, "false") not in ["true", "false"]:
			_fail(flag + " must use =true or =false")
			await _finish()
			return
	_chapter_saved_only = _loop_argument("--loop-saved-only", "false") == "true"
	_fifth_covering_window_dock_enabled = _loop_argument("--loop-fifth-covering-window-dock", "false") == "true"
	var size_argument := _loop_argument("--loop-window", "1600x960")
	if size_argument == "1280x800":
		_chapter_visual_size = Vector2i(1280, 800)
	elif size_argument != "1600x960":
		_fail("fifth supports only --loop-window=1600x960 or =1280x800")
		await _finish()
		return
	_capture_root = OS.get_environment("V076_CHAPTER_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/") or DisplayServer.get_name() == "headless" or FileAccess.file_exists(_capture_root.path_join("manifest.json")):
		_fail("fifth requires headed Hidden formal Main and fresh guarded E evidence")
		_capture_root = ""
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("fifth evidence directory cannot be created")
		await _finish()
		return
	root.size = _chapter_visual_size
	root.content_scale_size = _chapter_visual_size
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main cannot load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _chapter_bind_main() or not await _chapter_open_from_root_menu():
		await _finish()
		return
	_chapter_baseline_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var prior := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	var actual_prerequisites := bool(ChapterProgress.validation_report(_chapter_baseline_progress).get("valid", false)) and int(_chapter_snapshot().get("progress_load_count", 0)) >= 1
	for id in FIFTH_PREREQUISITES:
		actual_prerequisites = actual_prerequisites and prior.has(id)
	if not _chapter_expect(actual_prerequisites, "fifth requires actual validated first-four disk completions, including the real fourth") or not _chapter_check_saved_progress("fifth_actual_prerequisites_loaded"):
		await _finish()
		return
	if _chapter_saved_only:
		if await _chapter_verify_saved_only():
			_chapter_status = "PASS"
		await _finish()
		return
	if not await _chapter_start_selected() or not await _chapter_drive_goal(1):
		await _finish()
		return
	_chapter_first_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var after_goal := _chapter_first_progress.get("completed_by_chapter", {}) as Dictionary
	var exact_prior := true
	for id in FIFTH_PREREQUISITES:
		exact_prior = exact_prior and after_goal.get(id) == prior.get(id)
	var expected_revision := int(_chapter_baseline_progress.get("revision", -1)) + (0 if prior.has(FIFTH_ID) else 1)
	if not _chapter_expect(after_goal.has(FIFTH_ID) and exact_prior and int(_chapter_first_progress.get("revision", -2)) == expected_revision, "real fifth saves one revision and preserves all four exact earlier results") or not _chapter_check_saved_progress("fifth_real_goal_saved") or not await _fifth_verify_post_goal_public_step():
		await _finish()
		return
	if not await _chapter_click_result_and_rebind("retry", "fifth_retry_fresh_main") or not await _chapter_start_selected():
		await _finish()
		return
	_fifth_retry_genesis_verified = true
	if _loop_argument("--loop-fifth-replay", "false") == "true":
		if not await _chapter_drive_goal(2) or not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "second natural fifth goal preserves the exact saved revision and result") or not _chapter_check_saved_progress("fifth_second_natural_goal_saved"):
			await _finish()
			return
		if not _chapter_expect(_chapter_attempts.size() == 2 and _fifth_completions.size() == 2 and int((_chapter_attempts[0] as Dictionary).get("main_instance_id", -1)) != int((_chapter_attempts[1] as Dictionary).get("main_instance_id", -1)) and int((_chapter_attempts[0] as Dictionary).get("coordinator_instance_id", -1)) != int((_chapter_attempts[1] as Dictionary).get("coordinator_instance_id", -1)) and int((_chapter_attempts[0] as Dictionary).get("runtime_instance_id", -1)) != int((_chapter_attempts[1] as Dictionary).get("runtime_instance_id", -1)), "both fifth completions have distinct actual Main, Coordinator and Runtime instances; fixed-seed match IDs are not required to differ"):
			await _finish()
			return
		_fifth_goal_replay_verified = true
	else:
		var abort := _chapter_coordinator.call("abort_button") as Button
		if abort == null or not await _loop_click(abort, "normal_fifth_retry_exit_request"):
			_fail("normal retry exit request is unavailable")
			await _finish()
			return
		await _frames(3)
	if not await _chapter_click_result_and_rebind("chapters", "fifth_completed_selector_reloaded"):
		await _finish()
		return
	if not _chapter_expect((_chapter_snapshot().get("progress", {}) as Dictionary) == _chapter_first_progress, "fresh Main reload restores the exact real fifth progress"):
		await _finish()
		return
	await _chapter_capture_still("fifth_completed_selector_reloaded")
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var row := _chapter_find_row(selector.call("public_view_snapshot") as Dictionary)
	if not _chapter_expect(bool(row.get("completed", false)) and bool(row.get("unlocked", false)), "disk-restored fifth is visibly complete and replayable"):
		await _finish()
		return
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_fifth_selector_close_to_root") or not await _fifth_start_free_game() or not await _fifth_pause_new_run("standard_genesis_pause_failed") or not _fifth_check_capacity("standard_after_fifth", 1):
		_fail("normal independent free New Run was not verified after fifth")
		await _finish()
		return
	var setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	_fifth_standard_reset_verified = _chapter_expect(str(setup.get("chapter_id", "")).is_empty() and str(setup.get("match_victory_policy", "")) == "unchanged_runtime_default" and not bool(setup.get("standard_match_rules_changed", true)), "free New Run clears chapter policy and retains normal capacity one")
	_chapter_final_progress = (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	_chapter_expect(_chapter_final_progress == _chapter_first_progress, "free New Run preserves actual chapter save progress")
	if _failures.is_empty():
		_chapter_status = "PASS"
	await _finish()


func _chapter_bind_main() -> bool:
	if not super._chapter_bind_main():
		return false
	if not _flow.has_signal("deck_lifecycle_presentation_receipt_ready") or not _runtime.has_method("v076_chapter_local_dbg_receipt") or not _runtime.has_method("chapter_runtime_setup_snapshot"):
		_fail("fifth native local lifecycle/DBG/setup read APIs are absent")
		return false
	if not _flow.is_connected("deck_lifecycle_presentation_receipt_ready", _fifth_on_lifecycle):
		_flow.connect("deck_lifecycle_presentation_receipt_ready", _fifth_on_lifecycle)
	return true


func _chapter_find_row(view: Dictionary) -> Dictionary:
	for value in ((view.get("projection", {}) as Dictionary).get("chapters", []) as Array):
		if value is Dictionary and str((value as Dictionary).get("chapter_id", "")) == FIFTH_ID:
			return (value as Dictionary).duplicate(true)
	return {}


func _chapter_check_selector(stage: String) -> bool:
	var selector := _chapter_coordinator.call("selection_panel") as Control
	if not _chapter_expect(root.size == _chapter_visual_size and root.content_scale_size == _chapter_visual_size and selector != null and selector.is_visible_in_tree(), "normal fifth selector fits requested viewport"):
		return false
	var row := _chapter_find_row(selector.call("public_view_snapshot") as Dictionary)
	var access := ChapterProgress.chapter_access(_chapter_snapshot().get("progress", {}) as Dictionary, FIFTH_ID)
	var start := selector.call("get_chapter_start_button", FIFTH_ID) as Button
	if not _chapter_expect(bool(access.get("available", false)) and bool(row.get("unlocked", false)) and start != null and not start.disabled and not (row.get("initial_setup_lines", []) as Array).is_empty(), "real fourth completion enables the declared fifth start"):
		return false
	_chapter_record(stage)
	return true


func _chapter_start_selected() -> bool:
	var pointer_start := _input_trace.size()
	var lifecycle_start := _fifth_lifecycle.size()
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var start := selector.call("get_chapter_start_button", FIFTH_ID) as Button
	var receipt_start := _loop_receipts.size()
	if start == null or not await _fifth_reveal_start(start) or not await _loop_click(start, "normal_fifth_chapter_start") or not await _loop_wait_receipt(receipt_start, "new_game.start"):
		_fail("normal fifth start was not accepted")
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline:
		if str(_chapter_snapshot().get("status", "")) == "playing" and _loop_phase() == "submission":
			break
		await process_frame
	if not _chapter_expect(str(_chapter_snapshot().get("active_chapter_id", "")) == FIFTH_ID and _loop_phase() == "submission", "actual fifth enters production submission"):
		return false
	var coach := _visible_button("CoachSkipAll")
	if coach != null and not await _loop_click(coach, "normal_fifth_optional_legacy_coach_skip"):
		return false
	await _frames(3)
	if not await _fifth_pause_new_run("chapter_genesis_pause_failed"):
		return false
	var contract := ChapterCatalog.start_contract(FIFTH_ID)
	var parameters := contract.get("game_parameters", {}) as Dictionary
	var assets := _chapter_local_assets()
	var objective := _chapter_snapshot().get("objective", {}) as Dictionary
	var actual_setup: Dictionary = _runtime.call("chapter_runtime_setup_snapshot")
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var starter_hand := int(facts.get("normal_deck_total_card_count", -1)) == 12 and int(facts.get("hand_count", -1)) == 5 and int(facts.get("draw_pile_count", -1)) == 7 and int(facts.get("discard_count", -1)) == 0 and int(facts.get("committed_escrow_count", -1)) == 0
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		var definition := LoopRegistry.definition(str(card.get("definition_id", "")))
		starter_hand = starter_hand and str(definition.get("origin_class", "")) == "starter_bootstrap" and int(definition.get("primary_asset_cost", -1)) == 0
	if not _chapter_expect(parameters == {"player_count": 4, "seed": 900626425, "map_seed": 900626424, "region_count": 18, "geography_complexity": "COMPLEX", "land_ocean_profile": "ARCHIPELAGO"}, "fifth uses the exact accepted native 18-region archipelago contract") or not _chapter_expect(bool(assets.get("valid", false)) and int(assets.get("sum", -1)) == 0 and _loop_owned_facilities().is_empty() and _chapter_occupied_slots() == 0 and not bool(objective.get("completed", true)) and starter_hand, "fifth genesis/retry has zero resources, no facilities, 12 Starter and a real five-card free hand") or not _fifth_check_capacity("fifth_genesis", 1):
		return false
	if not _chapter_expect(str(actual_setup.get("chapter_id", "")) == FIFTH_ID and str(actual_setup.get("match_victory_policy", "")) == "chapter_goal_only" and not bool(actual_setup.get("standard_match_rules_changed", true)), "only this chapter uses its goal-only policy"):
		return false
	_chapter_play_start = _loop_plays.size()
	_chapter_resolution_start = _loop_resolutions.size()
	_fifth_attempt_identity = {"attempt": _chapter_attempts.size() + 1, "main_instance_id": _application.get_instance_id(), "coordinator_instance_id": _chapter_coordinator.get_instance_id(), "runtime_instance_id": _runtime.get_instance_id(), "match_id": str(_runtime.get("_match_id")), "play_start_inclusive": _chapter_play_start, "resolution_start_inclusive": _chapter_resolution_start, "application_receipt_start_inclusive": receipt_start, "pointer_start_inclusive": pointer_start, "lifecycle_start_inclusive": lifecycle_start}
	_fifth_purchases.clear()
	_fifth_owned_by_id.clear()
	_fifth_acquire_by_id.clear()
	_fifth_draw_by_id.clear()
	_fifth_native_draw_by_id.clear()
	_fifth_visible_by_id.clear()
	_fifth_post_goal = false
	_loop_attempts.clear()
	_loop_roles = {"factory": 0, "market": 0, "warehouse": 0, "monster": 0, "military": 0, "resource_acquisition": 0}
	_loop_factory_color = ""
	_chapter_record("fifth_genesis")
	await _chapter_capture_still("fifth_genesis")
	return true

func _fifth_support_score(color: String) -> int:
	var score := int((_chapter_local_assets().get("values", {}) as Dictionary).get(color, 0)) * 20
	for owned in _loop_owned_facilities():
		if str(owned.get("industry_id", "")) == color:
			score += 100
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for value in facts.get("hand", []) as Array:
		var card := value as Dictionary
		var definition := LoopRegistry.definition(str(card.get("definition_id", "")))
		if str(definition.get("origin_class", "")) == "starter_bootstrap" and str(definition.get("primary_color", "")) == color and not _loop_card_options(str(card.get("instance_id", "")), "facility").is_empty():
			score += 70 if str(definition.get("card_type", "")) == "factory" else 40
	return score


func _loop_combat_purchase_held_reason(_domain: String, _commodity: bool) -> String:
	return ""


func _loop_try_purchase(batch: int) -> bool:
	_fifth_restore_holds()
	if not _fifth_purchases.is_empty() or _fifth_post_goal:
		return false
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if rail == null:
		return false
	var keys: Array[String] = []
	var selected := ""
	var selected_family := ""
	var best_score := -1
	var alternatives: Array[Dictionary] = []
	for value in rail.get_children():
		var control := value as Control
		if control == null or not control.has_method("payload"):
			continue
		var payload: Dictionary = control.call("payload")
		var key := "%d:%s" % [batch, str(payload.get("instance_id", ""))]
		keys.append(key)
		var definition := LoopRegistry.definition(str(payload.get("card_definition_id", payload.get("definition_id", ""))))
		var family := _fifth_family(definition)
		var score := _fifth_support_score(str(definition.get("primary_color", ""))) + (10 if str(definition.get("definition_id", "")) == FIFTH_PREFERRED_DEFINITION else 0)
		var eligible := str(definition.get("origin_class", "")) == "standard" and not family.is_empty() and int(definition.get("level", -1)) == 1 and int(definition.get("primary_asset_cost", -1)) == 2
		alternatives.append({"track_id": payload.get("instance_id"), "definition_id": definition.get("definition_id"), "family_id": family, "eligible_single_paid_monster": eligible, "claimable": payload.get("claimable"), "primary_color": definition.get("primary_color"), "support_score": score})
		if eligible and _loop_control_live(control) and bool(payload.get("claimable", false)) and int(_loop_attempts.get(key, 0)) < 2 and score > best_score:
			selected = key
			selected_family = family
			best_score = score
	if _fifth_decisions.size() < 96:
		_fifth_decisions.append({"batch": batch, "decision": "single_paid_monster_purchase", "alternatives": alternatives, "selected_key": selected, "policy": "one ordinary rank1 cost2 monster; actual Starter/GDP support first, mirror technology on equal support; no forced hidden offer"})
	if selected.is_empty():
		return false
	_fifth_hold_others(keys, selected)
	var before := _loop_purchases.size()
	var attempted := await super._loop_try_purchase(batch)
	_fifth_restore_holds()
	if _loop_purchases.size() > before:
		var purchase: Dictionary = _loop_purchases.back().duplicate(true)
		var evidence := purchase.get("source_transition_evidence", {}) as Dictionary
		var ids := evidence.get("actual_new_destination_instance_ids", []) as Array
		if not _chapter_expect(bool(evidence.get("verified", false)) and str(evidence.get("destination_zone", "")) == "personal_discard" and ids.size() == 1, "real purchase commits exactly one new owned discard card"):
			return false
		purchase["family_id"] = selected_family
		purchase["owned_card_instance_id"] = str(ids[0])
		_fifth_purchases.append(purchase)
		_fifth_owned_by_id[str(ids[0])] = purchase.duplicate(true)
		print("V076_FIFTH_PURCHASE|batch=%d|definition=%s|color=%s|owned_card=%s|real_discard=true" % [batch, str(purchase.get("definition_id", "")), str(LoopRegistry.definition(str(purchase.get("definition_id", ""))).get("primary_color", "")), str(ids[0])])
	return attempted


func _loop_try_play(batch: int) -> bool:
	_fifth_restore_holds()
	var tab := _visible_button("GeneralHandTabButton")
	if tab != null and not tab.button_pressed and not await _loop_click(tab, "normal_fifth_general_hand"):
		return false
	var rail := _screen.find_child("HandRail", true, false) as Control
	if rail == null:
		return false
	var needed_color := ""
	if not _fifth_purchases.is_empty():
		needed_color = str(LoopRegistry.definition(str(_fifth_purchases[0].get("definition_id", ""))).get("primary_color", ""))
	var keys: Array[String] = []
	var selected := ""
	var best := -1
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	for value in rail.get_children():
		var control := value as Control
		if control == null or not control.has_method("payload"):
			continue
		var payload: Dictionary = control.call("payload")
		var id := str(payload.get("instance_id", ""))
		var key := "play:%d:%s" % [batch, id]
		keys.append(key)
		if not _loop_control_live(control) or int(_loop_attempts.get(key, 0)) >= 2:
			continue
		var definition := LoopRegistry.definition(str(payload.get("definition_id", "")))
		var domain := _loop_domain(str(payload.get("definition_id", "")))
		var options := _loop_card_options(id, domain)
		var affordability := (snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary).get(id, {}) as Dictionary
		if options.is_empty() or not bool(affordability.get("accepted", false)):
			continue
		var score := -1
		if domain == "monster" and not _fifth_post_goal and _fifth_owned_by_id.has(id) and _fifth_draw_by_id.has(id) and _fifth_native_draw_by_id.has(id):
			for option in options:
				if str(option.get("monster_card_mode", "")) == "DEPLOY_NEW":
					score = 1000
		elif domain == "facility" and str(definition.get("origin_class", "")) == "starter_bootstrap" and int(definition.get("primary_asset_cost", -1)) == 0:
			score = 100 if str(definition.get("primary_color", "")) == needed_color else 10
			if str(definition.get("card_type", "")) == "factory":
				score += 15
			var target := _loop_choose_facility(options)
			if str(target.get("facility_action_mode", "")) == "BUILD_NEW" and not _fifth_spatial_regions(batch).has(str(target.get("target_region_id", ""))):
				score += 20
		if score > best:
			best = score
			selected = key
	if selected.is_empty():
		return false
	_fifth_hold_others(keys, selected)
	var before := _loop_plays.size()
	var inherited_decision_start := _loop_decisions.size()
	var application_receipt_start := _loop_receipts.size()
	var asset_before := _fifth_existing_asset_fingerprints() if _fifth_post_goal else {}
	var attempted := await super._loop_try_play(batch)
	if _fifth_post_goal:
		var evidence: Array[Dictionary] = []
		for row in _loop_decisions.slice(inherited_decision_start):
			var actual := row as Dictionary
			var compact: Dictionary = {"actual_inherited_decision_canonical_sha256": FifthIdentity.canonical_sha256(actual)}
			for field in ["decision", "card_instance_id", "definition_id", "target", "current_pending", "actual_affordability", "accepted", "actual_receipts", "pending_binding_at_confirm"]:
				if actual.has(field):
					compact[field] = actual.get(field)
			evidence.append(compact)
		var accepted_queue_receipts := 0
		for receipt in _loop_receipts.slice(application_receipt_start):
			if str((receipt as Dictionary).get("intent_kind", "")) == "card.queue" and (receipt as Dictionary).get("accepted") == true:
				accepted_queue_receipts += 1
		var asset_after := _fifth_existing_asset_fingerprints()
		_fifth_post_goal_action_attempts.append({"batch": batch, "selected_play_key": selected, "attempted_processing": attempted, "accepted_play_delta": _loop_plays.size() - before, "actual_accepted_card_queue_receipts": accepted_queue_receipts, "existing_asset_fingerprints_before": asset_before, "existing_asset_fingerprints_after": asset_after, "same_existing_asset_fingerprint": asset_before.get("state_fingerprint") is String and asset_after.get("state_fingerprint") is String and str(asset_before.get("state_fingerprint")).length() == 64 and str(asset_after.get("state_fingerprint")).length() == 64 and str(asset_before.get("state_fingerprint")).is_valid_hex_number(false) and str(asset_after.get("state_fingerprint")).is_valid_hex_number(false) and asset_before.get("state_fingerprint") == asset_after.get("state_fingerprint"), "inherited_decisions": evidence, "application_receipt_start_inclusive": application_receipt_start, "application_receipt_end_exclusive": _loop_receipts.size(), "wall_msec": Time.get_ticks_msec() - _started_msec, "cancelled_selection_is_a_new_UI_choice_not_rule_retargeting": true})
	_fifth_restore_holds()
	if _loop_plays.size() > before and _fifth_decisions.size() < 96:
		var play: Dictionary = _loop_plays.back()
		_fifth_decisions.append({"batch": batch, "decision": "accepted_actual_hand_action", "card_id": play.get("card_instance_id"), "definition_id": play.get("definition_id"), "target": play.get("target"), "local_assets_after_reservation": _chapter_local_assets(), "policy": "actual drawn purchased DEPLOY_NEW; same-color free factory and cross-region legal Starter BUILD_NEW; other legal Starter cycles retained hand"})
	return attempted


func _fifth_spatial_regions(batch: int) -> Dictionary:
	var regions := {}
	for owned in _loop_owned_facilities():
		regions[str(owned.get("region_id", ""))] = true
	for play in _loop_plays.slice(_chapter_play_start):
		var target := play.get("target", {}) as Dictionary
		if int(play.get("batch", -1)) == batch and bool(play.get("accepted", false)) and str(play.get("domain", "")) == "facility" and str(target.get("facility_action_mode", "")) == "BUILD_NEW":
			regions[str(target.get("target_region_id", ""))] = true
	return regions


func _loop_choose_facility(options: Array[Dictionary]) -> Dictionary:
	var regions := _fifth_spatial_regions(_loop_batch())
	var best: Dictionary = {}
	var best_score := -1
	for option in options:
		var score := 100 if str(option.get("facility_action_mode", "")) == "BUILD_NEW" else 5
		if str(option.get("facility_action_mode", "")) == "BUILD_NEW" and not regions.has(str(option.get("target_region_id", ""))):
			score += 100
		if not _loop_region_has_enemy(str(option.get("target_region_id", ""))):
			score += 10
		# Both land and sea come from the same current legal UI options.
		if score > best_score:
			best_score = score
			best = option.duplicate(true)
	return best


func _loop_choose_combat_target(domain: String) -> Dictionary:
	if domain != "monster":
		return {}
	var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	if choices == null or not choices.is_visible_in_tree():
		return {}
	var best: Dictionary = {}
	var best_score := -1
	for row in choices.get_children():
		var menu: OptionButton
		var choose: Button
		for child in row.get_children():
			if child is OptionButton:
				menu = child as OptionButton
			elif child is Button:
				choose = child as Button
		if menu == null or choose == null:
			continue
		for index in range(menu.item_count):
			var metadata := menu.get_item_metadata(index) as Dictionary
			if str(metadata.get("monster_card_mode", "")) != "DEPLOY_NEW":
				continue
			var score := 10 if not _loop_region_has_enemy(str(metadata.get("target_region_id", ""))) else 1
			if score > best_score:
				best_score = score
				best = {"menu": menu, "choose": choose, "index": index, "metadata": metadata.duplicate(true)}
	if best.is_empty() or not await _loop_select_option(best["menu"] as OptionButton, int(best["index"]), "normal_fifth_DEPLOY_NEW_target"):
		return {}
	var menu := best["menu"] as OptionButton
	var current := menu.get_item_metadata(menu.selected) as Dictionary
	# Monster Choose uses ordinary Button.pressed, not military gui_input.
	if current != (best["metadata"] as Dictionary) or not await _loop_click(best["choose"] as Button, "normal_fifth_DEPLOY_NEW_choice"):
		return {}
	return current.duplicate(true)


func _fifth_on_lifecycle(receipt: Dictionary) -> void:
	if str(_chapter_snapshot().get("active_chapter_id", "")) != FIFTH_ID or receipt.get("current_player_authorized") != true or str(receipt.get("owner_player_id", "")) != str(_runtime.call("local_player_id")):
		return
	var kind := str(receipt.get("event_kind", ""))
	if kind not in ["CARD_ACQUIRE", "CARD_DRAW"]:
		return
	var cards: Array = receipt.get("drawn_card_projections", []) as Array if kind == "CARD_DRAW" else [receipt.get("card_projection", {})]
	for value in cards:
		if not value is Dictionary:
			continue
		var card := value as Dictionary
		var id := str(card.get("instance_id", ""))
		var definition_id := str(card.get("definition_id", card.get("card_definition_id", "")))
		var definition := LoopRegistry.definition(definition_id)
		if kind == "CARD_ACQUIRE" and (str(definition.get("origin_class", "")) != "standard" or _fifth_family(definition).is_empty() or int(definition.get("level", -1)) != 1):
			continue
		if kind == "CARD_DRAW" and not _fifth_owned_by_id.has(id):
			continue
		var compact := {"observed_batch": _loop_batch(), "wall_msec": Time.get_ticks_msec() - _started_msec, "card_instance_id": id, "card_definition_id": definition_id}
		for key in ["schema", "event_kind", "accepted", "owner_player_id", "batch_id", "source_zone", "target_zone", "source_track_instance_id", "source_authority_receipt_id", "source_receipt_fingerprint", "receipt_id", "receipt_fingerprint"]:
			compact[key] = receipt.get(key)
		if _fifth_lifecycle.size() < 32:
			_fifth_lifecycle.append(compact)
		if kind == "CARD_ACQUIRE":
			_fifth_acquire_by_id[id] = compact.duplicate(true)
		elif not _fifth_draw_by_id.has(id):
			var native: Dictionary = _runtime.call("v076_chapter_local_dbg_receipt", str(receipt.get("source_authority_receipt_id", "")))
			var target_matches := 0
			for drawn_value in receipt.get("drawn_card_projections", []) as Array:
				var drawn := drawn_value as Dictionary
				if str(drawn.get("instance_id", "")) == id and str(drawn.get("definition_id", drawn.get("card_definition_id", ""))) == definition_id:
					target_matches += 1
			# Native complete_batch carries no changed-instance list. The owned
			# RuntimeOwner signs the actual before/after local-hand difference.
			if not FifthDrawEvidence._draw_inputs_valid(receipt, native, str(_runtime.get("_match_id")), str(_runtime.call("local_player_id"))) or target_matches != 1:
				_fail("current local native DBG draw receipt failed target-card join")
				return
			_fifth_draw_by_id[id] = compact.duplicate(true)
			_fifth_native_draw_by_id[id] = {"request_id": native.get("request_id"), "receipt_fingerprint": native.get("receipt_fingerprint"), "action_kind": native.get("action_kind"), "success": native.get("success"), "destination_zone": native.get("destination_zone"), "target_card_id": id, "target_presentation_unique_match": true, "native_changed_instance_count": (native.get("changed_instance_ids", []) as Array).size(), "refill_count": native.get("refill_count"), "revision_after": native.get("revision_after")}


func _fifth_observe_hand() -> void:
	var facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	for value in facts.get("hand", []) as Array:
		var id := str((value as Dictionary).get("instance_id", ""))
		if _fifth_owned_by_id.has(id) and not _fifth_visible_by_id.has(id):
			_fifth_visible_by_id[id] = _loop_batch()


func _chapter_drive_goal(attempt: int) -> bool:
	var maximum := clampi(int(_loop_argument("--loop-max-batches", "12")), 1, FIFTH_MAX_NONEMPTY_BATCHES_PER_ATTEMPT)
	var count := 0
	var progress_before := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	# Each fresh world keeps the original 12-batch goal allowance. The shared
	# wall deadline remains 600 seconds; Continue contributes its existing one.
	while Time.get_ticks_msec() < _deadline_msec and count < maximum and _fifth_batch_count < FIFTH_MAX_NONEMPTY_BATCHES_TOTAL and _failures.is_empty():
		if _loop_phase() != "submission" and not await _loop_wait_for_submission():
			return false
		if _loop_phase() != "submission" or not await _loop_set_speed("PauseButton", 0):
			_fail("fifth has no legal paused submission phase")
			return false
		var batch := _loop_batch()
		_fifth_observe_hand()
		await _loop_try_purchase(batch)
		var play_start := _loop_plays.size()
		for gesture in range(5):
			if not await _loop_try_play(batch):
				break
		if not _chapter_expect(_loop_plays.size() > play_start, "fifth advances only after an actual accepted legal hand action; no injected grant or empty pass"):
			return false
		var deployment_queued := false
		for play in _loop_plays.slice(play_start):
			deployment_queued = deployment_queued or str((play.get("target", {}) as Dictionary).get("monster_card_mode", "")) == "DEPLOY_NEW"
		if not _chapter_expect(not bool((_chapter_snapshot().get("objective", {}) as Dictionary).get("completed", true)) and (_chapter_snapshot().get("progress", {}) as Dictionary) == progress_before, "purchase, draw and queued actions cannot complete before full batch"):
			return false
		var receipt_start := _loop_receipts.size()
		var lock := _visible_button("LockButton")
		if lock == null or not await _loop_click(lock, "normal_fifth_nonempty_submission_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock") or not await _loop_set_speed("Speed4xButton", 4) or not await _loop_wait_batch_resolved(batch):
			_fail("fifth normal lock/full batch failed")
			return false
		count += 1
		_fifth_batch_count += 1
		# Let actual native receipt-driven deferred observers finish at maintenance.
		await _frames(4)
		var observation_deadline := mini(_deadline_msec, Time.get_ticks_msec() + 10000)
		while deployment_queued and Time.get_ticks_msec() < observation_deadline and _loop_phase() == "maintenance" and str(_chapter_snapshot().get("status", "")) == "playing":
			if int((_chapter_snapshot().get("objective", {}) as Dictionary).get("active_monster_count", 0)) > 0:
				await _frames(3)
				break
			await process_frame
		_chapter_record("fifth_full_batch_resolved")
		var objective := _chapter_snapshot().get("objective", {}) as Dictionary
		print("V076_FIFTH_BATCH|batch=%d|nonempty_batches=%d|purchases=%d|native_draws=%d|facilities=%d|regions=%d|active_monsters=%d|reason=%s|status=%s" % [batch, _fifth_batch_count, _fifth_purchases.size(), _fifth_native_draw_by_id.size(), int(objective.get("owned_confirmed_facility_count", 0)), int(objective.get("owned_facility_region_count", 0)), int(objective.get("active_monster_count", 0)), str(_chapter_snapshot().get("last_objective_observation_reason", "")), str(_chapter_snapshot().get("status", ""))])
		if str(_chapter_snapshot().get("status", "")) == "completed":
			break
	var result := _chapter_snapshot()
	var completion := ((result.get("objective", {}) as Dictionary).get("completion", {}) as Dictionary).duplicate(true)
	if not _chapter_expect(str(result.get("status", "")) == "completed" and bool(FifthObjective.validate_integrated_completion(completion).get("valid", false)), "real fifth composite goal completes at its validated full batch boundary"):
		return false
	if not _chapter_expect(int(_fifth_attempt_identity.get("attempt", -1)) == attempt and int(_fifth_attempt_identity.get("main_instance_id", -1)) == _application.get_instance_id() and int(_fifth_attempt_identity.get("coordinator_instance_id", -1)) == _chapter_coordinator.get_instance_id() and int(_fifth_attempt_identity.get("runtime_instance_id", -1)) == _runtime.get_instance_id() and str(completion.get("match_id", "")) == str(_runtime.get("_match_id")) and str(_fifth_attempt_identity.get("match_id", "")) == str(completion.get("match_id", "")), "fifth completion joins the current actual attempt instances and match"):
		return false
	var source := completion.get("active_monster_source", {}) as Dictionary
	var id := str(source.get("created_from_card_instance_id", ""))
	var purchase := _fifth_owned_by_id.get(id, {}) as Dictionary
	var draw := _fifth_draw_by_id.get(id, {}) as Dictionary
	var native_draw := _fifth_native_draw_by_id.get(id, {}) as Dictionary
	var definition := LoopRegistry.definition(str(purchase.get("definition_id", "")))
	var color := str(definition.get("primary_color", ""))
	var checkpoint := _fifth_checkpoint()
	var native_state := (checkpoint.get("state", {}) as Dictionary).get("monster_state", {}) as Dictionary
	var current := (native_state.get("sources", {}) as Dictionary).get(str(source.get("source_instance_id", "")), {}) as Dictionary
	var accepted_deploy := false
	for play in _loop_plays.slice(_chapter_play_start):
		if bool(play.get("accepted", false)) and str(play.get("card_instance_id", "")) == id and str((play.get("target", {}) as Dictionary).get("monster_card_mode", "")) == "DEPLOY_NEW":
			accepted_deploy = int(play.get("batch", -1)) > int(draw.get("observed_batch", -1)) and int(play.get("batch", -1)) >= int(_fifth_visible_by_id.get(id, -1))
	if not _chapter_expect(_fifth_purchases.size() == 1 and not purchase.is_empty() and _fifth_acquire_by_id.has(id) and not draw.is_empty() and not native_draw.is_empty() and int(draw.get("observed_batch", -1)) >= int(purchase.get("batch", -1)) and accepted_deploy and current.get("source_instance_id") == source.get("source_instance_id") and current.get("created_from_card_instance_id") == id and current.get("owner_player_id") == str(_runtime.call("local_player_id")) and current.get("status") == "active" and int(current.get("hp", 0)) > 0, "one current local live source joins actual GUI purchase to discard, native draw to hand and later paid DEPLOY_NEW"):
		return false
	var regions := {}
	var color_match := false
	var live_slots := ((_runtime.get("_facility_state") as Dictionary).get("facility_substate", {}) as Dictionary).get("facility_slots", {}) as Dictionary
	var builds := completion.get("facility_build_evidence", []) as Array
	var slots := completion.get("current_owned_facility_slots", []) as Array
	var valid_builds := builds.size() == 2 and slots.size() == 2
	for index in range(slots.size()):
		var slot := slots[index] as Dictionary
		var action := (builds[index] as Dictionary).get("bound_action", {}) as Dictionary
		var accepted_build := false
		for play in _loop_plays.slice(_chapter_play_start):
			var target := play.get("target", {}) as Dictionary
			if bool(play.get("accepted", false)) and str(play.get("card_instance_id", "")) == str(action.get("source_card_instance_id", "")) and str(target.get("target_slot_id", "")) == str(slot.get("slot_id", "")) and str(target.get("facility_action_mode", "")) == "BUILD_NEW":
				accepted_build = true
		valid_builds = valid_builds and accepted_build and live_slots.get(str(slot.get("slot_id", "")), {}) == slot and slot.get("occupancy") == "occupied" and slot.get("owner_id") == str(_runtime.call("local_player_id"))
		regions[str(slot.get("region_id", ""))] = true
		color_match = color_match or str(slot.get("industry_id", "")) == color
	if not _chapter_expect(valid_builds and regions.size() == 2 and color_match, "two actual GUI BUILD_NEW facilities remain owned in different regions with the required monster primary-color match") or not _fifth_check_capacity("fifth_completion", 1):
		return false
	_fifth_source_evidence.append({"checkpoint_fingerprint": checkpoint.get("checkpoint_fingerprint"), "monster_state_fingerprint": native_state.get("state_fingerprint"), "source_instance_id": source.get("source_instance_id"), "target_card_instance_id": id, "native_draw_receipt": native_draw, "primary_color": color, "distinct_current_facility_regions": regions.keys(), "actual_GUI_builds_verified": true})
	var current_attempt := _fifth_attempt_identity.duplicate(true)
	current_attempt.merge({"nonempty_batches": count, "play_end_exclusive": _loop_plays.size(), "resolution_end_exclusive": _loop_resolutions.size(), "application_receipt_end_exclusive": _loop_receipts.size(), "pointer_end_exclusive": _input_trace.size(), "lifecycle_end_exclusive": _fifth_lifecycle.size(), "purchases": _fifth_purchases.duplicate(true), "actual_acquires": _fifth_acquire_by_id.duplicate(true), "actual_draws": _fifth_draw_by_id.duplicate(true), "actual_native_draws": _fifth_native_draw_by_id.duplicate(true), "actual_hand_submission_batches": _fifth_visible_by_id.duplicate(true), "completion": completion, "full_native_completion_index": _fifth_completions.size()}, true)
	_fifth_completions.append(completion)
	_chapter_attempts.append(current_attempt)
	await _chapter_capture_still("fifth_completed")
	return true


func _fifth_verify_post_goal_public_step() -> bool:
	var main_id := _application.get_instance_id()
	var match_id := str(_runtime.get("_match_id"))
	var progress_before := (_chapter_snapshot().get("progress", {}) as Dictionary).duplicate(true)
	var button := _chapter_coordinator.call("get_result_button", "continue") as Button
	if button == null or not await _chapter_click_result(button, "normal_fifth_completed_continue_same_world"):
		return false
	await _frames(3)
	if not _chapter_expect(_application.get_instance_id() == main_id and str(_runtime.get("_match_id")) == match_id and str(_chapter_snapshot().get("status", "")) == "completed_continuing", "Continue resumes the same real completed world"):
		return false
	_fifth_post_goal = true
	if _loop_phase() != "submission" and not await _loop_wait_for_submission():
		return false
	if not await _loop_set_speed("PauseButton", 0):
		return false
	var batch := _loop_batch()
	var before := _loop_plays.size()
	# A handled gesture may cancel a stale or still-disabled selection; it is
	# not an accepted action. Re-read current UI options after explicit Cancel.
	# Existing per-card two-attempt limits and five-card hand bound stay intact.
	for gesture in range(10):
		if Time.get_ticks_msec() >= _deadline_msec or not _failures.is_empty() or _loop_phase() != "submission":
			break
		var processed := await _loop_try_play(batch)
		if _loop_plays.size() == before + 1:
			break
		if not processed:
			break
	if not _chapter_expect(_loop_plays.size() == before + 1, "same fifth world accepts one actual Starter facility action after Continue within five real hand cards and their existing two-attempt limit"):
		_fifth_input_snapshot("post_goal_no_actual_accepted_Starter_after_bounded_normal_choices", _screen.find_child("CurrentActionConfirmButton", true, false) as Control)
		return false
	var play := _loop_plays.back() as Dictionary
	if not _chapter_expect(str(play.get("domain", "")) == "facility" and int(play.get("actual_primary_asset_cost", -1)) == 0, "post-goal action uses a real payable Starter"):
		return false
	var receipt_start := _loop_receipts.size()
	var lock := _visible_button("LockButton")
	if lock == null or not await _loop_click(lock, "normal_fifth_post_goal_nonempty_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock") or not await _loop_set_speed("Speed4xButton", 4) or not await _loop_wait_batch_resolved(batch):
		return false
	_fifth_batch_count += 1
	if not _chapter_expect(str(_runtime.call("phase")) != "failed" and (_chapter_snapshot().get("progress", {}) as Dictionary) == progress_before and progress_before == _chapter_first_progress, "post-goal full batch preserves exact fifth result and saved revision") or not _chapter_check_saved_progress("fifth_post_goal_public_batch_disk_unchanged"):
		return false
	_fifth_post_goal_public_step = {"main_instance_id": main_id, "match_id": match_id, "card_instance_id": play.get("card_instance_id"), "definition_id": play.get("definition_id"), "actual_legal_target": play.get("target"), "nonempty_public_batch": batch, "full_public_batch_resolved": true, "exact_same_progress": true}
	var abort := _chapter_coordinator.call("abort_button") as Button
	if abort == null or not await _loop_click(abort, "normal_fifth_post_goal_end_practice"):
		return false
	await _frames(3)
	return _chapter_expect(str(_chapter_snapshot().get("status", "")) == "exit_confirmation", "normal End practice opens confirmation before fresh Retry")


func _chapter_verify_saved_only() -> bool:
	var initial := _chapter_snapshot()
	var completed := _chapter_baseline_progress.get("completed_by_chapter", {}) as Dictionary
	if not _chapter_expect(_loop_phase() == "idle" and str(initial.get("status", "")) == "idle" and str(initial.get("active_chapter_id", "")).is_empty() and completed.has(FIFTH_ID) and int(initial.get("progress_load_count", 0)) >= 1, "saved-only loads actual fifth disk completion without starting a world"):
		return false
	var selector := _chapter_coordinator.call("selection_panel") as Control
	var row := _chapter_find_row(selector.call("public_view_snapshot") as Dictionary)
	var replay := selector.call("get_chapter_start_button", FIFTH_ID) as Button
	if replay == null or not await _fifth_reveal_start(replay) or not _chapter_expect(bool(row.get("completed", false)) and bool(row.get("unlocked", false)) and not replay.disabled and _loop_control_live(replay), "saved fifth replay action is live without executing it"):
		return false
	var path := str(initial.get("save_path", "")).replace("\\", "/")
	var hash_before := FileAccess.get_sha256(path)
	_chapter_saved_only_readback = {"process_id": OS.get_process_id(), "save_path": path, "save_sha256_before": hash_before, "progress_load_count": initial.get("progress_load_count"), "progress_revision": _chapter_baseline_progress.get("revision"), "fifth_result_fingerprint": (completed.get(FIFTH_ID, {}) as Dictionary).get("result_fingerprint"), "goal_executed": false}
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	if close == null or not await _loop_click(close, "normal_fifth_saved_only_close_to_root"):
		return false
	await _frames(4)
	var lobby := _chapter_visible_lobby()
	var free_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	if not _chapter_expect(not selector.is_visible_in_tree() and free_run != null and not free_run.disabled and _loop_control_live(free_run), "saved-only returns to live free New Run") or not _chapter_check_saved_progress("fifth_saved_only_root_return"):
		return false
	var after := _chapter_snapshot()
	var after_path := str(after.get("save_path", "")).replace("\\", "/")
	_chapter_saved_only_readback["save_sha256_after"] = FileAccess.get_sha256(after_path)
	return _chapter_expect(after_path == path and not hash_before.is_empty() and FileAccess.get_sha256(after_path) == hash_before and (after.get("progress", {}) as Dictionary) == _chapter_baseline_progress and _loop_plays.is_empty() and _loop_purchases.is_empty() and _fifth_completions.is_empty(), "saved-only preserves exact disk bytes and performs no gameplay")


func _chapter_capture_still(stage: String) -> void:
	if _loop_argument("--loop-small-stills", "false") != "true" or stage not in ["fifth_genesis", "fifth_completed", "fifth_completed_selector_reloaded"] or _chapter_stills.size() >= 3:
		return
	for prior in _chapter_stills:
		if str(prior.get("stage", "")) == stage:
			return
	await _frames(2)
	var rendered: Image = root.get_texture().get_image()
	if rendered == null or rendered.is_empty():
		_fail("actual own viewport still is unavailable")
		return
	var path := _capture_root.path_join("chapter-" + stage + ".png")
	var error := rendered.save_png(path)
	_chapter_stills.append({"stage": stage, "path": path, "save_error": error, "sampling": "actual own Hidden Main viewport static PNG"})
	if error != OK:
		_fail("actual small PNG could not be saved")


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_chapter_status = "FAIL"
	var inputs: Array[Dictionary] = []
	for row in _input_trace:
		inputs.append({"purpose": row.get("purpose"), "route": row.get("route"), "mouse_down": row.get("mouse_down"), "mouse_up": row.get("mouse_up"), "pressed": row.get("pressed"), "ok": row.get("ok"), "wall_msec": row.get("wall_msec")})
	var manifest := {"schema": "V076NaturalFifthChapterCaptureV1", "status": _chapter_status, "evidence_class": "PRODUCTION_MAIN_FIFTH_CHAPTER_NORMAL_POINTER_AUTOMATION", "main_scene": MAIN_SCENE, "chapter_id": FIFTH_ID, "scope": "fifth_saved_progress_readback_only" if _chapter_saved_only else "fifth_cross_region_facilities_one_same_color_paid_active_monster_and_continue_retry_standard_isolation", "saved_only": _chapter_saved_only, "saved_only_readback": _chapter_saved_only_readback, "process_id": OS.get_process_id(), "actual_execution": _fifth_execution_evidence, "window_size": _chapter_visual_size, "natural_gameplay_automation": not _chapter_saved_only, "human_green": false, "human_fun_proven": false, "visual_acceptance": false, "production_green": false, "fixture_progress_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "OS_input_count": 0, "video_count": 0, "native_diagnostic_capture_count": 0, "small_viewport_stills": _chapter_stills, "maximum_PNG_count": 3, "maximum_report_bytes": MAX_REPORT_BYTES, "checks": _chapter_checks, "passed_checks": _chapter_passed_checks, "elapsed_wall_msec": Time.get_ticks_msec() - _started_msec, "maximum_nonempty_batches_per_attempt": FIFTH_MAX_NONEMPTY_BATCHES_PER_ATTEMPT, "maximum_nonempty_batches_total": FIFTH_MAX_NONEMPTY_BATCHES_TOTAL, "resolved_nonempty_batches_total": _fifth_batch_count, "prerequisite_actual_loaded_progress_summary": _fifth_progress_summary(_chapter_baseline_progress), "saved_progress_after_goal_summary": _fifth_progress_summary(_chapter_first_progress), "fresh_main_reloads": _fifth_compact_reloads(), "same_world_post_goal_public_step": _fifth_post_goal_public_step, "retry_genesis_verified": _fifth_retry_genesis_verified, "natural_goal_replay_verified": _fifth_goal_replay_verified, "standard_mode_reset_verified": _fifth_standard_reset_verified, "attempts": _fifth_compact_attempts(), "actual_full_native_completions": _fifth_completions, "actual_capacity_evidence": _fifth_capacity_evidence, "actual_target_source_evidence": _fifth_source_evidence, "timeline": _chapter_timeline, "free_new_run_evidence": _fifth_free_start_evidence, "input_failure_diagnostics": _fifth_input_diagnostics, "post_goal_normal_action_attempts": _fifth_post_goal_action_attempts, "post_goal_normal_target_waits": _fifth_post_goal_target_waits, "decision_policy_catalog": _fifth_decision_policy_catalog(), "decisions": _fifth_compact_decisions(), "actual_target_card_lifecycle": _fifth_lifecycle, "normal_pointer_input_trace": inputs, "full_progress_states_in_report": false, "limitations": ["mirror technology is a strategy preference; only current visible claimable cards can be purchased", "18-region topology, AI contention, sun production and actual DBG draw require engine verification", "default Retry verifies genesis/reload; --loop-fifth-replay=true requires a second full natural goal", "static PNGs do not establish motion or fluency"], "failures": _failures}
	manifest["post_goal_failed_confirm_coverage"] = _fifth_failed_confirm_coverage
	manifest["post_goal_covering_window_docks"] = _fifth_confirm_window_docks
	manifest["test_covering_window_dock_enabled"] = _fifth_covering_window_dock_enabled
	manifest["post_goal_confirm_gestures"] = _fifth_post_goal_confirm_gestures
	var encoded := JSON.stringify(_json_safe(manifest), "\t") + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		var references := _fifth_write_auxiliary_sidecars()
		if not references.is_empty():
			for field in references:
				manifest[field] = []
			manifest["auxiliary_arrays_externalized"] = true
			manifest["auxiliary_sidecars"] = references
			manifest["auxiliary_sidecar_policy"] = "complete auxiliary arrays in fresh E files; each file independently bounded to 192 KiB and byte-readback verified; both native completions and every pointer trace remain in this main report"
			# Keep the full evidence within the existing cap by removing only indentation.
			encoded = JSON.stringify(_json_safe(manifest)) + "\n"
	if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
		_fail("fifth report exceeds 192 KiB; no oversized file written")
		_chapter_status = "FAIL"
	elif not _capture_root.is_empty():
		var path := _capture_root.path_join("manifest.json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite fifth manifest")
			_chapter_status = "FAIL"
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("small fifth manifest cannot be saved")
				_chapter_status = "FAIL"
			else:
				output.store_string(encoded)
				output.close()
	print("V076_NATURAL_FIFTH_CHAPTER|status=%s|passed=%d|checks=%d|failures=%d|nonempty_batches=%d|purchases=%d|json_bytes=%d|retry_genesis=%s|goal_replay=%s|standard_reset=%s|root=%s|human_fun_proven=false|human_green=false" % [_chapter_status, _chapter_passed_checks, _chapter_checks, _failures.size(), _fifth_batch_count, _loop_purchases.size(), encoded.to_utf8_buffer().size(), _fifth_retry_genesis_verified, _fifth_goal_replay_verified, _fifth_standard_reset_verified, _capture_root])
	if is_instance_valid(current_scene):
		var ending := current_scene
		current_scene = null
		ending.queue_free()
	await _frames(2)
	quit(0 if _chapter_status == "PASS" and _failures.is_empty() else 1)


func _fifth_rect_data(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}



func _fifth_control_diagnostic(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {"exists": false}
	var rect := control.get_global_rect()
	var ancestors: Array[Dictionary] = []
	var ancestor := control.get_parent()
	while ancestor != null:
		if ancestor is Control:
			var clip := ancestor as Control
			var ancestor_row := {"path": str(clip.get_path()), "class": clip.get_class(), "visible": clip.is_visible_in_tree(), "mouse_filter": clip.mouse_filter, "clip_contents": clip.clip_contents, "rect": _fifth_rect_data(clip.get_global_rect()), "encloses_control": clip.get_global_rect().encloses(rect)}
			if clip is ScrollContainer:
				ancestor_row["scroll_horizontal"] = (clip as ScrollContainer).scroll_horizontal
				ancestor_row["scroll_vertical"] = (clip as ScrollContainer).scroll_vertical
			ancestors.append(ancestor_row)
		ancestor = ancestor.get_parent()
	return {"exists": true, "path": str(control.get_path()), "class": control.get_class(), "instance_id": control.get_instance_id(), "inside_tree": control.is_inside_tree(), "visible": control.is_visible_in_tree(), "queued_for_deletion": control.is_queued_for_deletion(), "mouse_filter": control.mouse_filter, "disabled": (control as Button).disabled if control is Button else null, "button_held": (control as Button).is_pressed() if control is Button else null, "button_pressed": (control as Button).button_pressed if control is Button else null, "rect": _fifth_rect_data(rect), "root_encloses_control": root.get_visible_rect().encloses(rect), "harness_control_live": _loop_control_live(control), "ancestors": ancestors}



func _fifth_input_snapshot(stage: String, control: Control, remember: bool = true) -> Dictionary:
	# _visible_button filters hidden/disabled controls. Keep the actual named
	# Pause control for diagnosis even when it is no longer a legal click.
	if not is_instance_valid(control) and is_instance_valid(_application):
		control = _application.find_child("PauseButton", true, false) as Control
	var hovered := root.gui_get_hovered_control()
	var center := control.get_global_rect().get_center() if is_instance_valid(control) else root.get_mouse_position()
	var overlays: Array[Dictionary] = []
	if is_instance_valid(_application):
		for value in _application.find_children("*", "Control", true, false):
			var overlay := value as Control
			if overlay == null or not overlay.is_visible_in_tree():
				continue
			var name_lower := str(overlay.name).to_lower()
			var relevant := name_lower.contains("overlay") or name_lower.contains("popup") or name_lower.contains("menu") or name_lower.contains("backdrop") or name_lower.contains("carddetail") or name_lower.contains("chapterresult")
			if not relevant or overlays.size() >= 20:
				continue
			overlays.append({"path": str(overlay.get_path()), "class": overlay.get_class(), "mouse_filter": overlay.mouse_filter, "rect": _fifth_rect_data(overlay.get_global_rect()), "covers_control_center": overlay.get_global_rect().has_point(center), "clip_contents": overlay.clip_contents})
	var setup: Dictionary = {}
	if is_instance_valid(_runtime) and _runtime.has_method("chapter_runtime_setup_snapshot"):
		setup = _runtime.call("chapter_runtime_setup_snapshot") as Dictionary
	var row := {"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "loop_phase": _loop_phase(), "batch": _loop_batch(), "chapter_status": _chapter_snapshot().get("status"), "active_chapter_id": _chapter_snapshot().get("active_chapter_id"), "actual_runtime_setup": setup, "pacing_state": (_screen.get("_pacing_state") as Dictionary).duplicate(true) if is_instance_valid(_screen) else {}, "root_size": {"width": root.size.x, "height": root.size.y}, "content_scale_size": {"width": root.content_scale_size.x, "height": root.content_scale_size.y}, "root_visible_rect": _fifth_rect_data(root.get_visible_rect()), "mouse_position": {"x": root.get_mouse_position().x, "y": root.get_mouse_position().y}, "hovered_control": _fifth_control_diagnostic(hovered), "requested_control": _fifth_control_diagnostic(control), "visible_menu_popup_overlays": overlays}
	var screen_projection := _screen.get("_v075_snapshot") as Dictionary if is_instance_valid(_screen) else {}
	row["runtime_owner_phase"] = str(_runtime.call("phase")) if is_instance_valid(_runtime) and _runtime.has_method("phase") else "unavailable"
	row["runtime_owner_batch_number"] = _loop_batch()
	row["screen_projection_phase"] = str(screen_projection.get("phase", "unavailable"))
	row["screen_projection_batch_number"] = screen_projection.get("batch_number")
	var root_margin := _screen.get_node_or_null("RootMargin") as ScrollContainer if is_instance_valid(_screen) else null
	row["root_margin_scroll"] = {"exists": true, "path": str(root_margin.get_path()), "scroll_horizontal": root_margin.scroll_horizontal, "scroll_vertical": root_margin.scroll_vertical, "horizontal_scroll_mode": root_margin.horizontal_scroll_mode, "vertical_scroll_mode": root_margin.vertical_scroll_mode, "rect": _fifth_rect_data(root_margin.get_global_rect())} if is_instance_valid(root_margin) else {"exists": false}
	if not _input_trace.is_empty():
		var last := _input_trace.back() as Dictionary
		var trace: Dictionary = {}
		for key in ["purpose", "path", "route", "wall_msec", "mouse_down", "mouse_up", "pressed", "button_down", "button_up", "mouse_release_dispatched", "live_hover_and_lease_before_down", "live_hover_and_lease_before_up", "gui_states", "ok"]:
			trace[key] = last.get(key)
		row["last_pointer_trace"] = trace
	# Only input/UI and chapter public context. No card/enemy/private checkpoint.
	if remember:
		_fifth_input_diagnostics.append(row)
	return row



func _fifth_pause_new_run(stage: String) -> bool:
	if await _loop_set_first_pause(0):
		return true
	_fifth_input_snapshot(stage, _visible_button("PauseButton"))
	_fail("normal new-run Pause failed: %s" % _loop_pause_failure_reason)
	return false


func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name != "PauseButton" or multiplier != 0:
		return await super._loop_set_speed(name, multiplier)
	# Retry only the existing UI Pause gesture; never issue a command or pause
	# the owner directly. Current authoritative presentation pace confirms it.
	for attempt in range(2):
		if Time.get_ticks_msec() >= _deadline_msec:
			_fifth_input_snapshot("pause_global_time_budget_exceeded", _visible_button("PauseButton"))
			return false
		var pace := _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == 0:
			return true
		var pause := _visible_button("PauseButton")
		var before := _fifth_input_snapshot("pause_before_pointer_attempt_%d" % (attempt + 1), pause, false)
		var phase_before := _loop_phase()
		if phase_before not in ["submission", "maintenance"] or pause == null:
			_fifth_input_snapshot("pause_not_retried_current_phase_or_control_unavailable", pause)
			return false
		var click_start := _input_trace.size()
		var delivered := await _loop_click(pause, "normal_fifth_pause_attempt_%d" % (attempt + 1))
		var after := _fifth_input_snapshot("pause_after_pointer_attempt_%d" % (attempt + 1), _visible_button("PauseButton"), false)
		after["pointer_delivered"] = delivered
		after["pointer_trace_added"] = _input_trace.size() > click_start
		after["pause_rect_before_pointer"] = (before.get("requested_control", {}) as Dictionary).get("rect")
		after["pause_rect_after_pointer"] = (after.get("requested_control", {}) as Dictionary).get("rect")
		pace = _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == 0:
			return true
		if delivered:
			# Accepted Button gestures may finish the typed pacing response on a
			# later frame. Observe briefly rather than issuing duplicate input.
			for response_frame in range(6):
				if Time.get_ticks_msec() >= _deadline_msec:
					break
				await process_frame
				pace = _screen.get("_pacing_state") as Dictionary
				if int(pace.get("effective_multiplier", -1)) == 0:
					return true
		# Persist complete before/after only for failed gestures, keeping this a
		# small diagnostic instead of duplicating every successful UI projection.
		_fifth_input_diagnostics.append(before)
		_fifth_input_diagnostics.append(after)
		if _loop_phase() != phase_before:
			_fifth_input_snapshot("pause_phase_changed_do_not_repeat_stale_pointer", _visible_button("PauseButton"))
			return false
		await _frames(3)
	_fifth_input_snapshot("pause_failed_after_two_normal_pointer_attempts", _visible_button("PauseButton"))
	return false



func _fifth_start_free_game() -> bool:
	var receipt_start := _loop_receipts.size()
	var lobby := _chapter_visible_lobby()
	var free_run := lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	var before := _fifth_input_snapshot("free_new_run_before_normal_root_button", free_run, false)
	# true assumes the caller already clicked New Run. Here only the tutorial
	# selector was closed; false performs that required normal menu gesture.
	var accepted := await _loop_start_normal_game(false)
	var start := _application.find_child("StartConfiguredButton", true, false) as Control if is_instance_valid(_application) else null
	var after := _fifth_input_snapshot("free_new_run_after_normal_setup_start", start, false)
	var typed: Array[Dictionary] = []
	for value in _loop_receipts.slice(receipt_start):
		var receipt := value as Dictionary
		if str(receipt.get("intent_kind", "")) != "new_game.start":
			continue
		var compact: Dictionary = {}
		for key in ["schema", "intent_id", "intent_kind", "accepted", "reason_code", "ruleset_id", "match_id", "player_count", "local_human_count", "ai_player_count", "binding"]:
			if receipt.has(key):
				compact[key] = receipt.get(key)
		compact["actual_receipt_canonical_sha256"] = FifthIdentity.canonical_sha256(receipt)
		typed.append(compact)
	_fifth_free_start_evidence = {"normal_root_new_run_gesture_required": true, "helper_restarted_argument": false, "accepted": accepted, "actual_new_game_start_receipts": typed, "final_owner_phase": after.get("runtime_owner_phase"), "final_screen_phase": after.get("screen_projection_phase"), "final_owner_batch_number": after.get("runtime_owner_batch_number"), "normal_configuration": _normal_configuration.duplicate(true)}
	if not accepted:
		_fifth_input_diagnostics.append(before)
		_fifth_input_diagnostics.append(after)
	return accepted



func _fifth_reveal_start(start: Button) -> bool:
	# ChapterScroll follows focus. Real Tab gestures reveal the fifth row; do
	# not write scroll_vertical or call the start signal directly.
	for attempt in range(8):
		if _loop_control_live(start):
			return true
		var press := InputEventKey.new()
		press.keycode = KEY_TAB
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		press = press.duplicate() as InputEventKey
		press.pressed = false
		Input.parse_input_event(press)
		await _frames(3)
		_input_trace.append({"purpose": "normal_fifth_selector_tab_scroll_%d" % attempt, "route": "Input.parse_input_event Tab focus with production ScrollContainer.follow_focus", "ok": start.has_focus(), "wall_msec": Time.get_ticks_msec() - _started_msec})
	_fail("fifth start could not be revealed by bounded normal Tab/focus scrolling")
	return false



func _fifth_checkpoint() -> Dictionary:
	var owner := _runtime.get("_combat_owner") as Node
	if not is_instance_valid(owner) or not owner.has_method("capture_checkpoint"):
		return {}
	# Read only. No checkpoint/native state is written to disk or sent to HUD.
	return owner.call("capture_checkpoint", "checkpoint.chapter.fifth.test.read") as Dictionary



func _fifth_check_capacity(stage: String, local_expected: int) -> bool:
	var checkpoint := _fifth_checkpoint()
	var state := (checkpoint.get("state", {}) as Dictionary).get("monster_state", {}) as Dictionary
	if not _chapter_expect(bool(FifthSourceCore.validation_report(state).get("valid", false)), "actual combat checkpoint monster state is valid: " + stage):
		return false
	var actor := str(_runtime.call("local_player_id"))
	var players := state.get("player_ids", []) as Array
	var semantics := state.get("character_capacity_semantics", {}) as Dictionary
	var compact := {"stage": stage, "actual_local_player_id": actor, "checkpoint_fingerprint": checkpoint.get("checkpoint_fingerprint"), "monster_state_fingerprint": state.get("state_fingerprint"), "capacities": {}}
	var valid := players.size() == 4 and players.has(actor)
	for player in players:
		var id := str(player)
		var semantic := semantics.get(id, {}) as Dictionary
		var capacity := FifthCapacityPort.capacity_receipt(semantic)
		var actual := FifthSourceCore.capacity_for_player(state, id)
		(compact["capacities"] as Dictionary)[id] = {"effective_capacity": actual, "port_accepted": capacity.get("accepted"), "semantic_revision": semantic.get("revision"), "modifier": semantic.get("monster_control_capacity_modifier")}
		valid = valid and bool(capacity.get("accepted", false)) and actual == (local_expected if id == actor else 1)
	_fifth_capacity_evidence.append(compact)
	return _chapter_expect(valid, "actual validated semantic gives local %d and every AI 1: %s" % [local_expected, stage])



func _fifth_family(definition: Dictionary) -> String:
	# Registry exact definition has no monster_family_id field.
	var kind := str(definition.get("card_type", ""))
	return LoopRegistry.monster_family_id_from_card_type(kind)



func _fifth_restore_holds() -> void:
	for key in _fifth_holds:
		_loop_attempts[key] = int(_fifth_holds[key])
	_fifth_holds.clear()



func _fifth_hold_others(keys: Array[String], selected: String) -> void:
	for key in keys:
		if key != selected:
			_fifth_holds[key] = int(_loop_attempts.get(key, 0))
			_loop_attempts[key] = 2



func _loop_try_wanted_monster_merge() -> void:
	# Distinct family deployments need no merge. Do not mutate world/deck merely
	# to speed this harness; actual Starter consumption keeps the DBG moving.
	pass



func _fifth_progress_summary(progress: Dictionary, save_path: String = "") -> Dictionary:
	var ids: Array[String] = []
	var results: Array[Dictionary] = []
	var completed := progress.get("completed_by_chapter", {}) as Dictionary
	for key in completed:
		ids.append(str(key))
	ids.sort()
	for id in ids:
		var result := completed.get(id, {}) as Dictionary
		results.append({"chapter_id": id, "result_fingerprint": result.get("result_fingerprint"), "actual_result_canonical_sha256": FifthIdentity.canonical_sha256(result)})
	var summary := {"schema": progress.get("schema"), "catalog_id": progress.get("catalog_id"), "revision": progress.get("revision"), "progress_fingerprint": progress.get("progress_fingerprint"), "actual_progress_canonical_sha256": FifthIdentity.canonical_sha256(progress), "validation": ChapterProgress.validation_report(progress), "completed_chapter_ids": ids, "completion_fingerprints": results, "full_completion_documents_deduplicated_in_report": true}
	if not save_path.is_empty():
		summary["actual_save_path"] = save_path
		summary["actual_save_exists"] = FileAccess.file_exists(save_path)
		summary["actual_save_sha256"] = FileAccess.get_sha256(save_path) if FileAccess.file_exists(save_path) else ""
	return summary



func _fifth_compact_attempts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for attempt in _chapter_attempts:
		var compact := attempt.duplicate(true)
		var completion := compact.get("completion", {}) as Dictionary
		compact["actual_attempt_canonical_sha256"] = FifthIdentity.canonical_sha256(attempt)
		compact["completion"] = {"chapter_id": completion.get("chapter_id"), "match_id": completion.get("match_id"), "completed_batch_id": completion.get("completed_batch_id"), "result_fingerprint": completion.get("result_fingerprint"), "actual_completion_canonical_sha256": FifthIdentity.canonical_sha256(completion), "full_document_location": "actual_full_native_completions", "full_document_index": compact.get("full_native_completion_index")}
		var purchases: Array[Dictionary] = []
		for purchase in compact.get("purchases", []) as Array:
			purchases.append(_fifth_compact_purchase(purchase as Dictionary))
		compact["purchases"] = purchases
		result.append(compact)
	return result




func _fifth_compact_purchase(purchase: Dictionary) -> Dictionary:
	# Keep the complete source-to-owned-card join once. Repeated world solar/
	# roster snapshots are not purchase proof and must not duplicate per attempt.
	var compact: Dictionary = {}
	for key in ["accepted", "batch", "cash_price", "definition_id", "domain", "family_id", "owned_card_instance_id", "resource_acquisition", "source_instance_id", "source_transition_evidence"]:
		if purchase.has(key):
			compact[key] = purchase.get(key)
	compact["actual_purchase_canonical_sha256"] = FifthIdentity.canonical_sha256(purchase)
	var receipts: Array[Dictionary] = []
	for receipt in purchase.get("actual_receipts", []) as Array:
		receipts.append({"actual_receipt_canonical_sha256": FifthIdentity.canonical_sha256(receipt as Dictionary), "intent_id": (receipt as Dictionary).get("intent_id"), "intent_kind": (receipt as Dictionary).get("intent_kind"), "accepted": (receipt as Dictionary).get("accepted"), "full_accepted_receipt_location": "source_transition_evidence.actual_accepted_receipt"})
	compact["actual_receipts"] = receipts
	for stage in ["before", "after"]:
		var growth := purchase.get(stage, {}) as Dictionary
		var growth_summary: Dictionary = {"actual_growth_canonical_sha256": FifthIdentity.canonical_sha256(growth)}
		for key in ["batch", "phase", "discard_count", "hand_count", "commodity_inventory_count", "owned_facility_count", "public_progress_points"]:
			if growth.has(key):
				growth_summary[key] = growth.get(key)
		var assets := growth.get("six_color_assets", {}) as Dictionary
		growth_summary["assets"] = {"state_revision": assets.get("state_revision"), "projection_fingerprint": assets.get("projection_fingerprint"), "own_available_assets": assets.get("own_available_assets", {}), "own_exact_assets": assets.get("own_exact_assets", {}), "own_reservations": assets.get("own_reservations", {})}
		compact[stage] = growth_summary
	return compact


func _fifth_decision_policy_catalog() -> Dictionary:
	var catalog: Dictionary = {}
	for value in _fifth_decisions:
		var policy := str(value.get("policy", ""))
		if not policy.is_empty():
			catalog[FifthIdentity.canonical_sha256({"policy": policy})] = policy
	return catalog


func _fifth_compact_decisions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for value in _fifth_decisions:
		var compact := value.duplicate(true)
		compact["actual_decision_canonical_sha256"] = FifthIdentity.canonical_sha256(value)
		var policy := str(compact.get("policy", ""))
		if not policy.is_empty():
			compact.erase("policy")
			compact["policy_catalog_key"] = FifthIdentity.canonical_sha256({"policy": policy})
		# The three goal-making actions retain their full bound actions in the
		# corresponding native completion. Filler decisions keep all populated
		# legality/identity fields, omitting only null placeholders.
		if compact.has("target"):
			var target := compact.get("target", {}) as Dictionary
			var populated: Dictionary = {}
			for key in target:
				if target.get(key) != null:
					populated[key] = target.get(key)
			compact["target"] = populated
			compact["actual_full_target_canonical_sha256"] = FifthIdentity.canonical_sha256(target)
		if compact.has("actual_receipts"):
			var receipt_references: Array[Dictionary] = []
			for receipt in compact.get("actual_receipts", []) as Array:
				var actual := receipt as Dictionary
				receipt_references.append({"actual_receipt_canonical_sha256": FifthIdentity.canonical_sha256(actual), "intent_id": actual.get("intent_id"), "accepted": actual.get("accepted"), "full_accepted_receipt_location": "attempts.purchases.source_transition_evidence.actual_accepted_receipt"})
			compact["actual_receipts"] = receipt_references
		result.append(compact)
	return result




func _fifth_existing_asset_fingerprints() -> Dictionary:
	# Read existing hashes only, never serialize the all-player authority state.
	var state := _runtime.get("_asset_state") as Dictionary
	return {"state_fingerprint": state.get("lineage_fingerprint"), "fingerprint_source_field": "lineage_fingerprint", "revision": state.get("revision"), "current_local_asset_view": _chapter_local_assets()}


func _fifth_current_facility_confirm_state(card_id: String, target: Dictionary) -> Dictionary:
	var confirm := _screen.find_child("CurrentActionConfirmButton", true, false) as Button
	var reason := _screen.get("_current_action_reason") as Label
	var pending := _screen.get("_pending_confirm_binding") as Dictionary
	var held := _screen.get("_v076_facility_target_context") as Dictionary
	var publication: Dictionary = _flow.call("projection_publication_snapshot") if _flow.has_method("projection_publication_snapshot") else {}
	return {"selected_card_id": str(_screen.get("_selected_card_id")), "expected_card_id": card_id, "exact_selected_target": target.duplicate(true), "actual_pending_confirm_binding": pending.duplicate(true), "actual_held_target_lease": held.duplicate(true), "publication_pending": bool(publication.get("pending", false)), "publication_fault_reason": publication.get("fault_reason"), "confirm_exists": is_instance_valid(confirm), "confirm_visible": confirm.is_visible_in_tree() if is_instance_valid(confirm) else false, "confirm_disabled": confirm.disabled if is_instance_valid(confirm) else true, "actual_disabled_reason": reason.text if is_instance_valid(reason) else "", "actual_normal_card_lease_matches": _loop_card_lease(card_id, target, true), "owner_phase": str(_runtime.call("phase")), "screen_phase": _loop_phase(), "batch": _loop_batch(), "wall_msec": Time.get_ticks_msec() - _started_msec}


func _fifth_record_failed_confirm_coverage(control: Control, trace_start: int, card_id: String, target: Dictionary) -> void:
	var trace: Dictionary = _input_trace.back() if _input_trace.size() > trace_start else {}
	var pointer := _loop_pointer_context(control)
	var event_rect := pointer.get("event_rect", Rect2()) as Rect2
	var viewport := pointer.get("viewport", null) as Viewport
	var hovered := viewport.gui_get_hovered_control() if is_instance_valid(viewport) else null
	var arrangement := _screen.find_child("CentralPublicActionArrangement", true, false)
	var drawer := arrangement.find_child("PublicArrangementCardTablePopout", true, false) as Control if is_instance_valid(arrangement) else null
	var windows: Array[Dictionary] = []
	for child in root.find_children("*", "Window", true, false):
		var window := child as Window
		if window.visible:
			windows.append({"path": str(window.get_path()), "position": str(window.position), "size": str(window.size), "embedded": window.is_embedded(), "exclusive": window.exclusive, "focused": window.has_focus()})
	var row := {
		"batch": _loop_batch(), "card_id": card_id, "exact_lease_live": _loop_card_lease(card_id, target, true),
		"trace_recorded": not trace.is_empty(), "down_dispatch_started": trace.get("down_dispatch_started"),
		"hovered_before_down": trace.get("hovered_before_down_path", ""), "hovered_before_down_class": trace.get("hovered_before_down_class", ""),
		"control_rect": trace.get("control_rect", {}), "event_rect": _fifth_rect_data(event_rect),
		"event_center": str(event_rect.get_center()), "root_mouse": str(root.get_mouse_position()),
		"viewport_mouse": str(viewport.get_mouse_position()) if is_instance_valid(viewport) else "",
		"hover_after_motion": str(hovered.get_path()) if is_instance_valid(hovered) and hovered.is_inside_tree() else "",
		"root_size": str(root.size), "root_content_scale_size": str(root.content_scale_size),
		"root_final_transform": str(root.get_final_transform()), "root_stretch_transform": str(root.get_stretch_transform()),
		"visible_windows": windows,
	}
	if is_instance_valid(drawer):
		row["public_drawer"] = {"rect": _fifth_rect_data(drawer.get_global_rect()), "visible": drawer.is_visible_in_tree(), "mouse_filter": drawer.mouse_filter, "covers_center": drawer.get_global_rect().has_point(event_rect.get_center()), "resolution_active": arrangement.get("_resolution_window_active"), "target_selection_collapsed": arrangement.get("_target_selection_collapse_active")}
	if _fifth_failed_confirm_coverage.size() < 2:
		_fifth_failed_confirm_coverage.append(row)
	else:
		_fifth_failed_confirm_coverage[1] = row


func _fifth_dock_combat_window_covering_confirm(control: Control, card_id: String, target: Dictionary) -> bool:
	var pointer := _loop_pointer_context(control)
	if pointer.get("viewport") != root or not is_instance_valid(_surface):
		return true
	var center := (pointer.get("event_rect", Rect2()) as Rect2).get_center()
	var records := _surface.get("_combat_observatory_windows") as Dictionary
	for receipt_id in records:
		var record := records[receipt_id] as Dictionary
		var popup := record.get("popup_window") as Window
		if not is_instance_valid(popup) or not popup.visible or not popup.is_embedded():
			continue
		var bounds := Rect2(Vector2(popup.position), Vector2(popup.size))
		if not bounds.has_point(center):
			continue
		# The native hover check distinguishes real obstruction from overlapping bounds.
		if await _loop_wait_pointer_ready(control, 160):
			return true
		var panel := record.get("panel") as Control
		var dock := panel.find_child("PopOutWindow", true, false) as Button if is_instance_valid(panel) else null
		var lease_before := _loop_card_lease(card_id, target, true)
		var docked := lease_before and is_instance_valid(dock) and await _loop_wait_pointer_ready(dock, 750)
		if docked:
			docked = await super._loop_click(dock, "normal_fifth_dock_covering_combat_window")
			await _frames(3)
		var hidden := not is_instance_valid(popup) or not popup.visible
		var lease_after := _loop_card_lease(card_id, target, true)
		var ready := docked and hidden and lease_after and await _loop_wait_pointer_ready(control, 750)
		_fifth_confirm_window_docks.append({
			"batch": _loop_batch(), "receipt_id": str(receipt_id), "covering_window_rect": _fifth_rect_data(bounds),
			"confirm_center": str(center), "card_id": card_id, "same_target_before": lease_before,
			"normal_dock_pressed": docked, "covering_window_hidden": hidden, "same_target_after": lease_after,
			"real_confirm_hover_after_dock": ready,
		})
		return ready
	return true


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	var post_goal_confirm := _fifth_post_goal and purpose == "normal_facility_fixed_confirm"
	if post_goal_confirm and _fifth_covering_window_dock_enabled \
			and not await _fifth_dock_combat_window_covering_confirm(control, card_id, target):
		return false
	var trace_start := _input_trace.size()
	var clicked := await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	if post_goal_confirm:
		var trace: Dictionary = _input_trace.back() if _input_trace.size() > trace_start else {}
		_fifth_post_goal_confirm_gestures.append({
			"batch": _loop_batch(), "card_id": card_id, "target_slot_id": target.get("target_slot_id"),
			"mouse_down": trace.get("mouse_down", 0), "mouse_up": trace.get("mouse_up", 0),
			"pressed": trace.get("pressed", 0), "normal_pointer_ok": clicked,
			"live_hover_and_lease_before_down": trace.get("live_hover_and_lease_before_down", false),
			"live_hover_and_lease_before_up": trace.get("live_hover_and_lease_before_up", false),
		})
		if not clicked:
			_fifth_record_failed_confirm_coverage(control, trace_start, card_id, target)
	if not _fifth_post_goal or purpose != "normal_facility_target" or not clicked:
		return clicked
	var before := _fifth_current_facility_confirm_state(card_id, target)
	var start := Time.get_ticks_msec()
	var deadline := mini(_deadline_msec, start + 10000)
	# Observe the production FIFO/held-target completion. Do not set the pending
	# binding or click a disabled Confirm; the original handler resumes itself.
	while Time.get_ticks_msec() < deadline:
		if _loop_card_lease(card_id, target, true) and _visible_button("CurrentActionConfirmButton") != null:
			break
		if _loop_phase() != "submission" or str(_screen.get("_selected_card_id")) != card_id:
			break
		var held := _screen.get("_v076_facility_target_context") as Dictionary
		var pending: bool = _screen.call("_v076_facility_publication_busy") if _screen.has_method("_v076_facility_publication_busy") else false
		if held.is_empty() and not pending:
			break
		await process_frame
	var after := _fifth_current_facility_confirm_state(card_id, target)
	_fifth_post_goal_target_waits.append({"purpose": purpose, "actual_normal_target_click_delivered": clicked, "before": before, "after": after, "wait_msec": Time.get_ticks_msec() - start, "maximum_wait_msec": 10000, "same_original_target": before.get("exact_selected_target") == after.get("exact_selected_target"), "no_programmatic_pending_or_authority_write": true})
	return clicked

func _fifth_write_auxiliary_sidecars() -> Dictionary:
	# Reporting only: original arrays stay intact in memory. Do not truncate
	# evidence or enlarge a cap when a second natural run increases the report.
	var arrays := {"actual_capacity_evidence": _fifth_capacity_evidence, "actual_target_source_evidence": _fifth_source_evidence, "decisions": _fifth_decisions, "actual_target_card_lifecycle": _fifth_lifecycle}
	var references: Dictionary = {}
	for field in arrays:
		var rows := _json_safe(arrays[field]) as Array
		# Canonical refs describe the actual serialized JSON number domain.
		# JSON.parse_string turns integer tokens into float; authority SHA fields
		# in the preserved receipts/completions remain their original exact values.
		var parsed_rows: Variant = JSON.parse_string(JSON.stringify({"rows": rows}))
		var document := {"schema": "V076NaturalFifthChapterEvidenceSidecarV1", "chapter_id": FIFTH_ID, "field": field, "row_count": rows.size(), "rows": rows, "complete_original_array": true, "actual_rows_canonical_sha256": FifthIdentity.canonical_sha256(parsed_rows), "canonical_hash_scope": "actual_saved_JSON_parse_string_number_domain", "driver_source_sha256": FileAccess.get_sha256("res://tests/v076_natural_fifth_chapter_capture.gd")}
		var encoded := JSON.stringify(document, "\t") + "\n"
		var parsed_document: Variant = JSON.parse_string(encoded)
		if not parsed_document is Dictionary or not (parsed_document as Dictionary).get("rows") is Array or ((parsed_document as Dictionary).get("rows") as Array).size() != rows.size():
			_fail("complete fifth auxiliary sidecar failed its JSON roundtrip shape: " + str(field))
			return {}
		if encoded.to_utf8_buffer().size() > MAX_REPORT_BYTES:
			_fail("complete fifth auxiliary sidecar exceeds unchanged 192 KiB cap: " + str(field))
			return {}
		var path := _capture_root.path_join("evidence-" + str(field) + ".json")
		if FileAccess.file_exists(path):
			_fail("refusing to overwrite fifth auxiliary sidecar: " + str(field))
			return {}
		var output := FileAccess.open(path, FileAccess.WRITE)
		if output == null:
			_fail("complete fifth auxiliary sidecar cannot be saved: " + str(field))
			return {}
		output.store_string(encoded)
		output.close()
		var file_sha := FileAccess.get_sha256(path)
		if file_sha != encoded.sha256_text() or FileAccess.get_file_as_string(path) != encoded:
			_fail("fifth auxiliary sidecar full byte readback mismatch: " + str(field))
			return {}
		references[field] = {"schema": "V076NaturalFifthChapterEvidenceSidecarReferenceV1", "path": path, "field": field, "row_count": rows.size(), "encoded_bytes": encoded.to_utf8_buffer().size(), "maximum_report_bytes": MAX_REPORT_BYTES, "file_sha256": file_sha, "actual_document_canonical_sha256": FifthIdentity.canonical_sha256(parsed_document), "actual_rows_canonical_sha256": document.get("actual_rows_canonical_sha256"), "canonical_hash_scope": "actual_saved_JSON_parse_string_number_domain", "complete_original_array": true, "full_byte_readback_verified": true}
	return references

func _fifth_actual_execution_evidence() -> Dictionary:
	var flags: Dictionary = {}
	for name in ["SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING", "V076_PARALLEL_PUBLIC_LANES_EXPERIMENT", "SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING", "SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE", "V076_MAP_MOTION_CPU_PROFILE", "V076_KERNEL_COMPLETE_SUCCESS_VALIDATION", "V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER", "V076_NATIVE_REGISTRATION_REUSE", "V076_MONSTER_MODE_SAME_CALL_STATE_READ", "V076_PLANET_STATIC_GEOMETRY_MEMO", "V076_MONSTER_SINGLE_CARD_PREBIND_BATCH", "V076_KERNEL_COMMAND_HASH_CHAIN_REUSE", "V076_NATIVE_PREPARE_LOCAL_READS", "V076_NATIVE_PREPARE_LOCAL_FULL_HASH", "V076_BOUNDED_PUBLIC_RAIL_RENDER", "V076_SINGLE_EMBEDDED_PLANET_PAYLOAD", "V076_EXPANDED_PLAYFIELD_LAYOUT"]:
		flags[name] = OS.get_environment(name)
	var sources: Dictionary = {}
	for path in ["res://tests/v076_natural_fifth_chapter_capture.gd", "res://tests/v076_natural_first_chapter_capture.gd", "res://tests/v076_natural_loop_playability_capture.gd", MAIN_SCENE, "res://scripts/v076/chapter/v076_chapter_catalog.gd", "res://scripts/v076/chapter/v076_integrated_chapter_objective.gd", "res://scripts/v076/chapter/v076_chapter_coordinator.gd", "res://scripts/ui/v075/v075_sample_game_screen.gd", "res://tools/launch_local_playtest.ps1", "res://Launch Local Playtest.cmd"]:
		sources[path] = FileAccess.get_sha256(path)
	return {"actual_process_environment_flags": flags, "actual_supporting_source_sha256": sources, "actual_user_arguments": OS.get_cmdline_user_args(), "display_server": DisplayServer.get_name(), "flags_observed_only_default_launcher_comparison_is_external": true}

func _fifth_compact_reloads() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for value in _chapter_reloads:
		var compact := value.duplicate(true)
		for key in compact.keys():
			var nested: Variant = compact[key]
			if nested is Dictionary and str((nested as Dictionary).get("schema", "")) == ChapterProgress.STATE_SCHEMA:
				compact[key] = _fifth_progress_summary(nested as Dictionary, str(compact.get("save_path", "")))
		result.append(compact)
	return result
