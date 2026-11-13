extends "res://scripts/runtime/menu_lifecycle_application_flow_controller.gd"

## Candidate menu copy only; original actions and availability remain inherited.
func _root_lobby_snapshot() -> Dictionary:
	var data := super._root_lobby_snapshot()
	data["title"] = "太空辛迪加 · 战斗反馈"
	data["title_tooltip"] = "战斗反馈候选；沿用原规则与章节进度。"
	data["tooltip"] = "战斗反馈候选：教学、自由新局与资料库。章节进度自动保存；本局不支持中途存档。"
	data["status"] = "战斗反馈候选｜章节进度自动保存"
	data["status_tooltip"] = "军队战斗仍有严重卡顿，流畅度尚未达标。"
	data["planet_title"] = "战斗反馈试玩"
	data["planet_hint"] = "教学章节 · 军队攻防与群岛经济"
	for entry in data.get("actions", []):
		if entry is Dictionary and entry.get("id") == "tutorial_chapters":
			entry["detail"] = "继续已解锁的章节，或重玩已完成的章节"
	var utilities: Array = []
	for entry in data.get("utilities", []):
		if entry is Dictionary and entry.get("id") != "load_run":
			utilities.append(entry)
	data["utilities"] = utilities
	return data


func _refresh_run_save_state() -> void:
	var overlay := _menu_overlay()
	if overlay == null:
		return
	if _load_run_button != null:
		_load_run_button.disabled = true
	overlay.set_run_save_summary("章节完成进度自动保存；本局不支持中途存档。经济续档请从统一选择页进入商品经济候选。")
