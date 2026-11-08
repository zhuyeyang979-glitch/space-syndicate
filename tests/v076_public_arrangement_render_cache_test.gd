extends SceneTree

const ArrangementScene := preload("res://scenes/ui/v075/V075PublicActionArrangement.tscn")
const Candidate := preload("res://tests/fixtures/v075_public_arrangement_render_cache_candidate.gd")
const Reference := preload("res://tests/fixtures/v075_public_arrangement_render_cache_reference.gd")
const SAMPLES := 5
const ITERATIONS := 5

var _checks: int = 0
var _failures: Array[String] = []
var _cost_rows: Array = []
var _candidate: Control
var _reference: Control
var _candidate_viewport: SubViewport
var _reference_viewport: SubViewport
var _revision: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_candidate_viewport = _make_viewport(Vector2i(1600, 960))
	_reference_viewport = _make_viewport(Vector2i(1600, 960))
	_candidate = _make_arrangement(_candidate_viewport, Candidate)
	_reference = _make_arrangement(_reference_viewport, Reference)
	await process_frame
	await process_frame
	var entries: Array = _entries(16)
	_apply_pair(entries, "公开队列")
	await create_timer(0.4).timeout
	# Populate the candidate cache with actual settled geometry and face IDs.
	_apply_pair(entries, "布局已稳定")
	await process_frame
	_apply_pair(entries, "进度1")
	var candidate_rail_ids: Array = _legacy_node_ids(_candidate)
	var reference_rail_ids: Array = _legacy_node_ids(_reference)
	var visible_ids: Array = _visible_node_ids(_candidate)
	var update_before: int = int(_candidate.get("_arrangement_update_count"))
	var inserts_before: int = int(_candidate.get("_public_entry_insert_count"))
	_apply_pair(entries, "进度2")
	_expect(_legacy_node_ids(_candidate) == candidate_rail_ids, "freshly sanitized unchanged entries retain actual legacy slot node identities across summary/revision change")
	_expect(_legacy_node_ids(_reference) != reference_rail_ids, "paired actual original rebuilds legacy slots for summary change")
	_expect(_visible_node_ids(_candidate) == visible_ids, "same complete public entries keep actual visible wrappers and faces")
	_expect(int(_candidate.get("_arrangement_update_count")) == update_before + 1 and int(_candidate.get("_public_entry_insert_count")) == inserts_before, "every accepted projection revision updates counts without replaying entry formation")
	_compare_visible(entries, "unchanged revision")
	_measure(entries, "16 unchanged entries; distinct scalar summary every event")
	await _test_changed_entries(entries)
	await _test_privacy_after_matching_input(entries)
	await _test_interaction_and_resize(entries)
	await _test_reset_close_reopen(entries)
	_candidate_viewport.queue_free()
	_reference_viewport.queue_free()
	await process_frame
	print("V076_PUBLIC_ARRANGEMENT_RENDER_CACHE_TEST|status=%s|passed=%d|total=%d|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures)])
	print("V076_PUBLIC_ARRANGEMENT_RENDER_CACHE_COST|%s" % JSON.stringify({"component_only": true, "natural_gameplay": false, "fluidity_proven": false, "samples": SAMPLES, "iterations": ITERATIONS, "rows": _cost_rows}))
	quit(0 if _failures.is_empty() else 1)


func _test_changed_entries(entries: Array) -> void:
	var before: Array = _legacy_node_ids(_candidate)
	var changed: Array = entries.duplicate(true)
	(changed[0] as Dictionary)["card_face_mode"] = "face"
	(changed[0] as Dictionary)["card_definition_id"] = "facility.factory.life.rank_1"
	(changed[0] as Dictionary)["label"] = "生命工厂"
	(changed[0] as Dictionary)["detail"] = "已经公开的工厂"
	_apply_pair(changed, "公开牌面")
	_expect(_legacy_node_ids(_candidate) != before, "anonymous-to-revealed entry change invalidates hidden compatibility slots")
	_compare_visible(changed, "revealed")
	var first: Object = _first_face(_candidate)
	_expect(first != null and (first.call("presentation_data") as Dictionary).get("name") != "匿名牌", "revealed legal card updates actual visible face")
	var result: Array = changed.duplicate(true)
	(result[0] as Dictionary)["state"] = "已结算"
	(result[0] as Dictionary)["kind"] = "history"
	(result[0] as Dictionary)["detail"] = "目标已失效，资产已退回"
	_apply_pair(result, "结果反馈")
	_compare_visible(result, "resolved result")
	_expect((_candidate.get("_track_state") as Dictionary).get("entries") == result, "result and order are refreshed from current sanitized DTO")
	var selected: Array = result.duplicate(true)
	(selected[2] as Dictionary)["selected"] = true
	_apply_pair(selected, "选中公开目标")
	_expect(_candidate.get("_selected_entry_id") == (selected[2] as Dictionary).get("id"), "selected identity is recalculated on changed entry")
	var reordering: Array = selected.duplicate(true)
	reordering.reverse()
	_apply_pair(reordering, "公开顺序变化")
	_compare_visible(reordering, "reordered")
	_apply_pair([], "空轨")
	_expect((_candidate.get("_popout_card_rail") as HBoxContainer).get_child_count() == 0 and int(_candidate.get("_card_face_total_count")) == 0, "empty input removes old visible faces and coverage")
	_apply_pair(entries, "恢复已有身份")
	_expect(int(_candidate.get("_public_entry_insert_count")) == entries.size(), "temporary empty arrangement never replays known public entry insert")


func _test_privacy_after_matching_input(entries: Array) -> void:
	_apply_pair(entries, "准备隐私检查")
	var malformed: Array = entries.duplicate(true)
	(malformed[0] as Dictionary)["private_owner"] = "private.owner.sentinel"
	(malformed[0] as Dictionary)["hidden_target"] = {"owner_id": "private.owner.sentinel"}
	(malformed[0] as Dictionary)["label"] = "private_owner disclosed"
	_apply(_candidate, malformed, "新输入隐私必须重验")
	var current: Array = _candidate.get("_last_entries") as Array
	_expect(not JSON.stringify(current).contains("private.owner.sentinel") and not (current[0] as Dictionary).has("private_owner"), "matching prior visual does not admit new private keys; current input is sanitized afresh")
	var face: Object = _first_face(_candidate)
	_expect(face != null and not JSON.stringify(face.call("payload")).contains("private_owner") and not JSON.stringify(face.call("payload")).contains("private.owner.sentinel"), "visible face metadata and payload use fresh sanitized entries")
	# An unknown mutable object is never eligible for cross-event visual reuse.
	var object: RefCounted = RefCounted.new()
	_expect(not bool(_candidate.call("_visual_reuse_data", {"unknown": object})), "mutable Object cannot enter cache proof")
	_expect(not bool(_candidate.call("_visual_reuse_data", {"unknown": INF})), "nonfinite value cannot enter cache proof")
	_expect(not bool(_candidate.call("_visual_reuse_data", {1: "nonString"})), "nonString key cannot enter cache proof")
	var deep: Variant = "leaf"
	for _index: int in range(65):
		deep = [deep]
	_expect(not bool(_candidate.call("_visual_reuse_data", deep)), "deep value cannot enter cache proof")
	_apply_pair(entries, "恢复合法匿名显示")
	_compare_visible(entries, "after privacy sanitation")


func _test_interaction_and_resize(entries: Array) -> void:
	var face: Object = _first_face(_candidate)
	var first_id: int = face.get_instance_id() if face != null else 0
	if face != null:
		face.call("_on_mouse_entered")
	_apply(_candidate, entries, "悬停目标更新")
	_expect(_first_face(_candidate).get_instance_id() == first_id and bool(_first_face(_candidate).get("_hovered")), "real hover interaction keeps same face and hovered state across fresh event")
	if face != null:
		face.call("_on_mouse_exited")
	_candidate.call("collapse_for_target_selection")
	_expect(bool(_candidate.get("_target_selection_collapse_active")) and not bool(_candidate.get("_popout_expanded")), "target selection collapse remains active")
	_candidate.call("restore_after_target_selection")
	_expect(not bool(_candidate.get("_target_selection_collapse_active")) and bool(_candidate.get("_popout_expanded")), "target operation restoration retains submission drawer")
	var scroll: ScrollContainer = _candidate.get("_popout_scroll") as ScrollContainer
	scroll.scroll_horizontal = 120
	await process_frame
	var scrolled: int = scroll.scroll_horizontal
	_apply(_candidate, entries, "滚动后刷新")
	_expect(scroll.scroll_horizontal == scrolled, "fresh event preserves current actual horizontal scroll position")
	var toggle: Button = _candidate.get("_popout_toggle") as Button
	toggle.grab_focus()
	_apply(_candidate, entries, "焦点后刷新")
	_expect(_candidate_viewport.gui_get_focus_owner() == toggle, "virtual viewport focus survives fresh rendering update")
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(1600, 960)]:
		_candidate_viewport.size = size
		_reference_viewport.size = size
		_candidate.size = Vector2(size)
		_reference.size = Vector2(size)
		await process_frame
		await process_frame
		_apply_pair(entries, "窗口%d" % size.x)
		await process_frame
		_candidate.call("_update_popout_geometry")
		_reference.call("_update_popout_geometry")
		var panel: PanelContainer = _candidate.get("_popout_panel") as PanelContainer
		_expect(panel.get_global_rect().position.x >= 0 and panel.get_global_rect().end.x <= float(size.x) + 1, "real drawer does not leave %dx%d viewport" % [size.x, size.y])
		_compare_visible(entries, "viewport%d" % size.x)
	# Theme/layout changes invalidate even when the authoritative entries match.
	var old_ids: Array = _legacy_node_ids(_candidate)
	_candidate.add_theme_font_size_override("font_size", 19)
	_apply(_candidate, entries, "字体变化")
	_expect(_legacy_node_ids(_candidate) != old_ids, "actual theme change causes compatibility geometry rebuild")
	_candidate.remove_theme_font_size_override("font_size")


func _test_reset_close_reopen(entries: Array) -> void:
	var prior: Array = _visible_node_ids(_candidate)
	_candidate.call("reset_for_new_game", "test_reset")
	await process_frame
	_apply(_candidate, entries, "同公共ID新局")
	await process_frame
	_expect(_visible_node_ids(_candidate) != prior and int(_candidate.get("_public_entry_insert_count")) >= entries.size(), "new session retires render proof and creates fresh actual faces")
	var old: Control = _candidate
	old.queue_free()
	await process_frame
	_candidate = _make_arrangement(_candidate_viewport, Candidate)
	await process_frame
	_apply(_candidate, entries, "关闭重开")
	await process_frame
	_expect((_candidate.get("_popout_card_rail") as HBoxContainer).get_child_count() == entries.size(), "closed/reopened surface rebuilds all current public entries")
	_expect((_candidate.get("_last_entries") as Array) == entries, "reopened surface uses current complete sanitized entries")


func _make_viewport(size: Vector2i) -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = size
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	return viewport


func _make_arrangement(viewport: SubViewport, script: Script) -> Control:
	var arrangement: Control = ArrangementScene.instantiate() as Control
	arrangement.set_script(script)
	viewport.add_child(arrangement)
	arrangement.size = Vector2(viewport.size)
	return arrangement


func _entries(count: int) -> Array:
	var entries: Array = []
	for index: int in range(count):
		entries.append({"id": "public.cache.%02d" % index, "presentation_correlation_id": "public.cache.%02d" % index, "source_receipt": "receipt.public.%02d" % index, "resolution_id": index, "kind": "pending", "lane": "pending", "card_face_mode": "back", "projection_role": "public_pending_card", "label": "匿名牌", "owner_hint": "匿名", "state": "QUEUED", "summary": "按公开顺序结算", "detail": "按公开顺序结算", "seat_label": "公开", "target_type": "未公开"})
	return entries


func _apply_pair(entries: Array, summary: String) -> void:
	_apply(_candidate, entries, summary)
	_apply(_reference, entries, summary)


func _apply(arrangement: Control, entries: Array, summary: String) -> void:
	_revision += 1
	arrangement.call("apply_public_arrangement", entries, "30秒·悬停", summary, "匿名牌只显示公开状态。", {"phase": "submission", "batch_id": "batch.render.cache", "revision": _revision})


func _legacy_node_ids(arrangement: Control) -> Array:
	var ids: Array = []
	for key: String in ["history_rail", "active_resolution_slot", "queue_rail", "next_queue_rail"]:
		var rail: HBoxContainer = arrangement.get(key) as HBoxContainer
		for child: Node in rail.get_children():
			ids.append(child.get_instance_id())
	return ids


func _visible_node_ids(arrangement: Control) -> Array:
	var ids: Array = []
	var rail: HBoxContainer = arrangement.get("_popout_card_rail") as HBoxContainer
	for wrapper: Node in rail.get_children():
		ids.append([wrapper.get_instance_id(), wrapper.get_child(wrapper.get_child_count() - 1).get_instance_id()])
	return ids


func _first_face(arrangement: Control) -> Object:
	var rail: HBoxContainer = arrangement.get("_popout_card_rail") as HBoxContainer
	if rail.get_child_count() == 0:
		return null
	var wrapper: Node = rail.get_child(0)
	return wrapper.get_child(wrapper.get_child_count() - 1)


func _visible_samples(arrangement: Control) -> Array:
	var result: Array = []
	var rail: HBoxContainer = arrangement.get("_popout_card_rail") as HBoxContainer
	for wrapper: Node in rail.get_children():
		var face: Object = wrapper.get_child(wrapper.get_child_count() - 1)
		result.append({"id": wrapper.get_meta("presentation_id", ""), "seat": (wrapper.get_child(0) as Label).text, "payload": face.call("payload"), "data": face.call("presentation_data"), "activation_connections": face.get_signal_connection_list("activated").size()})
	return result


func _compare_visible(entries: Array, label: String) -> void:
	_expect(_visible_samples(_candidate) == _visible_samples(_reference), label + " actual face data/payload/order/seat/callback count equals original")
	_expect(int(_candidate.get("_card_face_total_count")) == entries.size() and int(_candidate.get("_card_face_coverage_count")) == int(_reference.get("_card_face_coverage_count")), label + " coverage accounting preserved")
	_expect(_candidate.get("_last_entries") == _reference.get("_last_entries"), label + " valid detached public snapshots equal original")


func _measure(entries: Array, label: String) -> void:
	var old_samples: Array = []
	var new_samples: Array = []
	for sample: int in range(SAMPLES):
		for arrangement: Control in [_reference, _candidate]:
			var start: int = Time.get_ticks_usec()
			for iteration: int in range(ITERATIONS):
				_apply(arrangement, entries, "实测.%d.%d.%s" % [sample, iteration, str(arrangement.get_instance_id())])
			var elapsed: float = float(Time.get_ticks_usec() - start) / ITERATIONS
			if arrangement == _reference:
				old_samples.append(elapsed)
			else:
				new_samples.append(elapsed)
	old_samples.sort()
	new_samples.sort()
	_cost_rows.append({"case": label, "original_median_usec": old_samples[int(float(SAMPLES) * 0.5)], "candidate_median_usec": new_samples[int(float(SAMPLES) * 0.5)], "original_usec": old_samples, "candidate_usec": new_samples})


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)