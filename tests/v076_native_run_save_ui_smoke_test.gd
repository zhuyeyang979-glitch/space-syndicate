extends SceneTree

const CandidateMain := preload("res://scenes/candidates/V076NativeEconomicSaveMain.tscn")
var _checks := 0
var _failures: Array[String] = []
var _candidate: Node

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_candidate = CandidateMain.instantiate()
	root.add_child(_candidate)
	for index in range(5):
		await process_frame
	var flow: Node = _candidate.get_node("V075RuntimeComposition")
	var owner: Node = flow.get_node("V075RuntimeOwner")
	var combat: Node = flow.get_node("V075CombatRuntimeOwner")
	var ui: Node = _candidate.get_node("NativeRunSaveCandidate")
	_expect(flow.get_script().resource_path == "res://scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd", "candidate flow wired")
	_expect(owner.get_script().resource_path == "res://scripts/v076/save/v076_native_economic_run_owner_candidate.gd", "candidate owner wired")
	_expect(combat.get_script().resource_path == "res://scripts/v076/save/v076_native_economic_combat_save_candidate.gd", "candidate combat wired")
	_expect(str(flow.call("runtime_phase")) == "idle", "idle scene has no running game")
	if not ui.has_method("candidate_operation_snapshot") or not bool(flow.get("_composition_ready")):
		_expect(false, "candidate composition must finish without missing save UI")
		_candidate.queue_free()
		quit(1)
		return
	var operation: Dictionary = ui.call("candidate_operation_snapshot")
	_expect(operation.get("status") == "idle", "source closure accepted on candidate ready")
	_expect(str(operation.get("source_fingerprint", "")).length() == 64, "closed source fingerprint exists")
	_expect(operation.get("whole_run_resume") == false, "idle UI does not claim resumed run")
	_expect(operation.get("private_authority_in_ui") == false, "operation has no private ledger")
	var save: Button = ui.get_node("CanvasLayer/SavePanel/Margin/Rows/Buttons/SaveCandidateButton")
	var load_button: Button = ui.get_node("CanvasLayer/SavePanel/Margin/Rows/Buttons/LoadCandidateButton")
	_expect(save.disabled, "saving unavailable before new run")
	_expect(load_button.disabled, "fresh isolated profile has no save to load")
	var panel: Control = ui.get_node("CanvasLayer/SavePanel")
	for dimensions in [Vector2i(1600, 960), Vector2i(1280, 800)]:
		root.size = dimensions
		for index in range(3):
			await process_frame
		var pixel_rect: Rect2 = root.get_final_transform() * panel.get_global_rect()
		_expect(root.get_visible_rect().encloses(panel.get_global_rect()), "save controls within logical viewport " + str(dimensions))
		_expect(Rect2(Vector2.ZERO, Vector2(root.size)).encloses(pixel_rect), "save controls within actual window pixels " + str(dimensions))
		print("NATIVE_SAVE_UI_BOUNDS " + JSON.stringify({"requested_window": str(dimensions), "actual_window": str(root.size), "logical_viewport": str(root.get_visible_rect()), "panel_logical": str(panel.get_global_rect()), "panel_pixels": str(pixel_rect)}))
	_expect(save.text == "保存局面" and load_button.text == "读取存档", "player save load entries in Chinese")
	_candidate.queue_free()
	for index in range(3):
		await process_frame
	print("NATIVE_RUN_SAVE_UI_SMOKE " + JSON.stringify({"checks": _checks, "failures": _failures, "natural_gameplay": false, "whole_run_restore": false, "visual_acceptance": false}))
	quit(0 if _failures.is_empty() else 1)

func _expect(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(description)
		print("FAIL: " + description)