extends SceneTree

const PanelScene := preload("res://scenes/ui/v076/V076ChapterSelectionPanel.tscn")

var _checks := 0
var _failures: Array[String] = []
var _start_ids: Array[String] = []
var _close_count := 0
var _layout_geometry_records: Array[Dictionary] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 800)
	root.content_scale_size = Vector2i(1280, 800)
	var panel := PanelScene.instantiate() as Control
	root.add_child(panel)
	await _frames(3)
	panel.connect("chapter_start_requested", func(chapter_id: String) -> void: _start_ids.append(chapter_id))
	panel.connect("close_requested", func() -> void: _close_count += 1)
	_expect(not panel.is_visible_in_tree(), "a newly composed chapter selector cannot obscure normal Main controls")
	var model := _fixture_model()
	var source_before := JSON.stringify(model)
	var result: Dictionary = panel.call("show_chapters", model)
	await _frames(3)
	_expect(bool(result.get("accepted", false)) and panel.is_visible_in_tree(), "valid public chapter data opens the editable production Control")
	_expect(JSON.stringify(model) == source_before, "rendering leaves the catalog/progress projection unchanged")
	var sanitized: Dictionary = panel.call("public_view_snapshot")
	_expect(not JSON.stringify(sanitized).contains("PRIVATE_ROLE_SENTINEL") and not JSON.stringify(sanitized).contains("private_role") and not JSON.stringify(sanitized).contains("new_game_args"), "unallowlisted private/source/new-game fields never reach the public UI snapshot")
	var first: Button = panel.call("get_chapter_start_button", "fixture.chapter.1")
	var locked: Button = panel.call("get_chapter_start_button", "fixture.chapter.2")
	var replay: Button = panel.call("get_chapter_start_button", "fixture.chapter.3")
	_expect(not first.disabled and locked.disabled and not replay.disabled, "unlock eligibility comes from the catalog projection rather than local row order")
	_expect(locked.tooltip_text == "完成前一章后解锁。", "locked action retains the explicit human-readable reason")
	_expect(replay.text == "重新挑战", "an attempted chapter offers an explicit retry action")
	locked.pressed.emit()
	_expect(_start_ids.is_empty(), "even an incorrectly emitted disabled Button signal cannot request a locked chapter")
	first.pressed.emit()
	first.pressed.emit()
	replay.pressed.emit()
	_expect(_start_ids == ["fixture.chapter.1"], "a pending start emits exactly one chapter ID and supplies no gameplay commands or state")
	_expect(first.disabled and replay.disabled, "start actions remain disabled until the production adapter acknowledges or rejects the request")
	panel.call("finish_start_request", "目标配置已更新，请重新选择。")
	_expect(not first.disabled and not replay.disabled and locked.disabled, "an adapter rejection restores only already unlocked actions")
	_expect(str((panel.call("public_view_snapshot") as Dictionary)["status_text"]) == "目标配置已更新，请重新选择。", "normal adapter feedback can explain a rejected start")
	replay.pressed.emit()
	_expect(_start_ids == ["fixture.chapter.1", "fixture.chapter.3"], "retry uses the same chapter-ID boundary as a first attempt")
	panel.call("finish_start_request")
	for size in [Vector2i(1280, 800), Vector2i(1600, 960)]:
		root.size = size
		root.content_scale_size = size
		await _frames(4)
		await _check_layout(panel, size)
	var stale_button := first
	panel.call("set_chapters", model)
	stale_button.pressed.emit()
	_expect(_start_ids.size() == 2, "a retired button cannot start a chapter after the projection was replaced")
	await _frames(3)
	var invalid := model.duplicate(true)
	(invalid["chapters"] as Array)[1].erase("lock_reason")
	var invalid_result: Dictionary = panel.call("set_chapters", invalid)
	_expect(not bool(invalid_result.get("accepted", true)) and panel.call("get_chapter_start_button", "fixture.chapter.1") == null, "incomplete unlock conditions fail closed without inventing a progression rule")
	_expect(not str((panel.call("public_view_snapshot") as Dictionary)["status_text"]).contains("chapter_lock_reason_missing"), "machine validation enums are not presented as player instructions")
	invalid = model.duplicate(true)
	(invalid["chapters"] as Array)[0].erase("initial_setup_lines")
	_expect(not bool((panel.call("set_chapters", invalid) as Dictionary).get("accepted", true)), "an unavailable initial setup cannot be presented as a playable chapter")
	invalid = model.duplicate(true)
	(invalid["chapters"] as Array)[1]["chapter_id"] = "fixture.chapter.1"
	_expect(not bool((panel.call("set_chapters", invalid) as Dictionary).get("accepted", true)), "duplicate chapter IDs cannot target ambiguous normal starts")
	panel.call("show_chapters", model)
	await _frames(3)
	var close := panel.find_child("ChapterCloseButton", true, false) as Button
	close.pressed.emit()
	_expect(_close_count == 1 and not panel.is_visible_in_tree(), "close removes the selection overlay before returning to free Main navigation")
	var hidden_button: Button = panel.call("get_chapter_start_button", "fixture.chapter.1")
	hidden_button.pressed.emit()
	_expect(_start_ids.size() == 2, "a hidden selector cannot trigger a stale chapter request")
	panel.queue_free()
	await _frames(2)
	print("V076_CHAPTER_SELECTION_UI|evidence_class=PRODUCTION_CONTROL_UI_FIXTURE|passed=%d|total=%d|natural_gameplay=false|visual_acceptance=false|human_green=false|details=%s|geometry=%s" % [_checks - _failures.size(), _checks, JSON.stringify(_failures), JSON.stringify(_layout_geometry_records)])
	quit(0 if _failures.is_empty() else 1)


func _check_layout(panel: Control, size: Vector2i) -> void:
	var failure_count_before := _failures.size()
	_expect(root.size == size and root.content_scale_size == size and root.get_visible_rect().size == Vector2(size), "requested physical window, content scale and actual viewport match %dx%d" % [size.x, size.y])
	var viewport := Rect2(Vector2.ZERO, Vector2(size))
	var safe := panel.find_child("SafeMargin", true, false) as Control
	var surface := panel.find_child("Surface", true, false) as Control
	var close := panel.find_child("ChapterCloseButton", true, false) as Button
	var scroll := panel.find_child("ChapterScroll", true, false) as ScrollContainer
	var status := panel.find_child("ChapterStatus", true, false) as Label
	_expect(viewport.encloses(safe.get_global_rect()) and viewport.encloses(surface.get_global_rect()), "selector remains within %dx%d viewport" % [size.x, size.y])
	_expect(viewport.encloses(close.get_global_rect()) and close.size.y >= 44.0, "close is visible with a full button hit area at %dx%d" % [size.x, size.y])
	_expect(not close.get_global_rect().intersects(scroll.get_global_rect()) and not status.get_global_rect().intersects(scroll.get_global_rect()), "scrolling chapter text cannot cover fixed navigation or feedback at %dx%d" % [size.x, size.y])
	_expect(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and scroll.clip_contents, "chapter details wrap and clip without horizontal overflow")
	for id in ["fixture.chapter.1", "fixture.chapter.3"]:
		var button: Button = panel.call("get_chapter_start_button", id)
		scroll.ensure_control_visible(button)
		await _frames(3)
		_expect(scroll.get_global_rect().encloses(button.get_global_rect()), "chapter action %s can scroll fully into view at %dx%d" % [id, size.x, size.y])
		button.grab_focus()
		_expect(button.has_focus(), "unlocked chapter action is keyboard-focusable without desktop automation")
	_layout_geometry_records.append({
		"requested_window_size": [size.x, size.y],
		"actual_window_size": [root.size.x, root.size.y],
		"content_scale_size": [root.content_scale_size.x, root.content_scale_size.y],
		"actual_viewport_rect": _rect_json(root.get_visible_rect()),
		"rects": {"safe_margin": _rect_json(safe.get_global_rect()), "surface": _rect_json(surface.get_global_rect()), "close_button": _rect_json(close.get_global_rect()), "scroll": _rect_json(scroll.get_global_rect()), "status": _rect_json(status.get_global_rect())},
		"failed_assertions": _failures.slice(failure_count_before),
	})


func _rect_json(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}


func _fixture_model() -> Dictionary:
	var long_objective := "这是布局夹具的目标说明，不是已批准教学机制。".repeat(10)
	return {
		"title": "教学章节",
		"subtitle": "布局与选择测试；正式目录由教学 adapter 提供。",
		"private_role": "PRIVATE_ROLE_SENTINEL",
		"chapters": [
			{"chapter_id": "fixture.chapter.1", "title": "第一章：界面布局测试", "objective": long_objective, "initial_setup_lines": ["玩家：由目录指定；地区：由目录指定。", "开局资源、牌组与角色：只显示正式公开设定。"], "unlocked": true, "completed": false, "attempted": false, "private_role": "PRIVATE_ROLE_SENTINEL", "new_game_args": {"private": "PRIVATE_ROLE_SENTINEL"}},
			{"chapter_id": "fixture.chapter.2", "title": "第二章：锁定状态测试", "objective": "核对可读的解锁原因，不开始任何对局。", "initial_setup_lines": ["本行只是 UI 测试资料，不会传入 new_game.start。"], "unlocked": false, "lock_reason": "完成前一章后解锁。", "completed": false},
			{"chapter_id": "fixture.chapter.3", "title": "第三章：重试状态测试", "objective": "观察已尝试章节的重试入口。", "initial_setup_lines": ["正式初始设定仍由目录查询，不由 UI 构造。"], "unlocked": true, "completed": false, "attempted": true},
		],
	}


func _frames(count: int) -> void:
	for unused in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
