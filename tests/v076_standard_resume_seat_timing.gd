extends "res://tests/v076_standard_cross_region_trade_a2_test.gd"

const Archive := preload("res://scripts/v076/save/v076_standard_run_archive.gd")
const SAMPLE_TICK := 120

func _run() -> void:
	var seats := OS.get_environment("SS_STANDARD_COLD_CASE").to_int()
	var stage := OS.get_environment("SS_STANDARD_COLD_STAGE")
	var slot_path := ProjectSettings.globalize_path(Archive.SLOT).replace("\\", "/").to_lower()
	if not slot_path.begins_with("e:/spacesyndicatedata/profiles/std-seat-qa-") or seats not in [4, 8] or stage not in ["write", "read"]:
		printerr("Seat timing requires an isolated QA profile, 4 or 8 seats and write or read.")
		quit(1)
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
