extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if OS.get_cmdline_user_args().has("--saved-postgame"):
		await _saved_postgame()
		_finish()
		return
	root.size = Vector2i(1600, 960)
	var packed := load(MAIN_SCENE) as PackedScene
	_expect(packed != null, "commercial main scene loads")
	if packed == null:
		_finish()
		return
	var scene_error := change_scene_to_packed(packed)
	_expect(scene_error == OK, "commercial Main enters through SceneTree")
	if scene_error != OK:
		_finish()
		return
	await scene_changed
	var application := current_scene
	for _frame in range(8):
		await process_frame
	var controller := application.get_node_or_null(
		"CommercialMenuLifecycleApplicationFlowController"
	) as Node
	var overlay := application.get_node_or_null(
		"V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
	) as Control
	var screen := application.get_node_or_null("V075GameScreen") as Control
	var flow := application.get_node_or_null("V075RuntimeComposition") as Node
	_expect(controller != null, "single commercial menu lifecycle owner is reachable")
	_expect(overlay != null and overlay.visible, "root menu is visible from production main")
	_expect(screen != null and flow != null, "production screen and flow remain bound")
	if controller == null or overlay == null or screen == null or flow == null:
		application.queue_free()
		await process_frame
		_finish()
		return
	var root_lobby := overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	_expect(root_lobby != null, "historical MenuRootLobby is attached to the one shell")
	var context_label := overlay.find_child("MenuContextLabel", true, false) as Label
	_expect(context_label != null and not context_label.is_visible_in_tree() and context_label.text.is_empty(),
		"the root lobby omits the return-to-parent caption")
	var root_snapshot := overlay.call("debug_snapshot") as Dictionary
	_expect(bool(root_snapshot.get("root_table_menu", false)), "root shell is marked as main menu")
	var settings_button := root_lobby.call("get_action_button", "settings") as Button
	var compendium_button := root_lobby.call("get_action_button", "compendium") as Button
	var rules_button := root_lobby.call("get_action_button", "rules") as Button
	var new_game_button := root_lobby.call("get_action_button", "new_run") as Button
	_expect(settings_button != null and compendium_button != null and rules_button != null and new_game_button != null, "main menu exposes New Game, Settings, Codex and Rules")

	settings_button.pressed.emit()
	await process_frame
	var settings := overlay.find_child("CommercialSettingsSurface", true, false) as Control
	_expect(settings != null and settings.visible, "settings surface is production reachable")
	_expect(is_equal_approx((overlay as ColorRect).color.a, 1.0), "the settings backdrop fully covers the table")
	_expect(context_label != null and not context_label.is_visible_in_tree(),
		"compact Settings keeps the shared return caption hidden")
	if settings != null and settings.has_method("debug_snapshot"):
		var settings_debug := settings.call("debug_snapshot") as Dictionary
		var lang := settings.get_node("%Language") as OptionButton
		var stored: String = controller.call("get_presentation_settings_snapshot").language
		_expect(str(lang.get_selected_metadata()) == stored, "settings opens on the applied language")
		var wants_english := stored == "en"
		_expect(TranslationServer.get_locale().get_slice("_", 0) == ("en" if wants_english else "zh"), "menu applies the chosen engine locale")
		var apply_button := settings.get_node("%ApplySettingsButton") as Button
		_expect(apply_button.tr(apply_button.text) == ("Apply Settings" if wants_english else "应用设置"), "the visible Apply action follows the language")
		_expect(bool(settings_debug.get("presentation_only", false)) and not bool(settings_debug.get("owns_gameplay_state", true)), "settings stays outside gameplay authority")
	var back_button := overlay.find_child("MenuBackButton", true, false) as Button
	if back_button != null:
		back_button.pressed.emit()
	await process_frame

	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	compendium_button = root_lobby.call("get_action_button", "compendium") as Button if root_lobby != null else null
	if compendium_button != null:
		compendium_button.pressed.emit()
	await process_frame
	var codex := overlay.find_child("CodexCompendiumSurface", true, false) as Control
	_expect(codex != null and codex.visible, "existing Codex surface is production reachable")
	if codex != null and codex.has_method("debug_snapshot"):
		var codex_debug := codex.call("debug_snapshot") as Dictionary
		_expect(bool(codex_debug.get("contracts_ready", false)), "Codex surface contracts remain valid")
	var catalog_back := overlay.find_child("MenuBestiaryBackButton", true, false) as Button
	if catalog_back != null and catalog_back.visible:
		catalog_back.pressed.emit()
	await process_frame

	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	rules_button = root_lobby.call("get_action_button", "rules") as Button if root_lobby != null else null
	if rules_button != null:
		await _click_visible_button(rules_button)
	await process_frame
	var rules_board := overlay.find_child("RulesQuickReferencePanel", true, false) as Control
	_expect(rules_board != null and rules_board.is_visible_in_tree(), "Rules Quick Reference is production reachable")
	_expect(context_label != null and context_label.is_visible_in_tree() and context_label.text == "游戏规则｜返回上级",
		"the idle Rules page shows the correct return-to-parent caption")
	if rules_board != null:
		var title := rules_board.find_child("RulesQuickReferenceTitle", true, false) as Label
		_expect(title != null and title.is_visible_in_tree() and title.text == "标准局规则速览",
			"the commercial Rules board identifies the current standard game")
		var label_texts := PackedStringArray()
		for node in rules_board.find_children("*", "Label", true, false):
			var label := node as Label
			if label.is_visible_in_tree():
				label_texts.append(label.text)
		var copy := "\n".join(label_texts).replace(" ", "")
		_expect(copy.contains("席位数×2") and copy.contains("首个大轮的批次数＝席位数")
			and copy.contains("达到目标且完成首个大轮") and copy.contains("维护结束并结清剩余行动后结算"),
			"standard settlement requires twice the seat count in progress, a complete major round, maintenance and drained pending actions")
		_expect(copy.contains("先比设施数，再比六色总资产") and copy.contains("两项都相同，按公开席位顺序"),
			"the standard ranking compares facilities, total assets and then public seat order")
		_expect(copy.contains("公开决策") and copy.contains("提议上调、下调") and copy.contains("下个周期的补牌比重"),
			"the public decision proposes opposite changes to future refill colors")
		_expect(not copy.contains("GDP") and not copy.contains("10秒") and not copy.contains("120秒"),
			"the standard help board excludes the historical GDP and timed-audit conditions")
	back_button = overlay.find_child("MenuBackButton", true, false) as Button
	if back_button != null:
		await _click_visible_button(back_button)
	await process_frame

	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	rules_button = root_lobby.call("get_action_button", "rules") as Button if root_lobby != null else null
	_expect(rules_button != null and rules_button.is_visible_in_tree() and rules_button.has_focus(),
		"Back from standard Rules restores focus to the rule opener in the root lobby")
	new_game_button = root_lobby.call("get_action_button", "new_run") as Button if root_lobby != null else null
	if new_game_button != null:
		new_game_button.pressed.emit()
	await process_frame
	var start_overlay := screen.get_node_or_null("OverlayLayer/StartOverlay") as Control
	var seed_input := screen.find_child("SeedInput", true, false) as LineEdit
	_expect(start_overlay != null and start_overlay.visible, "New Game returns to the inherited embedded setup surface")
	_expect(not overlay.visible, "shell closes before embedded New Game input")
	_expect(seed_input != null and seed_input.has_focus(), "commercial New Game hands GUI focus to the visible Seed input")
	var snapshot := flow.call("local_snapshot") as Dictionary
	_expect(str(flow.call("runtime_phase")) == "idle", "first menu reads the authoritative idle phase without a player projection")
	_expect(not bool(snapshot.get("match_started", false)), "shell navigation does not start a match")

	var new_game_receipt := flow.call("submit_intent", {
		"intent_id": "test.new_game.receipt.durable.001",
		"intent_kind": "new_game.start",
		"parameters": {"player_count": 4, "seed": 917592522},
	}) as Dictionary
	var pacing_receipt := flow.call("submit_intent", {
		"intent_id": "test.pacing.after.new_game.001",
		"intent_kind": "ui.pacing.set",
		"parameters": {"multiplier": 2},
	}) as Dictionary
	var receipt_snapshot := flow.call("debug_snapshot") as Dictionary
	var latest_receipt := receipt_snapshot.get("last_receipt", {}) as Dictionary
	var durable_new_game_receipt := receipt_snapshot.get(
		"last_new_game_receipt",
		{}
	) as Dictionary
	_expect(
		bool(new_game_receipt.get("accepted", false))
			and int(durable_new_game_receipt.get("seed", 0)) == 917592522,
		"accepted New Game publishes one durable Seed receipt"
	)
	_expect(
		bool(pacing_receipt.get("accepted", false))
			and str(latest_receipt.get("intent_kind", "")) == "ui.pacing.set"
			and int(durable_new_game_receipt.get("seed", 0)) == 917592522,
		"later pacing receipt cannot overwrite the durable New Game Seed receipt"
	)

	for _frame in range(20):
		await process_frame
	var coach_skip := screen.find_child("CoachSkipAll", true, false) as Button
	if coach_skip != null and coach_skip.is_visible_in_tree():
		await _click_visible_button(coach_skip)
	for _frame in range(20):
		await process_frame
	_expect(not start_overlay.visible, "TEST_PRECONDITION new-game setup no longer covers the table")
	_expect(not bool(screen.get("_coach_close_fence_active")), "TEST_PRECONDITION tutorial close has settled")
	var inherited_new_game_button := screen.find_child("NewGameButton", true, false) as Button
	_expect(inherited_new_game_button != null and inherited_new_game_button.disabled
		and not inherited_new_game_button.is_visible_in_tree(),
		"active table hides the inherited header New Game bypass")
	# The production header must reach the existing owner through real pointer input.
	var header_menu := screen.get_node_or_null("RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton") as Button
	_expect(header_menu != null and header_menu.is_visible_in_tree(), "in-game menu button is visible on the production table")
	var pause_before := int(controller.get("_pause_open_count"))
	if header_menu != null:
		await _click_visible_button(header_menu)
	_expect(int(controller.get("_pause_open_count")) == pause_before + 1, "one header pointer click opens the pause owner exactly once")
	_expect(overlay.is_visible_in_tree(), "header pointer click presents the pause shell")
	back_button = overlay.find_child("MenuBackButton", true, false) as Button
	_expect(back_button != null and back_button.is_visible_in_tree(), "pause menu exposes its existing return-to-lobby button")
	var roots_before := int(controller.get("_root_open_count"))
	if back_button != null and back_button.is_visible_in_tree():
		await _click_visible_button(back_button)
	_expect(int(controller.get("_root_open_count")) == roots_before + 1, "one pause return pointer click opens root exactly once")
	root_snapshot = overlay.call("debug_snapshot") as Dictionary
	_expect(bool(root_snapshot.get("root_table_menu", false)), "pause return selects the real root lobby")
	_expect(int(controller.get("_v075_pause_depth")) == 1, "pause to root retains one pause level")
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0, "root keeps the active table paused")
	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var active_new_game_button := root_lobby.call("get_action_button", "new_run") as Button if root_lobby != null else null
	_expect(active_new_game_button != null and active_new_game_button.is_visible_in_tree() and active_new_game_button.disabled,
		"active root lobby disables New Game while Continue remains available")
	var active_debug := flow.call("debug_snapshot") as Dictionary
	var active_runtime := active_debug.get("runtime", {}) as Dictionary
	var active_match_id := str(active_runtime.get("match_id", ""))
	if active_new_game_button != null:
		active_new_game_button.pressed.emit()
	await process_frame
	active_debug = flow.call("debug_snapshot") as Dictionary
	active_runtime = active_debug.get("runtime", {}) as Dictionary
	_expect(current_scene == application and overlay.is_visible_in_tree()
		and not start_overlay.visible
		and str(active_runtime.get("match_id", "")) == active_match_id,
		"even a forced active New Game signal cannot replace or reopen the current match")
	var active_rules_button := root_lobby.call("get_action_button", "rules") as Button if root_lobby != null else null
	if active_rules_button != null and active_rules_button.is_visible_in_tree():
		await _click_visible_button(active_rules_button)
	_expect(context_label != null and context_label.is_visible_in_tree() and context_label.text == "游戏规则｜返回上级",
		"the active match Rules page shows the correct return-to-parent caption")
	var active_quick_setup := overlay.find_child("MenuQuickNavSetupButton", true, false) as Button
	_expect(active_quick_setup != null and active_quick_setup.is_visible_in_tree()
		and active_quick_setup.disabled,
		"active subpage disables its inherited quick New Game navigation")
	back_button = overlay.find_child("MenuBackButton", true, false) as Button
	if back_button != null and back_button.is_visible_in_tree():
		await _click_visible_button(back_button)
	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var continue_button := root_lobby.call("get_action_button", "continue") as Button if root_lobby != null else null
	_expect(continue_button != null and continue_button.is_visible_in_tree() and not continue_button.disabled, "live table exposes a reachable continue action")
	var closes_before := int(controller.get("_close_count"))
	if continue_button != null and not continue_button.disabled:
		await _click_visible_button(continue_button)
	for _frame in range(2):
		await process_frame
	_expect(int(controller.get("_close_count")) == closes_before + 1, "continue closes the shell exactly once")
	_expect(not overlay.visible and int(controller.get("_v075_pause_depth")) == 0, "continue returns to the table and releases the one pause")
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 1, "continue restores the tutorial's prior one-times pace")
	# A completed match remains visible through its settlement screen, but the
	# root lobby must not offer a live-table continuation afterward.
	var completed := flow.call("submit_intent", {
		"intent_id": "test.menu.terminal.accelerate.001",
		"intent_kind": "sample.accelerate",
		"parameters": {"max_steps": 4000},
	}) as Dictionary
	var terminal_snapshot := flow.call("local_snapshot") as Dictionary
	_expect(
		bool(completed.get("accepted", false))
			and str(terminal_snapshot.get("phase", "")) == "settled",
		"production match reaches terminal state before testing lobby continuation"
	)
	var settlement_close := screen.find_child("SettlementClose", true, false) as Button
	var settlement_deadline := Time.get_ticks_msec() + 120000
	while (
		settlement_close != null
		and not settlement_close.is_visible_in_tree()
		and Time.get_ticks_msec() < settlement_deadline
	):
		await process_frame
	_expect(
		settlement_close != null and settlement_close.is_visible_in_tree(),
		"terminal result is visible before returning to the lobby"
	)
	if settlement_close != null and settlement_close.is_visible_in_tree():
		await _click_visible_button(settlement_close)
	var questionnaire_skip := screen.find_child("QuestionnaireSkip", true, false) as Button
	if questionnaire_skip != null and questionnaire_skip.is_visible_in_tree():
		await _click_visible_button(questionnaire_skip)
	if header_menu != null and header_menu.is_visible_in_tree():
		await _click_visible_button(header_menu)
	back_button = overlay.find_child("MenuBackButton", true, false) as Button
	if back_button != null and back_button.is_visible_in_tree():
		await _click_visible_button(back_button)
	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	continue_button = root_lobby.call("get_action_button", "continue") as Button if root_lobby != null else null
	_expect(
		continue_button != null and continue_button.disabled
			and continue_button.text == "暂无牌桌",
		"settled production match disables Continue in the real root lobby"
	)
	var settled_debug := flow.call("debug_snapshot") as Dictionary
	var settled_runtime := settled_debug.get("runtime", {}) as Dictionary
	var first_match_id := str(settled_runtime.get("match_id", ""))
	_expect(
		not first_match_id.is_empty()
			and int(settled_runtime.get("final_settlement_count", -1)) == 1
			and int(settled_runtime.get("final_settlement_presentation_count", -1)) == 1
			and int(settled_runtime.get("duplicate_settlement_count", -1)) == 0,
		"first run settles once before starting a second run"
	)
	var first_scene_id := application.get_instance_id()
	var first_scene_weak: WeakRef = weakref(application)
	new_game_button = root_lobby.call("get_action_button", "new_run") as Button
	_expect(new_game_button != null and new_game_button.is_visible_in_tree(),
		"settled lobby exposes its existing New Game action")
	if new_game_button != null:
		await _click_visible_button(new_game_button)
	var restart_deadline := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < restart_deadline:
		if current_scene != null and current_scene.get_instance_id() != first_scene_id:
			break
		await process_frame
	var fresh_application := current_scene
	_expect(fresh_application != null and fresh_application.get_instance_id() != first_scene_id,
		"one settled lobby pointer click replaces the old Main scene")
	if fresh_application == null or fresh_application.get_instance_id() == first_scene_id:
		_finish()
		return
	await process_frame
	_expect(first_scene_weak.get_ref() == null,
		"SceneTree releases the completed Main instead of keeping two runtimes")
	var main_count := 0
	for child in root.get_children():
		if child.name == "Main":
			main_count += 1
	_expect(main_count == 1, "only one Main scene exists after restart")
	var fresh_flow := fresh_application.get_node_or_null("V075RuntimeComposition") as Node
	var fresh_menu := fresh_application.get_node_or_null(
		"CommercialMenuLifecycleApplicationFlowController"
	) as Node
	var fresh_screen := fresh_application.get_node_or_null("V075GameScreen") as Control
	_expect(fresh_flow != null and fresh_menu != null and fresh_screen != null,
		"fresh Main owns one Flow, menu controller and game screen")
	if fresh_flow == null or fresh_menu == null or fresh_screen == null:
		_finish()
		return
	var fresh_overlay := fresh_application.get_node_or_null(
		"V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
	) as Control
	var fresh_setup := fresh_screen.get_node_or_null("OverlayLayer/StartOverlay") as Control
	var fresh_seed := fresh_screen.find_child("SeedInput", true, false) as LineEdit
	for _frame in range(4):
		await process_frame
	_expect(fresh_overlay != null and not fresh_overlay.visible
			and fresh_setup != null and fresh_setup.is_visible_in_tree()
			and fresh_seed != null and fresh_seed.has_focus(),
		"fresh Main opens the existing visible New Game setup with Seed focus")
	var fresh_debug := fresh_flow.call("debug_snapshot") as Dictionary
	var fresh_runtime := fresh_debug.get("runtime", {}) as Dictionary
	_expect(
		str(fresh_runtime.get("match_id", "?")) == ""
			and str(fresh_runtime.get("phase", "?")) == "idle"
			and int(fresh_runtime.get("player_count", -1)) == 0
			and int(fresh_runtime.get("final_settlement_count", -1)) == 0
			and int(fresh_runtime.get("final_settlement_presentation_count", -1)) == 0
			and int(fresh_runtime.get("duplicate_settlement_count", -1)) == 0
			and int(fresh_debug.get("new_game_publication_count", -1)) == 0
			and (fresh_debug.get("last_new_game_receipt", {}) as Dictionary).is_empty(),
		"second setup has no prior match, players, settlement or publication"
	)
	var second_seed := 917592523
	if fresh_seed != null:
		fresh_seed.text = str(second_seed)
	var start_configured := fresh_screen.find_child(
		"StartConfiguredButton", true, false
	) as Button
	_expect(start_configured != null and start_configured.is_visible_in_tree(),
		"second setup exposes its existing configured Start button")
	if start_configured != null:
		await _click_visible_button(start_configured)
	var second_deadline := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < second_deadline:
		fresh_debug = fresh_flow.call("debug_snapshot") as Dictionary
		if int(fresh_debug.get("new_game_publication_count", 0)) == 1:
			break
		await process_frame
	fresh_runtime = fresh_debug.get("runtime", {}) as Dictionary
	var second_receipt := fresh_debug.get("last_new_game_receipt", {}) as Dictionary
	_expect(
		int(second_receipt.get("seed", -1)) == second_seed
			and not str(second_receipt.get("match_id", "")).is_empty()
			and str(second_receipt.get("match_id", "")) != first_match_id
			and str(fresh_runtime.get("match_id", "")) == str(second_receipt.get("match_id", ""))
			and int(fresh_runtime.get("player_count", 0)) >= 3
			and int(fresh_debug.get("new_game_publication_count", -1)) == 1
			and int(fresh_runtime.get("final_settlement_count", -1)) == 0,
		"real Start pointer opens exactly one independent second match"
	)

	var failed_owner := fresh_flow.get_node_or_null("V075RuntimeOwner") as Node
	_expect(failed_owner != null, "second run exposes its existing runtime fault owner")
	if failed_owner == null:
		current_scene = null
		fresh_application.queue_free()
		await process_frame
		_finish()
		return
	# Warm the public snapshot cache before a real owner fault signal.
	fresh_flow.call("local_snapshot")
	var fault := failed_owner.call("_fail", "test_injected_runtime_fault", {}) as Dictionary
	var failed_local := fresh_flow.call("local_snapshot") as Dictionary
	_expect(not bool(fault.get("accepted", true))
		and str(failed_owner.call("phase")) == "failed"
		and str(failed_local.get("phase", "")) == "failed",
		"runtime fault invalidates the cached public phase before menu routing")
	if str(failed_local.get("phase", "")) != "failed":
		current_scene = null
		fresh_application.queue_free()
		await process_frame
		_finish()
		return
	var failed_menu_opened := bool(fresh_menu.call("open_root_menu"))
	await process_frame
	var failed_lobby := fresh_overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var failed_continue := failed_lobby.call("get_action_button", "continue") as Button if failed_lobby != null else null
	var failed_new_game := failed_lobby.call("get_action_button", "new_run") as Button if failed_lobby != null else null
	_expect(failed_menu_opened and failed_continue != null and failed_continue.disabled
		and failed_new_game != null and failed_new_game.is_visible_in_tree()
		and not failed_new_game.disabled,
		"failed root lobby disables Continue and exposes New Game")
	var failed_scene_id := fresh_application.get_instance_id()
	var failed_scene_weak: WeakRef = weakref(fresh_application)
	if failed_new_game != null and not failed_new_game.disabled:
		await _click_visible_button(failed_new_game)
	var failed_restart_deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < failed_restart_deadline:
		if current_scene != null and current_scene.get_instance_id() != failed_scene_id:
			break
		await process_frame
	var final_application := current_scene
	_expect(final_application != null and final_application.get_instance_id() != failed_scene_id,
		"failed lobby pointer click replaces the faulted Main once")
	if final_application == null or final_application.get_instance_id() == failed_scene_id:
		current_scene = null
		fresh_application.queue_free()
		await process_frame
		_finish()
		return
	await process_frame
	_expect(failed_scene_weak.get_ref() == null, "faulted Main is released after restart")
	var final_main_count := 0
	for child in root.get_children():
		if child.name == "Main":
			final_main_count += 1
	_expect(final_main_count == 1, "failed restart leaves exactly one Main scene")
	var final_flow := final_application.get_node_or_null("V075RuntimeComposition") as Node
	var final_screen := final_application.get_node_or_null("V075GameScreen") as Control
	var final_overlay := final_application.get_node_or_null(
		"V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
	) as Control
	var final_setup := final_screen.get_node_or_null("OverlayLayer/StartOverlay") as Control if final_screen != null else null
	var final_local: Dictionary = final_flow.call("local_snapshot") as Dictionary if final_flow != null else {}
	_expect(final_flow != null and final_screen != null
		and final_overlay != null and not final_overlay.visible
		and final_setup != null and final_setup.is_visible_in_tree()
		and str(final_flow.call("runtime_phase")) == "idle"
		and final_local.is_empty(),
		"failed restart opens the existing idle setup without the prior match")
	var prepublication_owner := final_flow.get_node_or_null("V075RuntimeOwner") as Node
	_expect(prepublication_owner != null, "fresh idle Main exposes its runtime owner")
	if prepublication_owner == null:
		current_scene = null
		final_application.queue_free()
		await process_frame
		_finish()
		return
	var prepublication_local := final_flow.call("local_snapshot") as Dictionary
	_expect(prepublication_local.is_empty() and str(final_flow.call("runtime_phase")) == "idle",
		"an unpublished idle run has no local player projection")
	var prepublication_fault := prepublication_owner.call(
		"_fail", "test_prepublication_runtime_fault", {}
	) as Dictionary
	_expect(not bool(prepublication_fault.get("accepted", true))
		and str(final_flow.call("runtime_phase")) == "failed"
		and (final_flow.call("local_snapshot") as Dictionary).is_empty(),
		"read-only runtime phase exposes failure even without any player projection")
	var final_menu := final_application.get_node_or_null(
		"CommercialMenuLifecycleApplicationFlowController"
	) as Node
	var prepublication_menu_opened := bool(final_menu.call("open_root_menu")) if final_menu != null else false
	await process_frame
	var prepublication_lobby := final_overlay.find_child(
		"MainMenuPlanetLobbyPanel", true, false
	) as Control
	var prepublication_new_game := prepublication_lobby.call(
		"get_action_button", "new_run"
	) as Button if prepublication_lobby != null else null
	_expect(prepublication_menu_opened and prepublication_new_game != null
		and prepublication_new_game.is_visible_in_tree()
		and not prepublication_new_game.disabled,
		"unpublished failed run can use the existing New Game menu action")
	var prepublication_scene_id := final_application.get_instance_id()
	var prepublication_scene_weak: WeakRef = weakref(final_application)
	if prepublication_new_game != null and not prepublication_new_game.disabled:
		await _click_visible_button(prepublication_new_game)
	var prepublication_deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < prepublication_deadline:
		if current_scene != null and current_scene.get_instance_id() != prepublication_scene_id:
			break
		await process_frame
	var recovered_application := current_scene
	_expect(recovered_application != null
		and recovered_application.get_instance_id() != prepublication_scene_id,
		"unpublished failed run replaces Main from the real menu pointer")
	if recovered_application == null or recovered_application.get_instance_id() == prepublication_scene_id:
		current_scene = null
		final_application.queue_free()
		await process_frame
		_finish()
		return
	await process_frame
	_expect(prepublication_scene_weak.get_ref() == null,
		"unpublished failed Main is released")
	var recovered_flow := recovered_application.get_node_or_null("V075RuntimeComposition") as Node
	var recovered_screen := recovered_application.get_node_or_null("V075GameScreen") as Control
	var recovered_setup := recovered_screen.get_node_or_null("OverlayLayer/StartOverlay") as Control if recovered_screen != null else null
	_expect(recovered_flow != null and recovered_setup != null
		and recovered_setup.is_visible_in_tree()
		and str(recovered_flow.call("runtime_phase")) == "idle"
		and (recovered_flow.call("local_snapshot") as Dictionary).is_empty(),
		"unpublished fault returns to an isolated idle New Game setup")
	current_scene = null
	recovered_application.queue_free()
	await process_frame
	await process_frame
	_finish()


func _saved_postgame() -> void:
	var slot := "user://standard_run/current.save"
	var path := ProjectSettings.globalize_path(slot).replace("\\", "/").to_lower()
	if not path.begins_with("e:/spacesyndicatedata/profiles/std-postgame-qa-") or not FileAccess.file_exists(slot):
		_expect(false, "this replay needs an isolated standard match approaching its real ending")
		return
	root.size = Vector2i(960, 640)
	root.content_scale_size = root.size
	var original := FileAccess.get_sha256(slot)
	if change_scene_to_file(MAIN_SCENE) != OK:
		_expect(false, "ordinary main could not load")
		return
	await scene_changed
	for frame in 6:
		await process_frame
	var previous_scene := current_scene.get_instance_id()
	var menu := current_scene.get_node("%CommercialMenuLifecycleApplicationFlowController")
	var flow := current_scene.get_node("%V075RuntimeComposition")
	var screen := current_scene.get_node("%V075GameScreen")
	var feedback := screen.get_node("%SettlementClose") as Button
	var questionnaire := screen.find_child("QuestionnaireSkip", true, false) as Button
	var receipt_ids: Array[String] = []
	flow.connect("final_settlement_presented", func(summary: Dictionary) -> void: receipt_ids.append(str(summary.settlement_id)))
	var resume := menu.get("_load_run_button") as Button
	var resume_card := resume.get_parent().get_parent() as Control
	_expect(not resume.tooltip_text.is_empty(), "resume offers its ordinary hint before loading")
	await _click_visible_button(resume)
	_expect(resume.disabled and resume.tooltip_text.is_empty() and resume_card.tooltip_text.is_empty(), "the disabled resume command and its card retire their old tip during restore")
	var queue_button: Button
	if OS.get_cmdline_user_args().has("--leave-wallet-open"):
		await _hold_fullscreen_wallet_until_result(screen, flow, feedback, resume)
	elif OS.get_cmdline_user_args().has("--leave-prices-open"):
		await _hold_inventory_prices_until_result(screen, flow, feedback, resume)
	else:
		queue_button = await _hold_batch_until_result(screen, flow, feedback, resume)
	var again := screen.find_child("PlayAgain", true, false) as Button
	var title := screen.find_child("ReturnToMenu", true, false) as Button
	_expect(flow.call("runtime_phase") == "settled" and receipt_ids.size() == 1, "the resumed standard match naturally presented one authoritative ending")
	_expect(is_instance_valid(again) and is_instance_valid(title) and feedback.is_visible_in_tree(), "the actual result offers play again, main menu and optional feedback")
	if not is_instance_valid(again) or not is_instance_valid(title):
		return
	for frame in 8:
		await process_frame
	var panel := screen.get_node("%SettlementOverlay/Center/Panel") as Control
	if is_instance_valid(queue_button):
		_expect(root.gui_get_hovered_control() != queue_button, "opening the result releases the previous table hover without a new player input")
	_expect(root.get_visible_rect().encloses(panel.get_global_rect()) and not again.get_global_rect().intersects(title.get_global_rect()) and not again.get_global_rect().intersects(feedback.get_global_rect()), "three independent choices fit the compact result")
	_expect(again.has_focus() and not questionnaire.is_visible_in_tree(), "the default keyboard action is play again without entering feedback")
	await _inspect_postgame_markets(screen, flow, again.get_parent())
	var via_title := OS.get_cmdline_user_args().has("--via-title")
	if via_title:
		await _click_visible_button(title)
		var lobby := current_scene.find_child("MainMenuPlanetLobbyPanel", true, false)
		_expect(lobby != null and lobby.is_visible_in_tree() and not questionnaire.is_visible_in_tree(), "the result returns directly to the commercial cover")
		if lobby == null:
			return
		await _click_visible_button(lobby.call("get_action_button", "new_run"))
	else:
		await _click_visible_button(again)
	for frame in 240:
		if current_scene != null and current_scene.get_instance_id() != previous_scene:
			break
		await process_frame
	_expect(current_scene != null and current_scene.get_instance_id() != previous_scene, "the supported restart replaces the finished table")
	if current_scene == null or current_scene.get_instance_id() == previous_scene:
		return
	for frame in 6:
		await process_frame
	var start := current_scene.find_child("StartConfiguredButton", true, false) as Button
	if start == null or not start.is_visible_in_tree():
		_expect(false, "a new standard table can be configured before starting")
		return
	await _click_visible_button(start)
	var next := current_scene.get_node("%V075RuntimeComposition")
	var snapshot: Dictionary = next.call("local_snapshot")
	_expect(next.call("runtime_phase") == "submission" and snapshot.get("match_started") == true and snapshot.get("final_settlement", {}).is_empty(), "the new table accepts first-round play")
	_expect(FileAccess.get_sha256(slot) == original and receipt_ids.size() == 1, "play again keeps the original slot and prior result intact")
	print("STANDARD_POSTGAME|", JSON.stringify({"receipt": receipt_ids, "via_title": via_title, "next_phase": next.call("runtime_phase")}))


func _hold_batch_until_result(screen: Control, flow: Node, feedback: Button, resume: Button) -> Button:
	var hovered_queue := false
	var expanded_queue := false
	var queue_button: Button
	var deadline := Time.get_ticks_msec() + 150000
	while not feedback.is_visible_in_tree() and Time.get_ticks_msec() < deadline:
		await process_frame
		if not hovered_queue and (not is_instance_valid(resume) or not resume.is_visible_in_tree()) and flow.call("runtime_phase") == "submission":
			queue_button = screen.find_child("QueueLockBatchButton", true, false) as Button
			if is_instance_valid(queue_button) and not queue_button.is_visible_in_tree() and not expanded_queue:
				var toggle := screen.find_child("RailToggleButton", true, false) as Button
				if is_instance_valid(toggle) and toggle.is_visible_in_tree():
					expanded_queue = true
					await _click_visible_button(toggle)
			if is_instance_valid(queue_button) and queue_button.is_visible_in_tree():
				var motion := InputEventMouseMotion.new()
				motion.position = queue_button.get_global_rect().get_center()
				motion.global_position = motion.position
				root.push_input(motion, true)
				hovered_queue = root.gui_get_hovered_control() == queue_button
	print("POSTGAME_HOVER|", JSON.stringify({"queue_found": is_instance_valid(queue_button), "expanded": expanded_queue, "hovered_before_result": hovered_queue}))
	_expect(hovered_queue, "the stationary pointer started over the live batch command")
	return queue_button


func _hold_fullscreen_wallet_until_result(screen: Control, flow: Node, feedback: Button, resume: Button) -> void:
	var board := screen.get("_planet_board") as SpaceSyndicatePlanetBoard
	var expand := board.find_child("FullscreenButton", true, false) as Button
	var deadline := Time.get_ticks_msec() + 150000
	while (is_instance_valid(resume) and resume.is_visible_in_tree() or not expand.is_visible_in_tree() or flow.call("runtime_phase") != "submission") and Time.get_ticks_msec() < deadline:
		await process_frame
	await _click_visible_button(expand)
	var wallet := board.find_child("FullscreenAccountMenu", true, false) as MenuButton
	if wallet == null or not wallet.is_visible_in_tree():
		_expect(false, "the restored match offers its fullscreen wallet")
		return
	await _click_visible_button(wallet)
	var popup := wallet.get_popup()
	_expect(popup.visible, "the wallet is open before the end of the match")
	var saw_credited_sale := false
	while not feedback.is_visible_in_tree() and Time.get_ticks_msec() < deadline:
		await process_frame
		if popup.visible and popup.item_count == 10 and popup.get_item_text(9).contains("08") and popup.get_item_text(9).contains("11"):
			saw_credited_sale = true
	_expect(saw_credited_sale and feedback.is_visible_in_tree() and not popup.visible, "the actual credited route was visible and the final results closed the wallet")


func _hold_inventory_prices_until_result(screen: Control, flow: Node, feedback: Button, resume: Button) -> void:
	var deadline := Time.get_ticks_msec() + 150000
	var inventory := screen.get_node("%CommodityHandTabButton") as Button
	while (is_instance_valid(resume) and resume.is_visible_in_tree() or not inventory.is_visible_in_tree() or flow.call("runtime_phase") != "submission") and Time.get_ticks_msec() < deadline:
		await process_frame
	await _click_visible_button(inventory)
	var prices := screen.find_child("InventoryMarketPrices", true, false) as MenuButton
	if prices == null:
		_expect(false, "the restored inventory must expose its live price list")
		return
	prices.grab_focus()
	var accept := InputEventKey.new()
	accept.keycode = KEY_SPACE
	accept.pressed = true
	root.push_input(accept, true)
	accept = accept.duplicate()
	accept.pressed = false
	root.push_input(accept, true)
	await process_frame
	var popup := prices.get_popup()
	var selected := -1
	for item in range(1, popup.item_count):
		if popup.get_item_metadata(item) == "commodity.dream_fragrance.rank_1":
			selected = item
	if not popup.visible or selected < 0:
		_expect(false, "the price of the traded good is open before settlement: visible=%s count=%d selected=%d" % [popup.visible, popup.item_count, selected])
		return
	popup.set_focused_item(selected)
	var market: Dictionary = screen.get("_v075_snapshot").standard_trade_public.public_market_snapshot
	var initial_revision: int = market.price_revision
	var starting_cents: int = market.quotes_by_product["梦境香氛"].price_cents
	var revised_cents := -1
	while not feedback.is_visible_in_tree() and Time.get_ticks_msec() < deadline:
		await process_frame
		if popup.visible and revised_cents < 0:
			market = screen.get("_v075_snapshot").standard_trade_public.public_market_snapshot
			var cents: int = market.quotes_by_product["梦境香氛"].price_cents
			if market.price_revision > initial_revision and cents != starting_cents and popup.get_item_text(selected).ends_with("$%d.%02d" % [cents / 100, cents % 100]):
				_expect(popup.get_focused_item() == selected and popup.get_item_metadata(selected) == "commodity.dream_fragrance.rank_1", "repricing keeps the player's selected product")
				revised_cents = cents
	_expect(revised_cents > 0, "the still-open list showed a real published price change before the ending")
	_expect(feedback.is_visible_in_tree() and not popup.visible, "the result dismisses the open inventory price list")
	var filter := screen.get_node("%PlanetBoard").get_node("%GoodsFlowMenu") as MenuButton
	popup.index_pressed.emit(selected)
	for frame in 3:
		await process_frame
	_expect(filter.get_popup().is_item_checked(0) and not filter.has_focus(), "a late price selection cannot change the map behind the result")
	print("POSTGAME_PRICES|", JSON.stringify({"start_cents": starting_cents, "revised_cents": revised_cents, "popup_closed": not popup.visible}))


func _inspect_postgame_markets(screen: Control, flow: Node, actions: Control) -> void:
	var market := screen.find_child("StandardResultMarket", true, false) as MenuButton
	var before: Dictionary = flow.call("local_snapshot")
	var ledger: Dictionary = before.standard_trade_public.region_commodity_gdp_cents
	var total := 0
	for cents: int in ledger.values():
		total += cents
	_expect(is_instance_valid(market) and market.is_visible_in_tree() and not market.disabled and ledger.get("region.010", 0) > 0, "a real settled Region 11 market is available on the scoresheet")
	if not is_instance_valid(market):
		return
	var total_text: String = screen.call("_format_standard_cents", total)
	_expect(market.text.contains(total_text) and market.text.contains(tr("商品 GDP", &"standard_install")), "the visible GDP total equals all settled destination-region values")
	await _click_visible_button(market)
	var popup := market.get_popup()
	var destination := -1
	for index in range(1, popup.item_count):
		var row: Dictionary = popup.get_item_metadata(index)
		_expect(row.keys().size() == 2 and ledger.get(row.id) == row.cents, "a market row exposes only public region and settled cents")
		if row.id == "region.010":
			destination = index
	_expect(popup.visible and destination > 0 and popup.get_item_text(destination).contains("11"), "the public breakdown names the actual destination")
	if destination > 0:
		popup.hide()
		popup.index_pressed.emit(destination)
		_expect(market.text.contains(popup.get_item_text(destination)) and popup.is_item_checked(destination), "selecting the destination shows its own GDP")
	var after: Dictionary = flow.call("local_snapshot")
	_expect(after.final_settlement == before.final_settlement and after.standard_trade_public == before.standard_trade_public, "using the GDP report cannot change the winner, standings or trade")
	var parent := actions.get_parent()
	screen.call("_show_result_market_totals", parent, actions, {"standard_trade_public": {"available": true, "region_commodity_gdp_cents": {}}})
	_expect(market.is_visible_in_tree() and market.disabled and market.text == tr("本局没有已结算的市场交易。", &"postgame"), "an explicit empty public ledger has no invented GDP")
	screen.call("_show_result_market_totals", parent, actions, {"standard_trade_public": {"available": true}})
	_expect(not market.is_visible_in_tree(), "an unavailable ledger cannot be presented as zero")
	screen.call("_show_result_market_totals", parent, actions, before)
	print("POSTGAME_PUBLIC_GDP|", JSON.stringify({"total_cents": total, "region_11_cents": ledger.get("region.010"), "rank_rows": before.final_settlement.standings.size()}))


func _click_visible_button(button: Button) -> void:
	if not button.is_visible_in_tree() or button.disabled:
		_expect(false, "pointer target must be visible and enabled")
		return
	for _frame in range(3):
		await process_frame
	var point := button.get_global_rect().get_center()
	if not root.get_visible_rect().has_point(point):
		_expect(false, "TEST_PRECONDITION pointer target is inside the viewport")
		return
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move, true)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	if hovered != button and not (hovered != null and button.is_ancestor_of(hovered)):
		_expect(false, "TEST_PRECONDITION pointer target is not occluded: " + str(button.get_path()) + " hovered=" + str(hovered.get_path() if hovered != null else NodePath()))
		return
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	root.push_input(down, true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.position = point
	up.global_position = point
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	root.push_input(up, true)
	for _frame in range(4):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error(message)


func _finish() -> void:
	print((
		"V076_COMMERCIAL_SHELL_REACHABILITY_TEST|status=%s|passed=%d|total=%d|failures=%s"
	) % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks - _failures.size(),
		_checks,
		JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)
