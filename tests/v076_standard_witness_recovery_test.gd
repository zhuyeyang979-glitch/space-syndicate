extends SceneTree
## The failure is injected into a disposable QA archive. All lobby actions use
## the actual main scene and its buttons (Godot signal-level input).
const Archive := preload("res://scripts/v076/save/v076_standard_run_archive.gd")
const Progress := preload("res://scripts/v076/chapter/v076_chapter_progress.gd")
const Chapter := preload("res://scripts/v076/chapter/v076_chapter_coordinator.gd")
const NativeRun := preload("res://scripts/v076/save/v076_native_run_file_store_candidate.gd")
const NativeSection := preload("res://scripts/v076/economy/v076_native_commodity_section_file_store.gd")
const COMPOSITION := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const MAIN := "res://scenes/main.tscn"

var failures: Array[String] = []
var checks := 0
var observed: Dictionary = {}
var published_starts := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var path := ProjectSettings.globalize_path(Archive.SLOT).replace("\\", "/").to_lower()
	if not path.begins_with("e:/spacesyndicatedata/profiles/std-witness-qa-") or FileAccess.file_exists(Archive.SLOT):
		printerr("A fresh isolated std-witness-qa- profile is required.")
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--witness-zh"):
		var config := ConfigFile.new()
		config.set_value("presentation", "language", "zh-Hans")
		if not _check(config.save("user://presentation_language.cfg") == OK, "persist the requested Chinese locale in this empty QA profile"):
			_finish()
			return
	var namespaces := [Chapter.SAVE_DIRECTORY.path_join("chapter-progress-00000000-qa.save"), NativeRun.SAVE_PATH, NativeSection.SAVE_PATH]
	var sentinels := {}
	for entry: String in namespaces:
		var directory := entry.get_base_dir()
		if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(directory)) or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) != OK:
			_check(false, "fixture requires empty isolated namespace " + directory)
			_finish()
			return
		var file := FileAccess.open(entry, FileAccess.WRITE)
		if file == null:
			_check(false, "could not stage isolated fixture " + entry)
			_finish()
			return
		if directory == Chapter.SAVE_DIRECTORY:
			file.store_var(Progress.to_save_state(Progress.create_state()), false)
		else:
			file.store_string("standard-witness namespace sentinel")
		file.close()
		sentinels[entry] = FileAccess.get_file_as_bytes(entry)

	# Only affect one semantic hash in a record produced by a real standard game.
	var writer := COMPOSITION.instantiate()
	root.add_child(writer)
	writer.set_process(false)
	var start: Dictionary = writer.call("submit_intent", writer.call("issue_intent", "new_game.start", {"player_count":4, "seed":900626427, "map_seed":900626427, "region_count":16, "geography_complexity":"STANDARD", "land_ocean_profile":"BALANCED"}))
	var save: Dictionary = writer.call("submit_intent", writer.call("issue_intent", "persistence.save", {}))
	var original := Archive.load_run()
	_check(start.get("accepted") == true and save.get("accepted") == true and original.accepted, "produced a valid four-seat standard save")
	writer.queue_free()
	await process_frame
	if not failures.is_empty():
		_finish()
		return
	var modified: Dictionary = original.record.duplicate(true)
	modified.witness.trade = (str(modified.witness.trade) + ":qa").sha256_text()
	var staged := Archive.save_run(modified)
	var verified := Archive.load_run()
	_check(staged.accepted and verified.accepted and verified.digest != original.digest and verified.record == modified, "valid checksum and envelope after changing only trade witness")
	var bad_bytes := FileAccess.get_file_as_bytes(Archive.SLOT)
	if not failures.is_empty() or change_scene_to_file(MAIN) != OK:
		_check(false, "enter production Main with staged slot")
		_finish()
		return
	var lobby := await _wait_lobby(0)
	if lobby == null:
		_check(false, "normal main lobby ready")
		_finish()
		return
	var first_scene_id := current_scene.get_instance_id()
	var old_flow := current_scene.get_node("V075RuntimeComposition")
	old_flow.connect("standard_restore_finished", func(result: Dictionary) -> void: observed = result.duplicate(true))
	old_flow.connect("receipt_ready", func(result: Dictionary) -> void:
		if result.get("intent_kind") == "new_game.start" and result.get("accepted") == true:
			published_starts += 1)
	var load_button := lobby.call("get_action_button", "load_run") as Button
	if not _check(_usable(load_button), "validly encoded slot is offered in real lobby"):
		_finish()
		return
	load_button.pressed.emit()
	lobby = await _wait_lobby(first_scene_id)
	_check(observed.get("accepted") == false and observed.get("reason_code") == "standard_restore_state_mismatch_trade" and observed.get("discard_staged_match") == true, "semantic replay rejects the specific trade witness")
	_check(published_starts == 0, "failed staged match was never published")
	if not _check(lobby != null, "failed replay opens a fresh production lobby"):
		_finish()
		return
	var flow := current_scene.get_node("V075RuntimeComposition")
	_check(flow.call("runtime_phase") == "idle" and not flow.call("local_snapshot").get("match_started", false), "replacement composition is idle")
	var retry := lobby.call("get_action_button", "load_run") as Button
	var message := tr("未能还原保存时的局面。原存档已保留，可以另开新局。", &"save_recovery")
	var detail := lobby.find_child("MainMenuCommandDetail", true, false) as Label
	_check(_usable(retry) and retry == lobby.get("primary_button") and retry.text == tr("重试读取存档", &"save_recovery") and retry.has_focus(), "retry is the playable primary action with keyboard focus")
	_check(detail != null and detail.is_visible_in_tree() and detail.text == message and retry.tooltip_text == message
		and detail.get_theme_font_size("font_size") >= 16, "the lobby explains the failed reconstruction and retained save without hovering")
	var new_action := lobby.call("get_action_button", "new_run") as Button
	if is_instance_valid(detail) and is_instance_valid(new_action):
		_check(root.get_visible_rect().encloses(detail.get_global_rect()) and not detail.get_global_rect().intersects(new_action.get_global_rect()), "the recovery explanation fits above a separate new-game action")
	var current_id := current_scene.get_instance_id()
	retry.pressed.emit()
	lobby = await _wait_lobby(current_id)
	if not _check(lobby != null and FileAccess.get_file_as_bytes(Archive.SLOT) == bad_bytes, "retry returns to a playable lobby and retains the same bytes"):
		_finish()
		return
	flow = current_scene.get_node("V075RuntimeComposition")
	_check(FileAccess.get_file_as_bytes(Archive.SLOT) == bad_bytes, "failed reload preserves the original affected slot bytes")
	var new_game := lobby.call("get_action_button", "new_run") as Button
	if _check(_usable(new_game), "new standard game available after failure"):
		new_game.pressed.emit()
		await process_frame
		var screen := current_scene.get_node("V075GameScreen")
		var configured := screen.find_child("StartConfiguredButton", true, false) as Button
		if _check(_usable(configured), "ordinary new-game setup is playable"):
			configured.pressed.emit()
			for frame in 180:
				if flow.call("runtime_phase") == "submission":
					break
				await process_frame
			_check(flow.call("runtime_phase") == "submission" and flow.call("local_snapshot").get("match_started") == true, "clean new standard game entered submission")
			var journal = flow.get("_standard_journal")
			_check(not journal.genesis.is_empty() and journal.unavailable.is_empty(), "replacement has a usable standard replay journal")
			var locked: Dictionary = flow.call("submit_intent", flow.call("issue_intent", "submission.lock", {}))
			_check(locked.get("accepted") == true, "first legal standard action accepted after failure")
	_check(FileAccess.get_file_as_bytes(Archive.SLOT) == bad_bytes, "starting and playing preserves the failed slot bytes")
	for entry: String in namespaces:
		var dir := DirAccess.open(entry.get_base_dir())
		_check(dir != null and dir.get_files() == PackedStringArray([entry.get_file()]) and dir.get_directories().is_empty() and FileAccess.get_file_as_bytes(entry) == sentinels[entry], "independent namespace preserved " + entry.get_base_dir())
	_finish()

func _wait_lobby(previous_id: int) -> Control:
	for frame in 300:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != previous_id:
			var lobby := current_scene.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
			if is_instance_valid(lobby) and lobby.is_visible_in_tree() and not lobby.is_queued_for_deletion():
				return lobby
	return null

func _usable(button: Button) -> bool:
	return is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled

func _check(value: bool, message: String) -> bool:
	checks += 1
	if not value:
		failures.append(message)
	return value

func _finish() -> void:
	print("STANDARD_WITNESS_RECOVERY|", JSON.stringify({"checks":checks, "failures":failures, "reason":observed.get("reason_code", ""), "published_starts":published_starts}))
	quit(0 if failures.is_empty() else 1)
