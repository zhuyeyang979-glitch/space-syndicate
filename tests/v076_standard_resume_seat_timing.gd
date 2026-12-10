extends "res://tests/v076_standard_cross_region_trade_a2_test.gd"

const Archive := preload("res://scripts/v076/save/v076_standard_run_archive.gd")
const SAMPLE_TICK := 120

func _run() -> void:
	var seats := OS.get_environment("SS_STANDARD_COLD_CASE").to_int()
	var stage := OS.get_environment("SS_STANDARD_COLD_STAGE")
	var slot_path := ProjectSettings.globalize_path(Archive.SLOT).replace("\\", "/").to_lower()
	if not slot_path.begins_with("e:/spacesyndicatedata/profiles/std-seat-qa-") or seats not in [4, 8] or stage not in ["write", "read", "read_ui"]:
		printerr("Seat timing requires an isolated QA profile, 4 or 8 seats and write, read or read_ui.")
		quit(1)
		return
	if stage == "read_ui":
		await _time_rendered_restore(seats)
		return
	var comp := (load(COMPOSITION_SCENE) as PackedScene).instantiate()
	root.add_child(comp)
	await process_frame
	comp.set_process(false)
	var owner := comp.get_node("V075RuntimeOwner")
	var kernel := comp.get_node("V076DeterministicKernel")
	var sample := {"stage":stage, "seats":seats, "seed":900626427}
	if stage == "write":
		_expect(not FileAccess.file_exists(Archive.SLOT), "writer starts with an empty slot")
		if _failures.is_empty():
			var opened: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "new_game.start", {
				"player_count":seats, "seed":900626427, "map_seed":900626427, "region_count":16,
				"geography_complexity":"STANDARD", "land_ocean_profile":"BALANCED"}))
			_expect(opened.get("accepted") == true, "standard game opened")
			if _failures.is_empty():
				var boundary_start := Time.get_ticks_usec()
				_advance_to_next_submission(comp, owner, kernel, 2)
				sample["lock_to_round_two_ms"] = (Time.get_ticks_usec() - boundary_start) / 1000.0
				sample["round_two_start_tick"] = kernel.call("current_tick")
				while kernel.call("current_tick") < SAMPLE_TICK:
					if kernel.call("advance_ticks", 1).get("accepted") != true:
						break
	else:
		_expect(FileAccess.file_exists(Archive.SLOT), "reader sees the writer's isolated slot")
		if _failures.is_empty():
			var load_start := Time.get_ticks_usec()
			var request: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "persistence.continue", {}))
			_expect(request.get("accepted") == true, "standard continue request accepted")
			if request.get("accepted") == true:
				var restored: Dictionary = await comp.standard_restore_finished
				sample["restore_ms"] = (Time.get_ticks_usec() - load_start) / 1000.0
				_expect(restored.get("accepted") == true, "restored standard run: " + str(restored.get("reason_code")))

	if _failures.is_empty():
		sample["tick"] = kernel.call("current_tick")
		sample["round"] = owner.get("_batch_number")
		_expect(sample.tick == SAMPLE_TICK and sample.round == 2 and owner.get("_phase") == "submission", "same round-two submission checkpoint")
		_expect(owner.get("_player_ids").size() == seats, "same seat count")
	if stage == "write" and _failures.is_empty():
		var save_start := Time.get_ticks_usec()
		var saved: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "persistence.save", {}))
		sample["save_ms"] = (Time.get_ticks_usec() - save_start) / 1000.0
		_expect(saved.get("accepted") == true and FileAccess.file_exists(Archive.SLOT), "standard save accepted")
	if _failures.is_empty():
		var file := FileAccess.open(Archive.SLOT, FileAccess.READ)
		_expect(file != null, "archive readable")
		if file != null:
			sample["slot_bytes"] = file.get_length()
			file.close()
		var input_start := Time.get_ticks_usec()
		var action: Dictionary = comp.call("submit_intent", comp.call("issue_intent", "submission.lock", {}))
		sample["lock_ms"] = (Time.get_ticks_usec() - input_start) / 1000.0
		_expect(action.get("accepted") == true, "new round-two lock accepted")
	sample["checks"] = _checks
	sample["failures"] = _failures
	print("STANDARD_RESUME_SEATS|", JSON.stringify(sample))
	comp.queue_free()
	await process_frame
	quit(0 if _failures.is_empty() else 1)

# Uses only Godot viewport input. A rendered test window is required.
func _probe_button(button: Button) -> bool:
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		return false
	var point := button.get_global_transform_with_canvas() * (button.size * 0.5)
	if not root.get_visible_rect().has_point(point):
		return false
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	var hovered := root.gui_get_hovered_control()
	return hovered == button or (is_instance_valid(hovered) and button.is_ancestor_of(hovered))

func _press_button(button: Button) -> void:
	var point := button.get_global_transform_with_canvas() * (button.size * 0.5)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event, true)

func _time_rendered_restore(seats: int) -> void:
	var sample := {"stage":"read_ui", "seats":seats, "seed":900626427, "input":"Godot viewport mouse"}
	_expect(DisplayServer.get_name() != "headless", "real renderer required for a post-draw input sample")
	_expect(FileAccess.file_exists(Archive.SLOT), "reader sees isolated round-two archive")
	if not _failures.is_empty():
		_finish_render_sample(sample)
		return
	var initial_hash := FileAccess.get_sha256(Archive.SLOT)
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	var comp := main.get_node("V075RuntimeComposition")
	var owner := comp.get_node("V075RuntimeOwner")
	var kernel := comp.get_node("V076DeterministicKernel")
	var menu := main.get_node("CommercialMenuLifecycleApplicationFlowController")
	var screen := main.get_node("V075GameScreen")
	comp.set_meta(&"measure_standard_restore_timing", true)
	var profiles_before := _snapshot_work(owner)
	var observed := {}
	comp.connect("standard_restore_finished", func(outcome: Dictionary) -> void:
		observed["restored"] = outcome.get("accepted") == true
		observed["finished_us"] = Time.get_ticks_usec()
		var profiles_after := _snapshot_work(owner)
		for key in profiles_after:
			profiles_after[key] -= profiles_before[key]
		sample["projection_work"] = profiles_after
		observed["tick"] = kernel.call("current_tick")
		observed["round"] = owner.get("_batch_number")
		observed["seats"] = owner.get("_player_ids").size()
	)
	comp.connect("receipt_ready", func(receipt: Dictionary) -> void:
		if receipt.get("intent_kind") == "submission.lock" and receipt.has("accepted") and observed.has("pressed_us"):
			observed["action_reason"] = receipt.get("reason_code", "")
			observed["accepted"] = receipt.get("accepted") == true and receipt.get("actor_id") == owner.call("local_player_id") and receipt.get("reason_code") == "submission_locked_with_full_asset_reservation"
			observed["action_us"] = Time.get_ticks_usec()
	)
	var load_button: Button
	for frame in range(90):
		await RenderingServer.frame_post_draw
		load_button = menu.get("_load_run_button") as Button
		if _probe_button(load_button):
			break
	_expect(_probe_button(load_button), "normal lobby Load button is visible, enabled and receives pointer")
	if _failures.is_empty():
		var start_draw := Engine.get_frames_drawn()
		var start_us := Time.get_ticks_usec()
		_press_button(load_button)
		var lock_button := screen.get_node("%LockButton") as Button
		var sampled_frames := 0
		var visible_percentages: Array[int] = []
		var progress_agrees := true
		var readout := load_button.get_parent().get_node_or_null("SavedMatchProgressText") as Label
		var bar := load_button.get_parent().get_node_or_null("SavedMatchProgress") as ProgressBar
		while Time.get_ticks_usec() - start_us < 180_000_000 and sampled_frames < 3600:
			await RenderingServer.frame_post_draw
			sampled_frames += 1
			if not observed.has("restored"):
				if is_instance_valid(bar) and bar.is_visible_in_tree():
					var percent := int(bar.value)
					var latest := floori(100.0 * int(kernel.call("current_tick")) / SAMPLE_TICK)
					progress_agrees = progress_agrees and percent <= latest and percent < 100 and (visible_percentages.is_empty() or percent >= visible_percentages.back())
					progress_agrees = progress_agrees and is_instance_valid(readout) and readout.is_visible_in_tree() and root.get_visible_rect().encloses(readout.get_global_rect())
					progress_agrees = progress_agrees and readout.text == tr("正在重现对局 · %d%%", &"save_recovery") % percent
					if not visible_percentages.has(percent):
						visible_percentages.append(percent)
				continue
			if not observed.restored:
				break
			if _probe_button(lock_button):
				sample["first_input_draw_delta"] = Engine.get_frames_drawn() - start_draw
				sample["sampled_post_draws"] = sampled_frames
				sample["first_input_control"] = str(lock_button.get_path())
				observed["pressed_us"] = Time.get_ticks_usec()
				_press_button(lock_button)
				break
		sample["visible_replay_percentages"] = visible_percentages
		_expect(visible_percentages.size() >= 2 and progress_agrees, "real drawn cover frames show monotone replay progress within the restored simulation tick")
		_expect((comp.call("standard_restore_progress") as Dictionary).is_empty(), "finished matches no longer expose a loading indicator")
		_expect(observed.get("restored") == true, "player lobby load finished successfully")
		_expect(observed.get("tick") == SAMPLE_TICK and observed.get("round") == 2 and observed.get("seats") == seats, "restored intended round-two seat checkpoint")
		_expect(int(sample.get("first_input_draw_delta", 0)) > 0, "lock tested at a rendered frame with unobstructed hit target")
		if observed.has("pressed_us"):
			for frame in range(120):
				if observed.has("action_us"):
					break
				await process_frame
		_expect(observed.get("accepted") == true, "viewport click reached the authoritative lock: " + str(observed.get("action_reason")))
		if observed.has("action_us"):
			sample["click_to_restore_ms"] = (int(observed.finished_us) - start_us) / 1000.0
			sample["restore_to_operable_frame_ms"] = (int(observed.pressed_us) - int(observed.finished_us)) / 1000.0
			sample["click_to_operable_frame_ms"] = (int(observed.pressed_us) - start_us) / 1000.0
			sample["accepted_action"] = observed.action_reason
			sample["input_to_receipt_ms"] = (int(observed.action_us) - int(observed.pressed_us)) / 1000.0
		var stages: Dictionary = comp.get("_standard_journal").last_restore_timing_us
		sample["restore_stages_us"] = stages.duplicate()
		_expect(stages.size() == 4 and int(stages.get("setup_us", 0)) > 0 and int(stages.get("replay_us", 0)) > 0 and int(stages.get("verify_us", 0)) > 0 and int(stages.get("publish_us", 0)) > 0, "fresh stage samples collected")
	_expect(FileAccess.get_sha256(Archive.SLOT) == initial_hash, "read and new lock preserved archive bytes")
	main.queue_free()
	await process_frame
	_finish_render_sample(sample)

func _snapshot_work(owner: Node) -> Dictionary:
	var values: Dictionary = owner.get("_combat_projection_performance")
	var work := {}
	for name: String in ["player_snapshot", "submission_asset_affordability"]:
		var row: Dictionary = values[name]
		work[name + "_calls"] = int(row.count)
		work[name + "_us"] = int(row.total_usec)
	return work

func _finish_render_sample(sample: Dictionary) -> void:
	sample["checks"] = _checks
	sample["failures"] = _failures
	print("STANDARD_RESUME_SEATS|", JSON.stringify(sample))
	quit(0 if _failures.is_empty() else 1)
