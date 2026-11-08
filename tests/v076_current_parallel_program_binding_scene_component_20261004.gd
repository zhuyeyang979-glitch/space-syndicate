extends SceneTree

# Actual authored Screen/Arrangement controls, isolated sanitized public fixtures.
# Current complete program-binding restoration component proposal; old PASS is not inherited.
# No Main, RuntimeOwner, ApplicationFlow, Kernel, natural, fluidity or FPS acceptance.
# Initial SOURCE_BINDINGS are current disk observations; Root refreshes changed Screen/Arrangement after its two production hash repairs.
const ScreenScene := preload("res://scenes/ui/v075/V075SampleGameScreen.tscn")
const ArrangementScene := preload("res://scenes/ui/v075/V075PublicActionArrangement.tscn")
const LANES_SCENE_PATH := "res://scenes/ui/v076/V076ParallelPublicResolutionLanes.tscn"
const REPORT_ENV := "V076_CURRENT_PARALLEL_PROGRAM_BINDING_SCENE_REPORT_PATH"
const EXPERIMENT_ENV := "V076_PARALLEL_PUBLIC_LANES_EXPERIMENT"
const MARKER := "V076_CURRENT_PARALLEL_PROGRAM_BINDING_SCENE_COMPONENT_20261004"
const MAX_RUNTIME_MSEC := 12000
const SOURCE_BINDINGS := {
	"res://scripts/ui/v075/v075_sample_game_screen.gd": "924582B87349B7A5C17691776B7454E200C98AF3A1F84A7A25BBA34ECFA4EDCE",
	"res://scripts/ui/v075/v075_public_action_arrangement.gd": "8757CB226416B9669975FE6F8C33E2E0B331C248919D87274FCFDEFDC31650C5",
	"res://scripts/presentation/v076_parallel_public_resolution_lanes.gd": "CD08F4C6F2ECA6F9D0BC8627C105EBFEB8673108FD2765C18311096E273AF04A",
	"res://scenes/ui/v076/V076ParallelPublicResolutionLanes.tscn": "E28A5E130A79EA7CC93F70D247E0A44389EFB5F2BB0D6D7ACD8E359943D171BA",
	"res://scenes/ui/v075/V075SampleGameScreen.tscn": "3A5E3A6582DA139F5F7EDB78E4AAE1B67AB963A9D57B4F483D629861270DA884",
	"res://scenes/ui/v075/V075PublicActionArrangement.tscn": "CF3CDA326EE2533BA248E9C51F03B83877035FE26B8CC318856DCD25AC2A3FBA",
	"res://scripts/presentation/v076_presentation_animation_director.gd": "12A70D31E5C65704393BC211C3AAE2594CAAAC900C441102B1FD0D205637183D",
	"res://scripts/ui/planet_map_view.gd": "1F945CBE13FE0EF39311D79326F8ACCCABA08982312A57D29528267F53425E16",
	"res://scripts/map_view.gd": "98419C35EC7A3F5B50FF306BEFC9CE6DF8168CA7816443C0CE3F1950752B6969",
	"res://scripts/ui/map/planet_city_marker.gd": "FB1500DA5D9ECD8902F72928A96F6B73E9AE589EAB4FBA0B7B57CB5CF0E23B51",
	"res://scripts/ui/v075/v075_combat_player_surface.gd": "990B5816261D57CA3E59C829902C8A9F51B898B760A13A1FBB3549DA0D621C4A",
}
var _checks: Array[Dictionary] = []
var _failures: Array[String] = []
var _cases: Array[Dictionary] = []
var _started_msec: int = 0
var _deadline_msec: int = 0
var _report_path: String = ""
var _current_source_evidence: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	_deadline_msec = _started_msec + MAX_RUNTIME_MSEC
	_report_path = OS.get_environment(REPORT_ENV).replace("\\", "/")
	if not _report_path.begins_with("E:/") or not _report_path.ends_with(".json"):
		_expect(false, "explicit E report destination required")
		_finish()
		return
	_expect(OS.get_environment(EXPERIMENT_ENV) != "1",
		"OFF cohort process experiment flag is not enabled")
	for path_variant in SOURCE_BINDINGS:
		var path: String = str(path_variant)
		_expect(FileAccess.get_sha256(path).to_upper() == SOURCE_BINDINGS[path],
			"frozen bounded source binding " + path)
	_expect(ResourceLoader.exists(LANES_SCENE_PATH), "new actual module scene staged")
	if not _failures.is_empty():
		_finish()
		return
	_probe_current_loaded_sources()
	root.content_scale_size = Vector2i(1600, 960)
	root.size = Vector2i(1600, 960)
	await _run_case("default_off", 2, false, false)
	if Time.get_ticks_msec() < _deadline_msec:
		await _run_case("on_capacity_six", 7, true, false)
	if Time.get_ticks_msec() < _deadline_msec:
		await _run_case("on_same_region_head", 3, true, true)
	_expect(_cases.size() == 3, "three bounded scene cohorts completed")
	_expect(Time.get_ticks_msec() - _started_msec <= MAX_RUNTIME_MSEC,
		"whole scene contract stayed within twelve seconds")
	_finish()

func _run_case(label: String, count: int, enabled: bool, same_region: bool) -> void:
	var screen: Control = ScreenScene.instantiate() as Control
	_expect(screen != null, label + " actual Screen scene instantiates")
	if screen == null:
		return
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	var arrangement: Control = screen.get("_central_public_action_arrangement") as Control
	_expect(arrangement != null, label + " actual authored Arrangement child")
	if arrangement == null:
		screen.queue_free()
		await process_frame
		return
	_expect(arrangement.scene_file_path == ArrangementScene.resource_path,
		label + " original ArrangementScene resource")
	_expect(screen.get("_flow") == null and screen.get("_v075_flow") == null,
		label + " no ApplicationFlow bound")
	var start_overlay: Control = screen.get("_start_overlay") as Control
	if is_instance_valid(start_overlay):
		start_overlay.hide() # Fixture-only visibility; no new-game or authority input.
	_expect(arrangement.has_method("set_parallel_public_lanes_enabled")
		and arrangement.has_method("parallel_public_lanes_snapshot"),
		label + " new explicit candidate interface present")
	if not arrangement.has_method("parallel_public_lanes_snapshot"):
		screen.queue_free()
		await process_frame
		return
	var ctx: Dictionary = {
		"label": label, "enabled_requested": enabled, "same_region_head": same_region,
		"started_ids": [], "finished_ids": [], "start_edges": [], "finish_edges": [],
		"expected_ids": [], "timeline": [], "timeline_last_signature": "",
		"peak_legacy_active": 0, "completed_waiting_observed": false,
		"initial_module_snapshot": _snapshot(arrangement),
	}
	arrangement.connect("resolution_presentation_started",
		Callable(self, "_on_started").bind(ctx))
	arrangement.connect("resolution_presentation_finished",
		Callable(self, "_on_finished").bind(ctx))
	if enabled:
		var native_scope: Dictionary = arrangement.call("configure_parallel_public_scoped_resource_guard", Callable(screen, "_parallel_public_resolution_scoped_resources_clear"), screen.get("_parallel_public_region_scope_program")) as Dictionary
		_expect(bool(native_scope.get("accepted", false)), label + " explicit current native scoped registration accepted")
		_expect(bool(arrangement.call("parallel_public_scoped_resource_guard_configured")), label + " current exact Screen Map Marker scoped qualification true")
		ctx["native_scoped_registration"] = native_scope.duplicate(true)
		_program_binding_checks(screen, arrangement, label, ctx)
		var enable_result: Variant = arrangement.call("set_parallel_public_lanes_enabled", true)
		_expect(enable_result is Dictionary, label + " enable returns Dictionary")
		ctx["enable_result"] = enable_result
	else:
		# Do not call enable or disable: this cohort proves the actual default route.
		ctx["enable_result"] = {"not_called": true, "reason": "test_actual_default"}
	var fixtures: Array[Dictionary] = []
	for index in range(count):
		var region: String = "" if enabled and not same_region else "region.%03d" % (20 + index)
		var facility_type: String = "factory"
		if same_region and index == 1:
			region = "region.020"
			facility_type = "market"
		elif same_region and index == 2:
			region = "" # Cannot bypass the earlier camera-exclusive region head.
		var receipt: Dictionary = _public_military_aftermath(label, index, region) \
			if same_region and index == 1 else _fixture(label, index, region, facility_type)
		fixtures.append(receipt)
		(ctx["expected_ids"] as Array).append(receipt["receipt_id"])
	ctx["fixtures"] = fixtures.duplicate(true)
	var fixtures_before: Array[Dictionary] = fixtures.duplicate(true)
	var fixtures_bytes_before: PackedByteArray = var_to_bytes(fixtures)
	for receipt in fixtures:
		if same_region and str(receipt.get("action_domain", "")) == "military":
			# One public admission, with actual Screen callbacks already connected.
			var public_admission: Dictionary = arrangement.call(
				"consume_public_resolution_receipt", receipt.duplicate(true)) as Dictionary
			_expect(bool(public_admission.get("accepted", false))
				and bool(public_admission.get("queued", false)),
				label + " sanitized public military aftermath accepted and queued")
			ctx["public_military_aftermath_admission"] = public_admission.duplicate(true)
		else:
			screen.call("apply_public_resolution_receipt", receipt)
	if enabled and not same_region:
		var duplicate: Dictionary = arrangement.call(
			"consume_public_resolution_receipt", fixtures[0].duplicate(true)) as Dictionary
		_expect(bool(duplicate.get("accepted", false)) and bool(duplicate.get("replayed", false)),
			label + " exact duplicate suppressed")
		var collision_receipt: Dictionary = fixtures[0].duplicate(true)
		collision_receipt["target_region_id"] = "region.090"
		var collision: Dictionary = arrangement.call(
			"consume_public_resolution_receipt", collision_receipt) as Dictionary
		_expect(not bool(collision.get("accepted", false)), label + " identity collision rejected")
		var private_receipt: Dictionary = _fixture(label + "_private", 80, "region.080", "factory")
		private_receipt["card_action_binding"] = {
			"owner_player_id": "PRIVATE_OWNER_CANARY",
			"card_instance_id": "PRIVATE_CARD_CANARY",
		}
		var private_result: Dictionary = arrangement.call(
			"consume_public_resolution_receipt", private_receipt) as Dictionary
		_expect(not bool(private_result.get("accepted", false)),
			label + " contaminated private binding rejected before lane")
		var private_direct: Dictionary = _fixture(label + "_military_private", 81, "region.081", "factory")
		private_direct["action_domain"] = "military"
		private_direct["execution_mode"] = "private_direct_action"
		var direct_result: Dictionary = arrangement.call(
			"consume_public_resolution_receipt", private_direct) as Dictionary
		_expect(not bool(direct_result.get("accepted", false)),
			label + " private direct military excluded")
		_typed_negative_admissions(arrangement, label, ctx)
		ctx["negative_admissions"] = {
			"duplicate": duplicate, "collision": collision,
			"private_binding": private_result, "private_direct": direct_result,
		}
	var first_wave_deadline: int = mini(_deadline_msec, Time.get_ticks_msec() + 850)
	var first_wave_seen: bool = false
	while Time.get_ticks_msec() < first_wave_deadline:
		var first_snapshot: Dictionary = _snapshot(arrangement)
		_sample(arrangement, first_snapshot, ctx)
		if enabled:
			var expected_first_count: int = 1 if same_region else 6
			if _ids(first_snapshot, "start_ids").size() >= expected_first_count:
				first_wave_seen = true
				ctx["first_wave_snapshot"] = first_snapshot.duplicate(true)
				break
		elif (ctx["started_ids"] as Array).size() >= 1:
			first_wave_seen = true
			ctx["first_wave_snapshot"] = first_snapshot.duplicate(true)
			break
		await process_frame
	_expect(first_wave_seen, label + " actual first wave starts")
	if enabled and first_wave_seen:
		var wave: Dictionary = ctx["first_wave_snapshot"] as Dictionary
		var expected_first: Array = (ctx["expected_ids"] as Array).slice(0, 1 if same_region else 6)
		_expect(_ids(wave, "start_ids") == expected_first,
			label + " FIFO first wave does not skip blocked head")
		_expect(int(wave.get("active_count", -1)) == (1 if same_region else 6),
			label + " first wave live active count")
		_expect(int(wave.get("waiting_count", -1)) == (2 if same_region else 1),
			label + " remaining head/waiting jobs retained")
	var drained: bool = false
	while Time.get_ticks_msec() < _deadline_msec:
		var snap: Dictionary = _snapshot(arrangement)
		_sample(arrangement, snap, ctx)
		var drain: Dictionary = arrangement.call("presentation_drain_snapshot") as Dictionary
		if (ctx["finished_ids"] as Array).size() == count \
				and int(drain.get("resolution_queue_count", -1)) == 0 \
				and str(drain.get("resolution_current_receipt_id", "missing")).is_empty() \
				and str(drain.get("resolution_stage", "")) == "IDLE" \
				and not bool(drain.get("resolution_window_active", true)):
			drained = true
			break
		await process_frame
	var final_snapshot: Dictionary = _snapshot(arrangement)
	var final_drain: Dictionary = arrangement.call("presentation_drain_snapshot") as Dictionary
	var bridge: Dictionary = screen.call("card_table_presentation_debug_snapshot") as Dictionary
	var director: Node = screen.get("_presentation_animation_director") as Node
	var director_debug: Dictionary = director.call("animation_debug_snapshot") as Dictionary
	_expect(drained, label + " actual completion and window drain")
	_expect(ctx["started_ids"] == ctx["expected_ids"], label + " full original IDs start FIFO")
	_expect(ctx["finished_ids"] == ctx["expected_ids"], label + " full original IDs finish/ACK FIFO")
	_expect(fixtures == fixtures_before and var_to_bytes(fixtures) == fixtures_bytes_before,
		label + " complete fixture payloads unchanged typed")
	_expect(int(bridge.get("rejection_count", -1)) == 0
		and int(bridge.get("surface_rejection_count", -1)) == 0
		and int(bridge.get("finish_missing_count", -1)) == 0,
		label + " actual Screen bridge callbacks valid")
	_expect(int(bridge.get("active_receipt_count", -1)) == 0
		and int(bridge.get("queued_count", -1)) == count
		and int(bridge.get("finished_count", -1)) == count,
		label + " actual Screen full receipt completion count")
	_expect(int(director_debug.get("queued_cue_count", -1)) == 0,
		label + " actual Director empty after real finish")
	for id_variant in ctx["expected_ids"]:
		var id: String = str(id_variant)
		var bridge_id: String = str(screen.call("_card_table_bridge_receipt_id",
			"CARD_RESOLUTION_FOCUS", id))
		var row: Dictionary = (bridge.get("cue_evidence_by_receipt", {}) as Dictionary).get(
			bridge_id, {}) as Dictionary
		_expect(str(row.get("status", "")) == "FINISHED"
			and str((row.get("envelope", {}) as Dictionary).get(
				"source_public_receipt_id", "")) == id,
			label + " exact original receipt Screen envelope finished " + id)
	if enabled:
		_expect(_ids(final_snapshot, "start_ids") == ctx["expected_ids"]
			and _ids(final_snapshot, "ack_ids") == ctx["expected_ids"],
			label + " module complete-ID completion frontier FIFO")
		_expect(int(final_snapshot.get("active_count", -1)) == 0
			and int(final_snapshot.get("completed_waiting_count", -1)) == 0
			and int(final_snapshot.get("waiting_count", -1)) == 0,
			label + " module active/completed/waiting drained")
		_expect(int(final_snapshot.get("peak_active", -1)) == (1 if same_region else 6),
			label + " real bounded active peak")
		_expect(int(final_snapshot.get("prestart_failure_count", -1)) == 0,
			label + " no fabricated finish from prestart failure")
		if not same_region:
			_expect(int(final_snapshot.get("collision_count", -1)) >= 1,
				label + " collision witness retained")
		_verify_stage_histories(final_snapshot, ctx)
		var module: Node = _find_scene(arrangement, LANES_SCENE_PATH)
		_expect(module != null, label + " actual new module scene instance")
		if module != null:
			ctx["module_scene_path"] = module.scene_file_path
			var script: Script = module.get_script() as Script
			ctx["module_script_path"] = script.resource_path
			ctx["module_script_sha256"] = FileAccess.get_sha256(script.resource_path)
	else:
		_expect(int(ctx["peak_legacy_active"]) == 1, label + " original default stays serial")
		_expect(_ids(final_snapshot, "start_ids").is_empty()
			and _ids(final_snapshot, "ack_ids").is_empty(),
			label + " OFF did not enter module lane route")
	ctx["final_module_snapshot"] = final_snapshot
	ctx["final_arrangement_drain"] = final_drain
	ctx["actual_screen_bridge"] = bridge
	ctx["actual_director"] = director_debug
	ctx["all_callbacks_presentation_only"] = _callback_evidence_safe(ctx)
	ctx["completed_waiting_count_observed"] = bool(ctx["completed_waiting_observed"])
	ctx["inverted_real_completion_branch"] = "NOT_PROVEN_BY_AGGREGATE_COUNT"
	ctx.erase("timeline_last_signature")
	_cases.append(ctx)
	screen.queue_free()
	await process_frame


func _typed_negative_admissions(arrangement: Control, label: String, ctx: Dictionary) -> void:
	# Keep poison values local. Only returned pure admission DTOs enter the report.
	var names: Array[String] = ["Object", "Callable", "RID", "non_String_Dictionary_key"]
	var poison_values: Array = [
		RefCounted.new(), Callable(self, "_fixture"), RID(), {7: "NON_STRING_KEY_CANARY"},
	]
	var results: Dictionary = {}
	for index in range(poison_values.size()):
		var receipt: Dictionary = _fixture(label + "_typed_" + names[index], 90 + index, "", "factory")
		receipt["public_probe"] = poison_values[index]
		var result: Dictionary = arrangement.call(
			"consume_public_resolution_receipt", receipt) as Dictionary
		_expect(not bool(result.get("accepted", false)),
			label + " non-pure typed payload rejected " + names[index])
		results[names[index]] = result.duplicate(true)
	ctx["typed_negative_admissions"] = results

func _public_military_aftermath(label: String, index: int, region: String) -> Dictionary:
	var receipt: Dictionary = _fixture(label, index, region, "market")
	for key in ["facility_type", "industry_id", "facility_action_mode", "target_slot_id", "card_definition_id"]:
		receipt.erase(key)
	receipt["action_domain"] = "military"
	receipt["outcome_id"] = "military_action_resolved"
	receipt["reason_code"] = "resolved"
	receipt["public_effect_label"] = "Public military aftermath"
	receipt["combat_public_result"] = {
		"outcome": "resolved", "reason_code": "resolved",
		"target_region_id": region, "task_kind": "assault_region",
	}
	return receipt

func _fixture(label: String, index: int, region: String, facility_type: String) -> Dictionary:
	var id: String = "parallel.scene.%s.%02d" % [label, index]
	return {
		"accepted": true, "receipt_id": id, "combat_receipt_id": id, "public_scalar": 0.25,
		"anonymous_action_id": "anonymous." + id, "action_domain": "facility",
		"facility_type": facility_type, "industry_id": "life",
		"facility_action_mode": "BUILD", "target_region_id": region,
		"target_slot_id": ("public.ui.slot.%s.%02d" % [label, index]) if region.is_empty()
			else "slot.%s.%s.life" % [region, facility_type],
		"outcome_id": "facility_action_resolved", "reason_code": "facility_action_resolved",
		"public_effect_label": "Public facility resolution",
		"card_definition_id": "facility.%s.life.rank_1" % facility_type,
	}

func _snapshot(arrangement: Control) -> Dictionary:
	return (arrangement.call("parallel_public_lanes_snapshot") as Dictionary).duplicate(true)

func _ids(snapshot: Dictionary, key: String) -> Array:
	var value: Variant = snapshot.get(key, [])
	return (value as Array).duplicate(true) if value is Array else []

func _sample(arrangement: Control, snapshot: Dictionary, ctx: Dictionary) -> void:
	var drain: Dictionary = arrangement.call("presentation_drain_snapshot") as Dictionary
	if not str(drain.get("resolution_current_receipt_id", "")).is_empty():
		ctx["peak_legacy_active"] = maxi(int(ctx["peak_legacy_active"]), 1)
	if int(snapshot.get("completed_waiting_count", 0)) > 0:
		ctx["completed_waiting_observed"] = true
	var row: Dictionary = {
		"elapsed_msec": Time.get_ticks_msec() - _started_msec,
		"start_ids": _ids(snapshot, "start_ids"), "ack_ids": _ids(snapshot, "ack_ids"),
		"active_count": snapshot.get("active_count", -1),
		"completed_waiting_count": snapshot.get("completed_waiting_count", -1),
		"waiting_count": snapshot.get("waiting_count", -1),
		"legacy_current": drain.get("resolution_current_receipt_id", ""),
		"legacy_stage": drain.get("resolution_stage", ""),
		"window_active": drain.get("resolution_window_active", true),
	}
	var key_source: Dictionary = row.duplicate(true)
	key_source.erase("elapsed_msec")
	var signature: String = JSON.stringify(key_source)
	if signature != str(ctx["timeline_last_signature"]) and (ctx["timeline"] as Array).size() < 128:
		(ctx["timeline"] as Array).append(row)
		ctx["timeline_last_signature"] = signature

func _on_started(receipt: Dictionary, evidence: Dictionary, ctx: Dictionary) -> void:
	var id: String = str(receipt.get("presentation_receipt_id",
		receipt.get("combat_receipt_id", receipt.get("receipt_id", ""))))
	(ctx["started_ids"] as Array).append(id)
	(ctx["start_edges"] as Array).append({
		"id": id, "elapsed_msec": Time.get_ticks_msec() - _started_msec,
		"receipt": receipt.duplicate(true), "evidence": evidence.duplicate(true),
	})

func _on_finished(receipt_id: String, evidence: Dictionary, ctx: Dictionary) -> void:
	(ctx["finished_ids"] as Array).append(receipt_id)
	(ctx["finish_edges"] as Array).append({
		"id": receipt_id, "elapsed_msec": Time.get_ticks_msec() - _started_msec,
		"evidence": evidence.duplicate(true),
	})

func _verify_stage_histories(snapshot: Dictionary, ctx: Dictionary) -> void:
	var histories: Dictionary = snapshot.get("stage_history_by_id", {}) as Dictionary
	for id_variant in ctx["expected_ids"]:
		var id: String = str(id_variant)
		var stages: Array = histories.get(id, []) as Array
		var expected: Array[String] = ["QUEUED", "FOCUSED", "RESOLVING", "EFFECT_PRESENTED", "RESOLVED"]
		var original_stages: Array = []
		for stage_variant in stages:
			if stage_variant in expected:
				original_stages.append(stage_variant)
		_expect(original_stages == expected,
			str(ctx["label"]) + " real original stages in order once " + id)

func _callback_evidence_safe(ctx: Dictionary) -> bool:
	for collection in ["start_edges", "finish_edges"]:
		for edge_variant in ctx[collection]:
			var edge: Dictionary = edge_variant as Dictionary
			var evidence: Dictionary = edge.get("evidence", {}) as Dictionary
			if not bool(evidence.get("presentation_only", false)) \
					or int(evidence.get("gameplay_mutation_count", -1)) != 0 \
					or int(evidence.get("rng_draw_delta", -1)) != 0 \
					or int(evidence.get("authority_sequence_delta", -1)) != 0:
				_expect(false, str(ctx["label"]) + " callback presentation-only evidence")
				return false
	return true

func _find_scene(node: Node, path: String) -> Node:
	if node.scene_file_path == path:
		return node
	for child_variant in node.get_children():
		var child: Node = child_variant as Node
		var found: Node = _find_scene(child, path)
		if found != null:
			return found
	return null

func _expect(condition: bool, label: String) -> void:
	_checks.append({"passed": condition, "label": label})
	if not condition:
		_failures.append(label)

func _finish() -> void:
	var elapsed: int = Time.get_ticks_msec() - _started_msec
	var status: String = "PASS" if _failures.is_empty() else "FAIL"
	var report: Dictionary = {
		"schema": "V076CurrentParallelProgramBindingSceneComponent20261004V1", "status": status,
		"elapsed_msec": elapsed, "checks": _checks, "failures": _failures, "cases": _cases,
		"source_bindings": SOURCE_BINDINGS,
		"current_loaded_source_evidence": _current_source_evidence,
		"actual_arrangement_script_sha256": FileAccess.get_sha256(
			"res://scripts/ui/v075/v075_public_action_arrangement.gd"),
		"actual_new_module_scene_sha256": FileAccess.get_sha256(LANES_SCENE_PATH),
		"scope": {
			"isolated_actual_screen_and_arrangement_scenes": true,
			"current_program_binding_restoration_component": true, "old_PASS_inherited": false,
			"fluidity_acceptance": false, "performance_change": false,
			"sanitized_public_UI_wiring_fixtures": true, "authority_injection": false,
			"on_capacity_has_no_map_target": true, "camera_region_head_exclusive": true,
			"actual_Map_resource_guard_wait_branch_exercised": false,
			"camera_head_fixture_scope": "FIFO/resource-key exclusion; actual Map resource wait not proven",
			"public_military_aftermath_kept_in_same_FIFO": true,
			"public_military_positive_calls_actual_Arrangement_consume": true,
			"Main": false, "ApplicationFlow": false, "RuntimeOwner": false, "Kernel": false,
			"natural": false, "FPS_comparison": false, "production_green": false,
			"full_transitive_source_binding": false,
			"inverted_real_completion_required_for_claim": true,
			"synchronous_start_finish_reset_boundary": "NOT_EXERCISED",
		},
	}
	if _report_path.begins_with("E:/") and _report_path.ends_with(".json"):
		DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
		var file: FileAccess = FileAccess.open(_report_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
		else:
			_failures.append("report write failed")
			status = "FAIL"
	print("%s|status=%s|checks=%d|failures=%d|elapsed_msec=%d" % [
		MARKER, status, _checks.size(), _failures.size(), elapsed])
	for failure in _failures:
		printerr("FAIL: " + failure)
	quit(0 if _failures.is_empty() else 1)


func _probe_current_loaded_sources() -> void:
	# Fresh runtime Script.source_code must match the complete actual disk text.
	# Scene (.tscn) hashes retain the original frozen FileAccess checks.
	for path_variant in SOURCE_BINDINGS:
		var path: String = str(path_variant)
		if not path.ends_with(".gd"):
			continue
		var current_file_text: String = FileAccess.get_file_as_string(path)
		var current_script: Script = load(path) as Script
		var file_sha: String = FileAccess.get_sha256(path).to_upper()
		var text_sha: String = current_file_text.sha256_text().to_upper()
		var loaded_sha: String = current_script.source_code.sha256_text().to_upper() if current_script != null else ""
		var equal: bool = current_script != null and current_script.resource_path == path and current_script.source_code == current_file_text and file_sha == SOURCE_BINDINGS[path]
		_current_source_evidence.append({"path": path, "current_file_sha256": file_sha,
			"current_file_text_sha256": text_sha, "runtime_loaded_source_sha256": loaded_sha,
			"loaded_complete_source_equals_current_file": equal, "editor_cached_source_used": false})
		_expect(equal, "current complete loaded source matches actual disk, not Editor cache " + path)


func _program_binding_checks(screen: Control, arrangement: Control, label: String, ctx: Dictionary) -> void:
	var screen_script: Script = screen.get_script() as Script
	var program_variant: Variant = screen_script.call("_create_parallel_public_region_scope_program", weakref(screen))
	var program: Callable = program_variant as Callable if program_variant is Callable else Callable()
	var factory_callable_valid: bool = program.is_valid()
	var factory_current_accepted: bool = factory_callable_valid and bool(program.call())
	_expect(factory_callable_valid, label + " current native closed factory returns valid Callable")
	_expect(factory_current_accepted, label + " current native closed factory actually qualifies current complete sources")
	var configured_program: Callable = arrangement.get("_parallel_public_scoped_program_guard") as Callable
	_expect(configured_program.is_valid() and bool(configured_program.call()),
		label + " actual Arrangement second-layer native program Callable valid and current")
	var proof: Dictionary = {"native_factory_callable_valid": factory_callable_valid,
		"native_factory_current_accepted": factory_current_accepted,
		"no_source_file_write": true, "no_script_reload": true,
		"fixture_only_runtime_source_string_negative": true}
	ctx["current_program_binding_component"] = proof
	if not factory_current_accepted:
		return
	var closed_negatives: Array[Dictionary] = [
		{"serial_public_surface": false, "target_region_id": "", "private_owner_canary": "NOT_ADMITTED"},
		{"serial_public_surface": "false", "target_region_id": ""},
		{"serial_public_surface": false, "target_region_id": 7},
		{"schema": "WRONG_SCHEMA", "serial_public_surface": false, "target_region_id": ""},
	]
	var context_results: Array[Dictionary] = []
	for index in range(closed_negatives.size()):
		var result: bool = bool(screen.call("_parallel_public_resolution_scoped_resources_clear", closed_negatives[index]))
		_expect(not result, label + " closed scoped resource context negative rejected %d" % index)
		context_results.append({"index": index, "accepted": result})
	proof["closed_scope_negative_results"] = context_results
	# A caller's true verdict and alternative method cannot install qualification.
	# Fresh-session registration is reset to the actual native guard immediately.
	var fake_registration: Dictionary = arrangement.call("configure_parallel_public_scoped_resource_guard",
		Callable(self, "_component_caller_true"), Callable(self, "_component_caller_true")) as Dictionary
	var forged_configured: bool = bool(arrangement.call("parallel_public_scoped_resource_guard_configured"))
	_expect(not forged_configured, label + " alternative caller true verdict cannot qualify native scope")
	proof["caller_true_registration_accepted"] = fake_registration.get("accepted", false)
	proof["caller_true_native_qualified"] = forged_configured
	var restored: Dictionary = arrangement.call("configure_parallel_public_scoped_resource_guard",
		Callable(screen, "_parallel_public_resolution_scoped_resources_clear"),
		screen.get("_parallel_public_region_scope_program")) as Dictionary
	_expect(restored.get("accepted") == true and bool(arrangement.call("parallel_public_scoped_resource_guard_configured")),
		label + " exact native guard restored before any scene receipts")
	# No ResourceSaver, FileAccess WRITE, reload, frame wait, Game RNG, or gameplay
	# exists in these negatives. Every source string is restored before proceeding.
	var mutated_results: Array[Dictionary] = []
	for path in [
		"res://scripts/ui/v075/v075_sample_game_screen.gd",
		"res://scripts/ui/planet_map_view.gd",
		"res://scripts/map_view.gd",
		"res://scripts/ui/map/planet_city_marker.gd",
	]:
		var script: Script = load(path) as Script
		var original: String = script.source_code
		script.source_code = original + "\n# COMPONENT_ONLY_MUTATED_SOURCE_NEGATIVE_20261004\n"
		var factory_mutated: bool = bool(program.call())
		var arrangement_mutated: bool = bool(arrangement.call("parallel_public_scoped_resource_guard_configured"))
		script.source_code = original
		var factory_restored: bool = bool(program.call())
		var arrangement_restored: bool = bool(arrangement.call("parallel_public_scoped_resource_guard_configured"))
		_expect(not factory_mutated and not arrangement_mutated,
			label + " both program layers reject complete source mutation " + path)
		_expect(factory_restored and arrangement_restored,
			label + " both program layers recover exact original source " + path)
		_expect(script.source_code == original and FileAccess.get_sha256(path).to_upper() == SOURCE_BINDINGS[path],
			label + " negative restored runtime source and never changed actual file " + path)
		mutated_results.append({"path": path, "mutated_factory_accepted": factory_mutated,
			"mutated_arrangement_qualified": arrangement_mutated,
			"restored_factory_accepted": factory_restored, "restored_arrangement_qualified": arrangement_restored,
			"actual_file_sha256_after": FileAccess.get_sha256(path).to_upper()})
	proof["complete_source_mutation_negative_results"] = mutated_results
	proof["fresh_native_program_requalified_before_receipts"] = bool(arrangement.call("parallel_public_scoped_resource_guard_configured"))


func _component_caller_true() -> bool:
	return true # Negative fixture only; never authority or a production guard.
