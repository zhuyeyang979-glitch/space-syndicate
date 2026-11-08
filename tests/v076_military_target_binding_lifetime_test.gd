extends SceneTree

# Component lifecycle regression only; no authority, natural gameplay or visual acceptance.
const Screen := preload("res://scripts/ui/v075/v075_sample_game_screen.gd")

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _expect(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures.append(message)


func _run() -> void:
	# Do not attach Screen: its production _ready and gameplay runtime stay idle.
	var screen := Screen.new()
	var popup := Control.new()
	root.add_child(popup)
	popup.visible = true
	var choices := VBoxContainer.new()
	choices.size = Vector2(260.0, 120.0)
	popup.add_child(choices)
	screen.set("_region_popup", popup)
	screen.set("_region_popup_choices", choices)
	_expect(screen.get("_region_popup_choices") == choices, "fixture_binds_actual_typed_popup_choices")
	var bindings: Array[Dictionary] = []
	var dead_button := Button.new()
	var live_menu := OptionButton.new()
	bindings.append({"button": dead_button, "target_menu": live_menu, "task_options": []})
	dead_button.free()
	var live_button := Button.new()
	var dead_menu := OptionButton.new()
	bindings.append({"button": live_button, "target_menu": dead_menu, "task_options": []})
	dead_menu.free()
	var wrong_button := Node.new()
	var wrong_menu := Node.new()
	bindings.append({"button": wrong_button, "target_menu": wrong_menu, "task_options": []})
	bindings.append({"button": null, "target_menu": null, "task_options": []})
	screen.set("_military_target_choice_bindings", bindings)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(20.0, 20.0)
	_expect(not bool(screen.call("_route_military_target_choice_pointer", release)), "freed_button_freed_menu_wrong_types_and_null_do_not_route_or_cast")
	var other := Control.new()
	root.add_child(other)
	other.add_child(Control.new())
	screen.call("_clear_children", other)
	_expect(other.get_child_count() == 0 and (screen.get("_military_target_choice_bindings") as Array).size() == 4, "unrelated_container_clear_keeps_military_bindings")
	choices.add_child(Control.new())
	screen.call("_clear_children", choices)
	_expect(choices.get_child_count() == 0 and (screen.get("_military_target_choice_bindings") as Array).is_empty(), "shared_popup_clear_releases_all_old_military_bindings")
	live_menu.free()
	live_button.free()
	wrong_button.free()
	wrong_menu.free()
	# A newly built valid row still consumes its release. Empty options make
	# activation return before queueing any gameplay action or picking a target.
	var fresh_button := Button.new()
	choices.add_child(fresh_button)
	fresh_button.custom_minimum_size = Vector2(100.0, 42.0)
	var fresh_menu := OptionButton.new()
	choices.add_child(fresh_menu)
	var fresh_options: Array[Dictionary] = []
	var fresh_bindings: Array[Dictionary] = [{"button": fresh_button, "target_menu": fresh_menu, "task_options": fresh_options}]
	screen.set("_military_target_choice_bindings", fresh_bindings)
	await process_frame
	_expect(bool(screen.call("_route_military_target_choice_pointer", release)), "fresh_valid_row_still_routes_release")
	release.pressed = true
	_expect(not bool(screen.call("_route_military_target_choice_pointer", release)), "fresh_row_still_ignores_mouse_down")
	screen.call("_clear_children", choices)
	_expect((screen.get("_military_target_choice_bindings") as Array).is_empty(), "fresh_popup_rebuild_also_clears_bindings")
	screen.free()
	popup.queue_free()
	other.queue_free()
	await process_frame
	print(JSON.stringify({
		"status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks,
		"failures": _failures,
		"test_kind": "military_target_binding_component_lifetime",
		"natural_gameplay": false,
		"visual_acceptance": false,
		"performance_acceptance": false,
	}))
	quit(0 if _failures.is_empty() else 1)
