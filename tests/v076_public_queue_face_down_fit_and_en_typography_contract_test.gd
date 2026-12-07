extends SceneTree

const MAIN := preload("res://scenes/main.tscn")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)
		push_error("M26_PUBLIC_QUEUE_TYPOGRAPHY_FAIL: " + label)


func _has_cjk_punct(s: String) -> bool:
	for ch in ["“", "”", "，", "。", "：", "；", "（", "）", "！", "？", "、"]:
		if s.contains(ch):
			return true
	return false


func _set_lang(menu: Node, lang: String) -> void:
	var cur: Dictionary = (menu.call("get_presentation_settings_snapshot") as Dictionary).duplicate(true)
	cur["language"] = lang
	menu.call("_on_commercial_settings_changed", cur)
	for _i in range(6):
		await process_frame


func _dismiss_coach(screen: Control) -> void:
	var coach := screen.get("_coach_marks") as Node
	if coach != null:
		var skip := coach.find_child("CoachSkipAll", true, false) as Button
		if is_instance_valid(skip) and skip.is_visible_in_tree():
			skip.pressed.emit()
			for _i in range(4):
				await process_frame


func _run() -> void:
	# 1. Verify menu_en.po has 0 stray fullwidth CJK punctuation in any msgstr
	var po_text := FileAccess.get_file_as_string("res://localization/menu_en.po")
	var bad_lines := 0
	for line in po_text.split("\n"):
		if line.begins_with("msgstr ") and _has_cjk_punct(line.substr(7)):
			bad_lines += 1
	_expect(bad_lines == 0, "localization/menu_en.po has 0 stray fullwidth CJK punctuation in EN msgstr (found=%d)" % bad_lines)

	# 2. Boot 4-seat game, populate Public Queue with live AI face-down cards, verify clean fit & hidden detail hint
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	var main := MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame
	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control
	await _set_lang(menu, "en")

	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	for _i in range(16):
		await process_frame
	menu.call("close_to_table")
	for _i in range(6):
		await process_frame
	await _dismiss_coach(screen)
	var arr := screen.find_child("CentralPublicActionArrangement", true, false) as Control
	_expect(arr != null, "CentralPublicActionArrangement present")
	var rail := arr.find_child("PublicCardFaceRail", true, false) as Control if arr != null else null
	for _w in range(40):
		if rail != null and rail.get_child_count() >= 1:
			break
		await create_timer(0.1).timeout
		await process_frame
	flow.set_process(false)
	if arr != null:
		var handle := arr.find_child("PublicArrangementDrawerHandle", true, false) as Button
		if handle != null and handle.is_visible_in_tree():
			handle.pressed.emit()
			for _i in range(6):
				await process_frame
		var toggle := arr.find_child("PopoutToggle", true, false) as Button
		if toggle != null and toggle.is_visible_in_tree() and toggle.atr(toggle.text) != "Collapse":
			toggle.pressed.emit()
			for _i in range(6):
				await process_frame
	var public_cards: Array[Control] = []
	if arr != null:
		for n in arr.find_children("*", "Control", true, false):
			if n.has_method("get_card_data") and n.is_visible_in_tree():
				var data: Variant = n.call("get_card_data")
				if data is Dictionary and str((data as Dictionary).get("kind", "")) == "public_projection":
					public_cards.append(n as Control)
	_expect(public_cards.size() >= 1, "At least 1 visible face-down public_projection card in Public Queue (found=%d)" % public_cards.size())
	var hints_visible := 0
	var cost_overflows := 0
	for card in public_cards:
		var hint := card.find_child("CardDetailHint", true, false) as Label
		if hint != null and hint.is_visible_in_tree():
			hints_visible += 1
		var cost_lbl := card.get("cost_label") as Label
		var cost_badge := card.get_node_or_null("CardFrame/CardMargin/CardRows/Header/CostBadge") as Control
		if cost_lbl != null and cost_badge != null:
			var f := cost_lbl.get_theme_font("font")
			var fsz := cost_lbl.get_theme_font_size("font_size")
			if f != null:
				var txt_w := f.get_string_size(cost_lbl.atr(cost_lbl.text), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
				if txt_w > cost_badge.size.x + 1.0:
					cost_overflows += 1
	_expect(hints_visible == 0, "Public Queue face-down cards hide bottom CardDetailHint (visible=%d)" % hints_visible)
	_expect(cost_overflows == 0, "Public Queue face-down Anonymous pill fits inside CostBadge without overflow (overflows=%d)" % cost_overflows)

	# 3. Verify 1366x768 and 1920x1080 responsive table stability and Goods flow 14-item live EN/ZH sync
	for res in [Vector2i(1366, 768), Vector2i(1920, 1080)]:
		root.size = res
		root.content_scale_size = res
		for _i in range(6):
			await process_frame
		_expect(screen.get_global_rect().size.is_equal_approx(Vector2(res)), "GameScreen matches viewport %s" % str(res))

	var flow_mb: MenuButton = null
	for mb in screen.find_children("*", "MenuButton", true, false):
		var m := mb as MenuButton
		if m.is_visible_in_tree() and m.atr(m.text).contains("Goods flow"):
			flow_mb = m
			break
	_expect(flow_mb != null and flow_mb.get_popup().item_count == 14, "Goods flow dropdown lists all 14 entries (2 controls + 12 active goods)")
	if flow_mb != null:
		_expect(flow_mb.get_popup().get_item_text(4) == "Dream Fragrance", "Goods flow EN entry contains Dream Fragrance")
		await _set_lang(menu, "zh-Hans")
		_expect(flow_mb.get_popup().get_item_text(4) == "梦境香氛", "Goods flow ZH entry switches live to 梦境香氛")
		await _set_lang(menu, "en")

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_PUBLIC_QUEUE_FIT_AND_EN_TYPOGRAPHY|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
