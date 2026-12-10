extends "res://tests/v076_actual_main_first_action_input_check.gd"

# Reuse the production Main lobby click and viewport mouse driver.
# Setup fields are populated as fixture inputs; no gameplay intents injected.
const ROLES := [
	["factory", "08", "region.007", "Load to produce"],
	["market", "11", "region.010", "Load to add demand"],
]
const PAIR_HINT := "A neighboring factory and market can trade if both load the same good."
const CardDetail := preload("res://scripts/ui/v076/v076_readable_card_detail.gd")

var _qa_zh := false

func _run() -> void:
	_qa_zh = OS.get_cmdline_user_args().has("--first-trade-zh")
	if _qa_zh:
		var appdata := OS.get_environment("APPDATA").replace("\\", "/").to_lower()
		var isolated := ProjectSettings.globalize_path("user://").replace("\\", "/").to_lower()
		var path := "user://presentation_language.cfg"
		if not appdata.begins_with("e:/spacesyndicatedata/profiles/first-trade-zh-") \
				or not isolated.begins_with(appdata + "/") or FileAccess.file_exists(path):
			printerr("Use a fresh disposable first-trade-zh QA user directory")
			quit(1)
			return
		var config := ConfigFile.new()
		config.set_value("presentation", "language", "zh-Hans")
		if config.save(path) != OK:
			printerr("Unable to provision QA locale preference")
			quit(1)
			return
	await super._run()


func _check_first_action() -> void:
	if TranslationServer.get_locale() != ("zh_Hans" if _qa_zh else "en"):
		_entry_fail("ordinary lobby did not load the expected QA locale")
		return
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	for i in range(6):
		await process_frame
	var screen := current_scene.get_node("%V075GameScreen") as Control
	var flow := current_scene.get_node("%V075RuntimeComposition")
	var loading := current_scene.get_node("V075NewGameLoadingOverlay") as Control
	var shell := screen.find_child("MenuModalOverlay", true, false) as Control
	var setup := screen.find_child("StartOverlay", true, false) as Control
	var seed := screen.find_child("SeedInput", true, false) as LineEdit
	var players := screen.find_child("PlayerCountOption", true, false) as OptionButton
	var start := screen.find_child("StartConfiguredButton", true, false) as Button
	var index := -1
	for i in range(players.item_count):
		if int(players.get_item_metadata(i)) == 4:
			index = i
			break
	if index < 0:
		_entry_fail("four players is absent from visible setup")
		return
	players.select(index)
	seed.text = "900626427"
	var got: Dictionary = await _entry_click(start, screen, "trade_hint_start")
	if got.get("delivered") != true:
		_entry_fail("normal setup Start click not delivered")
		return
	var deadline := Time.get_ticks_msec() + 60000
	var snapshot: Dictionary = {}
	while Time.get_ticks_msec() < deadline:
		snapshot = screen.get("_snapshot") as Dictionary
		if snapshot.get("match_started") == true and snapshot.get("phase") == "submission" \
				and int(snapshot.get("batch_number", -1)) == 1 and not loading.is_visible_in_tree() \
				and not setup.is_visible_in_tree() and not shell.is_visible_in_tree():
			break
		await process_frame
	if Time.get_ticks_msec() >= deadline:
		_entry_fail("did not reach normal first submission")
		return
	var coach := screen.find_child("CoachSkipAll", true, false) as Button
	if is_instance_valid(coach) and coach.is_visible_in_tree():
		await _entry_click(coach, screen, "trade_hint_coach_skip")
	for i in range(4):
		await process_frame
	var receipts: Array[String] = []
	flow.connect("receipt_ready", func(r: Dictionary) -> void:
		receipts.append(str(r.get("intent_kind", ""))))
	var owner := flow.get_node("V075RuntimeOwner")
	var viewer := str(owner.call("local_player_id"))
	var queue_before: Array = owner.get("_queued_by_player").get(viewer, []).duplicate(true)
	for spec: Array in ROLES:
		var row := await _trade_hint_role(screen, flow, spec)
		_entry_result[spec[0]] = row
		if row.get("ok") != true:
			_entry_fail(str(row.get("failure", "unknown trade hint failure")))
			return
	if receipts.has("card.queue") or receipts.has("commodity.queue") or receipts.has("submission.lock") \
			or queue_before != owner.get("_queued_by_player").get(viewer, []):
		_entry_fail("preview/cancel altered the player queue")
		return
	_entry_result["receipts"] = receipts
	_entry_result["viewport"] = {"width": root.size.x, "height": root.size.y}
	_entry_result["locale"] = TranslationServer.get_locale()
	_report["no_pixels_captured"] = false
	print("STANDARD_FIRST_TRADE_HINT|status=PASS|preview_only=true")
	_entry_complete = true
	_finish(true)

func _read_starter_with_pointer(source: Control, hand: Node, screen: Control) -> String:
	var initial_selection: String = screen.get("_selected_card_id")
	var initial_drags: int = screen.get("_manual_drag_start_count")
	await _reader_pointer(source.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	var panel := CardDetail.active_for(source)
	if not is_instance_valid(panel):
		return "right-click did not open the starter detail"
	var scroll := panel.find_child("ReadableCardDetailScroll", true, false) as ScrollContainer
	var close_button := panel.find_child("ReadableCardDetailCloseButton", true, false) as Button
	var overlap := Rect2()
	for child in hand.get_children():
		if child is Control and child != source and child.is_visible_in_tree() and child.has_method("payload"):
			overlap = scroll.get_global_rect().intersection(child.get_global_rect()).grow(-4.0)
			if overlap.has_area():
				break
	if not overlap.has_area():
		return "no second visible card behind the open detail"
	var position := overlap.get_center()
	var previous := scroll.scroll_vertical
	await _reader_pointer(position, MOUSE_BUTTON_WHEEL_DOWN)
	var hovered := root.gui_get_hovered_control()
	if scroll.scroll_vertical <= previous or hovered == null or not panel.is_ancestor_of(hovered):
		return "detail did not receive the wheel over another card: %s; offset %d -> %d" % [str(hovered), previous, scroll.scroll_vertical]
	await _reader_pointer(position, MOUSE_BUTTON_LEFT)
	if not is_instance_valid(panel) or not panel.is_visible_in_tree() or screen.get("_selected_card_id") != initial_selection or screen.get("_manual_drag_start_count") != initial_drags:
		return "reading the detail selected or armed a drag on the underlying hand"
	var closed := await _entry_click(close_button, screen, "close_starter_card_detail")
	if not closed.get("delivered") or is_instance_valid(CardDetail.active_for(source)) or screen.get("_selected_card_id") != initial_selection or screen.get("_manual_drag_start_count") != initial_drags:
		return "the detail Close button did not dismiss it without acting on the hand"
	return ""


func _reader_pointer(position: Vector2, button: MouseButton) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion, true)
	await process_frame
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.global_position = position
		event.button_index = button
		event.pressed = down
		event.button_mask = (1 << (button - 1)) if down else 0
		root.push_input(event, true)
		await process_frame


func _trade_hint_role(screen: Control, flow: Node, spec: Array) -> Dictionary:
	var role: String = spec[0]
	var number: String = spec[1]
	var region: String = spec[2]
	var copy: String = ("装货后生产" if role == "factory" else "装货后产生需求") if _qa_zh else spec[3]
	var definition := "starter.facility.%s.commerce.rank_1" % role
	var hand := screen.get("_hand_rail") as Node
	var selected: Control = null
	var id := ""
	for node in hand.get_children():
		var card := node as Control
		if card == null or not card.is_visible_in_tree() or not card.has_method("payload"):
			continue
		var payload: Dictionary = card.call("payload")
		if payload.get("definition_id") == definition:
			selected = card
			id = str(payload.get("instance_id", ""))
			break
	if selected == null:
		return {"failure": "starter is not present: " + definition}
	var public_trade: Dictionary = (flow.call("local_snapshot") as Dictionary).get("standard_trade_public", {})
	if public_trade.get("available") != true:
		return {"failure": "the ordinary table did not advertise its standard trade projection"}
	var presentation: Dictionary = selected.call("presentation_data")
	var preview := CardDetail.hand_preview_text(presentation)
	var detail_text := CardDetail.authorized_text(presentation)
	var purpose := ("装同色商品可生产" if role == "factory" else "装同色商品增需求") if _qa_zh else ("Load matching goods to produce them." if role == "factory" else "Load matching goods to raise demand.")
	var sale := "成交时卖方收款，成交额计入市场所在地区的商品 GDP。" if _qa_zh else "the seller gets paid and the sale value counts toward commodity GDP in the market's region."
	if not preview.contains(purpose) or not detail_text.contains(sale):
		return {"failure": "starter hand does not distinguish its actual trade role: " + preview, "details": detail_text}
	if role == "factory":
		var pointer_failure := await _read_starter_with_pointer(selected, hand, screen)
		if not pointer_failure.is_empty():
			return {"failure": pointer_failure}
	var card_click: Dictionary = await _entry_click(selected, screen, "trade_hint_select_" + role)
	if card_click.get("delivered") != true or screen.get("_selected_card_id") != id:
		return {"failure": "starter click not selected: " + role}
	var rail := screen.get("_virtual_target_rail") as Control
	if not rail.is_visible_in_tree():
		var host := screen.get("_target_rail") as Node
		for node in host.get_children():
			if node is Button and node.is_visible_in_tree() and not node.disabled:
				await _entry_click(node, screen, "trade_hint_open_rail")
				break
	if not rail.is_visible_in_tree():
		return {"failure": "target rail did not open"}
	if rail.call("is_collapsed"):
		await _entry_click(rail.get("_toggle_button"), screen, "trade_hint_expand_rail")
	rail.call("set_search_text", number)
	for i in range(3):
		await process_frame
	var target: Button = null
	var entries: Array = rail.get("_filtered_entries")
	for node: Button in rail.get("_row_pool"):
		var index := int(node.get_meta("entry_index", -1))
		if not node.is_visible_in_tree() or node.disabled or index < 0 or index >= entries.size():
			continue
		var option: Dictionary = entries[index]
		var row_binding: Dictionary = option.get("binding", {})
		if option.get("entry_kind") == "target_binding" and row_binding.get("card_instance_id") == id \
				and row_binding.get("target_region_id") == region and row_binding.get("facility_action_mode") == "BUILD_NEW":
			target = node
			break
	if target == null:
		return {"failure": "no rendered build target: " + region}
	var expected: Dictionary = flow.call("resolve_map_target", id, region, role, "commerce", "BUILD_NEW")
	var hit: Dictionary = await _entry_click(target, screen, "trade_hint_select_" + region)
	var confirm := screen.get("_current_action_confirm_button") as Button
	var detail := screen.get("_current_action_details") as Label
	var scroll := screen.get("_current_action_details_scroll") as ScrollContainer
	for i in range(20):
		if confirm.is_visible_in_tree() and not confirm.disabled:
			break
		await process_frame
	var actual: Dictionary = screen.get("_pending_confirm_binding")
	var typed: Dictionary = expected.get("binding", {})
	if hit.get("delivered") != true or expected.get("accepted") != true or actual.is_empty() \
			or not confirm.is_visible_in_tree() or confirm.disabled or screen.get("_action_submission_pending"):
		return {"failure": "legal target did not reach confirmation preview: " + region}
	for key in ["card_instance_id", "target_region_id", "target_slot_id", "facility_action_mode", "asset_cost"]:
		if not actual.has(key) or actual.get(key) != typed.get(key):
			return {"failure": "preview binding differs for %s: %s" % [region, key]}
	var prefix := "免费建造" if _qa_zh else "Free build"
	var pair := "相邻工厂与市场装入同款商品后可以交易。" if _qa_zh else PAIR_HINT
	var substantive := detail.text.contains(copy) and detail.text.begins_with(prefix) and detail.text.contains(number)
	var visible := detail.is_visible_in_tree() and detail.get_global_rect().intersection(scroll.get_global_rect()) \
		.intersection(root.get_visible_rect()).has_area()
	var fully_visible := detail.get_line_count() == 2 and detail.get_global_rect().end.y <= scroll.get_global_rect().end.y + 0.5
	if not substantive or not visible or not fully_visible or not scroll.tooltip_text.contains(pair):
		await RenderingServer.frame_post_draw
		var screenshot := _evidence_root + "/first-trade-" + role + "-failure.png"
		var captured := root.get_texture().get_image().save_png(screenshot) == OK
		return {"failure": "visible localized detail or tooltip missing: " + detail.text,
			"content_ok": substantive, "visible": visible, "two_lines_fit": fully_visible,
			"lines": detail.get_line_count(), "label_rect": str(detail.get_global_rect()),
			"scroll_rect": str(scroll.get_global_rect()), "scroll_offset": scroll.scroll_vertical,
			"tooltip": scroll.tooltip_text, "pair_found": scroll.tooltip_text.contains(pair),
			"hand_preview": preview, "captured": captured}
	var seen := {"ok": true, "details": detail.text, "tooltip": scroll.tooltip_text, "region": region,
		"hand_preview": preview, "hand_full_detail": detail_text, "tag": "tooltip content checked; hover pixels not tested"}
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_evidence_root + "/first-trade-" + role + ".png") != OK:
		return {"failure": "cannot write preview screenshot: " + role}
	var cancel := screen.get("_current_action_cancel_button") as Button
	var cancelled: Dictionary = await _entry_click(cancel, screen, "trade_hint_cancel_" + role)
	if cancelled.get("delivered") != true or screen.get("_current_action_mode") != "idle" \
			or not (screen.get("_pending_confirm_binding") as Dictionary).is_empty() \
			or (confirm.is_visible_in_tree() and not confirm.disabled) \
			or detail.text.contains(copy) or scroll.tooltip_text.contains(pair):
		return {"failure": "cancel did not reset preview/hint: " + role}
	return seen
