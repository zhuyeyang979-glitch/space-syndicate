extends SceneTree

# Draft only: root must MCP-write/readback before guarded execution.
# Real Main composition and real Button signals; no desktop input or gameplay.
const MAIN_SCENE := "res://scenes/main.tscn"
const MENU_PATH := "V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"

var _checks := 0
var _failures: Array[String] = []
var _main: Node
var _node_ids: Array[int] = []
var _baseline_nodes := 0
var _baseline_orphans := 0
var _cleanup: Dictionary = {}
var _observed: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	await _frames(2)
	_baseline_nodes = get_node_count()
	_baseline_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed := load(MAIN_SCENE) as PackedScene
	_expect(packed != null, "formal Main PackedScene loads")
	if packed == null:
		await _finish()
		return
	_main = packed.instantiate()
	_expect(_main != null, "formal Main instantiates")
	if _main == null:
		await _finish()
		return
	root.add_child(_main)
	current_scene = _main
	await _frames(8)
	var flow := _main.get_node_or_null("V075RuntimeComposition")
	var menu := _main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	var coordinator := _main.get_node_or_null("V076ChapterCoordinator")
	var overlay := _main.get_node_or_null(MENU_PATH) as Control
	var screen := _main.get_node_or_null("V075GameScreen") as Control
	_expect(_main.is_node_ready(), "formal Main reaches ready")
	_expect(flow != null and menu != null and coordinator != null and overlay != null and screen != null, "formal Main exposes flow, menu, coordinator, shell and screen")
	if flow == null or menu == null or coordinator == null or overlay == null or screen == null:
		await _finish()
		return
	var contracts_ready := flow.has_method("debug_snapshot") and flow.has_method("runtime_phase") and flow.has_method("local_snapshot") and coordinator.has_method("selection_panel") and coordinator.has_method("debug_snapshot")
	_expect(contracts_ready, "production flow and coordinator scripts expose their read-only contracts")
	if not contracts_ready:
		await _finish()
		return
	var flow_before: Dictionary = flow.call("debug_snapshot")
	_expect(bool(flow_before.get("composition_ready", false)), "production composition is ready")
	if not bool(flow_before.get("composition_ready", false)):
		await _finish()
		return
	_expect(str(flow.call("runtime_phase")) == "idle", "production flow starts idle")
	_expect(overlay.is_visible_in_tree(), "formal Main shows the production root menu")
	var selector: Control = coordinator.call("selection_panel")
	_expect(selector != null and selector.is_node_ready(), "production coordinator owns a ready selector")
	if selector == null:
		await _finish()
		return
	_expect(not selector.is_visible_in_tree(), "initial selector is hidden and cannot cover the free menu")
	var chapter_before: Dictionary = coordinator.call("debug_snapshot")
	var lobby := overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	_expect(lobby != null, "real root lobby is composed in the formal shell")
	if lobby == null:
		await _finish()
		return
	var chapters: Button = lobby.call("get_action_button", "tutorial_chapters")
	var new_run: Button = lobby.call("get_action_button", "new_run")
	_expect(_usable(chapters) and _usable(new_run), "real tutorial_chapters and new_run buttons are visible and enabled")
	if not _usable(chapters) or not _usable(new_run):
		await _finish()
		return
	# SIGNAL_FIXTURE: this is not a mouse/keyboard or natural-play observation.
	chapters.pressed.emit()
	await _frames(3)
	_expect(selector.is_visible_in_tree(), "real tutorial button signal opens the production selector")
	var selector_view: Dictionary = selector.call("public_view_snapshot")
	_expect(bool((selector_view.get("validation", {}) as Dictionary).get("accepted", false)), "coordinator supplies a valid production chapter projection")
	var close := selector.find_child("ChapterCloseButton", true, false) as Button
	_expect(_usable(close), "real chapter close button is visible and enabled")
	if not _usable(close):
		await _finish()
		return
	close.pressed.emit()
	await _frames(3)
	_expect(not selector.is_visible_in_tree() and overlay.is_visible_in_tree(), "closing chapters restores the free root menu")
	# Closing composes a fresh lobby; reacquire its actual Button.
	lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	new_run = lobby.call("get_action_button", "new_run") as Button if lobby != null else null
	_expect(_usable(new_run), "free new_run remains visible and enabled after chapters close")
	if _usable(new_run):
		new_run.pressed.emit()
		await _frames(3)
		var setup := screen.get_node_or_null("OverlayLayer/StartOverlay") as Control
		_expect(setup != null and setup.is_visible_in_tree(), "free new_run opens the existing setup surface")
		_expect(not overlay.is_visible_in_tree() and not selector.is_visible_in_tree(), "chapter and root overlays leave free setup unobstructed")
	var flow_after: Dictionary = flow.call("debug_snapshot")
	var chapter_after: Dictionary = coordinator.call("debug_snapshot")
	var local_view: Dictionary = flow.call("local_snapshot")
	_expect(str(flow.call("runtime_phase")) == "idle" and not bool(local_view.get("match_started", false)), "menu navigation never starts a match")
	_expect(int(flow_after.get("session_sequence", -1)) == 0 and int(flow_after.get("new_game_publication_count", -1)) == 0, "no new-game session or publication occurs")
	_expect(str(chapter_after.get("active_chapter_id", "missing")).is_empty() and str(chapter_after.get("status", "")) == "idle", "no chapter start or objective is activated")
	_expect(chapter_after.get("progress", {}) == chapter_before.get("progress", {}) and chapter_after.get("save_path", "") == chapter_before.get("save_path", ""), "navigation preserves the read-only loaded progress and save path")
	_observed = {
		"runtime_phase": str(flow.call("runtime_phase")),
		"composition_ready": bool(flow_after.get("composition_ready", false)),
		"new_game_publication_count": int(flow_after.get("new_game_publication_count", -1)),
		"chapter_status": str(chapter_after.get("status", "")),
		"chapter_progress_load_count": int(chapter_after.get("progress_load_count", -1)),
	}
	await _finish()


func _usable(button: Button) -> bool:
	return button != null and button.is_visible_in_tree() and not button.disabled


func _collect_node_ids(node: Node) -> void:
	_node_ids.append(node.get_instance_id())
	for child in node.get_children(true):
		_collect_node_ids(child)


func _frames(count: int) -> void:
	for unused in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	if is_instance_valid(_main):
		_collect_node_ids(_main)
		current_scene = null
		_main.queue_free()
		_main = null
	await _frames(4)
	var residual_ids: Array[int] = []
	for id in _node_ids:
		if is_instance_id_valid(id):
			residual_ids.append(id)
	var after_nodes := get_node_count()
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_expect(residual_ids.is_empty(), "every instantiated Main descendant Node is freed")
	_expect(after_nodes <= _baseline_nodes, "SceneTree retains no extra Main nodes")
	_expect(after_orphans <= _baseline_orphans, "Main cleanup adds no orphan Nodes")
	_cleanup = {
		"tracked_main_nodes": _node_ids.size(), "residual_main_nodes": residual_ids.size(),
		"baseline_tree_nodes": _baseline_nodes, "after_tree_nodes": after_nodes,
		"baseline_orphan_nodes": _baseline_orphans, "after_orphan_nodes": after_orphans,
	}
	print("V076_CHAPTER_MAIN_COMPOSITION_SMOKE|status=%s|passed=%d|total=%d|evidence_class=PRODUCTION_MAIN_COMPOSITION_SIGNAL_FIXTURE|natural_gameplay=false|visual_acceptance=false|human_green=false|gameplay_state_injected=false|new_game_start_submitted=false|observed=%s|cleanup=%s|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_observed), JSON.stringify(_cleanup), JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)