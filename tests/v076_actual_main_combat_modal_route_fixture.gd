extends SceneTree

# FIXTURE_CLASS=PRESENTATION_FIXTURE. Actual Main + production combat Window routing; no game/terminal claim.
# Fixture public cues and modal visibility are setup only; new_run uses genuine root-viewport mouse events.
const TerminalGuiRouteObserver := preload("res://tests/v076_terminal_gui_route_readonly_observer.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
const VIEWPORT_SIZE := Vector2i(1600, 960)
const FixtureConsumer := preload("res://scripts/v075/presentation/v075_combat_presentation_consumer.gd")
const FixtureIdentity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const FixtureCombatCatalog := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const TRACE_LIMIT := 128
const HIT_ROW_LIMIT := 192

class PassiveInputProbe:
	extends Node
	const ROW_LIMIT := 128
	var tag: String = ""
	var sink: Array[Dictionary] = []
	var selected_stage: Dictionary = {}
	var overflow: Dictionary = {}

	func _input(event: InputEvent) -> void:
		_observe("_input", event)

	func _unhandled_input(event: InputEvent) -> void:
		_observe("_unhandled_input", event)

	func _observe(callback: String, event: InputEvent) -> void:
		if not (event is InputEventMouse):
			return
		if sink.size() >= ROW_LIMIT:
			overflow["count"] = int(overflow.get("count", 0)) + 1
			return
		var mouse := event as InputEventMouse
		var row: Dictionary = {
			"observer": tag, "callback": callback,
			"gesture_stage": str(selected_stage.get("name", "initialization")),
			"event_class": event.get_class(), "event_device": event.device,
			"window_id": mouse.window_id,
			"event_position": {"x": mouse.position.x, "y": mouse.position.y},
			"input_handled_when_observed": get_viewport().is_input_handled(),
			"process_frame": Engine.get_process_frames(),
			"observer_does_not_handle_input": true,
		}
		if event is InputEventMouseButton:
			row["button_index"] = (event as InputEventMouseButton).button_index
			row["pressed"] = (event as InputEventMouseButton).pressed
		sink.append(row)

var _fixture_surface: Control
var _fixture_public_monsters: Array[Dictionary] = []
var _fixture_consumer: Node
var _fixture_checks: Array[Dictionary] = []
var _fixture_failures: Array[String] = []
var _fixture_finished: Dictionary = {}
var _fixture_popup_refs: Array[WeakRef] = []
var _fixture_last_id := ""
var _fixture_sequence := 0
var _application: Node
var _evidence_root: String = ""
var _input_trace: Array[Dictionary] = []
var _gui_trace: Array[Dictionary] = []
var _trace_overflow: Dictionary = {"count": 0}
var _gesture_stage: Dictionary = {"name": "initialization"}
var _connections: Array[Dictionary] = []
var _dispatch: Dictionary = {"motion": 0, "press": 0, "release": 0}
var _button_probe: Dictionary = {"gui_left_press_count": 0, "pressed_count": 0, "local_press_inside": false}
var _report: Dictionary = {
	"schema": "V076ActualMainCombatModalRoutePresentationFixtureV1",
	"scope": "actual_Main_initial_root_lobby_plus_production_combat_Window_PresentationFixture_not_natural_terminal",
	"fixture": true, "fixture_class": "PRESENTATION_FIXTURE", "terminal_condition_reproduced": false, "game_rule_commands_issued": false, "fixture_preparation": "public Consumer cues and modal Control visibility only",
	"authority_write_or_direct_start": false,
	"signal_emission_or_direct_GUI_callback": false,
	"os_mouse_keyboard_or_focus_api_used": false,
	"no_pixels_captured": false, "pixel_capture_scope": "one actual root/production-PopOut screenshot after lifecycle checks; separate fixture only, excluded from natural performance runs",
	"full_state_or_debug_snapshots_constructed": false,
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_evidence_root = OS.get_environment("V076_MENU_INPUT_DIAGNOSTIC_ROOT").replace("\\", "/").trim_suffix("/")
	if not _evidence_root.is_absolute_path() or not _evidence_root.to_lower().begins_with("e:/"):
		_fail("requires absolute E: evidence root")
		return
	if not OS.get_cmdline_user_args().has("--terminal-hidden-input=true") or DisplayServer.get_name() == "headless":
		_fail("requires explicit managed-hidden opt-in and headed renderer")
		return
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(_evidence_root)
	if directory_error not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create E: evidence directory")
		return
	var probe_size := VIEWPORT_SIZE
	if OS.get_cmdline_user_args().has("--menu-probe-size=1280x800"):
		probe_size = Vector2i(1280, 800)
	elif not OS.get_cmdline_user_args().has("--menu-probe-size=1600x960"):
		_fail("requires explicit --menu-probe-size=1600x960 or 1280x800")
		return
	root.size = probe_size
	root.content_scale_size = probe_size
	_report["viewport_size"] = _vector(probe_size)
	_add_passive_probe("observer_added_before_actual_Main")
	var packed: PackedScene = load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("official Main did not load")
		return
	_application = packed.instantiate()
	root.add_child(_application)
	current_scene = _application
	_add_passive_probe("observer_added_after_actual_Main")
	for unused in range(12):
		await process_frame
	var deadline: int = Time.get_ticks_msec() + 5000
	var lobby: Control
	var button: Button
	while Time.get_ticks_msec() < deadline:
		lobby = current_scene.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
		if is_instance_valid(lobby) and lobby.has_method("get_action_button"):
			button = lobby.call("get_action_button", "new_run") as Button
			if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and button.size.x > 0 and button.size.y > 0:
				break
		await process_frame
	if not is_instance_valid(button) or not is_instance_valid(lobby):
		_fail("actual initial root lobby/new_run unavailable")
		return
	var first_main_id: int = current_scene.get_instance_id()
	var actual_screen: Control = current_scene.get_node_or_null("V075GameScreen") as Control
	var actual_surface: Control = actual_screen.find_child("CombatSurface", true, false) as Control if is_instance_valid(actual_screen) else null
	if not is_instance_valid(actual_surface) or actual_surface.get_viewport() != root or not actual_surface.has_method("_combat_observatory_visible_control_rect"):
		_fail("actual root clipped-button geometry reader unavailable")
		return
	var fixture_target: Rect2 = actual_surface.call("_combat_observatory_visible_control_rect", button)
	_fixture_surface = actual_surface
	if not await _prepare_combat_modal_fixture(actual_surface, fixture_target.get_center()):
		_fail("production combat presentation fixture could not be prepared")
		return
	var clipped_rect: Rect2 = actual_surface.call("_combat_observatory_visible_control_rect", button)
	var center: Vector2 = clipped_rect.get_center()
	var button_size: Vector2 = button.size
	if not clipped_rect.has_area() or button.get_viewport() != root or button.get_window() != root or button.mouse_filter == Control.MOUSE_FILTER_IGNORE or not root.get_visible_rect().has_point(center) or not Rect2(Vector2.ZERO, button.size).has_point(button.get_global_transform_with_canvas().affine_inverse() * center):
		_fail("actual root-owned visible button target guard failed")
		return
	_report["target"] = {"button_path": TerminalGuiRouteObserver.safe_node_path(button), "button_instance_id": button.get_instance_id(), "lobby_getter_identity_same": lobby.call("get_action_button", "new_run") == button, "clipped_rect": _rect(clipped_rect), "center": _vector(center), "button_size": _vector(button.size)}
	_report["before_motion"] = _snapshot(center, button)
	var menu: Control = current_scene.find_child("MenuModalOverlay", true, false) as Control
	_report["menu_visible_before"] = is_instance_valid(menu) and menu.is_visible_in_tree()
	_connect_menu_gui_observers(menu)
	var button_ref: WeakRef = weakref(button)
	var press_observer: Callable = func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mouse := event as InputEventMouseButton
			if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
				_button_probe["gui_left_press_count"] = int(_button_probe["gui_left_press_count"]) + 1
				_button_probe["local_press_inside"] = Rect2(Vector2.ZERO, button_size).has_point(mouse.position)
				_button_probe["delivered_position"] = _vector(mouse.position)
				_button_probe["delivered_window_id"] = mouse.window_id
	var pressed_observer: Callable = func() -> void:
		_button_probe["pressed_count"] = int(_button_probe["pressed_count"]) + 1
	button.gui_input.connect(press_observer)
	button.pressed.connect(pressed_observer)
	_connections.append({"ref": button_ref, "signal": "gui_input", "callable": press_observer})
	_connections.append({"ref": button_ref, "signal": "pressed", "callable": pressed_observer})
	var window_id: int = root.get_window_id()
	var motion := InputEventMouseMotion.new()
	motion.window_id = window_id
	motion.position = center
	motion.global_position = center
	motion.relative = Vector2.ZERO
	motion.button_mask = 0
	_gesture_stage["name"] = "motion"
	root.push_input(motion, true)
	_dispatch["motion"] = 1
	_report["immediately_after_motion"] = _snapshot(center, button)
	await process_frame
	_report["before_press_next_frame"] = _snapshot(center, button)
	if not is_instance_valid(button) or button.is_queued_for_deletion() or not button.is_visible_in_tree() or button.disabled or not is_instance_valid(current_scene) or current_scene.get_instance_id() != first_main_id:
		_fail("actual button/Main changed before the single press")
		return
	var clipped_before_press: Rect2 = actual_surface.call("_combat_observatory_visible_control_rect", button)
	if not clipped_before_press.has_area() or not clipped_before_press.get_center().is_equal_approx(center):
		_fail("actual clipped target changed before the single press")
		return
	var press := InputEventMouseButton.new()
	press.window_id = window_id
	press.position = center
	press.global_position = center
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	_gesture_stage["name"] = "press"
	root.push_input(press, true)
	_dispatch["press"] = 1
	_report["immediately_after_press"] = _snapshot(center, button)
	await process_frame
	# Finish this exact normal gesture, even if its callback replaced Main.
	var release := InputEventMouseButton.new()
	release.window_id = window_id
	release.position = center
	release.global_position = center
	release.button_index = MOUSE_BUTTON_LEFT
	release.button_mask = 0
	release.pressed = false
	_gesture_stage["name"] = "release"
	root.push_input(release, true)
	_dispatch["release"] = 1
	_report["immediately_after_release"] = _snapshot(center, button_ref.get_ref() as Button)
	deadline = Time.get_ticks_msec() + 3000
	var normal_callback_observed: bool = false
	while Time.get_ticks_msec() < deadline:
		var setup: Dictionary = _owned_setup_observation()
		var current_menu: Control = current_scene.find_child("MenuModalOverlay", true, false) as Control if is_instance_valid(current_scene) else null
		var current_menu_hidden: bool = is_instance_valid(current_menu) and not current_menu.is_visible_in_tree()
		normal_callback_observed = int(_button_probe["gui_left_press_count"]) == 1 and int(_button_probe["pressed_count"]) == 1 and _button_probe["local_press_inside"] == true and setup.get("visible") == true and _report.get("menu_visible_before") == true and current_menu_hidden
		if normal_callback_observed:
			break
		await process_frame
	_report["after_wait"] = _snapshot(center, button_ref.get_ref() as Button)
	_report["normal_initial_menu_callback_observed"] = normal_callback_observed
	_report["actual_Main_replaced"] = is_instance_valid(current_scene) and current_scene.get_instance_id() != first_main_id
	_report["official_new_match_genesis_not_tested"] = true
	await _wait_fixture_finishes([_fixture_last_id])
	_expect_fixture(_popups_all_hidden(_fixture_surface), "actual normal new_run callback leaves combat Windows masked during owned Setup")
	_expect_fixture(int(_fixture_finished.get(_fixture_last_id, 0)) == 1, "new receipt after reset completes once while actual Setup is visible")
	await _reset_fixture_and_check("post_actual_GUI_callback_reset")
	_report["fixture_checks"] = _fixture_checks
	_report["fixture_failures"] = _fixture_failures
	_report["fixture_completion_counts"] = _fixture_finished
	_disconnect_observers()
	_finish(normal_callback_observed and _fixture_failures.is_empty())


func _capture_fixture_frame_outside_measurement() -> void:
	# Explicit, single sampled actual frame of presentation-fixture windows.
	# This is not a natural fight, live recording, or performance measurement.
	var art_rows: Array[Dictionary] = []
	var records: Dictionary = _fixture_surface.get("_combat_observatory_windows") as Dictionary
	for id_variant in records:
		var record := records.get(id_variant) as Dictionary
		var popup := record.get("popup_window", null) as Window
		var stage := record.get("attack_stage", null) as Control
		if not is_instance_valid(popup) or not popup.visible or not is_instance_valid(stage):
			continue
		var source_image := stage.get_node_or_null("%SourceImage") as TextureRect
		var target_image := stage.get_node_or_null("%TargetImage") as TextureRect
		var source_ok := is_instance_valid(source_image) and source_image.texture != null and source_image.texture.get_width() > 0 and str(source_image.get_meta("art_path", "")) != "icon.board.target"
		var target_ok := is_instance_valid(target_image) and target_image.texture != null and target_image.texture.get_width() > 0 and str(target_image.get_meta("art_path", "")) != "icon.board.target"
		art_rows.append({
			"receipt_id": str(id_variant), "window_visible": popup.visible,
			"source_monster_art_loaded": source_ok, "target_monster_art_loaded": target_ok,
			"source_art_path": str(source_image.get_meta("art_path", "")) if is_instance_valid(source_image) else "",
			"target_art_path": str(target_image.get_meta("art_path", "")) if is_instance_valid(target_image) else "",
		})
		_expect_fixture(source_ok and target_ok, "production source/target card illustration textures loaded for visible fixture attack stage")
	_report["fixture_visible_combat_art"] = art_rows
	await RenderingServer.frame_post_draw
	var read_started := Time.get_ticks_usec()
	var texture := root.get_texture()
	var raster: Image = texture.get_image() if texture != null else null
	var read_usec := Time.get_ticks_usec() - read_started
	if raster == null or raster.is_empty():
		_expect_fixture(false, "actual root screenshot has nonempty raster")
		return
	var output_path := _evidence_root + "/actual-Main-production-PopOut-PRESENTATION_FIXTURE.png"
	var save_started := Time.get_ticks_usec()
	var save_error := raster.save_png(output_path)
	var save_usec := Time.get_ticks_usec() - save_started
	_report["single_actual_raster"] = {
		"path": output_path, "image_width": raster.get_width(), "image_height": raster.get_height(),
		"save_error": save_error, "sha256": FileAccess.get_sha256(output_path) if save_error == OK else "",
		"readback_usec": read_usec, "encode_write_usec": save_usec,
		"sampled_frame_only": true, "fixture": true, "natural_battle": false,
		"outside_all_natural_performance_measurements": true,
		"display_server": DisplayServer.get_name(), "requested_render_driver": "opengl3 via guarded root runner",
	}
	_expect_fixture(save_error == OK and raster.get_width() == root.size.x and raster.get_height() == root.size.y, "one actual root/production-PopOut fixture PNG saved at requested resolution")


func _expect_fixture(ok: bool, label: String) -> void:
	_fixture_checks.append({"pass": ok, "label": label})
	if not ok:
		_fixture_failures.append(label)


func _fixture_record(receipt_id: String) -> Dictionary:
	if not is_instance_valid(_fixture_surface):
		return {}
	var windows: Dictionary = _fixture_surface.get("_combat_observatory_windows") as Dictionary
	return windows.get(receipt_id, {}) as Dictionary


func _fixture_popup(receipt_id: String) -> Window:
	return _fixture_record(receipt_id).get("popup_window", null) as Window


func _popups_all_hidden(surface: Control) -> bool:
	var records: Dictionary = surface.get("_combat_observatory_windows") as Dictionary
	for record_variant in records.values():
		var record := record_variant as Dictionary
		var popup := record.get("popup_window", null) as Window
		if is_instance_valid(popup) and popup.visible:
			return false
	return true


func _new_fixture_popup(center: Vector2) -> String:
	_fixture_sequence += 1
	var source_id := "fixture.actual.main.modal.route.%d" % _fixture_sequence
	if _fixture_public_monsters.size() != 2:
		return ""
	var public_source := _fixture_public_monsters[0]
	var public_target := _fixture_public_monsters[1]
	var raw := {
		"combat_receipt_id": source_id,
		"event_kind": "monster_basic_attack",
		"source_instance_id": str(public_source["source_instance_id"]),
		"source_public_name": str(public_source["display_name"]), "source_rank": 1,
		"monster_family_id": str(public_source["monster_family_id"]),
		"preferred_industry_color": str(public_source["preferred_industry_color"]),
		"target_kind": "monster",
		"target_monster_source_instance_id": str(public_target["source_instance_id"]),
		"damage_amount": FixtureCombatCatalog.monster_basic_attack_damage(str(public_source["monster_family_id"]), 1),
		"public_summary": "PRESENTATION_FIXTURE: revealed Blue Edge -> revealed Sand Armor; art/window routing only",
	}
	var receipt: Dictionary = FixtureIdentity.build_public(
		source_id, FixtureIdentity.source_fingerprint(source_id, raw),
		_fixture_sequence, "monster_basic_attack", 0, "v0.7.5",
		"session.actual.main.modal.route.fixture", raw
	)
	var consumed: Dictionary = _fixture_consumer.call("consume_receipt", receipt)
	if not bool(consumed.get("applied", false)):
		return ""
	var recent: Array = _fixture_consumer.call("recent_cues", 1)
	if recent.is_empty():
		return ""
	var cue: Dictionary = (recent[0] as Dictionary).duplicate(true)
	var receipt_id: String = str(cue.get("presentation_receipt_id", ""))
	var result: Dictionary = _fixture_surface.call("show_presentation_cue", cue, {
		"receipt_id": receipt_id, "privacy_class": "PUBLIC", "duration_ms": 750,
		"projection": {
			"source_anchor": {"global_rect": Rect2(20, 20, 8, 8)},
			"target_anchor": {"global_rect": Rect2(200, 20, 8, 8)},
		},
	})
	if not bool(result.get("applied", false)) or not bool(_fixture_surface.call("pop_out_combat_observatory_window", receipt_id)):
		return ""
	var popup := _fixture_popup(receipt_id)
	if not is_instance_valid(popup) or not popup.is_embedded():
		return ""
	# Fixture geometry reproduces the captured terminal target overlap. This does
	# not move an OS window and does not issue any gameplay/authoritative action.
	popup.position = Vector2i(
		clampi(int(center.x) - 38, 0, maxi(0, root.size.x - popup.size.x)),
		clampi(int(center.y) - 190, 32, maxi(32, root.size.y - popup.size.y))
	)
	_fixture_popup_refs.append(weakref(popup))
	_expect_fixture(Rect2(Vector2(popup.position), Vector2(popup.size)).has_point(center), "fixture production embedded Window content covers genuine new_run target")
	return receipt_id


func _prepare_revealed_monster_fixture_view(surface: Control) -> bool:
	# Entity identities and art facts come from the current legal catalog.
	# This is a Surface-only public presentation fixture, never a rules/genesis
	# projection, real deployment, authority mutation, or disclosure of private state.
	var rows: Array[Dictionary] = []
	var definitions: Array[Dictionary] = []
	for family_id: String in ["blue_edge_knight", "sand_armor_rover"]:
		var family: Dictionary = FixtureCombatCatalog.monster_family(family_id)
		var definition: Dictionary = FixtureCombatCatalog.monster_source_definition(family_id)
		var rank_profile: Dictionary = FixtureCombatCatalog.monster_rank_profile(family_id, 1)
		if family.is_empty() or definition.is_empty() or rank_profile.is_empty():
			return false
		var color_id := str(definition.get("preferred_industry_color", ""))
		var max_hp := int(rank_profile.get("max_hp", 0))
		if color_id.is_empty() or max_hp <= 0:
			return false
		var entity_id := "fixture.public.%s.01" % family_id
		var display_name := str(family.get("display_name", family_id))
		rows.append({
			"source_instance_id": entity_id, "source_generation": 1,
			"owner_id": "fixture.observer.distinct_owner",
			"monster_family_id": family_id, "display_name": display_name,
			"preferred_industry_color": color_id, "rank": 1,
			"hp": max_hp, "max_hp": max_hp,
			"armor": int(rank_profile.get("armor", 0)), "status": "active",
			"region_id": "fixture.public.region",
		})
		definitions.append({
			"family_id": family_id, "source_definition_id": str(definition.get("source_definition_id", "")),
			"rank": 1, "catalog_max_hp": max_hp, "catalog_armor": int(rank_profile.get("armor", 0)),
			"public_entity_id": entity_id, "public_color": color_id,
		})
	_fixture_public_monsters = rows
	surface.call("apply_projection", {
		"schema": "V075CombatProjectionV1", "phase": "batch_active",
		"viewer_id": "fixture.observer.not_owner",
		"public_monsters": rows.duplicate(true),
	}, str(rows[0]["source_instance_id"]))
	_report["declared_public_entity_fixture"] = {
		"definitions": definitions,
		"recipient": "actual Main CombatSurface presentation view only",
		"canonical_cue_route": "Consumer preserves scalar IDs; Surface enriches public facts by those IDs",
		"authoritative_game_state_changed": false, "private_facts_read_or_disclosed": false,
		"natural_combat": false,
	}
	_expect_fixture(rows.size() == 2, "two explicitly revealed public fixture entities use current legal catalog families and L1 profiles")
	return true


func _on_fixture_finished(receipt_id: String, _evidence: Dictionary) -> void:
	_fixture_finished[receipt_id] = int(_fixture_finished.get(receipt_id, 0)) + 1


func _wait_fixture_finishes(ids: Array) -> void:
	var deadline := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline:
		var all_done := true
		for id_variant in ids:
			all_done = all_done and int(_fixture_finished.get(str(id_variant), 0)) == 1
		if all_done:
			return
		await process_frame


func _reset_fixture_and_check(label: String) -> void:
	var previous_popups := _fixture_popup_refs.duplicate()
	_fixture_surface.call("reset_presentation_cues")
	for unused in range(4):
		await process_frame
	var records: Dictionary = _fixture_surface.get("_combat_observatory_windows") as Dictionary
	var tweens: Dictionary = _fixture_surface.get("_combat_observatory_tweens") as Dictionary
	var no_live_popup := true
	for ref_variant in previous_popups:
		var popup: Window = (ref_variant as WeakRef).get_ref() as Window
		no_live_popup = no_live_popup and not is_instance_valid(popup)
	_expect_fixture(records.is_empty() and tweens.is_empty() and no_live_popup, label + ": reset releases windows/Tweens without leaked restoration")
	_fixture_popup_refs.clear()


func _prepare_combat_modal_fixture(surface: Control, center: Vector2) -> bool:
	var menu := current_scene.find_child("MenuModalOverlay", true, false) as Control
	var setup := (current_scene.get_node_or_null("V075GameScreen") as Control).get_node_or_null("%StartOverlay") as Control
	if not is_instance_valid(menu) or not is_instance_valid(setup):
		return false
	if not _prepare_revealed_monster_fixture_view(surface):
		return false
	_fixture_consumer = FixtureConsumer.new()
	root.add_child(_fixture_consumer)
	surface.connect("combat_observatory_animation_finished", _on_fixture_finished)
	var ids: Array[String] = []
	for unused in range(2):
		var receipt_id := _new_fixture_popup(center)
		if receipt_id.is_empty():
			return false
		ids.append(receipt_id)
	for unused in range(2):
		await process_frame
	var first_popup := _fixture_popup(ids[0])
	var second_popup := _fixture_popup(ids[1])
	var first_record := _fixture_record(ids[0])
	var second_record := _fixture_record(ids[1])
	var first_panel: Variant = first_record.get("panel")
	var second_panel: Variant = second_record.get("panel")
	var before_tweens: Dictionary = surface.get("_combat_observatory_tweens") as Dictionary
	var first_tween: Variant = before_tweens.get(ids[0])
	var second_tween: Variant = before_tweens.get(ids[1])
	_expect_fixture(_popups_all_hidden(surface), "actual initial Menu masks production popups including deferred auto show")
	_expect_fixture(first_record.get("animation_pending", false) and second_record.get("animation_pending", false) and first_tween != null and second_tween != null, "both original attack Tweens are active under the Menu mask")
	# Explicit PRESENTATION_FIXTURE UI visibility setup, not a menu callback:
	# exercise the two actual Controls' visibility_changed binding.
	setup.hide()
	menu.hide()
	for unused in range(2):
		await process_frame
	_expect_fixture(first_popup.visible and second_popup.visible, "leaving both application modals restores originally open popup intent")
	var resumed_tweens: Dictionary = surface.get("_combat_observatory_tweens") as Dictionary
	_expect_fixture(_fixture_record(ids[0]).get("panel") == first_panel and _fixture_record(ids[1]).get("panel") == second_panel and resumed_tweens.get(ids[0]) == first_tween and resumed_tweens.get(ids[1]) == second_tween, "modal transition preserves exact panel/Tween identities")
	surface.call("close_combat_observatory_window", ids[0])
	surface.call("set_combat_observatory_window_pinned", ids[1], true)
	var saved_position: Vector2i = second_popup.position
	var saved_size: Vector2i = second_popup.size
	setup.show()
	_expect_fixture(_popups_all_hidden(surface), "actual owned Setup alone masks remaining popup")
	menu.show()
	setup.hide()
	surface.call("select_combat_observatory_window", ids[1])
	surface.call("_ensure_combat_observatory_window_visible", ids[1], false)
	var third_id := _new_fixture_popup(center)
	if third_id.is_empty():
		return false
	ids.append(third_id)
	for unused in range(2):
		await process_frame
	_expect_fixture(_popups_all_hidden(surface), "selection, deferred ensure and newly created third popup cannot resurface above the Menu")
	_expect_fixture(bool(_fixture_record(ids[0]).get("hidden", false)) and bool(_fixture_record(ids[1]).get("pinned", false)) and second_popup.position == saved_position and second_popup.size == saved_size, "Menu mask retains user close/pin state and original popup geometry")
	menu.hide()
	for unused in range(2):
		await process_frame
	_expect_fixture(not first_popup.visible and second_popup.visible and _fixture_popup(third_id).visible, "Menu exit restores open views only, leaving the user-closed view closed")
	_expect_fixture(not second_popup.unfocusable and not _fixture_popup(third_id).unfocusable, "no-focus restore restores original popup focus flags")
	await _capture_fixture_frame_outside_measurement()
	menu.show()
	await _wait_fixture_finishes(ids)
	for receipt_id in ids:
		_expect_fixture(int(_fixture_finished.get(receipt_id, 0)) == 1 and not bool(_fixture_record(receipt_id).get("animation_pending", true)), "masked original Tween completes exactly once: " + receipt_id)
	_expect_fixture(_popups_all_hidden(surface), "completed popups remain masked and cannot obstruct the impending genuine GUI gesture")
	await _reset_fixture_and_check("pre_actual_GUI_callback_reset")
	_fixture_last_id = _new_fixture_popup(center)
	if _fixture_last_id.is_empty():
		return false
	for unused in range(2):
		await process_frame
	_expect_fixture(_popups_all_hidden(surface) and not bool(_fixture_record(_fixture_last_id).get("hidden", true)) and not bool(_fixture_record(_fixture_last_id).get("pinned", true)), "fresh post-reset popup keeps fresh user intent and obeys existing Menu binding")
	return true

func _add_passive_probe(tag: String) -> void:
	var probe := PassiveInputProbe.new()
	probe.name = "MenuDiagnosticPassiveInput" + str(root.get_child_count())
	probe.tag = tag
	probe.sink = _input_trace
	probe.selected_stage = _gesture_stage
	probe.overflow = _trace_overflow
	probe.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(probe)
	probe.set_process_input(true)
	probe.set_process_unhandled_input(true)


func _connect_menu_gui_observers(menu: Control) -> void:
	if not is_instance_valid(menu):
		return
	var controls: Array[Node] = menu.find_children("*", "Control", true, false)
	controls.push_front(menu)
	var count: int = 0
	for node: Node in controls:
		if count >= HIT_ROW_LIMIT:
			break
		var control: Control = node as Control
		var callback: Callable = _observe_menu_gui.bind(weakref(control), TerminalGuiRouteObserver.safe_node_path(control))
		control.gui_input.connect(callback)
		_connections.append({"ref": weakref(control), "signal": "gui_input", "callable": callback})
		count += 1
	_report["menu_gui_observer_count"] = count
	_report["menu_gui_observer_count_limit"] = HIT_ROW_LIMIT
	_report["menu_gui_observers_truncated"] = controls.size() > HIT_ROW_LIMIT


func _observe_menu_gui(event: InputEvent, control_ref: WeakRef, original_path: String) -> void:
	if not (event is InputEventMouse):
		return
	if _gui_trace.size() >= TRACE_LIMIT:
		_trace_overflow["count"] = int(_trace_overflow.get("count", 0)) + 1
		return
	var control: Control = control_ref.get_ref() as Control
	var mouse := event as InputEventMouse
	var row: Dictionary = {"control_path": original_path, "control_valid": is_instance_valid(control), "gesture_stage": str(_gesture_stage.get("name", "")), "event_class": event.get_class(), "delivered_local_position": _vector(mouse.position), "window_id": mouse.window_id, "input_handled_when_observed": root.is_input_handled(), "process_frame": Engine.get_process_frames(), "observer_does_not_handle_input": true}
	if event is InputEventMouseButton:
		row["button_index"] = (event as InputEventMouseButton).button_index
		row["pressed"] = (event as InputEventMouseButton).pressed
	_gui_trace.append(row)


func _snapshot(center: Vector2, button: Button) -> Dictionary:
	var hovered: Control = root.gui_get_hovered_control()
	var row: Dictionary = {"process_frame": Engine.get_process_frames(), "scene_tree_paused": paused, "root_input_disabled": root.is_input_disabled(), "root_input_handled": root.is_input_handled(), "root_gui_dragging": root.gui_is_dragging(), "root_mouse_position": _vector(root.get_mouse_position()), "root_visible_rect": _rect(root.get_visible_rect()), "root_final_transform": _transform(root.get_final_transform()), "root_screen_transform": _transform(root.get_screen_transform()), "root_position": _vector(root.position), "root_visible": root.visible, "hovered_control_path": TerminalGuiRouteObserver.safe_node_path(hovered) if is_instance_valid(hovered) else "", "setup": _owned_setup_observation(), "windows": _window_observations(), "visible_controls_containing_center": _visible_hit_rows(center)}
	if root.get_window_id() >= 0:
		row["native_window_position"] = _vector(DisplayServer.window_get_position(root.get_window_id()))
	if is_instance_valid(button) and button.is_inside_tree():
		row["button"] = {"path": TerminalGuiRouteObserver.safe_node_path(button), "can_process": TerminalGuiRouteObserver.safe_can_process(button), "process_mode": button.process_mode, "visible": button.is_visible_in_tree(), "disabled": button.disabled, "mouse_filter": button.mouse_filter, "transform": _transform(button.get_global_transform_with_canvas()), "ancestors": _ancestor_observations(button)}
	return row


func _owned_setup_observation() -> Dictionary:
	if not is_instance_valid(current_scene) or not current_scene.is_inside_tree() or current_scene.scene_file_path != MAIN_SCENE:
		return {"visible": false, "actual_Main_available": false}
	var screen: Control = current_scene.get_node_or_null("V075GameScreen") as Control
	if not is_instance_valid(screen):
		return {"visible": false, "actual_Screen_available": false}
	var overlay: Control = screen.get_node_or_null("%StartOverlay") as Control
	var start: Button = screen.get_node_or_null("%StartConfiguredButton") as Button
	var owned: bool = is_instance_valid(overlay) and is_instance_valid(start) and screen.get("_start_overlay") == overlay and overlay.is_ancestor_of(start) and start.get_viewport() == root
	return {"visible": owned and overlay.is_visible_in_tree() and start.is_visible_in_tree(), "owned_Setup_identity": owned, "actual_Main_instance_id": current_scene.get_instance_id(), "overlay_instance_id": overlay.get_instance_id() if is_instance_valid(overlay) else -1, "start_button_instance_id": start.get_instance_id() if is_instance_valid(start) else -1, "start_button_disabled": start.disabled if is_instance_valid(start) else true}


func _window_observations() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var windows: Array[Node] = root.find_children("*", "Window", true, false)
	windows.push_front(root)
	for node: Node in windows:
		if result.size() >= 64:
			break
		var window: Window = node as Window
		result.append({"path": TerminalGuiRouteObserver.safe_node_path(window), "class": window.get_class(), "visible": window.visible, "exclusive": window.exclusive, "transient": window.transient, "embedded": window.is_embedded(), "window_id": window.get_window_id(), "position": _vector(window.position), "size": _vector(window.size), "can_process": TerminalGuiRouteObserver.safe_can_process(window), "input_disabled": window.is_input_disabled()})
	return result


func _visible_hit_rows(center: Vector2) -> Dictionary:
	var rows: Array[Dictionary] = []
	var total: int = 0
	if not is_instance_valid(current_scene) or not current_scene.is_inside_tree():
		return {"rows": rows, "total": total}
	for node: Node in current_scene.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if not control.is_visible_in_tree() or control.get_viewport() != root:
			continue
		var transform: Transform2D = control.get_global_transform_with_canvas()
		if absf(transform.determinant()) <= 0.000001:
			continue
		if not Rect2(Vector2.ZERO, control.size).has_point(transform.affine_inverse() * center):
			continue
		total += 1
		if rows.size() < HIT_ROW_LIMIT:
			rows.append({"path": TerminalGuiRouteObserver.safe_node_path(control), "class": control.get_class(), "mouse_filter": control.mouse_filter, "can_process": TerminalGuiRouteObserver.safe_can_process(control), "process_mode": control.process_mode, "z_index": control.z_index, "top_level": control.is_set_as_top_level(), "clip_contents": control.clip_contents, "local_center": _vector(transform.affine_inverse() * center), "size": _vector(control.size)})
	return {"rows": rows, "total": total, "limit": HIT_ROW_LIMIT, "truncated": total > HIT_ROW_LIMIT, "not_an_exact_engine_hit_test": true}


func _ancestor_observations(button: Button) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var node: Node = button
	while is_instance_valid(node) and rows.size() < 32:
		rows.append({"path": TerminalGuiRouteObserver.safe_node_path(node), "class": node.get_class(), "process_mode": node.process_mode, "can_process": TerminalGuiRouteObserver.safe_can_process(node)})
		if node == root or not node.is_inside_tree():
			break
		node = node.get_parent()
	return rows


func _disconnect_observers() -> void:
	for connection: Dictionary in _connections:
		var target: Object = (connection["ref"] as WeakRef).get_ref()
		var signal_name: StringName = StringName(str(connection["signal"]))
		var callback: Callable = connection["callable"]
		if is_instance_valid(target) and target.is_connected(signal_name, callback):
			target.disconnect(signal_name, callback)
	_connections.clear()


func _vector(value: Variant) -> Dictionary:
	return {"x": value.x, "y": value.y}


func _rect(value: Rect2) -> Dictionary:
	return {"x": value.position.x, "y": value.position.y, "width": value.size.x, "height": value.size.y}


func _transform(value: Transform2D) -> Dictionary:
	return {"x": _vector(value.x), "y": _vector(value.y), "origin": _vector(value.origin)}


func _fail(reason: String) -> void:
	_report["failure_reason"] = reason
	_disconnect_observers()
	_finish(false)


func _finish(accepted: bool) -> void:
	_report["fixture_checks"] = _fixture_checks
	_report["fixture_failures"] = _fixture_failures
	_report["fixture_completion_counts"] = _fixture_finished
	_report["gesture_dispatch"] = _dispatch
	_report["normal_button_delivery"] = _button_probe
	_report["passive_input_trace"] = _input_trace
	_report["actual_menu_gui_delivery_trace"] = _gui_trace
	_report["trace_limit"] = TRACE_LIMIT
	_report["trace_overflow_count"] = int(_trace_overflow.get("count", 0))
	_report["gesture_callback_pass"] = accepted
	_report["status"] = "PASS" if accepted else "FAIL"
	if not _evidence_root.is_empty() and DirAccess.dir_exists_absolute(_evidence_root):
		var output := FileAccess.open(_evidence_root + "/actual-main-combat-modal-route-fixture.json", FileAccess.WRITE)
		if output != null:
			output.store_string(JSON.stringify(_report, "\t") + "\n")
			output.flush()
			output.close()
	print("V076_MAIN_COMBAT_MODAL_ROUTE_FIXTURE|status=%s|scope=actual_Main_UI_PresentationFixture_only|motion=%d|press=%d|release=%d|gui_press=%d|pressed=%d|terminal_tested=false|genesis_tested=false" % ["PASS" if accepted else "FAIL", int(_dispatch["motion"]), int(_dispatch["press"]), int(_dispatch["release"]), int(_button_probe["gui_left_press_count"]), int(_button_probe["pressed_count"])])
	quit(0 if accepted else 1)
