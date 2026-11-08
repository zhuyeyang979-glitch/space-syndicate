extends SceneTree

# Formal Main composition + signal/private-view contract fixture.
# This driver does NOT inject an authoritative game state, perform natural
# gameplay, prove economic balance, or provide visual/performance acceptance.
const MainScene := preload("res://scenes/main.tscn")
const FlowScript := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Setup := preload("res://scripts/v076/chapter/v076_chapter_runtime_setup_contract.gd")
var _checks := 0
var _failures: Array[String] = []
var _main: Node
var _captured: Array[Dictionary] = []

class OwnerSpy extends Node:
	var calls: Array[Dictionary] = []
	func local_player_id() -> String:
		return "player.1"
	func queue_commodity_install(actor: String, card: String, slot: String, mode: String) -> Dictionary:
		calls.append({"kind": "queue", "actor": actor, "card": card, "slot": slot, "mode": mode})
		return {"accepted": true, "reason_code": "fixture_queued", "player_message": "商品安装已加入本轮行动（零资产费，占1个行动）"}
	func merge_commodity_pair(actor: String, left: String, right: String) -> Dictionary:
		calls.append({"kind": "merge", "actor": actor, "left": left, "right": right})
		return {"accepted": true, "reason_code": "fixture_merged"}

class IntentSpy extends Node:
	var sequence := 0
	func issue_intent(kind: String, parameters: Dictionary) -> Dictionary:
		sequence += 1
		return {"intent_id": "ui.fixture.%d" % sequence, "intent_kind": kind, "parameters": parameters.duplicate(true)}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var size := Vector2i(1280, 800)
	for argument in OS.get_cmdline_user_args():
		if argument == "--commodity-ui-size=1600x960":
			size = Vector2i(1600, 960)
	root.size = size
	root.content_scale_size = size
	_test_flow_contract()
	_main = MainScene.instantiate()
	root.add_child(_main)
	current_scene = _main
	for unused in range(8):
		await process_frame
	var screen := _main.get_node_or_null("V075GameScreen") as Control
	_expect(screen != null and screen.is_node_ready(), "formal Main owns a ready Screen")
	if screen != null:
		_test_screen_contract(screen)
	if is_instance_valid(_main):
		current_scene = null
		_main.queue_free()
	for unused in range(5):
		await process_frame
	print("V076_COMMODITY_FORMAL_UI_CONTRACT|%s" % JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks, "failures": _failures, "resolution": [size.x, size.y],
		"formal_main_composition": true, "natural_gameplay": false,
		"visual_acceptance": false, "performance_acceptance": false,
		"evidence_kind": "PRIVATE_DTO_AND_BUTTON_SIGNAL_FIXTURE",
	}))
	quit(0 if _failures.is_empty() else 1)

func _test_flow_contract() -> void:
	var flow := FlowScript.new()
	var owner := OwnerSpy.new()
	flow.set("_runtime_owner", owner)
	flow.set("_composition_ready", true)
	_expect((flow.call("_commodity_setup_for_validated_chapter", {}) as Dictionary).is_empty(), "free play defaults to legacy")
	for chapter_id in Catalog.chapter_ids():
		var contract: Dictionary = Catalog.start_contract(chapter_id)
		var setup: Dictionary = flow.call("_commodity_setup_for_validated_chapter", contract)
		var opted_in := chapter_id in [Catalog.FIRST_CHAPTER_ID, Catalog.SECOND_CHAPTER_ID]
		_expect(not setup.is_empty() if opted_in else setup.is_empty(), "only first two sealed chapters opt in: " + chapter_id)
		if opted_in:
			_expect(setup == {"economic_policy": "commodity_chain_candidate_v1", "profile_id": "commodity_chain_candidate_v1"}, "chapter economics are explicit exact independent setup")
		var parameters := (contract.get("game_parameters", {}) as Dictionary).duplicate(true)
		_expect(bool(Setup.validate_request(contract, parameters).get("valid", false)), "existing chapter sealed contract remains valid")
		parameters["economic_policy"] = "commodity_chain_candidate_v1"
		_expect(not bool(Setup.validate_request(contract, parameters).get("valid", false)), "UI cannot smuggle economics into sealed game_parameters")
	var queue: Dictionary = flow.call("submit_intent", {
		"intent_id": "fixture.queue.1", "intent_kind": "commodity.queue",
		"parameters": {"actor_id": "opponent", "card_instance_id": "commodity.a", "target_slot_id": "slot.a", "commodity_mode": "production", "binding": {"forged": true}},
	})
	_expect(bool(queue.get("accepted", false)), "typed queue result is bound as an application receipt")
	_expect(owner.calls.size() == 1 and owner.calls[0] == {"kind": "queue", "actor": "player.1", "card": "commodity.a", "slot": "slot.a", "mode": "production"}, "Flow passes only IDs/mode to real local actor; ignores forged binding")
	var merged: Dictionary = flow.call("submit_intent", {
		"intent_id": "fixture.merge.1", "intent_kind": "merge.commodity",
		"parameters": {"actor_id": "opponent", "left_instance_id": "commodity.a", "right_instance_id": "commodity.b"},
	})
	_expect(bool(merged.get("accepted", false)) and owner.calls.size() == 2 and owner.calls[1].get("actor") == "player.1", "commodity merge uses the existing local actor boundary")
	flow.free()
	owner.free()

func _fixture() -> Dictionary:
	var cards: Array = [
		{"instance_id": "commodity.a", "commodity_id": "goods.a", "primary_color": "industry", "level": 2, "locked": false},
		{"instance_id": "commodity.b", "commodity_id": "goods.a", "primary_color": "industry", "level": 1, "locked": false},
	]
	var zero := {"industry": 0, "commerce": 0, "science": 0, "culture": 0, "military": 0, "ecology": 0, "any": 0}
	var production := {
		"action_domain": "commodity", "source_kind": "commodity_card",
		"card_instance_id": "commodity.a", "commodity_id": "goods.a", "level": 2,
		"primary_color": "industry", "target_slot_id": "slot.a", "target_facility_id": "facility.a",
		"target_region_id": "region.001", "facility_type": "factory",
		"commodity_mode": "production", "asset_cost": zero,
		"action_slot_cost": 1, "available_from_batch_id": 0,
	}
	var demand := production.duplicate(true)
	demand["target_slot_id"] = "slot.b"
	demand["target_facility_id"] = "facility.b"
	demand["facility_type"] = "market"
	demand["commodity_mode"] = "demand"
	return {
		"viewer_id": "player.1", "phase": "submission", "submission_locked": false,
		"commodity_economy": {"economic_policy": "commodity_chain_candidate_v1", "profile_id": "commodity_chain_candidate_v1", "owner_id": "player.1"},
		"personal_dbg": {"facts": {"hand": [], "hand_count": 0, "commodity_inventory": cards, "commodity_inventory_count": 2, "eligible_commodity_merge_pairs": [["commodity.a", "commodity.b"]]}},
		"commodity_install_actions": [production, demand],
		"commodity_install_disabled_reasons_by_card": {},
	}

func _test_screen_contract(screen: Control) -> void:
	# Disconnect this fixture Screen's production dispatch, then record exact
	# typed intents. The real RuntimeOwner is neither replaced nor mutated.
	for connection in screen.get_signal_connection_list("application_intent_requested"):
		screen.disconnect("application_intent_requested", connection["callable"])
	var spy := IntentSpy.new()
	_main.add_child(spy)
	screen.set("_flow", spy)
	screen.connect("application_intent_requested", func(intent: Dictionary) -> void: _captured.append(intent.duplicate(true)))
	var snapshot := _fixture()
	screen.set("_v075_snapshot", snapshot)
	screen.set("_snapshot", snapshot.duplicate(true))
	_expect(bool(screen.call("_commodity_candidate_enabled")), "matching own private economy enables commodity configuration")
	_expect((screen.call("_commodity_install_options", "commodity.a") as Array).size() == 2, "two real DTO modes are discoverable")
	var before := snapshot.duplicate(true)
	var unknown := screen.call("_commodity_card_by_id", "hidden.opponent.card") as Dictionary
	_expect(unknown.is_empty(), "unknown/rival card lookup is closed")
	_expect(snapshot == before, "private-view reads do not mutate authority projection")
	var contaminated := snapshot.duplicate(true)
	(contaminated["commodity_economy"] as Dictionary)["owner_id"] = "opponent"
	screen.set("_v075_snapshot", contaminated)
	_expect((screen.call("_commodity_install_options", "commodity.a") as Array).is_empty(), "foreign owner economy never reveals legal targets")
	var invalid_cost := snapshot.duplicate(true)
	((invalid_cost["commodity_install_actions"] as Array)[0]["asset_cost"] as Dictionary)["any"] = 1
	screen.set("_v075_snapshot", invalid_cost)
	_expect((screen.call("_commodity_install_options", "commodity.a", "production") as Array).is_empty(), "UI never advertises zero fee for a nonzero option")
	screen.set("_v075_snapshot", snapshot)
	var options := screen.call("_commodity_install_options", "commodity.a", "production") as Array
	var binding := (options[0] as Dictionary).duplicate(true)
	_expect(not binding.has("native_card") and not binding.has("binding") and not binding.has("claim_receipt_ids"), "menu DTO excludes Native proof/provenance/binding")
	screen.set("_selected_commodity_item", screen.call("_commodity_card_by_id", "commodity.a"))
	screen.set("_pending_confirm_binding", binding)
	screen.set("_current_action_mode", "commodity_install")
	screen.call("_update_current_action_panel")
	var confirm := screen.get_node("%CurrentActionConfirmButton") as Button
	_expect(not confirm.disabled and confirm.text == "确认配置", "formal action tray offers explicit configuration confirmation")
	confirm.pressed.emit()
	_expect(_captured.size() == 1 and _captured[0].get("intent_kind") == "commodity.queue", "real confirm Button signal issues typed commodity.queue")
	if not _captured.is_empty():
		_expect((_captured[0].get("parameters", {}) as Dictionary) == {"card_instance_id": "commodity.a", "target_slot_id": "slot.a", "commodity_mode": "production"}, "confirmation emits identifiers/mode only")
	confirm.pressed.emit()
	_expect(_captured.size() == 1, "pending confirmation cannot emit twice")
	screen.set("_action_submission_pending", false)
	var stale := snapshot.duplicate(true)
	stale["commodity_install_actions"] = []
	screen.set("_v075_snapshot", stale)
	screen.call("_confirm_current_action")
	_expect(_captured.size() == 1, "stale target cannot be queued from cached metadata")
	screen.set("_v075_snapshot", snapshot)
	var pairs := screen.call("_commodity_merge_pairs") as Array
	_expect(pairs.size() == 1, "existing lawful L2+L1 pair is preserved; UI adds no same-level rule")
	screen.set("_pending_confirm_binding", pairs[0])
	screen.set("_current_action_mode", "commodity_merge")
	screen.call("_update_current_action_panel")
	_expect(not confirm.disabled and confirm.text == "确认免费合成", "existing free merge has explicit pair confirmation")
	confirm.pressed.emit()
	_expect(_captured.size() == 2 and _captured[1].get("intent_kind") == "merge.commodity", "merge Button issues separate native merge intent")
	screen.set("_action_submission_pending", false)
	screen.set("_current_action_mode", "idle")
	screen.set("_pending_confirm_binding", {})
	var pending_text := str(screen.call("_commodity_receipt_message", {"accepted": true}, "commodity.queue"))
	_expect(pending_text.contains("锁定") and not pending_text.contains("已生效"), "queue acceptance is never shown as installation success")
	var final_row := {
		"accepted": true, "action_domain": "commodity", "outcome_id": "commodity_action_resolved",
		"reason_code": "commodity_install_committed", "effect_committed": true,
		"anonymous_action_id": "anonymous.fixture.1", "card_instance_id": "must.not.echo", "owner_id": "must.not.echo",
	}
	var public_display := screen.call("_public_history_entry", final_row) as Dictionary
	_expect(public_display.get("status_label") == "RESOLVED" and public_display.get("result_label") == "商品配置已生效", "final effect-committed result is understandable")
	_expect(not JSON.stringify(public_display).contains("must.not.echo") and not public_display.has("card_instance_id") and not public_display.has("owner_id"), "public feedback never echoes card/owner/private target")
	final_row["effect_committed"] = false
	_expect((screen.call("_public_history_entry", final_row) as Dictionary).get("status_label") == "UNCONFIRMED", "accepted processing does not imply a committed effect")
	_expect(not str(screen.call("_commodity_reason_text", "internal.enum.never_display")).contains("internal.enum"), "unknown internal reasons use player language")
	screen.call("_cancel_current_action")

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
