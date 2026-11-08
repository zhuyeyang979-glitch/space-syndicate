extends "res://tests/v076_natural_local_army_initial_pause_ready_capture.gd"

# E-only source draft. A failed native completion is observed after its suffix;
# these comparisons are reconstructed from detached entry fields, not a witness.
const WD_MARKER := "V076_NATURAL_MILITARY_WITNESS_DIAGNOSTIC_ONLY"
const WD_PARENT_SHA := "1295130B50FFE86ED2B3F78C07F266F766FA65880770C65A9800A268D1CBB9EC"
const WD_MISSION_CORE := preload("res://scripts/v075/military/v075_military_mission_core.gd")
const WD_CARD_REGISTRY := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
var _wd_captured := false


func _finish() -> void:
	if not _finished and not _failures.is_empty() and not _wd_captured:
		_wd_captured = true
		var diagnostic := _wd_read_current_local_entry()
		var reference := {"classification": "DIAGNOSTIC_ONLY", "diagnostic_state": diagnostic.get("diagnostic_state"),
			"submission_id": diagnostic.get("submission_id", ""), "blocker": diagnostic.get("blocker", ""),
			"capturesAfterNativeSuffix": true, "readOnlyNativeGetters": true, "noAuthorityWrites": true}
		if not _capture_root.is_empty() and _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
			var path := _capture_root.path_join("military-witness-mission-binding-diagnostic.json")
			var expected := JSON.stringify(_json_safe(diagnostic), "\t") + "\n"
			if expected.to_utf8_buffer().size() <= MAX_REPORT_BYTES:
				_write_json_evidence(path, diagnostic)
				var read := FileAccess.open(path, FileAccess.READ)
				reference["path"] = path
				reference["sha256"] = FileAccess.get_sha256(path).to_upper()
				reference["complete_byte_readback_equal"] = read != null and read.get_as_text() == expected
			else:
				reference["persistence_blocker"] = "diagnostic exceeds the unchanged parent report-byte bound"
		else:
			reference["persistence_blocker"] = "the parent's validated current E evidence root is unavailable"
		_x_recovery["military_witness_mission_binding_diagnostic"] = reference
		print("%s|classification=DIAGNOSTIC_ONLY|state=%s|submission=%s" % [WD_MARKER, str(diagnostic.get("diagnostic_state", "BLOCKED")), str(diagnostic.get("submission_id", ""))])
	await super._finish()


func _wd_read_current_local_entry() -> Dictionary:
	var out := {"schema": "V076NativeLocalMilitaryMissionBindingDiagnosticV1", "classification": "DIAGNOSTIC_ONLY",
		"diagnostic_state": "BLOCKED", "capturesAfterNativeSuffix": true, "readOnlyNativeGetters": true,
		"noAuthorityWrites": true, "build_completed_called": false, "replayed_intents": 0,
		"wall_msec": Time.get_ticks_msec() - _started_msec, "original_failures": _failures.duplicate(),
		"expected_parent_sha256": WD_PARENT_SHA, "leaf_sha256": FileAccess.get_sha256(get_script().resource_path).to_upper(),
		"comparison_source": "raw_native_completion_entry; reconstructed comparisons are not a stored witness",
		"getter_copy_protection": "Kernel.domain_state:761-762 duplicate(true); InputOwner completed getters:1193-1215 filtered duplicate(true)"}
	if FileAccess.get_sha256("res://tests/v076_natural_local_army_initial_pause_ready_capture.gd").to_upper() != WD_PARENT_SHA:
		return _wd_blocked(out, "the actual inherited initial-Pause source does not match the frozen 001 binding")
	if not is_instance_valid(_application) or not is_instance_valid(_flow) or not is_instance_valid(_runtime) or not is_instance_valid(_screen):
		return _wd_blocked(out, "actual Main/Flow/Runtime/Screen is unavailable")
	if _screen.get("_v075_flow") != _flow or _flow.get("_runtime_owner") != _runtime or not _runtime.has_method("v076_chapter_military_witness_context"):
		return _wd_blocked(out, "actual production owner/view binding or native context getter is unavailable")
	var input_owner := _flow.get("_v076_private_direct_action_owner") as Node
	var kernel := _flow.get("_v076_kernel") as Node
	if not is_instance_valid(input_owner) or not is_instance_valid(kernel) or input_owner.get("_kernel") != kernel or input_owner.get("_facility_damage_intent_owner") != _runtime:
		return _wd_blocked(out, "actual native InputOwner/Kernel/Runtime dependency binding is invalid")
	if input_owner.get_script() != load("res://scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd") or kernel.get_script() != load("res://scripts/v076/simulation/v076_deterministic_kernel.gd"):
		return _wd_blocked(out, "actual native component scripts are different")
	if not input_owner.has_method("completed_local_military_chapter_capture_diagnostic") or not input_owner.has_method("completed_local_military_chapter_witness") or not kernel.has_method("domain_state"):
		return _wd_blocked(out, "required native read-only getter is missing")
	var context_value: Variant = _runtime.call("v076_chapter_military_witness_context")
	var screen_value: Variant = _screen.get("_v075_snapshot")
	if not context_value is Dictionary or not screen_value is Dictionary:
		return _wd_blocked(out, "actual owner context or published viewer shape is unknown")
	var context := context_value as Dictionary
	var actor := str(_runtime.call("local_player_id"))
	var viewer := str((screen_value as Dictionary).get("viewer_id", ""))
	var match_id := str(_runtime.get("_match_id"))
	if context.get("chapter_id") != "chapter.04.first_military_assault" or actor.is_empty() or actor != viewer or actor != context.get("local_player_id") or match_id.is_empty() or match_id != context.get("match_id"):
		return _wd_blocked(out, "actual current local viewer/chapter/match context is not verified")
	out["actual_context"] = context.duplicate(true)
	out["actual_local_viewer_id"] = viewer
	out["native_input_owner_instance_id"] = input_owner.get_instance_id()
	out["native_kernel_instance_id"] = kernel.get_instance_id()
	var gui_id := _fourth_active_gui_intent_id
	var request_value: Variant = _fourth_gui_military_requests.get(gui_id)
	if gui_id.is_empty() or not request_value is Dictionary:
		return _wd_blocked(out, "no current actual GUI military intent/request is retained")
	var request := request_value as Dictionary
	if request.get("actual_gui_intent_id") != gui_id or request.get("match_id") != match_id or request.get("actual_local_actor_id") != actor:
		return _wd_blocked(out, "the selected GUI request is not this actual local match/actor")
	var native_id := "v076.production.military." + gui_id
	out["submission_id"] = native_id
	out["actual_gui_request"] = request.duplicate(true)
	var stored_diagnostic: Variant = input_owner.call("completed_local_military_chapter_capture_diagnostic", native_id)
	var stored_witness: Variant = input_owner.call("completed_local_military_chapter_witness", native_id)
	if not stored_diagnostic is Dictionary or not stored_witness is Dictionary:
		return _wd_blocked(out, "native completed getter returned an unknown shape")
	out["stored_capture_diagnostic"] = (stored_diagnostic as Dictionary).duplicate(true)
	out["stored_witness"] = (stored_witness as Dictionary).duplicate(true)
	out["stored_witness_is_empty"] = (stored_witness as Dictionary).is_empty()
	# This is the sole raw read: public native getter -> detached domain -> one ID.
	# No private ledger reflection, full domain dump, build or settlement call.
	var domain_value: Variant = kernel.call("domain_state", "future.private_direct_action_input")
	if not domain_value is Dictionary or not (domain_value as Dictionary).get("submission_ledger") is Dictionary:
		return _wd_blocked(out, "detached native domain/ledger shape is unknown")
	var entry_value: Variant = ((domain_value as Dictionary).get("submission_ledger") as Dictionary).get(native_id)
	if not entry_value is Dictionary or (entry_value as Dictionary).is_empty():
		return _wd_blocked(out, "the current local native submission entry is absent or has unknown shape")
	var entry := entry_value as Dictionary
	if entry.get("submission_id") != native_id or entry.get("actor_id") != actor or entry.get("action_kind") != "MILITARY":
		return _wd_blocked(out, "native entry identity/actor/action is not the requested current local military action")
	if not entry.get("root_payload") is Dictionary or not (entry.get("root_payload") as Dictionary).get("action_payload") is Dictionary or not entry.get("mission_receipt") is Dictionary:
		return _wd_blocked(out, "native root/action/mission receipt shape is unknown")
	var action := (entry.get("root_payload") as Dictionary).get("action_payload") as Dictionary
	if not action.get("mission_lock") is Dictionary or not action.get("catalog_card_id") is String:
		return _wd_blocked(out, "native mission lock/catalog card shape is unknown")
	var lock := action.get("mission_lock") as Dictionary
	var mission := entry.get("mission_receipt") as Dictionary
	if lock.is_empty() or mission.is_empty():
		return _wd_blocked(out, "current native completion has an empty lock or mission receipt")
	if not mission.get("allocated_damage_total", 0) is int:
		return _wd_blocked(out, "native allocated_damage_total has an unknown numeric shape")
	out["immutable_root_intake_proof"] = _wd_original_root_proof(kernel, entry, actor, native_id)
	var definition := WD_CARD_REGISTRY.definition(str(action.get("catalog_card_id", "")))
	if definition.is_empty() or not definition.get("card_type") is String or not definition.get("level") is int:
		return _wd_blocked(out, "native catalog_card_id cannot resolve a known card definition")
	var raw := {}
	for field: String in ["submission_id", "actor_id", "action_kind", "phase", "request_fingerprint", "root_command_id", "root_payload_fingerprint", "root_authority_sequence", "intake_tick", "arrival_tick", "execution_tick", "withdrawal_ready_tick", "execution_count", "withdrawal_intent_count", "transition_order", "last_transition_fingerprint"]:
		raw[field] = entry.get(field)
	raw["root_payload"] = {"action_payload": {"catalog_card_id": action.get("catalog_card_id"), "mission_lock": lock.duplicate(true)}}
	raw["mission_receipt"] = mission.duplicate(true) # Includes reason_code/outcome and all damage details.
	out["raw_native_completion_entry"] = raw
	var reports := {"mission_lock": WD_MISSION_CORE.mission_lock_validation_report(lock),
		"mission_receipt": WD_MISSION_CORE.receipt_validation_report(mission),
		"lifecycle_intents": WD_MISSION_CORE.lifecycle_intents_validation_report(mission)}
	out["mission_core_reports"] = reports
	var card_id := str(lock.get("card_instance_id", ""))
	var native_source_id := "unit.military.%s.rank_%d" % [str(definition.get("card_type", "")).trim_prefix("military."), int(definition.get("level", 0))]
	out["raw_comparison_context"] = {"owner_id": actor, "card_id": card_id, "catalog_card_id": action.get("catalog_card_id"), "native_source_card_id": native_source_id,
		"origin": "same raw entry fields used by build_completed; no witness was built or re-signed"}
	var predicates: Array[Dictionary] = []
	for item in [[115, "mission_lock"], [116, "mission_receipt"], [117, "lifecycle_intents"]]:
		var report := reports[str(item[1])] as Dictionary
		predicates.append(_wd_predicate(int(item[0]), "MissionCore.%s.valid" % str(item[1]), report.get("valid", false), "bool ==", "true", true, bool(report.get("valid", false))))
	for pair in [[118, "lock", "owner_player_id", actor, "actual_context.local_player_id"], [118, "mission", "owner_player_id", actor, "actual_context.local_player_id"], [119, "lock", "card_instance_id", card_id, "raw_comparison_context.card_id"], [119, "mission", "card_instance_id", card_id, "raw_comparison_context.card_id"], [120, "lock", "card_definition_id", native_source_id, "raw_comparison_context.native_source_card_id"]]:
		var field_source: Dictionary = lock if str(pair[1]) == "lock" else mission
		var left: Variant = field_source.get(str(pair[2]), "")
		predicates.append(_wd_predicate(int(pair[0]), "%s.%s" % [str(pair[1]), str(pair[2])], left, "str ==", str(pair[4]), pair[3], str(left) == str(pair[3])))
	for pair in [[121, "lock", "card_rank", 1], [121, "lock", "task_kind", "assault_region"], [121, "mission", "task_kind", "assault_region"], [122, "mission", "outcome", "resolved"], [122, "mission", "mission_state_after", "withdrawn"]]:
		var field_source: Dictionary = lock if str(pair[1]) == "lock" else mission
		var left: Variant = field_source.get(str(pair[2]))
		predicates.append(_wd_predicate(int(pair[0]), "%s.%s" % [str(pair[1]), str(pair[2])], left, "==", "literal", pair[3], left == pair[3]))
	var damage_value: Variant = mission.get("allocated_damage_total", 0)
	predicates.append(_wd_predicate(123, "mission.allocated_damage_total", damage_value, "int >", "0", 0, int(damage_value) > 0))
	for pair in [[124, "lock_fingerprint", "lock_fingerprint"], [125, "mission_id", "mission_id"], [126, "target_region_id", "target_region_id"], [127, "expected_region_revision", "target_region_revision"]]:
		var left: Variant = mission.get(str(pair[1]))
		var right: Variant = lock.get(str(pair[2]))
		predicates.append(_wd_predicate(int(pair[0]), "mission.%s" % str(pair[1]), left, "==", "lock.%s" % str(pair[2]), right, left == right))
	out["reconstructed_mission_binding_predicates"] = predicates
	out["diagnostic_state"] = "CAPTURED"
	return out


func _wd_original_root_proof(kernel: Node, entry: Dictionary, actor: String, native_id: String) -> Dictionary:
	var proof := {"diagnostic_state": "BLOCKED", "getter": "Kernel.root_commands:769; detached sorted deep copies",
		"entry_root_command_id": entry.get("root_command_id"), "matching_root_command_count": 0,
		"only_matching_local_command_exported": true}
	if not kernel.has_method("root_commands") or not entry.get("root_command_id") is String:
		return _wd_blocked(proof, "native original-root getter or entry root ID is unavailable")
	var commands_value: Variant = kernel.call("root_commands")
	if not commands_value is Array:
		return _wd_blocked(proof, "native original-root getter shape is unknown")
	var selected: Dictionary = {}
	for value in commands_value as Array:
		if value is Dictionary and (value as Dictionary).get("command_id") == entry.get("root_command_id"):
			proof["matching_root_command_count"] = int(proof["matching_root_command_count"]) + 1
			selected = value as Dictionary
	if int(proof["matching_root_command_count"]) != 1 or selected.get("domain_id") != "future.private_direct_action_input" or selected.get("command_type") != "intake_private_direct_action" or selected.get("actor_id") != actor or not selected.get("payload") is Dictionary:
		return _wd_blocked(proof, "original root command is not unique and bound to the actual local intake")
	var payload := selected.get("payload") as Dictionary
	if payload.get("submission_id") != native_id or payload.get("actor_id") != actor or payload.get("action_kind") != "MILITARY" or not payload.get("action_payload") is Dictionary or not (payload.get("action_payload") as Dictionary).get("mission_lock") is Dictionary:
		return _wd_blocked(proof, "the unique original root payload is not this local military submission")
	var original_lock := (payload.get("action_payload") as Dictionary).get("mission_lock") as Dictionary
	var current_payload := entry.get("root_payload") as Dictionary
	var current_lock := (current_payload.get("action_payload") as Dictionary).get("mission_lock") as Dictionary
	proof["diagnostic_state"] = "CAPTURED"
	proof["original_root_command"] = {"command_id": selected.get("command_id"), "domain_id": selected.get("domain_id"), "command_type": selected.get("command_type"), "actor_id": selected.get("actor_id"), "payload_sha256": selected.get("payload_sha256"), "payload": payload.duplicate(true)}
	proof["root_id_source_actor_submission_are_local"] = true
	proof["original_root_payload_bytes_equal_entry_root_payload"] = var_to_bytes(payload) == var_to_bytes(current_payload)
	proof["original_root_lock_bytes_equal_entry_lock"] = var_to_bytes(original_lock) == var_to_bytes(current_lock)
	return proof


func _wd_predicate(line: int, left_path: String, left: Variant, operator: String, right_path: String, right: Variant, passed: bool) -> Dictionary:
	return {"witness_source": "scripts/v076/chapter/v076_military_chapter_witness.gd", "line": line,
		"left_path": left_path, "left_raw_value": left, "left_variant_type": typeof(left), "operator": operator,
		"right_path": right_path, "right_raw_value": right, "right_variant_type": typeof(right), "passed": passed,
		"comparison_is_reconstructed_from_raw_entry": true, "comparison_is_stored_witness": false}


func _wd_blocked(out: Dictionary, reason: String) -> Dictionary:
	out["diagnostic_state"] = "BLOCKED"
	out["blocker"] = reason
	return out
