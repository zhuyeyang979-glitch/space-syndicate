extends "res://tests/v076_purchase_identity_freshness_closure_20261014.gd"
# E-only draft. NOT PARSED / NOT RUN. Uses purchase-only DFAA Flow source.
# Inherited original five strict DTO failures remain; no existing test is edited.
# Replaces only the separate post-baseline probe with lawful queue/lock/resolve.
# Actual authority is never rewound: A/B/A uses one independent read-only adapter.
const PURCHASE_ONLY_FLOW_SHA := "dfaa996aed9669a1489b5abbe06f25461bdff72e22528053cb36a5c92108eb6c"
var _remaining_rows: Array[Dictionary] = []
var _actual_resolved_aba_pairs: Dictionary = {}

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
	var source_b: RefCounted = (owner.get("_player_map_adapters") as Dictionary).get(actor) as RefCounted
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
		"before_authority_sha256": _sha(before), "after_authority_sha256": _sha(after), "actual_authority_rewound": false, "fixture_card_resource_map_injection": false, "selected_actual_A_sha256": _sha(actual_a), "selected_actual_B_sha256": _sha(actual_b), "B_source": "actual registered producer after selected facility built and official Pause/display drain"})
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

func _finish() -> void:
	var path: String = _root_path.path_join("purchase-real-resolve-remaining-scope.json")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"schema": "V076PurchaseActualResolveABARemainingScope20261014", "added_status": "PASS" if _closure_failures.is_empty() else "FAIL",
			"added_checks": _closure_checks, "added_failures": _closure_failures, "actual_resolve_rows": _remaining_rows, "source_sha256": _source_hashes(),
			"scope": "Typed Main component, real Starter queue/local lock, production Flow/Kernel interval to original first resolution; no maintenance.finish; detached actual-input A/B/A only",
			"UNTESTED": ["Natural GUI and physical frame pacing", "Worker failure fallback without a naturally observed eligible cause", "Save/resume (Root-owned separate scope)"]}, "\t", true))
	else:
		_fresh_expect(false, "E-only remaining scope report write")
	await super._finish()