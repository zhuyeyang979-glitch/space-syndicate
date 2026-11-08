extends SceneTree
# E-only independent draft. NOT PARSED / NOT RUN / NOT A PASS.
# Official Main/typed component. No inherited purchase lane, pixels, OS input,
# authority/ready-state writes or main.gd reads. Every raw DTO field retained.
const MainScene := preload("res://scenes/main.tscn")
const NativeOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const NativeFlow := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const NativeAdapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const NativeCapture := preload("res://tests/fixtures/v076_screen_steps_native_authority_capture.gd")
const Asset := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const PublicBatch := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const FLAG := "V076_GUI_MAINTENANCE_FINISH_PROJECTION_QUEUE"
const BASELINE_FLOW_SHA := "7ccca9d96512429835cf235ab5b1eeff76bd1cda51db893d1960079be98077c8"
const CANDIDATE_FLOW_SHA := "70cd784bdf862a69242ed02aa1ed9af788c547c85a7c7d9a4e899101693d5bf3"
const BUDGET_ROOT := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/maintenance-finish-projection-20261014-001"
const OUTPUT_BUDGET := 268435456
const REPORT_RESERVE := 8388608
const MAX_CALLS := 2200
const MAX_DRAIN := 1800
const IDENTITY_FIELDS := ["viewer_id", "adapter_instance_id", "input_generation", "projection_fingerprint", "map_fingerprint"]
const CHANNELS := ["receipt_ready", "owner_private_receipt_ready", "deck_lifecycle_presentation_receipt_ready", "track_presentation_receipt_ready", "public_resolution_ready", "final_settlement_presented", "runtime_fault_presented"]
var _root_path: String = ""
var _saved_env: Dictionary = {}
var _capture: RefCounted = NativeCapture.new()
var _checks: int = 0
var _failures: Array[String] = []
var _strict_failures: Array[String] = []
var _comparisons: Array[Dictionary] = []
var _lanes: Array[Dictionary] = []
var _budget_failed: bool = false
var _budget_reason: String = ""
var _recording_complete: bool = true

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_root_path = OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT").replace("\\", "/").simplify_path()
	if not (_root_path == BUDGET_ROOT or _root_path.begins_with(BUDGET_ROOT + "/")) or not DirAccess.dir_exists_absolute(_root_path):
		push_error("Require guarded existing E root within declared contract budget root")
		quit(2)
		return
	var sha: String = FileAccess.get_sha256("res://scripts/v075_runtime/v075_application_flow.gd")
	_expect(sha in [BASELINE_FLOW_SHA, CANDIDATE_FLOW_SHA], "Exact isolated baseline or maintenance-only Flow")
	if not _failures.is_empty():
		_finish()
		return
	root.size = Vector2i(1600, 960)
	root.content_scale_size = root.size
	for key: String in [FLAG, "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "V076_SCREEN_PROJECTION_STEPS"]:
		_saved_env[key] = OS.get_environment(key)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1")
	OS.set_environment("V076_SCREEN_PROJECTION_STEPS", "1")
	var off: Dictionary = await _lane("off", false)
	var calibration: Dictionary = {}
	var on: Dictionary = {}
	if not _budget_failed:
		calibration = await _lane("off-calibration", false)
	if not _budget_failed:
		on = await _lane("on", true)
	if not off.is_empty() and not calibration.is_empty():
		_compare(off, calibration, "OFF/OFF calibration")
	if not off.is_empty() and not on.is_empty():
		_compare(off, on, "OFF/ON maintenance")
	for key: String in _saved_env:
		OS.set_environment(key, str(_saved_env[key]))
	_finish()

func _lane(label: String, enabled: bool) -> Dictionary:
	OS.set_environment(FLAG, "1" if enabled else "0")
	var main: Node = MainScene.instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	var flow: Node = main.get_node_or_null("V075RuntimeComposition")
	if flow == null:
		_expect(false, label + " authored Flow exists")
		current_scene = null
		main.queue_free()
		return {}
	# Match proven actual-Main activation ordering before stopping automatic
	# wall input. Never assign composition/production/monster ready fields.
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(3)
	var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
	var kernel: Node = flow.get_node_or_null("V076DeterministicKernel")
	var screen: Node = main.get_node_or_null("V075GameScreen")
	var ctx: Dictionary = {"label": label, "enabled": enabled, "main": main, "flow": flow, "owner": owner, "kernel": kernel, "screen": screen,
		"stream": [], "commands": [], "authority_steps": [], "gateway_rows": [], "prior_identity": {}, "faults": [], "snapshots": 0,
		"calls": 0, "elapsed_calls": 0, "pending_calls": 0, "binding": {}}
	_expect(not FileAccess.file_exists(_root_path.path_join(label + ".complete-ordered-events.bin")), label + " fresh evidence namespace preserves previous failed attempts")
	if FileAccess.file_exists(_root_path.path_join(label + ".complete-ordered-events.bin")):
		await _dispose(ctx)
		return {}
	_expect(owner != null and kernel != null and screen != null, label + " real native nodes")
	if owner == null or kernel == null or screen == null:
		await _dispose(ctx)
		return {}
	for channel: String in CHANNELS:
		_expect(flow.has_signal(channel), label + " official channel " + channel)
		if flow.has_signal(channel):
			flow.connect(channel, _record_event.bind(channel, ctx))
	flow.connect("projection_changed", _record_projection.bind(ctx))
	var started: Dictionary = _intent(ctx, "new_game.start", {"player_count": 4, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_expect(bool(started.get("accepted", false)), label + " actual typed ordinary 4p16 seed900626424")
	if not bool(started.get("accepted", false)) or not await _drain(ctx, "genesis"):
		await _dispose(ctx)
		return {}
	var adapter: Node = flow.get("_v076_production_adapter") as Node
	ctx["binding"] = {"current_scene_is_main": current_scene == main, "main_scene_path": main.scene_file_path,
		"flow_instance": flow.get_instance_id(), "owner_instance": owner.get_instance_id(), "kernel_instance": kernel.get_instance_id(),
		"composition_ready": bool(flow.get("_composition_ready")), "production_ready": bool(flow.get("_v076_production_ready")), "monster_ready": bool(flow.get("_v076_monster_production_ready")),
		"native_owner": owner.get_script() == NativeOwner, "native_flow": flow.get_script() == NativeFlow, "owner_child": owner.get_parent() == flow,
		"owner_kernel_binding": owner.get("_v076_time_kernel") == kernel, "owner_projection_binding": owner.get("_v076_projection_port") == flow,
		"adapter_valid": is_instance_valid(adapter), "adapter_child": is_instance_valid(adapter) and adapter.get_parent() == flow,
		"adapter_script": adapter.get_script().resource_path if is_instance_valid(adapter) and adapter.get_script() != null else ""}
	var binding: Dictionary = ctx["binding"] as Dictionary
	_expect(bool(binding["composition_ready"]) and bool(binding["production_ready"]) and bool(binding["monster_ready"]) and bool(binding["owner_kernel_binding"]) and bool(binding["owner_projection_binding"]) and current_scene == main,
		label + " actual production readiness and binding, no fake-ready fields")
	if not bool(binding["production_ready"]) or not bool(binding["monster_ready"]):
		await _dispose(ctx)
		return {}
	_expect(bool(flow.get("_v076_map_worker_candidate_enabled")) and bool(flow.call("_v076_bounded_ui_port_valid")), label + " worker and bounded UI gates ON in both arms")
	for node: Node in main.find_children("CoachSkipAll", "Button", true, false):
		var button: Button = node as Button
		if button != null and button.is_visible_in_tree() and not button.disabled:
			button.emit_signal("pressed")
	await _frames(4)
	var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	if menu != null and menu.has_method("close_to_table"):
		menu.call("close_to_table")
	await _drain(ctx, "view-only setup")
	_expect(int(kernel.call("current_tick")) == 0 and int(owner.get("_clock_msec")) == 0, label + " genesis precedes any world Tick")
	_checkpoint(ctx, "genesis")
	var actor: String = str(owner.call("local_player_id"))
	var option: Dictionary = {}
	for choice: Dictionary in owner.call("legal_card_actions", actor) as Array:
		if str(choice.get("card_origin_class", "")) == "starter_bootstrap" and str(choice.get("action_domain", "facility")) == "facility" and int(choice.get("asset_cost", -1)) == 0 and str(choice.get("occupancy", "")) == "empty":
			option = choice.duplicate(true)
			break
	_expect(not option.is_empty(), label + " legal zero-cost permanent Starter BUILD_NEW")
	if option.is_empty():
		await _dispose(ctx)
		return {}
	var queued: Dictionary = _intent(ctx, "card.queue", {"card_instance_id": str(option["card_instance_id"]), "target_slot_id": str(option["target_slot_id"])})
	_expect(bool(queued.get("accepted", false)), label + " official Starter queue")
	if not bool(queued.get("accepted", false)) or not await _drain(ctx, "queue"):
		await _dispose(ctx)
		return {}
	_checkpoint(ctx, "queue")
	var locked: Dictionary = _intent(ctx, "submission.lock", {})
	_expect(bool(locked.get("accepted", false)), label + " official local lock")
	if not bool(locked.get("accepted", false)) or not await _drain(ctx, "lock"):
		await _dispose(ctx)
		return {}
	_checkpoint(ctx, "lock")
	_expect(bool(_intent(ctx, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), label + " original typed 1x pace")
	await _drain(ctx, "pace")
	var deadline: int = Time.get_ticks_msec() + 180000
	while not _last_actor_ready(ctx) and str(owner.call("phase")) not in ["settled", "failed", "terminal_draining"] and int(ctx["calls"]) < MAX_CALLS and Time.get_ticks_msec() < deadline and not _budget_failed:
		await _production_step(ctx)
		if _native_fault(ctx):
			break
		if int(ctx["elapsed_calls"]) >= 8 and int(kernel.call("current_tick")) == 0:
			_expect(false, label + " eight official nonheld Kernel intervals remained at Tick0; stop harness starvation early")
			break
	_expect(_last_actor_ready(ctx), label + " original Kernel/AI reaches maintenance with all actual other actors done")
	_expect(bool(_intent(ctx, "ui.pacing.set", {"multiplier": 0}).get("accepted", false)), label + " official Pause at exact maintenance boundary")
	await _drain(ctx, "ready")
	if not _last_actor_ready(ctx) or _budget_failed:
		await _dispose(ctx)
		return {}
	var built: bool = false
	for slot: Dictionary in owner.call("_public_facility_slots") as Array:
		if str(slot.get("slot_id", "")) == str(option["target_slot_id"]) and str(slot.get("owner_id", "")) == actor and int(slot.get("rank", 0)) >= 1 and not str(slot.get("facility_id", "")).is_empty():
			built = true
	_expect(built, label + " selected Starter really built by original resolution")
	_checkpoint(ctx, "maintenance-before")
	var batch_before: int = int(owner.get("_batch_number"))
	var tick_before: int = int(kernel.call("current_tick"))
	var stream_start: int = (ctx["stream"] as Array).size()
	var clean: bool = not bool(owner.get("_projection_emit_coalesced")) and not bool(owner.get("_projection_emit_pending")) and not bool(owner.get("_v076_projection_flush_scheduled"))
	_expect(clean, label + " original emission boundary is clean before actual finish")
	var finished: Dictionary = _intent(ctx, "maintenance.finish", {})
	_expect(bool(finished.get("accepted", false)), label + " real last-actor maintenance.finish accepted")
	var kinds: Array[String] = []
	for entry: Dictionary in flow.get("_v076_projection_fifo") as Array:
		kinds.append(str(entry.get("kind", "")))
	var source: String = FileAccess.get_sha256("res://scripts/v075_runtime/v075_application_flow.gd")
	_expect(kinds.has("captured_projection") == enabled if source == CANDIDATE_FLOW_SHA else not enabled, label + " actual isolated maintenance capture branch proof; ON original is not a candidate pass")
	_expect(int(owner.get("_batch_number")) == batch_before + 1 and str(owner.call("phase")) == "submission", label + " same synchronous original next batch")
	_expect(int(kernel.call("current_tick")) == tick_before, label + " maintenance command creates no time Tick")
	_expect((owner.get("_final_settlement") as Dictionary).is_empty(), label + " no premature first-batch standard final settlement")
	var committed: PackedByteArray = _authority_bytes(ctx)
	_expect(await _drain(ctx, "maintenance FIFO"), label + " complete original finish FIFO drains")
	_expect(_authority_bytes(ctx) == committed, label + " display drain leaves full known rule/economic authority unchanged")
	var receipts: int = 0
	for raw: PackedByteArray in (ctx["stream"] as Array).slice(stream_start):
		var event: Dictionary = bytes_to_var(raw) as Dictionary
		if str(event.get("channel", "")) == "receipt_ready" and var_to_bytes(event.get("dto", {})) == var_to_bytes(finished):
			receipts += 1
	_expect(receipts == 1, label + " whole finish application receipt emitted exactly once")
	_expect(bool(Asset.validation_report(owner.get("_asset_state")).get("valid", false)) and bool(PublicBatch.validation_report(owner.get("_facility_state")).get("valid", false)), label + " original complete Asset/Facility validation")
	_checkpoint(ctx, "maintenance-after-drain")
	_expect((ctx["faults"] as Array).is_empty() and not _native_fault(ctx), label + " no genuine native fault")
	var path: String = label + ".complete-ordered-events.bin"
	var raw_path: String = _root_path.path_join(path)
	var raw_file: FileAccess = FileAccess.open(raw_path, FileAccess.READ)
	var raw_length: int = raw_file.get_length() if raw_file != null else 0
	var complete: bool = _recording_complete and raw_file != null
	if raw_file != null:
		raw_file.close()
	var result: Dictionary = {"label": label, "enabled": enabled, "stream": ctx["stream"], "commands": ctx["commands"], "authority_steps": ctx["authority_steps"], "authority": _authority_bytes(ctx),
		"gateway_rows": ctx["gateway_rows"], "binding": ctx["binding"], "snapshot_count": ctx["snapshots"], "raw_path": raw_path, "raw_bytes": raw_length, "raw_sha256": FileAccess.get_sha256(raw_path), "raw_complete": complete,
		"finish_boundary": {"batch_before": batch_before, "batch_after": owner.get("_batch_number"), "phase_after": owner.call("phase"), "tick": kernel.call("current_tick"), "fifo_kinds": kinds, "clean": clean, "finish_receipt_sha256": _sha(var_to_bytes(finished))},
		"calls": ctx["calls"], "elapsed_calls": ctx["elapsed_calls"], "pending_calls": ctx["pending_calls"]}
	_lanes.append(result)
	await _dispose(ctx)
	return result

func _last_actor_ready(ctx: Dictionary) -> bool:
	var owner: Node = ctx["owner"]
	if str(owner.call("phase")) != "maintenance":
		return false
	var local: String = str(owner.call("local_player_id"))
	var done: Dictionary = owner.get("_maintenance_done") as Dictionary
	if bool(done.get(local, false)):
		return false
	for actor: String in owner.call("player_ids") as Array:
		if actor != local and not bool(done.get(actor, false)):
			return false
	return true

func _production_step(ctx: Dictionary) -> void:
	var flow: Node = ctx["flow"]
	var owner: Node = ctx["owner"]
	var kernel: Node = ctx["kernel"]
	var held: bool = int(flow.get("_v076_ai_pending_tick")) > 0 or bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) or bool(owner.get("_projection_emit_pending")) or bool(owner.get("_v076_projection_flush_scheduled"))
	var input_us: int = 0 if held else int(kernel.call("next_tick_elapsed_input_us"))
	_expect(held or input_us > 0, str(ctx["label"]) + " original Kernel interval available")
	flow.call("_process", float(input_us) / 1000000.0)
	ctx["calls"] = int(ctx["calls"]) + 1
	ctx["elapsed_calls"] = int(ctx["elapsed_calls"]) + int(not held)
	ctx["pending_calls"] = int(ctx["pending_calls"]) + int(held)
	await process_frame

func _native_fault(ctx: Dictionary) -> bool:
	var flow: Node = ctx["flow"]
	var kernel: Node = ctx["kernel"]
	return not str(flow.get("_v076_ai_pending_fault")).is_empty() or not str(flow.get("_v076_projection_barrier_fault")).is_empty() or not str(kernel.get("_world_consumer_failure")).is_empty()

func _record_event(dto: Dictionary, channel: String, ctx: Dictionary) -> void:
	_record_full({"channel": channel, "dto": dto.duplicate(true)}, ctx)
	if channel == "runtime_fault_presented":
		(ctx["faults"] as Array).append(dto.duplicate(true))

func _record_projection(dto: Dictionary, ctx: Dictionary) -> void:
	_record_full({"channel": "projection_changed", "dto": dto.duplicate(true)}, ctx)
	ctx["snapshots"] = int(ctx["snapshots"]) + 1
	var label: String = str(ctx["label"])
	var owner: Node = ctx["owner"]
	var viewer: String = str(dto.get("viewer_id", ""))
	var identity: Dictionary = (dto.get("map_player_read_model_identity", {}) as Dictionary).duplicate(true)
	var adapter: RefCounted = (owner.get("_player_map_adapters") as Dictionary).get(viewer) as RefCounted
	var valid: bool = is_instance_valid(adapter) and adapter.get_script() == NativeAdapter and identity.size() == IDENTITY_FIELDS.size()
	for field: String in IDENTITY_FIELDS:
		valid = valid and identity.has(field)
	if valid:
		valid = identity == (adapter.call("read_model_identity") as Dictionary) and str(identity.get("adapter_instance_id", "")) == str(adapter.get_instance_id()) and str(identity.get("viewer_id", "")) == viewer
	_expect(valid, label + " each complete event proves whole registered native producer identity")
	if not valid:
		return
	var before: PackedByteArray = _authority_bytes(ctx)
	var model: Array = adapter.call("_read_model_values") as Array
	_expect(model.size() == 3, label + " complete actual registered model shape")
	if model.size() != 3:
		return
	_expect(var_to_bytes(model[0]) == var_to_bytes(dto.get("map_player_projection", {})), label + " full published map equals registered native model")
	var expected: Dictionary = {"identity": identity, "region_count": int((model[0] as Dictionary).get("region_count", 0)), "entries": (model[0] as Dictionary).get("target_rail_region_entries", []), "region_popups": model[1]}
	var fresh: Dictionary = owner.call("read_player_map_target_rail_model", identity, "") as Dictionary
	_expect(var_to_bytes(fresh) == var_to_bytes(expected), label + " complete authorized region target gateway equals actual model")
	var ids: Array[String] = []
	for entry: Dictionary in (model[0] as Dictionary).get("target_rail_target_entries", []) as Array:
		var card: String = str(entry.get("card_instance_id", ""))
		if not card.is_empty() and not ids.has(card):
			ids.append(card)
	for card: String in ids:
		var selected: Array = []
		for entry: Dictionary in (model[0] as Dictionary).get("target_rail_target_entries", []) as Array:
			if str(entry.get("card_instance_id", "")) == card:
				selected.append(entry)
		var expected_card: Dictionary = {"identity": identity, "region_count": expected["region_count"], "entries": selected, "region_popups": model[1]}
		_expect(var_to_bytes(owner.call("read_player_map_target_rail_model", identity, card)) == var_to_bytes(expected_card), label + " selected-card full gateway equals authorized model")
	var wrong: Dictionary = identity.duplicate(true)
	wrong["input_generation"] = int(identity.get("input_generation", 0)) + 1
	_expect((owner.call("read_player_map_target_rail_model", wrong, "") as Dictionary).is_empty(), label + " detached forged generation denied without native state write")
	var prior: Dictionary = ctx["prior_identity"] as Dictionary
	var prior_result: Dictionary = {}
	if not prior.is_empty():
		prior_result = owner.call("read_player_map_target_rail_model", prior, "") as Dictionary
		_expect(prior_result.is_empty() if prior != identity else var_to_bytes(prior_result) == var_to_bytes(fresh), label + " changed whole identity rejects prior lease; identical memo identity reuses exact current model")
	_expect(_authority_bytes(ctx) == before, label + " every gateway read preserves full known authority")
	(ctx["gateway_rows"] as Array).append({"publication": int(ctx["snapshots"]), "identity": identity, "actual_native": true, "selected_card_count": ids.size(),
		"prior_changed": not prior.is_empty() and prior != identity, "prior_rejected": not prior.is_empty() and prior_result.is_empty(), "actual_map_sha256": _sha(var_to_bytes(model[0])), "gateway_sha256": _sha(var_to_bytes(fresh))})
	ctx["prior_identity"] = identity.duplicate(true)

func _record_full(event: Dictionary, ctx: Dictionary) -> void:
	if _budget_failed:
		_recording_complete = false
		return
	var bytes: PackedByteArray = var_to_bytes(event)
	if _directory_bytes(BUDGET_ROOT) + bytes.size() + 8 > OUTPUT_BUDGET - REPORT_RESERVE:
		_fail_budget("Next complete framed event exceeds shared 0.25GiB; no silent truncation")
		return
	var path: String = _root_path.path_join(str(ctx["label"]) + ".complete-ordered-events.bin")
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE_READ)
	if file == null:
		_expect(false, "complete E-only framed event file open")
		_recording_complete = false
		return
	file.seek_end()
	file.store_64(bytes.size())
	file.store_buffer(bytes)
	file.close()
	(ctx["stream"] as Array).append(bytes)

func _authority_bytes(ctx: Dictionary) -> PackedByteArray:
	var owner: Node = ctx["owner"]
	var result: Dictionary = {"owner_complete": bytes_to_var(_capture.call("complete_bytes", owner, ctx["kernel"]) as PackedByteArray), "acquisition": {}, "victory": {}}
	var acquisition: Dictionary = result["acquisition"] as Dictionary
	acquisition["track_full"] = (owner.get("_track_core") as RefCounted).call("core_authority_v1")
	acquisition["port_full_journal"] = (owner.get("_track_port") as RefCounted).call("capture_receipt_journal_v1")
	acquisition["routers"] = {}
	acquisition["participants"] = {}
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: RefCounted = routers[role] as RefCounted
		(acquisition["routers"] as Dictionary)[role] = {"bindings": (router.get("_reservation_bindings") as Dictionary).duplicate(true), "sequence": router.get("_reservation_sequence")}
	for actor: String in owner.call("player_ids") as Array:
		(acquisition["participants"] as Dictionary)[actor] = {}
		for role: String in ["cash", "personal_discard", "commodity_slot"]:
			var participant: RefCounted = ((routers[role] as RefCounted).get("_participants_by_actor") as Dictionary)[actor] as RefCounted
			(acquisition["participants"][actor] as Dictionary)[role] = participant.call("capture_checkpoint_v1")
	var victory: Dictionary = result["victory"] as Dictionary
	for field: String in ["_victory_qualification_latched", "_victory_settlement_pending", "_victory_qualification_source_revision", "_victory_qualification_batch_number", "_terminal_drain_started_tick", "_terminal_drain_deadline_tick", "_terminal_drain_deadlock_count", "_accepted_action_loss_at_terminal_count", "_new_major_round_after_qualification_count", "_final_settlement_presentation_count", "_final_settlement_public_log_count", "_v076_world_time_enabled", "_v076_last_committed_tick"]:
		victory[field] = owner.get(field)
	var issuer: RefCounted = owner.get("_victory_authority") as RefCounted
	victory["issuer_identity"] = issuer.call("victory_authority_identity_v1")
	victory["issuer_source_revision"] = issuer.get("_current_source_revision")
	victory["issuer_complete_proof_journal"] = (issuer.get("_issued_proofs") as Dictionary).duplicate(true)
	return var_to_bytes(result)

func _checkpoint(ctx: Dictionary, label: String) -> void:
	var bytes: PackedByteArray = _authority_bytes(ctx)
	var path: String = str(ctx["label"]) + "." + label + ".complete-authority.bin"
	var complete: bool = _write_bytes(path, bytes)
	(ctx["authority_steps"] as Array).append({"case": label, "bytes": bytes, "path": _root_path.path_join(path), "sha256": _sha(bytes), "complete": complete})

func _drain(ctx: Dictionary, label: String) -> bool:
	var flow: Node = ctx["flow"]
	var owner: Node = ctx["owner"]
	for index: int in range(MAX_DRAIN):
		if _budget_failed or _native_fault(ctx):
			_expect(false, str(ctx["label"]) + " original fault or budget during " + label)
			return false
		var pending: bool = int(flow.get("_v076_ai_pending_tick")) > 0 or bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)) or bool(owner.get("_projection_emit_pending")) or bool(owner.get("_v076_projection_flush_scheduled"))
		if not pending:
			return true
		flow.call("_process", 0.0)
		await process_frame
	_expect(false, str(ctx["label"]) + " original FIFO/timer drain timeout " + label)
	return false

func _intent(ctx: Dictionary, kind: String, parameters: Dictionary = {}) -> Dictionary:
	var flow: Node = ctx["flow"]
	var intent: Dictionary = flow.call("issue_intent", kind, parameters) as Dictionary
	var receipt: Dictionary = flow.call("submit_intent", intent) as Dictionary
	(ctx["commands"] as Array).append({"intent": intent.duplicate(true), "receipt": receipt.duplicate(true)})
	return receipt

func _compare(a: Dictionary, b: Dictionary, label: String) -> void:
	_expect(a["authority"] == b["authority"], label + " raw full known authority after next batch")
	_expect(a["commands"] == b["commands"], label + " full typed intents/returned receipts in order")
	var authorities_a: Array = a["authority_steps"] as Array
	var authorities_b: Array = b["authority_steps"] as Array
	_expect(authorities_a.size() == authorities_b.size(), label + " major checkpoint count")
	for index: int in range(mini(authorities_a.size(), authorities_b.size())):
		_expect((authorities_a[index] as Dictionary)["case"] == (authorities_b[index] as Dictionary)["case"] and (authorities_a[index] as Dictionary)["bytes"] == (authorities_b[index] as Dictionary)["bytes"], label + " raw full authority at boundary " + str(index))
	var left: Array = a["stream"] as Array
	var right: Array = b["stream"] as Array
	_expect(left.size() == right.size(), label + " complete actual event count")
	var differences: Array[Dictionary] = []
	for index: int in range(mini(left.size(), right.size())):
		var event_a: Dictionary = bytes_to_var(left[index] as PackedByteArray) as Dictionary
		var event_b: Dictionary = bytes_to_var(right[index] as PackedByteArray) as Dictionary
		_expect(event_a["channel"] == event_b["channel"], label + " complete FIFO channel order " + str(index))
		if str(event_a["channel"]) != "projection_changed":
			_expect((left[index] as PackedByteArray) == (right[index] as PackedByteArray), label + " full deck/receipt/final bytes " + str(index))
		if (left[index] as PackedByteArray) != (right[index] as PackedByteArray):
			var paths: Array[String] = []
			_diff(event_a, event_b, "event", paths)
			differences.append({"index": index, "channel": event_a["channel"], "full_differing_paths": paths, "a_sha256": _sha(left[index] as PackedByteArray), "b_sha256": _sha(right[index] as PackedByteArray)})
	var raw_equal: bool = left == right
	if not raw_equal:
		_strict_failures.append(label + " raw complete DTO/FIFO equality differs; every identity/generation field retained")
	_comparisons.append({"case": label, "raw_full_equal": raw_equal, "events_a": left.size(), "events_b": right.size(), "differences": differences,
		"numeric_generation_equality_is_not_semantic_oracle": true, "raw_fields_removed": 0, "a_path": a["raw_path"], "b_path": b["raw_path"]})

func _write_bytes(filename: String, bytes: PackedByteArray) -> bool:
	if _budget_failed or _directory_bytes(BUDGET_ROOT) + bytes.size() > OUTPUT_BUDGET - REPORT_RESERVE:
		_fail_budget("Complete artifact exceeds shared 0.25GiB: " + filename)
		return false
	var file: FileAccess = FileAccess.open(_root_path.path_join(filename), FileAccess.WRITE)
	if file == null:
		_expect(false, "E-only complete artifact open " + filename)
		_recording_complete = false
		return false
	file.store_buffer(bytes)
	file.close()
	return true

func _directory_bytes(path: String) -> int:
	var directory: DirAccess = DirAccess.open(path)
	if directory == null:
		return OUTPUT_BUDGET
	var total: int = 0
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		if entry not in [".", ".."]:
			var full: String = path.path_join(entry)
			if directory.is_link(entry):
				return OUTPUT_BUDGET # Never follow a link out of evidence namespace.
			elif directory.current_is_dir():
				total += _directory_bytes(full)
			else:
				var file: FileAccess = FileAccess.open(full, FileAccess.READ)
				if file == null:
					return OUTPUT_BUDGET
				total += file.get_length()
		entry = directory.get_next()
	directory.list_dir_end()
	return total

func _fail_budget(reason: String) -> void:
	if not _budget_failed:
		_budget_failed = true
		_recording_complete = false
		_budget_reason = reason
		_expect(false, reason)

func _dispose(ctx: Dictionary) -> void:
	var main: Node = ctx["main"]
	if current_scene == main:
		current_scene = null
	if is_instance_valid(main):
		main.queue_free()
	await _frames(4)

func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)
		print("MAINTENANCE_TYPED_FAIL|" + label)

func _finish() -> void:
	var summaries: Array[Dictionary] = []
	for lane: Dictionary in _lanes:
		var authorities: Array[Dictionary] = []
		for row: Dictionary in lane["authority_steps"] as Array:
			authorities.append({"case": row["case"], "bytes": (row["bytes"] as PackedByteArray).size(), "sha256": row["sha256"], "path": row["path"], "complete": row["complete"]})
		summaries.append({"label": lane["label"], "enabled": lane["enabled"], "events": (lane["stream"] as Array).size(), "projections": lane["snapshot_count"],
			"raw_path": lane["raw_path"], "raw_bytes": lane["raw_bytes"], "raw_sha256": lane["raw_sha256"], "raw_complete": lane["raw_complete"],
			"authority_steps": authorities, "authority_final_sha256": _sha(lane["authority"] as PackedByteArray), "binding": lane["binding"], "gateway_proofs": lane["gateway_rows"],
			"finish_boundary": lane["finish_boundary"], "calls": lane["calls"], "elapsed_calls": lane["elapsed_calls"], "pending_calls": lane["pending_calls"]})
	var report: Dictionary = {"schema": "V076MaintenanceFinishTypedContractDraft20261014", "status": "FAIL" if not _failures.is_empty() or not _strict_failures.is_empty() else "PASS",
		"semantic_status": "FAIL" if not _failures.is_empty() else "PASS", "strict_raw_dto_status": "FAIL" if not _strict_failures.is_empty() else "PASS", "checks": _checks,
		"failures": _failures, "strict_raw_failures_retained": _strict_failures, "evidence_class": "typed_component", "natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false,
		"pixel_readbacks": 0, "physical_input": 0, "authority_injection": false, "producer_registration_injection": false, "attempted_lanes": {"OFF": 2, "ON": 1},
		"seed": 900626424, "players": 4, "regions": 16, "viewport": "1600x960", "flag": FLAG, "source_sha256": FileAccess.get_sha256("res://scripts/v075_runtime/v075_application_flow.gd"),
		"budget_root": BUDGET_ROOT, "output_budget_bytes": OUTPUT_BUDGET, "raw_recording_complete": _recording_complete, "budget_failed": _budget_failed, "budget_failure_reason": _budget_reason,
		"root_bytes_before_report": _directory_bytes(BUDGET_ROOT), "raw_events_format": "Framed ordered records: repeated uint64 length + var_to_bytes({channel,dto}); every complete raw DTO retained, no normalization",
		"comparisons": _comparisons, "lanes": summaries, "UNTESTED": ["Standard terminal major-round revalidation: first 4p macro boundary is not full major round; no injected threshold or chapter override", "Non-last actor maintenance finish", "Begin/end or worker failure injection", "Worker OFF/unbounded UI fallback", "Save/resume", "Natural GUI/physical long-frame pacing"]}
	var text: PackedByteArray = JSON.stringify(report, "\t", true).to_utf8_buffer()
	if _directory_bytes(BUDGET_ROOT) + text.size() > OUTPUT_BUDGET:
		push_error("Complete report would exceed shared 0.25GiB; test FAIL, no report truncation")
		quit(1)
		return
	var file: FileAccess = FileAccess.open(_root_path.path_join("maintenance-finish-typed-contract.json"), FileAccess.WRITE)
	if file == null:
		push_error("Maintenance E final report cannot open")
		quit(1)
		return
	file.store_buffer(text)
	file.close()
	print("V076_MAINTENANCE_FINISH_TYPED_CONTRACT|semantic=%s|strict_raw=%s|checks=%d|recording_complete=%s" % [report["semantic_status"], report["strict_raw_dto_status"], _checks, str(_recording_complete)])
	quit(0 if _failures.is_empty() and _strict_failures.is_empty() else 1)

func _diff(a: Variant, b: Variant, path: String, result: Array[String]) -> void:
	if typeof(a) != typeof(b):
		result.append(path + ".TYPE")
	elif a is Dictionary:
		var left: Dictionary = a as Dictionary
		var right: Dictionary = b as Dictionary
		for key: Variant in left:
			if not right.has(key):
				result.append(path + "." + str(key) + ".MISSING")
			else:
				_diff(left[key], right[key], path + "." + str(key), result)
		for key: Variant in right:
			if not left.has(key):
				result.append(path + "." + str(key) + ".ADDED")
	elif a is Array:
		var left: Array = a as Array
		var right: Array = b as Array
		if left.size() != right.size():
			result.append(path + ".SIZE")
		for index: int in range(mini(left.size(), right.size())):
			_diff(left[index], right[index], path + "." + str(index), result)
	elif a != b:
		result.append(path)


func _sha(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()


func _frames(count: int) -> void:
	for index: int in range(count):
		await process_frame

