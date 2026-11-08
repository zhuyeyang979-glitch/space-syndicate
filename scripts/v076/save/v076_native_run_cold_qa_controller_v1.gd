extends "res://scripts/v076/save/v076_native_run_save_candidate_controller.gd"

## Explicit local instance binding. Store, authority import, UI and helpers are inherited.
const ColdQualification := preload("res://scripts/v076/save/v076_native_run_cold_qualification_v1.gd")
@export var expected_qualification_sha256 := ""

func _ready() -> void:
	if not is_instance_valid(_flow) or not _flow.has_signal("candidate_save_ready") or not _flow.has_method("candidate_restore_run"):
		_set_failure("candidate_save_composition_missing")
		return
	_flow.connect("candidate_save_ready", _on_candidate_save_ready)
	_flow.connect("candidate_save_operation_changed", _on_flow_save_operation_changed)
	_save_button.pressed.connect(_on_save_pressed)
	_load_button.pressed.connect(_on_load_pressed)
	_save_exists = FileAccess.file_exists(Store.SAVE_PATH)
	_source = ColdQualification.inspect_manifest(source_manifest_path, expected_qualification_sha256)
	if _source.get("accepted") != true:
		_set_failure(str(_source.get("reason_code", "candidate_source_binding_failed")))
	else:
		_operation["source_fingerprint"] = _source["source_fingerprint"]
		_status_label.text = "支持商品经济整局存读；保存请打开“菜单”。新局点“开始商品经济局”；标准旧经济、教学和战斗/私技能历史暂不支持。"
	_refresh_buttons()


func _on_save_pressed() -> void:
	if _save_button.disabled:
		return
	_source = ColdQualification.inspect_manifest(source_manifest_path, expected_qualification_sha256)
	if _source.get("accepted") != true:
		_set_failure(str(_source.get("reason_code", "candidate_source_binding_failed")))
		return
	_operation["operation"] = "save"
	_operation["status"] = "requested"
	_operation["source_fingerprint"] = _source["source_fingerprint"]
	_status_label.text = "正在完成当前 Tick；局面保存后暂停。已支付费用、AI行动与库存会保留。"
	var result := _flow.call("candidate_request_save", _source["source_fingerprint"]) as Dictionary
	if result.get("accepted") != true:
		_set_failure(str(result.get("reason_code", "candidate_save_request_rejected")))
	_refresh_buttons()


func _on_candidate_save_ready(bundle: Dictionary) -> void:
	_operation["status"] = "saving"
	var source := ColdQualification.inspect_manifest(source_manifest_path, expected_qualification_sha256)
	if source.get("accepted") != true or source.get("source_fingerprint") != _operation["source_fingerprint"]:
		_flow.call("candidate_finish_save", {"accepted": false, "reason_code": "candidate_source_changed_during_save"})
		_set_failure("candidate_source_changed_during_save")
		return
	var saved := _store.call("candidate_write_run", bundle, _operation["source_fingerprint"]) as Dictionary
	_flow.call("candidate_finish_save", saved)
	if saved.get("accepted") != true:
		_set_failure(str(saved.get("reason_code", saved.get("reason", "candidate_save_write_failed"))))
		return
	_save_exists = true
	var verified := _store.call("candidate_read_run", _operation["source_fingerprint"]) as Dictionary
	if verified.get("accepted") != true or not verified.get("bundle") is Dictionary \
			or var_to_bytes(verified["bundle"]) != var_to_bytes(bundle):
		_set_failure("candidate_saved_run_readback_mismatch")
		return
	_operation["status"] = "saved"
	_operation["reason_code"] = "candidate_same_run_file_saved"
	_operation["save_file_fingerprint"] = str(verified.get("file_fingerprint", ""))
	_operation["bundle_fingerprint"] = str(verified.get("bundle_fingerprint", ""))
	_operation["bytes"] = _file_byte_count(verified)
	_update_public_identity(bundle)
	_status_label.text = "当前局面已保存并暂停。可关闭游戏；重新打开本候选入口后点“读取存档”。继续操作请使用原速度按钮。"
	_refresh_buttons()


func _on_load_pressed() -> void:
	if _load_button.disabled:
		return
	_source = ColdQualification.inspect_manifest(source_manifest_path, expected_qualification_sha256)
	if _source.get("accepted") != true:
		_set_failure(str(_source.get("reason_code", "candidate_source_binding_failed")))
		return
	_operation["operation"] = "load"
	_operation["status"] = "restoring"
	_operation["source_fingerprint"] = _source["source_fingerprint"]
	_status_label.text = "正在校验并恢复同一局……"
	var loaded := _store.call("candidate_read_run", _source["source_fingerprint"]) as Dictionary
	if loaded.get("accepted") != true or not loaded.get("bundle") is Dictionary:
		_set_failure(str(loaded.get("reason_code", loaded.get("reason", "candidate_save_read_failed"))))
		return

	if is_instance_valid(_game_screen):
		_game_screen.visible = false
	var bundle := loaded["bundle"] as Dictionary
	var restored: Dictionary = await _flow.call("candidate_restore_run", bundle, _source["source_fingerprint"])
	if restored.get("accepted") != true:
		_set_failure(str(restored.get("reason_code", "candidate_same_run_restore_failed")))
		_status_label.text += " 请关闭并重新打开候选入口；当前失败局面保持隔离。"
		return
	# Close only menu presentation after every restored authority is valid.
	# The inherited close_to_table() would issue a new pacing intent.
	if not is_instance_valid(_menu) or not _menu.has_method("candidate_close_restored_paused_table"):
		_set_failure("candidate_restore_menu_surface_missing")
		_status_label.text += " 请关闭并重新打开候选入口；恢复局面仍保持暂停。"
		return
	var menu_closed: Dictionary = _menu.call("candidate_close_restored_paused_table") as Dictionary
	if menu_closed.get("accepted") != true:
		_set_failure(str(menu_closed.get("reason_code", "candidate_restore_menu_close_failed")))
		_status_label.text += " 请关闭并重新打开候选入口；恢复局面仍保持暂停。"
		return
	# Fresh Screen._ready leaves the embedded setup modal visible. Restore does
	# not replay new_game.start; close only its original display handler here.
	var start_closed: Dictionary = _candidate_close_restored_start_overlay()
	if start_closed.get("accepted") != true:
		_set_failure(str(start_closed.get("reason_code", "candidate_restore_start_overlay_close_failed")))
		_status_label.text += " 请关闭并重新打开候选入口；恢复局面仍保持暂停。"
		return
	if is_instance_valid(_game_screen):
		_game_screen.visible = true
	_operation["status"] = "restored"
	_operation["reason_code"] = "candidate_same_run_restored_paused"
	_operation["save_file_fingerprint"] = str(loaded.get("file_fingerprint", ""))
	_operation["bundle_fingerprint"] = str(loaded.get("bundle_fingerprint", ""))
	_operation["bytes"] = _file_byte_count(loaded)
	_operation["whole_run_resume"] = true
	_update_public_identity(bundle)
	_status_label.text = "已恢复同一局并暂停。库存、GDP、已支付仓库及本批费用锁已保留；点击原速度按钮继续。"
	_refresh_buttons()
