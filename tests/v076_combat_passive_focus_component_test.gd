extends SceneTree

## FIXTURE_CLASS=PRESENTATION_FIXTURE
## Real embedded Window/Control focus on the production Combat Surface.
## Synthetic public receipts only. No gameplay, pointer, OS-focus or FPS acceptance.

const SURFACE_SCENE := preload("res://scenes/ui/v075/V075CombatPlayerSurface.tscn")
const BENCH := preload("res://scripts/tools/v075/v075_combat_player_surface_bench.gd")
const CONSUMER := preload("res://scripts/v075/presentation/v075_combat_presentation_consumer.gd")
const IDENTITY := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const VIEWPORT_SIZE := Vector2i(1600, 960)
const FINISH_BUDGET_MSEC := 6000

var _surface: Control
var _consumer: Node
var _checks := 0
var _failures: Array[String] = []
var _finished: Dictionary = {}
var _finish_evidence: Dictionary = {}
var _gameplay_requests := 0
var _observations: Array[Dictionary] = []
var _ids: Array[String] = []
var _cues: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_expect(false, "Real embedded Window focus requires a headed backend; headless is not PASS.")
		_finish()
		return
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	root.gui_embed_subwindows = true
	root.grab_focus()
	_surface = SURFACE_SCENE.instantiate() as Control
	root.add_child(_surface)
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(4)
	_surface.connect("combat_observatory_animation_finished", _on_finished)
	_surface.connect("private_target_selection_requested", _on_gameplay_request)
	_surface.connect("military_mission_selected", _on_gameplay_request)
	var projection: Dictionary = BENCH.make_projection("player.local")
	projection["phase"] = "batch_active"
	var original_projection_bytes: String = JSON.stringify(projection)
	_surface.call("apply_projection", projection, "monster.tech.local.01")
	_consumer = CONSUMER.new()
	root.add_child(_consumer)
	await _frames(4)
	var a_id: String = _publish("A", "military_region_assault")
	if a_id.is_empty():
		_finish()
		return
	_expect(bool(_surface.call("pop_out_combat_observatory_window", a_id)), "Explicit A pop-out is accepted.")
	_expect(bool(_surface.call("select_combat_observatory_window", a_id)), "Explicit A selection is accepted.")
	await _frames(4)
	var a_record: Dictionary = _record(a_id)
	var a_popup: Window = a_record.get("popup_window") as Window
	var a_panel: Control = a_record.get("panel") as Control
	var a_stage: Control = a_record.get("attack_stage") as Control
	_expect(is_instance_valid(a_popup) and a_popup.visible and a_popup.is_embedded(), "A owns a visible actual embedded Window.")
	if not is_instance_valid(a_popup):
		_finish()
		return
	_expect(Window.get_focused_window() == a_popup and a_popup.has_focus(), "Explicit A selection owns engine Window focus.")
	_expect(_active_id() == a_id, "Explicit A is active.")
	_observe("A_explicit_selection")
	var b_id: String = _publish("B", "military_region_assault")
	if b_id.is_empty():
		_finish()
		return
	_expect(_active_id() == a_id, "Passive B does not synchronously replace the manually focused A.")
	await _frames(4)
	_expect(_active_id() == a_id and Window.get_focused_window() == a_popup, "Deferred passive B preserves A selection and focus.")
	_expect(_record(a_id).get("panel") == a_panel and _record(a_id).get("attack_stage") == a_stage, "Passive B retains A panel and stage identity.")
	_surface.call("_ensure_combat_observatory_window_visible", b_id, true)
	await _frames(2)
	_expect(_active_id() == a_id and Window.get_focused_window() == a_popup, "Stale deferred ensure for non-active B cannot acquire focus.")
	_expect(bool(_surface.call("pop_out_combat_observatory_window", b_id, true)), "Passive B pop-out relocates its existing view.")
	await _frames(4)
	var b_record: Dictionary = _record(b_id)
	var b_popup: Window = b_record.get("popup_window") as Window
	var b_panel: Control = b_record.get("panel") as Control
	var b_stage: Control = b_record.get("attack_stage") as Control
	_expect(is_instance_valid(b_popup) and b_popup.visible and b_popup.is_embedded(), "Passive B is visible in a real embedded Window.")
	_expect(_active_id() == a_id and Window.get_focused_window() == a_popup, "Passive B visibility leaves focused A selected.")
	_observe("B_passive_visibility")
	_expect(bool(_surface.call("select_combat_observatory_window", b_id)), "Explicit B selection is accepted.")
	await _frames(4)
	_expect(_active_id() == b_id and Window.get_focused_window() == b_popup and b_popup.has_focus(), "Explicit B switches active receipt and real Window focus.")
	_expect(_record(b_id).get("panel") == b_panel and _record(b_id).get("attack_stage") == b_stage, "Explicit B selection reuses its panel and stage.")
	_observe("B_explicit_selection")
	var modal := Window.new()
	modal.name = "FixtureExclusiveConfirmation"
	modal.exclusive = true
	modal.size = Vector2i(360, 180)
	root.add_child(modal)
	modal.popup_centered()
	await _frames(3)
	modal.grab_focus()
	_surface.call("_focus_observatory_popup", a_popup)
	await _frames(3)
	_expect(modal.visible and modal.has_focus() and Window.get_focused_window() == modal, "Existing exclusive modal retains priority over explicit combat focus.")
	_expect(not a_popup.has_focus(), "Combat does not take focus from the exclusive modal.")
	_observe("exclusive_modal_priority")
	modal.hide()
	modal.queue_free()
	root.grab_focus()
	await _frames(3)
	_expect(root.has_focus(), "Normal root focus can resume after confirmation closes.")
	var c_id: String = _publish("C", "military_region_assault")
	if c_id.is_empty():
		_finish()
		return
	await _frames(4)
	_expect(_active_id() == c_id, "Returning focus to root releases manual selection; a normal later attack can become active.")
	_expect(root.has_focus() and Window.get_focused_window() == root, "The later passive attack does not steal root focus.")
	_observe("root_focus_releases_selection")
	var finish_deadline: int = Time.get_ticks_msec() + FINISH_BUDGET_MSEC
	while Time.get_ticks_msec() < finish_deadline and not _all_finished_once():
		await process_frame
	_expect(_all_finished_once(), "All three original receipt stages complete exactly once within the component budget.")
	var before_reopen_starts: int = int((_surface.call("debug_snapshot") as Dictionary).get("combat_window_animation_started_count", -1))
	_expect(before_reopen_starts == 3, "Each receipt starts exactly one original animation.")
	_expect(bool(_surface.call("select_combat_observatory_window", b_id)), "Explicit selection of completed B is accepted.")
	await _frames(3)
	_expect(Window.get_focused_window() == b_popup, "Completed B can be focused without replay.")
	_expect(bool(_surface.call("close_combat_observatory_window", b_id)), "Closing focused completed B is accepted.")
	await _frames(3)
	_expect(bool(_record(b_id).get("hidden", false)) and not b_popup.visible, "Closing preserves hidden intent and hides the same popup.")
	_expect(_active_id() != b_id, "Closing releases B active selection.")
	_expect(root.has_focus() and Window.get_focused_window() == root, "Closing the focused popup and passive fallback return root focus.")
	_observe("close_B_root_recovery")
	_expect(bool(_surface.call("reopen_combat_observatory_window", b_id)), "Explicit reopening of retained B is accepted.")
	await _frames(3)
	_expect(_active_id() == b_id and Window.get_focused_window() == b_popup and b_popup.visible, "Explicit reopen restores B view and focus.")
	_expect(_record(b_id).get("panel") == b_panel and _record(b_id).get("attack_stage") == b_stage, "Reopen restores the exact original panel and settled stage.")
	_expect(_all_finished_once() and int((_surface.call("debug_snapshot") as Dictionary).get("combat_window_animation_started_count", -1)) == before_reopen_starts, "Close/reopen neither restarts animation nor duplicates completion.")
	_expect(_gameplay_requests == 0 and JSON.stringify(projection) == original_projection_bytes, "Focus/view operations issue no gameplay request and do not mutate the supplied public projection.")
	_observe("reopen_B_exact_once")
	_surface.queue_free()
	_consumer.queue_free()
	await _frames(3)
	_finish()

func _publish(label: String, event_kind: String) -> String:
	var sequence: int = _ids.size()
	var source_id: String = "passive.focus.fixture." + label
	var raw: Dictionary = {
		"combat_receipt_id": source_id, "event_kind": event_kind,
		"military_tier": 1, "task_kind": "assault_region",
		"target_region_id": "region.14", "damage_amount": 2,
		"public_summary": "Synthetic focus component " + label,
	}
	var receipt: Dictionary = IDENTITY.build_public(source_id,
		IDENTITY.source_fingerprint(source_id, raw), sequence, event_kind,
		0, "v0.7.5", "session.passive.focus.fixture", raw)
	var consumed: Dictionary = _consumer.call("consume_receipt", receipt)
	_expect(bool(consumed.get("applied", false)), "Public Consumer accepts fixture " + label + ".")
	var cues: Array = _consumer.call("recent_cues", 1)
	if cues.is_empty():
		_expect(false, "Consumer returns fixture cue " + label + ".")
		return ""
	var cue: Dictionary = (cues[0] as Dictionary).duplicate(true)
	var receipt_id: String = str(cue.get("presentation_receipt_id", ""))
	var animation_cue: Dictionary = {
		"receipt_id": receipt_id, "privacy_class": "PUBLIC", "duration_ms": 1600,
		"projection": {"source_anchor": {"global_rect": Rect2(20, 20, 8, 8)},
			"target_anchor": {"global_rect": Rect2(200, 20, 8, 8)}},
	}
	var result: Dictionary = _surface.call("show_presentation_cue", cue, animation_cue)
	_expect(not receipt_id.is_empty() and bool(result.get("applied", false)), "Production Surface accepts fixture cue " + label + ".")
	if receipt_id.is_empty() or not bool(result.get("applied", false)):
		return ""
	_ids.append(receipt_id)
	_cues[receipt_id] = cue
	return receipt_id

func _record(receipt_id: String) -> Dictionary:
	return (_surface.get("_combat_observatory_windows") as Dictionary).get(receipt_id, {}) as Dictionary

func _active_id() -> String:
	return str(_surface.get("_active_combat_observatory_receipt_id"))

func _all_finished_once() -> bool:
	return _ids.size() == 3 and _ids.all(func(receipt_id: String) -> bool: return int(_finished.get(receipt_id, 0)) == 1)

func _on_finished(receipt_id: String, evidence: Dictionary) -> void:
	_finished[receipt_id] = int(_finished.get(receipt_id, 0)) + 1
	_finish_evidence[receipt_id] = evidence.duplicate(true)

func _on_gameplay_request(_payload: Dictionary) -> void:
	_gameplay_requests += 1

func _observe(reason: String) -> void:
	var focused: Window = Window.get_focused_window()
	var record_rows: Array[Dictionary] = []
	for receipt_id: String in _ids:
		var record: Dictionary = _record(receipt_id)
		var popup: Window = record.get("popup_window") as Window
		var panel: Control = record.get("panel") as Control
		var stage: Control = record.get("attack_stage") as Control
		record_rows.append({"receipt_id": receipt_id, "pinned": bool(record.get("pinned", false)),
			"hidden": bool(record.get("hidden", false)), "popped_out": bool(record.get("popped_out", false)),
			"popup_id": popup.get_instance_id() if is_instance_valid(popup) else 0,
			"popup_visible": popup.visible if is_instance_valid(popup) else false,
			"popup_has_focus": popup.has_focus() if is_instance_valid(popup) else false,
			"panel_id": panel.get_instance_id() if is_instance_valid(panel) else 0,
			"stage_id": stage.get_instance_id() if is_instance_valid(stage) else 0,
			"finish_count": int(_finished.get(receipt_id, 0))})
	_observations.append({"reason": reason, "active_receipt_id": _active_id(),
		"focused_window_id": focused.get_instance_id() if is_instance_valid(focused) else 0,
		"focused_window_path": str(focused.get_path()) if is_instance_valid(focused) else "",
		"root_has_focus": root.has_focus(), "records": record_rows})

func _frames(count: int) -> void:
	for _frame in range(count):
		await process_frame

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error("V076 COMBAT PASSIVE FOCUS COMPONENT: " + message)

func _finish() -> void:
	var report: Dictionary = {"schema": "V076CombatPassiveFocusComponentV1",
		"status": "PASS" if _failures.is_empty() else "FAIL", "fixture_class": "PRESENTATION_FIXTURE",
		"passed": _checks - _failures.size(), "total": _checks, "failures": _failures,
		"natural_gameplay": false, "human_green": false, "production_green": false,
		"os_focus_or_occlusion_acceptance": false, "pointer_events_dispatched": 0,
		"fps_acceptance": false, "gameplay_request_count": _gameplay_requests,
		"finish_counts": _finished, "observations": _observations}
	print("V076_COMBAT_PASSIVE_FOCUS_COMPONENT|status=%s|passed=%d|total=%d|natural_gameplay=false|details=%s" % [
		str(report["status"]), int(report["passed"]), int(report["total"]), JSON.stringify(report)])
	quit(0 if _failures.is_empty() else 1)
