extends SceneTree
# E-only review draft. NOT PARSED / NOT RUN / NOT A PASS.
# Actual authored Main + official typed commands; component only, not natural input/FPS.
# No authority, hand, resource, DTO, receipt, Core failure or issuer injection.
const MainScene := preload("res://scenes/main.tscn")
const NativeCapture := preload("res://tests/fixtures/v076_screen_steps_native_authority_capture.gd")
const NativeMapAdapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const OwnerBase := preload("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
const NativeOwner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const NativeFlow := preload("res://scripts/v075_runtime/v075_application_flow.gd")
const FLAG := "V076_GUI_ACQUIRE_PROJECTION_QUEUE"
const VIEWPORT := Vector2i(1600, 960)
const MAX_DRAIN_FRAMES := 1800
const IDENTITY_FIELDS := ["viewer_id", "adapter_instance_id", "input_generation", "projection_fingerprint", "map_fingerprint"]
const CHANNELS := ["receipt_ready", "owner_private_receipt_ready", "deck_lifecycle_presentation_receipt_ready", "track_presentation_receipt_ready", "public_resolution_ready", "final_settlement_presented", "runtime_fault_presented"]
var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []
var _saved_env: Dictionary = {}
var _capture: RefCounted = NativeCapture.new()
var _root_path: String = ""
var _lane_results: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_root_path = OS.get_environment("SPACE_SYNDICATE_EVIDENCE_ROOT").replace("\\", "/")
	if not _root_path.begins_with("E:/"):
		push_error("Require guarded explicit E: SPACE_SYNDICATE_EVIDENCE_ROOT")
		quit(2)
		return
	root.size = VIEWPORT
	root.content_scale_size = VIEWPORT
	for key: String in [FLAG, "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "V076_SCREEN_PROJECTION_STEPS"]:
		_saved_env[key] = OS.get_environment(key)
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "1")
	OS.set_environment("V076_SCREEN_PROJECTION_STEPS", "1")
	# Same candidate source and inherited flags in all lanes. Two OFF runs first
	# expose native cross-Main nondeterminism instead of silently deleting fields.
	var off: Dictionary = await _lane("off", false)
	var off_repeat: Dictionary = await _lane("off-calibration", false)
	var on: Dictionary = await _lane("on", true)
	if not off.is_empty() and not off_repeat.is_empty() and not on.is_empty():
		_compare_lane(off, off_repeat, "OFF/OFF calibration")
		_compare_lane(off, on, "OFF/ON candidate")
	for key: String in _saved_env:
		OS.set_environment(key, str(_saved_env[key]))
	await _finish()

func _lane(label: String, enabled: bool) -> Dictionary:
	OS.set_environment(FLAG, "1" if enabled else "0")
	var main: Node = MainScene.instantiate()
	var flow: Node = main.get_node_or_null("V075RuntimeComposition")
	if flow == null:
		_expect(false, label + " authored Main Flow missing")
		main.free()
		return {}
	# Disable only this component's automatic wall input; Screen still processes
	# real native bounded UI stages. Explicit _process(0) only drains issued FIFO.
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	await _frames(4)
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

func _record_event(dto: Dictionary, channel: String, ctx: Dictionary) -> void:
	(ctx["stream"] as Array).append({"channel": channel, "dto": dto.duplicate(true)})
	if channel == "receipt_ready":
		(ctx["receipts"] as Array).append(dto.duplicate(true))
	if channel == "runtime_fault_presented":
		(ctx["faults"] as Array).append(dto.duplicate(true))

func _record_projection(dto: Dictionary, ctx: Dictionary) -> void:
	(ctx["projections"] as Array).append(dto.duplicate(true))
	(ctx["stream"] as Array).append({"channel": "projection_changed", "dto": dto.duplicate(true)})
	var mapped: Dictionary = dto.duplicate(true)
	var identity: Dictionary = dto.get("map_player_read_model_identity", {}) as Dictionary
	var owner: Node = ctx["owner"]
	var adapters: Dictionary = owner.get("_player_map_adapters") as Dictionary
	var viewer: String = str(dto.get("viewer_id", ""))
	var adapter: Object = adapters.get(viewer) as Object
	var proven: bool = identity.size() == IDENTITY_FIELDS.size() and is_instance_valid(adapter) and adapter.get_script() == NativeMapAdapter
	for field: String in IDENTITY_FIELDS:
		proven = proven and identity.has(field)
	if proven:
		proven = identity == (adapter.call("read_model_identity") as Dictionary) and str(identity.get("adapter_instance_id", "")) == str(adapter.get_instance_id()) and str(identity.get("viewer_id", "")) == viewer
	_expect(proven, str(ctx["label"]) + " complete published map identity equals actual native adapter object")
	(ctx["identity_proofs"] as Array).append({"proven": proven, "identity": identity.duplicate(true), "viewer": viewer})
	if proven:
		(mapped["map_player_read_model_identity"] as Dictionary)["adapter_instance_id"] = "__PROVEN_NATIVE_ADAPTER_INSTANCE_ONLY__"
	(ctx["mapped_projections"] as Array).append(mapped)

func _rejection(ctx: Dictionary, case_label: String, source: String) -> void:
	var before: PackedByteArray = _authority_bytes(ctx)
	var expected: Dictionary = bytes_to_var(before) as Dictionary
	var old_count: int = int((expected["owner_complete"] as Dictionary).get("_invalid_action_count", -1))
	var receipt: Dictionary = _intent(ctx, "track.acquire", {"source_instance_id": source})
	_expect(not bool(receipt.get("accepted", false)), str(ctx["label"]) + " native denial " + case_label)
	var reason: String = str(receipt.get("reason_code", ""))
	var raw_owner: Dictionary = expected["owner_complete"] as Dictionary
	raw_owner["_invalid_action_count"] = old_count + 1
	var reasons: Dictionary = raw_owner["_invalid_action_reasons"] as Dictionary
	reasons[reason] = int(reasons.get(reason, 0)) + 1
	var after: PackedByteArray = _authority_bytes(ctx)
	_expect(after == var_to_bytes(expected), str(ctx["label"]) + " rejected purchase changes only exact inherited audit increments; all economic/rule domains unchanged")
	await _drain(ctx, case_label)
	_expect(_authority_bytes(ctx) == after, str(ctx["label"]) + " rejection FIFO drain changes no authority")
	(ctx["steps"] as Array).append({"case": case_label, "receipt": receipt.duplicate(true), "before_sha256": _sha(before), "after_sha256": _sha(after),
		"complete_bytes_unchanged": before == after, "allowed_existing_audit_fields": ["_invalid_action_count", "_invalid_action_reasons"]})
	_store_authority(ctx, case_label.replace(" ", "-"))

func _offer(owner: Node, kind: String) -> Dictionary:
	var actor: String = str(owner.call("local_player_id"))
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var projection: Dictionary = track.call("player_projection_v1", actor) as Dictionary
	if kind == "normal_card" and not bool((owner.call("_normal_card_cash_quote_for_viewer", actor) as Dictionary).get("credits_affordable", false)):
		return {}
	for item: Dictionary in (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array:
		if str(item.get("card_kind", "")) != kind or not bool(item.get("claimable", false)):
			continue
		var source: String = str(item.get("instance_id", ""))
		var identity: Dictionary = track.call("visible_source_identity_v1", actor, source) as Dictionary
		if not source.is_empty() and str(identity.get("segment_owner_id", "")) == actor and str(identity.get("source_instance_id", "")) == source:
			return item.duplicate(true)
	return {}

func _credits(owner: Node, actor: String) -> int:
	var cash: Dictionary = owner.get("_cash_by_player") as Dictionary
	return int((cash[actor] as RefCounted).get("_credits"))

func _authority_bytes(ctx: Dictionary) -> PackedByteArray:
	var owner: Node = ctx["owner"]
	var acquisition: Dictionary = {"track_complete": (owner.get("_track_core") as RefCounted).call("core_authority_v1"),
		"port_complete_journal": (owner.get("_track_port") as RefCounted).call("capture_receipt_journal_v1"), "routers": {}, "players": {}}
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: RefCounted = routers[role] as RefCounted
		(acquisition["routers"] as Dictionary)[role] = {"bindings": (router.get("_reservation_bindings") as Dictionary).duplicate(true), "sequence": router.get("_reservation_sequence")}
	for actor: String in owner.call("player_ids") as Array:
		(acquisition["players"] as Dictionary)[actor] = {}
		for role: String in ["cash", "personal_discard", "commodity_slot"]:
			var participant: RefCounted = ((routers[role] as RefCounted).get("_participants_by_actor") as Dictionary)[actor] as RefCounted
			(acquisition["players"][actor] as Dictionary)[role] = participant.call("capture_checkpoint_v1")
	return var_to_bytes({"owner_complete": bytes_to_var(_capture.call("complete_bytes", owner, ctx["kernel"]) as PackedByteArray), "acquisition_complete": acquisition})

func _store_authority(ctx: Dictionary, label: String) -> void:
	var bytes: PackedByteArray = _authority_bytes(ctx)
	(ctx["snapshots"] as Array).append({"case": label, "complete_bytes": bytes})
	_write_bytes(str(ctx["label"]) + "." + label + ".authority.bin", bytes)

func _drain(ctx: Dictionary, label: String) -> bool:
	var flow: Node = ctx["flow"]
	for index: int in range(MAX_DRAIN_FRAMES):
		var state: Dictionary = flow.call("projection_publication_snapshot") as Dictionary
		if not str(state.get("fault_reason", "")).is_empty():
			_expect(false, str(ctx["label"]) + " genuine barrier fault during " + label)
			return false
		if not bool(state.get("pending", false)):
			return true
		flow.call("_process", 0.0)
		await process_frame
	_expect(false, str(ctx["label"]) + " bounded existing FIFO drain timeout " + label)
	return false

func _compare_lane(a: Dictionary, b: Dictionary, label: String) -> void:
	# Complete authority and receipts remain raw: no timestamp/epoch fields removed.
	_expect(a["authority"] == b["authority"], label + " complete known Owner/Kernel/acquisition authority raw bytes")
	_expect(a["commands"] == b["commands"], label + " every full issued typed intent/return receipt in order")
	_expect(a["snapshots"] == b["snapshots"], label + " full authority after every real command")
	var raw: Array[String] = []
	_diff(a["stream"], b["stream"], "stream", raw)
	_rows.append({"case": label, "raw_stream_byte_equal": var_to_bytes(a["stream"]) == var_to_bytes(b["stream"]), "raw_differing_paths": raw,
		"only_mapping_eligible_field": "projection_changed.dto.map_player_read_model_identity.adapter_instance_id", "no_other_fields_deleted": true})
	var mapped_a: Array = _map_stream(a)
	var mapped_b: Array = _map_stream(b)
	_expect(mapped_a == mapped_b, label + " complete ordered outward event stream except proven native adapter instance identity")
	_expect(a["mapped_projections"] == b["mapped_projections"], label + " all complete actual projection_changed DTOs in order")
	_expect((a["projections"] as Array).size() == (b["projections"] as Array).size(), label + " genuine full DTO count equal")
	# Any previously unknown nondeterminism remains a failure requiring review;
	# complete raw before/after artifacts are retained for diagnosis.
	for path: String in raw:
		_expect(path.ends_with(".dto.map_player_read_model_identity.adapter_instance_id"), label + " raw cross-Main difference is exact proven instance identity: " + path)

func _map_stream(result: Dictionary) -> Array:
	var stream: Array = (result["stream"] as Array).duplicate(true)
	var projection_index: int = 0
	for event: Dictionary in stream:
		if str(event.get("channel", "")) == "projection_changed":
			var proofs: Array = result["identity_proofs"] as Array
			_expect(projection_index < proofs.size() and bool((proofs[projection_index] as Dictionary).get("proven", false)),
				"cross-Main projection mapping requires each actual native identity proof")
			event["dto"] = (result["mapped_projections"] as Array)[projection_index]
			projection_index += 1
	return stream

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

func _intent(ctx: Dictionary, kind: String, params: Dictionary = {}) -> Dictionary:
	var flow: Node = ctx["flow"]
	var intent: Dictionary = flow.call("issue_intent", kind, params) as Dictionary
	var receipt: Dictionary = flow.call("submit_intent", intent) as Dictionary
	(ctx["commands"] as Array).append({"intent": intent.duplicate(true), "receipt": receipt.duplicate(true)})
	return receipt

func _source_hashes() -> Dictionary:
	var result: Dictionary = {}
	for path: String in ["res://scripts/v075_runtime/v075_application_flow.gd", "res://scripts/v075_runtime/v075_runtime_owner.gd", "res://scripts/ui/v075/v075_sample_game_screen.gd", "res://tests/fixtures/v076_screen_steps_native_authority_capture.gd"]:
		result[path] = FileAccess.get_sha256(path)
	return result

func _sha(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()

func _write_variant(filename: String, value: Variant) -> void:
	_write_bytes(filename, var_to_bytes(value))

func _write_bytes(filename: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(_root_path.path_join(filename), FileAccess.WRITE)
	_expect(file != null, "E-only evidence write " + filename)
	if file != null:
		file.store_buffer(bytes)

func _frames(count: int) -> void:
	for index: int in range(count):
		await process_frame

func _dispose(ctx: Dictionary) -> void:
	var main: Node = ctx["main"]
	if is_instance_valid(main):
		main.queue_free()
	await _frames(4)

func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)
		print("PURCHASE_QUEUE_CONTRACT_FAIL|" + label)

func _finish() -> void:
	var report: Dictionary = {"schema": "V076PurchaseProjectionQueueTypedComponent20261014", "status": "PASS" if _failures.is_empty() else "FAIL",
		"checks": _checks, "failures": _failures, "class": "typed_component", "natural_gameplay": false, "visual_acceptance": false, "performance_acceptance": false,
		"player_count": 4, "region_count": 16, "seed": 900626424, "viewport": "1600x960", "runs": {"OFF": 2, "ON": 1},
		"authority_inventory": "Existing NativeCapture.complete_bytes plus full Track core, Port receipt journal, router reservation bindings/sequence and all native cash/discard/commodity participant checkpoints",
		"identity_mapping": "Only detached cross-Main map adapter_instance_id after each actual native adapter object's complete identity proof; raw artifacts retained",
		"unknown_identity_or_data_differences": "FAIL without field deletion", "flags": {"worker": 1, "screen_steps": 1, "candidate": "0/0/1"},
		"cases": _rows, "lane_count": _lane_results.size(), "source_sha256": _source_hashes(),
		"UNTESTED": ["Injected capture begin/end failure or Core failure (not injected)", "Unknown producer fallback", "Worker OFF/unbounded UI fallback", "Save/resume and cross-session persistence", "Natural GUI selection, combat/final settlement and physical frame pacing"]}
	var file: FileAccess = FileAccess.open(_root_path.path_join("purchase-queue-contract.json"), FileAccess.WRITE)
	if file == null:
		push_error("E-only final report write failed")
		quit(1)
		return
	file.store_string(JSON.stringify(report, "\t", true))
	print("V076_PURCHASE_QUEUE_CONTRACT|status=%s|checks=%d|failures=%d" % [report["status"], _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)