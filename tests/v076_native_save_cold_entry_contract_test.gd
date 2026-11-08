extends SceneTree
## Negative entry contract only. Never requests Save, writes a bundle, restores,
## refreshes source qualification, or changes production scene identity.
const COMPOSITION := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const CANDIDATE_MAIN := preload("res://scenes/candidates/V076NativeEconomicSaveMain.tscn")
const CANDIDATE_FLOW := preload("res://scripts/v076/save/v076_native_economic_run_save_flow_candidate.gd")
const CANDIDATE_OWNER := preload("res://scripts/v076/save/v076_native_economic_run_owner_candidate.gd")
const CANDIDATE_COMBAT := preload("res://scripts/v076/save/v076_native_economic_combat_save_candidate.gd")
const SOURCE_GUARD := preload("res://scripts/v076/save/v076_native_run_source_binding_guard_candidate.gd")
const UI3 := "res://data/v076/native_run_candidate_sources_ui_v3.json"
const SAVE_PATH := "user://native_run_candidate/run-v1.save"
const PAUSE_COMPONENT_STATE_CODEC := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
var checks: Array = []

func _init() -> void:
	call_deferred("_run")

func _check(name: String, accepted: bool) -> void:
	checks.append({"name": name, "accepted": accepted})

func _run() -> void:
	var profile := ProjectSettings.globalize_path("user://").replace("\\", "/")
	_check("fresh_isolated_E_profile", profile.to_lower().begins_with("e:/spacesyndicatedata/profiles/"))
	_check("no_save_before_test", not FileAccess.file_exists(SAVE_PATH))
	if not profile.to_lower().begins_with("e:/spacesyndicatedata/profiles/") or FileAccess.file_exists(SAVE_PATH):
		_finish({}, {})
		return
	var temporary_parent := Node.new()
	var standalone: Node = COMPOSITION.instantiate()
	standalone.set_script(CANDIDATE_FLOW)
	standalone.get_node("V075RuntimeOwner").set_script(CANDIDATE_OWNER)
	standalone.get_node("V075CombatRuntimeOwner").set_script(CANDIDATE_COMBAT)
	temporary_parent.add_child(standalone)
	_check("standalone_not_given_candidate_scene_identity", temporary_parent.scene_file_path.is_empty())
	_check("standalone_retains_kernel", standalone.has_node("V076DeterministicKernel"))
	_check("standalone_retains_production_adapter", standalone.has_node("V076V075ProductionAdapterV1"))
	_check("standalone_retains_private_action_owner", standalone.has_node("V076PrivateDirectActionInputOwnerV1"))
	var rejected: Dictionary = standalone.get_node("V075RuntimeOwner").call("bind_v076_projection_publication_port", standalone)
	_check("standalone_identity_guard_rejects", rejected.get("accepted") == false and rejected.get("reason_code") == "projection_port_identity_invalid")
	temporary_parent.free()
	var application: Node = CANDIDATE_MAIN.instantiate()
	root.add_child(application)
	current_scene = application
	await process_frame
	var controller: Node = application.get_node("NativeRunSaveCandidate")
	var flow: Node = application.get_node("V075RuntimeComposition")
	var owner: Node = flow.get_node("V075RuntimeOwner")
	_check("actual_candidate_main_scene_identity", application.scene_file_path == "res://scenes/candidates/V076NativeEconomicSaveMain.tscn")
	_check("candidate_composition_ready", flow.get("_composition_ready") == true)
	var bound: Dictionary = owner.call("bind_v076_projection_publication_port", flow)
	_check("unchanged_candidate_identity_is_accepted", bound.get("accepted") == true)
	_check("original_controller_and_manifest_retained", controller.get_script().resource_path == "res://scripts/v076/save/v076_native_run_save_candidate_controller.gd" and controller.get("source_manifest_path") == UI3)
	var source: Dictionary = SOURCE_GUARD.inspect_manifest(UI3)
	var operation: Dictionary = controller.get("_operation").duplicate(true)
	_check("original_source_guard_rejects_current_bytes", source.get("accepted") == false and source.get("reason_code") == "candidate_source_file_hash_mismatch")
	_check("actual_controller_holds_candidate", operation.get("status") == "failed" and operation.get("reason_code") == "candidate_source_file_hash_mismatch")
	_check("controller_remains_connected_to_save_ready", flow.is_connected("candidate_save_ready", Callable(controller, "_on_candidate_save_ready")))
	var buttons: Node = controller.get_node("CanvasLayer/SavePanel/Margin/Rows/Buttons")
	_check("actual_save_and_load_buttons_disabled", buttons.get_node("SaveCandidateButton").get("disabled") == true and buttons.get_node("LoadCandidateButton").get("disabled") == true)
	_check("no_game_started", flow.call("runtime_phase") == "idle")
	_check("no_save_after_test", not FileAccess.file_exists(SAVE_PATH))
	var pause_components := _run_pause_component_contract()
	_check("isolated_native_pause_component_contract", pause_components.get("failure_count") == 0)
	print("NATIVE_SAVE_PACING_COMPONENT_REPORT|" + JSON.stringify(pause_components))
	_check("no_save_after_component_contract", not FileAccess.file_exists(SAVE_PATH))
	application.queue_free()
	await process_frame
	current_scene = null
	_finish(rejected, {"source_guard": source, "controller_operation": operation, "valid_scene_identity_bind": bound})

func _finish(rejected: Dictionary, actual: Dictionary) -> void:
	var failed := 0
	for check in checks:
		if check.get("accepted") != true:
			failed += 1
	var report := {"schema": "V076NativeSaveColdEntryContractV1", "status": "ENTRY_HOLD_CONFIRMED" if failed == 0 else "FAIL", "checks": checks, "failed": failed, "standalone_identity_result": rejected, "actual_candidate": actual, "save_requested": false, "file_store_write_called": false, "positive_disk_save": "NOT_RUN", "cold_process_restore": "NOT_RUN", "source_binding_verified": false, "candidate_ui_e2e_qualified": false, "default_save_continue_enabled": false}
	print("NATIVE_SAVE_COLD_ENTRY_REPORT|" + JSON.stringify(report))
	print("NATIVE_SAVE_COLD_ENTRY_COMPLETE|checks=%d|failed=%d|positive_disk_save=NOT_RUN|cold_process_restore=NOT_RUN" % [checks.size(), failed])
	quit(0 if failed == 0 else 1)

# Additional isolated component checks. These do not start a game, request Save,
# configure/replace a Kernel, refresh a manifest, restore or assert disk acceptance.
# The real CandidateMain/Flow/Owner/Kernel are instantiated. Only test-local pause
# credits/guard states are seeded; no process frame occurs inside a comparison.
func _pause_component_fixture() -> Dictionary:
	var app: Node = CANDIDATE_MAIN.instantiate()
	root.add_child(app)
	app.process_mode = Node.PROCESS_MODE_DISABLED
	var flow: Node = app.get_node("V075RuntimeComposition")
	var owner: Node = flow.get_node("V075RuntimeOwner")
	var kernel: Node = flow.get_node("V076DeterministicKernel")
	var identity: Dictionary = kernel.call("authority_clock_identity_snapshot")
	var idle: bool = owner.call("phase") == "idle" and str(owner.get("_match_id")).is_empty() \
		and identity.get("configured") == false and identity.get("domain_count") == 0 and identity.get("current_tick") == 0
	var events := {"pace": [], "receipt": [], "save_ready": []}
	flow.connect("pacing_state_changed", func(value: Dictionary) -> void: events["pace"].append(value.duplicate(true)))
	flow.connect("receipt_ready", func(value: Dictionary) -> void: events["receipt"].append(value.duplicate(true)))
	flow.connect("candidate_save_ready", func(value: Dictionary) -> void: events["save_ready"].append(value.duplicate(true)))
	return {"app": app, "flow": flow, "owner": owner, "kernel": kernel, "events": events,
		"ready": flow.get("_composition_ready") == true and owner.get_script() == CANDIDATE_OWNER
			and flow.get_script() == CANDIDATE_FLOW and kernel.has_method("capture_snapshot") and idle,
		"observed_idle": idle, "kernel_identity": identity}

func _pause_component_intent(id: String, multiplier: Variant) -> Dictionary:
	return {"schema": "V075ApplicationIntentV1", "intent_id": id,
		"intent_kind": "ui.pacing.set", "parameters": {"multiplier": multiplier}}

func _pause_component_prepare(fixture: Dictionary) -> bool:
	if not fixture["ready"]:
		return false
	var flow: Node = fixture["flow"]
	var owner: Node = fixture["owner"]
	# First let the original application and real Owner apply Pause. No owner or
	# Kernel is substituted and no fake acknowledgement is manufactured.
	flow.set("_candidate_save_paused", false)
	var result: Dictionary = flow.call("submit_intent", _pause_component_intent("pause.component.prepare", 0))
	if result.get("accepted") != true or result.get("reason_code") != "playtest_pace_applied" \
			or owner.call("playtest_pace_multiplier") != 0:
		return false
	flow.set("_v076_pending_elapsed_us", 1300)
	flow.set("_v076_gated_pending_elapsed_us", 300)
	flow.set("_v076_decision_held_elapsed_us", 1700)
	flow.set("_v076_projection_barrier_elapsed_us", 1900)
	flow.set("_candidate_save_held_elapsed_us", 2300)
	flow.set("_candidate_save_held_gated_elapsed_us", 700)
	flow.set("_candidate_save_paused", true)
	fixture["events"]["pace"].clear()
	fixture["events"]["receipt"].clear()
	fixture["events"]["save_ready"].clear()
	return flow.get("_playtest_pace_multiplier") == 0 and flow.get("_effective_playtest_pace_multiplier") == 0

# Snapshot every script-owned field on the real object graph, not just the
# candidate_pause_snapshot projection. Objects retain exact identity; scripted
# RefCounted domain owners are followed, as are script-owned Node references.
# Native engine internals are identity-only, except RNG seed/state are explicit.
# Callable captures are represented by identity/hash; the manual helper status is
# also read below. This is an idle component state, not an economic-match proof.
func _pause_component_value(value: Variant, queue: Array, queued: Dictionary) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var pairs: Array = []
			for key in value:
				pairs.append([_pause_component_value(key, queue, queued), _pause_component_value(value[key], queue, queued)])
			return ["dictionary", pairs]
		TYPE_ARRAY:
			var items: Array = []
			for item in value:
				items.append(_pause_component_value(item, queue, queued))
			return ["array", value.get_typed_builtin(), str(value.get_typed_class_name()),
				_pause_component_value(value.get_typed_script(), queue, queued), items]
		TYPE_OBJECT:
			if not is_instance_valid(value):
				return ["object", 0]
			if value is RandomNumberGenerator:
				return ["rng", value.get_instance_id(), value.seed, value.state]
			var script: Variant = value.get_script()
			var object_id: int = value.get_instance_id()
			if script is GDScript:
				if not queued.has(object_id):
					queued[object_id] = true
					queue.append(value)
				return ["script_object", object_id, script.resource_path]
			return ["native_object_identity", value.get_class(), object_id]
		TYPE_CALLABLE:
			return ["callable", value.get_object_id(), str(value.get_method()), value.hash()]
		TYPE_SIGNAL:
			return ["signal", value.get_object_id(), str(value.get_name())]
		_:
			return [typeof(value), var_to_bytes(value)]

func _pause_component_graph(seeds: Array) -> Dictionary:
	var queue: Array = []
	var queued: Dictionary = {}
	var seed_ids: Array = []
	for object: Object in seeds:
		seed_ids.append(object.get_instance_id())
		queued[object.get_instance_id()] = true
		queue.append(object)
	var nodes: Dictionary = {}
	var cursor := 0
	var field_count := 0
	while cursor < queue.size() and cursor < 4096:
		var object: Object = queue[cursor]
		cursor += 1
		var names: Array[String] = []
		for property: Dictionary in object.get_property_list():
			if (int(property.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
				names.append(str(property["name"]))
		names.sort()
		var fields: Dictionary = {}
		for name: String in names:
			fields[name] = _pause_component_value(object.get(name), queue, queued)
			field_count += 1
		var script: Script = object.get_script()
		nodes[str(object.get_instance_id())] = {"script": script.resource_path, "fields": fields}
	return {"complete": cursor == queue.size(), "seed_ids": seed_ids, "nodes": nodes, "field_count": field_count}

func _pause_component_kernel(fixture: Dictionary) -> Dictionary:
	var kernel: Node = fixture["kernel"]
	var result: Dictionary = kernel.call("capture_snapshot")
	var raw := _pause_component_graph([kernel])
	var raw_row: Dictionary = raw["nodes"].get(str(kernel.get_instance_id()), {}) as Dictionary
	var raw_fields: Dictionary = raw_row.get("fields", {}) as Dictionary
	var missing: Array = []
	for name: String in ["_configured", "_root_seed", "_current_tick", "_elapsed_remainder_us",
		"_next_authority_sequence", "_domain_handlers", "_domain_states", "_domain_rngs",
		"_pending_commands", "_root_commands", "_derived_commands", "_execution_log", "_world_time",
		"_tick_consumer_active", "_tick_consumer_pending", "_required_tick_consumer", "_world_consumer_failure"]:
		if not raw_fields.has(name):
			missing.append(name)
	var valid: bool = result.get("accepted") == true and result.get("snapshot") is Dictionary \
		and not result["snapshot"].is_empty() and typeof(result["snapshot"].get("schema_version")) == TYPE_INT \
		and result["snapshot"]["schema_version"] == 2 and result["snapshot"].get("tick_rate_hz") == 20 \
		and result["snapshot"].get("tick_duration_us") == 50000 and result["snapshot"].get("current_tick") == 0 \
		and not result["snapshot"].has("world_time") and typeof(result.get("snapshot_sha256")) == TYPE_STRING \
		and result["snapshot_sha256"].length() == 64 and result["snapshot_sha256"].is_valid_hex_number(false) \
		and raw["complete"] and raw["nodes"].size() == 1 and missing.is_empty()
	if valid:
		valid = result["snapshot_sha256"] == PAUSE_COMPONENT_STATE_CODEC.fingerprint(result["snapshot"])
	return {"valid": valid, "capture": result.duplicate(true), "raw": raw, "missing_raw_fields": missing}

func _pause_component_pause_values(flow: Node) -> Dictionary:
	var names := ["_candidate_genesis_parameters", "_candidate_save_requested", "_candidate_save_emitted",
		"_candidate_save_source_fingerprint", "_candidate_save_paused", "_candidate_save_held_elapsed_us",
		"_candidate_save_held_gated_elapsed_us", "_candidate_resume_multiplier", "_candidate_restore_poisoned",
		"_candidate_restore_staging", "_candidate_pause_transfer_witness",
		"_v076_pending_elapsed_us", "_v076_gated_pending_elapsed_us", "_v076_decision_held_elapsed_us",
		"_v076_projection_barrier_elapsed_us", "_playtest_pace_multiplier",
		"_effective_playtest_pace_multiplier", "_playtest_pace_change_count", "_fast_forward_active"]
	var result: Dictionary = {}
	var properties: Dictionary = {}
	for property: Dictionary in flow.get_property_list():
		properties[str(property["name"])] = true
	for name: String in names:
		if not properties.has(name):
			return {"missing_property": name}
		var value: Variant = flow.get(name)
		result[name] = value.duplicate(true) if value is Dictionary or value is Array else value
	result["total_earned"] = flow.call("_candidate_total_elapsed_us")
	result["total_gated"] = flow.get("_v076_gated_pending_elapsed_us") + flow.get("_candidate_save_held_gated_elapsed_us")
	return result

func _pause_component_positive(fixture: Dictionary, multiplier: Variant, id: String) -> Dictionary:
	var flow: Node = fixture["flow"]
	var before := _pause_component_pause_values(flow)
	var kernel_before := _pause_component_kernel(fixture)
	var result: Dictionary = flow.call("submit_intent", _pause_component_intent(id, multiplier))
	var after := _pause_component_pause_values(flow)
	var kernel_after := _pause_component_kernel(fixture)
	var release: bool = int(multiplier) > 0
	var correct: bool = result.get("accepted") == true and result.get("reason_code") == "playtest_pace_applied" \
		and before.size() > 2 and not before.has("missing_property") and not after.has("missing_property") \
		and after["_playtest_pace_multiplier"] == int(multiplier) and after["_effective_playtest_pace_multiplier"] == int(multiplier) \
		and fixture["owner"].call("playtest_pace_multiplier") == int(multiplier) \
		and after["_playtest_pace_change_count"] == before["_playtest_pace_change_count"] + 1 \
		and after["total_earned"] == before["total_earned"] and after["total_gated"] == before["total_gated"] \
		and after["_v076_pending_elapsed_us"] == before["_v076_pending_elapsed_us"] + (before["_candidate_save_held_elapsed_us"] if release else 0) \
		and after["_v076_gated_pending_elapsed_us"] == before["_v076_gated_pending_elapsed_us"] + (before["_candidate_save_held_gated_elapsed_us"] if release else 0) \
		and after["_candidate_save_held_elapsed_us"] == (0 if release else before["_candidate_save_held_elapsed_us"]) \
		and after["_candidate_save_held_gated_elapsed_us"] == (0 if release else before["_candidate_save_held_gated_elapsed_us"]) \
		and after["_candidate_save_paused"] == (false if release else before["_candidate_save_paused"]) \
		and fixture["events"]["pace"].size() == 1 and fixture["events"]["receipt"].size() == 1 \
		and fixture["events"]["save_ready"].is_empty() and kernel_before["valid"] and kernel_after["valid"] \
		and kernel_before["raw"]["complete"] and kernel_after["raw"]["complete"] \
		and var_to_bytes(kernel_before) == var_to_bytes(kernel_after)
	return {"pass": correct, "multiplier_type": typeof(multiplier), "multiplier": multiplier,
		"result": result, "before": before, "after": after,
		"kernel_equal": var_to_bytes(kernel_before) == var_to_bytes(kernel_after)}

func _pause_component_rejection(kind: String) -> Dictionary:
	var fixture := _pause_component_fixture()
	var control := {"pass": false}
	if _pause_component_prepare(fixture):
		control = _pause_component_positive(fixture, 1, "pause.component.control." + kind)
	# A failed positive can never become a passing negative.
	if control.get("pass") != true or not _pause_component_prepare(fixture):
		fixture["app"].free()
		return {"case": kind, "pass": false, "positive_control": control, "error": "same_fixture_control_failed"}
	var flow: Node = fixture["flow"]
	var intent := _pause_component_intent("pause.component.reject." + kind, 1)
	var expected := ""
	var published := true
	match kind:
		"empty_id":
			intent["intent_id"] = ""
			expected = "typed_intent_identity_invalid"
		"missing_id":
			intent.erase("intent_id")
			expected = "typed_intent_identity_invalid"
		"whitespace_id":
			intent["intent_id"] = "   "
			expected = "typed_intent_identity_invalid"
		"parameters_not_dictionary":
			intent["parameters"] = []
			expected = "typed_intent_identity_invalid"
		"manual_fault_guard":
			flow.set("_v076_manual_macro_fault", "component_only_fault_guard")
			expected = "manual_macro_failed_requires_review"
		"failed_genesis_guard":
			flow.set("_v076_failed_genesis_hold_reason", "component_only_genesis_guard")
			expected = "v076_failed_genesis_requires_review"
		"composition_not_ready":
			flow.set("_composition_ready", false)
			expected = "v075_runtime_composition_not_ready"
		"invalid_multiplier":
			intent["parameters"]["multiplier"] = 3
			expected = "playtest_pace_multiplier_invalid"
		"missing_multiplier":
			intent["parameters"].erase("multiplier")
			expected = "playtest_pace_multiplier_invalid"
		"new_game_in_progress":
			flow.set("_new_game_transaction_in_progress", true)
			expected = "v075_new_game_transaction_in_progress"
		"restore_poisoned":
			flow.set("_candidate_restore_poisoned", true)
			expected = "candidate_restore_failed_requires_fresh_scene"
		"restore_staging":
			flow.set("_candidate_restore_staging", true)
			expected = "candidate_same_run_restore_in_progress"
			published = false
		"save_requested":
			flow.set("_candidate_save_requested", true)
			expected = "candidate_save_waiting_for_safe_boundary"
		"fast_forward_ui_gate":
			intent["intent_kind"] = "ui.pacing.fast_forward_next_decision"
			intent["parameters"] = {}
			expected = "fast_forward_human_surface_open"
		"fast_forward_idle_match":
			intent["intent_kind"] = "ui.pacing.fast_forward_next_decision"
			intent["parameters"] = {"ui_gate_attested": true, "human_confirmation_open": false,
				"purchase_confirmation_open": false, "target_selection_open": false,
				"coach_open": false, "combat_intervention_open": false}
			expected = "fast_forward_match_not_started"
	var before := _pause_component_graph([flow, fixture["owner"], fixture["kernel"]])
	var required_before := _pause_component_required_fields(before, fixture)
	var pause_before := _pause_component_pause_values(flow)
	var kernel_before := _pause_component_kernel(fixture)
	var macro_before: Dictionary = fixture["owner"].call("manual_macro_boundary_snapshot")
	var receipt: Dictionary = flow.call("submit_intent", intent)
	var after := _pause_component_graph([flow, fixture["owner"], fixture["kernel"]])
	var required_after := _pause_component_required_fields(after, fixture)
	var pause_after := _pause_component_pause_values(flow)
	var kernel_after := _pause_component_kernel(fixture)
	var macro_after: Dictionary = fixture["owner"].call("manual_macro_boundary_snapshot")
	var expected_graph: Dictionary = before.duplicate(true)
	if published:
		# Preserve the full graph: replace only the exact original receipt field
		# with the actual returned typed rejection; never drop FIFO/counters.
		expected_graph["nodes"][str(flow.get_instance_id())]["fields"]["_last_receipt"] = _pause_component_value(receipt, [], {})
	var passed: bool = not expected.is_empty() and receipt.get("accepted") == false \
		and receipt.get("reason_code") == expected and before["complete"] and after["complete"] \
		and required_before["pass"] and required_after["pass"] \
		and before["field_count"] > 100 and before["nodes"].has(str(fixture["owner"].get_instance_id())) \
		and before["nodes"].has(str(fixture["kernel"].get_instance_id())) \
		and var_to_bytes(expected_graph) == var_to_bytes(after) \
		and var_to_bytes(pause_before) == var_to_bytes(pause_after) \
		and kernel_before["valid"] and kernel_after["valid"] and var_to_bytes(kernel_before) == var_to_bytes(kernel_after) \
		and var_to_bytes(macro_before) == var_to_bytes(macro_after) and macro_before.get("active") == false \
		and fixture["events"]["pace"].is_empty() and fixture["events"]["save_ready"].is_empty() \
		and fixture["events"]["receipt"].size() == (1 if published else 0)
	if published and fixture["events"]["receipt"].size() == 1:
		passed = passed and var_to_bytes(fixture["events"]["receipt"][0]) == var_to_bytes(receipt)
	fixture["app"].free()
	return {"case": kind, "pass": passed, "positive_control": control, "exact_reason": expected,
		"receipt": receipt, "raw_graph_equal_to_exact_expected": var_to_bytes(expected_graph) == var_to_bytes(after),
		"raw_script_field_count": before["field_count"], "raw_script_object_count": before["nodes"].size(),
		"required_before": required_before, "required_after": required_after,
		"pause_before": pause_before, "pause_after": pause_after, "kernel_equal": var_to_bytes(kernel_before) == var_to_bytes(kernel_after)}

func _pause_component_boundary(kind: String) -> Dictionary:
	var fixture := _pause_component_fixture()
	var prepared := _pause_component_prepare(fixture)
	var flow: Node = fixture["flow"]
	var clean_reason: String = flow.call("_candidate_complete_boundary_reason")
	var installed := false
	match kind:
		"active_macro":
			flow.set("_v076_manual_macro_active", true)
			installed = flow.get("_v076_manual_macro_active") == true
		"projection_fault":
			flow.set("_v076_projection_barrier_fault", "component_only_publication_fault")
			installed = flow.get("_v076_projection_barrier_fault") == "component_only_publication_fault"
		"publication_fifo":
			# The first real a10e run exposed an untyped fixture assignment.
			# Use the declared property type, then verify actual installed bytes.
			var pending_fifo: Array[Dictionary] = [{"kind": "receipt", "payload": {}}]
			flow.set("_v076_projection_fifo", pending_fifo)
			var actual_fifo: Variant = flow.get("_v076_projection_fifo")
			installed = actual_fifo is Array and actual_fifo.get_typed_builtin() == TYPE_DICTIONARY \
				and actual_fifo.size() == 1 and var_to_bytes(actual_fifo) == var_to_bytes(pending_fifo)
	var before := _pause_component_graph([flow, fixture["owner"], fixture["kernel"]])
	var required_before := _pause_component_required_fields(before, fixture)
	var actual_reason: String = flow.call("_candidate_complete_boundary_reason")
	var after := _pause_component_graph([flow, fixture["owner"], fixture["kernel"]])
	var required_after := _pause_component_required_fields(after, fixture)
	var passed: bool = prepared and installed and clean_reason == "save_requires_unresolved_submission_phase" \
		and actual_reason == "candidate_publication_pending" and before["complete"] and after["complete"] \
		and required_before["pass"] and required_after["pass"] \
		and var_to_bytes(before) == var_to_bytes(after) and fixture["events"]["save_ready"].is_empty()
	fixture["app"].free()
	return {"case": "save_boundary_" + kind, "pass": passed, "clean_idle_owner_reason": clean_reason,
		"test_guard_installed_and_read_back": installed, "required_before": required_before,
		"required_after": required_after, "guard_reason": actual_reason,
		"scope": "READ_ONLY_BOUNDARY_PREDICATE_NO_SAVE_ADMISSION"}

func _run_pause_component_contract() -> Dictionary:
	var rows: Array = []
	for multiplier: Variant in [0, 1, 2, 4, 1.0]:
		var fixture := _pause_component_fixture()
		var row := {"pass": false, "error": "prepare_failed"}
		if _pause_component_prepare(fixture):
			row = _pause_component_positive(fixture, multiplier, "pause.component.positive")
		row["case"] = "applied_pace_%s_type_%s" % [str(multiplier), str(typeof(multiplier))]
		rows.append(row)
		if int(multiplier) > 0:
			var repeat := {"pass": false, "error": "positive_control_failed"}
			if row.get("pass") == true:
				fixture["events"]["pace"].clear()
				fixture["events"]["receipt"].clear()
				repeat = _pause_component_positive(fixture, multiplier, "pause.component.repeat")
			repeat["case"] = "no_duplicate_credit_%s_type_%s" % [str(multiplier), str(typeof(multiplier))]
			rows.append(repeat)
		fixture["app"].free()
	for kind: String in ["empty_id", "missing_id", "whitespace_id", "parameters_not_dictionary",
		"manual_fault_guard", "failed_genesis_guard", "composition_not_ready", "invalid_multiplier",
		"missing_multiplier", "new_game_in_progress", "restore_poisoned", "restore_staging",
		"save_requested", "fast_forward_ui_gate", "fast_forward_idle_match"]:
		rows.append(_pause_component_rejection(kind))
	rows.append(_pause_component_buffered_transport())
	for kind: String in ["active_macro", "projection_fault", "publication_fifo"]:
		rows.append(_pause_component_boundary(kind))
	var failed := 0
	for row: Dictionary in rows:
		if row.get("pass") != true:
			failed += 1
	return {"schema": "V076NativeSavePauseComponentContractV1",
		"scope": "SYNTHETIC_IN_MEMORY_NATIVE_FLOW_PACING_ONLY_NOT_RESTORE_ADMISSION",
		"status": "PASS" if failed == 0 else "FAIL", "case_count": rows.size(), "failure_count": failed, "cases": rows,
		"real_parent_submit_intent": true, "real_candidate_override": true, "real_owner_and_kernel": true,
		"kernel_ack_fabricated": false, "source_manifest_replaced": false,
		"match_started": false, "save_requested": false, "file_store_write_called": false,
		"positive_disk_save": "NOT_RUN", "cold_process_restore": "NOT_RUN",
		"source_binding_verified": false, "default_save_continue_enabled": false,
		"not_covered": ["Native exact identity excludes bounded UI/military pacing-buffer branches",
			"real Owner cannot reject a valid0/1/2/4 multiplier",
			"positive fast-forward requires an actual started match without a human decision",
			"manual-active transport is synthetic, not actual Native helper admission",
			"no economic match, disk Save, source successor qualification or restore claimed"],
		"raw_capture_limits": "All transitive GDScript fields and object identities; RNG seed/state explicit; native engine internals and Callable captures are not serialized. Complete Kernel snapshot and manual-helper status are separately compared."}

# UNEXECUTED supplemental component helper; append to the existing test only.
# This manually seeds a transport guard. It does not admit a Native macro,
# create an Owner continuation record, change flags/environment or fake any ACK.
func _pause_component_required_fields(graph: Dictionary, fixture: Dictionary) -> Dictionary:
	var required := [
		{"object": fixture["flow"], "names": [
			"_candidate_genesis_parameters", "_candidate_save_requested", "_candidate_save_emitted",
			"_candidate_save_source_fingerprint", "_candidate_save_paused", "_candidate_save_held_elapsed_us",
			"_candidate_save_held_gated_elapsed_us", "_candidate_resume_multiplier", "_candidate_restore_poisoned",
			"_candidate_restore_staging", "_candidate_pause_transfer_witness",
			"_intent_sequence", "_session_sequence", "_last_published_session_id", "_new_game_publication_count",
			"_v076_pending_elapsed_us", "_v076_decision_held_elapsed_us", "_v076_gated_pending_elapsed_us",
			"_v076_projection_barrier_elapsed_us", "_track_presentation_receipt_forward_count",
			"_last_track_presentation_receipt_id", "_private_skill_issue_count", "_private_skill_submit_count",
			"_private_skill_owner_receipt_count", "_v076_private_military_receipt_count",
			"_playtest_pace_multiplier", "_effective_playtest_pace_multiplier", "_playtest_pace_change_count",
			"_fast_forward_active", "_fast_forward_request_count", "_fast_forward_decision_stop_count",
			"_last_human_decision_signature", "_last_receipt", "_composition_ready",
			"_new_game_transaction_in_progress", "_v076_failed_genesis_hold_reason",
			"_v076_manual_macro_active", "_v076_manual_macro_authority_pending",
			"_v076_manual_macro_pacing_at_capture", "_v076_manual_macro_official_ack",
			"_v076_manual_macro_intent", "_v076_manual_macro_fault",
			"_v076_projection_capture_active", "_v076_projection_fifo", "_v076_projection_barrier_fault",
			"_v076_ai_pending_tick", "_v076_ai_pending_fault", "_v076_ai_buffered_inputs",
			"_v076_private_tick_active", "_v076_batch_runtime_active"]},
		{"object": fixture["owner"], "names": [
			"_match_id", "_seed", "_phase", "_batch_number", "_clock_msec",
			"_opened_at_msec", "_submission_deadline_msec", "_player_ids", "_hidden_order",
			"_queued_by_player", "_locked_by_player", "_maintenance_done", "_final_settlement",
			"_track_core", "_dbg_by_player", "_cash_by_player", "_combat_owner",
			"_playtest_pace_multiplier", "_v076_manual_macro", "_v076_last_committed_tick"]},
		{"object": fixture["kernel"], "names": [
			"_configured", "_root_seed", "_current_tick", "_elapsed_remainder_us",
			"_next_authority_sequence", "_domain_handlers", "_initial_domain_states",
			"_domain_states", "_domain_rngs", "_pending_commands", "_root_commands",
			"_derived_commands", "_accepted_command_hashes", "_root_command_hashes",
			"_derived_command_hashes", "_derived_outbox", "_derived_lineage_by_command_id",
			"_executed_command_hashes", "_execution_log", "_tick_hashes", "_rejection_count",
			"_last_rejection", "_world_time", "_advancing", "_tick_consumer_active",
			"_tick_consumer_ack_required", "_tick_consumer_acknowledged", "_required_tick_consumer",
			"_tick_consumer_pending", "_tick_consumer_pending_mode", "_tick_consumer_pending_nonce",
			"_world_consumer_failure"]}
	]
	var missing: Array = []
	var expected_count := 0
	var nodes: Dictionary = graph.get("nodes", {}) as Dictionary
	for item: Dictionary in required:
		var object: Object = item["object"]
		var object_id := str(object.get_instance_id())
		var row: Dictionary = nodes.get(object_id, {}) as Dictionary
		var fields: Dictionary = row.get("fields", {}) as Dictionary
		if row.get("script") != object.get_script().resource_path:
			missing.append(object_id + ":script_identity")
		for name: String in item["names"]:
			expected_count += 1
			if not fields.has(name):
				missing.append(object_id + ":" + name)
	return {"pass": graph.get("complete") == true and missing.is_empty(),
		"required_field_count": expected_count, "missing": missing,
		"captured_field_count": graph.get("field_count", 0)}

func _pause_component_buffered_transport() -> Dictionary:
	var fixture := _pause_component_fixture()
	var control := {"pass": false}
	if _pause_component_prepare(fixture):
		control = _pause_component_positive(fixture, 1, "pause.component.buffer.control")
	if control.get("pass") != true or not _pause_component_prepare(fixture):
		fixture["app"].free()
		return {"case": "manual_active_real_buffer_and_duplicate", "pass": false,
			"positive_control": control, "error": "same_fixture_control_failed"}
	var flow: Node = fixture["flow"]
	# Guard-only input models the original parent transport branch276-283.
	# Exact Native script identity still prevents real helper admission.
	flow.set("_v076_manual_macro_active", true)
	var intent := _pause_component_intent("pause.component.buffer.real", 1)
	var inputs: Variant = flow.get("_v076_ai_buffered_inputs")
	if not inputs is Array or not inputs.is_empty():
		fixture["app"].free()
		return {"case": "manual_active_real_buffer_and_duplicate", "pass": false,
			"positive_control": control, "error": "fresh_buffer_not_empty"}
	var expected_queue: Array[Dictionary] = []
	expected_queue.append(intent.duplicate(true))
	var expected_ack := {"schema": "V076BufferedApplicationInputV1", "buffered": true,
		"pending": true, "authority_committed": false, "intent_id": str(intent["intent_id"]),
		"intent_kind": str(intent["intent_kind"])}
	var kernel_before := _pause_component_kernel(fixture)
	var macro_before: Dictionary = fixture["owner"].call("manual_macro_boundary_snapshot")
	var before := _pause_component_graph([flow, fixture["owner"], fixture["kernel"]])
	var pause_before := _pause_component_pause_values(flow)
	var preflight_before := _pause_component_required_fields(before, fixture)
	var first: Dictionary = flow.call("submit_intent", intent)
	var first_graph := _pause_component_graph([flow, fixture["owner"], fixture["kernel"]])
	var pause_first := _pause_component_pause_values(flow)
	var kernel_first := _pause_component_kernel(fixture)
	var macro_first: Dictionary = fixture["owner"].call("manual_macro_boundary_snapshot")
	var preflight_first := _pause_component_required_fields(first_graph, fixture)
	var first_queue: Variant = flow.get("_v076_ai_buffered_inputs").duplicate(true)
	var first_notifications: Array = fixture["events"]["receipt"].duplicate(true)
	var expected_graph: Dictionary = before.duplicate(true)
	# Exactly one allowed transport-state difference; _last_receipt is unchanged.
	expected_graph["nodes"][str(flow.get_instance_id())]["fields"]["_v076_ai_buffered_inputs"] = _pause_component_value(expected_queue, [], {})
	var second: Dictionary = flow.call("submit_intent", intent)
	var second_graph := _pause_component_graph([flow, fixture["owner"], fixture["kernel"]])
	var pause_second := _pause_component_pause_values(flow)
	var kernel_second := _pause_component_kernel(fixture)
	var macro_second: Dictionary = fixture["owner"].call("manual_macro_boundary_snapshot")
	var preflight_second := _pause_component_required_fields(second_graph, fixture)
	var second_queue: Variant = flow.get("_v076_ai_buffered_inputs").duplicate(true)
	var notifications: Array = fixture["events"]["receipt"].duplicate(true)
	var passed: bool = preflight_before["pass"] and preflight_first["pass"] and preflight_second["pass"] \
		and not first.has("accepted") and not second.has("accepted") \
		and var_to_bytes(first) == var_to_bytes(expected_ack) and var_to_bytes(second) == var_to_bytes(expected_ack) \
		and var_to_bytes(first_queue) == var_to_bytes(expected_queue) and var_to_bytes(second_queue) == var_to_bytes(expected_queue) \
		and var_to_bytes(first_graph) == var_to_bytes(expected_graph) and var_to_bytes(second_graph) == var_to_bytes(expected_graph) \
		and var_to_bytes(pause_before) == var_to_bytes(pause_first) and var_to_bytes(pause_before) == var_to_bytes(pause_second) \
		and kernel_before["valid"] and kernel_first["valid"] and kernel_second["valid"] \
		and kernel_before["raw"]["complete"] and kernel_first["raw"]["complete"] and kernel_second["raw"]["complete"] \
		and var_to_bytes(kernel_before) == var_to_bytes(kernel_first) and var_to_bytes(kernel_before) == var_to_bytes(kernel_second) \
		and macro_before.get("active") == false and var_to_bytes(macro_before) == var_to_bytes(macro_first) \
		and var_to_bytes(macro_before) == var_to_bytes(macro_second) \
		and first_notifications.size() == 1 and notifications.size() == 2 \
		and fixture["events"]["pace"].is_empty() and fixture["events"]["save_ready"].is_empty()
	if first_notifications.size() == 1 and notifications.size() == 2:
		passed = passed and var_to_bytes(first_notifications[0]) == var_to_bytes(expected_ack) \
			and var_to_bytes(notifications[0]) == var_to_bytes(expected_ack) and var_to_bytes(notifications[1]) == var_to_bytes(expected_ack)
	fixture["app"].free()
	return {"case": "manual_active_real_buffer_and_duplicate", "pass": passed,
		"scope": "SYNTHETIC_MANUAL_ACTIVE_TRANSPORT_GUARD_ONLY_NOT_NATIVE_MACRO_ADMISSION",
		"positive_control": control, "preflight_before": preflight_before,
		"preflight_first": preflight_first, "preflight_second": preflight_second,
		"first_ack": first, "duplicate_ack": second, "first_queue_size": first_queue.size(),
		"duplicate_queue_size": second_queue.size(), "notification_count": notifications.size(),
		"pause_unchanged": var_to_bytes(pause_before) == var_to_bytes(pause_first) and var_to_bytes(pause_before) == var_to_bytes(pause_second),
		"expected_transport_graph_only": var_to_bytes(first_graph) == var_to_bytes(expected_graph) and var_to_bytes(second_graph) == var_to_bytes(expected_graph),
		"owner_helper_was_never_admitted": macro_before.get("active") == false,
		"native_macro_admission_claimed": false, "fake_ack": false}
