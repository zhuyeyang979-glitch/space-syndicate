@tool
extends Node
class_name MenuLifecycleApplicationFlowController

## Scene-owned application shell lifecycle. It owns only menu presentation,
## pause/resume coordination, and root-lobby application actions. Gameplay
## state, simulation timing, page snapshots, and save data remain in their
## authoritative owners.

const ROOT_LOBBY_SCENE := preload("res://scenes/ui/MenuRootLobby.tscn")
const PAUSE_SUMMARY_SCENE := preload("res://scenes/ui/PauseMenuSummaryBoard.tscn")
const QUIT_CONFIRMATION_SCENE := preload("res://scenes/ui/QuitGameConfirmation.tscn")
const COMMERCIAL_CREDITS_SCENE := preload("res://scenes/ui/CommercialCreditsSurface.tscn")
const SETTINGS_SCENE := preload("res://scenes/ui/CommercialSettingsSurface.tscn")
const RULES_BOARD_SCENE := preload("res://scenes/ui/RulesQuickReferenceBoard.tscn")
const RULES_SNAPSHOT_SCRIPT := preload("res://scripts/viewmodels/rules_quick_reference_snapshot_v06.gd")
const COMPENDIUM_HUB_SNAPSHOT := preload("res://scripts/viewmodels/compendium_hub_snapshot.gd")
const STANDARD_COMMODITY_PROFILE := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const STANDARD_ECONOMIC_SETUP_META := &"space_syndicate_pending_standard_economic_mode"
const PRESENTATION_WINDOW_MODES := ["windowed", "fullscreen"]
const PRESENTATION_RESOLUTIONS := ["1366x768", "1600x960", "1920x1080"]
const PRESENTATION_LANGUAGES := ["zh-Hans", "en"]
const LANGUAGE_PREFERENCE_PATH := "user://presentation_language.cfg"
const DEFAULT_PRESENTATION_SETTINGS := {
	"master_volume": 1.0,
	"music_volume": 0.75,
	"sfx_volume": 0.85,
	"window_mode": "windowed",
	"resolution": "1600x960",
	"language": "en",
	"reduced_motion": false,
	"screen_shake": true,
	"tooltip_delay_ms": 420,
}

signal new_game_requested
signal finished_new_game_requested
signal tutorial_chapters_requested
signal presentation_settings_changed(snapshot: Dictionary)
signal quit_confirmation_visibility_changed

@export var menu_overlay_path: NodePath
@export var coordinator_path: NodePath
@export var world_session_state_path: NodePath
@export var application_flow_port_path: NodePath
@export var codex_navigation_owner_path: NodePath
@export var compendium_flow_path: NodePath
@export var game_screen_path: NodePath
@export var v075_application_flow_path: NodePath
@export var chapter_coordinator_path: NodePath
@export var open_root_on_ready := true

var _root_open_count := 0
var _pause_open_count := 0
var _requested_shell_count := 0
var _page_prepare_count := 0
var _close_count := 0
var _load_request_count := 0
var _load_run_button: Button
var _standard_load_failure := ""
var _root_lobby: SpaceSyndicateMenuRootLobby
var _setup_lobby_action := "new_run"
var _quit_confirmation: Control
var _quit_return_focus: Control
var _pause_return_focus_path := NodePath()
var _quit_message: Label
var _quit_cancel_button: Button
var _last_shell_kind: StringName = &""
var _initial_root_open_generation := 0
var _v075_saved_pace_multiplier := 1
var _v075_pause_depth := 0
var _settings_surface: Control
var _presentation_settings_snapshot: Dictionary = (
	DEFAULT_PRESENTATION_SETTINGS.duplicate(true)
)
var _saved_language := ""
var _saved_presentation_signature := ""
var _presentation_settings_revision := 1
var _presentation_settings_change_count := 0
var _presentation_settings_rejection_count := 0
var _presentation_settings_surface_load_count := 0
var _last_presentation_settings_reason := "session_defaults"
var _menu_input_response_count := 0
var _menu_input_response_last_ms := 0.0
var _menu_input_response_max_ms := 0.0


func _ready() -> void:
	set_process(false)
	set_process_input(false)
	if Engine.is_editor_hint():
		return
	if get_tree().root.has_meta("standard_load_failed"):
		_standard_load_failure = str(get_tree().root.get_meta("standard_load_failed"))
		get_tree().root.remove_meta("standard_load_failed")
	_restore_language_preference()
	_bind_export_safe_menu_signals()
	var save_flow := _standard_save_flow()
	if save_flow != null:
		save_flow.connect("standard_restore_finished", _on_standard_restore_finished)
	var screen := _game_screen()
	if screen != null and screen.has_signal("standard_postgame_requested"):
		screen.connect("standard_postgame_requested", _on_standard_postgame_requested)
	call_deferred("_propagate_presentation_settings_to_game_screen")
	if open_root_on_ready:
		call_deferred("_open_initial_root_if_current", _initial_root_open_generation)


func _restore_language_preference() -> void:
	var loaded := DEFAULT_PRESENTATION_SETTINGS.duplicate(true)
	if FileAccess.file_exists(LANGUAGE_PREFERENCE_PATH):
		var config := ConfigFile.new()
		if config.load(LANGUAGE_PREFERENCE_PATH) == OK:
			var stored: Variant = config.get_value("presentation", "language", "")
			if stored in PRESENTATION_LANGUAGES:
				loaded["language"] = str(stored)
				_saved_language = str(stored)
			for key: String in ["master_volume", "music_volume", "sfx_volume", "window_mode", "resolution", "reduced_motion", "screen_shake", "tooltip_delay_ms"]:
				if config.has_section_key("presentation", key):
					loaded[key] = config.get_value("presentation", key)
	_presentation_settings_snapshot = _normalized_presentation_settings(loaded, DEFAULT_PRESENTATION_SETTINGS)
	if not _saved_language.is_empty():
		_saved_presentation_signature = _presentation_persistence_signature(_presentation_settings_snapshot)
	_apply_language(str(_presentation_settings_snapshot.get("language", "en")))
	_apply_audio_bus_levels(_presentation_settings_snapshot)
	_apply_display_preferences(_presentation_settings_snapshot)


func _presentation_persistence_signature(snapshot: Dictionary) -> String:
	return "%s|%.3f|%.3f|%.3f|%s|%s|%s|%s|%d" % [
		str(snapshot.get("language", "en")),
		float(snapshot.get("master_volume", 1.0)),
		float(snapshot.get("music_volume", 0.75)),
		float(snapshot.get("sfx_volume", 0.85)),
		str(snapshot.get("window_mode", "windowed")),
		str(snapshot.get("resolution", "1600x960")),
		str(bool(snapshot.get("reduced_motion", false))),
		str(bool(snapshot.get("screen_shake", true))),
		int(snapshot.get("tooltip_delay_ms", 420)),
	]


func _can_mutate_os_window() -> bool:
	if Engine.is_editor_hint() or DisplayServer.get_name() == "headless":
		return false
	var args := OS.get_cmdline_args()
	for flag: String in ["--script", "--headless", "--position"]:
		if args.has(flag):
			return false
	return true


func _apply_display_preferences(snapshot: Dictionary) -> void:
	if not _can_mutate_os_window():
		return
	var window_mode := str(snapshot.get("window_mode", "windowed"))
	if window_mode == "fullscreen":
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var parts := str(snapshot.get("resolution", "1600x960")).split("x")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		var target_size := Vector2i(parts[0].to_int(), parts[1].to_int())
		if target_size.x >= 1280 and target_size.y >= 720 and DisplayServer.window_get_size() != target_size:
			DisplayServer.window_set_size(target_size)


func _apply_audio_bus_levels(snapshot: Dictionary) -> void:
	for bus_name: String in ["Master", "Music", "SFX"]:
		var index := AudioServer.get_bus_index(bus_name)
		if index < 0:
			continue
		var key := "%s_volume" % bus_name.to_lower()
		var linear := clampf(float(snapshot.get(key, 1.0)), 0.0, 1.0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))


func _apply_language(language: String) -> void:
	TranslationServer.set_locale("zh_Hans" if language == "zh-Hans" else "en")
	get_window().title = "太空辛迪加" if language == "zh-Hans" else "Space Syndicate"


func _save_language_preference(language: String) -> Error:
	var config := ConfigFile.new()
	config.set_value("presentation", "language", language)
	config.set_value("presentation", "master_volume", float(_presentation_settings_snapshot.get("master_volume", 1.0)))
	config.set_value("presentation", "music_volume", float(_presentation_settings_snapshot.get("music_volume", 0.75)))
	config.set_value("presentation", "sfx_volume", float(_presentation_settings_snapshot.get("sfx_volume", 0.85)))
	config.set_value("presentation", "window_mode", str(_presentation_settings_snapshot.get("window_mode", "windowed")))
	config.set_value("presentation", "resolution", str(_presentation_settings_snapshot.get("resolution", "1600x960")))
	config.set_value("presentation", "reduced_motion", bool(_presentation_settings_snapshot.get("reduced_motion", false)))
	config.set_value("presentation", "screen_shake", bool(_presentation_settings_snapshot.get("screen_shake", true)))
	config.set_value("presentation", "tooltip_delay_ms", int(_presentation_settings_snapshot.get("tooltip_delay_ms", 420)))
	var target := ProjectSettings.globalize_path(LANGUAGE_PREFERENCE_PATH)
	var temporary := target + ".%d.tmp" % OS.get_process_id()
	var error := config.save(temporary)
	if error == OK:
		error = DirAccess.rename_absolute(temporary, target)
	if error != OK and FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	return error


func _invalidate_initial_root_open() -> void:
	_initial_root_open_generation += 1


func _open_initial_root_if_current(generation: int) -> void:
	# Only the queued bootstrap opening is conditional. Explicit opens retain
	# their original API. Candidate restore closes set the existing shell kind
	# to table without calling a base close, so generation alone is insufficient.
	if not is_inside_tree() or is_queued_for_deletion() or not open_root_on_ready \
		or generation != _initial_root_open_generation or _last_shell_kind != &"":
		return
	open_root_menu()


func _bind_export_safe_menu_signals() -> void:
	var overlay := _menu_overlay()
	if overlay != null:
		overlay.visibility_changed.connect(_on_menu_visibility_changed.bind(overlay))
		_connect_menu_signal(overlay, &"continue_requested", &"close_to_table")
		_connect_menu_signal(overlay, &"main_menu_requested", &"_on_menu_back_requested")
		_connect_menu_signal(overlay, &"quick_nav_action_requested", &"_on_root_lobby_action_requested")
	var screen := _game_screen()
	if screen == null:
		return
	var button := screen.get_node_or_null(
		"RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton"
	) as BaseButton
	if button != null:
		_connect_menu_signal(button, &"pressed", &"open_pause_menu")
	var setup_close := screen.get_node_or_null("%StartOverlayClose") as Button
	if setup_close != null and _v075_application_flow() != null:
		setup_close.text = "返回大厅"
		_connect_menu_signal(setup_close, &"pressed", &"_on_idle_setup_cancel_requested")


func _connect_menu_signal(source: Object, signal_name: StringName, method_name: StringName) -> void:
	var handler := Callable(self, method_name)
	if source.has_signal(signal_name) and not source.is_connected(signal_name, handler):
		source.connect(signal_name, handler)


func prepare_application_page(_action_id: StringName) -> void:
	_page_prepare_count += 1
	_pause_for_application_surface()


func open_root_menu(focus_action_id: String = "") -> bool:
	if not _present_shell(
		"太空辛迪加｜星球赌桌",
		"秘密建城 · 匿名出牌 · 怪兽赌局\n控制区域，推进GDP，接受公开审计。",
		_has_active_table() and not _session_finished(),
		true,
		false
	):
		return false
	_attach_root_lobby()
	_root_open_count += 1
	_last_shell_kind = &"root"
	_focus_root_action(focus_action_id)
	return true


func _on_menu_back_requested() -> void:
	var opener := str(_last_shell_kind) if _last_shell_kind in [&"rules", &"settings", &"credits", &"compendium"] else ""
	if _last_shell_kind == &"pause" and _v075_application_flow() != null:
		opener = "continue"
	open_root_menu(opener)


func open_pause_menu() -> bool:
	if not _has_active_table() or _session_finished():
		return open_root_menu()
	var return_focus: NodePath = _pause_return_focus_path
	if _last_shell_kind != &"pause" and not is_menu_visible():
		var focus := get_viewport().gui_get_focus_owner()
		if is_instance_valid(focus):
			return_focus = focus.get_path()
	if not _present_shell(
		"暂停菜单",
		"游戏已暂停。",
		not _session_finished(),
		true,
		false,
		{"continue_text": "继续游戏", "back_text": "返回主菜单"}
	):
		return false
	_attach_pause_summary()
	_pause_open_count += 1
	_last_shell_kind = &"pause"
	if _v075_application_flow() != null:
		_pause_return_focus_path = return_focus
		_focus_pause_actions(_menu_overlay())
	return true


func _focus_pause_actions(overlay: SpaceSyndicateMenuOverlay) -> void:
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.border_color = Color("#bddbff")
	outline.set_border_width_all(2)
	outline.set_corner_radius_all(8)
	var save := overlay.get_preview_host().find_child("SaveStandardGame", true, false) as Button
	var actions: Array[Button] = []
	for button: Button in [overlay.continue_button, save, overlay.back_button]:
		if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled:
			actions.append(button)
	for index in actions.size():
		var button := actions[index]
		var previous := button.get_path_to(actions[index - 1])
		var following := button.get_path_to(actions[(index + 1) % actions.size()])
		button.focus_previous = previous
		button.focus_next = following
		button.set_focus_neighbor(SIDE_LEFT, previous)
		button.set_focus_neighbor(SIDE_TOP, previous)
		button.set_focus_neighbor(SIDE_RIGHT, following)
		button.set_focus_neighbor(SIDE_BOTTOM, following)
		button.add_theme_stylebox_override(&"focus", outline)
	if not actions.is_empty():
		actions[0].grab_focus()


func _clear_pause_action_focus(overlay: SpaceSyndicateMenuOverlay) -> void:
	_pause_return_focus_path = NodePath()
	for button: Button in [overlay.continue_button, overlay.back_button]:
		button.focus_next = NodePath()
		button.focus_previous = NodePath()
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			button.set_focus_neighbor(side, NodePath())
		button.remove_theme_stylebox_override(&"focus")


func _restore_pause_focus(path: NodePath) -> void:
	var screen := _game_screen()
	if screen == null:
		return
	var focus: Control = get_node_or_null(path) as Control if not path.is_empty() else null
	if not is_instance_valid(focus) or not screen.is_ancestor_of(focus) \
			or not focus.is_visible_in_tree() or focus.get_focus_mode_with_override() == Control.FOCUS_NONE \
			or (focus is BaseButton and (focus as BaseButton).disabled):
		focus = screen.get_node_or_null("%CommercialMenuButton") as Button
	if is_instance_valid(focus) and focus.is_visible_in_tree() \
			and focus.get_focus_mode_with_override() != Control.FOCUS_NONE \
			and (not focus is BaseButton or not (focus as BaseButton).disabled):
		focus.grab_focus()


func present_requested_shell(title: String, summary: String, can_continue: bool) -> bool:
	if title.strip_edges().is_empty() or summary.strip_edges().is_empty():
		return false
	if not _present_shell(title, summary, can_continue, false, false):
		return false
	_requested_shell_count += 1
	_last_shell_kind = &"requested"
	return true


func close_to_table() -> bool:
	_invalidate_initial_root_open()
	var overlay := _menu_overlay()
	if overlay == null:
		return false
	if not _has_active_table():
		return open_root_menu()
	var restore_pause_focus := _last_shell_kind == &"pause" and _v075_application_flow() != null
	var return_focus: NodePath = _pause_return_focus_path
	if restore_pause_focus:
		_clear_pause_action_focus(overlay)
	overlay.visible = false
	overlay.set_body_text("", false)
	overlay.clear_preview()
	if not _session_finished():
		var coordinator := _coordinator()
		if coordinator != null:
			coordinator.resume_session()
		else:
			_resume_v075_pacing()
	_request_full_refresh()
	_close_count += 1
	_last_shell_kind = &"table"
	if restore_pause_focus:
		_restore_pause_focus(return_focus)
	return true


func is_menu_visible() -> bool:
	var overlay := _menu_overlay()
	return overlay != null and overlay.visible


func is_quit_confirmation_visible() -> bool:
	return is_instance_valid(_quit_confirmation) and _quit_confirmation.is_visible_in_tree()


func get_presentation_settings_snapshot() -> Dictionary:
	"""Return the current presentation settings. Language, audio, and accessibility preferences persist across launches."""
	return _presentation_settings_snapshot.duplicate(true)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel_quit_confirmation()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	var chapters := get_node_or_null(chapter_coordinator_path) if not chapter_coordinator_path.is_empty() else null
	if chapters != null:
		var selector := chapters.call("selection_panel") as Control
		if is_instance_valid(selector) and selector.is_visible_in_tree():
			return
		var chapter_result := chapters.get("_result") as Control
		if is_instance_valid(chapter_result) and chapter_result.is_visible_in_tree():
			return
	if is_menu_visible():
		if _last_shell_kind == &"root":
			if not is_instance_valid(_root_lobby) or not _root_lobby.is_visible_in_tree():
				return
			var flow := _v075_application_flow()
			if flow == null or str(flow.call("runtime_phase")) != "idle":
				return
			var focus := get_viewport().gui_get_focus_owner()
			if is_instance_valid(focus) and not _root_lobby.is_ancestor_of(focus):
				return
			get_viewport().set_input_as_handled()
			_show_quit_confirmation(focus)
			return
		if _last_shell_kind == &"pause":
			get_viewport().set_input_as_handled()
			close_to_table()
			return
		if _last_shell_kind == &"compendium":
			var codex_flow := get_node_or_null(compendium_flow_path) as CompendiumApplicationFlowController
			get_viewport().set_input_as_handled()
			if codex_flow != null and codex_flow.back_from_catalog():
				return
			_on_menu_back_requested()
			return
		get_viewport().set_input_as_handled()
		_on_menu_back_requested()
		return
	var screen := _game_screen()
	if screen != null:
		var start_overlay := screen.get_node_or_null("%StartOverlay") as Control
		if is_instance_valid(start_overlay) and start_overlay.is_visible_in_tree():
			var start_close := screen.get_node_or_null("%StartOverlayClose") as Button
			if is_instance_valid(start_close):
				get_viewport().set_input_as_handled()
				start_close.pressed.emit()
				return
		var region_popup := screen.get_node_or_null("%RegionPopup") as Control
		if is_instance_valid(region_popup) and region_popup.is_visible_in_tree():
			var region_close := screen.get_node_or_null("%RegionPopupClose") as Button
			if is_instance_valid(region_close):
				get_viewport().set_input_as_handled()
				region_close.pressed.emit()
				return
		var settlement_overlay := screen.get_node_or_null("%SettlementOverlay") as Control
		if is_instance_valid(settlement_overlay) and settlement_overlay.is_visible_in_tree():
			return
		var questionnaire: Node = screen.get("_questionnaire")
		if questionnaire != null and questionnaire.has_method("is_presented") and bool(questionnaire.call("is_presented")):
			return
		var planet_board := screen.get("_planet_board") as Node
		if is_instance_valid(planet_board):
			var fs_overlay := planet_board.get("fullscreen_overlay") as Control
			if is_instance_valid(fs_overlay) and fs_overlay.is_visible_in_tree() and planet_board.has_method("close_fullscreen_map"):
				get_viewport().set_input_as_handled()
				planet_board.call("close_fullscreen_map")
				return
		if bool(screen.get("_manual_drag_active")) or get_viewport().gui_is_dragging():
			return
	var live_flow := _v075_application_flow()
	if live_flow != null and str(live_flow.call("runtime_phase")) != "idle":
		get_viewport().set_input_as_handled()
		open_pause_menu()


func handle_key_request(keycode: Key) -> bool:
	if is_quit_confirmation_visible():
		if keycode == KEY_ESCAPE:
			_cancel_quit_confirmation()
		return keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]
	match keycode:
		KEY_ESCAPE:
			if is_menu_visible():
				var codex_flow := get_node_or_null(compendium_flow_path) as CompendiumApplicationFlowController
				if _last_shell_kind == &"compendium" and codex_flow != null:
					return codex_flow.back_from_catalog()
				close_to_table()
			else:
				var screen := _game_screen()
				if screen != null and screen.has_method("request_pause_menu"):
					screen.call("request_pause_menu")
			return true
		KEY_ENTER:
			if is_menu_visible():
				close_to_table()
				return true
		KEY_SPACE:
			if is_menu_visible():
				close_to_table()
			else:
				toggle_table_pause()
			return true
	return false


func handle_application_intent(intent: Dictionary) -> void:
	"""Release the shell before a real embedded New Game intent reaches Flow.

	The menu remains the single presentation owner.  This bridge only changes
	which presentation surface receives input; it never submits or rewrites the
	authoritative intent.
	"""
	if str(intent.get("intent_kind", "")) != "new_game.start":
		return
	_invalidate_initial_root_open()
	if is_menu_visible():
		close_to_embedded_new_game()


func toggle_table_pause() -> bool:
	_invalidate_initial_root_open()
	var coordinator := _coordinator()
	if coordinator == null:
		var flow := _v075_application_flow()
		if flow == null or _session_finished():
			return false
		if _v075_pause_depth > 0:
			_resume_v075_pacing()
		else:
			_pause_v075_pacing()
		return true
	if coordinator.session_is_finished():
		return false
	if coordinator.session_is_paused():
		coordinator.resume_session()
	else:
		coordinator.pause_session()
	_request_full_refresh()
	return true


func debug_snapshot() -> Dictionary:
	return {
		"controller_id": "menu_lifecycle_application_flow_controller_v1",
		"root_open_count": _root_open_count,
		"pause_open_count": _pause_open_count,
		"requested_shell_count": _requested_shell_count,
		"page_prepare_count": _page_prepare_count,
		"close_count": _close_count,
		"load_request_count": _load_request_count,
		"last_shell_kind": String(_last_shell_kind),
		"menu_visible": is_menu_visible(),
		"v075_application_flow_bound": _v075_application_flow() != null,
		"v075_pause_depth": _v075_pause_depth,
		"settings_surface_reachable": is_instance_valid(_settings_surface),
		"presentation_settings": get_presentation_settings_snapshot(),
		"presentation_settings_field_count": (
			_presentation_settings_snapshot.size()
		),
		"presentation_settings_revision": _presentation_settings_revision,
		"presentation_settings_change_count": (
			_presentation_settings_change_count
		),
		"presentation_settings_rejection_count": (
			_presentation_settings_rejection_count
		),
		"presentation_settings_surface_load_count": (
			_presentation_settings_surface_load_count
		),
		"last_presentation_settings_reason": (
			_last_presentation_settings_reason
		),
		"menu_input_response_count": _menu_input_response_count,
		"menu_input_response_last_ms": _menu_input_response_last_ms,
		"menu_input_response_max_ms": _menu_input_response_max_ms,
		"presentation_settings_owner_count": 1,
		"presentation_settings_session_only": false,
		"persistent_presentation_settings_fields": ["language"],
		"instant_test_mode_production_ui_reachable": false,
		"single_menu_owner": true,
		"owns_gameplay_state": false,
		"owns_world_clock": false,
		"owns_page_snapshots": false,
		"owns_save_data": false,
		"references_main": false,
	}


func _present_shell(
	title: String,
	body: String,
	can_continue: bool,
	show_main_actions: bool,
	compact_page: bool,
	button_labels: Dictionary = {}
) -> bool:
	var overlay := _menu_overlay()
	if overlay == null:
		return false
	if _last_shell_kind == &"pause" and _v075_application_flow() != null:
		_clear_pause_action_focus(overlay)
	_hide_quit_confirmation()
	_pause_for_application_surface()
	_load_run_button = null
	_root_lobby = null
	var root_table_menu := show_main_actions and title == "太空辛迪加｜星球赌桌"
	overlay.present_menu_shell({
		"title": title,
		"body": body,
		"context": _context_text(title, show_main_actions),
		"context_visible": not root_table_menu and not compact_page and title != "暂停菜单",
		"hint": _hint_text(title, show_main_actions),
		"hint_visible": not root_table_menu and not compact_page and title != "暂停菜单",
		"continue_disabled": not can_continue,
		"continue_visible": can_continue and show_main_actions and not root_table_menu,
		"back_visible": not root_table_menu,
		"button_labels": button_labels,
		"nav_visible": not root_table_menu,
		"run_save_visible": show_main_actions,
		"root_table_menu": root_table_menu,
		"opaque_backdrop": root_table_menu or title == "设置",
		"compact_page": compact_page,
		"quick_nav": _quick_nav_entries(),
		"quick_nav_active_id": _quick_nav_active_key(title),
		"quick_nav_visible": not compact_page and title not in ["太空辛迪加｜星球赌桌", "暂停菜单"],
	})
	if show_main_actions:
		_refresh_run_save_state()
	overlay.refresh_current_layout()
	return true


func _pause_for_application_surface() -> void:
	_invalidate_initial_root_open()
	var coordinator := _coordinator()
	if coordinator != null:
		coordinator.pause_session()
	elif _v075_pause_depth == 0 and not _session_finished():
		# A terminal pacing receipt would put the root lobby into a temporary publication barrier.
		_pause_v075_pacing()
	var navigation := _codex_navigation_owner()
	if navigation != null:
		navigation.set_catalog_mode("")


func _attach_root_lobby() -> void:
	var overlay := _menu_overlay()
	if overlay == null:
		return
	overlay.clear_preview()
	var host := overlay.get_preview_host()
	if host == null:
		return
	host.visible = true
	var lobby := ROOT_LOBBY_SCENE.instantiate() as SpaceSyndicateMenuRootLobby
	if lobby == null:
		return
	host.add_child(lobby)
	lobby.action_requested.connect(_on_root_lobby_action_requested)
	lobby.setup_requested.connect(_on_root_setup_requested)
	lobby.rules_requested.connect(_on_root_rules_requested)
	lobby.compendium_requested.connect(_on_root_compendium_requested)
	lobby.set_lobby(_root_lobby_snapshot())
	_load_run_button = lobby.get_load_run_button()
	_root_lobby = lobby
	_refresh_run_save_state()


func _attach_pause_summary() -> void:
	var overlay := _menu_overlay()
	if overlay == null:
		return
	overlay.clear_preview()
	var host := overlay.get_preview_host()
	if host == null:
		return
	host.visible = true
	var board := PAUSE_SUMMARY_SCENE.instantiate() as Control
	if board != null:
		_polish_pause_summary_board(board)
		host.add_child(board)
		_add_standard_save_button(board)


func _polish_pause_summary_board(board: Control) -> void:
	if board is VBoxContainer:
		(board as VBoxContainer).add_theme_constant_override("separation", 10)
	for spec: Array in [
		["ContinueCard", Color("#22c55e")],
		["LobbyCard", Color("#38bdf8")],
	]:
		var card := board.get_node_or_null(str(spec[0])) as PanelContainer
		if card == null:
			continue
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#081424", 0.92)
		style.border_color = spec[1] as Color
		style.border_width_left = 3
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 1
		style.set_corner_radius_all(8)
		card.add_theme_stylebox_override("panel", style)
		var body := card.get_node_or_null("Margin/Body") as Label
		if body != null:
			body.add_theme_color_override("font_color", Color("#cbd5e1"))
			body.add_theme_font_size_override("font_size", 14)


func _on_root_lobby_action_requested(action_id: String) -> void:
	var started_usec := Time.get_ticks_usec()
	match action_id:
		"tutorial_chapters":
			tutorial_chapters_requested.emit()
		"continue":
			close_to_table()
		"load_run":
			_load_run_from_menu()
		"credits":
			_open_credits()
		"settings":
			_open_settings()
		"rules":
			_on_root_rules_requested()
		"compendium":
			_on_root_compendium_requested()
		"setup":
			_on_root_setup_requested()
		"new_run_commodity_candidate":
			_open_standard_economic_setup(STANDARD_COMMODITY_PROFILE.PROFILE_ID)
		"quit":
			_show_quit_confirmation()
	_record_menu_input_response(started_usec)


func _show_quit_confirmation(return_focus: Control = null) -> void:
	var overlay := _menu_overlay()
	if overlay == null or not overlay.is_visible_in_tree() or _last_shell_kind != &"root" 			or is_quit_confirmation_visible():
		return
	if not is_instance_valid(_quit_confirmation):
		_quit_confirmation = QUIT_CONFIRMATION_SCENE.instantiate() as Control
		overlay.add_child(_quit_confirmation)
		_quit_message = _quit_confirmation.get_node("Center/Panel/Rows/QuitGameMessage") as Label
		_quit_cancel_button = _quit_confirmation.get_node(
			"Center/Panel/Rows/Actions/QuitGameCancelButton"
		) as Button
		var confirm := _quit_confirmation.get_node(
			"Center/Panel/Rows/Actions/QuitGameConfirmButton"
		) as Button
		_quit_cancel_button.pressed.connect(_cancel_quit_confirmation)
		confirm.pressed.connect(_confirm_quit)
	if _has_active_table() and not _session_finished():
		_quit_message.text = "退出会结束当前对局。"
	else:
		_quit_message.text = "确认退出游戏？"
	_quit_return_focus = return_focus
	_quit_confirmation.show()
	quit_confirmation_visibility_changed.emit()
	_quit_cancel_button.grab_focus()
	set_process_input(true)


func _cancel_quit_confirmation() -> void:
	var return_focus := _quit_return_focus
	_hide_quit_confirmation()
	if is_instance_valid(return_focus) and return_focus.is_visible_in_tree():
		return_focus.grab_focus()
	else:
		_focus_root_action("quit")


func _hide_quit_confirmation() -> void:
	_quit_return_focus = null
	set_process_input(false)
	if is_instance_valid(_quit_confirmation) and _quit_confirmation.visible:
		_quit_confirmation.hide()
		quit_confirmation_visibility_changed.emit()


func _confirm_quit() -> void:
	if is_quit_confirmation_visible():
		get_tree().quit()


func _on_menu_visibility_changed(overlay: SpaceSyndicateMenuOverlay) -> void:
	if not overlay.is_visible_in_tree():
		_hide_quit_confirmation()


func _record_menu_input_response(started_usec: int) -> void:
	var elapsed_ms := maxf(
		0.0,
		float(Time.get_ticks_usec() - started_usec) / 1000.0
	)
	_menu_input_response_count += 1
	_menu_input_response_last_ms = elapsed_ms
	_menu_input_response_max_ms = maxf(
		_menu_input_response_max_ms,
		elapsed_ms
	)
	var screen := _game_screen()
	if (
		screen != null
		and screen.has_method("record_presentation_input_response")
	):
		screen.call(
			"record_presentation_input_response",
			"menu",
			elapsed_ms
		)


func _on_standard_postgame_requested(action: String) -> void:
	var flow := _v075_application_flow()
	if flow == null or flow.call("runtime_phase") != "settled":
		return
	if action == "again":
		_on_root_setup_requested()
	elif action == "menu":
		open_root_menu("new_run")


func _on_root_setup_requested() -> void:
	# The ordinary menu always resets the existing setup to legacy.
	_open_standard_economic_setup("legacy")


func _open_standard_economic_setup(economic_mode: String) -> void:
	if _application_flow_port() != null:
		# The legacy application shell has no current candidate-mode contract.
		if economic_mode == "legacy":
			_submit_application_action("setup")
		return
	var flow := _v075_application_flow()
	var phase := "idle"
	if flow != null and flow.has_method("runtime_phase"):
		phase = str(flow.call("runtime_phase"))
		if phase not in ["idle", "settled", "failed"]:
			return
	var screen := _game_screen()
	if screen == null or not screen.has_method("set_standard_economic_mode"):
		return
	if not bool(screen.call("set_standard_economic_mode", economic_mode)):
		return
	var root_window := get_tree().root
	if root_window.has_meta(STANDARD_ECONOMIC_SETUP_META):
		root_window.remove_meta(STANDARD_ECONOMIC_SETUP_META)
	if phase in ["settled", "failed"]:
		# Presentation enum only. The existing Bootstrap still owns replacement.
		root_window.set_meta(STANDARD_ECONOMIC_SETUP_META, economic_mode)
		finished_new_game_requested.emit()
		return
	_setup_lobby_action = "new_run" if economic_mode == "legacy" else "new_run_commodity_candidate"
	new_game_requested.emit()
	close_to_embedded_new_game()


func _on_idle_setup_cancel_requested() -> void:
	var flow := _v075_application_flow()
	if flow == null or str(flow.call("runtime_phase")) != "idle" or is_menu_visible():
		return
	var action_id := _setup_lobby_action
	_setup_lobby_action = "new_run"
	open_root_menu(action_id)


func _focus_root_action(action_id: String) -> void:
	if not is_instance_valid(_root_lobby):
		return
	# An explicit return target takes precedence over the cover's primary action.
	for button: Button in [_root_lobby.get_action_button(action_id), _root_lobby.primary_button]:
		if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled:
			button.grab_focus()
			return


func _on_root_rules_requested() -> void:
	if _application_flow_port() != null:
		_submit_application_action("rules")
		return
	_open_static_rules()


func _on_root_compendium_requested() -> void:
	var flow := get_node_or_null(compendium_flow_path) as CompendiumApplicationFlowController
	if flow != null:
		if not _present_shell("卡牌图鉴", "公开卡牌目录", false, false, false): return
		if flow.open_cards(): _last_shell_kind = &"compendium"
		return
	if _application_flow_port() != null:
		_submit_application_action("compendium")
		return
	_open_static_compendium()


func _submit_application_action(action_id: String) -> void:
	var port := _application_flow_port()
	if port != null:
		port.submit_action(action_id)


func _open_credits() -> void:
	if not _present_shell("Credits", "第三方素材、许可证、音乐与字体。", false, false, true):
		return
	var overlay := _menu_overlay()
	if overlay == null:
		return
	overlay.clear_preview()
	var host := overlay.get_preview_host()
	if host == null:
		return
	host.visible = true
	var credits := COMMERCIAL_CREDITS_SCENE.instantiate() as Control
	if credits != null:
		host.add_child(credits)
	_last_shell_kind = &"credits"


func _standard_save_flow() -> Node:
	var flow := _v075_application_flow()
	if flow != null and flow.has_method("supports_standard_archive") and flow.call("supports_standard_archive"):
		return flow
	return null

func _add_standard_save_button(board: Control) -> void:
	var flow := _standard_save_flow()
	if flow == null or flow.call("runtime_phase") != "submission" or flow.get("_standard_journal").genesis.is_empty():
		return
	var button := Button.new()
	button.name = "SaveStandardGame"
	button.set_meta(&"save_btn_raw_key", "保存本局")
	button.text = tr("保存本局")
	button.custom_minimum_size = Vector2(0.0, 44.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#e0f2fe"))
	var sn := StyleBoxFlat.new()
	sn.bg_color = Color("#0d263b")
	sn.border_color = Color("#38bdf8")
	sn.set_border_width_all(1)
	sn.set_corner_radius_all(8)
	sn.content_margin_left = 16.0
	sn.content_margin_right = 16.0
	sn.content_margin_top = 8.0
	sn.content_margin_bottom = 8.0
	var sh := sn.duplicate() as StyleBoxFlat
	sh.bg_color = Color("#143957")
	sh.border_color = Color("#7dd3fc")
	var sp := sn.duplicate() as StyleBoxFlat
	sp.bg_color = Color("#091b2b")
	button.add_theme_stylebox_override("normal", sn)
	button.add_theme_stylebox_override("hover", sh)
	button.add_theme_stylebox_override("pressed", sp)
	button.add_theme_stylebox_override("focus", sh)
	board.add_child(button)
	button.pressed.connect(func() -> void:
		var screen := _game_screen()
		var view: Dictionary = screen.call("standard_resume_view") if screen != null and screen.has_method("standard_resume_view") else {}
		var intent: Dictionary = flow.call("issue_intent", "persistence.save", {"view":view})
		var result: Dictionary = flow.call("submit_intent", intent)
		if result.get("accepted") == true:
			button.set_meta(&"save_btn_raw_key", "本局已保存")
			button.text = tr("本局已保存")
			_tint_standard_save_button(button, Color("#0d3324"), Color("#22c55e"), Color("#bbf7d0"))
		elif result.get("reason_code") == "standard_save_manual_continuation":
			button.set_meta(&"save_btn_raw_key", "手动维护模式无法保存，原存档已保留")
			button.text = tr("手动维护模式无法保存，原存档已保留")
			_tint_standard_save_button(button, Color("#33240d"), Color("#f59e0b"), Color("#fde68a"))
		elif result.get("reason_code") == "standard_save_publication_pending":
			button.set_meta(&"save_btn_raw_key", "行动结算后，再点一次保存")
			button.text = tr("行动结算后，再点一次保存")
			_tint_standard_save_button(button, Color("#33240d"), Color("#f59e0b"), Color("#fde68a"))
		else:
			button.set_meta(&"save_btn_raw_key", "保存失败，原存档已保留")
			button.text = tr("保存失败，原存档已保留")
			_tint_standard_save_button(button, Color("#36131c"), Color("#fb7185"), Color("#fecdd3"))
	)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		var overlay := _menu_overlay()
		if is_instance_valid(overlay):
			var save_btn := overlay.find_child("SaveStandardGame", true, false) as Button
			if is_instance_valid(save_btn) and save_btn.has_meta(&"save_btn_raw_key"):
				save_btn.text = tr(str(save_btn.get_meta(&"save_btn_raw_key")))


func _tint_standard_save_button(button: Button, bg: Color, border: Color, text_color: Color) -> void:
	if not is_instance_valid(button):
		return
	button.add_theme_color_override("font_color", text_color)
	var sn := StyleBoxFlat.new()
	sn.bg_color = bg
	sn.border_color = border
	sn.set_border_width_all(1)
	sn.set_corner_radius_all(8)
	sn.content_margin_left = 16.0
	sn.content_margin_right = 16.0
	sn.content_margin_top = 8.0
	sn.content_margin_bottom = 8.0
	var sh := sn.duplicate() as StyleBoxFlat
	sh.bg_color = bg.lightened(0.08)
	sh.border_color = border.lightened(0.18)
	button.add_theme_stylebox_override("normal", sn)
	button.add_theme_stylebox_override("hover", sh)
	button.add_theme_stylebox_override("focus", sh)


func _on_standard_restore_finished(result: Dictionary) -> void:
	set_process(false)
	if result.get("accepted") == true:
		_standard_load_failure = ""
		close_to_table()
		return
	_standard_load_failure = str(result.get("reason_code", "unknown"))
	if result.get("discard_staged_match") == true and get_tree().current_scene == get_parent():
		get_tree().root.set_meta("standard_load_failed", _standard_load_failure)
		get_tree().call_deferred("reload_current_scene")
		return
	open_root_menu("load_run")


func _process(_delta: float) -> void:
	if is_instance_valid(_root_lobby) and _root_lobby.is_visible_in_tree():
		var flow := _standard_save_flow()
		if is_instance_valid(flow):
			_root_lobby.show_restore_progress(flow.call("standard_restore_progress"))


func _standard_load_failure_detail() -> String:
	if _standard_load_failure.is_empty():
		return ""
	if _standard_load_failure == "standard_save_version_incompatible":
		return tr("此存档使用其他格式。原文件已保留，可以另开新局。", &"save_recovery")
	if _standard_load_failure.begins_with("standard_restore_"):
		return tr("未能还原保存时的局面。原存档已保留，可以另开新局。", &"save_recovery")
	if _standard_load_failure == "standard_save_unavailable":
		return tr("无法打开这个存档。你可以重试或另开新局。", &"save_recovery")
	return tr("未能读取完整的对局数据。原存档已保留，可以另开新局。", &"save_recovery")

func _load_run_from_menu() -> void:
	var flow := _standard_save_flow()
	if flow != null and flow.call("runtime_phase") == "idle":
		_load_request_count += 1
		var result: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "persistence.continue", {}))
		if result.get("accepted") == true and is_instance_valid(_load_run_button):
			_load_run_button.disabled = true
			_load_run_button.text = tr("正在恢复本局…")
			set_process(true)
			if is_instance_valid(_root_lobby):
				_root_lobby.show_restore_progress(flow.call("standard_restore_progress"))
			_menu_overlay().set_run_save_summary(tr("正在恢复本局…"))
		elif result.get("accepted") != true:
			_on_standard_restore_finished(result)
		return
	var coordinator := _coordinator()
	if coordinator == null:
		_load_request_count += 1
		var overlay := _menu_overlay()
		if overlay != null:
			overlay.set_run_save_summary("读取局面：当前版本暂无可读取的存档。")
		return
	_load_request_count += 1
	var result := coordinator.request_run_load("")
	if bool(result.get("ok", false)) and bool(result.get("applied", false)) and int(result.get("error_code", ERR_INVALID_DATA)) == OK:
		coordinator.record_legacy_viewer_feedback("已读取保存局面。")
		open_root_menu()
	else:
		var error_code := int(result.get("error_code", ERR_INVALID_DATA))
		var detail := str(result.get("summary", result.get("reason_code", error_string(error_code))))
		coordinator.record_legacy_viewer_feedback("局面读取失败：%s" % detail)
		_request_full_refresh()
	_refresh_run_save_state()


func _standard_slot_available(flow: Node) -> bool:
	return flow != null and flow.call("runtime_phase") == "idle" and bool(flow.call("standard_slot_exists"))


func _refresh_run_save_state() -> void:
	var overlay := _menu_overlay()
	var coordinator := _coordinator()
	if overlay == null:
		return
	var flow := _standard_save_flow()
	if flow != null:
		var has_slot := _standard_slot_available(flow)
		if is_instance_valid(_load_run_button):
			_load_run_button.visible = has_slot
			_load_run_button.disabled = not has_slot
		overlay.set_run_save_summary(_standard_load_failure_detail() if has_slot else "")
		return
	if coordinator == null:
		if _load_run_button != null:
			_load_run_button.disabled = true
			_load_run_button.visible = false
		overlay.set_run_save_summary("存档：本局暂不支持中途保存。")
		return
	var inspection := coordinator.inspect_run_save("")
	var has_save := bool(inspection.get("ok", false)) and bool(inspection.get("applied", false))
	if _load_run_button != null:
		_load_run_button.disabled = not has_save
		_load_run_button.visible = has_save
	overlay.set_run_save_summary(str(inspection.get("summary", "存档：运行时恢复服务不可用。")))


func _request_full_refresh() -> void:
	var coordinator := _coordinator()
	if coordinator != null:
		coordinator.request_table_presentation_refresh(&"full", &"application_menu_state_changed")


func close_to_embedded_new_game() -> void:
	_invalidate_initial_root_open()
	var overlay := _menu_overlay()
	if overlay != null:
		overlay.visible = false
		overlay.clear_preview()
	_resume_v075_pacing()
	var screen := _game_screen()
	if screen == null:
		return
	var start_overlay := screen.get_node_or_null("OverlayLayer/StartOverlay") as Control
	if start_overlay != null:
		start_overlay.visible = true


func _open_static_rules() -> void:
	if not _present_shell("游戏规则", "当前牌桌规则速览。", false, false, false):
		return
	var overlay := _menu_overlay()
	if overlay == null:
		return
	var host := overlay.get_preview_host()
	if host == null:
		return
	overlay.clear_preview()
	host.visible = true
	var board := RULES_BOARD_SCENE.instantiate() as Control
	if board == null or not board.has_method("set_board"):
		return
	host.add_child(board)
	var width := _available_width(overlay)
	if _v075_application_flow() != null:
		board.call("set_board", _standard_rules_snapshot(width))
	else:
		board.call("set_board", RULES_SNAPSHOT_SCRIPT.compose(width))
	_last_shell_kind = &"rules"


static func _standard_rules_snapshot(content_width: float) -> Dictionary:
	var columns := clampi(int(floor(content_width / 280.0)), 1, 2)
	return {
		"title": "标准局规则速览",
		"title_tooltip": "标准局的提交、公共进度与终局排名。",
		"tooltip": "设施行动推动全桌进度。结算时分别比较各席的设施与资产。",
		"kpi_columns": columns,
		"module_columns": columns,
		"chips": [
			{"text": "公共进度目标＝席位数 × 2", "tooltip": "标准局可选 3–8 席。三席目标为 6，四席为 8，八席为 16。"},
			{"text": "首个大轮的批次数＝席位数", "tooltip": "四席至少完成四批，八席至少完成八批。"},
		],
		"kpis": [
			{"title": "怎样进入终局？", "body": "全桌每成功结算一次设施行动，公共进度加 1。", "meta": "达到目标且完成首个大轮，维护结束并结清剩余行动后结算。", "accent": Color("#38bdf8")},
			{"title": "怎样排名", "body": "先比设施数，再比六色总资产，两项都以多者优先。", "meta": "两项都相同，按公开席位顺序决定名次。", "accent": Color("#facc15")},
		],
		"module_title": "提交阶段可以做什么",
		"modules": [
			{"title": "出一张设施牌", "body": "选一张设施手牌，在地图上选定合法目标，再确认行动。", "meta": "准备好后点击「锁定提交」。", "accent": Color("#4ade80")},
			{"title": "调整补牌颜色", "body": "在公开决策中选两种不同颜色，提议上调、下调下个周期的补牌比重。", "meta": "截止前可以改选，揭示时以最后一次有效选择为准。", "accent": Color("#c4b5fd")},
			{"title": "星球拖拽与快捷键", "body": "悬停手牌预览高亮地区，直接拖牌到星球放置；按住右键拖动旋转星球。", "meta": "快捷键：1–5 选牌 · F 切全屏 · Esc 返回或取消选择。", "accent": Color("#38bdf8")},
			{"title": "多牌规划与队列撤销", "body": "本轮可连续排多张牌，悬停右侧队列可定位星球目标，点「✕」随时撤回手牌。", "meta": "全部排完后点一次「锁定并结算」同步执行。", "accent": Color("#f5d68a")},
		],
		"footer": "行动结算后进入维护，准备好后点击「完成维护」。",
	}


func _open_static_compendium() -> void:
	if not _present_shell("资料库", "角色、卡牌、商品、区域与怪兽生态。", false, false, false):
		return
	var overlay := _menu_overlay()
	if overlay == null or not overlay.has_method("present_codex_page"):
		return
	var page := {
		"mode": "compendium",
		"view": "browser",
		"hub": COMPENDIUM_HUB_SNAPSHOT.compose(_available_width(overlay)),
		"navigation": {"back_visible": true, "back_text": "返回大厅"},
	}
	if overlay.call("present_codex_page", page):
		_last_shell_kind = &"compendium"


func _open_settings() -> void:
	if not _present_shell("设置", "调整声音、窗口、语言和可访问性。", false, false, true):
		return
	var overlay := _menu_overlay()
	if overlay == null:
		return
	overlay.clear_preview()
	var host := overlay.get_preview_host()
	if host == null:
		return
	host.visible = true
	_settings_surface = SETTINGS_SCENE.instantiate() as Control
	if _settings_surface != null:
		if _settings_surface.has_method("load_settings_snapshot"):
			var loaded := _settings_surface.call(
				"load_settings_snapshot",
				get_presentation_settings_snapshot()
			) as Dictionary
			if bool(loaded.get("accepted", false)):
				_presentation_settings_surface_load_count += 1
			else:
				_presentation_settings_rejection_count += 1
				_last_presentation_settings_reason = str(loaded.get(
					"reason_code",
					"presentation_settings_surface_load_rejected"
				))
		var callback := Callable(
			self,
			"_on_commercial_settings_changed"
		)
		if (
			_settings_surface.has_signal("settings_changed")
			and not _settings_surface.is_connected(
				"settings_changed",
				callback
			)
		):
			_settings_surface.connect("settings_changed", callback)
		host.add_child(_settings_surface)
	_last_shell_kind = &"settings"


func _on_commercial_settings_changed(snapshot: Dictionary) -> void:
	if snapshot.has("instant_test_mode"):
		_presentation_settings_rejection_count += 1
		_last_presentation_settings_reason = (
			"instant_test_mode_production_unreachable"
		)
		return
	var prior_language := str(_presentation_settings_snapshot.language)
	_presentation_settings_snapshot = _normalized_presentation_settings(
		snapshot,
		_presentation_settings_snapshot
	)
	_presentation_settings_revision += 1
	_presentation_settings_change_count += 1
	_last_presentation_settings_reason = "presentation_settings_applied"
	var language := str(_presentation_settings_snapshot.language)
	if language != prior_language:
		_apply_language(language)
	_apply_audio_bus_levels(_presentation_settings_snapshot)
	_apply_display_preferences(_presentation_settings_snapshot)
	var sig := _presentation_persistence_signature(_presentation_settings_snapshot)
	if language != _saved_language or sig != _saved_presentation_signature:
		if _save_language_preference(language) == OK:
			_saved_language = language
			_saved_presentation_signature = sig
		elif language != _saved_language and is_instance_valid(_settings_surface):
			_settings_surface.call("show_language_save_error")
	_propagate_presentation_settings_to_game_screen()
	presentation_settings_changed.emit(
		get_presentation_settings_snapshot()
	)


func _propagate_presentation_settings_to_game_screen() -> bool:
	var screen := _game_screen()
	if screen == null or not screen.has_method("apply_presentation_settings"):
		return false
	screen.call(
		"apply_presentation_settings",
		get_presentation_settings_snapshot()
	)
	return true


func _normalized_presentation_settings(
	source: Dictionary,
	fallback: Dictionary
) -> Dictionary:
	var normalized := DEFAULT_PRESENTATION_SETTINGS.duplicate(true)
	for key_variant in DEFAULT_PRESENTATION_SETTINGS.keys():
		var key := str(key_variant)
		if fallback.has(key):
			normalized[key] = fallback.get(key)
	normalized["master_volume"] = _normalized_presentation_float(
		source,
		"master_volume",
		float(normalized.get("master_volume", 1.0))
	)
	normalized["music_volume"] = _normalized_presentation_float(
		source,
		"music_volume",
		float(normalized.get("music_volume", 0.75))
	)
	normalized["sfx_volume"] = _normalized_presentation_float(
		source,
		"sfx_volume",
		float(normalized.get("sfx_volume", 0.85))
	)
	normalized["window_mode"] = _normalized_presentation_string(
		source,
		"window_mode",
		str(normalized.get("window_mode", "windowed")),
		PRESENTATION_WINDOW_MODES
	)
	normalized["resolution"] = _normalized_presentation_string(
		source,
		"resolution",
		str(normalized.get("resolution", "1600x960")),
		PRESENTATION_RESOLUTIONS
	)
	normalized["language"] = _normalized_presentation_string(
		source,
		"language",
		str(normalized.get("language", "en")),
		PRESENTATION_LANGUAGES
	)
	normalized["reduced_motion"] = _normalized_presentation_bool(
		source,
		"reduced_motion",
		bool(normalized.get("reduced_motion", false))
	)
	normalized["screen_shake"] = _normalized_presentation_bool(
		source,
		"screen_shake",
		bool(normalized.get("screen_shake", true))
	)
	var tooltip_value: Variant = source.get(
		"tooltip_delay_ms",
		source.get("tooltip_delay", normalized.get("tooltip_delay_ms", 420))
	)
	if typeof(tooltip_value) in [TYPE_INT, TYPE_FLOAT]:
		normalized["tooltip_delay_ms"] = clampi(
			int(tooltip_value),
			0,
			1200
		)
	return normalized


func _normalized_presentation_float(
	source: Dictionary,
	key: String,
	fallback: float
) -> float:
	var value: Variant = source.get(key, fallback)
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
		return fallback
	return clampf(float(value), 0.0, 1.0)


func _normalized_presentation_bool(
	source: Dictionary,
	key: String,
	fallback: bool
) -> bool:
	var value: Variant = source.get(key, fallback)
	return bool(value) if typeof(value) == TYPE_BOOL else fallback


func _normalized_presentation_string(
	source: Dictionary,
	key: String,
	fallback: String,
	allowed: Array
) -> String:
	var value: Variant = source.get(key, fallback)
	if typeof(value) != TYPE_STRING:
		return fallback
	var normalized := str(value)
	return normalized if allowed.has(normalized) else fallback


func _available_width(overlay: Node) -> float:
	if overlay != null and overlay.has_method("available_content_width"):
		return float(overlay.call("available_content_width"))
	return 640.0


func _pause_v075_pacing() -> void:
	# Changing pages within the open menu does not nest a second pause.
	if _v075_pause_depth > 0: return
	var flow := _v075_application_flow()
	if flow == null or not flow.has_method("issue_intent") or not flow.has_method("submit_intent"):
		return
	if _v075_pause_depth == 0 and flow.has_method("pacing_snapshot"):
		_v075_saved_pace_multiplier = int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", 1))
		if _v075_saved_pace_multiplier not in [0, 1]:
			_v075_saved_pace_multiplier = 1
	var intent := flow.call("issue_intent", "ui.pacing.set", {"multiplier": 0}) as Dictionary
	flow.call("submit_intent", intent)
	_v075_pause_depth += 1


func _resume_v075_pacing() -> void:
	var flow := _v075_application_flow()
	if flow == null or not flow.has_method("issue_intent") or not flow.has_method("submit_intent"):
		return
	if _v075_pause_depth > 0:
		_v075_pause_depth -= 1
	if _v075_pause_depth > 0:
		return
	var intent := flow.call("issue_intent", "ui.pacing.set", {"multiplier": _v075_saved_pace_multiplier}) as Dictionary
	flow.call("submit_intent", intent)


func _v075_application_flow() -> Node:
	if v075_application_flow_path.is_empty():
		return null
	return get_node_or_null(v075_application_flow_path)


func _has_active_table() -> bool:
	var world := _world_session_state()
	if world != null:
		return not world.players.is_empty()
	var flow := _v075_application_flow()
	if flow != null and flow.has_method("local_snapshot"):
		return bool((flow.call("local_snapshot") as Dictionary).get("match_started", false))
	return false


func _session_finished() -> bool:
	var coordinator := _coordinator()
	if coordinator != null:
		return coordinator.session_is_finished()
	var flow := _v075_application_flow()
	if flow != null and flow.has_method("runtime_phase"):
		return str(flow.call("runtime_phase")) in ["settled", "failed"]
	return true


func _root_lobby_snapshot() -> Dictionary:
	var can_continue := _has_active_table() and not _session_finished()
	var feature_save := not can_continue and _standard_slot_available(_standard_save_flow())
	var load_label := "继续已保存的对局" if feature_save else "读取局面"
	var load_detail := _standard_load_failure_detail() if feature_save else ""
	if not load_detail.is_empty():
		load_label = tr("重试读取存档", &"save_recovery")
	var can_start_new_game := true
	var flow := _v075_application_flow()
	var standard := flow != null
	var chapters := get_node_or_null(chapter_coordinator_path) if not chapter_coordinator_path.is_empty() else null
	var first_game: bool = not can_continue and is_instance_valid(chapters) and chapters.has_method("offer_first_game") and bool(chapters.call("offer_first_game"))
	var setup_detail := "设置席位、地图和种子" if standard else "先设置席位、AI、角色与起始怪兽牌"
	var commodity_tooltip := "真实商品产销、仓储与物流；全场设施行动达到本局目标后结算；胜者仍按设施、资产、座位比较，GDP不直接判胜。仅支持新局，暂不支持中途保存。"
	if standard:
		commodity_tooltip = "真实商品产销、仓储与物流。全场设施行动达到本局目标且完成首个大轮后结算。依次比较设施数、六色总资产和公开席位顺序，GDP不直接判胜。仅支持新局，暂不支持中途保存。"
	if flow != null and flow.has_method("runtime_phase"):
		can_start_new_game = str(flow.call("runtime_phase")) in ["idle", "settled", "failed"]
	return {
		"accent": Color("#f59e0b"),
		"tooltip": "" if standard else "星球赌桌大厅：保存、开局、继续和资料库入口。",
		"title": "SPACE SYNDICATE",
		"title_tooltip": "主菜单保留开新一桌、继续牌桌、资料库和游戏规则。",
		"status": "席位 3-8｜真人对 AI" if standard else "星球赌桌｜控区、GDP与公开审计",
		"status_tooltip": "真人玩家对2-7个电脑对手。" if standard else "标准终局：全场设施行动达到本局目标后结算；胜者按设施、资产、座位顺序比较。",
		"planet_mark": "◎",
		"planet_title": "星球赌桌大厅",
		"planet_hint": "选牌｜选目标｜锁定提交" if standard else "建城｜怪兽｜下注｜推理",
		"chip_rail_tooltip": "首屏只保留开桌前必须知道的桌面身份。",
		"table_line": "选择你的下一步",
		"table_tooltip": "主菜单只显示当前可用的正常游戏入口。",
		"columns": 1,
		"chips": [
			{"text": "席位 3-8｜真人对 AI", "accent": Color("#bfdbfe"), "tooltip": "真人玩家对2-7个电脑对手。"},
			{"text": "目标｜席位数 × 2", "accent": Color("#fda4af"), "tooltip": "每成功结算一次设施行动，全桌公共进度加 1。"} if standard else {"text": "开局 怪兽｜先压上桌", "accent": Color("#fda4af"), "tooltip": "新局在开局准备里选择起始怪兽。"},
			{"text": "排名｜设施优先", "accent": Color("#c084fc"), "tooltip": "设施数相同时比较六色总资产，再按公开席位顺序决定名次。"} if standard else {"text": "牌轨 匿名｜亮牌不亮人", "accent": Color("#c084fc"), "tooltip": "出牌公开，牌主隐藏。"},
		],
		"actions": [
			{"id": "tutorial_chapters", "kicker": "00｜入门",
				"label": "你的第一局" if first_game else "教学章节",
				"detail": "在星球上建造第一座工厂或市场。" if first_game else "从零建造：目标、重试和本机进度",
				"tooltip": "进入第一章，自己选择建造路线。" if first_game else "选择教学关卡" if can_start_new_game else "请先完成当前对局",
				"accent": Color("#38bdf8"), "featured": first_game, "disabled": not can_start_new_game},
			{"id": "new_run", "kicker": "01｜开桌", "label": "开始新局", "detail": setup_detail if can_start_new_game else "当前对局进行中，请先继续牌桌", "tooltip": "进入开局准备" if can_start_new_game else "完成当前对局后可开始新局", "accent": Color("#22c55e"), "featured": not first_game, "disabled": not can_start_new_game},
			{"id": "compendium", "kicker": "02｜资料", "label": "资料库", "detail": "浏览标准牌与起始牌的公开定义", "accent": Color("#f472b6")},
		],
		"utilities": [
			{"id": "continue", "label": "继续牌桌" if can_continue else "暂无牌桌", "tooltip": "回到当前星球" if can_continue else "先开新一桌。", "accent": Color("#22c55e"), "disabled": not can_continue},
			{"id": "new_run_commodity_candidate", "label": "标准局·真实商品经济（候选）", "tooltip": commodity_tooltip if can_start_new_game else "请先完成当前对局", "accent": Color("#38bdf8"), "disabled": not can_start_new_game},
			{"id": "rules", "label": "游戏规则", "accent": Color("#93c5fd")},
			{"id": "settings", "label": "设置", "accent": Color("#a78bfa")},
			{"id": "load_run", "label": load_label, "detail": load_detail, "recovery": not load_detail.is_empty(), "tooltip": load_detail if not load_detail.is_empty() else load_label, "accent": Color("#94a3b8"), "featured": feature_save},
			{"id": "credits", "label": "Credits", "accent": Color("#35d0c5")},
			{"id": "quit", "label": "退出游戏", "accent": Color("#fb7185")},
		],
	}


func _quick_nav_entries() -> Array:
	var can_start_new_game := true
	var flow := _v075_application_flow()
	if flow != null and flow.has_method("runtime_phase"):
		can_start_new_game = str(flow.call("runtime_phase")) in ["idle", "settled", "failed"]
	return [
		{"id": "setup", "label": "开局", "tooltip": "进入开局配置。" if can_start_new_game else "当前对局进行中，请先继续牌桌。", "accent": Color("#38bdf8"), "disabled": not can_start_new_game},
		{"id": "standings", "label": "局势", "tooltip": "查看局势排名。", "accent": Color("#facc15")},
		{"id": "economy", "label": "经济", "tooltip": "查看经济总览。", "accent": Color("#4ade80")},
		{"id": "intel", "label": "情报", "tooltip": "查看情报档案。", "accent": Color("#c084fc")},
		{"id": "rules", "label": "规则", "tooltip": "查看当前规则。", "accent": Color("#93c5fd")},
		{"id": "compendium", "label": "图鉴", "tooltip": "查看资料库。", "accent": Color("#f472b6")},
	]


func _quick_nav_active_key(title: String) -> String:
	match title:
		"开局准备": return "setup"
		"局势排名", "终局结算": return "standings"
		"经济总览": return "economy"
		"情报档案": return "intel"
		"游戏规则": return "rules"
		"图鉴", "角色图鉴", "怪兽生态档案", "卡牌图鉴", "商品图鉴", "区域图鉴": return "compendium"
	return ""


func _context_text(title: String, show_main_actions: bool) -> String:
	if show_main_actions and title == "太空辛迪加｜星球赌桌":
		return ""
	return "%s｜返回上级" % title


func _hint_text(title: String, show_main_actions: bool) -> String:
	if show_main_actions and title == "太空辛迪加｜星球赌桌":
		return ""
	return "只显示本页操作。"


func _menu_overlay() -> SpaceSyndicateMenuOverlay:
	return get_node_or_null(menu_overlay_path) as SpaceSyndicateMenuOverlay if not menu_overlay_path.is_empty() else null


func _coordinator() -> GameRuntimeCoordinator:
	return get_node_or_null(coordinator_path) as GameRuntimeCoordinator if not coordinator_path.is_empty() else null


func _world_session_state() -> WorldSessionState:
	return get_node_or_null(world_session_state_path) as WorldSessionState if not world_session_state_path.is_empty() else null


func _application_flow_port() -> ApplicationFlowPort:
	return get_node_or_null(application_flow_port_path) as ApplicationFlowPort if not application_flow_port_path.is_empty() else null


func _codex_navigation_owner() -> CodexNavigationRuntimeController:
	return get_node_or_null(codex_navigation_owner_path) as CodexNavigationRuntimeController if not codex_navigation_owner_path.is_empty() else null


func _game_screen() -> Node:
	# The current production V075 screen is a separate Control lineage from the
	# historical SpaceSyndicateGameScreen.  Resolve the configured composition
	# node without narrowing it to the retired class, then use guarded public
	# methods at each presentation-only call site.
	return (
		get_node_or_null(game_screen_path)
		if not game_screen_path.is_empty()
		else null
	)
