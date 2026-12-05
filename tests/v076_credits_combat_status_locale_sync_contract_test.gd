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
		push_error("M17_CREDITS_LOCALE_SYNC_FAIL: " + label)


func _has_cjk(s: String) -> bool:
	for i in range(s.length()):
		var cp := s.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	var main := MAIN.instantiate()
	root.add_child(main)
	for _i in range(8):
		await process_frame

	var menu := main.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := main.get_node("%V075RuntimeComposition")
	var screen := main.get_node("%V075GameScreen") as Control

	# 1. Direct TranslationServer locale switch refreshes table controls without stale CJK
	TranslationServer.set_locale("zh_Hans")
	for _i in range(4):
		await process_frame
	TranslationServer.set_locale("en")
	for _i in range(4):
		await process_frame

	# Open Credits modal and verify no duplicate "Credits" heading & fits inside 1280x800
	menu.call("_on_root_lobby_action_requested", &"credits")
	for _i in range(5):
		await process_frame
	var credits_surface := main.find_child("CommercialCreditsSurface", true, false) as Control
	_expect(credits_surface != null and credits_surface.is_visible_in_tree(), "Credits surface opens cleanly")
	if credits_surface != null:
		var inner_title := credits_surface.get_node_or_null("Rows/Title") as Control
		_expect(inner_title == null or not inner_title.visible, "Duplicate inner Credits title is hidden")
		_expect(credits_surface.custom_minimum_size.y <= 400.0, "Credits surface compact height fits above fold: %.1f" % credits_surface.custom_minimum_size.y)

	# 2. Start 4-seat match & check direct-locale-switched table labels + CombatStatus zero ellipsis
	flow.set_process(false)
	flow.call("submit_intent", flow.call("issue_intent", "new_game.start", {
		"player_count": 4, "seed": 900626427, "map_seed": 900626427, "region_count": 16,
		"geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"
	}))
	for _i in range(8):
		await process_frame
	menu.call("close_to_table")
	for _i in range(4):
		await process_frame

	var planet_btn := screen.find_child("PlanetFirstLayoutButton", true, false) as Button
	var inc_opt := screen.find_child("IncreaseOption", true, false) as OptionButton
	var dec_opt := screen.find_child("DecreaseOption", true, false) as OptionButton
	_expect(planet_btn != null and not _has_cjk(planet_btn.text) and planet_btn.text == "Planet View", "Direct EN switch updates PlanetFirstLayoutButton='%s'" % (planet_btn.text if planet_btn else ""))
	_expect(inc_opt != null and not _has_cjk(inc_opt.text), "Direct EN switch updates IncreaseOption='%s'" % (inc_opt.text if inc_opt else ""))
	_expect(dec_opt != null and not _has_cjk(dec_opt.text), "Direct EN switch updates DecreaseOption='%s'" % (dec_opt.text if dec_opt else ""))

	var combat_status := screen.get("_combat_status") as Label
	_expect(combat_status != null, "CombatStatus label exists")
	if combat_status != null:
		var shown := combat_status.atr(combat_status.text)
		var f := combat_status.get_theme_font("font")
		var fs := combat_status.get_theme_font_size("font_size")
		var tw := f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if f != null else 0.0
		_expect(shown == "No combat", "CombatStatus EN is compact 'No combat': '%s'" % shown)
		_expect(tw <= combat_status.size.x + 1.0, "CombatStatus '%s' (%.1fpx) fits inside %.1fpx without ellipsis at 1280x800" % [shown, tw, combat_status.size.x])

	# 3. Select first hand card at 1280x800 & verify CurrentActionDetailsScroll compacts so QueueRail stays visible
	var hand_rail := screen.get("_hand_rail") as Control
	if is_instance_valid(hand_rail) and hand_rail.get_child_count() > 0:
		var first_card := hand_rail.get_child(0) as Control
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = first_card.size * 0.5
		first_card._gui_input(ev)
		ev.pressed = false
		first_card._gui_input(ev)
	for _i in range(5):
		await process_frame
	var details_scroll := screen.get("_current_action_details_scroll") as ScrollContainer
	var queue_rail := screen.get("_queue_rail") as Control
	_expect(details_scroll != null and details_scroll.custom_minimum_size.y <= 33.0, "Compact viewport shrinks CurrentActionDetailsScroll when reason visible: %.1f" % (details_scroll.custom_minimum_size.y if details_scroll else -1.0))
	_expect(queue_rail != null and queue_rail.get_global_rect().position.y < 792.0, "Queue status remains visible inside 1280x800 dock when hand card selected: y=%.1f" % (queue_rail.get_global_rect().position.y if queue_rail else 999.0))

	# 4. Direct switch back to ZH updates PlanetFirstLayoutButton & stance dropdowns back to Chinese
	TranslationServer.set_locale("zh_Hans")
	for _i in range(4):
		await process_frame
	_expect(planet_btn != null and planet_btn.text == "星球视图", "Direct ZH switch restores PlanetFirstLayoutButton='%s'" % (planet_btn.text if planet_btn else ""))
	_expect(inc_opt != null and _has_cjk(inc_opt.text), "Direct ZH switch restores IncreaseOption='%s'" % (inc_opt.text if inc_opt else ""))

	main.queue_free()
	for _i in range(4):
		await process_frame

	print("V076_CREDITS_COMBAT_STATUS_LOCALE_SYNC|status=%s|checks=%d|failures=%d" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks,
		_failures.size(),
	])
	for f in _failures:
		print("FAILURE|", f)
	quit(0 if _failures.is_empty() else 1)
