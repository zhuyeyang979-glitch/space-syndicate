extends SceneTree

const PLANET_SCENE := preload("res://scenes/ui/PlanetMapView.tscn")
const MAP_VIEW_SCRIPT := preload("res://scripts/map_view.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(720, 720)
	root.add_child(viewport)
	var map_view := MAP_VIEW_SCRIPT.new() as Control
	_expect(map_view != null, "MapView instantiates for focus rotation")
	if map_view == null:
		root.remove_child(viewport)
		viewport.queue_free()
		_finish()
		return
	map_view.size = Vector2(720, 720)
	viewport.add_child(map_view)
	await process_frame
	map_view.call("set_map", _rotation_test_districts(), 1400.0, 950.0, 0, [Color("#0ea5e9"), Color("#f59e0b")])
	await process_frame
	var before := _snapshot(map_view)
	_expect((before.get("view_center_m", Vector2.ZERO) as Vector2).distance_to(Vector2(700.0, 475.0)) <= 1.0, "MapView starts from the planet overview center")
	map_view.call("focus_district", 1)
	var started := _snapshot(map_view)
	var target := Vector2(1200.0, 475.0)
	_expect(bool(started.get("focus_rotation_active", false)), "focus_district starts a visible planet rotation for a distant region")
	_expect(bool(started.get("focus_beacon_active", false)) and float(started.get("focus_beacon_alpha", 0.0)) > 0.5, "focus_district shows a visible target beacon while the planet rotates")
	_expect(int(started.get("focus_target_district", -1)) == 1, "focus_district records which region the planet is rotating toward")
	_expect((started.get("focus_target_center_m", Vector2.ZERO) as Vector2).distance_to(target) <= 1.0, "focus_district records the target region center")
	_expect((started.get("view_center_m", Vector2.ZERO) as Vector2).distance_to(target) > 50.0, "focus_district does not silently snap to the target on the same frame")
	var finished: Dictionary = await _observe_focus_landing(map_view, "focus_district")
	_expect(not bool(finished.get("focus_rotation_active", false)), "focus_district finishes the planet rotation")
	_expect((finished.get("view_center_m", Vector2.ZERO) as Vector2).distance_to(target) <= 1.0, "focus_district ends with the target region facing the player")
	_expect(bool(finished.get("focus_beacon_active", false)), "focus_district keeps a short target beacon after rotation so humans can see the landed region")
	map_view.call("set_map", _rotation_test_districts(), 1400.0, 950.0, 0, [Color("#0ea5e9"), Color("#f59e0b")])
	await process_frame
	var data_jump_started := _snapshot(map_view)
	_expect(bool(data_jump_started.get("focus_rotation_active", false)), "set_map selected-district jump starts a visible planet rotation")
	_expect(bool(data_jump_started.get("focus_beacon_active", false)), "set_map selected-district jump shows the target beacon")
	_expect(int(data_jump_started.get("focus_target_district", -1)) == 0, "set_map selected-district jump records the target region")
	_expect((data_jump_started.get("view_center_m", Vector2.ZERO) as Vector2).distance_to(Vector2(700.0, 475.0)) > 50.0, "set_map selected-district jump does not silently snap to the new region")
	var data_jump_finished: Dictionary = await _observe_focus_landing(map_view, "set_map")
	_expect(not bool(data_jump_finished.get("focus_rotation_active", false)), "set_map selected-district jump finishes the planet rotation")
	_expect((data_jump_finished.get("view_center_m", Vector2.ZERO) as Vector2).distance_to(Vector2(700.0, 475.0)) <= 1.0, "set_map selected-district jump ends with the new region facing the player")
	var keyboard_selected: Array[int] = []
	var keyboard_opened: Array[int] = []
	map_view.district_selected.connect(func(index: int) -> void:
		keyboard_selected.append(index)
	)
	map_view.district_double_clicked.connect(func(index: int) -> void:
		keyboard_opened.append(index)
	)
	map_view.call("set_map", _keyboard_navigation_districts(), 1400.0, 950.0, 0, [
		Color("#0ea5e9"),
		Color("#f59e0b"),
		Color("#22c55e"),
		Color("#a855f7"),
		Color("#ef4444"),
	])
	await process_frame
	map_view.call("_gui_input", _action("ui_right"))
	await process_frame
	var keyboard_started := _snapshot(map_view)
	_expect(keyboard_selected == [1], "MapView ui_right selects the projected right-side district")
	_expect(bool(keyboard_started.get("focus_rotation_active", false)), "keyboard district navigation starts a visible planet rotation")
	_expect(int(keyboard_started.get("focus_target_district", -1)) == 1, "keyboard district navigation records the target region")
	map_view.call("_gui_input", _action("ui_accept"))
	await process_frame
	_expect(keyboard_opened == [1], "MapView ui_accept opens the currently focused district rack")
	map_view.call("set_programmatic_focus_animation_enabled", false)
	map_view.call("focus_district", 0)
	var fast_focus := _snapshot(map_view)
	_expect(not bool(fast_focus.get("programmatic_focus_animation_enabled", true)), "MapView exposes a test-only way to disable programmatic focus animation")
	_expect(not bool(fast_focus.get("focus_rotation_active", false)) and (fast_focus.get("view_center_m", Vector2.ZERO) as Vector2).distance_to(Vector2(700.0, 475.0)) <= 1.0, "disabled programmatic focus snaps only for background smoke tests")
	map_view.call("set_programmatic_focus_animation_enabled", true)
	viewport.remove_child(map_view)
	map_view.queue_free()
	var planet := PLANET_SCENE.instantiate() as Control
	viewport.add_child(planet)
	planet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	_expect(planet.get_rect() == Rect2(Vector2.ZERO, Vector2(viewport.size)), "the live planet fills the camera test viewport")
	planet.call("set_map", _rotation_test_districts(), 1400.0, 950.0, 0, [Color("#0ea5e9"), Color("#f59e0b")])
	await process_frame
	_expect(planet.get_script().resource_path == "res://scripts/ui/planet_map_view.gd", "receipt camera ownership belongs to the live planet scene")
	_assert_previous_resolution_camera(planet)
	await _assert_passive_hand_projection_after_public_focus(planet)
	planet.queue_free()
	await process_frame
	root.remove_child(viewport)
	viewport.queue_free()
	_finish()


func _rotation_test_districts() -> Array:
	return [
		{
			"name": "中心港",
			"terrain": "land",
			"center": Vector2(700.0, 475.0),
			"radius_m": 70.0,
			"polygon": _rect_polygon(Vector2(700.0, 475.0)),
		},
		{
			"name": "远轨矿区",
			"terrain": "land",
			"center": Vector2(1200.0, 475.0),
			"radius_m": 70.0,
			"polygon": _rect_polygon(Vector2(1200.0, 475.0)),
		},
	]


func _keyboard_navigation_districts() -> Array:
	return [
		{
			"name": "中央赌桌港",
			"terrain": "land",
			"center": Vector2(700.0, 475.0),
			"radius_m": 70.0,
			"polygon": _rect_polygon(Vector2(700.0, 475.0)),
			"neighbors": [1, 2, 3, 4],
		},
		{
			"name": "右舷能源湾",
			"terrain": "land",
			"center": Vector2(1040.0, 475.0),
			"radius_m": 70.0,
			"polygon": _rect_polygon(Vector2(1040.0, 475.0)),
			"neighbors": [0],
		},
		{
			"name": "左舷鱼骨海",
			"terrain": "ocean",
			"center": Vector2(360.0, 475.0),
			"radius_m": 70.0,
			"polygon": _rect_polygon(Vector2(360.0, 475.0)),
			"neighbors": [0],
		},
		{
			"name": "北冠数据站",
			"terrain": "land",
			"center": Vector2(700.0, 245.0),
			"radius_m": 70.0,
			"polygon": _rect_polygon(Vector2(700.0, 245.0)),
			"neighbors": [0],
		},
		{
			"name": "南渊转运港",
			"terrain": "ocean",
			"center": Vector2(700.0, 705.0),
			"radius_m": 70.0,
			"polygon": _rect_polygon(Vector2(700.0, 705.0)),
			"neighbors": [0],
		},
	]


func _rect_polygon(center: Vector2) -> Array:
	return [
		center + Vector2(-50.0, -50.0),
		center + Vector2(50.0, -50.0),
		center + Vector2(50.0, 50.0),
		center + Vector2(-50.0, 50.0),
	]


func _action(action_name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = true
	return event


func _observe_focus_landing(map_view: Control, path: String) -> Dictionary:
	var started_us := Time.get_ticks_usec()
	var deadline_us := started_us + 8_000_000
	var native_display := DisplayServer.get_name() != "headless"
	var initial := _snapshot(map_view)
	var landing: Dictionary = {}
	var final: Dictionary = {}
	var frame := 0
	var landing_frame := -1
	var intermediate_frame := -1
	var landing_us := 0
	var last_drawn := Engine.get_frames_drawn()
	var first_drawn := last_drawn
	var intermediate_alpha := 0.0
	var monotone := true
	var previous_alpha := 1.0
	while Time.get_ticks_usec() < deadline_us:
		# SceneTree emits this immediately before the next _process. The
		# preceding process and draw have finished, so the state describes
		# that frame. An idle tick without a new native draw is not a sample.
		await process_frame
		var drawn := Engine.get_frames_drawn()
		if native_display and drawn == last_drawn:
			continue
		last_drawn = drawn
		frame += 1
		var sample := _snapshot(map_view)
		if landing.is_empty():
			if sample.get("focus_rotation_active") != false:
				continue
			landing = sample
			landing_frame = frame
			landing_us = Time.get_ticks_usec()
			previous_alpha = float(sample.get("focus_beacon_alpha", -1.0))
			continue
		var alpha := float(sample.get("focus_beacon_alpha", -1.0))
		monotone = monotone and alpha >= 0.0 and alpha <= previous_alpha + 0.00001 and sample.get("focus_rotation_active") == false
		if intermediate_frame < 0 and alpha > 0.02 and alpha < float(landing.get("focus_beacon_alpha", 0.0)) - 0.01:
			intermediate_frame = frame
			intermediate_alpha = alpha
		previous_alpha = alpha
		if sample.get("focus_beacon_active") == false and is_zero_approx(alpha):
			final = sample
			break
	var landed: bool = initial.get("focus_rotation_active") == true and landing_frame > 0
	var seen: bool = landing.get("focus_beacon_active") == true and float(landing.get("focus_beacon_alpha", 0.0)) > 0.02
	_expect(landed and seen, path + " keeps its beacon visible on the first landed frame")
	_expect(not final.is_empty() and monotone and intermediate_frame > landing_frame and frame > intermediate_frame,
		path + " naturally fades its landed beacon through visible intermediate alpha to zero")
	print("V076_FOCUS_BEACON|path=%s|display=%s|draws=%d|frames=%d|land_frame=%d|land_ms=%.2f|land_alpha=%.5f|fade_frame=%d|fade_alpha=%.5f|end_ms=%.2f|end_alpha=%.5f" % [
		path, DisplayServer.get_name(), last_drawn - first_drawn, frame, landing_frame,
		float(landing_us - started_us) / 1000.0 if landed else -1.0,
		float(landing.get("focus_beacon_alpha", -1.0)), intermediate_frame, intermediate_alpha,
		float(Time.get_ticks_usec() - started_us) / 1000.0, float(final.get("focus_beacon_alpha", -1.0))])
	return landing


func _snapshot(map_view: Node) -> Dictionary:
	var value: Variant = map_view.call("get_projection_debug_snapshot")
	return value if value is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
	else:
		_failures.append(message)
		push_error(message)


func _finish() -> void:
	if _failures.is_empty():
		print("MapView focus rotation test passed.")
	else:
		push_error("MapView focus rotation test failed:\n- " + "\n- ".join(_failures))
	quit(_failures.size())


func _assert_previous_resolution_camera(map_view: Control) -> void:
	var earlier := "batch.match.test-map.0001"
	var id := "receipt." + earlier + ".anonymous.000000.test"
	map_view.call("focus_public_resolution_district", 1, id)
	var start := _snapshot(map_view)
	_expect(start.get("focus_rotation_active") == true and start.get("focus_target_district") == 1, "public focus starts a genuine rotation before the old drawer is folded")
	map_view.call("release_public_resolution_camera", "batch.match.other.0001")
	var unrelated := _snapshot(map_view)
	_expect(unrelated.get("focus_rotation_active") == true and unrelated.get("focus_target_district") == 1, "a different batch cannot cancel the current receipt's camera")
	map_view.call("release_public_resolution_camera", earlier)
	var stopped := _snapshot(map_view)
	_expect(stopped.get("focus_rotation_active") == false and stopped.get("view_center_m") == start.get("view_center_m") and stopped.get("view_zoom") == start.get("view_zoom"), "folding the owning batch stops only its in-flight camera at the current position and zoom")
	map_view.call("focus_public_resolution_district", 1, id)
	# Another request can choose the same district. The selected index alone
	# cannot prove that the previous receipt still owns this rotation.
	map_view.call("focus_district", 1, true)
	map_view.call("release_public_resolution_camera", earlier)
	var player := _snapshot(map_view)
	_expect(player.get("focus_rotation_active") == true and player.get("focus_target_district") == 1, "an old receipt cannot cancel a newer independent focus on the very same map district")
	print("V076_PREVIOUS_BATCH_CAMERA|started=%s|wrong_batch_kept=%s|released=%s|new_focus_kept=%s" % [str(start.get("focus_rotation_active")), str(unrelated.get("focus_rotation_active")), str(stopped.get("focus_rotation_active") == false), str(player.get("focus_rotation_active"))])


func _assert_passive_hand_projection_after_public_focus(planet: Control) -> void:
	var districts := _keyboard_navigation_districts()
	var palette := [Color.WHITE, Color.GREEN, Color.BLUE, Color.RED, Color.YELLOW]
	var batch := "batch.match.test-map.0001"
	var first := "receipt." + batch + ".anonymous.000002.sample"
	var next := "receipt." + batch + ".anonymous.000003.sample"
	planet.call("set_map", districts, 1400.0, 950.0, 0, palette)
	planet.call("reset_to_planet_overview")
	planet.call("focus_public_resolution_district", 1, first)
	planet.call("focus_public_resolution_district", 1, next)
	var deadline := Time.get_ticks_usec() + 6_000_000
	while _snapshot(planet).get("focus_rotation_active") == true and Time.get_ticks_usec() < deadline:
		await process_frame
	var shown := _snapshot(planet)
	var shown_center: Vector2 = shown.get("view_center_m", Vector2.ZERO)
	var shown_selection := int(planet.get("selected_district"))
	_expect(shown_selection == 1 and shown.get("focus_rotation_active") == false and shown_center.distance_to(districts[1].center) <= 1.0,
		"an expanded public receipt visits and highlights its actual focus district")
	planet.call("release_public_resolution_camera", batch)
	var folded := _snapshot(planet)
	_expect(planet.get("selected_district") == 0 and folded.get("view_center_m") == shown_center and folded.get("view_zoom") == shown.get("view_zoom"),
		"folding consecutive old visits restores the player selection without moving the landed camera")
	# Selecting another hand card reapplies the same previously selected
	# region through the normal production map setter.
	planet.call("set_map", districts, 1400.0, 950.0, 0, palette)
	var refresh := _snapshot(planet)
	var refresh_selection := int(planet.get("selected_district"))
	var stable: bool = refresh.get("focus_rotation_active") == false
	for _i in range(4):
		await process_frame
		var sample := _snapshot(planet)
		stable = stable and sample.get("focus_rotation_active") == false and sample.get("view_center_m") == shown_center and sample.get("view_zoom") == shown.get("view_zoom")
	_expect(stable and refresh_selection == 0, "a passive hand projection cannot turn the planet back underneath the pointer")
	planet.call("set_map", districts, 1400.0, 950.0, 2, palette)
	var chosen := _snapshot(planet)
	_expect(planet.get("selected_district") == 2 and chosen.get("focus_rotation_active") == true and chosen.get("focus_target_district") == 2,
		"a genuinely new projected player target still starts its own rotation")
	planet.call("focus_public_resolution_district", 1, next)
	planet.call("reset_public_resolution_camera")
	planet.call("focus_district", 2, true)
	planet.call("release_public_resolution_camera", batch)
	var fresh := _snapshot(planet)
	_expect(planet.get("selected_district") == 2 and fresh.get("focus_rotation_active") == true and fresh.get("focus_target_district") == 2
		and planet.get("_public_resolution_camera_receipt") == "" and planet.get("_selection_before_public_camera") == -1,
		"resetting the match discards both the old receipt and its saved selection before the next camera input")
	print("V076_PUBLIC_FOCUS_SELECTION|open=%d|restored=%d|same_projection_stable=%s|new_target=%d|fresh_target=%d|center=%s" % [
		shown_selection, refresh_selection, str(stable), int(chosen.get("focus_target_district", -1)), int(fresh.get("focus_target_district", -1)), str(shown_center)])
