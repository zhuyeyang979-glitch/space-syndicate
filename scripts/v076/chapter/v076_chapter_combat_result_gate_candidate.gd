extends "res://scripts/v076/chapter/v076_chapter_coordinator.gd"

## Candidate-only presentation timing. Goal recording, progress persistence and
## typed pacing pause still occur at the original committed receipt boundary.
const FEEDBACK_MAIN_PATH := "res://scenes/candidates/V076CombatFeedbackMain.tscn"
const RESULT_HOLD_SECONDS := 0.55
const RESULT_GATE_TIMEOUT_SECONDS := 5.0

var _result_gate_generation := 0
var _result_gate_ids: Array[String] = []
var _result_gate_surface: Node
var _result_gate_popup_count := 0
var _result_gate_count := 0
var _result_gate_fallback_count := 0


func _show_result(message: String, status: String) -> void:
	_cancel_result_gate()
	# Identical authoritative prefix to the original coordinator. Do not await
	# animation before changing pace/status; only the modal presentation waits.
	_saved_pace = int((_flow.call("pacing_snapshot") as Dictionary).get("multiplier", 1))
	_flow.call("submit_intent", _flow.call("issue_intent", "ui.pacing.set", {"multiplier": 0}))
	_status = status
	_result_text.text = message
	_ensure_result_window()
	var surface := _combat_result_surface()
	if status == "completed" and _active_id == Catalog.FOURTH_CHAPTER_ID \
		and is_instance_valid(surface) and surface.has_method("chapter_result_pending_attack_ids"):
		_result_gate_ids = surface.call("chapter_result_pending_attack_ids") as Array[String]
	if _result_gate_ids.is_empty():
		_present_result_modal()
		return
	_result_gate_count += 1
	_result_gate_surface = surface
	surface.connect("combat_observatory_animation_finished", _on_result_gate_animation_finished)
	var generation := _result_gate_generation
	# Bounded fallback protects the player against a removed visual owner.
	_result_gate_timeout(generation)


func _combat_result_surface() -> Node:
	if not is_instance_valid(_screen):
		return null
	return _screen.get_node_or_null(
		"RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay/Margin/Rows/SurfaceHost/CombatSurface"
	)


func _on_result_gate_animation_finished(receipt_id: String, _evidence: Dictionary) -> void:
	if not _result_gate_ids.has(receipt_id):
		return
	_result_gate_ids.erase(receipt_id)
	if _result_gate_ids.is_empty():
		_disconnect_result_gate_surface()
		_present_after_result_hold(_result_gate_generation)


func _present_after_result_hold(generation: int) -> void:
	if not await _wait_gate_wall_seconds(RESULT_HOLD_SECONDS, generation):
		return
	if generation == _result_gate_generation and _status == "completed" \
		and is_inside_tree() and not is_queued_for_deletion():
		_present_result_modal()


func _result_gate_timeout(generation: int) -> void:
	if not await _wait_gate_wall_seconds(RESULT_GATE_TIMEOUT_SECONDS, generation):
		return
	if generation == _result_gate_generation and not _result_gate_ids.is_empty() \
		and is_inside_tree() and not is_queued_for_deletion():
		_result_gate_fallback_count += 1
		_cancel_result_gate()
		_present_result_modal()


func _present_result_modal() -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	_result_gate_popup_count += 1
	_backdrop.show()
	_result.show()
	_result_window.popup_centered_clamped(Vector2i(640, 420), 0.85)
	_result_window.grab_focus()
	(_result_buttons["retry"] as Button).grab_focus()


func _disconnect_result_gate_surface() -> void:
	if is_instance_valid(_result_gate_surface) and _result_gate_surface.is_connected(
		"combat_observatory_animation_finished", _on_result_gate_animation_finished
	):
		_result_gate_surface.disconnect("combat_observatory_animation_finished", _on_result_gate_animation_finished)
	_result_gate_surface = null


func _cancel_result_gate() -> void:
	_result_gate_generation += 1
	_result_gate_ids.clear()
	_disconnect_result_gate_surface()


func _continue() -> void:
	_cancel_result_gate()
	super._continue()


func _reset_objective_session() -> void:
	_cancel_result_gate()
	super._reset_objective_session()


func _fresh_chapters() -> void:
	_cancel_result_gate()
	super._fresh_chapters()


func _exit_tree() -> void:
	_cancel_result_gate()


func presentation_gate_snapshot() -> Dictionary:
	return {
		"pending_receipt_ids": _result_gate_ids.duplicate(),
		"generation": _result_gate_generation,
		"popup_count": _result_gate_popup_count,
		"gated_result_count": _result_gate_count,
		"fallback_count": _result_gate_fallback_count,
		"result_visible": is_instance_valid(_result_window) and _result_window.visible,
		"status": _status,
		"pause_before_presentation": true,
		"timeout_seconds": RESULT_GATE_TIMEOUT_SECONDS,
		"result_hold_seconds": RESULT_HOLD_SECONDS,
		"writes_damage_or_costs": false,
	}

func _wait_gate_wall_seconds(seconds: float, generation: int) -> bool:
	# A SceneTreeTimer created mid-frame consumes that frame's elapsed delta.
	# Use the monotonic wall deadline so a preceding long frame cannot shorten
	# the player's result reading time. No per-frame debug snapshot or polling.
	var deadline := Time.get_ticks_usec() + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < deadline:
		if generation != _result_gate_generation or not is_inside_tree() or is_queued_for_deletion():
			return false
		var remaining := float(deadline - Time.get_ticks_usec()) / 1000000.0
		await get_tree().create_timer(maxf(0.01, remaining), true, false, true).timeout
	return generation == _result_gate_generation and is_inside_tree() and not is_queued_for_deletion()

func _perform_fresh_chapters() -> void:
	# Retain the original fresh-world/earned-progress contract, but preserve
	# this declared candidate Main when its own chapter UI requests a retry.
	if not _fresh_chapters_pending or not is_inside_tree() or is_queued_for_deletion() or _active_id.is_empty():
		_fresh_chapters_pending = false
		return
	get_tree().root.set_meta(REOPEN_META, {"focus_chapter_id": _active_id, "focus_variant_id": _active_variant_id})
	var error := get_tree().change_scene_to_file(FEEDBACK_MAIN_PATH)
	if error != OK:
		_fresh_chapters_pending = false
		get_tree().root.remove_meta(REOPEN_META)
		_result_text.text = "无法返回章节选择，请继续当前对局。"

func _start_chapter(id: String, variant_id: String = "") -> void:
	if _status == "starting" or not bool(Progress.chapter_access(_progress, id).get("available", false)):
		_selector.call("finish_start_request", "该章节尚未解锁。")
		return
	var phase := str(_flow.call("runtime_phase"))
	if phase in ["settled", "failed"]:
		get_tree().root.set_meta(REOPEN_META, {"chapter_id": id, "variant_id": variant_id})
		if get_tree().change_scene_to_file(FEEDBACK_MAIN_PATH) != OK:
			get_tree().root.remove_meta(REOPEN_META)
			_selector.call("finish_start_request", "无法开始全新教学对局，请重试。")
		return
	super._start_chapter(id, variant_id)
