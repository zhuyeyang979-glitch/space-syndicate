extends SceneTree

const CodexLocalizer := preload("res://scripts/ui/codex/codex_text_localizer.gd")
const RulesSnapshot := preload("res://scripts/viewmodels/rules_quick_reference_snapshot_v06.gd")
const CompendiumHubSnapshot := preload("res://scripts/viewmodels/compendium_hub_snapshot.gd")
const MenuLifecycle := preload("res://scripts/runtime/menu_lifecycle_application_flow_controller.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 800)
	var app: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(app)
	await _frames(8)

	var overlay := app.get_node("V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay") as Control
	var lifecycle := app.get_node("%CommercialMenuLifecycleApplicationFlowController") as Node
	var codex_surface := overlay.call("get_codex_surface") as Control
	var source := app.get_node("CardCodexPublicSourceService") as Node

	# 1. Verify English locale
	TranslationServer.set_locale("en")
	lifecycle.call("open_root_menu")
	await _frames(4)
	_check_lobby_button_padding(overlay, "en")

	# Rules in English
	lifecycle.call("_open_static_rules")
	await _frames(4)
	_check_no_cjk_in_subtree(overlay, "en_rules_standard")

	# v0.6 Rules snapshot board in English
	var board := (load("res://scenes/ui/RulesQuickReferenceBoard.tscn") as PackedScene).instantiate() as Control
	root.add_child(board)
	await _frames(2)
	board.call("set_board", RulesSnapshot.compose(1120.0))
	await _frames(2)
	_check_no_cjk_in_subtree(board, "en_rules_v06")
	root.remove_child(board)
	board.queue_free()
	await _frames(2)

	# Credits in English
	lifecycle.call("_open_credits")
	await _frames(4)
	_check_no_cjk_in_subtree(overlay, "en_credits")

	# Card Library Browser + Detail across all 3 domains (facility/warehouse, monster, military) in English
	lifecycle.call("open_root_menu")
	await _frames(3)
	var lobby := overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var comp_btn := lobby.call("get_action_button", "compendium") as Button
	_expect(comp_btn != null, "en: compendium button exists")
	comp_btn.emit_signal("pressed")
	await _frames(6)
	_check_no_cjk_in_subtree(overlay, "en_codex_browser_page1")

	var browser := codex_surface.get("card_browser") as Control
	var chips_row := browser.find_child("CardCodexCategoryChipRow", true, false) as Control
	_expect(chips_row != null and chips_row.get_child_count() == 4, "en: 4 category filter chips rendered")
	for chip in chips_row.get_children():
		if chip is Button:
			var sb := (chip as Button).get_theme_stylebox("normal") as StyleBoxFlat
			_expect(sb != null and sb.content_margin_left >= 8.0 and sb.content_margin_right >= 8.0, "filter chip has horizontal padding")
			_expect(not _has_cjk(chip.atr((chip as Button).text)), "filter chip renders English without CJK: %s -> %s" % [(chip as Button).text, chip.atr((chip as Button).text)])

	# Test Detail View across representative cards from all 300 definitions: starter factory, warehouse, monster, military
	var sample_ids: Array[String] = []
	for card_id in source.ordered_card_ids():
		var cid := str(card_id)
		if sample_ids.size() == 0 and cid.contains("starter") and cid.contains("factory"):
			sample_ids.append(cid)
		elif cid.contains("warehouse") and not _array_has_prefix(sample_ids, "standard.facility.warehouse"):
			sample_ids.append(cid)
		elif cid.contains("monster") and not _array_has_prefix(sample_ids, "standard.monster"):
			sample_ids.append(cid)
		elif cid.contains("military") and not _array_has_prefix(sample_ids, "standard.military"):
			sample_ids.append(cid)
		if sample_ids.size() >= 4:
			break
	_expect(sample_ids.size() == 4, "found 4 representative cards across starter/warehouse/monster/military: %s" % JSON.stringify(sample_ids))

	var detail_panel := codex_surface.get("card_detail") as Control
	var all_ids: Array = source.ordered_card_ids()
	for cid in sample_ids:
		var idx := all_ids.find(cid)
		var detail_snap: Dictionary = source.compose_detail(cid, idx, all_ids.size())
		var loc_summary := CodexLocalizer.localize_text(str(detail_snap.get("summary_text", "")))
		_expect(not _has_cjk(loc_summary), "detail summary English has no CJK (%s): %s" % [cid, loc_summary])
		detail_panel.call("set_detail", detail_snap.get("detail", {}))
		detail_panel.visible = true
		await _frames(2)
		_check_no_cjk_in_subtree(detail_panel, "en_codex_detail_" + cid)

	# 2. Verify Simplified Chinese locale preserves Chinese text & Credits tabs translate
	TranslationServer.set_locale("zh_Hans")
	lifecycle.call("open_root_menu")
	await _frames(4)
	_check_lobby_button_padding(overlay, "zh_Hans")
	_expect(CodexLocalizer.localize_text("卡牌图鉴｜全部｜共300张｜第1/30页") == "卡牌图鉴｜全部｜共300张｜第1/30页", "zh_Hans keeps Chinese Codex header untouched")
	_expect(TranslationServer.translate("Third-Party Assets") == "第三方素材", "zh_Hans translates Credits tab Third-Party Assets")
	_expect(TranslationServer.translate("Licenses") == "许可证", "zh_Hans translates Credits tab Licenses")
	_expect(TranslationServer.translate("Music") == "音乐", "zh_Hans translates Credits tab Music")
	_expect(TranslationServer.translate("Fonts") == "字体", "zh_Hans translates Credits tab Fonts")

	app.queue_free()
	await _frames(3)
	# Compendium Hub snapshot strings translate cleanly in EN with zero CJK
	TranslationServer.set_locale("en")
	var hub := CompendiumHubSnapshot.compose(1024.0)
	var hub_texts: Array[String] = [
		str(hub.get("title", "")), str(hub.get("action_title", "")), str(hub.get("footer", "")),
		"资料库｜返回上级", "角色、卡牌、商品、区域与怪兽生态。",
	]
	for chip in hub.get("chips", []) as Array:
		hub_texts.append(str((chip as Dictionary).get("text", "")))
	for kpi in hub.get("kpis", []) as Array:
		var kd := kpi as Dictionary
		hub_texts.append_array([str(kd.get("title", "")), str(kd.get("body", "")), str(kd.get("meta", ""))])
	for act in hub.get("actions", []) as Array:
		var ad := act as Dictionary
		hub_texts.append_array([str(ad.get("title", "")), str(ad.get("body", ""))])
	for src: String in hub_texts:
		var tr_en := TranslationServer.translate(src)
		_expect(not tr_en.is_empty() and not _has_cjk(tr_en), "CompendiumHub EN localized: " + src)
	print("BILINGUAL_CODEX_RULES_LOBBY_TEST " + JSON.stringify({"checks": _checks, "failures": _failures}))
	quit(0 if _failures.is_empty() else 1)


func _check_lobby_button_padding(overlay: Control, locale_tag: String) -> void:
	var lobby := overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	_expect(lobby != null, "%s: lobby panel exists" % locale_tag)
	if lobby == null:
		return
	var rail := lobby.find_child("MainMenuUtilityRail", true, false) as Control
	_expect(rail != null and rail.get_child_count() >= 5, "%s: utility rail populated" % locale_tag)
	if rail == null:
		return
	for child in rail.get_children():
		if child is Button and child.visible:
			var btn := child as Button
			var sb := btn.get_theme_stylebox("normal") as StyleBoxFlat
			_expect(sb != null and sb.content_margin_left >= 8.0 and sb.content_margin_right >= 8.0, "%s: utility button %s has horizontal padding" % [locale_tag, btn.text])
			var font := btn.get_theme_font("font")
			var fsize := btn.get_theme_font_size("font_size")
			var shown := btn.atr(btn.text)
			var text_w := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
			_expect(btn.size.x >= text_w + 14.0, "%s: utility button '%s' width %.1f fits text %.1f + padding" % [locale_tag, shown, btn.size.x, text_w])


func _check_no_cjk_in_subtree(root_node: Node, tag: String) -> void:
	var queue: Array[Node] = [root_node]
	while not queue.is_empty():
		var n: Node = queue.pop_front() as Node
		if n is Control and not (n as Control).is_visible_in_tree():
			continue
		var txt := ""
		if n is Label:
			var lbl := n as Label
			txt = lbl.atr(lbl.text)
		elif n is Button:
			var btn := n as Button
			txt = btn.atr(btn.text)
		if not txt.is_empty():
			_expect(not _has_cjk(txt), "%s: no untranslated CJK in %s: %s" % [tag, n.name, txt])
		for child in n.get_children():
			queue.append(child)


func _has_cjk(text: String) -> bool:
	for i in range(text.length()):
		var cp := text.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _array_has_prefix(arr: Array[String], prefix: String) -> bool:
	for s in arr:
		if s.begins_with(prefix):
			return true
	return false


func _expect(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _frames(count: int) -> void:
	for _i in range(count):
		await process_frame
