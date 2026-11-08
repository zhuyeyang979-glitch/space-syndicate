extends SceneTree

# E-only draft. Root promotes/reads back and runs through the storage gate.
# Production SelectionScene + synthetic public UI rows: component contract only.
# This is not formal Main, natural gameplay, visual acceptance or progress proof.
const SELECTION_SCENE := "res://scenes/ui/v076/V076ChapterSelectionPanel.tscn"
const FIRST := "chapter.01.first_starter_facility"
const SECOND := "chapter.02.normal_paid_facility"
const LOCKED := "chapter.03.twin_monster_families"
var _checks := 0
var _passed := 0
var _failures: Array[String] = []
var _start_signal_count := 0
var _close_signal_count := 0
var _case := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load(SELECTION_SCENE) as PackedScene
	if packed == null:
		_failures.append("production SelectionScene cannot load")
		_finish()
		return
	for dimensions in [Vector2i(1600, 960), Vector2i(1280, 800)]:
		await _size_contract(packed, dimensions)
	_finish()


func _size_contract(packed: PackedScene, dimensions: Vector2i) -> void:
	_case = "%dx%d" % [dimensions.x, dimensions.y]
	root.size = dimensions
	root.content_scale_size = dimensions
	var sentinel := Button.new()
	sentinel.name = "OutsideSelectorFocusSentinel"
	sentinel.text = "组件测试外部焦点"
	sentinel.position = Vector2(8, 8)
	sentinel.size = Vector2(180, 44)
	root.add_child(sentinel)
	var panel := packed.instantiate() as Control
	if panel == null:
		_failures.append(_case + ": production SelectionScene root is not Control")
		sentinel.queue_free()
		await _frames(2)
		return
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.connect("chapter_start_requested", _on_start)
	panel.connect("close_requested", _on_close)
	await _frames(3)
	var scroll := panel.find_child("ChapterScroll", true, false) as ScrollContainer
	if scroll == null:
		_failures.append(_case + ": production ChapterScroll is missing")
		panel.queue_free()
		sentinel.queue_free()
		await _frames(2)
		return
	var projection := _public_rows()
	var start_before := _start_signal_count
	var close_before := _close_signal_count

	# First is already completed: the ordinary opening offers the next lesson.
	var opened: Dictionary = panel.call("show_chapters", projection)
	await _frames(8)
	var second := panel.call("get_chapter_start_button", SECOND) as Button
	_expect(root.size == dimensions and root.content_scale_size == dimensions,
		"requested dimensions are the actual component viewport")
	_expect(bool(opened.get("accepted", false)), "ordinary public projection accepted")
	_expect(_focused(second), "completed first falls through to the unlocked second")
	_expect(_inside(scroll, second), "whole second action is inside actual ScrollContainer")
	_expect(_signals_unchanged(start_before, close_before), "initial focus submits no action or close")

	# Explicit navigation to a completed lesson remains navigation, not start.
	var preferred: Dictionary = panel.call("show_chapters", projection, FIRST)
	await _frames(8)
	var first := panel.call("get_chapter_start_button", FIRST) as Button
	_expect(bool(preferred.get("accepted", false)), "explicit completed preference accepted")
	_expect(_focused(first) and _inside(scroll, first), "explicit first is focused and fully visible")
	var view: Dictionary = panel.call("public_view_snapshot")
	_expect(_completed_flag(view, FIRST) and not _completed_flag(view, SECOND),
		"focus preference changes neither public completion flag")

	# set_chapters rebuilds live children but must retain the actual keyboard seat.
	second = panel.call("get_chapter_start_button", SECOND) as Button
	if is_instance_valid(second):
		second.grab_focus()
	await _frames(2)
	var old_second_id := second.get_instance_id() if is_instance_valid(second) else 0
	var update := projection.duplicate(true)
	update["subtitle"] = "公开列表更新：保持玩家已选择的章节焦点。"
	var updated: Dictionary = panel.call("set_chapters", update)
	await _frames(8)
	second = panel.call("get_chapter_start_button", SECOND) as Button
	_expect(bool(updated.get("accepted", false)), "visible projection update accepted")
	_expect(_focused(second) and is_instance_valid(second) and second.get_instance_id() != old_second_id,
		"rebuilt second retains the former actual keyboard focus")
	_expect(_inside(scroll, second), "retained action is fully visible after rebuilding")

	# Locked preferences cannot take focus or start the disabled chapter.
	var rejected_preference: Dictionary = panel.call("show_chapters", projection, LOCKED)
	await _frames(8)
	var locked := panel.call("get_chapter_start_button", LOCKED) as Button
	second = panel.call("get_chapter_start_button", SECOND) as Button
	_expect(bool(rejected_preference.get("accepted", false)), "locked preference keeps valid public projection")
	_expect(is_instance_valid(locked) and locked.disabled, "locked chapter stays disabled")
	_expect(_focused(second) and _inside(scroll, second), "locked preference falls through to visible next lesson")

	# Back-to-back openings exercise stale two-frame requests: latest wins.
	var stale: Dictionary = panel.call("show_chapters", projection, FIRST)
	var latest: Dictionary = panel.call("show_chapters", projection, SECOND)
	await _frames(8)
	second = panel.call("get_chapter_start_button", SECOND) as Button
	_expect(bool(stale.get("accepted", false)) and bool(latest.get("accepted", false)),
		"both rapid public openings remain valid")
	_expect(_focused(second), "older delayed request cannot override the latest preference")
	_expect(_inside(scroll, second), "latest preference remains fully visible after deferred work")

	# Directly hiding the presentation (not pressing Close) must cancel focus work.
	panel.call("show_chapters", projection, FIRST)
	panel.hide()
	sentinel.grab_focus()
	await _frames(8)
	_expect(not panel.is_visible_in_tree(), "selector remains hidden through delayed requests")
	_expect(root.gui_get_focus_owner() == sentinel, "hidden selector does not steal outside focus")
	_expect(_signals_unchanged(start_before, close_before), "all presentation-only cases emit no gameplay/close signal")
	panel.queue_free()
	sentinel.queue_free()
	await _frames(3)


func _public_rows() -> Dictionary:
	var setup: Array[String] = []
	for ordinal in range(12):
		setup.append("公开初始设定%d：零资源、原生Starter、独立商品库存、真实购买与抽牌；" % (ordinal + 1)
			+ "这是用于容器自动换行的组件公开说明，不注入任何库存、资源或进度。".repeat(3))
	var rows: Array[Dictionary] = []
	for id in [FIRST, SECOND, LOCKED, "chapter.04.first_military_assault", "chapter.05.economy_monster_frontier"]:
		var unlocked: bool = id in [FIRST, SECOND]
		rows.append({
			"chapter_id": id, "title": "教学章节：" + id,
			"objective": "按公开条件进行练习；组件测试没有运行对局、写入权威或提交章节目标。",
			"initial_setup_lines": setup.duplicate(), "unlocked": unlocked,
			"lock_reason": "需完成前一章" if not unlocked else "",
			"completed": id == FIRST,
		})
	return {"title": "教学章节组件契约", "subtitle": "公开长文本与真实生产布局；非Main验收。", "chapters": rows}


func _focused(button: Button) -> bool:
	return is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled \
		and root.gui_get_focus_owner() == button


func _inside(scroll: ScrollContainer, button: Button) -> bool:
	var valid := is_instance_valid(scroll) and is_instance_valid(button)
	if not valid:
		print("V076_CHAPTER_SELECTOR_RECT_DIAGNOSTIC|" + JSON.stringify({
			"case": _case, "valid": false,
		}))
		return false
	var scroll_rect := scroll.get_global_rect()
	var button_rect := button.get_global_rect()
	var vbar := scroll.get_v_scroll_bar()
	var hbar := scroll.get_h_scroll_bar()
	var card := button.get_parent().get_parent().get_parent() as Control
	var result := button.is_visible_in_tree() and button.size.x > 0 and button.size.y >= 44 \
		and scroll_rect.encloses(button_rect)
	print("V076_CHAPTER_SELECTOR_RECT_DIAGNOSTIC|" + JSON.stringify({
		"case": _case,
		"enclosed": result,
		"button_id": button.get_instance_id(),
		"button_focused": root.gui_get_focus_owner() == button,
		"button_visible": button.is_visible_in_tree(),
		"scroll_rect": _rect_diagnostic(scroll_rect),
		"button_rect": _rect_diagnostic(button_rect),
		"card_rect": _rect_diagnostic(card.get_global_rect()) if is_instance_valid(card) else {},
		"edge_overflow": {
			"left": scroll_rect.position.x - button_rect.position.x,
			"top": scroll_rect.position.y - button_rect.position.y,
			"right": button_rect.end.x - scroll_rect.end.x,
			"bottom": button_rect.end.y - scroll_rect.end.y,
		},
		"scroll_vertical": scroll.scroll_vertical,
		"scroll_horizontal": scroll.scroll_horizontal,
		"follow_focus": scroll.follow_focus,
		"vertical_bar": {
			"value": vbar.value, "page": vbar.page, "minimum": vbar.min_value,
			"maximum": vbar.max_value, "visible": vbar.visible,
			"rect": _rect_diagnostic(vbar.get_global_rect()),
		},
		"horizontal_bar": {
			"value": hbar.value, "page": hbar.page, "maximum": hbar.max_value,
			"visible": hbar.visible, "rect": _rect_diagnostic(hbar.get_global_rect()),
		},
	}))
	return result


func _rect_diagnostic(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y,
		"width": rect.size.x, "height": rect.size.y,
		"right": rect.end.x, "bottom": rect.end.y}


func _completed_flag(view: Dictionary, chapter_id: String) -> bool:
	for row in ((view.get("projection", {}) as Dictionary).get("chapters", []) as Array):
		if row.get("chapter_id") == chapter_id:
			return bool(row.get("completed", false))
	return false


func _signals_unchanged(start_before: int, close_before: int) -> bool:
	return _start_signal_count == start_before and _close_signal_count == close_before


func _on_start(_chapter_id: String) -> void:
	_start_signal_count += 1


func _on_close() -> void:
	_close_signal_count += 1


func _frames(count: int) -> void:
	for unused in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		_passed += 1
	else:
		_failures.append(_case + ": " + message)
		push_error(_case + ": " + message)


func _finish() -> void:
	print("V076_CHAPTER_SELECTOR_VISIBILITY_COMPONENT|status=%s|checks=%d|passed=%d|start_signals=%d|close_signals=%d|formal_main=false|natural_gameplay=false|visual_acceptance=false|human_green=false" % [
		"PASS" if _failures.is_empty() and _checks == 40 else "FAIL",
		_checks, _passed, _start_signal_count, _close_signal_count,
	])
	for failure in _failures:
		print("V076_CHAPTER_SELECTOR_COMPONENT_FAILURE|" + failure)
	quit(0 if _failures.is_empty() and _checks == 40 else 1)
