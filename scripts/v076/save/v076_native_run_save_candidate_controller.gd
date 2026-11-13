extends Node

# Editable player-facing candidate UI, isolated from standard Main/defaults.
# This controller owns IO and operation feedback, never gameplay resolution.
const Store := preload("res://scripts/v076/save/v076_native_run_file_store_candidate.gd")
const SourceGuard := preload("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
@export var application_flow_path: NodePath
@export var menu_lifecycle_path: NodePath
@export var game_screen_path: NodePath
@export_file("*.json") var source_manifest_path := "res://data/v076/native_run_candidate_sources.json"
@onready var _flow: Node = get_node_or_null(application_flow_path)
@onready var _menu := get_node_or_null(menu_lifecycle_path) as MenuLifecycleApplicationFlowController
@onready var _game_screen: Control = get_node_or_null(game_screen_path) as Control
@onready var _save_button: Button = $CanvasLayer/SavePanel/Margin/Rows/Buttons/SaveCandidateButton
@onready var _load_button: Button = $CanvasLayer/SavePanel/Margin/Rows/Buttons/LoadCandidateButton
@onready var _save_panel: Control = $CanvasLayer/SavePanel
@onready var _coach_root: Control = _game_screen.get_node_or_null("V073PlaytestCoachMarks/CoachRoot") as Control
@onready var _status_label: Label = $CanvasLayer/SavePanel/Margin/Rows/SaveStatusLabel
@onready var _candidate_ruleset_label: Label = _game_screen.get_node_or_null("RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/TitleStack/RulesetLabel") as Label
@onready var _candidate_setup_subtitle: Label = _game_screen.get_node_or_null("OverlayLayer/StartOverlay/Center/Panel/Margin/Rows/Subtitle") as Label
@onready var _candidate_setup_mode: Label = _game_screen.get_node_or_null("OverlayLayer/StartOverlay/Center/Panel/Margin/Rows/Mode") as Label
@onready var _candidate_persistence_notice: Label = _game_screen.get_node_or_null("OverlayLayer/StartOverlay/Center/Panel/Margin/Rows/PersistenceNotice") as Label
@onready var _candidate_economic_mode: OptionButton = _game_screen.get_node_or_null("OverlayLayer/StartOverlay/Center/Panel/Margin/Rows/PlayerButtons/V074SettingsStack/StandardEconomicModeRow/StandardEconomicModeOption") as OptionButton
@onready var _candidate_economic_hint: Label = _game_screen.get_node_or_null("OverlayLayer/StartOverlay/Center/Panel/Margin/Rows/PlayerButtons/V074SettingsStack/StandardEconomicModeHint") as Label
@onready var _candidate_menu_button: Button = _game_screen.get_node_or_null("RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton") as Button
var _store: RefCounted = Store.new()
var _source: Dictionary = {}
var _operation := {"schema": "V076NativeRunSaveOperationV1", "operation": "",
	"status": "idle", "reason_code": "", "source_fingerprint": "",
	"save_file_fingerprint": "", "bundle_fingerprint": "", "bytes": 0,
	"match_id": "", "batch_index": 0, "current_tick": 0,
	"whole_run_resume": false, "private_authority_in_ui": false}
var _last_button_state := ""
var _ui_refresh_elapsed := 0.0
var _save_exists := false



func _ready() -> void:
	if not is_instance_valid(_flow) or not _flow.has_signal("candidate_save_ready") or not _flow.has_method("candidate_restore_run"):
		_set_failure("candidate_save_composition_missing")
		return
	_flow.connect("candidate_save_ready", _on_candidate_save_ready)
	_flow.connect("candidate_save_operation_changed", _on_flow_save_operation_changed)
	_save_button.pressed.connect(_on_save_pressed)
	_load_button.pressed.connect(_on_load_pressed)
	if is_instance_valid(_menu):
		_menu.quit_confirmation_visibility_changed.connect(_refresh_buttons)
	_save_exists = FileAccess.file_exists(Store.SAVE_PATH)
	_source = SourceGuard.inspect_manifest(source_manifest_path)
	if _source.get("accepted") != true:
		_set_failure(str(_source.get("reason_code", "candidate_source_binding_failed")))
	else:
		_operation["source_fingerprint"] = _source["source_fingerprint"]
		_status_label.text = "支持商品经济整局存读；保存请打开“菜单”。新局点“开始商品经济局”；标准旧经济、教学和战斗/私技能历史暂不支持。"
	_refresh_buttons()


func _process(delta: float) -> void:
	_ui_refresh_elapsed += delta
	if _ui_refresh_elapsed >= 0.25:
		_ui_refresh_elapsed = 0.0
		_refresh_buttons()


func _refresh_buttons() -> void:
	_refresh_candidate_ui_copy()
	if not is_instance_valid(_flow):
		_save_button.disabled = true
		_load_button.disabled = true
		return
	var phase := str(_flow.call("runtime_phase"))
	var quit_confirmation_visible := _quit_confirmation_is_open()
	_refresh_panel_visibility(phase, quit_confirmation_visible)
	var pause := _flow.call("candidate_pause_snapshot") as Dictionary
	var busy := str(_operation["status"]) in ["requested", "saving", "restoring"]
	var source_valid: bool = _source.get("accepted") == true
	var poisoned: bool = pause.get("restore_poisoned") == true
	var operation_unavailable := busy or not source_valid or poisoned or quit_confirmation_visible
	var save_reason := str(_flow.call("candidate_save_eligibility_reason")) if _flow.has_method("candidate_save_eligibility_reason") else ""
	var signature := "%s|%s|%s|%s" % [phase, str(operation_unavailable), str(_save_exists), save_reason]
	if signature == _last_button_state:
		return
	_last_button_state = signature
	_save_button.disabled = operation_unavailable or phase != "submission" or not save_reason.is_empty()
	_load_button.disabled = operation_unavailable or phase != "idle" or not _save_exists
	_save_button.tooltip_text = (
		_player_reason(save_reason) if phase == "submission" and save_reason == "candidate_native_standard_run_required"
		else "在行动阶段保存当前同一局。完成已开始的 Tick 后保存并暂停；AI已锁定的行动与费用会保留。"
	)
	_load_button.tooltip_text = "关闭游戏后重新打开本候选入口，再读取同一局。活跃对局中不会覆盖当前局面。"


func _quit_confirmation_is_open() -> bool:
	return is_instance_valid(_menu) and _menu.is_quit_confirmation_visible()


func _refresh_panel_visibility(phase: String, quit_confirmation_visible: bool) -> void:
	# Use the existing idle/menu dock only; never place Save UI over supply cards.
	# This changes presentation visibility, not pause ownership or save boundaries.
	var menu_visible := is_instance_valid(_menu) and _menu.is_menu_visible()
	var coach_visible := is_instance_valid(_coach_root) and _coach_root.is_visible_in_tree()
	var should_show := (phase == "idle" or menu_visible) and not coach_visible and not quit_confirmation_visible
	if _save_panel.visible != should_show:
		_save_panel.visible = should_show


func _refresh_candidate_ui_copy() -> void:
	# Read only cached scene-owned UI controls on the existing 0.25s refresh.
	# The original standard/warehouse screen scripts and authority remain intact.
	_set_candidate_label_text(_candidate_ruleset_label, "v0.7.5 · 经济存读：菜单")
	_set_candidate_label_text(_candidate_setup_subtitle, "V0.7.5 · 商品经济存读候选")
	_set_candidate_label_text(_candidate_setup_mode, "新局设置 · 读取存档请回主菜单")
	var economic_selected := is_instance_valid(_candidate_economic_mode) and _candidate_economic_mode.selected == 1
	_set_candidate_label_text(_candidate_persistence_notice,
		"商品经济支持同局存读；教学、战斗/私技能历史暂不支持。" if economic_selected else
		"旧标准经济不支持存读；请选择真实商品经济（候选）。")
	if economic_selected:
		_set_candidate_label_text(_candidate_economic_hint, "同局存读：菜单｜全场设施行动达到目标后结算；按设施→资产→座位判胜。")
		_set_candidate_ui_tooltip(_candidate_economic_hint, "商品产销、仓储与物流可保存在同一经济局；菜单内保存后暂停，重开本候选读取。战斗/私技能历史暂不支持；GDP不直接判胜。")
	_set_candidate_ui_tooltip(_candidate_menu_button, "打开菜单：保存当前经济局、设置、规则、资料库或退出。存档仅支持本候选的经济同局。")


func _set_candidate_label_text(label: Label, value: String) -> void:
	if is_instance_valid(label) and label.text != value:
		label.text = value


func _set_candidate_ui_tooltip(control: Control, value: String) -> void:
	if is_instance_valid(control) and control.tooltip_text != value:
		control.tooltip_text = value

func _on_save_pressed() -> void:
	if _save_button.disabled or _quit_confirmation_is_open():
		return
	_source = SourceGuard.inspect_manifest(source_manifest_path)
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
	var source := SourceGuard.inspect_manifest(source_manifest_path)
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
	if _load_button.disabled or _quit_confirmation_is_open():
		return
	_source = SourceGuard.inspect_manifest(source_manifest_path)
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
	if is_instance_valid(_game_screen) and _game_screen.has_method("_show_toast"):
		_game_screen.call("_show_toast", "已恢复同一局并暂停。点击 1×、2× 或 4× 继续。", true)


func _candidate_close_restored_start_overlay() -> Dictionary:
	if not is_instance_valid(_game_screen) or not is_instance_valid(_flow) or not _flow.has_method("candidate_pause_snapshot") or not _flow.has_method("pacing_snapshot"):
		return {"accepted": false, "reason_code": "candidate_restore_start_overlay_binding_invalid"}
	# These scene-owned unique nodes are the ones used by the original V073
	# display handler (345-348); no alternative setup surface is constructed.
	var overlay: Control = _game_screen.get_node_or_null(NodePath("%StartOverlay")) as Control
	var close_button: BaseButton = _game_screen.get_node_or_null(NodePath("%StartOverlayClose")) as BaseButton
	if not is_instance_valid(overlay) or not is_instance_valid(close_button) or not _game_screen.is_ancestor_of(overlay) or not overlay.is_ancestor_of(close_button):
		return {"accepted": false, "reason_code": "candidate_restore_start_overlay_nodes_missing"}
	if close_button.get_signal_connection_list(&"pressed").is_empty():
		return {"accepted": false, "reason_code": "candidate_restore_start_overlay_close_handler_missing"}
	var before_pause: Dictionary = _flow.call("candidate_pause_snapshot") as Dictionary
	var before_pacing: Dictionary = _flow.call("pacing_snapshot") as Dictionary
	if before_pause.get("save_paused") != true or before_pause.get("restore_poisoned") != false or before_pause.get("restore_staging") != false or before_pause.get("runtime_phase") != "submission" or before_pacing.get("effective_multiplier") != 0:
		return {"accepted": false, "reason_code": "candidate_restore_start_overlay_requires_paused_submission"}
	if overlay.visible:
		# Invoke the existing display close, which hides this modal and refreshes
		# public coach/marker context. This is product restoration, not a claimed
		# physical user click or a replay of the original New Game intent.
		close_button.pressed.emit()
	if overlay.visible:
		return {"accepted": false, "reason_code": "candidate_restore_start_overlay_still_visible"}
	var after_pause: Dictionary = _flow.call("candidate_pause_snapshot") as Dictionary
	var after_pacing: Dictionary = _flow.call("pacing_snapshot") as Dictionary
	if var_to_bytes(before_pause) != var_to_bytes(after_pause) or after_pacing.get("multiplier") != before_pacing.get("multiplier") or after_pacing.get("effective_multiplier") != 0:
		return {"accepted": false, "reason_code": "candidate_restore_start_overlay_clock_changed"}
	return {"accepted": true, "reason_code": "candidate_restored_start_overlay_closed",
		"start_overlay_hidden": true, "flow_pause_state_unchanged": true,
		"uses_existing_display_handler": true, "issues_new_game_intent": false}

func _update_public_identity(bundle: Dictionary) -> void:
	# Expose identifiers and cursor only. Never expose another seat's ledger,
	# hand, anonymous source, queue contents, hidden order or the saved bundle.
	var owner_state: Variant = bundle.get("owner_state", {})
	var identity: Variant = owner_state.get("identity", {}) if owner_state is Dictionary else {}
	_operation["match_id"] = str(identity.get("match_id", "")) if identity is Dictionary else ""
	var kernel: Variant = bundle.get("kernel_snapshot", {})
	_operation["current_tick"] = int(kernel.get("current_tick", 0)) if kernel is Dictionary else 0
	# Owner candidate identifies its original batch without reconstructing it.
	var state: Variant = owner_state.get("lifecycle", {}) if owner_state is Dictionary else {}
	_operation["batch_index"] = int(state.get("batch_number", 0)) if state is Dictionary else 0


func _on_flow_save_operation_changed(receipt: Dictionary) -> void:
	if receipt.get("accepted") == false:
		_set_failure(str(receipt.get("reason_code", receipt.get("reason", "candidate_save_boundary_rejected"))))


func _set_failure(reason: String) -> void:
	_operation["status"] = "failed"
	_operation["reason_code"] = reason
	_status_label.text = _player_reason(reason)
	_refresh_buttons()


func _player_reason(reason: String) -> String:
	if reason == "section_envelope_context_invalid":
		return "存档版本或完整性检查未通过。请保留旧档并使用对应候选版本；当前局面未被替换。"
	if reason.begins_with("candidate_source_"):
		return "候选版本与存档来源未能验证。请保留原存档，使用对应版本的本机候选入口。"
	if reason in ["candidate_native_standard_run_required", "candidate_save_requires_submission_phase"]:
		return "请在“开始商品经济局”进入的行动阶段保存；标准旧经济与教学关不支持此候选存档。"
	if "combat" in reason or "military" in reason or "monster" in reason or "private_action" in reason:
		return "当前候选尚不支持含战斗或私技能历史的整局存档。本局可继续玩，原存档保持不变。"
	if "pending" in reason or "boundary" in reason or "transaction" in reason:
		return "当前行动仍在结清或呈现，请等待完成后再保存。当前局面未被清除。"
	if "source_fingerprint" in reason:
		return "存档属于另一候选版本；为避免错账，未覆盖当前局面。"
	if "limit" in reason or "size" in reason:
		return "存档超过候选支持的体量，本次未写入。原存档已保留。"
	if "native_install" in reason:
		return "商品配置的目标、库存预留或费用锁未能验证。当前局面保持不变，原存档已保留。"
	if "path" in reason or "open" in reason or "write" in reason or "install" in reason:
		return "E盘存档写入或回读未完成。请保留原存档，检查候选入口的空间检查结果。"
	if "shape" in reason or "invalid" in reason or "hash" in reason or "fingerprint" in reason:
		return "存档完整性或规则状态校验未通过；当前局面未被替换，原存档已保留。"
	if "local_submission" in reason or "terminal" in reason:
		return "请在本批行动尚未锁定且未进入终局前保存。"
	return "保存或读取未完成，原存档已保留。请关闭并重新打开对应的候选入口。"


func _file_byte_count(receipt: Dictionary) -> int:
	var bytes: Variant = receipt.get("bytes")
	return (bytes as PackedByteArray).size() if bytes is PackedByteArray else 0


func candidate_operation_snapshot() -> Dictionary:
	return _operation.duplicate(true)
