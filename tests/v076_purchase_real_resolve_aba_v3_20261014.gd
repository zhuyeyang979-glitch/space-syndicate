extends "res://tests/v076_purchase_identity_freshness_closure_20261014.gd"
# E-only draft. NOT PARSED / NOT RUN. Uses purchase-only DFAA Flow source.
# Inherited original five strict DTO failures remain; no existing test is edited.
# Replaces only the separate post-baseline probe with lawful queue/lock/resolve.
# Actual authority is never rewound: A/B/A uses one independent read-only adapter.
const PURCHASE_ONLY_FLOW_SHA := "dfaa996aed9669a1489b5abbe06f25461bdff72e22528053cb36a5c92108eb6c"
var _remaining_rows: Array[Dictionary] = []
var _actual_resolved_aba_pairs: Dictionary = {}
var _activation_rows: Array[Dictionary] = []

func _lane(label: String, enabled: bool) -> Dictionary:
	OS.set_environment(FLAG, "1" if enabled else "0")
	var main: Node = MainScene.instantiate()
	var flow: Node = main.get_node_or_null("V075RuntimeComposition")
	if flow == null:
		_expect(false, label + " authored Main Flow missing")
		main.free()
		return {}
	# Follow the known actual-Main component activation order: add authored
	# scene, assign current_scene, allow ordinary ready/deferred lobby work, THEN
	# disable only automatic Flow wall driving while this QA supplies intervals.
	root.add_child(main)
	current_scene = main
	await _frames(4)
	_activation_rows.append(_activation_observation(main, flow, label, "Main ready before disable"))
	_expect(main.is_node_ready() and flow.is_node_ready() and current_scene == main,
		label + " actual Main/Flow naturally ready and current_scene active before QA wall driving disabled")
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
	var kernel: Node = flow.get_node_or_null("V076DeterministicKernel")
	var screen: Node = main.get_node_or_null("V075GameScreen")
	var ctx: Dictionary = {"label": label, "enabled": enabled, "main": main, "flow": flow, "owner": owner, "kernel": kernel, "screen": screen,
		"stream": [], "projections": [], "mapped_projections": [], "receipts": [], "snapshots": [], "steps": [], "commands": [], "identity_proofs": [], "faults": []}
	_expect(owner != null and kernel != null and screen != null, label + " native authored nodes present")
	if owner == null or kernel == null or screen == null:
		await _dispose(ctx)
		return {}
	_expect(flow.get_script() == NativeFlow and owner.get_script() == NativeOwner and owner.get_parent() == flow,
		label + " actual native Flow/Owner ancestry")
	_expect(bool(flow.get("_v076_map_worker_candidate_enabled")), label + " worker gate ON in both arms")
	_expect(bool(flow.call("_v076_bounded_ui_port_valid")), label + " real bounded UI port valid")
	for channel: String in CHANNELS:
		_expect(flow.has_signal(channel), label + " official signal " + channel)
		if flow.has_signal(channel):
			flow.connect(channel, _record_event.bind(channel, ctx))
	flow.connect("projection_changed", _record_projection.bind(ctx))
	var started: Dictionary = _intent(ctx, "new_game.start", {"player_count": 4, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_expect(bool(started.get("accepted", false)), label + " legal ordinary 4p/16/seed900626424 genesis")
	if not bool(started.get("accepted", false)) or not await _drain(ctx, "genesis"):
		await _dispose(ctx)
		return {}
	_activation_rows.append(_activation_observation(main, flow, label, "After official new_game.start and genesis FIFO"))
	var coach_skip: Button = main.find_child("CoachSkipAll", true, false) as Button
	_activation_rows.append(_activation_observation(main, flow, label, "Before existing coach/menu dismiss"))
	if coach_skip != null and coach_skip.is_inside_tree() and coach_skip.is_visible_in_tree() and not coach_skip.disabled:
		# View-only normal handler, same actual native Button action as natural QA.
		coach_skip.emit_signal("pressed")
		await _frames(1)
		await _drain(ctx, "existing CoachSkipAll normal button handler")
	_activation_rows.append(_activation_observation(main, flow, label, "After existing CoachSkipAll handler if visible"))
	var menu: Node = main.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	_expect(menu != null and menu.has_method("close_to_table"), label + " actual normal menu table-return port exists")
	if menu != null and menu.has_method("close_to_table"):
		_expect(bool(menu.call("close_to_table")), label + " existing normal menu close_to_table resumes actual table")
		await _drain(ctx, "normal table activation")
	_activation_rows.append(_activation_observation(main, flow, label, "After existing close_to_table and FIFO"))
	_expect(int(kernel.call("current_tick")) == 0 and int(owner.get("_clock_msec")) == 0,
		label + " no world tick advanced by component setup")
	# Retain exact setup authority but isolate acquisition signal slice.
	ctx["stream"] = []
	ctx["projections"] = []
	ctx["mapped_projections"] = []
	ctx["receipts"] = []
	ctx["identity_proofs"] = []
	ctx["commands"] = []
	_store_authority(ctx, "initial")
	var first_source: String = ""
	var acquisitions: int = 0
	for kind: String in ["normal_card", "commodity_card", "normal_card"]:
		var offer: Dictionary = _offer(owner, kind)
		if offer.is_empty():
			_rows.append({"lane": label, "case": "stock unavailable", "kind": kind, "coverage": "UNTESTED", "reason": "No legal local offer; no card/resource injected"})
			continue
		var source: String = str(offer["instance_id"])
		var actor: String = str(owner.call("local_player_id"))
		var cash_before: int = _credits(owner, actor)
		var before_zones: Dictionary = owner.call("_v076_owner_private_card_zone_snapshot", actor) as Dictionary
		var stream_start: int = (ctx["stream"] as Array).size()
		var projection_start: int = (ctx["projections"] as Array).size()
		var clean_emit_boundary: bool = not bool(owner.get("_projection_emit_coalesced")) and not bool(owner.get("_projection_emit_pending")) and not bool(owner.get("_v076_projection_flush_scheduled"))
		_expect(clean_emit_boundary, label + " real purchase begins at original clean emission boundary")
		var intent: Dictionary = flow.call("issue_intent", "track.acquire", {"source_instance_id": source}) as Dictionary
		var receipt: Dictionary = flow.call("submit_intent", intent) as Dictionary
		var actual_fifo: Array = (flow.get("_v076_projection_fifo") as Array).duplicate(true)
		var actual_kinds: Array[String] = []
		for entry: Dictionary in actual_fifo:
			actual_kinds.append(str(entry.get("kind", "")))
		if bool(receipt.get("accepted", false)):
			_expect(actual_kinds.has("captured_projection") == enabled, label + " actual FIFO proves candidate capture branch instead of silent fallback")
		_rows.append({"lane": label, "case": "actual purchase branch proof", "source": source, "clean_emit_boundary": clean_emit_boundary, "fifo_kinds": actual_kinds})
		(ctx["commands"] as Array).append({"intent": intent.duplicate(true), "receipt": receipt.duplicate(true)})
		_expect(bool(receipt.get("accepted", false)), label + " actual typed acquisition accepted " + kind)
		if not bool(receipt.get("accepted", false)):
			await _drain(ctx, "failed legal acquire")
			break
		acquisitions += 1
		if first_source.is_empty():
			first_source = source
		_expect(_credits(owner, actor) == cash_before - (OwnerBase.CashParticipant.NORMAL_CARD_PURCHASE_CASH_PRICE if kind == "normal_card" else 0),
			label + " synchronous original fixed cash fee, no wait for animation " + kind)
		var after_zones: Dictionary = owner.call("_v076_owner_private_card_zone_snapshot", actor) as Dictionary
		_expect(int(after_zones.get("hand_count", -1)) == int(before_zones.get("hand_count", -1)),
			label + " acquire never injects ordinary card directly into hand")
		if kind == "normal_card":
			_expect(int(after_zones.get("discard_count", -1)) == int(before_zones.get("discard_count", -1)) + 1,
				label + " legal paid normal card reaches native discard")
		else:
			_expect((after_zones.get("commodity_inventory", []) as Array).size() == (before_zones.get("commodity_inventory", []) as Array).size() + 1,
				label + " legal free commodity reaches native separate inventory")
		var committed: PackedByteArray = _authority_bytes(ctx)
		# Real duplicate click during issued display barrier: no new fee, no second
		# acquisition call, no authority/audit mutation. Keep official rejection DTO.
		if acquisitions == 1:
			_expect(bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false)), label + " actual post-purchase FIFO barrier present")
			var repeated: Dictionary = flow.call("submit_intent", intent) as Dictionary
			_expect(not bool(repeated.get("accepted", false)) and str(repeated.get("reason_code", "")) == "projection_publication_pending",
				label + " repeated pending typed purchase denied at existing intake")
			_expect(_authority_bytes(ctx) == committed, label + " pending duplicate preserves complete authority including audit")
			(ctx["commands"] as Array).append({"case": "pending_duplicate", "intent": intent.duplicate(true), "receipt": repeated.duplicate(true)})
		if not await _drain(ctx, "purchase.%d" % acquisitions):
			break
		_expect(_authority_bytes(ctx) == committed, label + " existing FIFO drain preserves complete committed authority")
		_expect(int(kernel.call("current_tick")) == 0, label + " display drain leaves Kernel tick zero")
		var emitted: int = 0
		for event: Dictionary in (ctx["stream"] as Array).slice(stream_start):
			if str(event.get("channel", "")) == "receipt_ready" and (event.get("dto", {}) as Dictionary) == receipt:
				emitted += 1
		_expect(emitted == 1, label + " committed complete typed receipt emitted exactly once")
		_expect((ctx["projections"] as Array).size() > projection_start, label + " successful purchase publishes real complete DTO")
		_store_authority(ctx, "purchase.%d" % acquisitions)
		(ctx["steps"] as Array).append({"case": "acquire", "kind": kind, "source": source, "cash_before": cash_before,
			"cash_after": _credits(owner, actor), "stream_start": stream_start, "stream_end": (ctx["stream"] as Array).size(), "receipt": receipt.duplicate(true)})
	_expect(acquisitions > 0 and not first_source.is_empty(), label + " at least one lawful purchase actually exercised")
	# Fresh post-drain repeat invokes normal Owner guard and its existing audit
	# increments. Full before/after retained; only exact two inherited audit fields
	# are adjusted in expected copy. No authority fields are removed or normalized.
	if not first_source.is_empty():
		await _rejection(ctx, "already acquired source", first_source)
	await _rejection(ctx, "nonexistent source", "source.contract.nonexistent")
	_expect((ctx["faults"] as Array).is_empty(), label + " no production runtime fault")
	var result: Dictionary = {"label": label, "enabled": enabled, "authority": _authority_bytes(ctx),
		"snapshots": (ctx["snapshots"] as Array).duplicate(true), "stream": (ctx["stream"] as Array).duplicate(true),
		"projections": (ctx["projections"] as Array).duplicate(true), "mapped_projections": (ctx["mapped_projections"] as Array).duplicate(true),
		"identity_proofs": (ctx["identity_proofs"] as Array).duplicate(true), "commands": (ctx["commands"] as Array).duplicate(true),
		"steps": (ctx["steps"] as Array).duplicate(true), "publication": flow.call("projection_publication_snapshot"),
		"bounded_ui": flow.call("bounded_ui_publication_snapshot"), "source_sha256": _source_hashes()}
	_write_variant(label + ".raw-complete.bin", result)
	_lane_results.append(result)
	await _dispose(ctx)
	return result


func _lawful_queue_remove_probe(ctx: Dictionary) -> void:
	var label: String = str(ctx["label"])
	var flow: Node = ctx["flow"]
	var owner: Node = ctx["owner"]
	var kernel: Node = ctx["kernel"]
	_fresh_expect(FileAccess.get_sha256("res://scripts/v075_runtime/v075_application_flow.gd") == PURCHASE_ONLY_FLOW_SHA, label + " isolated purchase-only DFAA source; no maintenance branch")
	if FileAccess.get_sha256("res://scripts/v075_runtime/v075_application_flow.gd") != PURCHASE_ONLY_FLOW_SHA:
		return
	var actor: String = str(owner.call("local_player_id"))
	var option: Dictionary = {}
	for value: Dictionary in owner.call("legal_card_actions", actor) as Array:
		if str(value.get("card_origin_class", "")) == "starter_bootstrap" and str(value.get("action_domain", "facility")) == "facility" and int(value.get("asset_cost", -1)) == 0 and str(value.get("occupancy", "")) == "empty":
			option = value.duplicate(true)
			break
	_fresh_expect(not option.is_empty(), label + " existing lawful free Starter BUILD_NEW option exists")
	if option.is_empty():
		return
	var source_a: RefCounted = (owner.get("_player_map_adapters") as Dictionary).get(actor) as RefCounted
	var actual_a: PackedByteArray = (source_a.get("_read_memo_input_bytes") as PackedByteArray).duplicate() if is_instance_valid(source_a) and source_a.get_script() == NativeMapAdapter else PackedByteArray()
	_fresh_expect(not actual_a.is_empty(), label + " actual registered queue-before input A captured")
	var before: PackedByteArray = _authority_bytes(ctx)
	var slots_before: Array = owner.call("_public_facility_slots") as Array
	var queued: Dictionary = _intent(ctx, "card.queue", {"card_instance_id": str(option["card_instance_id"]), "target_slot_id": str(option["target_slot_id"])})
	_fresh_expect(bool(queued.get("accepted", false)), label + " actual Starter typed queue accepted")
	if not bool(queued.get("accepted", false)) or not await _drain(ctx, "real Starter queue"):
		return
	var locked: Dictionary = _intent(ctx, "submission.lock", {})
	_fresh_expect(bool(locked.get("accepted", false)), label + " actual local lock accepted; no AI lock injection")
	if not bool(locked.get("accepted", false)) or not await _drain(ctx, "real local lock"):
		return
	var paced: Dictionary = _intent(ctx, "ui.pacing.set", {"multiplier": 1})
	_fresh_expect(bool(paced.get("accepted", false)), label + " existing official 1x pace accepted")
	await _drain(ctx, "pace receipt")
	var readiness: Dictionary = _activation_observation(ctx["main"] as Node, flow, label, "Before first actual interval")
	_activation_rows.append(readiness)
	var production_can_advance: bool = bool(readiness.get("composition_ready", false)) and bool(readiness.get("production_required", false)) and bool(readiness.get("production_ready", false)) and bool(readiness.get("monster_production_ready", false)) and bool(readiness.get("world_time_enabled", false)) and bool(readiness.get("kernel_configured", false)) and bool(readiness.get("tick_connection", false)) and bool(readiness.get("consumer_matches_flow", false)) and int(readiness.get("effective_multiplier", 0)) == 1
	_fresh_expect(production_can_advance, label + " original production dependency/configuration/consumer/pacing gates ready without field injection")
	if not production_can_advance:
		_remaining_rows.append({"lane": label, "case": "harness actual Main activation", "status": "FAIL", "readiness": readiness, "built_precondition_met": false, "B_source": "NOT_CAPTURED_NOT_BUILT"})
		return # Preserve exact gate evidence; never spin 1600 useless intervals.
	var calls: int = 0
	var actual_elapsed_calls: int = 0
	var pending_calls: int = 0
	var deadline: int = Time.get_ticks_msec() + 90000
	var tick_before: int = int(kernel.call("current_tick"))
	while str(owner.call("phase")) not in ["maintenance", "failed", "settled"] and calls < 1600 and Time.get_ticks_msec() < deadline:
		var continuation: bool = int(flow.get("_v076_ai_pending_tick")) > 0
		var publication: bool = bool((flow.call("projection_publication_snapshot") as Dictionary).get("pending", false))
		var original_timer: bool = bool(owner.get("_v076_projection_flush_scheduled")) or bool(owner.get("_projection_emit_pending"))
		var held: bool = continuation or publication or original_timer
		var input_us: int = 0 if held else int(kernel.call("next_tick_elapsed_input_us"))
		if not held and input_us <= 0:
			_fresh_expect(false, label + " original Kernel next elapsed budget positive")
			break
		# Same existing production Flow commit/consume/ACK; never call raw Owner
		# advance_time or write clock/phase/deadline/lock/Kernel state.
		flow.call("_process", float(input_us) / 1000000.0)
		calls += 1
		actual_elapsed_calls += int(not held)
		pending_calls += int(held)
		if actual_elapsed_calls >= 8 and int(kernel.call("current_tick")) == tick_before:
			_activation_rows.append(_activation_observation(ctx["main"] as Node, flow, label, "Eight elapsed intervals without one committed tick"))
			_fresh_expect(false, label + " eight eligible production intervals must commit a tick or preserve explicit blocking evidence")
			break
		if not str(flow.get("_v076_ai_pending_fault")).is_empty() or not str(flow.get("_v076_projection_barrier_fault")).is_empty() or not str(kernel.get("_world_consumer_failure")).is_empty():
			break
		await process_frame
	var paused: Dictionary = _intent(ctx, "ui.pacing.set", {"multiplier": 0})
	_fresh_expect(bool(paused.get("accepted", false)), label + " official Pause accepted at exact post-resolution boundary")
	await _drain(ctx, "real first resolution complete")
	_fresh_expect(str(owner.call("phase")) in ["maintenance", "settled"], label + " real Kernel/AI first batch resolves without maintenance.finish or terminal shortcut")
	_fresh_expect(int(kernel.call("current_tick")) > tick_before, label + " actual Kernel committed at least one tick")
	var built: Dictionary = {}
	for slot: Dictionary in owner.call("_public_facility_slots") as Array:
		if str(slot.get("slot_id", "")) == str(option["target_slot_id"]) and str(slot.get("owner_id", "")) == actor and str(slot.get("occupancy", "")) != "empty" and int(slot.get("rank", 0)) >= 1 and not str(slot.get("facility_id", "")).is_empty():
			built = slot.duplicate(true)
			break
	_fresh_expect(not built.is_empty(), label + " authoritative selected Starter facility actually built in original batch")
	var packets: Array = _input_packets.get(label, []) as Array
	var distinct: Dictionary = {}
	for packet: PackedByteArray in packets:
		distinct[_sha(packet)] = true
	_fresh_expect(distinct.size() >= 2, label + " real published inputs A/B differ after actual resolve")
	var source_b: RefCounted = (owner.get("_player_map_adapters") as Dictionary).get(actor) as RefCounted if not built.is_empty() else null
	var actual_b: PackedByteArray = (source_b.get("_read_memo_input_bytes") as PackedByteArray).duplicate() if is_instance_valid(source_b) and source_b.get_script() == NativeMapAdapter else PackedByteArray()
	_fresh_expect(not actual_b.is_empty() and actual_b != actual_a, label + " actual registered post-build input B differs from A")
	if not built.is_empty() and not actual_a.is_empty() and not actual_b.is_empty() and actual_b != actual_a:
		_actual_resolved_aba_pairs[label] = [actual_a, actual_b]
	var after: PackedByteArray = _authority_bytes(ctx)
	_write_bytes(label + ".real-resolve.before.authority.bin", before)
	_write_bytes(label + ".real-resolve.after.authority.bin", after)
	_remaining_rows.append({"lane": label, "case": "real Starter queue-lock-Kernel-resolve", "queue_receipt": queued, "lock_receipt": locked,
		"source_option": option, "actual_built_slot": built, "calls": calls, "elapsed_input_calls": actual_elapsed_calls, "pending_only_calls": pending_calls,
		"tick_before": tick_before, "tick_after": kernel.call("current_tick"), "phase": owner.call("phase"), "distinct_actual_input_sha256": distinct.keys(),
		"before_authority_sha256": _sha(before), "after_authority_sha256": _sha(after), "actual_authority_rewound": false, "fixture_card_resource_map_injection": false, "selected_actual_A_sha256": _sha(actual_a), "selected_actual_B_sha256": _sha(actual_b), "built_precondition_met": not built.is_empty(), "B_source": "actual registered producer after selected facility built and official Pause/display drain" if not built.is_empty() else "NOT_CAPTURED_NOT_BUILT"})
	# The inherited _dispose now calls _replay_actual_input_aba using these actual
	# packets. It reports FAIL/UNTESTED independently, with no fabricated B.

func _replay_actual_input_aba(label: String) -> void:
	if not _actual_resolved_aba_pairs.has(label):
		_closure_rows.append({"lane": label, "case": "captured actual post-build input A/B/A replay", "status": "UNTESTED", "reason": "No actual resolved distinct A/B pair captured; no alternative or fabricated B chosen"})
		return
	# Temporarily select only the explicitly recorded pair for the inherited pure
	# adapter helper; restore every captured input afterward, preserving evidence.
	var all_actual_packets: Array = _input_packets.get(label, []) as Array
	_input_packets[label] = _actual_resolved_aba_pairs[label]
	super._replay_actual_input_aba(label)
	_input_packets[label] = all_actual_packets

func _activation_observation(main: Node, flow: Node, label: String, stage: String) -> Dictionary:
	var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
	var kernel: Node = flow.get_node_or_null("V076DeterministicKernel")
	var dependencies: Dictionary = {}
	for field: String in ["_v076_kernel", "_v076_eta_owner", "_v076_production_adapter", "_v076_private_direct_action_owner"]:
		var reference: Node = flow.get(field) as Node
		dependencies[field] = {"valid": is_instance_valid(reference), "in_tree": is_instance_valid(reference) and reference.is_inside_tree(), "path": str(reference.get_path()) if is_instance_valid(reference) and reference.is_inside_tree() else "", "source": reference.get_script().resource_path if is_instance_valid(reference) and reference.get_script() != null else ""}
	return {"lane": label, "stage": stage, "main_ready": main.is_node_ready(), "flow_ready": flow.is_node_ready(), "main_current_scene": current_scene == main,
		"main_process_mode": int(main.process_mode), "flow_process_mode": int(flow.process_mode), "tree_paused": paused,
		"composition_ready": bool(flow.get("_composition_ready")), "production_required": bool(flow.get("_v076_production_required")), "production_ready": bool(flow.get("_v076_production_ready")), "monster_production_ready": bool(flow.get("_v076_monster_production_ready")),
		"production_configuration_failure_count": int(flow.get("_v076_production_configuration_failure_count")), "new_game_transaction_stage": str(flow.get("_new_game_transaction_stage")),
		"world_time_enabled": bool(owner.get("_v076_world_time_enabled")) if owner != null else false, "world_kernel_matches": owner.get("_v076_time_kernel") == kernel if owner != null else false,
		"kernel_configured": bool(kernel.get("_configured")) if kernel != null else false, "consumer_ack_required": bool(kernel.get("_tick_consumer_ack_required")) if kernel != null else false,
		"consumer_matches_flow": kernel.get("_required_tick_consumer") == Callable(flow, "_on_v076_tick_committed") if kernel != null else false,
		"tick_connection": kernel.is_connected("tick_committed", Callable(flow, "_on_v076_tick_committed")) if kernel != null else false,
		"kernel_tick": kernel.call("current_tick") if kernel != null else -1, "kernel_next_elapsed_us": kernel.call("next_tick_elapsed_input_us") if kernel != null else -1,
		"owner_phase": owner.call("phase") if owner != null else "MISSING", "effective_multiplier": int(flow.get("_effective_playtest_pace_multiplier")), "complete_pacing_snapshot": flow.call("pacing_snapshot"), "dependencies": dependencies}

func _finish() -> void:
	var path: String = _root_path.path_join("purchase-real-resolve-remaining-scope.json")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"schema": "V076PurchaseActualResolveABARemainingScope20261014", "added_status": "PASS" if _closure_failures.is_empty() else "FAIL",
			"added_checks": _closure_checks, "added_failures": _closure_failures, "actual_resolve_rows": _remaining_rows, "actual_Main_activation_rows": _activation_rows, "source_sha256": _source_hashes(),
			"scope": "Typed Main component, real Starter queue/local lock, production Flow/Kernel interval to original first resolution; no maintenance.finish; detached actual-input A/B/A only",
			"UNTESTED": ["Natural GUI and physical frame pacing", "Worker failure fallback without a naturally observed eligible cause", "Save/resume (Root-owned separate scope)"]}, "\t", true))
	else:
		_fresh_expect(false, "E-only remaining scope report write")
	await super._finish()