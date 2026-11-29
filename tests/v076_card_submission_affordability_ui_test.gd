extends SceneTree

const SurfaceScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const HandCardScene := preload("res://scenes/ui/v075/V075InteractiveCardFace.tscn")

class RejectingFacilityFlow:
	extends Node

	var response_by_region: Dictionary = {}
	var resolve_calls: Array[Dictionary] = []

	func resolve_map_target(
		card_instance_id: String,
		target_region_id: String,
		facility_type: String,
		industry_id: String,
		facility_action_mode: String
	) -> Dictionary:
		resolve_calls.append({
			"card_instance_id": card_instance_id,
			"target_region_id": target_region_id,
			"facility_type": facility_type,
			"industry_id": industry_id,
			"facility_action_mode": facility_action_mode,
		})
		var response := response_by_region.get(
			target_region_id,
			{"accepted": false, "reason_code": "target_not_legal"}
		) as Dictionary
		return response.duplicate(true)


var _checks := 0
var _failures: Array[String] = []
var _intents: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	var screen := SurfaceScene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void:
		_intents.append(intent.duplicate(true))
	)
	var card := {
		"instance_id": "dbg.ui.technology.market",
		"definition_id": "facility.market.technology.rank_1",
		"card_type": "market",
		"primary_color": "technology",
		"primary_asset_cost": 1,
		"level": 1,
		"origin_class": "standard",
	}
	var card_id := str(card.get("instance_id"))
	var option := {
		"card_instance_id": card_id,
		"card_definition_id": card.get("definition_id"),
		"target_slot_id": "slot.region.001.market.technology",
		"target_region_id": "region.001",
		"facility_type": "market",
		"industry_id": "technology",
		"facility_action_mode": "BUILD_NEW",
	}
	var snapshot := {
		"viewer_id": "player.local",
		"phase": "submission",
		"submission_locked": false,
		"personal_dbg": {"facts": {"hand": [card]}},
		"legal_actions": [option],
		"submission_asset_affordability_by_card": {
			card_id: {"accepted": false, "reason_code": "full_queue_unaffordable"},
		},
	}
	screen.set("_v075_snapshot", snapshot)
	screen.set("_selected_card_id", card_id)
	screen.set("_selected_card_definition_id", card.get("definition_id"))
	screen.set("_selected_card_color", "technology")
	screen.set("_pending_confirm_binding", option.duplicate(true))
	screen.set("_current_action_mode", "card_play")
	screen.set("_action_submission_pending", false)
	screen.call("_update_current_action_panel")
	var confirm := screen.get_node("%CurrentActionConfirmButton") as Button
	var reason := screen.get_node("%CurrentActionReason") as Label
	var denied_face := screen.call("_general_card_face_data", card) as Dictionary
	_expect(bool(denied_face.get("disabled", false)) and not bool(denied_face.get("drop_valid", true)), "owner denial disables both card activation and drop affordance despite a legal target")
	_expect(str(denied_face.get("disabled_reason", "")).contains("资产不足"), "card face explains the actual asset shortage")
	_expect(str(denied_face.get("cost", "")) == "1 科技资产", "paid standard technology market displays its current registered asset cost instead of the obsolete authored caption")
	var rendered_card := HandCardScene.instantiate() as Control
	root.add_child(rendered_card)
	await process_frame
	rendered_card.call("configure", card, denied_face, false)
	var actual_face := rendered_card.call("card_face") as Control
	var cost_badge := actual_face.get_node("%CostLabel") as Label
	_expect(str(actual_face.get("cost_text")) == "1 科技资产" and cost_badge.text.begins_with("1") and not cost_badge.text.contains("免费"), "the real rendered paid-card badge preserves the canonical paid asset cost across its active layout")
	var starter_card := card.duplicate(true)
	starter_card["instance_id"] = "dbg.ui.starter.technology.market"
	starter_card["definition_id"] = "starter.facility.market.technology.rank_1"
	starter_card["primary_asset_cost"] = 0
	starter_card["origin_class"] = "starter"
	starter_card["starter_badge"] = true
	var starter_face := screen.call("_general_card_face_data", starter_card) as Dictionary
	rendered_card.call("configure", starter_card, starter_face, false)
	_expect(str(starter_face.get("cost", "")) == "免费" and str(actual_face.get("cost_text")) == "免费" and cost_badge.text == "免费", "the same production card renderer keeps the authoritative zero-cost starter free")
	var legacy_card := card.duplicate(true)
	legacy_card.erase("primary_asset_cost")
	var legacy_face := screen.call("_general_card_face_data", legacy_card) as Dictionary
	_expect(
		str(legacy_face.get("cost", "")) == "1 科技资产"
		and legacy_face.get("cost") == denied_face.get("cost"),
		"a transition DTO without an instance cost falls back to the canonical registered asset cost"
	)
	rendered_card.queue_free()

	_expect(confirm.disabled and reason.text.contains("资产不足") and reason.text.contains("手牌"), "fixed confirmation explains that the card remains in hand")
	var intent_count := _intents.size()
	screen.call("_confirm_current_action")
	_expect(_intents.size() == intent_count and not bool(screen.get("_action_submission_pending")), "direct confirmation invocation cannot emit card.queue when owner affordability denies it")

	(snapshot.get("submission_asset_affordability_by_card") as Dictionary)[card_id] = {"accepted": true, "reason_code": "none"}
	screen.set("_v075_snapshot", snapshot)
	screen.call("_update_current_action_panel")
	var accepted_face := screen.call("_general_card_face_data", card) as Dictionary
	_expect(not bool(accepted_face.get("disabled", true)) and bool(accepted_face.get("drop_valid", false)), "an updated owner acceptance restores card activation and drop affordance")
	_expect(not confirm.disabled and reason.text.contains("确认"), "owner acceptance restores fixed confirmation for the retained legal target")
	_expect((snapshot.get("personal_dbg") as Dictionary).get("facts", {}) == {"hand": [card]}, "presentation affordability never changes card identity or hand zone")

	# A real CardFace activates on mouse-down before it knows whether the gesture
	# will become a drag. Pressing the already selected facility card must retain
	# its exact target; only the explicit Cancel path may discard that commitment.
	var repeated_card := HandCardScene.instantiate() as Control
	root.add_child(repeated_card)
	await process_frame
	repeated_card.call("configure", card, accepted_face, true)
	repeated_card.connect(
		"activated",
		Callable(screen, "_on_hand_card_activated")
	)
	var repeated_face := repeated_card.call("card_face") as Control
	screen.set("_pending_target_event", {
		"card_definition_id": card.get("definition_id"),
		"region_id": option.get("target_region_id"),
		"source_surface": "planet_map",
	})
	screen.set("_selected_region_id", option.get("target_region_id"))
	var repeat_binding_before := (
		screen.get("_pending_confirm_binding") as Dictionary
	).duplicate(true)
	var repeat_event_before := (
		screen.get("_pending_target_event") as Dictionary
	).duplicate(true)
	var repeat_intent_count := _intents.size()
	var repeat_press := InputEventMouseButton.new()
	repeat_press.button_index = MOUSE_BUTTON_LEFT
	repeat_press.pressed = true
	repeated_face.call("_gui_input", repeat_press)
	await process_frame
	_expect(
		str(screen.get("_selected_card_id")) == card_id
		and str(screen.get("_current_action_mode")) == "card_play"
		and (screen.get("_pending_confirm_binding") as Dictionary) == repeat_binding_before
		and (screen.get("_pending_target_event") as Dictionary) == repeat_event_before
		and str(screen.get("_selected_region_id")) == str(option.get("target_region_id"))
		and not confirm.disabled,
		"a repeated real CardFace press preserves the selected facility and exact target"
	)
	_expect(
		_intents.size() == repeat_intent_count,
		"a repeated real CardFace press never auto-submits the retained target"
	)
	screen.call("_cancel_current_action")
	_expect(
		str(screen.get("_selected_card_id")).is_empty()
		and (screen.get("_pending_confirm_binding") as Dictionary).is_empty()
		and (screen.get("_pending_target_event") as Dictionary).is_empty()
		and str(screen.get("_current_action_mode")) == "idle"
		and confirm.disabled,
		"explicit Cancel remains the only path that clears the retained facility choice"
	)
	repeated_card.queue_free()
	# Restore the deterministic fixture state for the pre-existing stale-retarget
	# cases below; this standalone card is intentionally not inserted into HandRail.
	screen.set("_selected_card_id", card_id)
	screen.set("_selected_card_definition_id", card.get("definition_id"))
	screen.set("_selected_card_color", card.get("primary_color"))
	screen.set("_selected_card_type", card.get("card_type"))
	screen.set("_current_action_mode", "card_play")
	screen.set("_current_action_source_surface", "hand_dock")

	# An invalid second map click must invalidate the first facility commitment.
	# This is a UI-state test: it does not invent an authority decision or submit
	# a card, and the deferred callback uses the same generation guard as Main.
	snapshot["match_id"] = "match.affordability.invalid-retarget"
	snapshot["batch_number"] = 2
	screen.set("_snapshot", snapshot)
	screen.set("_v075_snapshot", snapshot)
	screen.set("_pending_confirm_binding", option.duplicate(true))
	screen.set("_pending_target_event", {
		"card_definition_id": card.get("definition_id"),
		"color_id": "technology",
		"region_id": "region.001",
		"source_surface": "planet_map",
	})
	screen.set("_selected_region_id", "region.001")
	screen.set("_current_action_source_surface", "planet_map")
	var stale_generation := int(screen.get("_v076_facility_target_generation"))
	screen.set("_v076_facility_target_context", {
		"option": option.duplicate(true),
		"binding": option.duplicate(true),
		"source_surface": "planet_map",
		"card_instance_id": card_id,
		"card_definition_id": card.get("definition_id"),
		"viewer_id": "player.local",
		"match_id": snapshot.get("match_id"),
		"batch_number": snapshot.get("batch_number"),
	})
	screen.set("_v076_facility_target_resume_scheduled", true)
	screen.call_deferred("_resume_v076_facility_target", stale_generation)
	var stale_intent_count := _intents.size()
	screen.call("_handle_region_selection", "region.002", "planet_map")
	var invalid_generation := int(screen.get("_v076_facility_target_generation"))
	_expect(
		(screen.get("_pending_confirm_binding") as Dictionary).is_empty()
		and (screen.get("_pending_target_event") as Dictionary).is_empty()
		and (screen.get("_v076_facility_target_context") as Dictionary).is_empty(),
		"an invalid facility region clears the complete stale target commitment"
	)
	_expect(
		invalid_generation == stale_generation + 1
		and not bool(screen.get("_v076_facility_target_resume_scheduled")),
		"invalid retarget advances the generation and cancels its deferred resume"
	)
	_expect(
		str(screen.get("_selected_card_id")) == card_id
		and str(screen.get("_current_action_mode")) == "card_play"
		and str(screen.get("_selected_region_id")).is_empty(),
		"invalid retarget keeps the selected card in target mode without selecting the illegal region"
	)
	_expect(
		confirm.disabled
		and reason.visible
		and reason.text == screen.tr("这张牌不能放在这里。请选择高亮地区。")
		and _intents.size() == stale_intent_count,
		"invalid retarget disables Confirm, preserves the rejection, and submits no intent"
	)
	for _frame in range(3):
		await process_frame
	_expect(
		(screen.get("_pending_confirm_binding") as Dictionary).is_empty()
		and (screen.get("_v076_facility_target_context") as Dictionary).is_empty()
		and int(screen.get("_v076_facility_target_generation")) == invalid_generation,
		"the stale deferred callback cannot restore the former legal target"
	)

	# Read the same rejection from both player locales at each legal boundary.
	var original_locale := TranslationServer.get_locale()
	var original_phase := str(snapshot["phase"])
	var original_locked := bool(snapshot["submission_locked"])
	snapshot["map_player_projection"] = {"region_popup_by_id": {"region.002": {"display_name": "Region 03"}}}
	for locale in ["en", "zh_Hans"]:
		TranslationServer.set_locale(locale)
		for state in ["planning", "locked", "resolving"]:
			snapshot["phase"] = "resolving" if state == "resolving" else "submission"
			snapshot["submission_locked"] = state == "locked"
			screen.set("_v075_snapshot", snapshot)
			screen.call("_handle_region_selection", "region.002", "planet_map")
			var english := {
				"planning": "This card can't be played in Region 03. Choose a highlighted region.",
				"locked": "Your actions are locked. You can choose a target in the next play phase.",
				"resolving": "No target was selected. Choose a region during the play phase.",
			}
			var chinese := {
				"planning": "这张牌不能放在区域 03。请选择高亮地区。",
				"locked": "本轮行动已锁定，无法选择目标。",
				"resolving": "这次未选中目标。请在出牌阶段选择地区。",
			}
			var expected := str(english[state] if locale == "en" else chinese[state])
			_expect(
				reason.text == expected and confirm.disabled and _intents.size() == stale_intent_count,
				"%s %s rejects the click once with the correct reason: %s" % [locale, state, reason.text]
			)
	TranslationServer.set_locale(original_locale)
	snapshot["phase"] = original_phase
	snapshot["submission_locked"] = original_locked
	snapshot.erase("map_player_projection")

	# A region can remain legal in the published snapshot while fresh authority
	# rejects it. That second click must never leave the first region confirmable.
	var option_b := option.duplicate(true)
	option_b["target_region_id"] = "region.002"
	option_b["target_slot_id"] = "slot.region.002.market.technology"
	snapshot["legal_actions"] = [option, option_b]
	screen.set("_snapshot", snapshot)
	screen.set("_v075_snapshot", snapshot)
	screen.set("_pending_confirm_binding", option.duplicate(true))
	screen.set("_pending_target_event", {"region_id": "region.001"})
	screen.set("_v076_facility_target_context", {})
	screen.set("_v076_facility_target_resume_scheduled", false)
	screen.set("_selected_region_id", "region.001")
	var authority_flow := RejectingFacilityFlow.new()
	authority_flow.response_by_region = {
		"region.001": {
			"accepted": true,
			"reason_code": "none",
			"binding": option.duplicate(true),
		},
		"region.002": {
			"accepted": false,
			"reason_code": "target_invalid",
		},
	}
	root.add_child(authority_flow)
	screen.set("_v075_flow", authority_flow)
	var authority_generation := int(screen.get("_v076_facility_target_generation"))
	var authority_intent_count := _intents.size()
	var authority_reject_count := int(screen.get("_map_illegal_target_reject_count"))
	screen.call("_handle_region_selection", "region.002", "planet_map")
	_expect(
		not authority_flow.resolve_calls.is_empty()
		and str(authority_flow.resolve_calls.back().get("target_region_id", "")) == "region.002",
		"a projected-legal retarget reaches fresh authority for the newly clicked region"
	)
	_expect(
		(screen.get("_pending_confirm_binding") as Dictionary).is_empty()
		and (screen.get("_pending_target_event") as Dictionary).is_empty()
		and (screen.get("_v076_facility_target_context") as Dictionary).is_empty(),
		"fresh authority rejection cannot retain the former region commitment"
	)
	_expect(
		int(screen.get("_v076_facility_target_generation")) == authority_generation + 1
		and not bool(screen.get("_v076_facility_target_resume_scheduled")),
		"fresh authority rejection invalidates every older deferred target resume"
	)
	_expect(
		str(screen.get("_selected_card_id")) == card_id
		and str(screen.get("_current_action_mode")) == "card_play"
		and str(screen.get("_selected_region_id")).is_empty()
		and confirm.disabled,
		"authority rejection keeps the card selectable but clears the rejected region and Confirm"
	)
	_expect(
		reason.visible
		and reason.text.contains("目标已变化")
		and reason.text.contains("重新选择")
		and int(screen.get("_map_illegal_target_reject_count")) == authority_reject_count + 1
		and _intents.size() == authority_intent_count,
		"authority rejection gives a player-safe retry message, counts the map reject, and emits no intent"
	)
	screen.call("_confirm_current_action")
	_expect(
		_intents.size() == authority_intent_count,
		"direct confirmation after authority rejection cannot submit the former legal region"
	)
	authority_flow.response_by_region["region.002"] = {
		"accepted": true,
		"reason_code": "none",
		"binding": option_b.duplicate(true),
	}
	screen.call("_handle_region_selection", "region.002", "planet_map")
	_expect(
		str((screen.get("_pending_confirm_binding") as Dictionary).get("target_region_id", "")) == "region.002"
		and str((screen.get("_pending_target_event") as Dictionary).get("region_id", "")) == "region.002"
		and str(screen.get("_selected_region_id")) == "region.002"
		and not confirm.disabled,
		"retrying the same region after fresh authority acceptance binds only the new target"
	)

	# Publication pending is not a rejection: hold B, remove A's event, and do
	# not increase the illegal-target counter while the canonical view catches up.
	screen.set("_pending_confirm_binding", option.duplicate(true))
	screen.set("_pending_target_event", {"region_id": "region.001"})
	screen.set("_selected_region_id", "region.001")
	authority_flow.response_by_region["region.002"] = {
		"accepted": false,
		"reason_code": "projection_publication_pending",
	}
	var pending_reject_count := int(screen.get("_map_illegal_target_reject_count"))
	var pending_intent_count := _intents.size()
	screen.call("_handle_region_selection", "region.002", "planet_map")
	var held_context := screen.get("_v076_facility_target_context") as Dictionary
	_expect(
		str((held_context.get("option", {}) as Dictionary).get("target_region_id", "")) == "region.002"
		and (screen.get("_pending_target_event") as Dictionary).is_empty()
		and (screen.get("_pending_confirm_binding") as Dictionary).is_empty()
		and str(screen.get("_selected_region_id")) == "region.002"
		and str(screen.get("_current_action_source_surface")) == "planet_map"
		and confirm.disabled,
		"publication pending holds only the new target and removes the former confirmation event"
	)
	_expect(
		int(screen.get("_map_illegal_target_reject_count")) == pending_reject_count
		and _intents.size() == pending_intent_count,
		"publication pending is not counted as an illegal target and emits no intent"
	)
	authority_flow.queue_free()

	var military_card := card.duplicate(true)
	military_card["instance_id"] = "dbg.ui.military"
	military_card["definition_id"] = "military.submarine_fleet.life.rank_1"
	military_card["card_type"] = "military"
	_expect(bool((screen.call("_card_submission_asset_affordability", "dbg.ui.military") as Dictionary).get("accepted", false)), "a private military card absent from the public affordability map retains its separate direct-action policy")
	screen.queue_free()
	print("V076_CARD_SUBMISSION_AFFORDABILITY_UI_TEST|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
