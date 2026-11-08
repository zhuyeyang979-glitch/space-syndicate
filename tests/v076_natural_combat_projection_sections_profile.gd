extends SceneTree

## Drives the actual Main through rendered button coordinates.  All gameplay
## actions originate from mouse motion/press/release; the harness only observes
## public combat cues and saves rendered frames.  No fixture or state injection.

const MAIN_SCENE := "res://scenes/main.tscn"
const TEST_VIEWPORT := Vector2i(1600, 960)
const WALL_TIMEOUT_MS := 720000
const CAPTURE_DURATION_MS := 4000
const EPISODE_TIMEOUT_MS := 45000
const MAX_EPISODES := 3
const MIN_EPISODES := 2
const SCENARIO_SOURCE := "E:/SpaceSyndicateData/evidence/eight-seat-dynamic-cycle-20260928-001"
const HISTORICAL_LOCAL_PURCHASE := "facility.warehouse.technology.rank_1"
const ATTACK_KINDS := [
	"monster_basic_attack",
	"monster_private_skill_resolved",
	"monster_trample_resolved",
	"military_region_assault",
	"military_monster_assault",
]

var _application: Node
var _screen: Control
var _flow: Node
var _runtime: Node
var _surface: Control
var _consumer: Node
var _capture_root := ""
var _started_msec := 0
var _deadline_msec := 0
var _failures: Array[String] = []
var _input_trace: Array[Dictionary] = []
var _receipt_trace: Array[Dictionary] = []
var _public_cues: Array[Dictionary] = []
var _episodes: Array[Dictionary] = []
var _finish_counts: Dictionary = {}
var _finish_evidence: Dictionary = {}
var _phase_trace: Array[Dictionary] = []
var _post_operation: Dictionary = {}
var _natural_window_operations: Dictionary = {}
var _capture_running := false
var _accept_new_captures := true
var _capture_requested_count := 0
var _last_pass_batch := -1
var _last_phase_key := ""
var _next_drive_msec := 0
var _last_capture_msec := 0
var _finished := false
var _hand_attempts: Dictionary = {}
var _purchase_attempts: Dictionary = {}
var _human_queue_count := 0
var _monster_purchase_count := 0
var _supply_purchase_counts: Dictionary = {}
var _track_observation_keys: Dictionary = {}
var _track_observations: Array[Dictionary] = []
var _commodity_purchase_counts: Dictionary = {}
var _normal_purchase_counts: Dictionary = {}
var _normal_configuration: Dictionary = {}
var _historical_warehouse_purchase_count := 0
var _no_frame_readback := false

const PROFILE_REQUIRED_SCREEN_SECTIONS := ["copy_phase_roster", "track", "assets", "hand", "queue_targets", "planet", "history_context", "acceptance"]
const PROFILE_REQUIRED_FLOW_SECTIONS := ["projection_observers", "pacing_observer_refresh", "composition_debug_snapshot", "composition_debug_snapshot_during_projection", "composition_runtime_debug_source_during_projection"]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_no_frame_readback = OS.get_environment("V076_COMBAT_NO_FRAME_READBACK") == "1"
	_deadline_msec = _started_msec + WALL_TIMEOUT_MS
	_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if not _capture_root.to_lower().begins_with("e:/") or not _capture_root.is_absolute_path():
		_fail("V076_COMBAT_CAPTURE_ROOT must be an absolute E: evidence directory")
		await _finish()
		return
	if DisplayServer.get_name() == "headless":
		_fail("natural animation capture requires a headed renderer")
		await _finish()
		return
	var directory_error := DirAccess.make_dir_recursive_absolute(_capture_root)
	if directory_error not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create the requested capture directory")
		await _finish()
		return
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("real scenes/main.tscn did not load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	if _screen == null or _flow == null:
		_fail("real Main is missing its production Screen or RuntimeComposition")
		await _finish()
		return
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node
	_surface = _screen.find_child("CombatSurface", true, false) as Control
	if _runtime == null or _surface == null:
		_fail("real Main is missing RuntimeOwner or CombatSurface")
		await _finish()
		return
	# Fail before starting a match if the exact timing wiring is absent. Reads
	# only primitive counters; never call Flow/Owner debug to collect diagnostics.
	if not _no_frame_readback:
		_fail("projection section profile requires V076_COMBAT_NO_FRAME_READBACK=1")
		await _finish()
		return
	var screen_sections := _profile_screen_section_counters()
	var flow_sections := _flow.call("combat_frame_performance_snapshot") as Dictionary
	for section in PROFILE_REQUIRED_SCREEN_SECTIONS:
		if not screen_sections.has(section):
			_fail("missing production Screen timing section: %s" % section)
	for section in PROFILE_REQUIRED_FLOW_SECTIONS:
		if not flow_sections.has(section):
			_fail("missing production Flow timing section: %s" % section)
	if not _failures.is_empty():
		await _finish()
		return
	_flow.connect("receipt_ready", _on_application_receipt)
	_surface.connect("combat_observatory_animation_finished", _on_animation_finished)
	await _save_still("00-main-menu.png")
	if not await _start_from_normal_menu():
		await _finish()
		return
	if not await _wait_match_started(20000):
		_fail("normal New Game pointer input did not start a match")
		await _finish()
		return
	_consumer = _flow.call("combat_presentation_consumer") as Node
	if _consumer == null or not _consumer.has_signal("presentation_cue_ready"):
		_fail("production public CombatPresentationConsumer is unavailable")
		await _finish()
		return
	_consumer.connect("presentation_cue_ready", _on_public_combat_cue)
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		if not await _click_button(skip, "normal_coach_skip_all"):
			_fail("visible CoachSkipAll did not receive the pointer click")
		await _frames(6)
	await _save_still("01-normal-table.png")
	_next_drive_msec = Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < _deadline_msec:
		await process_frame
		_record_phase()
		if not _failures.is_empty():
			break
		if str(_runtime.get("_phase")) == "settled" and not _capture_running:
			_input_trace.append({"kind": "normal_match_terminal_stop", "batch": int(_runtime.get("_batch_number")), "wall_msec": Time.get_ticks_msec() - _started_msec, "reason": "settled cannot produce another original-match attack"})
			break
		if _episodes.size() >= MIN_EPISODES and _has_captured_monster_duel() and not _capture_running:
			break
		if Time.get_ticks_msec() >= _next_drive_msec and not _capture_running:
			await _drive_normal_actions()
			_next_drive_msec = Time.get_ticks_msec() + 700
	_accept_new_captures = false
	if _capture_running:
		while _capture_running and Time.get_ticks_msec() < _deadline_msec + EPISODE_TIMEOUT_MS:
			await process_frame
	if _episodes.size() < MIN_EPISODES:
		_fail("%d-second natural run did not capture two separate attack episodes; observed=%d" % [WALL_TIMEOUT_MS / 1000, _episodes.size()])
	var monster_attack_count := 0
	for row in _episodes:
		if str(row.get("event_kind", "")) in ["monster_basic_attack", "monster_private_skill_resolved"]:
			monster_attack_count += 1
	if monster_attack_count == 0:
		_fail("no natural monster attack/skill episode was captured; trample and military alone do not prove a monster duel")
	await _verify_natural_window_controls()
	await _verify_post_combat_operation()
	await _finish()


func _start_from_normal_menu() -> bool:
	var lobby := _application.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	if lobby != null and lobby.is_visible_in_tree() and lobby.has_method("get_action_button"):
		var new_run := lobby.call("get_action_button", "new_run") as Button
		if not await _click_button(new_run, "main_menu_new_run"):
			_fail("Main menu New Game was not clickable through real input")
			return false
		await _frames(8)
	var start := _visible_button("StartConfiguredButton")
	if start == null:
		_fail("normal New Game setup has no visible StartConfiguredButton")
		return false
	var seed := _screen.find_child("SeedInput", true, false) as LineEdit
	var players := _screen.find_child("PlayerCountOption", true, false) as OptionButton
	if players == null:
		_fail("normal setup has no visible PlayerCountOption")
		return false
	var eight_seat_index := -1
	for index in range(players.item_count):
		if players.get_item_text(index).strip_edges() == "8":
			eight_seat_index = index
			break
	if eight_seat_index < 0 or not await _click_button(players, "normal_setup_open_player_count"):
		_fail("normal setup does not expose the known eight-seat scenario")
		return false
	var player_popup := players.get_popup()
	await _frames(2)
	await _normal_popup_select_index(player_popup, eight_seat_index)
	await _frames(3)
	var region_count := _screen.find_child("RegionCountSpinBox", true, false) as SpinBox
	var complexity := _screen.find_child("GeographyComplexityOption", true, false) as OptionButton
	var profile := _screen.find_child("LandOceanProfileOption", true, false) as OptionButton
	_normal_configuration = {
		"seed_text": seed.text if seed != null else "",
		"player_count_text": players.get_item_text(players.selected),
		"region_count": int(region_count.value) if region_count != null else -1,
		"geography_complexity": complexity.get_item_text(complexity.selected) if complexity != null else "",
		"land_ocean_profile": profile.get_item_text(profile.selected) if profile != null else "",
		"configuration_source": SCENARIO_SOURCE,
		"changed_by_real_pointer_and_popup_keyboard": true,
	}
	if players.selected != eight_seat_index or seed == null or seed.text != "900626424" or region_count == null or int(region_count.value) != 16:
		_fail("real setup input did not select the historical seed900626424/eight-seat/16-region scenario")
		return false
	_input_trace.append({
		"kind": "normal_setup_observation",
		"seed_text": seed.text if seed != null else "",
		"player_count_text": players.get_item_text(players.selected) if players != null and players.selected >= 0 else "",
		"setup_defaults_modified": true,
		"configuration": _normal_configuration.duplicate(true),
	})
	await _save_still("00-new-game-setup.png")
	if not await _click_button(start, "normal_new_game_start"):
		_fail("normal configured Start button did not receive the pointer click")
		return false
	return true


func _wait_match_started(timeout_ms: int) -> bool:
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + timeout_ms)
	while Time.get_ticks_msec() < deadline:
		var snapshot := _screen.get("_snapshot") as Dictionary
		if bool(snapshot.get("match_started", false)):
			return true
		await process_frame
	return false


func _drive_normal_actions() -> void:
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		await _click_button(skip, "normal_coach_skip_all")
		return
	var phase := str(_runtime.get("_phase"))
	var batch := int(_runtime.get("_batch_number"))
	if phase != "submission" or batch == _last_pass_batch:
		return
	# Preserve the historical eight-seat natural scenario: the local player
	# bought one technology warehouse and kept the starter facilities in hand.
	# A currently legal monster purchase/deployment still takes priority.
	if await _try_buy_visible_track_card(batch, false):
		return
	if await _try_play_visible_hand_card(batch):
		return
	if _historical_warehouse_purchase_count == 0 and await _try_buy_visible_track_card(batch, true):
		return
	var lock := _visible_button("LockSubmitButton")
	if lock == null:
		lock = _visible_button("LockButton")
	if lock != null and not lock.disabled:
		if await _click_button(lock, "human_normal_empty_submission_pass"):
			_last_pass_batch = batch


func _try_buy_visible_track_card(batch: int, allow_supply_purchase: bool) -> bool:
	var track := _screen.find_child("TrackRail", true, false) as Control
	if track == null:
		return false
	var candidates: Array[Dictionary] = []
	var observation_items: Array[Dictionary] = []
	for child in track.get_children():
		var card := child as Control
		if card == null or not card.is_visible_in_tree() or not card.has_method("payload"):
			continue
		var payload := card.call("payload") as Dictionary
		var instance_id := str(payload.get("instance_id", ""))
		var card_type := str(payload.get("card_type", ""))
		# Track offers use card_definition_id; the hand uses definition_id.
		var definition_id := str(payload.get("card_definition_id", payload.get("definition_id", "")))
		var is_monster := card_type.begins_with("monster.") or definition_id.begins_with("monster.")
		var domain := ""
		if _screen.has_method("_v075_card_domain"):
			domain = str(_screen.call("_v075_card_domain", definition_id))
			is_monster = is_monster or domain == "monster"
		var commodity := str(payload.get("card_kind", "")) == "commodity_card"
		var on_screen := _control_on_screen(card)
		observation_items.append({"instance_id": instance_id, "card_definition_id": definition_id, "card_kind": str(payload.get("card_kind", "")), "domain": domain, "claimable": bool(payload.get("claimable", false)), "on_screen": on_screen, "rendered_rect": _json_safe(card.get_global_rect()), "public_card_payload": payload.duplicate(true)})
		var attempt_key := "%d:%s" % [batch, instance_id]
		if not bool(payload.get("claimable", false)) or _purchase_attempts.has(attempt_key):
			continue
		if not on_screen or (not is_monster and not allow_supply_purchase):
			continue
		if not is_monster and (definition_id != HISTORICAL_LOCAL_PURCHASE or _historical_warehouse_purchase_count > 0):
			continue
		if not is_monster and ((commodity and int(_commodity_purchase_counts.get(batch, 0)) >= 1) or (not commodity and int(_normal_purchase_counts.get(batch, 0)) >= 2)):
			continue
		var public_cash_price := _public_offer_cash_price(payload)
		candidates.append({"card": card, "instance_id": instance_id, "attempt_key": attempt_key, "definition_id": definition_id, "is_monster": is_monster, "commodity": commodity, "domain": domain, "public_cash_price": public_cash_price, "local_slot_index": int(payload.get("local_slot_index", 0)), "priority": 0 if is_monster else 1 if domain == "military" else 2 if not commodity else 3})
	var observation_key := "%d:%s" % [batch, JSON.stringify(observation_items)]
	if not _track_observation_keys.has(observation_key):
		_track_observation_keys[observation_key] = true
		_track_observations.append({"batch": batch, "wall_msec": Time.get_ticks_msec() - _started_msec, "items": observation_items})
	if candidates.is_empty():
		return false
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		if int(left.get("priority", 0)) != int(right.get("priority", 0)):
			return int(left.get("priority", 0)) < int(right.get("priority", 0))
		var left_price := left.get("public_cash_price", {}) as Dictionary
		var right_price := right.get("public_cash_price", {}) as Dictionary
		if bool(left_price.get("known", false)) and bool(right_price.get("known", false)) and float(left_price.get("value", 0.0)) != float(right_price.get("value", 0.0)):
			return float(left_price.get("value", 0.0)) < float(right_price.get("value", 0.0))
		return int(left.get("local_slot_index", 0)) < int(right.get("local_slot_index", 0))
	)
	var selected := candidates[0]
	var instance_id := str(selected.get("instance_id", ""))
	var definition_id := str(selected.get("definition_id", ""))
	var is_monster := bool(selected.get("is_monster", false))
	_purchase_attempts[str(selected.get("attempt_key", ""))] = true
	var receipt_before := _receipt_trace.size()
	var screen_before := _purchase_screen_observation()
	await _click_card_control(selected.get("card") as Control, "human_buy_visible_monster" if is_monster else "human_buy_claimable_supply_offer")
	await _frames(3)
	# Production acquisition is one click.  Only use the normal visible
	# Confirm if the UI leaves a still-valid purchase awaiting confirmation.
	var accepted := _accepted_receipt_since(receipt_before, "track.acquire")
	if not accepted and str(_screen.get("_current_action_mode")) == "purchase":
		var confirm := _visible_button("CurrentActionConfirmButton")
		if confirm != null:
			await _click_button(confirm, "human_normal_purchase_confirm")
			await _frames(3)
			accepted = _accepted_receipt_since(receipt_before, "track.acquire")
	if accepted:
		if is_monster:
			_monster_purchase_count += 1
		else:
			_supply_purchase_counts[batch] = int(_supply_purchase_counts.get(batch, 0)) + 1
			if bool(selected.get("commodity", false)):
				_commodity_purchase_counts[batch] = int(_commodity_purchase_counts.get(batch, 0)) + 1
			else:
				_normal_purchase_counts[batch] = int(_normal_purchase_counts.get(batch, 0)) + 1
				if definition_id == HISTORICAL_LOCAL_PURCHASE:
					_historical_warehouse_purchase_count += 1
	else:
		var cancel := _visible_button("CurrentActionCancelButton")
		if cancel != null:
			await _click_button(cancel, "human_cancel_unavailable_purchase")
	_input_trace.append({"kind": "normal_human_track_purchase_attempt", "card_definition_id": definition_id, "card_instance_id": instance_id, "is_monster": is_monster, "batch": batch, "accepted_track_acquire_receipt": accepted, "screen_before": screen_before, "screen_after": _purchase_screen_observation(), "actual_receipts": _receipt_trace.slice(receipt_before), "public_cash_price": selected.get("public_cash_price", {}), "strategy": "historical_eight_seat_one_technology_warehouse_hold_starters_with_legal_monster_purchase_priority"})
	print("V076_NATURAL_COMBAT_HUMAN_PURCHASE|definition=%s|monster=%s|accepted=%s|monster_count=%d" % [definition_id, str(is_monster), str(accepted), _monster_purchase_count])
	return true


func _purchase_screen_observation() -> Dictionary:
	return {"current_action_mode": str(_screen.get("_current_action_mode")), "action_submission_pending": bool(_screen.get("_action_submission_pending")), "track_card_activation_count": int(_screen.get("_track_card_activation_count"))}


func _public_offer_cash_price(payload: Dictionary) -> Dictionary:
	# Never substitute a play-asset cost for a cash purchase price.
	for field in ["cash_price", "purchase_cash_cost", "acquisition_cash_cost", "purchase_price"]:
		if payload.get(field) is int or payload.get(field) is float:
			return {"known": true, "field": field, "value": float(payload.get(field))}
	return {"known": false, "reason": "cash_price_not_exposed_in_track_card_payload"}


func _accepted_receipt_since(start_index: int, intent_kind: String) -> bool:
	for index in range(start_index, _receipt_trace.size()):
		var row := _receipt_trace[index]
		if str(row.get("intent_kind", "")) == intent_kind and bool(row.get("accepted", false)):
			return true
	return false


func _has_captured_monster_duel() -> bool:
	for row in _episodes:
		if str(row.get("event_kind", "")) in ["monster_basic_attack", "monster_private_skill_resolved"]:
			return true
	return false


func _try_play_visible_hand_card(batch: int) -> bool:
	var general := _visible_button("GeneralHandTabButton")
	if general != null and not general.button_pressed:
		await _click_button(general, "human_general_hand_for_play")
	var hand := _screen.find_child("HandRail", true, false) as Control
	if hand == null:
		return false
	var candidates: Array[Dictionary] = []
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var legal_actions := snapshot.get("legal_actions", []) as Array
	if legal_actions.is_empty():
		legal_actions = (_screen.get("_snapshot") as Dictionary).get("legal_actions", []) as Array
	for child in hand.get_children():
		var card := child as Control
		if card == null or not card.is_visible_in_tree() or not card.has_method("payload") or not _control_on_screen(card):
			continue
		var payload := card.call("payload") as Dictionary
		var card_id := str(payload.get("instance_id", ""))
		var attempt_key := "%d:%s" % [batch, card_id]
		if _hand_attempts.has(attempt_key):
			continue
		var matching_option: Dictionary = {}
		for option_variant in legal_actions:
			if option_variant is Dictionary and str((option_variant as Dictionary).get("card_instance_id", "")) == card_id:
				matching_option = option_variant as Dictionary
				break
		if matching_option.is_empty():
			continue
		var domain := str(matching_option.get("action_domain", "facility"))
		if domain not in ["monster", "facility", "military"]:
			continue
		if domain != "monster":
			continue
		candidates.append({"card": card, "payload": payload, "domain": domain, "attempt_key": attempt_key, "priority": 0 if domain == "monster" else 1 if domain == "facility" else 2})
	if candidates.is_empty():
		return false
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left.get("priority", 0)) < int(right.get("priority", 0)))
	var selected := candidates[0]
	_hand_attempts[str(selected.get("attempt_key", ""))] = true
	var card := selected.get("card") as Control
	var payload := selected.get("payload") as Dictionary
	var domain := str(selected.get("domain", ""))
	var before_receipts := _receipt_trace.size()
	if domain == "facility":
		await _drag_hand_card(card)
	else:
		await _click_card_control(card, "human_select_%s_hand_card" % domain)
	await _frames(2)
	var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	if choices != null and choices.is_visible_in_tree():
		var choice: Button
		if domain == "monster":
			choice = await _choose_monster_deploy_target(choices, payload)
		for candidate in choices.find_children("*", "Button", true, false):
			if choice != null:
				break
			var button := candidate as Button
			if button != null and not button is OptionButton and button.is_visible_in_tree() and not button.disabled and _control_on_screen(button):
				choice = button
				break
		if choice != null:
			await _click_button(choice, "human_normal_%s_target_choice" % domain)
			await _frames(2)
	var confirm := _visible_button("CurrentActionConfirmButton")
	if confirm != null:
		await _click_button(confirm, "human_normal_%s_confirm" % domain)
		await _frames(3)
	else:
		var cancel := _visible_button("CurrentActionCancelButton")
		if cancel != null:
			await _click_button(cancel, "human_cancel_unavailable_card")
		var popup_close := _visible_button("RegionPopupClose")
		if popup_close != null:
			await _click_button(popup_close, "human_close_unavailable_target_popup")
	var accepted := false
	for index in range(before_receipts, _receipt_trace.size()):
		var row := _receipt_trace[index]
		if str(row.get("intent_kind", "")) == "card.queue" and bool(row.get("accepted", false)):
			accepted = true
			_human_queue_count += 1
	_input_trace.append({"kind": "normal_human_card_attempt", "domain": domain, "card_definition_id": str(payload.get("definition_id", "")), "card_instance_id": str(payload.get("instance_id", "")), "batch": batch, "accepted_card_queue_receipt": accepted})
	print("V076_NATURAL_COMBAT_HUMAN_CARD|domain=%s|accepted=%s|queued=%d" % [domain, str(accepted), _human_queue_count])
	return true


func _choose_monster_deploy_target(choices: Control, card_payload: Dictionary) -> Button:
	# These are the same sanitized public facility rows rendered on the planet.
	# Target metadata is the production UI's published legal action, not a
	# newly constructed intent.  Keyboard navigation changes the actual menu.
	var snapshot := _screen.get("_snapshot") as Dictionary
	var map_projection := snapshot.get("map_player_projection", {}) as Dictionary
	var viewer_id := str(map_projection.get("viewer_id", snapshot.get("viewer_player_id", "")))
	var primary_color := str(card_payload.get("primary_color", ""))
	var enemy_regions: Dictionary = {}
	var preferred_regions: Dictionary = {}
	for row_variant in map_projection.get("public_facility_slots", []) as Array:
		if not row_variant is Dictionary:
			continue
		var row := row_variant as Dictionary
		var owner_id := str(row.get("owner_public_id", row.get("owner_player_id", row.get("owner_id", ""))))
		if owner_id.is_empty() or owner_id == viewer_id or str(row.get("occupancy", "")) != "occupied" or str(row.get("facility_id", "")).is_empty():
			continue
		var region_id := str(row.get("region_id", ""))
		enemy_regions[region_id] = true
		if str(row.get("industry_id", "")) == primary_color:
			preferred_regions[region_id] = true
	for row in choices.get_children():
		var target_menu: OptionButton
		var choose_button: Button
		for child in row.get_children():
			if child is OptionButton:
				target_menu = child as OptionButton
			elif child is Button:
				choose_button = child as Button
		if target_menu == null or choose_button == null or target_menu.item_count == 0:
			continue
		var first_metadata := target_menu.get_item_metadata(0) as Dictionary
		if str(first_metadata.get("monster_card_mode", "")) != "DEPLOY_NEW":
			continue
		var best_index := -1
		var selected_preferred := false
		for index in range(target_menu.item_count):
			var metadata := target_menu.get_item_metadata(index) as Dictionary
			var region_id := str(metadata.get("target_region_id", ""))
			if preferred_regions.has(region_id):
				best_index = index
				selected_preferred = true
				break
			if best_index < 0 and enemy_regions.has(region_id):
				best_index = index
		if best_index >= 0 and target_menu.selected != best_index:
			if await _click_button(target_menu, "human_open_normal_monster_deploy_region_menu"):
				var popup := target_menu.get_popup()
				await _frames(2)
				await _normal_popup_select_index(popup, best_index)
				await _frames(3)
		var actual_metadata := target_menu.get_item_metadata(target_menu.selected) as Dictionary
		var actual_region := str(actual_metadata.get("target_region_id", ""))
		_input_trace.append({
			"kind": "normal_monster_deploy_public_enemy_target_selection",
			"automation": "rendered_option_button_pointer_then_popup_home_down_enter",
			"public_facility_projection": "snapshot.map_player_projection.public_facility_slots",
			"viewer_id": viewer_id,
			"primary_color": primary_color,
			"requested_menu_index": best_index,
			"actual_menu_index": target_menu.selected,
			"selected_region_id": actual_region,
			"selected_region_has_public_enemy_facility": enemy_regions.has(actual_region),
			"requested_same_color_enemy_region": selected_preferred,
			"selected_original_legal_metadata": actual_metadata.duplicate(true),
		})
		if best_index >= 0 and target_menu.selected != best_index:
			_fail("normal monster target menu keyboard input did not select the published enemy region")
			return null
		return choose_button
	return null


func _normal_popup_select_index(popup: PopupMenu, index: int) -> void:
	# Popup Home may leave focus unset. Observe the real focused item rather
	# than assuming the first Down means the second item.
	await _normal_popup_key(popup, KEY_HOME)
	for _step in range(popup.item_count + 2):
		if popup.get_focused_item() == index:
			await _normal_popup_key(popup, KEY_ENTER)
			return
		await _normal_popup_key(popup, KEY_DOWN)
	_fail("normal popup keyboard navigation did not reach the requested item")


func _normal_popup_key(popup: PopupMenu, key: int) -> void:
	var window_id := popup.get_window_id()
	var press := InputEventKey.new()
	press.keycode = key
	press.physical_keycode = key
	press.pressed = true
	press.window_id = window_id
	Input.parse_input_event(press)
	await process_frame
	var release := InputEventKey.new()
	release.keycode = key
	release.physical_keycode = key
	release.pressed = false
	release.window_id = window_id
	Input.parse_input_event(release)
	await process_frame


func _drag_hand_card(card: Control) -> void:
	if card == null or not is_instance_valid(card):
		return
	var start := card.get_global_rect().get_center()
	var card_path := str(card.get_path())
	var arrangement := _screen.find_child("CentralPublicActionArrangement", true, false) as Control
	if arrangement == null or not arrangement.has_method("drag_drop_rect"):
		return
	var card_id := str((card.call("payload") as Dictionary).get("instance_id", "")) if card.has_method("payload") else ""
	var gesture_phases: Array[Dictionary] = []
	gesture_phases.append(_hand_drag_phase_observation("before_hover", card_id))
	_push_mouse_motion(start, Vector2.ZERO)
	await process_frame
	gesture_phases.append(_hand_drag_phase_observation("before_press", card_id))
	_push_mouse_button(start, true)
	await process_frame
	gesture_phases.append(_hand_drag_phase_observation("after_press_frame", card_id))
	var drag := start + Vector2(32.0, -96.0)
	_push_mouse_motion(drag, drag - start)
	await process_frame
	gesture_phases.append(_hand_drag_phase_observation("after_drag_motion_frame", card_id))
	var drop: Variant = arrangement.call("drag_drop_rect")
	var finish := drag
	if drop is Rect2:
		var drop_rect: Rect2 = drop
		if drop_rect.has_area():
			finish = drop_rect.get_center()
	_push_mouse_motion(finish, finish - drag)
	await process_frame
	gesture_phases.append(_hand_drag_phase_observation("before_release", card_id))
	_push_mouse_button(finish, false)
	gesture_phases.append(_hand_drag_phase_observation("release_dispatched", card_id))
	await _frames(3)
	gesture_phases.append(_hand_drag_phase_observation("after_release_frames", card_id))
	_input_trace.append({"purpose": "human_normal_facility_card_drag", "node_path": card_path, "source": _json_safe(start), "drop": _json_safe(finish), "separate_frame_motion_press_release": true, "gesture_phase_observations": gesture_phases})


func _hand_drag_phase_observation(gesture_phase: String, card_id: String) -> Dictionary:
	# Read fixed scalar fields only. No extra frame, input retry or target query.
	var snapshot: Dictionary = _screen.get("_v075_snapshot") as Dictionary
	var manual_payload: Dictionary = _screen.get("_manual_drag_payload") as Dictionary
	var kernel: Node = _flow.get("_v076_kernel") as Node
	var focused: Window = Window.get_focused_window()
	var hovered: Control = root.gui_get_hovered_control()
	return {
		"gesture_phase": gesture_phase, "process_frame": Engine.get_process_frames(),
		"wall_msec": Time.get_ticks_msec(), "input_button_mask": Input.get_mouse_button_mask(),
		"left_button_pressed": Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),
		"card_instance_id": card_id, "selected_card_id": str(_screen.get("_selected_card_id")),
		"manual_drag_card_id": str(_screen.get("_manual_drag_card_id")),
		"manual_payload_card_id": str(manual_payload.get("instance_id", "")),
		"manual_drag_active": bool(_screen.get("_manual_drag_active")),
		"manual_start_count": int(_screen.get("_manual_drag_start_count")),
		"manual_drop_count": int(_screen.get("_manual_drag_drop_count")),
		"manual_rejection_count": int(_screen.get("_manual_drag_rejection_count")),
		"central_drop_count": int(_screen.get("_central_card_drop_count")),
		"central_submission_count": int(_screen.get("_central_card_drop_submission_count")),
		"current_action_mode": str(_screen.get("_current_action_mode")),
		"phase": str(snapshot.get("phase", "")), "match_id": str(snapshot.get("match_id", "")),
		"batch_number": int(snapshot.get("batch_number", -1)), "viewer_id": str(snapshot.get("viewer_id", "")),
		"flow_session_sequence": int(_flow.get("_session_sequence")),
		"source_tick": int(kernel.get("_current_tick")) if is_instance_valid(kernel) else -1,
		"owner_clock_msec": int(_runtime.get("_clock_msec")),
		"focused_window_path": str(focused.get_path()) if is_instance_valid(focused) else "",
		"focused_window_embedded": focused.is_embedded() if is_instance_valid(focused) else false,
		"hovered_main_control_path": str(hovered.get_path()) if is_instance_valid(hovered) else "",
		"writes_authority": false, "input_retry_count": 0,
	}


func _click_card_control(card: Control, purpose: String) -> void:
	if card == null or not is_instance_valid(card) or not _control_on_screen(card):
		return
	var rect := card.get_global_rect()
	var node_path := str(card.get_path())
	var center := rect.get_center()
	_push_mouse_motion(center, Vector2.ZERO)
	await process_frame
	_push_mouse_button(center, true)
	await process_frame
	_push_mouse_button(center, false)
	await _frames(2)
	_input_trace.append({"purpose": purpose, "node_path": node_path, "rendered_rect": _json_safe(rect), "position": _json_safe(center), "separate_frame_motion_press_release": true})


func _control_on_screen(control: Control) -> bool:
	return control.is_visible_in_tree() and control.get_global_rect().has_area() and Rect2(Vector2.ZERO, Vector2(root.size)).has_point(control.get_global_rect().get_center())


func _push_mouse_motion(position: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.relative = relative
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0
	Input.parse_input_event(event)


func _push_mouse_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = position
	event.global_position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	Input.parse_input_event(event)


func _on_application_receipt(receipt: Dictionary) -> void:
	_receipt_trace.append({
		"wall_msec": Time.get_ticks_msec() - _started_msec,
		"intent_kind": str(receipt.get("intent_kind", "")),
		"accepted": bool(receipt.get("accepted", false)),
		"reason_code": str(receipt.get("reason_code", "")),
		"receipt_id": str(receipt.get("receipt_id", "")),
	})


func _on_public_combat_cue(cue: Dictionary) -> void:
	if _finished:
		return
	var actual := cue.duplicate(true)
	actual["observed_wall_msec"] = Time.get_ticks_msec() - _started_msec
	actual["observed_runtime_match_id"] = str(_runtime.get("_match_id"))
	_public_cues.append(actual)
	var kind := str(cue.get("event_kind", ""))
	if not _accept_new_captures or not _failures.is_empty() or kind not in ATTACK_KINDS or _capture_running or _capture_requested_count >= MAX_EPISODES:
		return
	# Receipt batches can synchronously publish trample/army before the actual
	# monster attack.  Preserve the first recording slot for that monster.
	if not _has_captured_monster_duel() and kind not in ["monster_basic_attack", "monster_private_skill_resolved"]:
		return
	# Retain room for the monster duel instead of spending all recording slots
	# on repeated environmental trample or army events.
	if kind == "monster_trample_resolved":
		for episode in _episodes:
			if str(episode.get("event_kind", "")) == kind:
				return
	if kind.begins_with("military_"):
		for episode in _episodes:
			if str(episode.get("event_kind", "")).begins_with("military_"):
				return
	_capture_running = true
	_capture_requested_count += 1
	call_deferred("_capture_episode", actual, _capture_requested_count)


func _on_animation_finished(receipt_id: String, evidence: Dictionary) -> void:
	_finish_counts[receipt_id] = int(_finish_counts.get(receipt_id, 0)) + 1
	_finish_evidence[receipt_id] = evidence.duplicate(true)


func _capture_engine_frame_counters() -> Dictionary:
	return {"frames_drawn": Engine.get_frames_drawn(), "process_frames": Engine.get_process_frames(), "physics_frames": Engine.get_physics_frames()}


func _capture_episode(cue: Dictionary, ordinal: int) -> void:
	var receipt_id := str(cue.get("presentation_receipt_id", ""))
	var kind := str(cue.get("event_kind", ""))
	var directory := "%s/episode-%02d-%s" % [_capture_root, ordinal, kind]
	var directory_error := DirAccess.make_dir_recursive_absolute(directory)
	if directory_error not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create attack frame directory")
		_capture_running = false
		return
	var frames: Array[Dictionary] = []
	var captured_images: Array[Image] = []
	var start_msec := Time.get_ticks_msec()
	var engine_frame_counters_begin := _capture_engine_frame_counters()
	var ui_timing_before := _screen.call("combat_ui_performance_snapshot") as Dictionary if _screen.has_method("combat_ui_performance_snapshot") else {}
	var flow_timing_before := _flow.call("combat_frame_performance_snapshot") as Dictionary if _flow.has_method("combat_frame_performance_snapshot") else {}
	var projection_timing_before := _runtime.call("combat_projection_performance_snapshot") as Dictionary if _runtime.has_method("combat_projection_performance_snapshot") else {}
	var screen_section_timing_before := _profile_screen_section_counters()
	var deadline := start_msec + EPISODE_TIMEOUT_MS
	var sampled_windows: Array[Dictionary] = []
	var frame_timings: Array[Dictionary] = []
	var previous_draw_msec := start_msec
	var skipped_render_count := 0
	while Time.get_ticks_msec() < deadline:
		await process_frame
		await RenderingServer.frame_post_draw
		# Keep compression and disk IO out of the actual attack timeline. Bound
		# retained images; slow receipts still get samples and a real completion.
		if captured_images.size() >= 80:
			skipped_render_count += 1
			if skipped_render_count % 6 != 0:
				continue
		if captured_images.size() >= 120 and int(_finish_counts.get(receipt_id, 0)) != 1:
			continue
		var now_msec := Time.get_ticks_msec()
		var engine_frame_counters := _capture_engine_frame_counters()
		frame_timings.append({"engine_frame_counters": engine_frame_counters, "elapsed_msec": now_msec - start_msec, "frame_interval_msec": now_msec - previous_draw_msec, "main_thread_process_msec": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, "ui_diagnostics": _screen.call("combat_ui_performance_snapshot") if _screen.has_method("combat_ui_performance_snapshot") else {}, "flow_diagnostics": _flow.call("combat_frame_performance_snapshot") if _flow.has_method("combat_frame_performance_snapshot") else {}, "projection_diagnostics": _runtime.call("combat_projection_performance_snapshot") if _runtime.has_method("combat_projection_performance_snapshot") else {}, "screen_section_diagnostics": _profile_screen_section_counters()})
		previous_draw_msec = now_msec
		var image: Image
		if not _no_frame_readback:
			image = root.get_texture().get_image()
			if image == null or image.is_empty():
				_fail("headed frame is empty for actual receipt %s" % receipt_id)
				break
		var path := "%s/frame-%06d.png" % [directory, frames.size()]
		var elapsed := Time.get_ticks_msec() - start_msec
		frames.append({"path": "" if _no_frame_readback else path, "elapsed_msec": elapsed, "width": root.size.x, "height": root.size.y, "pixels_captured": not _no_frame_readback})
		if image != null:
			captured_images.append(image)
		if frames.size() == 1 or (frames.size() % 12) == 0:
			sampled_windows.append(_window_observation(receipt_id, elapsed))
		if elapsed >= CAPTURE_DURATION_MS and frames.size() >= 2 and int(_finish_counts.get(receipt_id, 0)) == 1:
			break
	var duration := Time.get_ticks_msec() - start_msec
	var engine_frame_counters_end := _capture_engine_frame_counters()
	var engine_frame_counters_delta := {"frames_drawn": int(engine_frame_counters_end["frames_drawn"]) - int(engine_frame_counters_begin["frames_drawn"]), "process_frames": int(engine_frame_counters_end["process_frames"]) - int(engine_frame_counters_begin["process_frames"]), "physics_frames": int(engine_frame_counters_end["physics_frames"]) - int(engine_frame_counters_begin["physics_frames"])}
	var finish_count := int(_finish_counts.get(receipt_id, 0))
	for frame_index in range(captured_images.size()):
		if captured_images[frame_index].save_png(str(frames[frame_index]["path"])) != OK:
			_fail("cannot save natural headed frame %s" % str(frames[frame_index]["path"]))
	captured_images.clear()
	var visible_sample_count := 0
	for sample in sampled_windows:
		if bool(sample.get("visible", false)):
			visible_sample_count += 1
	if frames.size() < 2:
		_fail("natural attack produced fewer than two rendered frames")
	if visible_sample_count == 0:
		_fail("actual attack window was not visible during its captured episode")
	if finish_count != 1:
		_fail("actual attack must finish exactly once; %s count=%d" % [receipt_id, finish_count])
	var flow_timing_after := _flow.call("combat_frame_performance_snapshot") as Dictionary
	var projection_timing_after := _runtime.call("combat_projection_performance_snapshot") as Dictionary
	var screen_section_timing_after := _profile_screen_section_counters()
	var ui_timing_after := _screen.call("combat_ui_performance_snapshot") as Dictionary
	var flow_delta := _profile_counter_delta(flow_timing_before, flow_timing_after)
	var owner_delta := _profile_counter_delta(projection_timing_before, projection_timing_after)
	var screen_delta := _profile_counter_delta(screen_section_timing_before, screen_section_timing_after)
	var episode := {
		"ordinal": ordinal,
		"natural_gameplay": true,
		"event_kind": kind,
		"actual_public_cue": cue,
		"receipt_id": receipt_id,
		"directory": directory,
		"duration_msec": duration,
		"engine_frame_counters_begin": engine_frame_counters_begin,
		"engine_frame_counters_end": engine_frame_counters_end,
		"engine_frame_counters_delta": engine_frame_counters_delta,
		"engine_frame_counter_scope": "Absolute Engine counters after the existing post-draw await at each retained sample; begin/end bracket the existing capture duration before PNG saves. Existing frame_count/mean_capture_fps count retained samples, not Engine frames.",
		"completion_wait_timeout_msec": EPISODE_TIMEOUT_MS,
		"png_encoding_after_capture": true,
		"capture_mode": "NO_FRAME_READBACK" if _no_frame_readback else "ACTUAL_VIEWPORT_IMAGE_READBACK",
		"pixel_capture_count": 0 if _no_frame_readback else frames.size(),
		"frame_timings": frame_timings,
		"ui_timing_before": ui_timing_before,
		"flow_timing_before": flow_timing_before,
		"flow_timing_after": flow_timing_after,
		"projection_timing_before": projection_timing_before,
		"projection_timing_after": projection_timing_after,
		"ui_timing_after": ui_timing_after,
		"screen_section_timing_before": screen_section_timing_before,
		"screen_section_timing_after": screen_section_timing_after,
		"screen_section_timing_delta": screen_delta,
		"flow_timing_delta": flow_delta,
		"projection_timing_delta": owner_delta,
		"timing_scope_notes": {
			"screen_sections": "Eight disjoint V074 inherited apply_snapshot sections. apply_snapshot_total is inclusive. V075 final audit and outer wrapper are outside that inherited total.",
			"flow_projection_observers": "Synchronous production projection_changed.emit; includes UI and any other connected consumers.",
			"composition_debug_during_projection": "Only existing debug getters actually called inside projection observer scope. Global periodic audit debug calls are recorded separately.",
			"owner_emit_remainder": "Existing local_state_emit_excluding_player_snapshot is inclusive of observers, invalidation and parent overhead; it is not pure Owner CPU.",
			"counter_max": "Delta reports lifetime max_after, not a fabricated maximum within this episode. Before/after tables and frame rows remain inspectable.",
			"no_double_count": "Runtime consume contains emit; emit contains Player snapshot and Flow observer; observer contains inherited Screen and debug calls. Do not add nested groups or subtract global periodic audit time as if all of it were inside observer.",
		},
		"frame_count": frames.size(),
		"mean_capture_fps": float(frames.size()) * 1000.0 / maxf(1.0, float(duration)),
		"frames": frames,
		"visible_window_sample_count": visible_sample_count,
		"window_samples": sampled_windows,
		"animation_finish_count": finish_count,
		"animation_finish_evidence": _finish_evidence.get(receipt_id, {}),
	}
	_episodes.append(episode)
	_write_json_evidence("%s/episode.json" % directory, episode)
	# Retain recorded real receipts for the subsequent view lifecycle checks.
	var current_records := _surface.get("_combat_observatory_windows") as Dictionary
	var current_record := current_records.get(receipt_id, {}) as Dictionary
	var pin := current_record.get("pin_button") as Button
	if is_instance_valid(pin) and not pin.button_pressed:
		await _click_button(pin, "natural_attack_pin_recorded_window")
	if kind in ["monster_basic_attack", "monster_private_skill_resolved"] and not FileAccess.file_exists("%s/first-natural-monster-attack.json" % _capture_root):
		_write_json_evidence("%s/first-natural-monster-attack.json" % _capture_root, {
			"schema": "V076FirstNaturalMonsterAttackV1",
			"natural_gameplay": true,
			"evidence_class": "PRODUCTION_MAIN_REAL_POINTER_NATURAL_GAMEPLAY",
			"human_green": false,
			"visual_acceptance_requires_review": true,
			"episode": episode,
			"input_trace": _input_trace,
			"application_receipts": _receipt_trace,
			"human_accepted_monster_purchase_count": _monster_purchase_count,
		})
	_last_capture_msec = Time.get_ticks_msec()
	_capture_running = false
	print("V076_NATURAL_COMBAT_CAPTURE_EPISODE|ordinal=%d|kind=%s|receipt=%s|frames=%d|finish_count=%d" % [ordinal, kind, receipt_id, frames.size(), finish_count])


func _window_observation(receipt_id: String, elapsed: int) -> Dictionary:
	var windows := _surface.get("_combat_observatory_windows") as Dictionary
	var record := windows.get(receipt_id, {}) as Dictionary
	var panel := record.get("panel") as Control
	var stage := record.get("attack_stage") as Control
	var stage_debug: Dictionary = {}
	if stage != null and is_instance_valid(stage) and stage.has_method("visual_snapshot"):
		stage_debug = stage.call("visual_snapshot") as Dictionary
	var panel_rect := Rect2()
	var stage_rect := Rect2()
	var panel_visible_rect := Rect2()
	var stage_visible_rect := Rect2()
	if is_instance_valid(panel) and _surface.has_method("_combat_observatory_control_rect"):
		panel_rect = _surface.call("_combat_observatory_control_rect", panel)
		panel_visible_rect = _surface.call("_combat_observatory_visible_control_rect", panel)
	if is_instance_valid(stage) and _surface.has_method("_combat_observatory_control_rect"):
		stage_rect = _surface.call("_combat_observatory_control_rect", stage)
		stage_visible_rect = _surface.call("_combat_observatory_visible_control_rect", stage)
	var tree_visible := is_instance_valid(panel) and panel.is_visible_in_tree() and is_instance_valid(stage) and stage.is_visible_in_tree()
	var full_area_visible := tree_visible and panel_rect.has_area() and stage_rect.has_area() and panel_visible_rect.grow(0.5).encloses(panel_rect) and stage_visible_rect.grow(0.5).encloses(stage_rect)
	return {
		"elapsed_msec": elapsed,
		"actual_receipt_id": str(record.get("receipt_id", "")),
		"visible": full_area_visible,
		"visible_in_tree": tree_visible,
		"fully_visible_panel_and_attack_stage_area": full_area_visible,
		"rect": _json_safe(panel_rect),
		"visible_rect": _json_safe(panel_visible_rect),
		"stage_rect": _json_safe(stage_rect),
		"stage_visible_rect": _json_safe(stage_visible_rect),
		"animation_pending": bool(record.get("animation_pending", false)),
		"stage": _json_safe(stage_debug),
	}


func _verify_natural_window_controls() -> void:
	if _episodes.size() < 2:
		return
	var first_id := str(_episodes[0].get("receipt_id", ""))
	var second_id := str(_episodes[1].get("receipt_id", ""))
	var records := _surface.get("_combat_observatory_windows") as Dictionary
	var first := records.get(first_id, {}) as Dictionary
	var second := records.get(second_id, {}) as Dictionary
	var first_panel := first.get("panel") as Control
	var first_stage := first.get("attack_stage") as Control
	if not is_instance_valid(first_panel) or not is_instance_valid(first_stage) or second.is_empty():
		_fail("recorded natural windows were not retained for view lifecycle checks")
		return
	var operations: Array[Dictionary] = []
	# These are the same public view methods wired to production controls.
	# No receipt, gameplay intent, world state, clock or RNG is injected.
	for operation in [
		["set_combat_observatory_window_pinned", first_id, true],
		["select_combat_observatory_window", second_id],
		["set_combat_observatory_window_expanded", first_id, false],
		["select_combat_observatory_window", first_id],
		["close_combat_observatory_window", first_id],
		["reopen_combat_observatory_window", first_id],
		["set_combat_observatory_window_expanded", first_id, true],
	]:
		var accepted: bool
		if operation.size() == 3:
			accepted = bool(_surface.call(str(operation[0]), str(operation[1]), operation[2]))
		else:
			accepted = bool(_surface.call(str(operation[0]), str(operation[1])))
		await _frames(3)
		var current := (_surface.get("_combat_observatory_windows") as Dictionary).get(first_id, {}) as Dictionary
		var retained: bool = current.get("panel") == first_panel and current.get("attack_stage") == first_stage
		var first_finishes := int(_finish_counts.get(first_id, 0))
		var second_finishes := int(_finish_counts.get(second_id, 0))
		operations.append({"method": str(operation[0]), "accepted": accepted, "same_panel_and_stage": retained, "first_finish_count": first_finishes, "second_finish_count": second_finishes, "hidden": bool(current.get("hidden", false)), "expanded": bool(current.get("expanded", false)), "pinned": bool(current.get("pinned", false)), "input_class": "production_public_view_method_on_natural_receipts"})
		await _save_still("window-operation-%02d.png" % operations.size())
		if not accepted or not retained or first_finishes != 1 or second_finishes != 1:
			_fail("natural window lifecycle changed receipt identity/completion: %s" % str(operation[0]))
	_natural_window_operations = {"natural_receipts": [first_id, second_id], "operations": operations, "gameplay_commands_injected": 0, "receipt_fixtures": 0, "visual_motion_acceptance": false}
	_write_json_evidence("%s/natural-window-operations.json" % _capture_root, _natural_window_operations)


func _verify_post_combat_operation() -> void:
	if _screen == null or _runtime == null:
		return
	if str(_runtime.get("_phase")) == "settled":
		await _verify_terminal_menu_recovery()
		return
	var before_clock := int(_runtime.get("_clock_msec"))
	var before_frame := int(_screen.get("_runtime_frame_count"))
	var commodity := _visible_button("CommodityHandTabButton")
	var first_click := false
	if commodity != null:
		first_click = await _click_button(commodity, "post_combat_commodity_hand_tab")
	await _save_still("90-post-combat-commodity-hand.png")
	var second_click := false
	# The first tab change refreshes the hand; resolve the current rendered
	# button after that refresh instead of retaining an obsolete Control.
	var general := _visible_button("GeneralHandTabButton")
	if general != null:
		second_click = await _click_button(general, "post_combat_general_hand_tab")
	if not second_click:
		await _frames(3)
		general = _visible_button("GeneralHandTabButton")
		if general != null:
			second_click = await _click_button(general, "post_combat_general_hand_tab_retry")
	var wait_until := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < wait_until:
		await process_frame
	await _save_still("91-post-combat-normal-operation.png")
	var after_clock := int(_runtime.get("_clock_msec"))
	var after_frame := int(_screen.get("_runtime_frame_count"))
	_post_operation = {
		"commodity_tab_real_pointer_received": first_click,
		"general_tab_real_pointer_received": second_click,
		"clock_before": before_clock,
		"clock_after": after_clock,
		"screen_frame_before": before_frame,
		"screen_frame_after": after_frame,
		"phase": str(_runtime.get("_phase")),
	}
	if not first_click or not second_click or after_frame <= before_frame:
		_fail("normal hand operation did not resume through real pointer input after combat")


func _verify_terminal_menu_recovery() -> void:
	# A terminal match intentionally disables hand play.  Prove recovery with
	# the ordinary menu/New Game path, recording that this is a second match.
	var menu := _visible_button("MenuButton")
	if menu == null:
		menu = _visible_button("CommercialMenuButton")
	if menu != null:
		await _click_button(menu, "terminal_normal_menu")
		await _frames(4)
	var lobby := _application.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	if lobby == null or not lobby.is_visible_in_tree():
		for button in _application.find_children("*", "Button", true, false):
			var candidate := button as Button
			if candidate != null and candidate.is_visible_in_tree() and not candidate.disabled and candidate.text.to_lower().contains("new"):
				await _click_button(candidate, "terminal_visible_new_game")
				break
	else:
		var new_run := lobby.call("get_action_button", "new_run") as Button
		await _click_button(new_run, "terminal_lobby_new_run")
		await _frames(4)
	var start := _visible_button("StartConfiguredButton")
	var started := false
	if start != null:
		started = await _click_button(start, "terminal_second_match_start")
		if started:
			started = await _wait_match_started(12000)
	var skip := _visible_button("CoachSkipAll")
	if skip != null:
		await _click_button(skip, "recovery_match_coach_skip")
	await _save_still("91-post-terminal-new-match-recovery.png")
	_post_operation = {"recovery_kind": "normal_menu_new_game_second_match", "combat_evidence_from_original_match": true, "second_match_started_through_real_pointer": started, "phase": str(_runtime.get("_phase"))}
	if not started:
		_fail("terminal hand is disabled as expected, but normal menu New Game recovery did not start")


func _visible_button(node_name: String) -> Button:
	if _application == null:
		return null
	for candidate in _application.find_children(node_name, "Button", true, false):
		var button := candidate as Button
		if button != null and button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_area():
			return button
	return null


func _click_button(button: Button, purpose: String) -> bool:
	if button == null or not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		return false
	var rect := button.get_global_rect()
	if _surface != null and _surface.has_method("_combat_observatory_control_rect"):
		rect = _surface.call("_combat_observatory_control_rect", button)
	if not rect.has_area() or not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(rect.get_center()):
		return false
	var position := rect.get_center()
	var observed := {"pressed": false}
	var observe_press := func() -> void: observed["pressed"] = true
	button.pressed.connect(observe_press, CONNECT_ONE_SHOT)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	Input.parse_input_event(motion)
	await process_frame
	# Live layout may settle during a long frame. Press at the current Control
	# coordinates rather than at the earlier motion's stale location.
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		return false
	var press_rect := button.get_global_rect()
	if _surface != null and _surface.has_method("_combat_observatory_control_rect"):
		press_rect = _surface.call("_combat_observatory_control_rect", button)
	position = press_rect.get_center()
	_push_mouse_motion(position, position - rect.get_center())
	var hovered := root.gui_get_hovered_control()
	var hovered_path := str(hovered.get_path()) if is_instance_valid(hovered) else ""
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.position = position
	press.global_position = position
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = position
	release.global_position = position
	release.pressed = false
	Input.parse_input_event(release)
	await _frames(2)
	if is_instance_valid(button) and button.pressed.is_connected(observe_press):
		button.pressed.disconnect(observe_press)
	_input_trace.append({
		"purpose": purpose,
		"node_path": str(button.get_path()) if is_instance_valid(button) else "freed_after_pointer",
		"button_text": button.text if is_instance_valid(button) else "",
		"rendered_rect": _json_safe(rect),
		"press_rect": _json_safe(press_rect),
		"hovered_control_at_press": hovered_path,
		"position": _json_safe(position),
		"separate_frame_motion_press_release": true,
		"pressed_signal_observed": bool(observed["pressed"]),
		"wall_msec": Time.get_ticks_msec() - _started_msec,
	})
	return bool(observed["pressed"])


func _record_phase() -> void:
	var phase := str(_runtime.get("_phase"))
	var batch := int(_runtime.get("_batch_number"))
	var key := "%s:%d" % [phase, batch]
	if key == _last_phase_key:
		return
	_last_phase_key = key
	_phase_trace.append({"phase": phase, "batch": batch, "clock_msec": int(_runtime.get("_clock_msec")), "wall_msec": Time.get_ticks_msec() - _started_msec})
	print("V076_NATURAL_COMBAT_CAPTURE_PHASE|phase=%s|batch=%d|episodes=%d" % [phase, batch, _episodes.size()])


func _save_still(filename: String) -> void:
	if _no_frame_readback or _capture_root.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image != null and not image.is_empty():
		var result := image.save_png("%s/%s" % [_capture_root, filename])
		if result != OK:
			_fail("cannot save headed still %s" % filename)


func _frames(count: int) -> void:
	for _frame in range(count):
		await process_frame


func _write_json_evidence(path: String, value: Dictionary) -> void:
	var output := FileAccess.open(path, FileAccess.WRITE)
	if output == null:
		_fail("cannot persist attack evidence %s" % path)
		return
	output.store_string(JSON.stringify(_json_safe(value), "\t") + "\n")
	output.close()


func _json_safe(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value:
			result[str(key)] = _json_safe(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item in value:
			result.append(_json_safe(item))
		return result
	if value is Rect2:
		return {"x": value.position.x, "y": value.position.y, "width": value.size.x, "height": value.size.y}
	if value is Vector2 or value is Vector2i:
		return {"x": value.x, "y": value.y}
	if value is Color:
		return value.to_html()
	return value


func _fail(message: String) -> void:
	_failures.append(message)
	push_error("V076_NATURAL_COMBAT_ANIMATION_CAPTURE|FAIL|%s" % message)


func _save_local_performance_fixture() -> void:
	# Local diagnostic reproduction only. Never load this into a production match
	# or classify the isolated benchmark as natural gameplay.
	if OS.get_environment("V076_COMBAT_SAVE_PERF_FIXTURE") != "1" or not is_instance_valid(_runtime):
		return
	var actor_id := str(_runtime.call("local_player_id"))
	var data := {
		"evidence_class": "ISOLATED_READ_ONLY_PREVIEW_PERFORMANCE_INPUT",
		"natural_gameplay": false,
		"actor_id": actor_id,
		"phase": str(_runtime.get("_phase")),
		"batch_number": int(_runtime.get("_batch_number")),
		"asset_state": (_runtime.get("_asset_state") as Dictionary).duplicate(true),
		"dbg_projection": (_runtime.call("_dbg_projection", actor_id) as Dictionary).duplicate(true),
		"queued_by_player": (_runtime.get("_queued_by_player") as Dictionary).duplicate(true),
	}
	var output := FileAccess.open("%s/local-preview-performance-input.var" % _capture_root, FileAccess.WRITE)
	if output != null:
		output.store_var(data)
		output.close()

func _profile_screen_section_counters() -> Dictionary:
	if not is_instance_valid(_screen) or not _screen.has_method("v076_projection_section_performance_snapshot"):
		return {}
	var snapshot := _screen.call("v076_projection_section_performance_snapshot") as Dictionary
	return (snapshot.get("sections", {}) as Dictionary).duplicate(true)


func _profile_counter_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result := {}
	for section_variant in after.keys():
		var section := str(section_variant)
		if not (after.get(section) is Dictionary):
			continue
		var after_row := after.get(section) as Dictionary
		var before_row := before.get(section, {}) as Dictionary
		var count_delta := int(after_row.get("count", 0)) - int(before_row.get("count", 0))
		var total_delta_usec := int(after_row.get("total_usec", 0)) - int(before_row.get("total_usec", 0))
		result[section] = {
			"count": count_delta, "total_usec": total_delta_usec,
			"mean_usec": float(total_delta_usec) / float(count_delta) if count_delta > 0 else 0.0,
			"last_after_usec": int(after_row.get("last_usec", 0)),
			"lifetime_max_after_usec": int(after_row.get("max_usec", 0)),
		}
	return result


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_save_local_performance_fixture()
	var military_episode_count := 0
	for episode in _episodes:
		if str(episode.get("event_kind", "")).begins_with("military_"):
			military_episode_count += 1
	if _failures.is_empty() and military_episode_count == 0:
		_fail("known 011 strategy produced no military episode; profiling target not verified")
	var manifest := {
		"projection_profile_military_episode_count": military_episode_count,
		"schema": "V076NaturalCombatAnimationCaptureV1",
		"projection_profile_schema": "V076NaturalCombatProjectionSectionsProfileV1",
		"projection_profile_required_screen_sections": PROFILE_REQUIRED_SCREEN_SECTIONS,
		"projection_profile_required_flow_sections": PROFILE_REQUIRED_FLOW_SECTIONS,
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"natural_gameplay": true,
		"evidence_class": "PRODUCTION_MAIN_REAL_POINTER_NATURAL_GAMEPLAY",
		"main_scene": MAIN_SCENE,
		"normal_default_configuration": false,
		"normal_ui_configuration": _normal_configuration,
		"scenario_configuration_source": SCENARIO_SOURCE,
		"scenario_local_strategy": "one_technology_warehouse_purchase_keep_starter_facilities_unplayed_prioritize_available_legal_monsters",
		"historical_warehouse_purchase_count": _historical_warehouse_purchase_count,
		"historical_ai_combat_is_valid_natural_gameplay": true,
		"wall_timeout_msec": WALL_TIMEOUT_MS,
		"elapsed_wall_msec": Time.get_ticks_msec() - _started_msec,
		"fixture_receipt_count": 0,
		"direct_gameplay_command_count": 0,
		"direct_world_state_write_count": 0,
		"test_only_pacing_request_count": 0,
		"human_green": false,
		"visual_acceptance_requires_review": true,
		"capture_mode": "NO_FRAME_READBACK" if _no_frame_readback else "ACTUAL_VIEWPORT_IMAGE_READBACK",
		"input_trace": _input_trace,
		"application_receipts": _receipt_trace,
		"human_accepted_card_queue_count": _human_queue_count,
		"human_accepted_monster_purchase_count": _monster_purchase_count,
		"normal_supply_purchase_counts_by_batch": _supply_purchase_counts,
		"normal_card_purchase_counts_by_batch": _normal_purchase_counts,
		"commodity_purchase_counts_by_batch": _commodity_purchase_counts,
		"track_offer_observations": _track_observations,
		"public_cues": _public_cues,
		"episodes": _episodes,
		"animation_finish_counts": _finish_counts,
		"phase_trace": _phase_trace,
		"post_combat_operation": _post_operation,
		"natural_window_operations": _natural_window_operations,
		"failures": _failures,
	}
	if _consumer != null and is_instance_valid(_consumer):
		manifest["consumer_final_debug"] = _json_safe(_consumer.call("debug_snapshot"))
	if not _capture_root.is_empty() and _capture_root.to_lower().begins_with("e:/"):
		var output := FileAccess.open("%s/manifest.json" % _capture_root, FileAccess.WRITE)
		if output != null:
			output.store_string(JSON.stringify(_json_safe(manifest), "\t") + "\n")
			output.close()
		else:
			_fail("cannot write natural capture manifest")
	print("V076_NATURAL_COMBAT_ANIMATION_CAPTURE|status=%s|episodes=%d|failures=%d|root=%s" % ["PASS" if _failures.is_empty() else "FAIL", _episodes.size(), _failures.size(), _capture_root])
	if _application != null and is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(4)
	quit(0 if _failures.is_empty() else 1)
