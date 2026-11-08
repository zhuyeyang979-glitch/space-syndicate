extends "res://tests/v076_purchase_identity_freshness_closure_20261014.gd"
# E-only review draft. NOT PARSED / NOT RUN / NOT A PASS.
# Independent configuration-gate fallback component. Does not alter old five FAILs.
# No failure/authority/Object injection; all purchases use actual local stock.
const PURCHASE_ONLY_FLOW_SHA := "dfaa996aed9669a1489b5abbe06f25461bdff72e22528053cb36a5c92108eb6c"
var _fallback_rows: Array[Dictionary] = []

func _run() -> void:
	_root_path = OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT").replace("\\", "/")
	if not _root_path.begins_with("E:/"):
		push_error("Require guarded explicit E evidence root")
		quit(2)
		return
	root.size = VIEWPORT
	root.content_scale_size = VIEWPORT
	_fresh_expect(FileAccess.get_sha256("res://scripts/v075_runtime/v075_application_flow.gd") == PURCHASE_ONLY_FLOW_SHA, "configuration fallback uses isolated purchase-only DFAA source")
	if FileAccess.get_sha256("res://scripts/v075_runtime/v075_application_flow.gd") != PURCHASE_ONLY_FLOW_SHA:
		await _finish()
		return
	for key: String in [FLAG, "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "V076_SCREEN_PROJECTION_STEPS", "V076_BOUNDED_PUBLIC_RAIL_RENDER"]:
		_saved_env[key] = OS.get_environment(key)
	for config: Dictionary in [{"case": "worker-off-bounded-ui", "worker": false, "bounded": true}, {"case": "worker-on-unbounded-ui", "worker": true, "bounded": false}]:
		var off: Dictionary = await _fallback_lane(str(config["case"]) + ".off", false, config)
		var on: Dictionary = await _fallback_lane(str(config["case"]) + ".on", true, config)
		if not off.is_empty() and not on.is_empty():
			# Unmodified inherited comparator: only previously proven actual native
			# instance identity eligible. generation remains raw and must match.
			super._compare_lane(off, on, str(config["case"]) + " actual gate fallback OFF/ON")
	for key: String in _saved_env:
		OS.set_environment(key, str(_saved_env[key]))
	await _finish()

func _fallback_lane(label: String, candidate: bool, config: Dictionary) -> Dictionary:
	OS.set_environment(FLAG, "1" if candidate else "0")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1" if bool(config["worker"]) else "0")
	OS.set_environment("V076_SCREEN_PROJECTION_STEPS", "1" if bool(config["bounded"]) else "0")
	OS.set_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER", "1" if bool(config["bounded"]) else "0")
	var main: Node = MainScene.instantiate()
	var flow: Node = main.get_node_or_null("V075RuntimeComposition")
	_fresh_expect(flow != null, label + " authored Flow exists")
	if flow == null:
		main.free()
		return {}
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	await _frames(4)
	var owner: Node = flow.get_node_or_null("V075RuntimeOwner")
	var kernel: Node = flow.get_node_or_null("V076DeterministicKernel")
	var screen: Node = main.get_node_or_null("V075GameScreen")
	var ctx: Dictionary = {"label": label, "enabled": candidate, "main": main, "flow": flow, "owner": owner, "kernel": kernel, "screen": screen,
		"stream": [], "projections": [], "mapped_projections": [], "receipts": [], "snapshots": [], "steps": [], "commands": [], "identity_proofs": [], "faults": []}
	_fresh_expect(owner != null and kernel != null and screen != null, label + " native authored Main nodes exist")
	if owner == null or kernel == null or screen == null:
		await _dispose(ctx)
		return {}
	_fresh_expect(bool(flow.get("_v076_map_worker_candidate_enabled")) == bool(config["worker"]), label + " actual Flow constructed with requested worker configuration")
	_fresh_expect(bool(flow.call("_v076_bounded_ui_port_valid")) == bool(config["bounded"]), label + " actual bounded UI gate equals requested configuration")
	for channel: String in CHANNELS:
		if flow.has_signal(channel):
			flow.connect(channel, _record_event.bind(channel, ctx))
	flow.connect("projection_changed", _record_projection.bind(ctx))
	var started: Dictionary = _intent(ctx, "new_game.start", {"player_count": 4, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_fresh_expect(bool(started.get("accepted", false)), label + " official unchanged ordinary genesis")
	if not bool(started.get("accepted", false)) or not await _drain(ctx, "fallback genesis"):
		await _dispose(ctx)
		return {}
	for key: String in ["stream", "projections", "mapped_projections", "receipts", "identity_proofs", "commands"]:
		ctx[key] = []
	_store_authority(ctx, "initial")
	var purchases: int = 0
	for kind: String in ["normal_card", "commodity_card"]:
		var offer: Dictionary = _offer(owner, kind)
		_fresh_expect(not offer.is_empty(), label + " existing lawful stock " + kind)
		if offer.is_empty():
			continue
		var actor: String = str(owner.call("local_player_id"))
		var cash_before: int = _credits(owner, actor)
		var zones_before: Dictionary = owner.call("_v076_owner_private_card_zone_snapshot", actor) as Dictionary
		var receipt: Dictionary = _intent(ctx, "track.acquire", {"source_instance_id": str(offer["instance_id"])})
		_fresh_expect(bool(receipt.get("accepted", false)), label + " real typed purchase accepted " + kind)
		if not bool(receipt.get("accepted", false)):
			await _drain(ctx, "fallback denied purchase")
			continue
		purchases += 1
		var kinds: Array[String] = []
		for entry: Dictionary in flow.get("_v076_projection_fifo") as Array:
			kinds.append(str(entry.get("kind", "")))
		_fresh_expect(not kinds.has("captured_projection"), label + " disabled prerequisite prevents new purchase capture branch")
		_fresh_expect(_credits(owner, actor) == cash_before - (OwnerBase.CashParticipant.NORMAL_CARD_PURCHASE_CASH_PRICE if kind == "normal_card" else 0), label + " original synchronous lawful fee")
		var zones_after: Dictionary = owner.call("_v076_owner_private_card_zone_snapshot", actor) as Dictionary
		_fresh_expect(int(zones_after.get("hand_count", -1)) == int(zones_before.get("hand_count", -1)), label + " ordinary purchase does not inject hand")
		if kind == "normal_card":
			_fresh_expect(int(zones_after.get("discard_count", -1)) == int(zones_before.get("discard_count", -1)) + 1, label + " paid card reaches actual discard")
		else:
			_fresh_expect((zones_after.get("commodity_inventory", []) as Array).size() == (zones_before.get("commodity_inventory", []) as Array).size() + 1, label + " free commodity reaches separate inventory")
		var committed: PackedByteArray = _authority_bytes(ctx)
		await _drain(ctx, "fallback purchase")
		_fresh_expect(_authority_bytes(ctx) == committed, label + " FIFO drain preserves full committed authority")
		_fresh_expect(int(kernel.call("current_tick")) == 0 and int(owner.get("_clock_msec")) == 0, label + " no new world tick during purchase")
		var count: int = 0
		for event: Dictionary in ctx["stream"] as Array:
			if str(event.get("channel", "")) == "receipt_ready" and (event.get("dto", {}) as Dictionary) == receipt:
				count += 1
		_fresh_expect(count == 1, label + " committed exact full receipt emitted once")
		_store_authority(ctx, "purchase.%d" % purchases)
		_fallback_rows.append({"lane": label, "configuration": config, "candidate": candidate, "source": str(offer["instance_id"]), "kind": kind, "fifo_kinds": kinds, "receipt": receipt})
	_fresh_expect(purchases == 2, label + " both lawful paid/free acquisition roles exercised")
	_fresh_expect((ctx["faults"] as Array).is_empty(), label + " no actual runtime fault")
	var result: Dictionary = {"label": label, "authority": _authority_bytes(ctx), "snapshots": (ctx["snapshots"] as Array).duplicate(true),
		"stream": (ctx["stream"] as Array).duplicate(true), "projections": (ctx["projections"] as Array).duplicate(true), "mapped_projections": (ctx["mapped_projections"] as Array).duplicate(true),
		"identity_proofs": (ctx["identity_proofs"] as Array).duplicate(true), "commands": (ctx["commands"] as Array).duplicate(true), "source_sha256": _source_hashes()}
	_write_variant(label + ".raw-complete.bin", result)
	await _dispose(ctx)
	return result

func _dispose(ctx: Dictionary) -> void:
	# Independent gate-only scope; do not invoke inherited post-baseline resolve
	# probe. Main exits through ordinary Node cleanup; no authority is rewound.
	var main: Node = ctx["main"]
	if is_instance_valid(main):
		main.queue_free()
	await _frames(4)

func _finish() -> void:
	var report: Dictionary = {"schema": "V076PurchaseConfigurationGateFallback20261014", "status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks, "failures": _failures, "added_gateway_checks": _closure_checks, "added_gateway_failures": _closure_failures,
		"configuration_rows": _fallback_rows, "actual_gateway_rows": _closure_rows, "strict_comparison_rows": _rows,
		"source_sha256": _source_hashes(), "runs": {"worker-off bounded": {"candidate_off": 1, "candidate_on": 1}, "worker-on unbounded": {"candidate_off": 1, "candidate_on": 1}},
		"semantic_scope": "Actual prerequisite-gate fallback for official purchase, full authority/receipts/events with instance-only proven mapping. This is NOT worker job/admission/failure fallback.",
		"original_five_strict_failures": "Previous original and added freshness artifacts retained untouched; this independent scope does not reclassify them",
		"UNTESTED": ["Map worker actual ineligible-input or failure fallback: no natural cause available, no Object/fault/state injection", "Save/resume (Root scope)", "Natural GUI and physical pacing"]}
	var file: FileAccess = FileAccess.open(_root_path.path_join("purchase-config-gate-fallback.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t", true))
	else:
		push_error("E-only gate fallback report write failed")
		quit(2)
		return
	print("V076_PURCHASE_GATE_FALLBACK|status=%s|checks=%d|failures=%d" % [report["status"], _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)