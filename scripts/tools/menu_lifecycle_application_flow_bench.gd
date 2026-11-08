extends Node

@export var auto_run := true

var _checks := 0
var _failures: Array[String] = []
var _run_started := false
var _last_result: Dictionary = {}


func _ready() -> void:
	if auto_run and not Engine.is_editor_hint():
		call_deferred("_run_auto_bench")


func _run_auto_bench() -> void:
	var result := await run_bench()
	get_tree().quit(0 if bool(result.get("passed", false)) else 1)


func run_bench() -> Dictionary:
	if _run_started:
		return _last_result.duplicate(true)
	_run_started = true
	await _frames(8)
	var production_main := get_node_or_null("ProductionMain")
	var lifecycle := production_main.get_node_or_null(
		"CommercialMenuLifecycleApplicationFlowController"
	) as MenuLifecycleApplicationFlowController if production_main != null else null
	var flow := production_main.get_node_or_null(
		"V075RuntimeComposition"
	) if production_main != null else null
	var runtime := flow.get_node_or_null("V075RuntimeOwner") if flow != null else null
	var overlay := production_main.get_node_or_null(
		"V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
	) as SpaceSyndicateMenuOverlay if production_main != null else null
	_check(lifecycle != null, "production composes the current typed menu lifecycle owner")
	_check(flow != null and runtime != null and overlay != null, "current production menu dependencies exist")
	if lifecycle == null or flow == null or runtime == null or overlay == null:
		return _finish()

	var initial_debug := lifecycle.debug_snapshot()
	_check(int(initial_debug.get("root_open_count", 0)) == 1, "startup opens the root lobby exactly once")
	_check(
		overlay.visible
			and str(overlay.debug_snapshot().get("title", "")) == "太空辛迪加｜星球赌桌",
		"startup root lobby is visible"
	)
	_check(overlay.find_child("MainMenuPlanetLobbyPanel", true, false) != null, "root lobby is a scene-owned child")

	var start_intent := flow.call("issue_intent", "new_game.start", {
		"player_count": 3,
		"seed": 900626427,
		"map_seed": 900626427,
		"region_count": 8,
		"geography_complexity": "SIMPLE",
		"land_ocean_profile": "BALANCED",
	}) as Dictionary
	var started := flow.call("submit_intent", start_intent) as Dictionary
	_check(bool(started.get("accepted", false)), "formal current Flow starts the isolated menu bench table")
	if not bool(started.get("accepted", false)):
		return _finish()
	await _frames(12)
	_check(
		bool((flow.call("local_snapshot") as Dictionary).get("match_started", false)),
		"current formal table is active before pause routing"
	)
	var barrier_drained := false
	for _frame in range(180):
		if str(flow.call("runtime_phase")) != "presenting":
			barrier_drained = true
			break
		await get_tree().process_frame
	_check(barrier_drained, "new-game presentation barrier drains before menu routing probes")
	if not barrier_drained:
		return _finish()
	_check(
		lifecycle.close_to_table(),
		"component fixture closes the initial root lobby after the formal table starts"
	)
	await _frames(3)
	_check(not overlay.visible, "formal table is visible before the running pause probe")


	_check(lifecycle.open_pause_menu(), "running table opens the pause menu through the lifecycle owner")
	_check(str(overlay.debug_snapshot().get("title", "")) == "暂停菜单", "running table renders the pause shell")
	_check(overlay.find_child("PauseMenuSummaryBoard", true, false) != null, "pause summary uses the reusable scene")

	var close_before := int(lifecycle.debug_snapshot().get("close_count", 0))
	overlay.continue_requested.emit()
	await _frames(3)
	_check(
		int(lifecycle.debug_snapshot().get("close_count", 0)) == close_before + 1,
		"continue signal closes exactly once"
	)
	_check(not overlay.visible, "continue hides the running pause shell")




	_arrange_owner_phase(runtime, "settled")
	_check(str(flow.call("runtime_phase")) == "settled", "fixture exposes the formal settled navigation phase")
	var settled_before := lifecycle.debug_snapshot()
	_check(lifecycle.open_pause_menu(), "settled header menu request is accepted")
	var settled_after := lifecycle.debug_snapshot()
	_check(
		int(settled_after.get("root_open_count", 0))
			== int(settled_before.get("root_open_count", 0)) + 1,
		"settled header menu opens the root lobby exactly once"
	)
	_check(
		int(settled_after.get("pause_open_count", 0))
			== int(settled_before.get("pause_open_count", 0)),
		"settled header menu skips the unusable pause shell"
	)
	_check(
		str(overlay.debug_snapshot().get("title", "")) == "太空辛迪加｜星球赌桌",
		"settled header menu renders the root lobby directly"
	)
	var terminal_root_lobby := overlay.find_child(
		"MainMenuPlanetLobbyPanel", true, false
	) as Control
	var terminal_new_run: Button = null
	if terminal_root_lobby != null and terminal_root_lobby.has_method("get_action_button"):
		terminal_new_run = terminal_root_lobby.call("get_action_button", "new_run") as Button
	_check(
		terminal_new_run != null and not terminal_new_run.disabled,
		"settled root lobby exposes an enabled normal New Run action"
	)

	_arrange_owner_phase(runtime, "failed")
	_check(str(flow.call("runtime_phase")) == "failed", "fixture exposes the formal failed navigation phase")
	var failed_before := lifecycle.debug_snapshot()
	_check(lifecycle.open_pause_menu(), "failed header menu request is accepted")
	var failed_after := lifecycle.debug_snapshot()
	_check(
		int(failed_after.get("root_open_count", 0))
			== int(failed_before.get("root_open_count", 0)) + 1,
		"failed header menu opens the root lobby exactly once"
	)
	_check(
		int(failed_after.get("pause_open_count", 0))
			== int(failed_before.get("pause_open_count", 0)),
		"failed header menu also skips the unusable pause shell"
	)

	var main_source := FileAccess.get_file_as_string("res://scripts/" + "main.gd")
	for retired_symbol in [
		"func _open_main_menu(", "func _open_pause_menu(", "func _show_menu(", "func _close_menu(",
		"func _bind_menu_overlay_scene(", "func _on_menu_quick_nav_action_requested(", "MenuRootLobbyScene",
		"var menu_overlay", "var menu_preview_box", "var menu_load_run_button", "var speed_before_menu", "var time_scale",
	]:
		_check(not main_source.contains(retired_symbol), "Main menu lifecycle symbol is retired: %s" % retired_symbol)
	var lifecycle_source := FileAccess.get_file_as_string("res://scripts/runtime/menu_lifecycle_application_flow_controller.gd")
	_check(
		not lifecycle_source.contains("scripts/" + "main.gd")
			and not lifecycle_source.contains("/root/" + "Main")
			and not lifecycle_source.contains("current_scene"),
		"menu lifecycle has no Main or service-locator fallback"
	)
	for private_token in ["hidden_owner", "true_owner", "owner_truth", "ai_plan", "decision_samples", "learning_bonus"]:
		_check(not lifecycle_source.to_lower().contains(private_token), "menu lifecycle contains no private token: %s" % private_token)
	return _finish()


func _arrange_owner_phase(runtime: Node, phase: String) -> void:
	# Component-fixture arrangement only. The full natural acceptance must reach
	# FinalSettlement without using this helper or any direct authority write.
	runtime.set("_phase", phase)
	runtime.set(
		"_v075_snapshot_generation",
		int(runtime.get("_v075_snapshot_generation")) + 1
	)


func _frames(count: int) -> void:
	for _frame in range(count):
		await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> Dictionary:
	_last_result = {
		"passed": _failures.is_empty(),
		"checks": _checks,
		"failures": _failures.duplicate(),
	}
	print(
		"MenuLifecycleApplicationFlowBench: %s %d/%d" % [
			"PASS" if _failures.is_empty() else "FAIL",
			_checks - _failures.size(),
			_checks,
		]
	)
	if not _failures.is_empty():
		push_error(
			"MenuLifecycleApplicationFlowBench failures:\n- "
			+ "\n- ".join(_failures)
		)
	return _last_result.duplicate(true)