extends Node

const Catalog := preload("res://scripts/v076/chapter/v076_chapter_catalog.gd")
const Progress := preload("res://scripts/v076/chapter/v076_chapter_progress.gd")
const Objective := preload("res://scripts/v076/chapter/v076_chapter_objective_adapter.gd")
const MonsterObjective := preload("res://scripts/v076/chapter/v076_monster_chapter_objective.gd")
const MilitaryObjective := preload("res://scripts/v076/chapter/v076_military_chapter_objective.gd")
const IntegratedObjective := preload("res://scripts/v076/chapter/v076_integrated_chapter_objective.gd")
const CardRegistry := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const SelectionScene := preload("res://scenes/ui/v076/V076ChapterSelectionPanel.tscn")
const WarehousePracticeOverlayScene := preload("res://scenes/ui/v076/V076WarehousePracticeReadOnlyOverlay.tscn")
const ChapterGoalReadableLayout := preload("res://scenes/ui/v076/v076_chapter_goal_readable_layout.tscn")
const FIRST_BUILD_GUIDE := "选择一张免费的起始工厂牌或市场牌。在中央星球选一个可建造的区域，确认并锁定提交。"
const SAVE_DIRECTORY := "user://v076_chapter_progress"
const REOPEN_META := "v076_chapter_return_to_selector"
const FIFTH_CHAPTER_MONSTER_GUIDANCE := "在统一卡牌轨用现金购入 I 阶怪兽卡。卡先进入弃牌堆，正常洗牌抽回手后，支付该卡主色的 2 点资产部署。"

var _flow: Node
var _screen: Node
var _menu: Node
var _owner: Node
var _layer: CanvasLayer
var _selector: Control
var _hud: PanelContainer
var _goal_text: Label
var _abort: Button
var _result: PanelContainer
var _result_window: Window
var _backdrop: ColorRect
var _result_text: Label
var _result_buttons: Dictionary = {}
var _progress: Dictionary = {}
var _contract: Dictionary = {}
var _objective: RefCounted
var _active_id := ""
var _active_variant_id := ""
var _status := "idle"
var _last_batch := ""
var _save_path := ""
var _save_message := ""
var _saved_pace := 1
var _observing := false
var _progress_load_count := 0
var _resume_status := "playing"
var _objective_match_id := ""
var _objective_local_player_id := ""
var _last_acquisition_reason := ""
var _monster_observation_scheduled := false
var _last_objective_observation_reason := ""
var _fresh_chapters_pending := false
var _result_message_scroll: ScrollContainer
var _warehouse_practice_overlay: Control
var _goal_readable_layout: Control


func _ready() -> void:
	_flow = get_node("../V075RuntimeComposition")
	_screen = get_node("../V075GameScreen")
	_menu = get_node("../CommercialMenuLifecycleApplicationFlowController")
	_owner = _flow.get_node("V075RuntimeOwner")
	_menu.connect("tutorial_chapters_requested", open_chapters)
	_progress = Progress.create_state()
	_load_progress()
	_build_ui()
	_goal_readable_layout = ChapterGoalReadableLayout.instantiate()
	_goal_readable_layout.name = "ChapterGoalReadableLayout"
	_hud.add_child(_goal_readable_layout)
	_goal_readable_layout.call("bind_hud", _screen as Control, _hud, _goal_text, _abort)
	_flow.connect("projection_changed", _on_projection_changed)
	_flow.connect("receipt_ready", _on_receipt_ready)
	_flow.connect("deck_lifecycle_presentation_receipt_ready", _on_deck_lifecycle_receipt_ready)
	_flow.connect("owner_private_receipt_ready", _on_chapter_military_private_receipt_ready)
	_owner.connect("combat_presentation_receipt_ready", _on_chapter_combat_receipt_ready)
	if get_tree().root.has_meta(REOPEN_META):
		var reopen: Variant = get_tree().root.get_meta(REOPEN_META)
		get_tree().root.remove_meta(REOPEN_META)
		if reopen is Dictionary and not str(reopen.get("chapter_id", "")).is_empty():
			call_deferred("_start_chapter", str(reopen["chapter_id"]), str(reopen.get("variant_id", "")))
		elif reopen is Dictionary and not str(reopen.get("focus_chapter_id", "")).is_empty():
			call_deferred("open_chapters", str(reopen["focus_chapter_id"]), str(reopen.get("focus_variant_id", "")))
		else:
			call_deferred("open_chapters")


func offer_first_game() -> bool:
	var completed := _progress.get("completed_by_chapter", {}) as Dictionary
	return not _progress.is_empty() and not completed.has(Catalog.FIRST_CHAPTER_ID)


func selection_panel() -> Control:
	return _selector


func abort_button() -> Button:
	return _abort


func get_result_button(action: String) -> Button:
	return _result_buttons.get(action) as Button


func open_chapters(preferred_chapter_id: String = "", preferred_variant_id: String = "") -> void:
	if str(_flow.call("runtime_phase")) not in ["idle", "settled", "failed"]:
		return
	_selector.call("show_chapters", _selection_projection(), preferred_chapter_id, preferred_variant_id)


func _selection_projection() -> Dictionary:
	var rows: Array[Dictionary] = []
	for id in Catalog.chapter_ids():
		var definition := Catalog.definition(id)
		var access := Progress.chapter_access(_progress, id)
		var row := {
			"chapter_id": id, "title": str(definition.get("title", "")),
			"objective": FIRST_BUILD_GUIDE if id == Catalog.FIRST_CHAPTER_ID else str(definition.get("description", "")),
			"initial_setup_lines": _chapter_setup_lines(definition),
			"unlocked": bool(access.get("available", false)),
			"lock_reason": _chapter_lock_reason(definition),
			"completed": bool(access.get("already_completed", false)),
		}
		if id == Catalog.SECOND_CHAPTER_ID:
			row["variants"] = Catalog.variants(id)
		rows.append(row)
	return {"title": "教学章节", "subtitle": tr("选择已解锁的章节。完成进度保存在本机，可重玩已完成章节。") + (" " + tr(_save_message.strip_edges()) if not _save_message.is_empty() else ""), "chapters": rows}


func _start_chapter(id: String, variant_id: String = "") -> void:
	if _status == "starting" or not bool(Progress.chapter_access(_progress, id).get("available", false)):
		_selector.call("finish_start_request", "该章节尚未解锁。")
		return
	var phase := str(_flow.call("runtime_phase"))
	if phase in ["settled", "failed"]:
		# A completed table owns old authority. Explicit chapter selection asks
		# for a fresh Main rather than overwriting that world's state.
		get_tree().root.set_meta(REOPEN_META, {"chapter_id": id, "variant_id": variant_id})
		if get_tree().change_scene_to_file("res://scenes/main.tscn") != OK:
			get_tree().root.remove_meta(REOPEN_META)
			_selector.call("finish_start_request", "无法开始全新教学对局，请重试。")
		return
	if phase != "idle":
		_selector.call("finish_start_request", "请返回主菜单开始全新教学对局。")
		return
	_contract = Catalog.start_contract(id, variant_id)
	if not bool(Catalog.validate_start_contract(_contract).get("valid", false)):
		_selector.call("finish_start_request", "章节设置尚未就绪。")
		return
	_reset_objective_session()
	_active_id = id
	_active_variant_id = variant_id
	_status = "starting"
	if _active_variant_id == "warehouse_pressure_v1":
		_ensure_warehouse_practice_readonly_overlay()
	_selector.hide()
	_menu.call("close_to_embedded_new_game")
	# Same typed UI intent and loading/new-game transaction as the normal
	# Start button. No fixture, resource grant, hand rewrite or Core bypass.
	var parameters := (_contract["game_parameters"] as Dictionary).duplicate(true)
	parameters["chapter_start_contract"] = _contract.duplicate(true)
	_screen.call("_emit_intent", "new_game.start", parameters)


func _on_receipt_ready(receipt: Dictionary) -> void:
	if _status != "starting" or str(receipt.get("intent_kind", "")) != "new_game.start":
		return
	if bool(receipt.get("accepted", false)):
		_initialize_objective()
	else:
		_reset_objective_session()
		_contract = {}
		_status = "idle"
		var rejected_id := _active_id
		var rejected_variant_id := _active_variant_id
		_active_id = ""
		_active_variant_id = ""
		open_chapters(rejected_id, rejected_variant_id)
		_selector.call("finish_start_request", "新局未能开始，请重试；原对局未被覆盖。")


func _initialize_objective() -> void:
	if _status != "starting":
		return
	var match_id := str(_owner.get("_match_id"))
	var player_id := str(_owner.call("local_player_id"))
	if _active_id == Catalog.FIFTH_CHAPTER_ID:
		_objective = IntegratedObjective.new()
	elif _active_id == Catalog.FOURTH_CHAPTER_ID:
		_objective = MilitaryObjective.new()
	elif _active_id == Catalog.THIRD_CHAPTER_ID:
		_objective = MonsterObjective.new()
	else:
		_objective = Objective.new()
	var initialized: Dictionary = _objective.call("initialize", _contract, match_id, player_id)
	if not bool(initialized.get("accepted", false)):
		_show_result("章节目标未能开始，请重试新对局。", "failed")
		return
	_objective_match_id = match_id
	_objective_local_player_id = player_id
	_last_batch = ""
	_observing = false
	_last_acquisition_reason = ""
	_status = "playing"
	var opening_prompt := ""
	var supply_hint := ""
	if _active_id == Catalog.SECOND_CHAPTER_ID:
		opening_prompt = "从供给轨领取同一商品的生产牌和需求牌，分配到对应的工厂和市场。出售商品取得资源，再付费建造购入的设施。"
		supply_hint = "查看同款商品的生产和需求。"
		if _active_variant_id == "warehouse_pressure_v1":
			supply_hint = "先看同款商品的生产，再看需求。"
			opening_prompt = "先保留同款商品并增加生产，再安装需求，观察余货如何变化。"
	elif _active_id in [Catalog.THIRD_CHAPTER_ID, Catalog.FOURTH_CHAPTER_ID]:
		opening_prompt = str(Catalog.definition(_active_id).get("description", ""))
		supply_hint = "找不同家族的 I 阶怪兽，准备对应主色资源。" if _active_id == Catalog.THIRD_CHAPTER_ID else "找一张 I 阶军队牌，准备 2 点同色资源。"
	elif _active_id == Catalog.FIFTH_CHAPTER_ID:
		opening_prompt = "在两区分别建造设施，其中一座要与怪兽同色。购入并抽回一只 I 阶怪兽，支付 2 点同色资源，在任一合法区域部署。"
		supply_hint = "找一张与设施同色的 I 阶怪兽。"
	_screen.call("set_chapter_table", true, opening_prompt, supply_hint)
	var table := _screen.get_node_or_null("PlanetFirstLayout")
	if is_instance_valid(table) and table.has_method("open_player_table"):
		table.call("open_player_table")
	_refresh_goal_text()
	(_result_buttons["continue"] as Button).text = "继续练习" if _active_id in [Catalog.THIRD_CHAPTER_ID, Catalog.FOURTH_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID] else "继续本局"
	_hud.show()


func _on_projection_changed(snapshot: Dictionary) -> void:
	if _status != "playing" or _observing or not _objective_context_is_current():
		return
	var phase := str(snapshot.get("phase", ""))
	if phase == "maintenance" and str(_owner.call("phase")) == "maintenance":
		var batch: Dictionary = _owner.get("_facility_state")
		var id := str(batch.get("batch_id", ""))
		if str(batch.get("status", "")) == "resolved" and id != _last_batch:
			_last_batch = id
			_observe_completed_batch(batch)
	elif phase in ["settled", "failed"]:
		_show_result("本局已结束，本章目标尚未完成。可以重新开始本章，按章节目标选择卡牌与建造操作。", "failed")


func _observe_completed_batch(batch: Dictionary) -> void:
	# This independent practice has no chapter completion or progress reward.
	if _active_variant_id == "warehouse_pressure_v1":
		return
	# Military missions settle on their own native private boundary.
	if _active_id == Catalog.FOURTH_CHAPTER_ID:
		return
	_observing = true
	var observed: Dictionary
	if _active_id in [Catalog.THIRD_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID]:
		var combat := _owner.get("_combat_owner") as Node
		if combat == null or not combat.has_method("capture_checkpoint"):
			_observing = false
			return
		# The detached authority checkpoint stays in this local observer call.
		# MonsterObjective retains only this player's bounded goal witnesses.
		var checkpoint: Dictionary = combat.call("capture_checkpoint", "chapter.goal." + str(batch.get("batch_id", "")))
		var assets: Dictionary = _owner.get("_asset_state")
		observed = _objective.call("observe_committed_batch", batch, checkpoint, assets)
	else:
		observed = _objective.call("observe_committed_batch", batch)
	_observing = false
	_last_objective_observation_reason = str(observed.get("reason_code", ""))
	if bool(observed.get("newly_completed", false)):
		var recorded := Progress.record_completion(_progress, observed.get("completion", {}) as Dictionary)
		if bool(recorded.get("accepted", false)):
			_progress = recorded["state"] as Dictionary
			var persisted := _persist_progress()
			_refresh_goal_text()
			_show_result(_chapter_completion_message(persisted, batch), "completed")
		return
	_refresh_goal_text()


func _on_chapter_combat_receipt_ready(_receipt: Dictionary) -> void:
	# Kernel may commit a native deployment after public resolution first enters
	# maintenance. Retry only on real combat receipt events, never every frame.
	if _active_id not in [Catalog.THIRD_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID] or _status != "playing" or _monster_observation_scheduled:
		return
	_monster_observation_scheduled = true
	call_deferred("_observe_monster_after_committed_receipt")


func _observe_monster_after_committed_receipt() -> void:
	_monster_observation_scheduled = false
	if _status != "playing" or _observing or not _objective_context_is_current() or str(_owner.call("phase")) != "maintenance":
		return
	var batch: Dictionary = _owner.get("_facility_state")
	if str(batch.get("status", "")) == "resolved":
		_observe_completed_batch(batch)

func _on_chapter_military_private_receipt_ready(receipt: Dictionary) -> void:
	# The bridge fills ack.owner_player_id for multiple seats. An ack wakes this
	# observer only; the current InputOwner's completed native witness identifies
	# the actual actor and proves real payment/damage/withdrawal.
	if _active_id != Catalog.FOURTH_CHAPTER_ID or _status != "playing" or not _objective_context_is_current():
		return
	if str(receipt.get("schema", "")) != "V076OwnerPrivateMilitaryApplicationReceiptV1" or receipt.get("accepted") != true:
		return
	var id := str(receipt.get("receipt_id", ""))
	if not id.is_empty():
		call_deferred("_observe_chapter_military_after_completed_receipt", id, _objective_match_id, _objective_local_player_id)


func _observe_chapter_military_after_completed_receipt(submission_id: String, match_id: String, player_id: String) -> void:
	if _active_id != Catalog.FOURTH_CHAPTER_ID or _status != "playing" or _observing \
		or not _objective_context_is_current() or _objective_match_id != match_id or _objective_local_player_id != player_id:
		return
	var witness := _flow.call("chapter_completed_local_military_witness", submission_id) as Dictionary
	# Intake/dispatch acknowledgements do not yet have a completed witness.
	if witness.is_empty():
		return
	_observing = true
	var observed := _objective.call("observe_completed_private_action", witness) as Dictionary
	_observing = false
	_last_objective_observation_reason = str(observed.get("reason_code", ""))
	if bool(observed.get("newly_completed", false)):
		var recorded := Progress.record_completion(_progress, observed.get("completion", {}) as Dictionary)
		if bool(recorded.get("accepted", false)):
			_progress = recorded["state"] as Dictionary
			var persisted := _persist_progress()
			_refresh_goal_text()
			_show_result(_chapter_completion_message(persisted), "completed")
		return
	_refresh_goal_text()


func _observe_chapter_military_draw(receipt: Dictionary) -> void:
	# Fourth and fifth share the own-player native DBG read, not goal semantics.
	if _active_id not in [Catalog.FOURTH_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID] or _status != "playing" or not _objective_context_is_current() \
		or receipt.get("accepted") != true or str(receipt.get("event_kind", "")) != "CARD_DRAW" \
		or receipt.get("current_player_authorized") != true or str(receipt.get("owner_player_id", "")) != _objective_local_player_id:
		return
	var source_id := str(receipt.get("source_authority_receipt_id", ""))
	var native := _owner.call("v076_chapter_local_dbg_receipt", source_id) as Dictionary
	var observed := _objective.call("observe_card_draw", receipt, native) as Dictionary
	_last_objective_observation_reason = str(observed.get("reason_code", ""))
	if bool(observed.get("accepted", false)):
		_refresh_goal_text()

func _show_result(message: String, status: String) -> void:
	_saved_pace = int((_flow.call("pacing_snapshot") as Dictionary).get("multiplier", 1))
	_flow.call("submit_intent", _flow.call("issue_intent", "ui.pacing.set", {"multiplier": 0}))
	_status = status
	if _result_buttons.has("continue"):
		(_result_buttons["continue"] as Button).text = "继续练习" if (status == "exit_confirmation" or _active_id in [Catalog.THIRD_CHAPTER_ID, Catalog.FOURTH_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID]) else "继续本局"
	_result_text.text = message
	_result_message_scroll.scroll_vertical = 0
	_apply_result_visual_state(status)
	_ensure_result_window()
	_result_window.title = tr("章节反馈")
	_backdrop.show()
	_result.show()
	# Windows render above CanvasLayer: keep every live combat window intact.
	_result_window.popup_centered_clamped(Vector2i(640, 420), 0.85)
	_result_window.grab_focus()
	(_result_buttons["retry"] as Button).grab_focus()


func _ask_exit() -> void:
	if _status not in ["playing", "completed_continuing"]:
		return
	_resume_status = _status
	_show_result("结束本次练习？已完成的章节进度保留；当前尚未完成的对局会结束。\n选择继续练习可以回到原对局。", "exit_confirmation")


func _continue() -> void:
	if is_instance_valid(_result_window):
		_result_window.hide()
	_result.hide()
	_backdrop.hide()
	if _status == "exit_confirmation":
		_status = _resume_status
	else:
		_status = "completed_continuing"
	_flow.call("submit_intent", _flow.call("issue_intent", "ui.pacing.set", {"multiplier": _saved_pace}))


func _fresh_chapters() -> void:
	# Explicit lesson-only exit/retry. Never resets a free game from this node.
	if _active_id.is_empty() or _fresh_chapters_pending or not is_inside_tree() or is_queued_for_deletion():
		return
	_fresh_chapters_pending = true
	# The Button lives in an embedded Window. Finish its current input dispatch
	# before replacing Main, so the viewport is still in-tree for event cleanup.
	call_deferred("_perform_fresh_chapters")


func _perform_fresh_chapters() -> void:
	if not _fresh_chapters_pending or not is_inside_tree() or is_queued_for_deletion() or _active_id.is_empty():
		_fresh_chapters_pending = false
		return
	get_tree().root.set_meta(REOPEN_META, {"focus_chapter_id": _active_id, "focus_variant_id": _active_variant_id})
	var error := get_tree().change_scene_to_file("res://scenes/main.tscn")
	if error != OK:
		_fresh_chapters_pending = false
		get_tree().root.remove_meta(REOPEN_META)
		_result_text.text = "无法返回章节选择，请继续当前对局。"


func _close_selector() -> void:
	_selector.hide()
	_menu.call("open_root_menu", "tutorial_chapters")


func _chapter_save_directory_allowed(absolute: String, release_override: bool = false) -> bool:
	if release_override or OS.has_feature("space_syndicate_release"):
		return not absolute.strip_edges().is_empty()
	return absolute.replace("\\", "/").to_lower().begins_with("e:/spacesyndicatedata/profiles/")


func _load_progress() -> void:
	var absolute := ProjectSettings.globalize_path(SAVE_DIRECTORY)
	if not _chapter_save_directory_allowed(absolute):
		_save_message = " 当前开发模式未启用本地进度保存。"
		return
	var directory := DirAccess.open(SAVE_DIRECTORY)
	if directory == null:
		return
	var files: Array[String] = []
	for file in directory.get_files():
		if file.begins_with("chapter-progress-") and file.ends_with(".save"):
			files.append(file)
	files.sort()
	if files.is_empty():
		return
	_save_path = SAVE_DIRECTORY.path_join(files.back())
	var file := FileAccess.open(_save_path, FileAccess.READ)
	if file == null or file.get_length() > 1024 * 1024:
		_save_message = " 保存记录不可读，原文件已保留。"
		return
	var restored := Progress.restore_save_state(file.get_var(false))
	if bool(restored.get("restored", false)):
		_progress = restored["state"] as Dictionary
		_progress_load_count += 1
	else:
		_save_message = " 保存记录未通过校验，原文件已保留。"


func _persist_progress() -> bool:
	var absolute := ProjectSettings.globalize_path(SAVE_DIRECTORY)
	if not _chapter_save_directory_allowed(absolute):
		_save_message = "当前开发模式未启用本地进度目录。"
		return false
	if DirAccess.make_dir_recursive_absolute(absolute) not in [OK, ERR_ALREADY_EXISTS]:
		_save_message = "无法创建进度目录。"
		return false
	# Append a new version; corrupt/old records are never removed or replaced.
	var path := SAVE_DIRECTORY.path_join("chapter-progress-%08d-%d-%d.save" % [int(_progress.get("revision", 0)), int(Time.get_unix_time_from_system() * 1000000), Time.get_ticks_usec()])
	if FileAccess.file_exists(path):
		_save_message = "保存文件名冲突，原记录已保留。"
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_save_message = "无法写入进度记录。"
		return false
	file.store_var(Progress.to_save_state(_progress), false)
	file.flush()
	var error := file.get_error()
	file.close()
	var check := FileAccess.open(path, FileAccess.READ)
	if error != OK or check == null:
		_save_message = "保存写入未完成。"
		return false
	var restored := Progress.restore_save_state(check.get_var(false))
	if not bool(restored.get("restored", false)) or restored.get("state", {}) != _progress:
		_save_message = "保存回读未通过校验。"
		return false
	_save_path = path
	_save_message = ""
	return true


func warehouse_practice_readonly_context() -> Dictionary:
	# Public chapter presentation IDs/status only; no progress or authority query.
	return {"chapter_id": _active_id, "variant_id": _active_variant_id, "status": _status}


func _ensure_warehouse_practice_readonly_overlay() -> void:
	if is_instance_valid(_warehouse_practice_overlay):
		return
	_warehouse_practice_overlay = WarehousePracticeOverlayScene.instantiate() as Control
	_warehouse_practice_overlay.name = "WarehousePracticeReadOnlyOverlay"
	var goal_parent := _goal_text.get_parent()
	goal_parent.add_child(_warehouse_practice_overlay)
	goal_parent.move_child(_warehouse_practice_overlay, 0)
	_goal_text.hide()
	_warehouse_practice_overlay.call("configure", _flow, self)

func debug_snapshot() -> Dictionary:
	return {"active_chapter_id": _active_id, "active_variant_id": _active_variant_id, "status": _status, "progress": _progress.duplicate(true), "save_path": ProjectSettings.globalize_path(_save_path) if not _save_path.is_empty() else "", "save_message": _save_message, "progress_load_count": _progress_load_count, "last_objective_observation_reason": _last_objective_observation_reason, "objective": _objective.call("snapshot") if _objective != null else {}, "selector": _selector.call("public_view_snapshot"), "writes_gameplay_authority": false}


func _ensure_result_window() -> void:
	if is_instance_valid(_result_window):
		return
	# Result dialogs share the game's viewport even when no combat has popped
	# out yet. Keep this lesson-only: free games do not create or force a modal.
	get_viewport().gui_embed_subwindows = true
	_result_window = Window.new()
	_result_window.name = "ChapterResultWindow"
	_result_window.visible = false
	_result_window.transient = true
	_result_window.exclusive = true
	_result_window.unresizable = true
	# Autowrap labels must not determine an unbounded modal Window height.
	_result_window.wrap_controls = false
	_result_window.min_size = Vector2i(640, 420)
	_result_window.size = Vector2i(640, 420)
	_result_window.close_requested.connect(_continue)
	add_child(_result_window)
	_result.reparent(_result_window, false)
	_result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "ChapterLayer"
	_layer.layer = 120
	add_child(_layer)
	_selector = SelectionScene.instantiate()
	_selector.name = "ChapterSelectionPanel"
	_layer.add_child(_selector)
	_selector.connect("chapter_start_requested", _start_chapter)
	_selector.connect("chapter_variant_start_requested", _start_chapter)
	_selector.connect("close_requested", _close_selector)
	_hud = PanelContainer.new()
	_hud.name = "ChapterGoal"
	_hud.position = Vector2(170, 278)
	_hud.size = Vector2(300, 208)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var goal_style := StyleBoxFlat.new()
	goal_style.bg_color = Color(0.025, 0.045, 0.07, 0.98)
	goal_style.content_margin_left = 12
	goal_style.content_margin_right = 12
	goal_style.content_margin_top = 12
	goal_style.content_margin_bottom = 12
	goal_style.set_corner_radius_all(6)
	_hud.add_theme_stylebox_override("panel", goal_style)
	_layer.add_child(_hud)
	var goal_row := VBoxContainer.new()
	goal_row.add_theme_constant_override("separation", 8)
	goal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(goal_row)
	_goal_text = Label.new()
	_goal_text.custom_minimum_size.x = 276
	_goal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_text.add_theme_font_size_override("font_size", 16)
	_goal_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_row.add_child(_goal_text)
	_abort = Button.new()
	_abort.text = "结束练习"
	_abort.custom_minimum_size = Vector2(96, 36)
	_abort.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_chapter_button(_abort, Color("#94a3b8"), 6)
	_abort.pressed.connect(_ask_exit)
	goal_row.add_child(_abort)
	_hud.hide()
	var backdrop := ColorRect.new()
	_backdrop = backdrop
	backdrop.name = "ChapterResultBackdrop"
	backdrop.color = Color(0.015, 0.025, 0.05, 0.90)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(backdrop)

	_result = PanelContainer.new()
	_result.name = "ChapterResult"
	_result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result.custom_minimum_size = Vector2(640, 420)
	_result.add_theme_stylebox_override("panel", _build_result_panel_style(Color("#c4a258")))
	backdrop.add_child(_result)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_result.add_child(column)
	_result_message_scroll = ScrollContainer.new()
	_result_message_scroll.name = "ResultMessageScroll"
	_result_message_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_result_message_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_message_scroll.focus_mode = Control.FOCUS_ALL
	column.add_child(_result_message_scroll)
	_result_text = Label.new()
	_result_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_result_text.add_theme_font_size_override("font_size", 16)
	_result_text.add_theme_constant_override("line_spacing", 5)
	_result_text.add_theme_color_override("font_color", Color("#edf4fc"))
	_result_message_scroll.add_child(_result_text)
	for action in ["retry", "chapters", "continue"]:
		var button := Button.new()
		button.text = {"retry": "重新挑战（返回章节选择）", "chapters": "返回章节选择", "continue": "继续本局"}[action]
		button.custom_minimum_size.y = 42
		button.add_theme_font_size_override("font_size", 15)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_chapter_button(button, Color("#38bdf8") if action == "continue" else Color("#526880"), 8, action == "continue")
		column.add_child(button)
		_result_buttons[action] = button
		button.pressed.connect(_continue if action == "continue" else _fresh_chapters)
	_result.hide()
	backdrop.hide()
	# Embedded combat Windows draw above CanvasLayer feedback. Register the
	# existing result backdrop with the same menu/setup visibility mask; closing
	# the result restores each retained window without changing pin or geometry.
	var combat_surface := _screen.get("_combat_surface") as Control
	if is_instance_valid(combat_surface) and combat_surface.has_method("register_application_modal"):
		combat_surface.call("register_application_modal", backdrop)


func _reset_objective_session() -> void:
	_screen.call("set_chapter_table", false)
	# Chapter-local observation only. This never resets RuntimeOwner authority,
	# DBG zones, Track receipts, assets, world time, or the free-game lifecycle.
	if is_instance_valid(_warehouse_practice_overlay):
		_warehouse_practice_overlay.queue_free()
	_warehouse_practice_overlay = null
	if is_instance_valid(_goal_text):
		_goal_text.show()
	_objective = null
	_objective_match_id = ""
	_objective_local_player_id = ""
	_last_batch = ""
	_observing = false
	_last_acquisition_reason = ""
	_monster_observation_scheduled = false
	_last_objective_observation_reason = ""


func _objective_context_is_current() -> bool:
	return not _active_id.is_empty() and _objective != null \
		and not _objective_match_id.is_empty() and not _objective_local_player_id.is_empty() \
		and str(_contract.get("chapter_id", "")) == _active_id \
		and str(_owner.get("_match_id")) == _objective_match_id \
		and str(_owner.call("local_player_id")) == _objective_local_player_id


func _requires_paid_acquisition() -> bool:
	return _active_id == Catalog.THIRD_CHAPTER_ID or str((_contract.get("objective_spec", {}) as Dictionary).get("required_acquisition_route", "")) == "committed_track_purchase_to_personal_discard"


func _on_deck_lifecycle_receipt_ready(receipt: Dictionary) -> void:
	_observe_chapter_military_draw(receipt)
	# Normal/free games return before any private authority read. Only the
	# active chapter's current player's immutable acquire receipt is observed.
	if _status != "playing" or not _requires_paid_acquisition() or not _objective_context_is_current():
		return
	if not bool(receipt.get("accepted", false)) \
		or str(receipt.get("event_kind", "")) != "CARD_ACQUIRE" \
		or str(receipt.get("receipt_scope", "")) != "owner_private" \
		or str(receipt.get("privacy_class", "")) != "CURRENT_PLAYER" \
		or not bool(receipt.get("current_player_authorized", false)) \
		or str(receipt.get("owner_player_id", "")) != _objective_local_player_id \
		or str(receipt.get("source_zone", "")) != "track" \
		or str(receipt.get("target_zone", "")) != "discard" \
		or not str(receipt.get("batch_id", "")).begins_with("batch.%s." % _objective_match_id):
		return
	var definition := CardRegistry.definition(str(receipt.get("card_definition_id", "")))
	if str(definition.get("origin_class", "")) != "standard" or int(definition.get("level", -1)) != 1:
		return
	var card_type := str(definition.get("card_type", ""))
	if _active_id in [Catalog.THIRD_CHAPTER_ID, Catalog.FIFTH_CHAPTER_ID]:
		if not card_type.begins_with("monster."):
			return
	elif _active_id == Catalog.FOURTH_CHAPTER_ID:
		if not card_type.begins_with("military."):
			return
	elif card_type not in ["factory", "market", "warehouse"]:
		return
	if not _objective.has_method("observe_track_acquisition"):
		_last_acquisition_reason = "chapter_acquisition_adapter_missing"
		return
	var track := _owner.get("_track_core") as RefCounted
	var port := _owner.get("_track_port") as RefCounted
	if track == null or port == null \
		or not track.has_method("authoritative_receipt_v1") \
		or not port.has_method("capture_receipt_journal_v1"):
		_last_acquisition_reason = "chapter_acquisition_source_unavailable"
		return
	var request_id := str(receipt.get("source_authority_receipt_id", ""))
	if request_id.is_empty():
		_last_acquisition_reason = "chapter_acquisition_source_identity_missing"
		return
	# Port finalization is complete before Owner emits CARD_ACQUIRE. These are
	# existing read-only getters, not supplied receipts, commands, or snapshots.
	var track_variant: Variant = track.call("authoritative_receipt_v1", request_id)
	var journal_variant: Variant = port.call("capture_receipt_journal_v1")
	if not track_variant is Dictionary or not journal_variant is Dictionary:
		_last_acquisition_reason = "chapter_acquisition_source_not_dictionary"
		return
	var observed: Dictionary = _objective.call("observe_track_acquisition", receipt, track_variant as Dictionary, journal_variant as Dictionary)
	_last_acquisition_reason = str(observed.get("reason_code", ""))
	# The journal and full receipts stay in this local call. Neither the HUD nor
	# a public snapshot receives other players' acquisition authority records.
	if bool(observed.get("accepted", false)):
		_refresh_goal_text()


func acquisition_observation_snapshot() -> Dictionary:
	# Only counts/status reach the HUD; no private Track/Port journal is copied.
	var facilities := 0
	var monsters := 0
	var military := 0
	var drawn_military := 0
	var drawn_monsters := 0
	if _objective != null and _objective.has_method("acquisition_snapshot"):
		var acquisitions: Dictionary = _objective.call("acquisition_snapshot")
		facilities = int(acquisitions.get("acquired_normal_facility_count", 0))
		monsters = int(acquisitions.get("acquired_monster_count", 0))
		military = int(acquisitions.get("acquired_military_count", 0))
		drawn_military = int(acquisitions.get("drawn_military_count", 0))
		drawn_monsters = int(acquisitions.get("drawn_monster_count", 0))
	return {"active_chapter_id": _active_id, "match_id": _objective_match_id, "acquired_normal_facility_count": facilities, "acquired_monster_count": monsters, "acquired_military_count": military, "drawn_military_count": drawn_military, "drawn_monster_count": drawn_monsters, "last_reason_code": _last_acquisition_reason, "writes_gameplay_authority": false}


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_goal_text()
		if is_instance_valid(_result_window):
			_result_window.title = tr("章节反馈")
		if is_instance_valid(_selector) and _selector.visible:
			_selector.call("set_chapters", _selection_projection())


func _refresh_goal_text() -> void:
	if _objective == null or _active_id.is_empty():
		return
	if is_instance_valid(_goal_readable_layout):
		_goal_readable_layout.call("set_compact_progress", "")
	if _active_variant_id == "warehouse_pressure_v1":
		_goal_text.text = tr("错峰仓储练习｜仓库可按策略选择；先积存剩余，再增加同款需求。") + "\n" + tr("固定种子供牌练习；结束后返回章节选择。")
		if is_instance_valid(_goal_readable_layout):
			_goal_readable_layout.call("request_layout")
		return
	var chapter := Catalog.definition(_active_id, _active_variant_id)
	var state: Dictionary = _objective.call("snapshot")
	var lines: Array[String] = [str(chapter.get("title", "")), "目标：" + str(chapter.get("description", ""))]
	if _active_id == Catalog.FIRST_CHAPTER_ID:
		lines = [tr(str(chapter.get("title", ""))), tr(FIRST_BUILD_GUIDE),
			tr("建造进度：%d / %d") % [int(state.get("committed_action_count", 0)), int(state.get("minimum_committed_actions", 1))]]
	elif _active_id == Catalog.SECOND_CHAPTER_ID and _requires_paid_acquisition():
		var bought := int(acquisition_observation_snapshot().get("acquired_normal_facility_count", 0))
		var built := int(state.get("committed_action_count", 0))
		var required := int(state.get("minimum_committed_actions", 1))
		lines = [tr(str(chapter.get("title", ""))), tr(str(chapter.get("description", ""))),
			tr("购牌：已确认 %d 张普通设施卡。") % bought,
			tr("付费建成：%d / %d；抽到购入的普通设施卡后，支付 1 个同色资源建造。整批结算后完成目标。") % [built, required]]
		if is_instance_valid(_goal_readable_layout):
			_goal_readable_layout.call("set_compact_progress", tr("购牌 %d · 付费建成 %d/%d") % [bought, built, required])
	elif _active_id == Catalog.FIFTH_CHAPTER_ID:
		var facilities := int(state.get("owned_confirmed_facility_count", 0))
		var regions := mini(int(state.get("owned_facility_region_count", 0)), 2)
		var bought := int(state.get("acquired_monster_count", 0))
		var drawn := int(state.get("drawn_monster_count", 0))
		var monsters := int(state.get("active_monster_count", 0))
		var paired := bool(state.get("same_color_spatial_combination_ready", false))
		var hint := "找一张与设施同色的 I 阶怪兽。"
		if monsters > 0:
			hint = "保有两区设施，其中一座与活跃怪兽同色。"
		elif drawn > 0:
			hint = "选购入的怪兽，再选任一合法区域部署。"
		elif bought > 0:
			hint = "已购入怪兽。准备 2 点同色资源，等待抽回。"
		_screen.call("set_chapter_supply_hint", hint)
		lines = [tr(str(chapter.get("title", ""))), tr(str(chapter.get("description", ""))),
			tr("本人建造且仍在：%d 座设施，分布在 %d/2 个目标区域。") % [facilities, regions], tr("怪兽：购入 %d · 抽回 %d · 活跃 %d。") % [bought, drawn, monsters],
			tr("同色目标已就绪。部署后等待整批结算。") if paired else tr("仍需同色配对。怪兽可部署到任一合法区域。"),
			tr("本章怪兽容量为 1，倒地仍占位。")]
		if is_instance_valid(_goal_readable_layout):
			_goal_readable_layout.call("set_compact_progress", tr("区域 %d/2 · 活跃怪兽 %d") % [regions, monsters])
	elif _active_id == Catalog.FOURTH_CHAPTER_ID:
		var observed := acquisition_observation_snapshot()
		var bought := int(observed.get("acquired_military_count", 0))
		var drawn := int(observed.get("drawn_military_count", 0))
		if bought > 0:
			var hint := "已购入军队。准备 2 点同色资源，等待抽回。" if drawn == 0 else "军队抽回后，选一处有对手设施的区域攻击。"
			_screen.call("set_chapter_supply_hint", hint)
		lines = [tr(str(chapter.get("title", ""))), tr(str(chapter.get("description", ""))),
			tr("购入：%d 张 I 阶军队；抽回：%d 张。") % [bought, drawn],
			tr("发展对应主色资产 2，选择对手有设施的区域。"),
			tr("军队独立出手；实际损伤并撤退后完成，不占公共行动槽。")]
		if is_instance_valid(_goal_readable_layout):
			_goal_readable_layout.call("set_compact_progress", tr("购入 %d · 抽回 %d") % [bought, drawn])
	elif _active_id == Catalog.THIRD_CHAPTER_ID:
		var bought := int(acquisition_observation_snapshot().get("acquired_monster_count", 0))
		var families := int(state.get("distinct_family_count", 0))
		if bought > 0:
			_screen.call("set_chapter_supply_hint", "为买到的怪兽准备同色资源，抽回后部署。两只活跃怪兽须来自不同家族。")
		lines = [tr(str(chapter.get("title", ""))), tr(str(chapter.get("description", ""))),
			tr("能力：怪兽容量 2；倒地仍占位。"),
			tr("购牌：已确认 %d 张怪兽卡。") % bought,
			tr("活跃家族：%d / 2；部署后等待整批结算。") % families]
		if is_instance_valid(_goal_readable_layout):
			_goal_readable_layout.call("set_compact_progress", tr("购牌 %d · 活跃家族 %d/2") % [bought, families])
	else:
		var build_progress := tr("建成：%d / %d；提交本批后等待完整结算。")
		if _requires_paid_acquisition():
			lines.append(tr("购牌：已确认 %d 张普通设施卡。") % int(acquisition_observation_snapshot().get("acquired_normal_facility_count", 0)))
			build_progress = tr("付费建成：%d / %d；抽到购入的普通设施卡后，支付 1 个同色资源建造。整批结算后完成目标。")
		lines.append(build_progress % [int(state.get("committed_action_count", 0)), int(state.get("minimum_committed_actions", 1))])
	_goal_text.text = "\n".join(lines)
	if is_instance_valid(_goal_readable_layout):
		_goal_readable_layout.call("request_layout")

func _chapter_completion_message(persisted: bool, batch: Dictionary = {}) -> String:
	var chapter := Catalog.definition(_active_id, _active_variant_id)
	var outcome := "目标行动已成功提交，整批正常结算。"
	if _active_id == Catalog.FIRST_CHAPTER_ID:
		outcome = _first_facility_result(batch)
	elif _active_id == Catalog.FOURTH_CHAPTER_ID:
		outcome = _military_result_outcome()
	elif _active_id == Catalog.FIFTH_CHAPTER_ID:
		outcome = "两处本人设施仍在，一只同色怪兽已支付费用并保持活跃；完整批次已结算。"
	var save_status := tr("进度已保存，可在下次启动时继续。") if persisted else tr("进度未能保存：%s") % tr(_save_message)
	return tr("章节完成：%s\n目标：%s\n%s\n可返回章节选择、重玩本章或继续当前对局。\n%s") % [
		tr(str(chapter.get("title", ""))), tr(str(chapter.get("description", ""))), tr(outcome), save_status,
	]


func _first_facility_result(batch: Dictionary) -> String:
	var fallback := tr("本批已结算。")
	if not _objective_context_is_current() or batch.get("status") != "resolved":
		return fallback
	var state := _objective.call("snapshot") as Dictionary
	var completion := state.get("completion", {}) as Dictionary
	if completion.get("match_id") != _objective_match_id or completion.get("local_player_id") != _objective_local_player_id \
		or completion.get("completed_batch_id") != batch.get("batch_id") or completion.get("batch_state_fingerprint") != batch.get("state_fingerprint"):
		return fallback
	# Read only the current resolved batch, including the occupied slot after resolution.
	var action_ids := completion.get("committed_action_ids", []) as Array
	var receipt_ids := completion.get("source_receipt_ids", []) as Array
	var orders := batch.get("authority_queue", []) as Array
	var receipts := batch.get("resolution_receipts", []) as Array
	var slots := (batch.get("facility_substate", {}) as Dictionary).get("facility_slots", {}) as Dictionary
	for index in mini(orders.size(), receipts.size()):
		var action := (orders[index] as Dictionary).get("action", {}) as Dictionary
		var receipt := receipts[index] as Dictionary
		if not action_ids.has(action.get("action_id")) or not receipt_ids.has(receipt.get("receipt_id")) \
			or receipt.get("action_id") != action.get("action_id") or receipt.get("actor_id") != _objective_local_player_id \
			or receipt.get("outcome_id") != "facility_action_resolved" or receipt.get("facility_created") != true:
			continue
		var slot := slots.get(action.get("target_slot_id", ""), {}) as Dictionary
		if action.get("actor_id") != _objective_local_player_id or action.get("facility_action_mode") != "BUILD_NEW" \
			or slot.get("occupancy") != "occupied" or slot.get("owner_id") != _objective_local_player_id \
			or slot.get("facility_type") != action.get("facility_type") or slot.get("region_id") != action.get("region_id"):
			continue
		var region := str(_screen.call("_feed_region_text", str(slot.get("region_id", ""))))
		if not region.is_empty():
			match str(slot.get("facility_type", "")):
				"factory": return tr("你在%s建成了一座工厂。") % region
				"market": return tr("你在%s建成了一座市场。") % region
	return fallback


func _military_result_outcome() -> String:
	const UNKNOWN := "本次攻击的设施战果未能核实。"
	if not (_objective is MilitaryObjective) or not is_instance_valid(_owner) or not _objective_context_is_current():
		return tr(UNKNOWN)
	# Replays keep the first win in profile progress. This objective belongs to the current match.
	var current := (_objective as MilitaryObjective).snapshot()
	var completion := current.get("completion", {}) as Dictionary
	if completion.get("match_id") != _objective_match_id or completion.get("local_player_id") != _objective_local_player_id \
		or not bool(MilitaryObjective.validate_completion(completion).get("valid", false)):
		return tr(UNKNOWN)
	var witness := completion["military_native_witness"] as Dictionary
	var settlement := witness["damage_settlement"] as Dictionary
	var hit_facilities := {}
	var destroyed_facilities := {}
	for row in settlement["facility_receipts"] as Array:
		var receipt := row as Dictionary
		if receipt["accepted"] != true or int(receipt["applied_damage"]) <= 0:
			continue
		var facility_id := str(receipt["target_facility_id"])
		hit_facilities[facility_id] = true
		if receipt["facility_destroyed"] == true:
			destroyed_facilities[facility_id] = true
	return tr("本次攻击命中 %d 座敌方设施，击毁 %d 座。\n军队费用已实际消耗，军队已撤退。") % [hit_facilities.size(), destroyed_facilities.size()]


func _chapter_setup_lines(chapter: Dictionary) -> Array[String]:
	var parameters := chapter.get("game_parameters", {}) as Dictionary
	var setup := chapter.get("setup_declaration", {}) as Dictionary
	var assets := setup.get("initial_assets", {}) as Dictionary
	var asset_labels: Array[String] = []
	var color_names := {"life": "生命", "energy": "能量", "industry": "工业", "technology": "科技", "commerce": "商业", "shipping": "航运"}
	for color in ["life", "energy", "industry", "technology", "commerce", "shipping"]:
		asset_labels.append(tr("%s%d") % [tr(str(color_names[color])), int(assets.get(color, 0))])
	var dbg := setup.get("initial_dbg", {}) as Dictionary
	var domains := ((setup.get("card_pool", {}) as Dictionary).get("open_domains", []) as Array)
	var domain_names := {"facility": "设施", "monster": "怪兽", "military": "军队", "commodity": "商品"}
	var open_names: Array[String] = []
	for domain in domains:
		open_names.append(tr(str(domain_names.get(str(domain), str(domain)))))
	var player_count := int(parameters.get("player_count", 4))
	var ai := setup.get("ai", {}) as Dictionary
	var lines: Array[String] = [
		tr("%d 人（你与 %d 席默认 AI）；%d 区域地图。") % [player_count, int(ai.get("seat_count", player_count - 1)), int(parameters.get("region_count", 6))],
		tr("初始资源：%s；预建设施 %d。") % [" / ".join(asset_labels), (setup.get("initial_facilities", []) as Array).size()],
		tr("牌组：%d 张 Starter，起手 %d 张。开放卡池：%s。") % [int(dbg.get("starter_card_count", 12)), int(dbg.get("hand_limit", 5)), " / ".join(open_names)],
		"角色能力：本章无额外角色能力。完成后可继续对局或返回章节选择。",
	]
	if str(chapter.get("chapter_id", "")) == Catalog.THIRD_CHAPTER_ID:
		lines[3] = "暂定角色：孪星兽栏，本人的怪兽容量 2；倒地怪兽仍占容量。"
		lines.append("本章以两只不同家族活跃怪兽为目标；经济进度不会提前结束练习。标准模式保持原终局。")
	if str(chapter.get("chapter_id", "")) == Catalog.FOURTH_CHAPTER_ID:
		lines[3] = "本章无额外角色能力，怪兽容量 1。军队为独立即时行动，不占公共行动槽。"
		lines.append("可选 I 阶空优战机（工业）或潜艇舰队（能量）；购入现金与出手主色 2 资产分别支付。")
		lines.append("购入进入弃牌堆，正常抽回后才能出手；攻击对手有设施的区域，撤退后卡牌回弃牌堆。")
		lines.append("本章攻防目标替代经济结束，标准自由模式保持原终局。")
	if str(chapter.get("chapter_id", "")) == Catalog.FIFTH_CHAPTER_ID:
		lines.append("18 区复杂群岛地图；陆地与海域都可建造，日照影响同色设施的资源供给。")
		lines.append("在两个不同区域各保有一座亲手建成的设施（起始牌或普通牌均可），其中一座与怪兽卡主色相同。")
		lines.append(FIFTH_CHAPTER_MONSTER_GUIDANCE)
		lines.append("本章怪兽容量为 1，倒地仍占位。")
		lines.append("目标在整批结束检查；经济进度不会提前结束练习，标准模式保持原终局。")
	return lines

func _chapter_lock_reason(chapter: Dictionary) -> String:
	var prerequisites := chapter.get("prerequisite_chapter_ids", []) as Array
	if prerequisites.is_empty():
		return "请先完成前置章节。"
	var titles: Array[String] = []
	for id in prerequisites:
		titles.append(tr(str(Catalog.definition(str(id)).get("title", ""))))
	return tr("请先完成：%s。") % tr("、").join(titles)


func _build_result_panel_style(accent: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#081322")
	style.border_color = accent
	style.set_border_width_all(1)
	style.border_width_top = 3
	style.set_corner_radius_all(10)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	style.shadow_size = 16
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	return style


func _apply_result_visual_state(status: String) -> void:
	if not is_instance_valid(_result):
		return
	var panel_accent := Color("#c4a258")
	var primary_action := "continue"
	var primary_accent := Color("#38bdf8")
	if status == "completed":
		panel_accent = Color("#52d69a")
		primary_action = "chapters"
		primary_accent = Color("#52d69a")
	elif status == "exit_confirmation":
		panel_accent = Color("#e6b85c")
		primary_action = "continue"
		primary_accent = Color("#38bdf8")
	elif status == "failed":
		panel_accent = Color("#f07178")
		primary_action = "retry"
		primary_accent = Color("#e6b85c")
	_result.add_theme_stylebox_override("panel", _build_result_panel_style(panel_accent))
	for action: String in ["retry", "chapters", "continue"]:
		var btn := _result_buttons.get(action) as Button
		if not is_instance_valid(btn):
			continue
		var is_primary: bool = (action == primary_action)
		var btn_accent: Color = primary_accent if is_primary else (Color("#38bdf8") if action == "continue" else Color("#526880"))
		_style_chapter_button(btn, btn_accent, 8, is_primary)


func _style_chapter_button(button: Button, accent: Color, radius: int, is_primary: bool = false) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = accent.darkened(0.70) if is_primary else Color("#0d1829")
	normal.border_color = accent
	normal.set_border_width_all(1)
	if is_primary:
		normal.border_width_left = 3
	normal.set_corner_radius_all(radius)
	normal.content_margin_left = 14.0
	normal.content_margin_right = 14.0
	normal.content_margin_top = 6.0
	normal.content_margin_bottom = 6.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = accent.darkened(0.56) if is_primary else Color("#152740")
	hover.border_color = accent.lightened(0.25)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#091220")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_color_override("font_color", Color("#f8fafc") if is_primary else Color("#dbe7f3"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
