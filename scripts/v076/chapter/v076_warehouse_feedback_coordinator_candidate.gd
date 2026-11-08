extends "res://scripts/v076/chapter/v076_chapter_coordinator.gd"
## Isolated inherited Main: existing contracts, Progress, intents and pauses.
## Only the readonly overlay and two fresh-scene targets differ.
const FeedbackOverlayScene := preload("res://scenes/ui/v076/V076WarehousePracticeFeedbackReadOnlyCandidate.tscn")
const FEEDBACK_MAIN_PATH := "res://scenes/candidates/V076WarehouseFeedbackMain.tscn"

func _ensure_warehouse_practice_readonly_overlay() -> void:
	if is_instance_valid(_warehouse_practice_overlay):
		return
	_warehouse_practice_overlay = FeedbackOverlayScene.instantiate() as Control
	_warehouse_practice_overlay.name = "WarehousePracticeReadOnlyOverlay"
	var goal_parent := _goal_text.get_parent()
	goal_parent.add_child(_warehouse_practice_overlay)
	goal_parent.move_child(_warehouse_practice_overlay, 0)
	_goal_text.hide()
	_warehouse_practice_overlay.call("configure", _flow, self)

func _start_chapter(id: String, variant_id: String = "") -> void:
	# Keep the parent's access/start guard before its settled-table replacement.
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
	# Idle/start contract validation and original typed UI intent stay in parent.
	super._start_chapter(id, variant_id)

func _perform_fresh_chapters() -> void:
	# _fresh_chapters keeps the original deferred Window input-dispatch fence.
	if not _fresh_chapters_pending or not is_inside_tree() or is_queued_for_deletion() or _active_id.is_empty():
		_fresh_chapters_pending = false
		return
	get_tree().root.set_meta(REOPEN_META, {"focus_chapter_id": _active_id, "focus_variant_id": _active_variant_id})
	var error := get_tree().change_scene_to_file(FEEDBACK_MAIN_PATH)
	if error != OK:
		_fresh_chapters_pending = false
		get_tree().root.remove_meta(REOPEN_META)
		_result_text.text = "无法返回章节选择，请继续当前对局。"
