extends "res://tests/v076_natural_combat_animation_capture.gd"

# Separate Main/input harness proposal. Reuses the existing root pointer and
# PopupMenu keyboard events, never its combat-only strategy or fixture commands.
# Default one_batch is a bounded first milestone, not a full-loop PASS claim.
const LoopRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const LOOP_EVIDENCE := "PRODUCTION_MAIN_NORMAL_UI_LOOP_AUTOMATION"
var _loop_mode := "one_batch"
var _loop_strategy := "economy"
var _loop_players := 8
var _loop_required_speed := 1
var _loop_min_maintenance := 0
var _loop_max_batches := 12
var _loop_phase_budget_ms := 180000
var _loop_observations: Array[Dictionary] = []
var _loop_decisions: Array[Dictionary] = []
var _loop_receipts: Array[Dictionary] = []
var _loop_resolutions: Array[Dictionary] = []
var _loop_settlements: Array[Dictionary] = []
var _loop_purchases: Array[Dictionary] = []
var _loop_plays: Array[Dictionary] = []
var _loop_attempts := {}
var _loop_roles := {"factory": 0, "market": 0, "warehouse": 0, "monster": 0, "military": 0, "resource_acquisition": 0}
var _loop_factory_color := ""
var _loop_completed_batches := 0
var _loop_next_game := {}
var _loop_first_match_id := ""
var _loop_source_var := ""
var _loop_status := "INCOMPLETE"
var _loop_combat_card_timeline: Array[Dictionary] = []
var _loop_still_images: Array[Dictionary] = []
var _loop_save_still_images := false
var _loop_first_pause_pending := true
var _loop_first_pause_guard: Dictionary = {}
var _loop_first_pause_dispatch_scope := false
var _loop_pause_failure_reason := ""
var _loop_maintenance_cycles: Array[Dictionary] = []
var _loop_last_maintenance_receipt_cursor := 0
var _loop_last_maintenance_resolution_cursor := 0
var _loop_require_multi_combat_lifecycle := false
var _loop_multi_combat_lifecycle: Dictionary = {}
var _loop_modal_mask_checks: Array[Dictionary] = []
var _loop_terminal_theater_diagnostic: Dictionary = {}


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_loop_save_still_images = _loop_argument("--loop-still-images", "false") == "true"
	_no_frame_readback = not _loop_save_still_images
	_loop_mode = _loop_argument("--loop-mode", "one_batch")
	_loop_strategy = _loop_argument("--loop-strategy", "economy")
	_loop_players = int(_loop_argument("--loop-players", "8"))
	_loop_required_speed = int(_loop_argument("--loop-speed", "1"))
	_loop_require_multi_combat_lifecycle = _loop_argument(
		"--loop-require-multi-combat-lifecycle",
		"false"
	) == "true"
	_loop_min_maintenance = clampi(int(_loop_argument("--loop-min-maintenance", "2" if _loop_mode == "full_loop" and _loop_players == 3 else "0")), 0, 30)
	_loop_max_batches = clampi(int(_loop_argument("--loop-max-batches", "12")), 1, 30)
	_loop_phase_budget_ms = clampi(int(_loop_argument("--loop-phase-seconds", "180")), 15, 600) * 1000
	var wall_seconds := clampi(int(_loop_argument("--loop-wall-seconds", "600" if _loop_mode == "one_batch" else "1200")), 60, 2400)
	_deadline_msec = _started_msec + wall_seconds * 1000
	_capture_root = OS.get_environment("V076_LOOP_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	if _capture_root.is_empty():
		_capture_root = OS.get_environment("V076_COMBAT_CAPTURE_ROOT").replace("\\", "/").trim_suffix("/")
	_capture_root = _capture_root.simplify_path().trim_suffix("/")
	if _loop_mode not in ["one_batch", "full_loop"] or _loop_strategy not in ["economy", "combat"] or _loop_players not in [3, 4, 8]:
		_fail("loop arguments require one_batch/full_loop, economy/combat, and 3/4/8 players")
		await _finish()
		return
	if _loop_require_multi_combat_lifecycle and (_loop_mode != "full_loop" or _loop_strategy != "combat"):
		_fail("multi-combat lifecycle acceptance requires full_loop combat strategy")
		await _finish()
		return
	if _loop_required_speed != 1:
		_fail("natural player acceptance requires visible 1x pacing")
		await _finish()
		return
	if _loop_mode == "one_batch" and _loop_min_maintenance > 0:
		_fail("one_batch cannot claim a multi-maintenance acceptance")
		await _finish()
		return
	if not _loop_capture_root_is_allowed() or DisplayServer.get_name() == "headless":
		_fail("headed renderer and an explicit C: evidence directory inside SPACE_SYNDICATE_STORAGE_ROOT are required")
		await _finish()
		return
	if DirAccess.make_dir_recursive_absolute(_capture_root) not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create requested local loop evidence directory")
		await _finish()
		return
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("formal Main scene could not load")
		await _finish()
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	await _frames(12)
	if not _loop_bind_main() or not await _loop_start_normal_game(false):
		await _finish()
		return
	_loop_first_match_id = str((_screen.get("_v075_snapshot") as Dictionary).get("match_id", ""))
	_loop_observe("genesis")
	while Time.get_ticks_msec() < _deadline_msec and _loop_completed_batches < _loop_max_batches and _failures.is_empty():
		var phase := _loop_phase()
		if phase == "settled":
			break
		if phase == "failed":
			_fail("production Runtime entered failed phase")
			break
		if phase != "submission":
			if not await _loop_wait_for_submission():
				break
			continue
		var batch := _loop_batch()
		if not await _loop_set_speed("PauseButton", 0):
			_fail("normal Pause gesture or pacing state was not accepted: %s" % (_loop_pause_failure_reason if not _loop_pause_failure_reason.is_empty() else "subsequent_pause"))
			break
		if (
			_loop_require_multi_combat_lifecycle
			and _loop_multi_combat_lifecycle.is_empty()
			and int(_loop_combat_surface_snapshot().get("combat_window_count", 0)) >= 2
			and not await _loop_verify_multi_combat_lifecycle()
		):
			break
		_loop_observe("before_human_decision")
		var purchase_before := _loop_purchases.size()
		# This is an action/time safety bound, not a commodity/normal-card rule.
		for _gesture in range(12):
			if not await _loop_try_purchase(batch):
				break
			if _loop_mode == "one_batch" and _loop_has_facility_purchase_since(purchase_before):
				break
		for _gesture in range(5):
			if not await _loop_try_play(batch):
				break
		if _loop_mode == "one_batch" and (not _loop_has_facility_purchase_since(purchase_before) or _loop_plays.is_empty()):
			_fail("one_batch did not accept a real facility purchase and a legal human facility play")
			break
		_loop_observe("queued_human_decision")
		var lock := _visible_button("LockButton")
		if lock == null:
			lock = _visible_button("LockSubmitButton")
		var receipt_start := _loop_receipts.size()
		if lock == null or not await _loop_click(lock, "human_submission_lock") or not await _loop_wait_receipt(receipt_start, "submission.lock"):
			_fail("normal visible Lock did not commit the player's submission")
			break
		if not await _loop_set_speed("PauseButton", _loop_required_speed):
			_fail("normal Resume did not restore fixed timing")
			break
		if not await _loop_wait_batch_resolved(batch):
			break
		_loop_completed_batches += 1
		_loop_observe("after_batch_resolution")
		_loop_save_screen_input()
		if _loop_mode == "one_batch":
			if _loop_has_committed_human_facility():
				_loop_status = "PASS"
			else:
				_fail("accepted human facility play had no matching committed facility result")
			break
	if _loop_mode == "full_loop" and _failures.is_empty():
		if _loop_phase() != "settled":
			_fail("bounded natural loop ended before FinalSettlement; no default-win claim")
		elif not _loop_maintenance_gate_passed():
			_fail("natural loop reached settlement without the required maintenance and AI-action evidence")
		elif _loop_require_multi_combat_lifecycle and _loop_multi_combat_lifecycle.is_empty():
			_fail("natural loop ended without two retained real combat windows")
		elif _loop_require_multi_combat_lifecycle and not _loop_has_modal_check("region_target_open", true):
			_fail("multi-combat run never proved a real combat target modal masks the retained popout")
		else:
			_loop_observe("final_settlement")
			# Coverage is evidence about this real card pool, not a fixture condition
			# for acknowledging an actual settlement and a normal second game.
			if await _loop_start_next_game():
				_loop_status = "PASS"
	if Time.get_ticks_msec() >= _deadline_msec and _loop_status != "PASS":
		_fail("loop wall budget expired")
	await _finish()


func _loop_bind_main() -> bool:
	_application = current_scene
	if not is_instance_valid(_application):
		_fail("current formal Main is unavailable")
		return false
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_flow = _application.get_node_or_null("V075RuntimeComposition") as Node
	_runtime = _flow.get_node_or_null("V075RuntimeOwner") as Node if _flow != null else null
	_surface = _screen.find_child("CombatSurface", true, false) as Control if _screen != null else null
	if _screen == null or _flow == null or _runtime == null:
		_fail("formal Main Screen/Flow/Owner are missing")
		return false
	for row in [{"signal": "receipt_ready", "callback": _loop_on_receipt}, {"signal": "public_resolution_ready", "callback": _loop_on_resolution}, {"signal": "final_settlement_presented", "callback": _loop_on_settlement}]:
		if not _flow.is_connected(str(row["signal"]), row["callback"]):
			_flow.connect(str(row["signal"]), row["callback"])
	_consumer = _flow.call("combat_presentation_consumer") as Node
	if _consumer != null and not _consumer.is_connected("presentation_cue_ready", _loop_on_combat_cue):
		_consumer.connect("presentation_cue_ready", _loop_on_combat_cue)
	return true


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
	if seed.text != "900626424" and not await _loop_replace_text(seed, "900626424"):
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
	if players.selected != player_index or seed.text != "900626424" or int(regions.value) != 16:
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
	if not _loop_validate_seats_and_table():
		return false
	_loop_last_maintenance_receipt_cursor = _loop_receipts.size()
	_loop_last_maintenance_resolution_cursor = _loop_resolutions.size()
	return true


func _loop_try_purchase(batch: int) -> bool:
	var rail := _screen.find_child("TrackRail", true, false) as Control
	if rail == null:
		return false
	var candidates: Array[Dictionary] = []
	var combat_offers: Array[Dictionary] = []
	for child in rail.get_children():
		var card := child as Control
		if card == null or not card.has_method("payload"):
			continue
		var payload := card.call("payload") as Dictionary
		var definition_id := str(payload.get("card_definition_id", payload.get("definition_id", "")))
		var domain := _loop_domain(definition_id)
		var id := str(payload.get("instance_id", ""))
		var key := "%d:%s" % [batch, id]
		var commodity := str(payload.get("card_kind", "")) == "commodity_card"
		var live := _loop_control_live(card)
		var held_reason := _loop_combat_purchase_held_reason(domain, commodity) if _loop_strategy == "combat" else ""
		if _loop_strategy == "combat":
			combat_offers.append({"source_instance_id": id, "definition_id": definition_id, "domain": domain, "commodity": commodity, "claimable": payload.get("claimable", false), "pointer_live": live, "attempt_count": int(_loop_attempts.get(key, 0)), "policy_held_reason": held_reason})
		if not live or not held_reason.is_empty():
			continue
		if not bool(payload.get("claimable", false)) or int(_loop_attempts.get(key, 0)) >= 2:
			continue
		if _loop_mode == "one_batch" and domain != "facility":
			continue
		var priority := 4 if commodity else 2
		if domain == "facility":
			priority = 0 if definition_id.contains("warehouse") else 1
		if domain == "monster" and int(_loop_roles.get("monster", 0)) == 0:
			priority = 0 if _loop_strategy == "combat" else 2
		if domain == "military" and int(_loop_roles.get("military", 0)) == 0:
			priority = 1 if _loop_strategy == "combat" else 3
		if _loop_strategy == "combat":
			# First accepted purchase in each normal-card domain only. The cards
			# still enter the real discard/draw cycle; a purchase is not a play.
			priority = -20 if domain == "monster" else -10 if domain == "military" else 10 if domain == "facility" else 20
		candidates.append({"control": card, "payload": payload, "definition_id": definition_id, "domain": domain, "commodity": commodity, "key": key, "priority": priority})
	if _loop_strategy == "combat":
		_loop_decisions.append({"batch": batch, "decision": "combat_purchase_alternatives", "visible_rail_models": combat_offers, "accepted_purchase_counts": _loop_combat_purchase_counts(), "current_growth": _loop_growth_summary(), "policy": "monster then military before at most one facility filler; accepted purchase records, not played-role counters, hold further normal purchases"})
	if candidates.is_empty():
		_loop_decisions.append({"batch": batch, "decision": "no_live_claimable_purchase", "reason": "read current visible own-segment offers; no invented acquisition allowance"})
		return false
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["priority"]) < int(b["priority"]))
	var candidate := candidates[0]
	var key := str(candidate["key"])
	var payload := candidate["payload"] as Dictionary
	_loop_attempts[key] = int(_loop_attempts.get(key, 0)) + 1
	var receipt_start := _loop_receipts.size()
	var id := str(payload.get("instance_id", ""))
	var before := _loop_growth_summary()
	# DBG allocates a fresh owned instance for a track purchase. Capture actual
	# destination IDs before input rather than inventing a track-to-DBG ID map.
	var before_snapshot := _screen.get("_v075_snapshot") as Dictionary
	var before_personal := before_snapshot.get("personal_dbg", {}) as Dictionary
	var before_facts := before_personal.get("facts", {}) as Dictionary
	var before_cards := before_facts.get("commodity_inventory" if bool(candidate["commodity"]) else "discard", []) as Array
	var before_ids: Array[String] = []
	for value in before_cards:
		before_ids.append(str((value as Dictionary).get("instance_id", "")))
	payload = payload.duplicate(true)
	payload["_loop_destination_ids_before"] = before_ids
	# Observe the request produced by this normal pointer gesture; never submit it here.
	var actual_request: Dictionary = {}
	var observe_request := func(intent: Dictionary) -> void:
		if str(intent.get("intent_kind", "")) != "track.acquire":
			return
		if str((intent.get("parameters", {}) as Dictionary).get("source_instance_id", "")) != id:
			return
		var actual_id := str(intent.get("intent_id", ""))
		if actual_id.is_empty():
			return
		if not actual_request.is_empty() and str(actual_request.get("intent_id", "")) != actual_id:
			_fail("one normal purchase gesture emitted more than one source-bound intent")
			return
		actual_request["intent_id"] = actual_id
		payload["_loop_expected_purchase_intent_id"] = actual_id
	_screen.connect("application_intent_requested", observe_request)
	var hit := await _loop_click(candidate["control"] as Control, "human_track_purchase_%s" % str(candidate["domain"]), false, "", {}, payload, receipt_start)
	var expected_intent_id := str(actual_request.get("intent_id", ""))
	var accepted := false
	if hit and not expected_intent_id.is_empty():
		accepted = await _loop_wait_purchase_commit(receipt_start, expected_intent_id, payload)
	elif hit and expected_intent_id.is_empty():
		# A card that only selects a purchase may still need its original normal confirm.
		var confirm := _visible_button("CurrentActionConfirmButton")
		if str(_screen.get("_current_action_mode")) == "purchase" and confirm != null:
			await _loop_click(confirm, "normal_purchase_confirm_if_still_pending")
			expected_intent_id = str(actual_request.get("intent_id", ""))
			if not expected_intent_id.is_empty():
				accepted = await _loop_wait_purchase_commit(receipt_start, expected_intent_id, payload)
	elif not expected_intent_id.is_empty():
		_fail("normal purchase emitted an intent without complete normal pointer evidence")
	_screen.disconnect("application_intent_requested", observe_request)
	if not _failures.is_empty():
		return false
	var purchase_evidence := _loop_purchase_commit_evidence(payload, receipt_start)
	accepted = accepted and bool(purchase_evidence.get("verified", false))
	var row := {"batch": batch, "source_instance_id": id, "definition_id": candidate["definition_id"], "domain": candidate["domain"], "resource_acquisition": candidate["commodity"], "cash_price": _public_offer_cash_price(payload), "accepted": accepted, "source_transition_evidence": purchase_evidence, "before": before, "after": _loop_growth_summary(), "actual_receipts": _loop_receipts.slice(receipt_start)}
	_loop_decisions.append(row.duplicate(true))
	if accepted:
		_loop_purchases.append(row)
		if bool(candidate["commodity"]):
			_loop_roles["resource_acquisition"] = int(_loop_roles["resource_acquisition"]) + 1
	else:
		await _loop_cancel_if_visible()
	return true


func _loop_wait_purchase_commit(start: int, expected_intent_id: String, source: Dictionary) -> bool:
	# The same 20-second/global deadline as the original receipt wait.
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	var authority_accepted := false
	while Time.get_ticks_msec() < deadline:
		for index in range(maxi(start, 0), _loop_receipts.size()):
			var receipt := _loop_receipts[index]
			if str(receipt.get("intent_kind", "")) != "track.acquire" or str(receipt.get("intent_id", "")) != expected_intent_id:
				continue
			var schema := str(receipt.get("schema", ""))
			if schema == "V076BufferedApplicationInputV1":
				continue
			if schema == "V076BufferedInputCancellationV1":
				if bool(receipt.get("cancelled", false)):
					return false
				continue
			if not receipt.has("accepted"):
				continue
			if not bool(receipt.get("accepted", false)):
				return false
			authority_accepted = true
		if authority_accepted and bool(_loop_purchase_commit_evidence(source, start).get("verified", false)):
			return true
		if not _failures.is_empty():
			return false
		if _loop_phase() == "failed":
			_fail("production entered failed phase while exact normal purchase request was pending")
			return false
		await process_frame
	# Do not cancel or resubmit an unresolved buffered request to disguise this failure.
	_fail("exact normal purchase receipt/source transition exceeded unchanged bounded receipt budget")
	return false


func _loop_combat_purchase_counts() -> Dictionary:
	var counts := {"monster": 0, "military": 0, "facility": 0, "commodity": 0}
	for row in _loop_purchases:
		if not bool(row.get("accepted", false)):
			continue
		var domain := "commodity" if bool(row.get("resource_acquisition", false)) else str(row.get("domain", ""))
		if counts.has(domain):
			counts[domain] = int(counts[domain]) + 1
	return counts


func _loop_combat_purchase_held_reason(domain: String, commodity: bool) -> String:
	# Commodities enter their existing inventory, not the normal draw deck.
	# Keep their production acquisition rules and limits as before.
	if commodity:
		return ""
	var counts := _loop_combat_purchase_counts()
	if counts.has(domain) and int(counts[domain]) >= 1:
		return "combat_first_purchase_retained_for_real_draw_cycle"
	return ""


func _loop_combat_wanted_monster_families() -> Array[String]:
	var result: Array[String] = []
	for row in _loop_purchases:
		if not bool(row.get("accepted", false)) or str(row.get("domain", "")) != "monster":
			continue
		var definition := LoopRegistry.definition(str(row.get("definition_id", "")))
		var family := str(definition.get("monster_family_id", ""))
		if not family.is_empty() and family not in result:
			result.append(family)
	return result


func _loop_try_wanted_monster_merge() -> void:
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var pairs := facts.get("eligible_merge_pairs", []) as Array
	var wanted_families := _loop_combat_wanted_monster_families()
	var row := {"batch": _loop_batch(), "decision": "combat_maintenance_first_pair_considered", "wanted_monster_families": wanted_families, "eligible_pair_count": pairs.size(), "current_growth": _loop_growth_summary(), "pointer_attempted": false, "accepted": false}
	if pairs.is_empty():
		row["reason"] = "no_public_eligible_merge_pair"
		_loop_decisions.append(row)
		return
	var pair := pairs[0] as Array
	row["first_eligible_pair"] = pair.duplicate()
	var hand := facts.get("hand", []) as Array
	var pair_cards: Array[Dictionary] = []
	for id_variant in pair:
		for card_variant in hand:
			if card_variant is Dictionary and str((card_variant as Dictionary).get("instance_id", "")) == str(id_variant):
				pair_cards.append((card_variant as Dictionary).duplicate(true))
	row["first_pair_owned_cards"] = pair_cards.duplicate(true)
	var wanted := pair.size() == 2 and pair_cards.size() == 2
	if wanted:
		var left := LoopRegistry.definition(str(pair_cards[0].get("definition_id", "")))
		var right := LoopRegistry.definition(str(pair_cards[1].get("definition_id", "")))
		var left_family := str(left.get("monster_family_id", ""))
		wanted = _loop_domain(str(pair_cards[0].get("definition_id", ""))) == "monster" \
			and _loop_domain(str(pair_cards[1].get("definition_id", ""))) == "monster" \
			and not left_family.is_empty() \
			and left_family == str(right.get("monster_family_id", "")) \
			and left_family in wanted_families
	if not wanted:
		row["reason"] = "first_public_pair_is_not_wanted_monster; no_implicit_economy_merge"
		_loop_decisions.append(row)
		return
	# MergeButton's actual production route always selects pairs[0]. Keep that
	# restriction: never issue an intent or choose a different pair in state.
	if not await _loop_set_speed("PauseButton", 0):
		row["reason"] = "normal_pause_before_wanted_merge_not_delivered"
		_loop_decisions.append(row)
		return
	var live_facts := ((_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var live_pairs := live_facts.get("eligible_merge_pairs", []) as Array
	if _loop_phase() != "maintenance" or live_pairs.is_empty() or (live_pairs[0] as Array) != pair:
		row["reason"] = "first_public_pair_changed_before_pointer_merge"
		_loop_decisions.append(row)
		return
	var merge := _visible_button("MergeButton")
	if merge == null:
		row["reason"] = "normal_merge_button_not_visible"
		_loop_decisions.append(row)
		return
	var receipt_start := _loop_receipts.size()
	row["pointer_attempted"] = true
	var delivered := await _loop_click(merge, "normal_wanted_monster_first_pair_merge")
	var accepted: bool = delivered and await _loop_wait_receipt(receipt_start, "merge.normal")
	row["accepted"] = accepted
	row["reason"] = "normal_wanted_monster_merge_accepted" if accepted else "normal_wanted_monster_merge_not_accepted"
	row["actual_receipts"] = _loop_receipts.slice(receipt_start)
	row["growth_after"] = _loop_growth_summary()
	_loop_decisions.append(row)


func _loop_combat_role_coverage() -> Dictionary:
	var modes := {"DEPLOY_NEW": 0, "UPGRADE_EXISTING": 0, "REFRESH_EXISTING": 0, "REPLACE_EXISTING": 0}
	var military_inputs := 0
	for row in _loop_plays:
		if not bool(row.get("accepted", false)):
			continue
		if str(row.get("domain", "")) == "military":
			military_inputs += 1
		elif str(row.get("domain", "")) == "monster":
			var mode := str((row.get("target", {}) as Dictionary).get("monster_card_mode", ""))
			if modes.has(mode):
				modes[mode] = int(modes[mode]) + 1
	var seen_monster_offer := false
	for decision in _loop_decisions:
		if str(decision.get("decision", "")) != "combat_purchase_alternatives":
			continue
		for offer_variant in decision.get("visible_rail_models", []) as Array:
			if str((offer_variant as Dictionary).get("domain", "")) == "monster":
				seen_monster_offer = true
	var missing: Array[String] = []
	if military_inputs == 0:
		missing.append("no_accepted_human_military_input")
	if int(modes["DEPLOY_NEW"]) == 0:
		missing.append("no_accepted_human_monster_deployment")
	if int(modes["UPGRADE_EXISTING"]) == 0:
		missing.append("no_accepted_human_monster_upgrade")
	return {"accepted_purchase_counts": _loop_combat_purchase_counts(), "monster_offer_observed_in_rendered_rail_models": seen_monster_offer, "accepted_human_monster_modes": modes, "accepted_human_military_inputs": military_inputs, "military_input_is_not_damage_or_visual_acceptance": true, "missing_role_milestones": missing, "policy": "first accepted purchase per domain, strict monster/military priority, legal hand consumption, first-pair-only wanted monster merge; economy policy unchanged"}


func _loop_try_play(batch: int) -> bool:
	var general := _visible_button("GeneralHandTabButton")
	if general != null and not general.button_pressed:
		await _loop_click(general, "normal_general_hand")
	var rail := _screen.find_child("HandRail", true, false) as Control
	if rail == null:
		return false
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var legal := snapshot.get("legal_actions", []) as Array
	var candidates: Array[Dictionary] = []
	for child in rail.get_children():
		var card := child as Control
		if card == null or not card.has_method("payload") or not _loop_control_live(card):
			continue
		var payload := card.call("payload") as Dictionary
		var id := str(payload.get("instance_id", ""))
		var domain := _loop_domain(str(payload.get("definition_id", "")))
		var role := str(payload.get("card_type", "")) if domain == "facility" else domain
		if domain not in ["facility", "monster", "military"] or (_loop_mode == "one_batch" and domain != "facility"):
			continue
		var key := "play:%d:%s" % [batch, id]
		if int(_loop_attempts.get(key, 0)) >= 2:
			continue
		var options: Array[Dictionary] = []
		var source := legal
		if domain == "military":
			source = (_screen.get("_combat_projection") as Dictionary).get("military_task_options", []) as Array
		for value in source:
			if value is Dictionary and str((value as Dictionary).get("card_instance_id", "")) == id:
				options.append((value as Dictionary).duplicate(true))
		if options.is_empty():
			if _loop_strategy == "combat" and domain in ["monster", "military"]:
				_loop_decisions.append({"batch": batch, "decision": "combat_hand_card_has_no_public_legal_target", "card_instance_id": id, "definition_id": payload.get("definition_id"), "domain": domain, "current_growth": _loop_growth_summary()})
			continue
		var affordability := (snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary).get(id, {}) as Dictionary
		if affordability.has("accepted") and not bool(affordability.get("accepted")):
			_loop_decisions.append({"batch": batch, "decision": "retain_unaffordable_card", "card_instance_id": id, "definition_id": payload.get("definition_id"), "actual_affordability": affordability})
			continue
		var priority := 5
		if role == "factory" and int(_loop_roles["factory"]) == 0:
			priority = 0
		elif role == "market" and int(_loop_roles["market"]) == 0:
			priority = 1
		elif role == "warehouse" and int(_loop_roles["warehouse"]) == 0:
			priority = 2
		elif domain == "monster" and int(_loop_roles["monster"]) == 0:
			priority = 0 if _loop_strategy == "combat" else 3
		elif domain == "military" and int(_loop_roles["military"]) == 0:
			priority = 1 if _loop_strategy == "combat" else 4
		if role == "market" and not _loop_factory_color.is_empty() and str(payload.get("primary_color", "")) == _loop_factory_color:
			priority = 0
		if _loop_strategy == "combat":
			# Continue consuming legal cards so a full retained hand cannot block
			# real draws. Never substitute empty passes for this normal lifecycle.
			if domain == "monster":
				priority = -20
			elif domain == "military":
				priority = -10
			else:
				var facility_option := _loop_choose_facility(options)
				var mode := str(facility_option.get("facility_action_mode", ""))
				priority = 0 if mode == "UPGRADE_OWN" else 1 if mode == "REPAIR_OWN" else 10
		candidates.append({"control": card, "payload": payload, "domain": domain, "role": role, "key": key, "options": options, "priority": priority})
	if candidates.is_empty():
		return false
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["priority"]) < int(b["priority"]))
	var chosen := candidates[0]
	var payload := chosen["payload"] as Dictionary
	var id := str(payload.get("instance_id", ""))
	var domain := str(chosen["domain"])
	_loop_attempts[str(chosen["key"])] = int(_loop_attempts.get(str(chosen["key"]), 0)) + 1
	var receipt_start := _loop_receipts.size()
	var expected: Dictionary = {}
	if domain == "facility":
		expected = _loop_choose_facility(chosen["options"] as Array[Dictionary])
		if _loop_strategy == "combat":
			_loop_decisions.append({"batch": batch, "decision": "combat_facility_clear_hand_choice", "card_instance_id": id, "definition_id": payload.get("definition_id"), "actual_legal_alternatives": chosen["options"], "chosen": expected.duplicate(true), "current_growth": _loop_growth_summary(), "policy": "legal upgrade then repair before build; build only when needed to consume the current card"})
		await _drag_hand_card(chosen["control"] as Control)
		var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
		if choices != null and choices.is_visible_in_tree():
			var current_options := _loop_card_options(id, "facility")
			var option_index := -1
			for index in range(current_options.size()):
				if _loop_same_target(expected, current_options[index]):
					option_index = index
			var buttons := choices.get_children()
			if option_index < 0 or buttons.size() != current_options.size() or not await _loop_click(buttons[option_index] as Control, "normal_facility_target", true, id, expected):
				await _loop_cancel_if_visible()
				return true
	else:
		# Observe the real STOP receiver: the PASS wrapper never receives its
		# child's GUI signal after the ordinary card_clicked/activated route.
		var selectable := (chosen["control"] as Control).get_node_or_null("CardFace") as Control
		if selectable == null or not await _loop_click(selectable, "normal_%s_card_select" % domain, false):
			return true
		if str(_screen.get("_selected_card_id")) != id or (domain == "military" and str(_screen.get("_current_action_mode")) != "military"):
			_loop_decisions.append({"batch": batch, "decision": "normal_combat_card_click_did_not_retain_matching_selection", "card_instance_id": id, "selected_card_id": _screen.get("_selected_card_id"), "action_mode": _screen.get("_current_action_mode")})
			return true
		expected = await _loop_choose_combat_target(domain)
		if expected.is_empty():
			await _loop_cancel_if_visible()
			return true
	var pending := (_screen.get("_pending_confirm_binding") as Dictionary).duplicate(true)
	var confirm := _visible_button("CurrentActionConfirmButton")
	if not _loop_card_lease(id, expected, true) or confirm == null:
		_loop_decisions.append({"batch": batch, "decision": "cancel_stale_or_unaffordable_target", "card_instance_id": id, "target": expected, "current_pending": pending})
		await _loop_cancel_if_visible()
		return true
	var hit := await _loop_click(confirm, "normal_%s_fixed_confirm" % domain, true, id, expected)
	var kind := "combat.military_mission.select" if domain == "military" else "card.queue"
	var accepted: bool = hit and await _loop_wait_receipt(receipt_start, kind, id if domain != "military" else "")
	var row := {"batch": batch, "domain": domain, "role": chosen["role"], "card_instance_id": id, "definition_id": payload.get("definition_id"), "actual_primary_color": payload.get("primary_color"), "actual_primary_asset_cost": payload.get("primary_asset_cost"), "target": expected, "pending_binding_at_confirm": pending, "accepted": accepted, "actual_receipts": _loop_receipts.slice(receipt_start)}
	_loop_decisions.append(row.duplicate(true))
	if accepted:
		_loop_plays.append(row)
		_loop_roles[str(chosen["role"])] = int(_loop_roles.get(str(chosen["role"]), 0)) + 1
		if str(chosen["role"]) == "factory" and _loop_factory_color.is_empty():
			_loop_factory_color = str(payload.get("primary_color", ""))
	else:
		await _loop_cancel_if_visible()
	return true


func _loop_choose_facility(options: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1000
	var own_regions := {}
	for row in _loop_owned_facilities():
		own_regions[str(row.get("region_id", ""))] = true
	for option in options:
		var mode := str(option.get("facility_action_mode", ""))
		var score := 8 if mode == "BUILD_NEW" else 5 if mode == "UPGRADE_OWN" else 3
		if _loop_strategy == "combat":
			score = 30 if mode == "UPGRADE_OWN" else 20 if mode == "REPAIR_OWN" else 10
		if own_regions.has(str(option.get("target_region_id", ""))):
			score += 3
		if not _loop_factory_color.is_empty() and str(option.get("industry_id", "")) == _loop_factory_color:
			score += 2
		if score > best_score:
			best_score = score
			best = option.duplicate(true)
	return best


func _loop_choose_combat_target(domain: String) -> Dictionary:
	var choices := _screen.find_child("RegionPopupTargetChoices", true, false) as Control
	if choices == null or not choices.is_visible_in_tree():
		return {}
	if (
		_loop_require_multi_combat_lifecycle
		and not _loop_multi_combat_lifecycle.is_empty()
		and not await _loop_record_combat_modal_mask("region_target_open", true)
	):
		return {}
	var best := {}
	var best_score := -1000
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
			var mode := str(metadata.get("monster_card_mode", ""))
			var task := str(metadata.get("task_kind", ""))
			var score := 10 if mode == "DEPLOY_NEW" else 7 if mode == "REFRESH_EXISTING" else 6 if mode == "UPGRADE_EXISTING" else 1
			if domain == "military":
				score = 10 if task == "assault_monster" else 7
			if _loop_region_has_enemy(str(metadata.get("target_region_id", ""))):
				score += 4
			if score > best_score:
				best_score = score
				best = {"menu": menu, "choose": choose, "index": index, "metadata": metadata.duplicate(true)}
	if best.is_empty():
		return {}
	if not await _loop_select_option(best["menu"] as OptionButton, int(best["index"]), "normal_%s_target_menu" % domain):
		return {}
	var menu := best["menu"] as OptionButton
	var current := menu.get_item_metadata(menu.selected) as Dictionary
	if current != (best["metadata"] as Dictionary):
		return {}
	# Military's root input route consumes the release before gui_input.
	if not await _loop_click(best["choose"] as Control, "normal_%s_target_choice" % domain, domain != "military"):
		return {}
	if _loop_require_multi_combat_lifecycle and not _loop_multi_combat_lifecycle.is_empty():
		await _frames(2)
		if not await _loop_record_combat_modal_mask("region_target_close", false):
			return {}
	return current.duplicate(true)


func _loop_card_options(id: String, domain: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for value in (_screen.get("_v075_snapshot") as Dictionary).get("legal_actions", []) as Array:
		if value is Dictionary and str((value as Dictionary).get("card_instance_id", "")) == id and str((value as Dictionary).get("action_domain", "facility")) == domain:
			result.append((value as Dictionary).duplicate(true))
	return result


func _loop_card_lease(id: String, expected: Dictionary, require_binding: bool) -> bool:
	if _loop_phase() != "submission" or str(_screen.get("_selected_card_id")) != id:
		return false
	var found := false
	var personal := (_screen.get("_v075_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary
	var facts := personal.get("facts", {}) as Dictionary
	for value in facts.get("hand", []) as Array:
		if value is Dictionary and str((value as Dictionary).get("instance_id", "")) == id:
			found = true
	if not found:
		return false
	if require_binding:
		return _loop_same_target(expected, _screen.get("_pending_confirm_binding") as Dictionary)
	return true


func _loop_same_target(a: Dictionary, b: Dictionary) -> bool:
	for key in ["card_instance_id", "target_region_id", "target_slot_id", "facility_type", "industry_id", "facility_action_mode", "monster_card_mode", "task_kind", "target_source_instance_id", "target_monster_source_instance_id"]:
		if a.has(key) and a.get(key) != b.get(key):
			return false
	return not a.is_empty()


func _loop_control_live(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_inside_tree() or not control.is_visible_in_tree() or control.is_queued_for_deletion() or control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	if control is Button and (control as Button).disabled:
		return false
	var pointer := _loop_pointer_context(control)
	var rect := pointer.get("control_rect", Rect2()) as Rect2
	var event_rect := pointer.get("event_rect", Rect2()) as Rect2
	var viewport := pointer.get("viewport", null) as Viewport
	if (
		not rect.has_area()
		or not is_instance_valid(viewport)
		or not viewport.get_visible_rect().encloses(rect)
		or not root.get_visible_rect().encloses(event_rect)
	):
		return false
	# Embedded Windows have a separate CanvasItem global space. Their Control
	# ancestor rects cannot be compared with the root CanvasItem clip chain.
	# Pointer readiness below still requires the embedded viewport to report the
	# exact hovered Control, so covered or unreachable buttons remain rejected.
	if bool(pointer.get("embedded_window", false)):
		return true
	var ancestor := control.get_parent()
	while ancestor != null:
		if ancestor is Control and (ancestor as Control).clip_contents and not (ancestor as Control).get_global_rect().encloses(rect):
			return false
		ancestor = ancestor.get_parent()
	return true


func _loop_pointer_context(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {}
	var viewport := control.get_viewport()
	var control_rect := control.get_global_rect()
	var event_rect := control_rect
	var owning_window := viewport as Window
	var embedded := (
		is_instance_valid(owning_window)
		and owning_window != root
		and owning_window.is_embedded()
	)
	if embedded:
		# Input.parse_input_event is routed through the root viewport, while an
		# embedded Window reports Control globals in its own client coordinates.
		event_rect.position += Vector2(owning_window.position)
	return {
		"viewport": viewport,
		"owning_window": owning_window,
		"embedded_window": embedded,
		"control_rect": control_rect,
		"event_rect": event_rect,
	}


func _loop_wait_pointer_ready(control: Control, timeout_msec: int) -> bool:
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + timeout_msec)
	while Time.get_ticks_msec() < deadline:
		if not is_instance_valid(control) or not _loop_control_live(control):
			return false
		var pointer := _loop_pointer_context(control)
		var event_rect := pointer.get("event_rect", Rect2()) as Rect2
		var viewport := pointer.get("viewport", null) as Viewport
		_push_mouse_motion(event_rect.get_center(), Vector2.ZERO)
		await process_frame
		var hovered := viewport.gui_get_hovered_control() if is_instance_valid(viewport) else null
		if is_instance_valid(hovered) and (hovered == control or control.is_ancestor_of(hovered)):
			return true
	return false


func _loop_click(control: Control, purpose: String, require_pressed: bool = true, card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {}, purchase_receipt_start: int = -1) -> bool:
	if not is_instance_valid(control) or not _loop_control_live(control):
		if purpose == "normal_PauseButton" and _loop_first_pause_dispatch_scope:
			_input_trace.append({"purpose": purpose, "path": str(control.get_path()) if is_instance_valid(control) and control.is_inside_tree() else "", "route": "normal_Input.parse_input_event", "mouse_down": 0, "mouse_up": 0, "button_down": 0, "button_up": 0, "pressed": 0, "mouse_release_dispatched": false, "down_dispatch_started": false, "ok": false, "failure_stage": "initial_control_not_live", "pause_ready_before_down": _loop_pause_ready_state(control), "wall_msec": Time.get_ticks_msec() - _started_msec})
		return false
	var observed := {"down": 0, "up": 0, "pressed": 0, "button_down": 0, "button_up": 0, "gui_states": []}
	var on_gui := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var key := "down" if (event as InputEventMouseButton).pressed else "up"
			observed[key] = int(observed[key]) + 1
			(observed["gui_states"] as Array).append({"event": key, "phase": _loop_phase(), "disabled": (control as Button).disabled if control is Button else false, "button_held": (control as Button).is_pressed() if control is Button else false})
	var on_pressed := func() -> void: observed["pressed"] = int(observed["pressed"]) + 1
	var on_button_down := func() -> void: observed["button_down"] = int(observed["button_down"]) + 1
	var on_button_up := func() -> void: observed["button_up"] = int(observed["button_up"]) + 1
	control.gui_input.connect(on_gui)
	if control is Button:
		(control as Button).pressed.connect(on_pressed)
		(control as Button).button_down.connect(on_button_down)
		(control as Button).button_up.connect(on_button_up)
	var path := str(control.get_path())
	var pause_before := _loop_pause_ready_state(control) if purpose == "normal_PauseButton" and _loop_first_pause_dispatch_scope else {}
	var pointer := _loop_pointer_context(control)
	var event_rect := pointer.get("event_rect", Rect2()) as Rect2
	var viewport := pointer.get("viewport", null) as Viewport
	var position := event_rect.get_center()
	_push_mouse_motion(position, Vector2.ZERO)
	await process_frame
	var hovered := viewport.gui_get_hovered_control() if is_instance_valid(viewport) else null
	var hovered_before_down_path := str(hovered.get_path()) if is_instance_valid(hovered) and hovered.is_inside_tree() else ""
	var hovered_before_down_class := hovered.get_class() if is_instance_valid(hovered) else ""
	var pause_after := _loop_pause_ready_state(control) if purpose == "normal_PauseButton" and _loop_first_pause_dispatch_scope else {}
	var ready := is_instance_valid(control) and _loop_control_live(control) and is_instance_valid(hovered) and (hovered == control or control.is_ancestor_of(hovered))
	if not card_id.is_empty():
		ready = ready and _loop_card_lease(card_id, target, purpose.contains("fixed_confirm"))
	if purpose == "normal_PauseButton" and _loop_first_pause_dispatch_scope:
		ready = ready and _loop_first_pause_dispatch_live(control)
	var release_ready := false
	var option_popup_after_down := false
	var option_popup_after_up := false
	var release_dispatched := false
	var down_dispatch_started := false
	if ready:
		down_dispatch_started = true
		_push_mouse_button(position, true)
		await process_frame
		if is_instance_valid(control) and control is OptionButton:
			option_popup_after_down = (control as OptionButton).get_popup().visible
		hovered = viewport.gui_get_hovered_control() if is_instance_valid(viewport) else null
		release_ready = is_instance_valid(control) and _loop_control_live(control) and event_rect.has_point(position) and (option_popup_after_down or (is_instance_valid(hovered) and (hovered == control or control.is_ancestor_of(hovered))))
		if not card_id.is_empty():
			release_ready = release_ready and _loop_card_lease(card_id, target, purpose.contains("fixed_confirm"))
		if purpose == "normal_PauseButton" and _loop_first_pause_dispatch_scope:
			release_ready = release_ready and _loop_first_pause_dispatch_live(control)
		if not release_ready:
			position = Vector2(-32, -32)
			_push_mouse_motion(position, Vector2.ZERO)
		_push_mouse_button(position, false)
		release_dispatched = true
		await _frames(2)
		if is_instance_valid(control) and control is OptionButton:
			option_popup_after_up = (control as OptionButton).get_popup().visible
	if is_instance_valid(control):
		if control.gui_input.is_connected(on_gui):
			control.gui_input.disconnect(on_gui)
		if control is Button and (control as Button).pressed.is_connected(on_pressed):
			(control as Button).pressed.disconnect(on_pressed)
		if control is Button:
			(control as Button).button_down.disconnect(on_button_down)
			(control as Button).button_up.disconnect(on_button_up)
	var root_routed_release := false
	if purpose == "normal_military_target_choice" and release_ready and int(observed["down"]) == 1 and int(observed["up"]) == 0:
		root_routed_release = str(_screen.get("_current_action_mode")) == "military" and not (_screen.get("_pending_confirm_binding") as Dictionary).is_empty()
	# OptionButton opens a real PopupMenu on the press. Its popup can receive
	# the release; ordinary Button and card gestures still require gui_input up.
	var option_popup_routed_release := is_instance_valid(control) and control is OptionButton and option_popup_after_down and option_popup_after_up and int(observed["pressed"]) == 1 and int(observed["up"]) == 0
	var ok := release_ready and int(observed["down"]) == 1 and (int(observed["up"]) == 1 or root_routed_release or option_popup_routed_release) and (not require_pressed or int(observed["pressed"]) == 1)
	var retired_purchase_verified := false
	var retired_purchase_source_bound_gesture := false
	var purchase_evidence: Dictionary = {}
	if purpose.begins_with("human_track_purchase_") and ready and release_dispatched and int(observed["down"]) == 1 and not is_instance_valid(control) and not purchase_source.is_empty() and purchase_receipt_start >= 0:
		purchase_evidence = _loop_purchase_commit_evidence(purchase_source, purchase_receipt_start)
		retired_purchase_verified = bool(purchase_evidence.get("verified", false))
		# This is pointer/source evidence only; final authority/source proof is still awaited.
		retired_purchase_source_bound_gesture = not str(purchase_source.get("_loop_expected_purchase_intent_id", "")).is_empty()
		ok = retired_purchase_verified or retired_purchase_source_bound_gesture
	_input_trace.append({"purpose": purpose, "path": path, "route": "normal_Input.parse_input_event", "embedded_window_offset_applied": bool(pointer.get("embedded_window", false)), "control_rect": _json_safe(pointer.get("control_rect", Rect2())), "event_rect": _json_safe(event_rect), "mouse_down": observed["down"], "mouse_up": observed["up"], "mouse_release_dispatched": release_dispatched, "down_dispatch_started": down_dispatch_started, "hovered_before_down_path": hovered_before_down_path, "hovered_before_down_class": hovered_before_down_class, "first_pause_dispatch_lease": _json_safe(_loop_first_pause_guard), "pause_ready_before_motion": pause_before, "pause_ready_before_down": pause_after, "pressed": observed["pressed"], "button_down": observed["button_down"], "button_up": observed["button_up"], "gui_states": observed["gui_states"], "retired_purchase_verified": retired_purchase_verified, "retired_purchase_source_bound_gesture": retired_purchase_source_bound_gesture, "purchase_source_transition_evidence": purchase_evidence, "production_root_routed_release": root_routed_release, "option_popup_visible_after_down": option_popup_after_down, "option_popup_visible_after_up": option_popup_after_up, "option_popup_routed_release": option_popup_routed_release, "live_hover_and_lease_before_down": ready, "live_hover_and_lease_before_up": release_ready, "ok": ok, "wall_msec": Time.get_ticks_msec() - _started_msec})
	return ok


func _loop_purchase_commit_evidence(source: Dictionary, receipt_start: int) -> Dictionary:
	var expected_id := str(source.get("instance_id", ""))
	var expected_definition := str(source.get("card_definition_id", source.get("definition_id", "")))
	var expected_slot := int(source.get("local_slot_index", -1))
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var track := snapshot.get("unified_track", {}) as Dictionary
	var private_track := track.get("viewer_private_facts", {}) as Dictionary
	var slot_empty := expected_slot >= 0
	var source_absent := true
	for value in private_track.get("own_segment_items", []) as Array:
		var item := value as Dictionary
		if str(item.get("instance_id", "")) == expected_id:
			source_absent = false
		if int(item.get("local_slot_index", -2)) == expected_slot:
			slot_empty = false
	var personal := snapshot.get("personal_dbg", {}) as Dictionary
	var facts := personal.get("facts", {}) as Dictionary
	var commodity := str(source.get("card_kind", "")) == "commodity_card"
	var destination := "commodity_inventory" if commodity else "personal_discard"
	var cards := facts.get("commodity_inventory" if commodity else "discard", []) as Array
	var before_ids := source.get("_loop_destination_ids_before", []) as Array
	var new_matching_ids: Array[String] = []
	var new_destination_count := 0
	for value in cards:
		var card := value as Dictionary
		var actual_id := str(card.get("instance_id", ""))
		if not actual_id.is_empty() and not before_ids.has(actual_id):
			new_destination_count += 1
			if str(card.get("definition_id", card.get("card_definition_id", ""))) == expected_definition:
				new_matching_ids.append(actual_id)
	var destination_identity_matches := new_destination_count == 1 and new_matching_ids.size() == 1 and cards.size() == before_ids.size() + 1
	var receipt: Dictionary = {}
	var expected_intent_id := str(source.get("_loop_expected_purchase_intent_id", ""))
	for index in range(maxi(receipt_start, 0), _loop_receipts.size()):
		var candidate := _loop_receipts[index]
		if not expected_intent_id.is_empty() and str(candidate.get("intent_id", "")) != expected_intent_id:
			continue
		if bool(candidate.get("accepted", false)) and str(candidate.get("intent_kind", "")) == "track.acquire" and str(candidate.get("destination_zone", "")) == destination:
			receipt = candidate.duplicate(true)
			break
	var revision_after := int((track.get("public_facts", {}) as Dictionary).get("track_revision", -1))
	var revision_advanced := revision_after > int(source.get("track_revision", -1))
	var verified := not expected_id.is_empty() and not expected_definition.is_empty() and bool(source.get("claimable", false)) and not receipt.is_empty() and source_absent and slot_empty and destination_identity_matches and revision_advanced
	return {"verified": verified, "expected_source_instance_id": expected_id, "expected_definition_id": expected_definition, "expected_local_slot_index": expected_slot, "source_absent": source_absent, "source_slot_empty": slot_empty, "destination_zone": destination, "destination_new_identity_matches": destination_identity_matches, "actual_new_destination_instance_ids": new_matching_ids, "destination_ids_before": before_ids, "new_destination_count": new_destination_count, "track_revision_before": source.get("track_revision"), "track_revision_after": revision_after, "track_revision_advanced": revision_advanced, "actual_accepted_receipt": receipt, "receipt_identity_fields_were_not_invented": true}


func _loop_select_option(option: OptionButton, index: int, purpose: String) -> bool:
	if not is_instance_valid(option) or index < 0 or index >= option.item_count:
		_fail("%s has no live OptionButton or requested item %d" % [purpose, index])
		return false
	if option.selected == index:
		return true
	if not await _loop_click(option, purpose):
		_fail("%s did not open its popup through a normal pointer press" % purpose)
		return false
	await _frames(2)
	if not is_instance_valid(option) or not option.get_popup().visible:
		_fail("%s popup was absent before normal keyboard selection" % purpose)
		return false
	await _normal_popup_select_index(option.get_popup(), index)
	await _frames(2)
	if not is_instance_valid(option) or option.selected != index:
		_fail("%s normal popup keyboard selection did not retain item %d" % [purpose, index])
		return false
	return true


func _loop_replace_text(edit: LineEdit, value: String) -> bool:
	if edit == null or not await _loop_click(edit, "normal_setup_text_focus", false):
		_fail("normal setup text input did not receive a live pointer focus")
		return false
	var select := InputEventKey.new()
	select.keycode = KEY_A
	select.ctrl_pressed = true
	select.pressed = true
	Input.parse_input_event(select)
	select = select.duplicate() as InputEventKey
	select.pressed = false
	Input.parse_input_event(select)
	await process_frame
	for character in value:
		var press := InputEventKey.new()
		press.unicode = character.unicode_at(0)
		press.pressed = true
		Input.parse_input_event(press)
		press = press.duplicate() as InputEventKey
		press.pressed = false
		Input.parse_input_event(press)
		await process_frame
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	Input.parse_input_event(enter)
	enter = enter.duplicate() as InputEventKey
	enter.pressed = false
	Input.parse_input_event(enter)
	await _frames(2)
	if not is_instance_valid(edit) or edit.text != value:
		_fail("normal setup text keyboard edit did not retain requested value %s" % value)
		return false
	return true


func _loop_first_pause_dispatch_live(control: Control) -> bool:
	if _loop_first_pause_guard.is_empty() or Time.get_ticks_msec() >= int(_loop_first_pause_guard.get("deadline", 0)):
		return false
	if not is_instance_valid(control) or not _loop_control_live(control) or _loop_pause_context() != _loop_first_pause_guard.get("context", {}):
		return false
	var rect: Rect2 = _loop_first_pause_guard.get("rect", Rect2())
	if control.get_instance_id() != int(_loop_first_pause_guard.get("button_id", 0)) or not control.get_global_rect().is_equal_approx(rect):
		return false
	var state := _loop_pause_ready_state(control)
	return bool(state.get("loading_complete", false)) and not bool(state.get("coach_visible", true)) and bool(state.get("hover_matches", false)) and Time.get_ticks_msec() < int(_loop_first_pause_guard["deadline"])


func _loop_pause_context() -> Dictionary:
	var snapshot: Dictionary = _screen.get("_v075_snapshot") as Dictionary if is_instance_valid(_screen) else {}
	return {"main_instance_id": _application.get_instance_id() if is_instance_valid(_application) else 0, "match_id": str(snapshot.get("match_id", "")), "phase": _loop_phase(), "batch": _loop_batch()}


func _loop_pause_ready_state(button: Control) -> Dictionary:
	var valid := is_instance_valid(button)
	var overlay := _application.get_node_or_null("V075NewGameLoadingOverlay") as Control if is_instance_valid(_application) else null
	var loading: Dictionary = overlay.call("debug_snapshot") as Dictionary if is_instance_valid(overlay) and overlay.has_method("debug_snapshot") else {}
	var loading_complete := is_instance_valid(overlay) and not loading.is_empty() and str(loading.get("stage_id", "")) == "first_playable" and bool(loading.get("receipt_accepted", false)) and not bool(loading.get("active", true)) and not overlay.visible and not overlay.is_visible_in_tree() and overlay.has_method("is_loading") and not bool(overlay.call("is_loading"))
	var coach := _screen.find_child("CoachRoot", true, false) as Control if is_instance_valid(_screen) else null
	var hover := root.gui_get_hovered_control()
	var rect := button.get_global_rect() if valid else Rect2()
	var clips: Array[Dictionary] = []
	var ancestor := button.get_parent() if valid else null
	while ancestor != null:
		if ancestor is Control and (ancestor as Control).clip_contents:
			clips.append({"path": str(ancestor.get_path()), "encloses": (ancestor as Control).get_global_rect().encloses(rect)})
		ancestor = ancestor.get_parent()
	return {"context": _loop_pause_context(), "instance_valid": valid, "button_path": str(button.get_path()) if valid and button.is_inside_tree() else "", "button_instance_id": button.get_instance_id() if valid else 0, "inside_tree": valid and button.is_inside_tree(), "visible": valid and button.visible, "visible_in_tree": valid and button.is_visible_in_tree(), "queued_for_deletion": valid and button.is_queued_for_deletion(), "mouse_filter": button.mouse_filter if valid else -1, "disabled": (button as Button).disabled if valid and button is Button else false, "rect_has_area": rect.has_area(), "viewport_encloses_rect": root.get_visible_rect().encloses(rect), "clip_ancestors": clips, "live": valid and _loop_control_live(button), "rect": _json_safe(rect), "global_center": _json_safe(rect.get_center()), "canvas_center": _json_safe(button.get_global_transform_with_canvas() * (button.size * 0.5)) if valid else {}, "canvas_transform": str(button.get_global_transform_with_canvas()) if valid else "", "viewport_rect": _json_safe(root.get_visible_rect()), "viewport_mouse": _json_safe(root.get_mouse_position()), "hover_path": str(hover.get_path()) if is_instance_valid(hover) else "", "hover_matches": valid and is_instance_valid(hover) and (hover == button or button.is_ancestor_of(hover)), "coach_visible": is_instance_valid(coach) and coach.is_visible_in_tree(), "loading_present": is_instance_valid(overlay), "loading": loading, "loading_complete": loading_complete}


func _loop_pause_failure(reason: String, state: Dictionary = {}) -> bool:
	_loop_pause_failure_reason = reason
	_input_trace.append({"purpose": "first_pause_failure", "reason": reason, "state": state, "wall_msec": Time.get_ticks_msec() - _started_msec})
	return false


func _loop_wait_first_pause_ready(deadline: int, context: Dictionary) -> Button:
	var previous_id := 0
	var previous_rect := Rect2()
	var stable_frames := 0
	var last_probe := -1000
	var state: Dictionary = {}
	while Time.get_ticks_msec() < deadline:
		var button := _visible_button("PauseButton")
		state = _loop_pause_ready_state(button)
		if state.get("context", {}) != context:
			_loop_pause_failure("readiness_context_changed", state)
			return null
		if str((state.get("loading", {}) as Dictionary).get("stage_id", "")) == "failed":
			_loop_pause_failure("new_game_loading_failed", state)
			return null
		var live := bool(state.get("live", false))
		var rect := button.get_global_rect() if live else Rect2()
		var same := live and button.get_instance_id() == previous_id and rect.is_equal_approx(previous_rect)
		var ready := live and bool(state.get("loading_complete", false)) and not bool(state.get("coach_visible", true)) and bool(state.get("hover_matches", false))
		stable_frames = stable_frames + 1 if same and ready else 0
		var now := Time.get_ticks_msec()
		if now - last_probe >= 250 or stable_frames >= 2:
			_input_trace.append({"purpose": "first_pause_readiness_probe", "stable_frames": stable_frames, "deadline_msec": deadline - _started_msec, "state": state, "wall_msec": now - _started_msec})
			last_probe = now
		if stable_frames >= 2 and Time.get_ticks_msec() < deadline:
			return button
		if live:
			previous_id = button.get_instance_id()
			previous_rect = rect
			_push_mouse_motion(rect.get_center(), Vector2.ZERO)
		else:
			previous_id = 0
			previous_rect = Rect2()
		await process_frame
	_loop_pause_failure("readiness_deadline_expired", state)
	return null


func _loop_pause_results_since(start: int) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for index in range(start, _loop_receipts.size()):
		var receipt := _loop_receipts[index]
		if str(receipt.get("intent_kind", "")) == "ui.pacing.set":
			results.append(receipt.duplicate(true))
	return results


func _loop_set_first_pause(multiplier: int) -> bool:
	# This one budget includes readiness, zero-dispatch retries and pacing observation.
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	var context := _loop_pause_context()
	var pace := _screen.get("_pacing_state") as Dictionary
	if int(pace.get("effective_multiplier", -1)) == multiplier and Time.get_ticks_msec() < deadline:
		_input_trace.append({"purpose": "first_pause_already_applied", "readiness_path_covered": false, "context": context, "wall_msec": Time.get_ticks_msec() - _started_msec})
		_loop_first_pause_pending = false
		return true
	for attempt in range(12):
		if Time.get_ticks_msec() >= deadline:
			break
		var button := await _loop_wait_first_pause_ready(deadline, context)
		if button == null:
			return false
		var trace_start := _input_trace.size()
		var receipt_start := _loop_receipts.size()
		_loop_first_pause_guard = {"deadline": deadline, "context": context.duplicate(true), "button_id": button.get_instance_id(), "rect": button.get_global_rect()}
		_loop_first_pause_dispatch_scope = true
		var delivered := await _loop_click(button, "normal_PauseButton")
		_loop_first_pause_dispatch_scope = false
		_loop_first_pause_guard = {}
		if delivered:
			while Time.get_ticks_msec() < deadline:
				if _loop_pause_context() != context:
					return _loop_pause_failure("delivered_context_changed", _loop_pause_ready_state(button))
				pace = _screen.get("_pacing_state") as Dictionary
				if int(pace.get("effective_multiplier", -1)) == multiplier:
					_input_trace.append({"purpose": "first_pause_pacing_applied", "attempt": attempt + 1, "pacing_results": _loop_pause_results_since(receipt_start), "deadline_msec": deadline - _started_msec, "wall_msec": Time.get_ticks_msec() - _started_msec})
					_loop_first_pause_pending = false
					return true
				await process_frame
			return _loop_pause_failure("delivered_pacing_state_deadline_expired", _loop_pause_ready_state(button))
		var results := _loop_pause_results_since(receipt_start)
		var trace: Dictionary = _input_trace.back() as Dictionary if _input_trace.size() > trace_start else {}
		var zero_dispatch := not trace.is_empty() and str(trace.get("purpose", "")) == "normal_PauseButton" and trace.has("down_dispatch_started") and not bool(trace["down_dispatch_started"]) and int(trace.get("mouse_down", -1)) == 0 and int(trace.get("mouse_up", -1)) == 0 and int(trace.get("button_down", -1)) == 0 and int(trace.get("button_up", -1)) == 0 and int(trace.get("pressed", -1)) == 0 and trace.has("mouse_release_dispatched") and not bool(trace["mouse_release_dispatched"])
		var retry := zero_dispatch and results.is_empty() and _loop_pause_context() == context and Time.get_ticks_msec() < deadline
		_input_trace.append({"purpose": "first_pause_zero_dispatch_retry_decision", "attempt": attempt + 1, "zero_dispatch_proven": zero_dispatch, "pacing_results": results, "retry_permitted": retry, "context": _loop_pause_context(), "deadline_msec": deadline - _started_msec, "wall_msec": Time.get_ticks_msec() - _started_msec})
		if not retry:
			return _loop_pause_failure("gesture_not_accepted_no_replay", _loop_pause_ready_state(button))
		await process_frame
	return _loop_pause_failure("zero_dispatch_retry_budget_exhausted", _loop_pause_ready_state(_visible_button("PauseButton")))


func _loop_set_speed(name: String, multiplier: int) -> bool:
	if name == "PauseButton" and multiplier == 0 and _loop_first_pause_pending:
		return await _loop_set_first_pause(multiplier)
	var pace := _screen.get("_pacing_state") as Dictionary
	if int(pace.get("effective_multiplier", -1)) == multiplier:
		return true
	var button := _visible_button(name)
	if button == null or not await _loop_click(button, "normal_%s" % name):
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	while Time.get_ticks_msec() < deadline:
		pace = _screen.get("_pacing_state") as Dictionary
		if int(pace.get("effective_multiplier", -1)) == multiplier:
			return true
		await process_frame
	return false


func _loop_wait_receipt(start: int, kind: String, id: String = "") -> bool:
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 20000)
	while Time.get_ticks_msec() < deadline:
		for index in range(start, _loop_receipts.size()):
			var receipt := _loop_receipts[index]
			if str(receipt.get("intent_kind", "")) != kind:
				continue
			# Transport pending is neither an authority acceptance nor a rejection.
			var schema := str(receipt.get("schema", ""))
			if schema == "V076BufferedApplicationInputV1":
				continue
			if schema == "V076BufferedInputCancellationV1":
				if bool(receipt.get("cancelled", false)):
					return false
				continue
			if not receipt.has("accepted"):
				continue
			if not bool(receipt.get("accepted", false)):
				return false
			if id.is_empty() or str((receipt.get("binding", {}) as Dictionary).get("card_instance_id", "")) == id:
				return true
		await process_frame
	return false


func _loop_wait_batch_resolved(batch: int) -> bool:
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	while Time.get_ticks_msec() < deadline:
		var phase := _loop_phase()
		if phase == "resolving":
			_loop_save_public_action_input(batch)
		if phase in ["maintenance", "settled"] or _loop_batch() > batch:
			return true
		if phase == "failed":
			_fail("production resolution entered failed phase")
			return false
		await process_frame
	_fail("normal resolution exceeded bounded phase budget")
	return false


func _loop_wait_for_submission() -> bool:
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + _loop_phase_budget_ms)
	while Time.get_ticks_msec() < deadline:
		var phase := _loop_phase()
		if phase in ["submission", "settled"]:
			return true
		if phase == "maintenance":
			if _loop_strategy == "combat":
				await _loop_try_wanted_monster_merge()
				if not _failures.is_empty():
					return false
			var finish := _visible_button("FinishMaintenanceButton")
			if finish != null:
				var receipt_start := _loop_receipts.size()
				var resolution_end := _loop_resolutions.size()
				var ai_evidence := _loop_ai_action_evidence(
					_loop_last_maintenance_receipt_cursor,
					receipt_start,
					_loop_last_maintenance_resolution_cursor,
					resolution_end
				)
				var finish_trace_start := _input_trace.size()
				var clicked := await _loop_click(finish, "normal_maintenance_finish")
				if not clicked and _loop_phase() == "maintenance":
					if _loop_publication_blocks_untriggered_finish(finish, finish_trace_start, receipt_start):
						await process_frame
						continue # No Finish input exists; wait in the original phase budget.
					var last_click := _input_trace.back() as Dictionary
					var accepted_already := false
					var finish_receipt_present := false
					for index in range(receipt_start, _loop_receipts.size()):
						var receipt := _loop_receipts[index] as Dictionary
						if str(receipt.get("intent_kind", "")) == "maintenance.finish":
							finish_receipt_present = true
							if bool(receipt.get("accepted", false)):
								accepted_already = true
					if int(last_click.get("pressed", -1)) == 0 and not accepted_already and not finish_receipt_present:
						await process_frame
						if _loop_publication_blocks_untriggered_finish(finish, finish_trace_start, receipt_start):
							await process_frame
							continue
						var retry := _visible_button("FinishMaintenanceButton")
						if retry != null and _loop_phase() == "maintenance":
							var retry_trace_start := _input_trace.size()
							await _loop_click(retry, "normal_maintenance_finish_retry")
							if _loop_publication_blocks_untriggered_finish(retry, retry_trace_start, receipt_start):
								await process_frame
								continue
							if int((_input_trace.back() as Dictionary).get("pressed", -1)) == 0:
								_fail("native maintenance Finish pointer did not activate after bounded retry")
								return false
				if not await _loop_wait_receipt(receipt_start, "maintenance.finish"):
					_fail("visible maintenance Finish was not accepted")
					return false
				var finish_receipt := _loop_first_accepted_receipt_since(receipt_start, "maintenance.finish")
				var cycle := {
					"index": _loop_maintenance_cycles.size() + 1,
					"batch": _loop_batch(),
					"finish_receipt": finish_receipt,
					"normal_input_trace": _input_trace.slice(finish_trace_start),
					"ai_action_evidence": ai_evidence,
					"ai_action_evidence_count": ai_evidence.size(),
					"receipt_range": [_loop_last_maintenance_receipt_cursor, receipt_start],
					"public_resolution_range": [_loop_last_maintenance_resolution_cursor, resolution_end],
					"wall_msec": Time.get_ticks_msec() - _started_msec,
				}
				_loop_maintenance_cycles.append(cycle)
				_loop_last_maintenance_receipt_cursor = _loop_receipts.size()
				_loop_last_maintenance_resolution_cursor = _loop_resolutions.size()
				if _loop_maintenance_cycles.size() <= _loop_min_maintenance and ai_evidence.is_empty():
					_fail("maintenance %d has no privacy-preserving public AI action evidence" % _loop_maintenance_cycles.size())
					return false
		if phase == "failed":
			return false
		await process_frame
	_fail("next natural submission exceeded bounded phase budget")
	return false


func _loop_publication_blocks_untriggered_finish(control: Button, trace_start: int, receipt_start: int) -> bool:
	# A disabled publication gate can cancel a gesture before any input. It
	# creates no Finish receipt. This is a wait, never accepted/rejected input.
	if _loop_phase() != "maintenance" or not is_instance_valid(control) or not control.disabled:
		return false
	if not is_instance_valid(_flow) or not _flow.has_method("projection_publication_snapshot"):
		return false
	var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
	if not str(publication.get("fault_reason", "")).is_empty():
		return false
	# The Screen may need its next process edge to release a just-drained gate.
	var screen_gate_pending: bool = is_instance_valid(_screen) and bool(_screen.get("_v076_publication_controls_pending"))
	if not bool(publication.get("pending", false)) and not screen_gate_pending:
		return false
	for index in range(receipt_start, _loop_receipts.size()):
		if str((_loop_receipts[index] as Dictionary).get("intent_kind", "")) == "maintenance.finish":
			return false # Preserve the original result; never retry a rejection.
	for index in range(trace_start, _input_trace.size()):
		var row: Dictionary = _input_trace[index]
		if str(row.get("purpose", "")) not in ["normal_maintenance_finish", "normal_maintenance_finish_retry"]:
			return false
		for key in ["pressed", "mouse_down", "mouse_up", "button_down", "button_up"]:
			if int(row.get(key, -1)) != 0:
				return false
	# No trace rows means the unchanged _loop_click returned at its initial
	# live/disabled guard before emitting pointer input. Do not fabricate a row.
	return true


func _loop_first_accepted_receipt_since(start: int, kind: String) -> Dictionary:
	for index in range(start, _loop_receipts.size()):
		var receipt := _loop_receipts[index] as Dictionary
		if str(receipt.get("intent_kind", "")) == kind and bool(receipt.get("accepted", false)):
			return receipt.duplicate(true)
	return {}


func _loop_action_actor_id(row: Dictionary) -> String:
	for key in ["actor_id", "owner_player_id", "player_id", "source_player_id"]:
		var value := str(row.get(key, "")).strip_edges()
		if not value.is_empty():
			return value
	for nested_key in ["binding", "payload", "parameters", "result"]:
		var nested_variant: Variant = row.get(nested_key)
		if nested_variant is Dictionary:
			var nested := nested_variant as Dictionary
			for key in ["actor_id", "owner_player_id", "player_id", "source_player_id"]:
				var value := str(nested.get(key, "")).strip_edges()
				if not value.is_empty():
					return value
	return ""


func _loop_ai_action_evidence(
	receipt_start: int,
	receipt_end: int,
	resolution_start: int,
	resolution_end: int
) -> Array[Dictionary]:
	var evidence: Array[Dictionary] = []
	var local_id := str(_runtime.call("local_player_id")) if is_instance_valid(_runtime) else ""
	for index in range(maxi(0, receipt_start), mini(receipt_end, _loop_receipts.size())):
		var receipt := _loop_receipts[index] as Dictionary
		var actor_id := _loop_action_actor_id(receipt)
		var intent_kind := str(receipt.get("intent_kind", ""))
		if actor_id.is_empty() or actor_id == local_id:
			continue
		if receipt.has("accepted") and not bool(receipt.get("accepted", false)):
			continue
		if intent_kind in ["new_game.start", "maintenance.finish"] or intent_kind.begins_with("ui."):
			continue
		evidence.append({"channel": "application_receipt", "actor_id": actor_id, "intent_kind": intent_kind, "receipt": receipt.duplicate(true)})
	for index in range(maxi(0, resolution_start), mini(resolution_end, _loop_resolutions.size())):
		var resolution := _loop_resolutions[index] as Dictionary
		var actor_id := _loop_action_actor_id(resolution)
		if actor_id.is_empty() or actor_id == local_id:
			continue
		evidence.append({"channel": "public_resolution", "actor_id": actor_id, "receipt": resolution.duplicate(true)})
	# Current public facility resolutions are intentionally anonymous. Prove the
	# AI batch without inventing an actor mapping: every public AI seat locked,
	# and the batch emitted more anonymous resolutions than accepted local plays.
	var snapshot := _screen.get("_v075_snapshot") as Dictionary if is_instance_valid(_screen) else {}
	var ai_roster: Array[Dictionary] = []
	var locked_ai_count := 0
	for roster_variant in snapshot.get("roster", []) as Array:
		if not roster_variant is Dictionary:
			continue
		var roster_row := roster_variant as Dictionary
		if not bool(roster_row.get("is_ai", false)):
			continue
		ai_roster.append(roster_row.duplicate(true))
		if str(roster_row.get("submission_lock_public_state", "")) == "locked":
			locked_ai_count += 1
	var local_accepted_play_count := 0
	for play in _loop_plays:
		if int(play.get("batch", -1)) == _loop_completed_batches and bool(play.get("accepted", false)):
			local_accepted_play_count += 1
	var anonymous_public_resolutions: Array[Dictionary] = []
	for index in range(maxi(0, resolution_start), mini(resolution_end, _loop_resolutions.size())):
		var resolution := _loop_resolutions[index] as Dictionary
		if _loop_action_actor_id(resolution).is_empty():
			anonymous_public_resolutions.append(resolution.duplicate(true))
	var inferred_nonlocal_action_count := maxi(0, anonymous_public_resolutions.size() - local_accepted_play_count)
	if ai_roster.size() == _loop_players - 1 and locked_ai_count == ai_roster.size() and inferred_nonlocal_action_count > 0:
		evidence.append({
			"channel": "privacy_preserving_public_batch_inference",
			"completed_batch": _loop_completed_batches,
			"ai_roster": ai_roster,
			"locked_ai_count": locked_ai_count,
			"local_accepted_play_count": local_accepted_play_count,
			"anonymous_public_resolution_count": anonymous_public_resolutions.size(),
			"inferred_nonlocal_action_count": inferred_nonlocal_action_count,
			"anonymous_public_resolutions": anonymous_public_resolutions,
			"actor_identity_attribution_claimed": false,
			"privacy_contract": "public action receipts stay anonymous; batch arithmetic never assigns one to a named AI",
		})
	return evidence


func _loop_maintenance_gate_passed() -> bool:
	if _loop_min_maintenance <= 0:
		return true
	if _loop_maintenance_cycles.size() < _loop_min_maintenance:
		return false
	for index in range(_loop_min_maintenance):
		var cycle := _loop_maintenance_cycles[index] as Dictionary
		if (cycle.get("finish_receipt", {}) as Dictionary).is_empty() or int(cycle.get("ai_action_evidence_count", 0)) <= 0:
			return false
	return true

func _loop_combat_surface_snapshot() -> Dictionary:
	if not is_instance_valid(_surface) or not _surface.has_method("debug_snapshot"):
		return {}
	return (_surface.call("debug_snapshot") as Dictionary).duplicate(true)


func _loop_popout_visibility_snapshot() -> Dictionary:
	var result := {
		"retained_count": 0,
		"popped_out_count": 0,
		"visible_popout_count": 0,
		"hidden_receipt_ids": [],
		"visible_receipt_ids": [],
	}
	if not is_instance_valid(_surface):
		return result
	var records := _surface.get("_combat_observatory_windows") as Dictionary
	result["retained_count"] = records.size()
	for receipt_variant in records:
		var receipt_id := str(receipt_variant)
		var record := records.get(receipt_variant, {}) as Dictionary
		if not bool(record.get("popped_out", false)):
			continue
		result["popped_out_count"] = int(result["popped_out_count"]) + 1
		var popup := record.get("popup_window", null) as Window
		if is_instance_valid(popup) and popup.visible:
			result["visible_popout_count"] = int(result["visible_popout_count"]) + 1
			(result["visible_receipt_ids"] as Array).append(receipt_id)
		else:
			(result["hidden_receipt_ids"] as Array).append(receipt_id)
	return result


func _loop_combat_modal_controls_snapshot() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not is_instance_valid(_surface):
		return rows
	for modal_variant in _surface.get("_combat_observatory_application_modals") as Array:
		var modal := modal_variant as Control
		rows.append({
			"valid": is_instance_valid(modal),
			"path": str(modal.get_path()) if is_instance_valid(modal) and modal.is_inside_tree() else "",
			"visible": modal.visible if is_instance_valid(modal) else false,
			"visible_in_tree": modal.is_visible_in_tree() if is_instance_valid(modal) else false,
		})
	return rows


func _loop_record_combat_modal_mask(stage: String, expected_modal_visible: bool) -> bool:
	await _frames(2)
	var surface := _loop_combat_surface_snapshot()
	var popouts := _loop_popout_visibility_snapshot()
	var modal_visible := bool(surface.get("combat_application_modal_visible", false))
	var popped_out_count := int(popouts.get("popped_out_count", 0))
	var visible_popout_count := int(popouts.get("visible_popout_count", 0))
	var accepted := popped_out_count > 0 and modal_visible == expected_modal_visible
	if expected_modal_visible:
		accepted = accepted and visible_popout_count == 0
	else:
		accepted = accepted and visible_popout_count == popped_out_count
	var row := {
		"stage": stage,
		"expected_modal_visible": expected_modal_visible,
		"accepted": accepted,
		"surface": surface,
		"popouts": popouts,
		"normal_ui_only": true,
	}
	_loop_modal_mask_checks.append(row)
	if not accepted:
		_fail("combat popout modal mask failed at %s" % stage)
	return accepted


func _loop_has_modal_check(stage: String, accepted: bool) -> bool:
	for value in _loop_modal_mask_checks:
		var row := value as Dictionary
		if str(row.get("stage", "")) == stage and bool(row.get("accepted", false)) == accepted:
			return true
	return false


func _loop_open_reopen_menu(button: MenuButton) -> bool:
	if not is_instance_valid(button):
		return false
	var trace_start := _input_trace.size()
	var delivered := await _loop_click(button, "normal_combat_reopen_menu")
	await _frames(2)
	var popup := button.get_popup()
	if delivered and is_instance_valid(popup) and popup.visible:
		return true
	if not is_instance_valid(popup) or not popup.visible or _input_trace.size() <= trace_start:
		return false
	var trace := _input_trace.back() as Dictionary
	return (
		str(trace.get("purpose", "")) == "normal_combat_reopen_menu"
		and int(trace.get("mouse_down", 0)) == 1
		and int(trace.get("pressed", 0)) == 1
		and bool(trace.get("mouse_release_dispatched", false))
	)


func _loop_reveal_combat_control(control: Control, purpose: String) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree():
		return false
	if _loop_control_live(control):
		return true
	var ancestor := control.get_parent()
	while ancestor != null and not ancestor is ScrollContainer:
		ancestor = ancestor.get_parent()
	if not ancestor is ScrollContainer:
		return false
	var scroll := ancestor as ScrollContainer
	for gesture in range(32):
		if _loop_control_live(control):
			return true
		var clip := scroll.get_global_rect().intersection(root.get_visible_rect())
		if not clip.has_area():
			return false
		var target := control.get_global_rect()
		var horizontal := target.position.x < clip.position.x or target.end.x > clip.end.x
		var direction := (
			MOUSE_BUTTON_WHEEL_UP
			if (target.position.x < clip.position.x if horizontal else target.position.y < clip.position.y)
			else MOUSE_BUTTON_WHEEL_DOWN
		)
		var point := clip.get_center()
		_push_mouse_motion(point, Vector2.ZERO)
		await process_frame
		var hovered := root.gui_get_hovered_control()
		if not is_instance_valid(hovered) or not (hovered == scroll or scroll.is_ancestor_of(hovered)):
			return false
		var before := scroll.scroll_horizontal if horizontal else scroll.scroll_vertical
		var press := InputEventMouseButton.new()
		press.button_index = direction
		press.factor = 1.0
		press.position = point
		press.global_position = point
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		var release := press.duplicate() as InputEventMouseButton
		release.pressed = false
		Input.parse_input_event(release)
		await _frames(2)
		_input_trace.append({
			"purpose": purpose,
			"route": "normal_Input.parse_input_event_mouse_wheel",
			"gesture": gesture,
			"direction": direction,
			"wheel_pressed": 1,
			"wheel_released": 1,
			"scroll_path": str(scroll.get_path()),
			"axis": "horizontal" if horizontal else "vertical",
			"before": before,
			"after": scroll.scroll_horizontal if horizontal else scroll.scroll_vertical,
			"ok": (scroll.scroll_horizontal if horizontal else scroll.scroll_vertical) != before,
			"wall_msec": Time.get_ticks_msec() - _started_msec,
		})
		if (scroll.scroll_horizontal if horizontal else scroll.scroll_vertical) == before:
			return false
	return _loop_control_live(control)


func _loop_select_combat_receipt(receipt_id: String, purpose: String) -> bool:
	if receipt_id.is_empty() or not is_instance_valid(_surface):
		return false
	var records := _surface.get("_combat_observatory_windows") as Dictionary
	var record := records.get(receipt_id, {}) as Dictionary
	var panel := record.get("panel", null) as Control
	var select := panel.find_child("SelectWindow", true, false) as Button if is_instance_valid(panel) else null
	if not is_instance_valid(select):
		return false
	if not _loop_control_live(select) and not await _loop_reveal_combat_control(select, purpose + "_scroll"):
		return false
	return await _loop_click(select, purpose)


func _loop_verify_multi_combat_lifecycle() -> bool:
	var before := _loop_combat_surface_snapshot()
	if int(before.get("combat_window_count", 0)) < 2:
		return false
	var before_active := str(before.get("active_combat_window_receipt_id", ""))
	var records := _surface.get("_combat_observatory_windows") as Dictionary
	var automatic_dock_rows: Array[Dictionary] = []
	var automatic_dock_attempt_rows: Array[Dictionary] = []
	_loop_decisions.append({
		"decision": "multi_combat_lifecycle_entry",
		"surface": before,
		"popouts": _loop_popout_visibility_snapshot(),
		"application_modals": _loop_combat_modal_controls_snapshot(),
	})
	for attempt in range(8):
		if int(_loop_combat_surface_snapshot().get("combat_window_popped_out_count", 0)) == 0:
			break
		var docked := false
		records = _surface.get("_combat_observatory_windows") as Dictionary
		for receipt_variant in records:
			var candidate_id := str(receipt_variant)
			var candidate := records.get(receipt_variant, {}) as Dictionary
			if not bool(candidate.get("popped_out", false)) or bool(candidate.get("hidden", false)):
				continue
			var candidate_panel := candidate.get("panel", null) as Control
			var dock_button := candidate_panel.find_child("PopOutWindow", true, false) as Button if is_instance_valid(candidate_panel) else null
			var popup := candidate.get("popup_window", null) as Window
			var pointer := _loop_pointer_context(dock_button) if is_instance_valid(dock_button) else {}
			var pointer_ready := is_instance_valid(dock_button) and await _loop_wait_pointer_ready(dock_button, 750)
			var pointer_viewport := pointer.get("viewport", null) as Viewport
			var hovered := pointer_viewport.gui_get_hovered_control() if is_instance_valid(pointer_viewport) else null
			automatic_dock_attempt_rows.append({
				"attempt": attempt,
				"receipt_id": candidate_id,
				"popup_valid": is_instance_valid(popup),
				"popup_visible": popup.visible if is_instance_valid(popup) else false,
				"popup_embedded": popup.is_embedded() if is_instance_valid(popup) else false,
				"popup_position": _json_safe(popup.position) if is_instance_valid(popup) else {},
				"popup_size": _json_safe(popup.size) if is_instance_valid(popup) else {},
				"panel_visible_in_tree": candidate_panel.is_visible_in_tree() if is_instance_valid(candidate_panel) else false,
				"dock_button_valid": is_instance_valid(dock_button),
				"dock_button_visible_in_tree": dock_button.is_visible_in_tree() if is_instance_valid(dock_button) else false,
				"dock_button_live": _loop_control_live(dock_button) if is_instance_valid(dock_button) else false,
				"pointer_ready": pointer_ready,
				"control_rect": _json_safe(pointer.get("control_rect", Rect2())),
				"event_rect": _json_safe(pointer.get("event_rect", Rect2())),
				"viewport_rect": _json_safe(pointer_viewport.get_visible_rect()) if is_instance_valid(pointer_viewport) else {},
				"root_viewport_rect": _json_safe(root.get_visible_rect()),
				"hovered_path": str(hovered.get_path()) if is_instance_valid(hovered) and hovered.is_inside_tree() else "",
				"application_modal_visible": bool(_loop_combat_surface_snapshot().get("combat_application_modal_visible", false)),
			})
			if not pointer_ready:
				continue
			if not await _loop_click(dock_button, "normal_combat_dock_automatic_popout"):
				continue
			await _frames(3)
			automatic_dock_rows.append({"attempt": attempt, "receipt_id": candidate_id, "normal_visible_dock_button": true})
			docked = true
			break
		if not docked:
			_loop_decisions.append({
				"decision": "multi_combat_automatic_dock_unreachable",
				"attempt_rows": automatic_dock_attempt_rows,
				"popouts": _loop_popout_visibility_snapshot(),
				"application_modals": _loop_combat_modal_controls_snapshot(),
			})
			_fail("automatic combat popouts cover the table but expose no normal Dock control")
			return false
	if int(_loop_combat_surface_snapshot().get("combat_window_popped_out_count", 0)) != 0:
		_fail("normal Dock controls did not return all automatic combat popouts to the sidebar")
		return false
	var next := _visible_button("NextCombatWindow")
	if next == null or not await _loop_click(next, "normal_combat_shell_next_window"):
		_fail("two retained docked combat windows expose no normal fixed-header Next control")
		return false
	await _frames(2)
	var after_next := _loop_combat_surface_snapshot()
	if str(after_next.get("active_combat_window_receipt_id", "")) in ["", before_active]:
		_fail("fixed-header Next did not switch the active real combat receipt")
		return false
	var previous := _visible_button("PreviousCombatWindow")
	if previous == null or not await _loop_click(previous, "normal_combat_shell_previous_window"):
		_fail("two retained docked combat windows expose no normal fixed-header Previous control")
		return false
	await _frames(2)
	var after_previous := _loop_combat_surface_snapshot()
	var active_id := str(after_previous.get("active_combat_window_receipt_id", ""))
	if active_id.is_empty() or active_id == str(after_next.get("active_combat_window_receipt_id", "")):
		_fail("fixed-header Previous did not switch back from the second real combat receipt")
		return false
	var popout := _visible_button("PopOutCombatWindow")
	if popout == null or not await _loop_click(popout, "normal_combat_shell_popout"):
		_fail("active real combat receipt cannot use the fixed-header PopOut control")
		return false
	await _frames(3)
	var popped := _loop_combat_surface_snapshot()
	if int(popped.get("combat_window_popped_out_count", 0)) < 1 or int(_loop_popout_visibility_snapshot().get("visible_popout_count", 0)) < 1:
		_fail("visible PopOut did not expose the retained combat Window")
		return false
	var menu := _visible_button("CommercialMenuButton")
	if menu == null or not await _loop_click(menu, "normal_combat_pause_menu"):
		_fail("combat popout could not reach the normal pause menu")
		return false
	if not await _loop_record_combat_modal_mask("combat_pause_open", true):
		return false
	var continue_button := _visible_button("MenuContinueButton")
	if continue_button == null or not await _loop_click(continue_button, "normal_combat_pause_continue"):
		_fail("normal Continue did not return from the combat pause menu")
		return false
	if not await _loop_record_combat_modal_mask("combat_pause_close", false):
		return false
	var close := _visible_button("CloseCombatWindow")
	if close == null or not await _loop_click(close, "normal_combat_shell_close_window"):
		_fail("active real combat receipt cannot use the fixed-header Close control")
		return false
	await _frames(2)
	var closed := _loop_combat_surface_snapshot()
	if int(closed.get("combat_window_hidden_count", 0)) < 1:
		_fail("visible combat Close did not retain a hidden window")
		return false
	var reopen := _visible_button("ReopenCombatWindow")
	if reopen == null or not await _loop_click(reopen, "normal_combat_shell_reopen_window"):
		_fail("closed real combat receipt cannot use the fixed-header Reopen control")
		return false
	await _frames(3)
	var reopened := _loop_combat_surface_snapshot()
	if int(reopened.get("combat_window_hidden_count", 0)) != int(before.get("combat_window_hidden_count", 0)) or str(reopened.get("active_combat_window_receipt_id", "")) != active_id:
		_fail("fixed-header Reopen did not restore the same retained combat receipt")
		return false
	var popout_state := _loop_popout_visibility_snapshot()
	if int(popout_state.get("visible_popout_count", 0)) < 1:
		_fail("reopened combat popout did not restore its visible retained Window")
		return false
	_loop_multi_combat_lifecycle = {
		"before": before,
		"after_next": after_next,
		"after_previous": after_previous,
		"after_popout": popped,
		"after_close": closed,
		"after_reopen": reopened,
		"retained_receipt_id": active_id,
		"automatic_popout_dock_rows": automatic_dock_rows,
		"automatic_popout_dock_attempt_rows": automatic_dock_attempt_rows,
		"window_switch_route": "fixed_DIRECT_ACTION_header_PreviousCombatWindow_and_NextCombatWindow_after_normal_Dock",
		"normal_input_only": true,
		"direct_gameplay_command_count": 0,
		"direct_authority_state_write_count": 0,
	}
	return true


func _loop_start_next_game() -> bool:
	var old_main_id := _application.get_instance_id()
	# Authority settles before the visual theater finishes. The production
	# screen presents this real modal only after all earlier receipts drain.
	var close: Button
	var presentation_stall_deadline := mini(
		_deadline_msec,
		Time.get_ticks_msec() + 180000
	)
	var last_progress_signature := ""
	while Time.get_ticks_msec() < _deadline_msec:
		close = _visible_button("SettlementClose")
		if close != null and _loop_control_live(close):
			break
		var progress_signature := str(_screen.get(
			"_pending_final_settlement_progress_signature"
		))
		if (
			not progress_signature.is_empty()
			and progress_signature != last_progress_signature
		):
			last_progress_signature = progress_signature
			presentation_stall_deadline = mini(
				_deadline_msec,
				Time.get_ticks_msec() + 180000
			)
		if Time.get_ticks_msec() >= presentation_stall_deadline:
			break
		await process_frame
	if close == null or not _loop_control_live(close):
		if is_instance_valid(_screen):
			var theater_variant: Variant = _screen.get(
				"_pending_final_settlement_last_theater_debug"
			)
			if theater_variant is Dictionary:
				_loop_terminal_theater_diagnostic = (
					theater_variant as Dictionary
				).duplicate(true)
			if _screen.has_method("combat_debug_snapshot"):
				_loop_terminal_theater_diagnostic["combat_debug_snapshot"] = (
					_screen.call("combat_debug_snapshot") as Dictionary
				).duplicate(true)
		_fail("real FinalSettlement modal did not expose SettlementClose within the presentation drain budget")
		return false
	_loop_observe("final_settlement_modal_visible")
	if _loop_require_multi_combat_lifecycle and not await _loop_record_combat_modal_mask("settlement_open", true):
		return false
	# Rankings are inserted dynamically when the modal is presented. Allow the
	# real Container layout to settle until the visible Button itself owns the
	# pointer; a stale pre-sort rectangle can otherwise hit the parent Panel.
	if not await _loop_wait_pointer_ready(close, 5000):
		_fail("real SettlementClose never became pointer-ready after its dynamic standings layout")
		return false
	_loop_observe("final_settlement_pointer_ready")
	if not await _loop_click(close, "normal_settlement_acknowledge"):
		_fail("real SettlementClose did not accept its normal pointer gesture")
		return false
	await _frames(4)
	var settlement_overlay := _screen.find_child("SettlementOverlay", true, false) as Control
	if settlement_overlay != null and settlement_overlay.is_visible_in_tree():
		_fail("SettlementClose did not dismiss the real final modal")
		return false
	var questionnaire := _visible_button("QuestionnaireSkip")
	if questionnaire != null:
		if _loop_require_multi_combat_lifecycle and not await _loop_record_combat_modal_mask("questionnaire_open", true):
			return false
		if not await _loop_click(questionnaire, "normal_optional_questionnaire_skip"):
			_fail("real QuestionnaireSkip did not accept its normal pointer gesture")
			return false
		await _frames(3)
		if _loop_require_multi_combat_lifecycle and not await _loop_record_combat_modal_mask("questionnaire_close", false):
			return false
	elif _loop_require_multi_combat_lifecycle and not await _loop_record_combat_modal_mask("settlement_close", false):
		return false
	var menu := _visible_button("CommercialMenuButton")
	if menu == null or not await _loop_click(menu, "normal_terminal_menu"):
		_fail("terminal normal menu was not reachable")
		return false
	await _frames(3)
	if _loop_require_multi_combat_lifecycle and not await _loop_record_combat_modal_mask("terminal_menu_open", true):
		return false
	# A finished match routes the same normal header input directly to the root
	# lobby; no unusable pause page or synthetic Back gesture is accepted here.
	await _frames(4)
	var new_run: Button
	var lobby: Control
	var lobby_deadline := mini(_deadline_msec, Time.get_ticks_msec() + 15000)
	while Time.get_ticks_msec() < lobby_deadline:
		for candidate in _application.find_children("MainMenuPlanetLobbyPanel", "Control", true, false):
			var current_lobby := candidate as Control
			if current_lobby == null or not current_lobby.is_visible_in_tree() or not current_lobby.has_method("get_action_button"):
				continue
			var current_new_run := current_lobby.call("get_action_button", "new_run") as Button
			if is_instance_valid(current_new_run) and _loop_control_live(current_new_run):
				lobby = current_lobby
				new_run = current_new_run
				break
		if new_run != null:
			break
		await process_frame
	if lobby == null or new_run == null or not await _loop_click(new_run, "normal_terminal_new_run"):
		_fail("terminal normal New Run was not accepted")
		return false
	var deadline := mini(_deadline_msec, Time.get_ticks_msec() + 30000)
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != old_main_id:
			await _frames(8)
			break
		await process_frame
	if not is_instance_valid(current_scene) or current_scene.get_instance_id() == old_main_id or not _loop_bind_main() or not await _loop_start_normal_game(true):
		_fail("normal terminal New Run did not replace Main and start a fresh match")
		return false
	var next_id := str((_screen.get("_v075_snapshot") as Dictionary).get("match_id", ""))
	_loop_next_game = {"normal_pointer_start": true, "old_main_instance_id": old_main_id, "new_main_instance_id": current_scene.get_instance_id(), "old_match_id": _loop_first_match_id, "new_match_id": next_id, "phase": _loop_phase()}
	_loop_observe("second_game_genesis")
	if _loop_phase() != "submission" or current_scene.get_instance_id() == old_main_id:
		_fail("fresh Main did not reach its initial submission phase")
		return false
	if _loop_require_multi_combat_lifecycle:
		var fresh_surface := _loop_combat_surface_snapshot()
		var fresh_region_popup := _screen.find_child("RegionPopup", true, false) as Control
		var fresh_pending := (_screen.get("_pending_confirm_binding") as Dictionary).duplicate(true)
		var fresh_clear := (
			int(fresh_surface.get("combat_window_count", -1)) == 0
			and str(fresh_surface.get("active_combat_window_receipt_id", "")) == ""
			and str(_screen.get("_selected_card_id")) == ""
			and fresh_pending.is_empty()
			and (fresh_region_popup == null or not fresh_region_popup.is_visible_in_tree())
		)
		_loop_next_game["combat_and_target_reset"] = {
			"accepted": fresh_clear,
			"surface": fresh_surface,
			"selected_card_id": str(_screen.get("_selected_card_id")),
			"pending_confirm_binding": fresh_pending,
			"region_popup_visible": fresh_region_popup != null and fresh_region_popup.is_visible_in_tree(),
		}
		if not fresh_clear:
			_fail("fresh second Main retained a combat window or target selection")
			return false
	return true


func _loop_cancel_if_visible() -> void:
	var cancel := _visible_button("CurrentActionCancelButton")
	if cancel != null:
		await _loop_click(cancel, "normal_cancel_rejected_or_stale_action")
	var close := _visible_button("RegionPopupClose")
	if close != null:
		await _loop_click(close, "normal_close_unused_target_choices")


func _loop_validate_seats_and_table() -> bool:
	if not is_instance_valid(_runtime) or not _runtime.has_method("player_ids") or not _runtime.has_method("local_player_id"):
		_fail("formal runtime does not expose authoritative player identities")
		return false
	var player_ids := _runtime.call("player_ids") as Array
	var local_id := str(_runtime.call("local_player_id"))
	var ai_ids: Array[String] = []
	for player_variant in player_ids:
		var player_id := str(player_variant)
		if player_id != local_id:
			ai_ids.append(player_id)
	_normal_configuration["actual_player_count"] = player_ids.size()
	_normal_configuration["actual_ai_player_count"] = ai_ids.size()
	_normal_configuration["local_player_id"] = local_id
	_normal_configuration["ai_player_ids"] = ai_ids.duplicate()
	if player_ids.size() != _loop_players or local_id.is_empty() or ai_ids.size() != _loop_players - 1:
		_fail("normal configured player count did not produce one local human and the expected AI seats")
		return false
	var surfaces := {}
	for node_name in ["PlanetBoard", "HandRail", "TrackRail"]:
		var control := _screen.find_child(node_name, true, false) as Control
		surfaces[node_name] = {
			"present": control != null,
			"visible": control != null and control.is_visible_in_tree(),
			"path": str(control.get_path()) if control != null else "",
		}
	_normal_configuration["normal_table_surfaces"] = surfaces
	for node_name in surfaces:
		if not bool((surfaces[node_name] as Dictionary).get("present", false)) or not bool((surfaces[node_name] as Dictionary).get("visible", false)):
			_fail("normal table surface is not visible: %s" % str(node_name))
			return false
	return true


func _loop_growth_summary() -> Dictionary:
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var result := {"phase": snapshot.get("phase"), "batch": _loop_batch(), "hand_count": (facts.get("hand", []) as Array).size(), "discard_count": (facts.get("discard", []) as Array).size(), "commodity_inventory_count": (facts.get("commodity_inventory", []) as Array).size(), "owned_facility_count": _loop_owned_facilities().size(), "six_color_assets": snapshot.get("six_color_assets", {}), "roster": snapshot.get("roster", []), "public_progress_points": snapshot.get("public_progress_points"), "final_settlement": snapshot.get("final_settlement", {})}
	for key in snapshot.keys():
		var name := str(key)
		if name.to_lower().contains("gdp") or name.to_lower().contains("solar") or name.to_lower().contains("victory"):
			result[name] = snapshot.get(key)
	return result.duplicate(true)


func _loop_owned_facilities() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var actor := str(_runtime.call("local_player_id"))
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	for value in (snapshot.get("map_player_projection", {}) as Dictionary).get("public_facility_slots", []) as Array:
		if not value is Dictionary:
			continue
		var row := value as Dictionary
		var owner := str(row.get("owner_public_id", row.get("owner_player_id", row.get("owner_id", ""))))
		if owner == actor and str(row.get("occupancy", "")) == "occupied":
			result.append(row.duplicate(true))
	return result


func _loop_region_has_enemy(region: String) -> bool:
	var actor := str(_runtime.call("local_player_id"))
	for value in ((_screen.get("_v075_snapshot") as Dictionary).get("map_player_projection", {}) as Dictionary).get("public_facility_slots", []) as Array:
		if value is Dictionary:
			var row := value as Dictionary
			var owner := str(row.get("owner_public_id", row.get("owner_player_id", row.get("owner_id", ""))))
			if str(row.get("region_id", "")) == region and not owner.is_empty() and owner != actor and str(row.get("occupancy", "")) == "occupied":
				return true
	return false


func _loop_observe(stage: String) -> void:
	if _loop_strategy == "combat" and stage != "second_game_genesis":
		_loop_record_combat_card_timeline(stage)
	if _loop_save_still_images:
		var image := root.get_texture().get_image()
		if image != null and not image.is_empty():
			var path := "%s/ui-%02d-%s.png" % [_capture_root, _loop_still_images.size(), stage]
			var error := image.save_png(path)
			_loop_still_images.append({"path": path, "stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "save_error": error, "sampling": "current production viewport; last rendered frame may precede the observation signal; static UI evidence only"})
	_loop_observations.append({"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "growth": _loop_growth_summary(), "owned_facility_rows": _loop_owned_facilities(), "combat_public_projection": (_screen.get("_combat_projection") as Dictionary).get("public_monsters", []), "ui_performance": _screen.call("combat_ui_performance_snapshot") if _screen.has_method("combat_ui_performance_snapshot") else {}})
	_write_json_evidence("%s/loop-progress.json" % _capture_root, {"stage": stage, "mode": _loop_mode, "completed_batches": _loop_completed_batches, "actual_roles_coverage": _loop_roles, "accepted_purchase_count": _loop_purchases.size(), "accepted_play_count": _loop_plays.size(), "latest_observation": _loop_observations.back(), "failures": _failures, "wall_msec": Time.get_ticks_msec() - _started_msec})


func _loop_record_combat_card_timeline(stage: String) -> void:
	var snapshot := _screen.get("_v075_snapshot") as Dictionary
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var affordability := snapshot.get("submission_asset_affordability_by_card", {}) as Dictionary
	for purchase in _loop_purchases:
		if str(purchase.get("domain", "")) not in ["monster", "military"]:
			continue
		var destination_ids := (purchase.get("source_transition_evidence", {}) as Dictionary).get("actual_new_destination_instance_ids", []) as Array
		for id_value in destination_ids:
			var id := str(id_value)
			var observed_zone := "not_in_current_authorized_hand_or_discard"
			for zone in ["hand", "discard"]:
				for value in facts.get(zone, []) as Array:
					if value is Dictionary and str((value as Dictionary).get("instance_id", "")) == id:
						observed_zone = zone
			var accepted_plays := 0
			for play in _loop_plays:
				if str(play.get("card_instance_id", "")) == id and bool(play.get("accepted", false)):
					accepted_plays += 1
			_loop_combat_card_timeline.append({"stage": stage, "wall_msec": Time.get_ticks_msec() - _started_msec, "batch": _loop_batch(), "main_instance_id": _application.get_instance_id(), "card_instance_id": id, "definition_id": purchase.get("definition_id"), "acquired_in_batch": purchase.get("batch"), "observed_authorized_zone": observed_zone, "actual_affordability": affordability.get(id, {}).duplicate(true), "accepted_play_count": accepted_plays, "assets": snapshot.get("six_color_assets", {}).duplicate(true), "not_observed_does_not_assert_draw_pile_identity": true})


func _loop_save_screen_input() -> void:
	var snapshot := (_screen.get("_v075_snapshot") as Dictionary).duplicate(true)
	_loop_source_var = "%s/local-screen-performance-input.var" % _capture_root
	var file := FileAccess.open(_loop_source_var, FileAccess.WRITE)
	if file == null:
		_fail("cannot save native local Screen performance input")
		return
	file.store_var({"evidence_class": "ISOLATED_READ_ONLY_SCREEN_PERFORMANCE_INPUT", "natural_gameplay": false, "source_run_evidence_class": LOOP_EVIDENCE, "screen_snapshot": snapshot, "phase": _loop_phase(), "batch_number": _loop_batch(), "normal_ui_configuration": _normal_configuration.duplicate(true)})
	file.close()


func _loop_has_facility_purchase_since(start: int) -> bool:
	for index in range(start, _loop_purchases.size()):
		if str(_loop_purchases[index].get("domain", "")) == "facility":
			return true
	return false


func _loop_has_committed_human_facility() -> bool:
	for play in _loop_plays:
		if str(play.get("domain", "")) != "facility":
			continue
		var target := play.get("target", {}) as Dictionary
		for receipt in _loop_resolutions:
			if str(receipt.get("target_slot_id", "")) != str(target.get("target_slot_id", "")) or str(receipt.get("facility_type", "")) != str(target.get("facility_type", "")) or str(receipt.get("outcome_id", "")) == "facility_action_fizzled":
				continue
			# A matching aftermath alone could belong to another player. Verify the
			# final public slot remains owned by this viewer before claiming success.
			for owned in _loop_owned_facilities():
				if str(owned.get("slot_id", "")) == str(target.get("target_slot_id", "")) and str(owned.get("facility_type", "")) == str(target.get("facility_type", "")):
					return true
	return false


func _loop_domain(id: String) -> String:
	return LoopRegistry.card_domain(str(LoopRegistry.definition(id).get("card_type", "")))


func _loop_phase() -> String:
	return str((_screen.get("_v075_snapshot") as Dictionary).get("phase", "idle")) if is_instance_valid(_screen) else "unavailable"


func _loop_batch() -> int:
	return int(_runtime.get("_batch_number")) if is_instance_valid(_runtime) else -1


func _loop_on_receipt(receipt: Dictionary) -> void:
	_loop_receipts.append(receipt.duplicate(true))
	# Keep the existing base receipt trace for shared helpers, too.
	_on_application_receipt(receipt)


func _loop_on_resolution(receipt: Dictionary) -> void:
	_loop_resolutions.append(receipt.duplicate(true))


func _loop_on_settlement(receipt: Dictionary) -> void:
	_loop_settlements.append(receipt.duplicate(true))


func _loop_on_combat_cue(cue: Dictionary) -> void:
	_public_cues.append(cue.duplicate(true))


func _loop_argument(prefix: String, fallback: String) -> String:
	for value in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		var argument := str(value)
		if argument.begins_with(prefix + "="):
			return argument.trim_prefix(prefix + "=")
	return fallback


func _loop_capture_root_is_allowed() -> bool:
	var guarded_root := OS.get_environment("SPACE_SYNDICATE_STORAGE_ROOT").replace("\\", "/").simplify_path().trim_suffix("/")
	var capture_root := _capture_root.replace("\\", "/").simplify_path().trim_suffix("/")
	if guarded_root.is_empty() or capture_root.is_empty():
		return false
	if not guarded_root.is_absolute_path() or not capture_root.is_absolute_path():
		return false
	var guarded_lower := guarded_root.to_lower()
	var capture_lower := capture_root.to_lower()
	if not guarded_lower.begins_with("c:/") or guarded_lower.length() <= 3:
		return false
	return capture_lower.begins_with(guarded_lower + "/")


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if not _failures.is_empty():
		_loop_status = "FAIL"
	if is_instance_valid(_screen) and _loop_source_var.is_empty():
		_loop_save_screen_input()
	var manifest := {"schema": "V076NaturalLoopPlayabilityCaptureProposalV1", "status": _loop_status, "evidence_class": LOOP_EVIDENCE, "main_scene": MAIN_SCENE, "mode": _loop_mode, "strategy": _loop_strategy, "normal_ui_configuration": _normal_configuration, "headed": DisplayServer.get_name() != "headless", "natural_gameplay_automation": true, "normal_ui_input_only": true, "human_green": false, "visual_acceptance": false, "fixture_receipt_count": 0, "direct_gameplay_command_count": 0, "direct_authority_state_write_count": 0, "admin_sample_accelerate_count": 0, "fast_forward_request_count": 0, "required_visible_speed": _loop_required_speed, "frame_readback_count": 0, "completed_batches": _loop_completed_batches, "minimum_maintenance_cycles": _loop_min_maintenance, "maintenance_cycles": _loop_maintenance_cycles, "maintenance_gate_passed": _loop_maintenance_gate_passed(), "full_loop_completed": _loop_mode == "full_loop" and _loop_status == "PASS", "natural_terminal_required": _loop_mode == "full_loop", "roles_from_accepted_human_inputs": _loop_roles, "purchases": _loop_purchases, "plays": _loop_plays, "resource_role_semantics": "commodity cards are acquired into commodity_inventory; clicking their inventory face is information only, never asserted as six-color asset funding or a played public action", "decisions_and_counterexamples": _loop_decisions, "input_trace": _input_trace, "application_receipts": _loop_receipts, "public_resolution_receipts": _loop_resolutions, "enemy_and_combat_public_feedback": _public_cues, "growth_observations": _loop_observations, "final_settlements": _loop_settlements, "next_game": _loop_next_game, "native_screen_input": _loop_source_var, "wall_msec": Time.get_ticks_msec() - _started_msec, "failures": _failures}
	if _loop_strategy == "combat":
		manifest["combat_role_coverage"] = _loop_combat_role_coverage()
		manifest["combat_card_time_chain"] = _loop_combat_card_timeline
	manifest["multi_combat_lifecycle_required"] = _loop_require_multi_combat_lifecycle
	manifest["multi_combat_lifecycle"] = _loop_multi_combat_lifecycle
	manifest["combat_application_modal_mask_checks"] = _loop_modal_mask_checks
	manifest["terminal_theater_diagnostic"] = _loop_terminal_theater_diagnostic
	manifest["frame_readback_count"] = _loop_still_images.size()
	manifest["ui_still_image_samples"] = _loop_still_images
	if _loop_capture_root_is_allowed():
		_write_json_evidence("%s/loop-manifest.json" % _capture_root, manifest)
	print("V076_NATURAL_LOOP_PLAYABILITY_CAPTURE|status=%s|mode=%s|strategy=%s|players=%d|speed=%d|batches=%d|maintenance=%d|maintenance_gate=%s|purchases=%d|plays=%d|next_game=%s|frame_readback_count=%d|direct_commands=0|failures=%s|root=%s" % [_loop_status, _loop_mode, _loop_strategy, _loop_players, _loop_required_speed, _loop_completed_batches, _loop_maintenance_cycles.size(), str(_loop_maintenance_gate_passed()), _loop_purchases.size(), _loop_plays.size(), str(not _loop_next_game.is_empty()), _loop_still_images.size(), JSON.stringify(_failures), _capture_root])
	if is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(3)
	quit(0 if _loop_status == "PASS" else 1)


func _loop_save_public_action_input(batch: int) -> void:
	var path := "%s/public-action-batch-%d-performance-input.var" % [_capture_root, batch]
	if FileAccess.file_exists(path):
		return
	var state := _runtime.get("_facility_state") as Dictionary
	if str(state.get("contract_id", "")) != "v075.public_action_batch.core_authority.v1":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("cannot write local isolated PublicAction batch performance input")
		return
	# Local diagnostic artifact only. Full private state is never placed in the
	# player UI or attachments; the rules/clock/RNG are not altered by this read.
	file.store_var({"evidence_class": "CAPTURED_NATURAL_MAIN_PUBLIC_ACTION_BATCH_PERFORMANCE_INPUT", "natural_gameplay": false, "viewer_id": _screen.get("_viewer_player_id"), "public_action_batch_state": state.duplicate(true)})
	file.close()
