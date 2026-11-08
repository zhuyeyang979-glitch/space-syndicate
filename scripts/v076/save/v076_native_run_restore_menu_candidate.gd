extends "res://scripts/runtime/menu_lifecycle_application_flow_controller.gd"
## Candidate-only presentation close after a fully restored, paused economic run.
## Never issues a pacing intent or transfers earned Kernel elapsed credit.
const CandidateSourceGuard := preload("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
const CANDIDATE_FLOW_PATH := "res://scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd"
const CREDIT_FIELDS := ["pending_elapsed_us", "gated_pending_elapsed_us", "decision_held_elapsed_us", "save_held_elapsed_us", "save_held_gated_elapsed_us", "total_earned_elapsed_us"]

func _pause_v075_pacing() -> void:
	# A staged or failed import must not allocate an intent from a late menu open.
	# Normal intent IDs remain owned by Flow; no cursor or clock is rewritten.
	var flow: Node = _v075_application_flow()
	if is_instance_valid(flow) and flow.has_method("candidate_pause_snapshot"):
		var pause: Dictionary = flow.call("candidate_pause_snapshot") as Dictionary
		if pause.get("restore_poisoned") == true or pause.get("restore_staging") == true:
			return
	super._pause_v075_pacing()

func candidate_close_restored_paused_table() -> Dictionary:
	var flow: Node = _v075_application_flow()
	var parent: Node = get_parent()
	var overlay: SpaceSyndicateMenuOverlay = _menu_overlay()
	if parent == null or not CandidateSourceGuard.native_save_main_identity_valid(parent) or flow == null or flow.get_parent() != parent or overlay == null:
		return _candidate_menu_result(false, "candidate_restore_menu_binding_invalid")
	var flow_script: Script = flow.get_script() as Script
	if flow_script == null or flow_script.resource_path != CANDIDATE_FLOW_PATH or not flow.has_method("candidate_pause_snapshot"):
		return _candidate_menu_result(false, "candidate_restore_menu_flow_invalid")
	var before: Dictionary = flow.call("candidate_pause_snapshot") as Dictionary
	var pacing: Dictionary = flow.call("pacing_snapshot") as Dictionary
	if before.get("save_paused") != true or before.get("restore_poisoned") != false or before.get("restore_staging") != false or before.get("save_requested") != false or before.get("runtime_phase") != "submission" or pacing.get("effective_multiplier") != 0:
		return _candidate_menu_result(false, "candidate_restore_menu_requires_paused_submission")
	var before_credit: Dictionary = _candidate_credit_projection(before)
	if before_credit.size() != CREDIT_FIELDS.size():
		return _candidate_menu_result(false, "candidate_restore_menu_credit_invalid")
	# The inherited close_to_table() resumes pacing; do not call it here.
	# Menu pause ownership is presentation state, separate from Flow save pause.
	overlay.visible = false
	overlay.set_body_text("", false)
	overlay.clear_preview()
	_v075_pause_depth = 0
	_close_count += 1
	_last_shell_kind = &"table"
	var after: Dictionary = flow.call("candidate_pause_snapshot") as Dictionary
	var after_pacing: Dictionary = flow.call("pacing_snapshot") as Dictionary
	if var_to_bytes(before_credit) != var_to_bytes(_candidate_credit_projection(after)) or after.get("save_paused") != true or after_pacing.get("effective_multiplier") != 0:
		return _candidate_menu_result(false, "candidate_restore_menu_elapsed_changed")
	return _candidate_menu_result(true, "candidate_restored_paused_menu_closed")

func _candidate_credit_projection(state: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for field in CREDIT_FIELDS:
		var value: Variant = state.get(field)
		if typeof(value) != TYPE_INT or value < 0:
			return {}
		result[field] = value
	return result

func _candidate_menu_result(accepted: bool, reason: String) -> Dictionary:
	return {"accepted": accepted, "reason_code": reason, "changes_rules": false,
		"new_intent_issued": false, "clock_resumed": false,
		"menu_visible": is_menu_visible(), "menu_pause_depth": _v075_pause_depth}


func _root_lobby_snapshot() -> Dictionary:
	var data := super._root_lobby_snapshot()
	data["tooltip"] = "商品经济候选：新局、经济同局存读与资料库。"
	data["status"] = "商品经济｜支持经济局存读"
	data["planet_title"] = "商品经济试玩"
	data["planet_hint"] = "生产｜消费｜库存｜同局存读"
	var utilities: Array = []
	for original in data.get("utilities", []):
		if not original is Dictionary:
			continue
		var entry: Dictionary = original.duplicate(true)
		# One genuine IO control remains in the candidate's existing SavePanel.
		if entry.get("id") == "load_run":
			continue
		if entry.get("id") == "new_run_commodity_candidate":
			entry["label"] = "开始商品经济局"
			if not bool(entry.get("disabled", false)):
				entry["tooltip"] = "真实商品产销、仓储与物流；支持未发生战斗或私技能的经济整局存读。保存后暂停；重新打开本入口点“读取存档”。终局仍按设施、资产和座位比较。"
		utilities.append(entry)
	data["utilities"] = utilities
	return data


func _refresh_run_save_state() -> void:
	# Override the inherited v075 New Game Only wording for this candidate only.
	# No legacy Coordinator inspection or alternative restore path is introduced.
	var overlay := _menu_overlay()
	if overlay == null:
		return
	if _load_run_button != null:
		_load_run_button.disabled = true
	overlay.set_run_save_summary("存档：本经济候选支持同局存读；标准旧经济、教学练习和战斗历史暂不支持。保存后暂停，重开本入口读取。")