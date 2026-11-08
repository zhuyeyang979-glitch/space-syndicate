extends SceneTree
var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)
func _run() -> void:
	root.gui_embed_subwindows = true
	root.size = Vector2i(1280, 800)
	var popup := Window.new()
	root.add_child(popup)
	popup.position = Vector2i(80, 100)
	popup.size = Vector2i(500, 260)
	popup.title = "Owned input routing validation"
	var button := Button.new()
	popup.add_child(button)
	button.position = Vector2(40, 50)
	button.size = Vector2(180, 50)
	button.text = "Select"
	var seen := {"pressed": 0, "down": 0, "up": 0}
	button.pressed.connect(func(): seen["pressed"] += 1)
	button.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton:
			if event.pressed: seen["down"] += 1
			else: seen["up"] += 1)
	popup.show()
	for unused: int in range(3):
		await process_frame
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = Vector2(popup.position) + point
	popup.notify_mouse_entered()
	popup.push_input(motion, true)
	await process_frame
	var direct_hover := popup.gui_get_hovered_control() == button
	_check(not direct_hover, "old direct child motion does not establish hover")
	root.notify_mouse_entered()
	var root_motion := InputEventMouseMotion.new()
	root_motion.position = Vector2(popup.position) + point
	root_motion.global_position = root_motion.position
	root.push_input(root_motion, true)
	await process_frame
	var routed_hover := popup.gui_get_hovered_control() == button
	_check(routed_hover, "actual embedder route establishes target hover")
	var down := InputEventMouseButton.new()
	down.position = root_motion.position
	down.global_position = down.position
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	root.push_input(down, true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.position = down.position
	up.global_position = down.global_position
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	root.push_input(up, true)
	await process_frame
	_check(seen["pressed"] == 1 and seen["down"] == 1 and seen["up"] == 1, "actual GUI down/up and pressed exactly once")
	var report := {"status": "PASS" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures, "old_direct_hover": direct_hover, "root_routed_hover": routed_hover, "gui": seen, "scope": "Hidden actual embedded Window input cause only; not Main/FPS/OS focus acceptance", "os_input_injected": false, "pixel_capture": false}
	var evidence := OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT")
	var file := FileAccess.open(evidence.path_join("embedded-window-input-cause.json"), FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(report, "\t", true))
	print("V076_EMBEDDED_WINDOW_INPUT_CAUSE|status=%s|checks=%d|failures=%s" % [report["status"], checks, JSON.stringify(failures)])
	popup.queue_free()
	quit(0 if failures.is_empty() else 1)
