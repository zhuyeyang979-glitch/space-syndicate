extends "res://scripts/presentation/v076_manual_macro_boundary_continuation.gd"
# Static E-only candidate. Installation, parser, Bench and runtime are UNRUN.
# Inherit only original QA read-only observers/serializer and real issue/submit inputs.
# No Owner/Flow/Kernel script substitution, state setters, fake ACK, lease listener,
# Save replay, fault-seam override, or original-helper changes.
const CASE_SELF := "res://tests/v076_manual_macro_flow_publication_contract_test.gd"
const CASE_BENCH := "res://scenes/tools/V076ManualMacroFlowPublicationBench.tscn"
const CASE_ROOT := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/formal-entry-successor-execution-20261018-001/fee-flow-closure-static-preparation-20261018-001/actual-run-003/"
const CASE_SOURCE_PINS := {
	"res://scripts/v075_runtime/v075_runtime_owner.gd": "ee93aee7839c4ee6ccc0ee979fabf17a5fcd10f67235b0279482b361d2bc0ddb",
	"res://scripts/v075_runtime/v075_application_flow.gd": "8ee66dd287688d52cf2cf26151fb6f866b678ff7d683b968c676070d0e8b3ab7",
	"res://scripts/presentation/v076_manual_macro_boundary_continuation.gd": "c0f355a1b2ec67e59e58a264c1bede383d17234601a0f4ae9907014fe420fe32",
	"res://scripts/presentation/v076_batch_combat_maintenance_pending.gd": "b9ef5f9281f69add7797be3b3bbf47e818ca4d4fdff63855a095c661bc3dc1e3",
	"res://scenes/runtime/V075RuntimeComposition.tscn": "d64ce37daa3634a97ce6fb3cfb5d4b40182839832d62922c7999441762f9f0b9",
	"res://tests/fixtures/v076_screen_steps_native_authority_capture.gd": "3837e3b7ff766c8c4f8d2ad9cf40895053810dd06b5e003741714adc452d9ed8",
	"res://scripts/v073_runtime/v073_sample_runtime_owner.gd": "73fb4e32ce74663cf89b44731d5ee2e10295fb5c9476d22ff931283e0cbce7ab",
	"res://scripts/v076/simulation/v076_deterministic_kernel.gd": "4edf2b638198dcfb642e85f33ce0e5358bcd9a2a30b05ddbc77cacff4a92e639",
	CASE_BENCH: "6caa3c4e462ab596d4fe3b4ffa5d6adb095701f7c05d0d4fe7937e6ba320526c",
}
var _case_files: Dictionary = {}
var _case_sources: Dictionary = {}
var _case_rows: Array = []
var _case_native_rows: Array = []
var _case_transport_rows: Array = []
var _case_projections: Array = []
var _case_projection_raw: Array = []
var _case_producers: Array = []
var _case_producer_raw: Array = []
var _case_producer_by_sequence: Dictionary = {}
var _case_contexts: Array = []
var _case_player_ids: Array = []
var _case_ai_ids: Array = []
var _case_local_id := ""
var _case_enabled_admitted := false
var _case_branch_facts: Dictionary = {}

func _case_sha(bytes: PackedByteArray) -> String:
	var digest := HashingContext.new()
	if digest.start(HashingContext.HASH_SHA256) != OK or digest.update(bytes) != OK:
		return ""
	return digest.finish().hex_encode()

func _case_path_ready(mode: String) -> bool:
	var raw: String = OS.get_environment("V076_MANUAL_MACRO_QA_ROOT").replace("\\", "/")
	if raw != raw.simplify_path() or raw != CASE_ROOT + mode.to_lower() \
		or not raw.is_absolute_path() or not raw.begins_with("E:/") \
		or not DirAccess.dir_exists_absolute(raw):
		return false
	var drive: DirAccess = DirAccess.open("E:/")
	if drive == null:
		return false
	var built := "E:"
	for segment: String in raw.substr(3).split("/", false):
		if segment in [".", ".."] or segment.contains(":"):
			return false
		built += "/" + segment
		if drive.is_link(built) or not DirAccess.dir_exists_absolute(built):
			return false
	var directory: DirAccess = DirAccess.open(raw)
	if directory == null:
		return false
	directory.include_hidden = true
	directory.include_navigational = false
	if directory.list_dir_begin() != OK:
		return false
	var first: String = directory.get_next()
	directory.list_dir_end()
	if not first.is_empty():
		return false
	_qa_root = raw
	return true

func _case_preflight() -> bool:
	if Engine.get_main_loop() != self or get_script().resource_path != CASE_SELF \
		or OS.get_environment("V076_MANUAL_MACRO_QA") != "1" \
		or OS.get_environment("V076_FLOW_PUBLICATION_QA") != "1" \
		or OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") not in ["0", "1"] \
		or not OS.get_environment("V076_MANUAL_MACRO_QA_FAIL").is_empty() \
		or not OS.get_environment("V076_MANUAL_MACRO_QA_MODE").is_empty() \
		or not OS.get_environment("V076_MANUAL_MACRO_QA_PLAYERS").is_empty():
		return false
	var mode: String = "ON" if OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") == "1" else "OFF"
	if not _case_path_ready(mode):
		return false
	for source: String in CASE_SOURCE_PINS:
		var actual: String = FileAccess.get_sha256(source)
		if actual != str(CASE_SOURCE_PINS[source]):
			return false
		_case_sources[source] = actual
	var expected: String = OS.get_environment("V076_FLOW_PUBLICATION_QA_SOURCE_SHA256")
	if expected.length() != 64 or expected != expected.to_lower() \
		or expected != FileAccess.get_sha256(CASE_SELF):
		return false
	for character: String in expected.split("", false):
		if not character in "0123456789abcdef":
			return false
	_case_sources[CASE_SELF] = expected
	return true

func _case_write(name: String, bytes: PackedByteArray) -> bool:
	if name.is_empty() or name.contains("/") or name.contains("\\") or _case_files.has(name):
		_qa_expect(false, "unique flat artifact name")
		return false
	var result: bool = _qa_write(name, bytes)
	if result:
		var file: FileAccess = FileAccess.open(_qa_root.path_join(name), FileAccess.READ)
		var actual: PackedByteArray = PackedByteArray() if file == null else file.get_buffer(file.get_length())
		if file != null:
			file.close()
		result = actual == bytes and _case_sha(actual) == _case_sha(bytes)
		_qa_expect(result, "full byte artifact readback " + name)
		if result:
			var count := 0
			if name == "complete-ordered-events.bin":
				count = _qa_events.size()
			elif name == "native-ordered-events.bin":
				count = _qa_native_events.size()
			elif name == "transport-events.bin":
				count = _qa_transport.size()
			_case_files[name] = {"path": _qa_root.path_join(name), "sha256": _case_sha(bytes),
				"bytes": bytes.size(), "event_count": count}
	return result

func _case_witness(stack: Array, owner: Node, kernel: Node) -> Dictionary:
	var role := ""
	for frame: Dictionary in stack:
		if frame.get("source") == "res://scripts/v073_runtime/v073_sample_runtime_owner.gd" \
			and frame.get("function") == "_v076_begin_batch_base_actor":
			role = "base_actor"
		elif frame.get("source") == "res://scripts/v073_runtime/v073_sample_runtime_owner.gd" \
			and frame.get("function") == "_v076_begin_batch_base_finish" and role.is_empty():
			role = "base_finish"
		elif frame.get("source") == OWNER and frame.get("function") == "_v076_begin_batch_owner_finish" \
			and role.is_empty():
			role = "owner_finish"
	var actual: Array = (owner.get("_maintenance_done") as Dictionary).keys()
	var expected: Array = _case_player_ids.slice(0, actual.size())
	var prefix_ok: bool = actual == expected and not actual.is_empty() and actual.size() <= 4
	var actor := ""
	if role == "base_actor" and prefix_ok:
		actor = str(actual.back())
	return {"role": role, "actor_id": actor, "prefix_valid": prefix_ok,
		"initialized_actor_ids": actual.duplicate(true), "source_stack": stack.duplicate(true),
		"phase": owner.call("phase"), "batch": owner.get("_batch_number"),
		"clock": _qa_clock(owner, kernel)}

func _case_producer_capture(sequence: int, owner: Node, kernel: Node) -> void:
	if not _qa_recording:
		return
	var actual: Variant = (owner.get("_v076_projection_records") as Dictionary).get(sequence)
	if not actual is Dictionary:
		_qa_expect(false, "actual producer record exists")
		return
	var record: Dictionary = actual as Dictionary
	var raw: PackedByteArray = var_to_bytes(record.get("snapshot"))
	var index: int = _case_producers.size()
	var witness: Dictionary = _case_witness(get_stack(), owner, kernel)
	_case_producer_raw.append(raw)
	var row: Dictionary = {"capture_sequence": sequence, "witness": witness,
		"artifact": {"path": _qa_root.path_join("producer-snapshot-%03d.bin" % index),
			"sha256": _case_sha(raw), "bytes": raw.size()}}
	_qa_expect(not _case_producer_by_sequence.has(sequence), "one actual capture per sequence")
	_case_producer_by_sequence[sequence] = index
	_case_producers.append(row)

func _case_event(dto: Dictionary, channel: String, flow: Node, owner: Node, kernel: Node) -> void:
	if not _qa_recording:
		return
	_qa_event(dto, channel)
	var raw: PackedByteArray = _qa_events.back()
	var transport: bool = channel == "receipt_ready" and dto.get("schema") == "V076BufferedApplicationInputV1"
	var flags: Dictionary = {}
	if transport:
		for key: String in ["buffered", "pending", "authority_committed", "accepted"]:
			flags[key] = {"present": dto.has(key), "type": typeof(dto.get(key)),
				"value": dto.get(key)}
		_qa_expect(dto.get("buffered") is bool and dto.get("buffered") == true
			and dto.get("pending") is bool and dto.get("pending") == true
			and dto.get("authority_committed") is bool and dto.get("authority_committed") == false
			and not dto.has("accepted"), "actual transport carries no authority accepted")
	var status: Dictionary = owner.call("manual_macro_boundary_snapshot") as Dictionary
	var index: int = _case_rows.size()
	var row: Dictionary = {"index": index,
		"stream_index": _case_transport_rows.size() if transport else _case_native_rows.size(),
		"channel": channel, "dto_type": typeof(dto), "raw_inner_sha256": _case_sha(raw),
		"raw_inner_bytes": raw.size(), "classification": "transport" if transport else "native",
		"transport": flags, "current_stage": str(status.get("stage", "")),
		"clock": _qa_clock(owner, kernel), "projection_index": -1}
	if channel == "projection_changed":
		var projection_index: int = _case_projections.size()
		var sequence := 0
		var witness: Dictionary = _case_witness(get_stack(), owner, kernel)
		var fifo: Array = flow.get("_v076_projection_fifo") as Array
		if not fifo.is_empty() and (fifo[0] as Dictionary).get("kind") == "captured_projection":
			sequence = int((fifo[0] as Dictionary).get("sequence", 0))
			if _case_producer_by_sequence.has(sequence):
				witness = (_case_producers[int(_case_producer_by_sequence[sequence])] as Dictionary)["witness"].duplicate(true)
			else:
				_qa_expect(false, "projection exact FIFO producer witness")
		var projection: PackedByteArray = var_to_bytes(dto)
		_case_projection_raw.append(projection)
		_case_projections.append({"event_index": index, "projection_index": projection_index,
			"artifact": {"path": _qa_root.path_join("projection-payload-%03d.bin" % projection_index),
				"sha256": _case_sha(projection), "bytes": projection.size()},
			"dto_type": typeof(dto), "role": witness.get("role"), "actor_id": witness.get("actor_id"),
			"capture_sequence": sequence, "producer_witness": witness})
		row["projection_index"] = projection_index
	_case_rows.append(row)
	if transport:
		_case_transport_rows.append(row.duplicate(true))
	else:
		_case_native_rows.append(row.duplicate(true))
	_case_contexts.append({"index": index, "channel": channel, "clock": _qa_clock(owner, kernel),
		"manual_status": status.duplicate(true), "stack": get_stack(),
		"publication": flow.call("projection_publication_snapshot"),
		"owner_full_state_capture": "NOT_REQUESTED_INSIDE_SIGNAL_OR_KERNEL_LEASE"})

func _case_complete_authority(owner: Node, kernel: Node, flow: Node) -> PackedByteArray:
	var quiet: bool = _quiet(owner, flow) and kernel.get("_elapsed_remainder_us") is int \
		and int(kernel.get("_elapsed_remainder_us")) == 0
	_qa_expect(quiet, "actual complete snapshot requires unchanged committed zero-remainder boundary")
	if not quiet:
		return PackedByteArray()
	var raw: PackedByteArray = _qa_authority(owner, kernel, flow)
	var decoded: Variant = bytes_to_var(raw)
	var valid: bool = decoded is Dictionary
	if valid:
		var owner_value: Variant = (decoded as Dictionary).get("owner_complete")
		valid = owner_value is Dictionary
		if valid:
			var receipt: Variant = (owner_value as Dictionary).get("kernel_complete_snapshot")
			valid = receipt is Dictionary and (receipt as Dictionary).get("accepted") is bool \
				and (receipt as Dictionary).get("accepted") == true \
				and (receipt as Dictionary).get("snapshot") is Dictionary \
				and not ((receipt as Dictionary).get("snapshot") as Dictionary).is_empty()
	_qa_expect(valid, "same original complete capture contains an accepted nonempty Kernel snapshot")
	return raw if valid else PackedByteArray()

func _case_branch(owner: Node) -> Dictionary:
	return {"phase": owner.call("phase"), "batch": owner.get("_batch_number"),
		"seat_count": (owner.call("player_ids") as Array).size(),
		"local_automated": owner.get("_automate_local_human"),
		"combat_initialized": owner.get("_combat_initialized"),
		"victory_qualification_latched": owner.get("_victory_qualification_latched"),
		"victory_settlement_pending": owner.get("_victory_settlement_pending"),
		"terminal_drain_started_tick": owner.get("_terminal_drain_started_tick"),
		"public_progress_points": owner.get("_public_progress_points"),
		"maintenance_done": (owner.get("_maintenance_done") as Dictionary).duplicate(true)}

func _case_roles() -> Array:
	var roles: Array = []
	for actor: String in _case_ai_ids:
		roles.append({"role": "base_actor", "actor_id": actor})
	roles.append({"role": "base_finish", "actor_id": ""})
	roles.append({"role": "owner_finish", "actor_id": ""})
	return roles

func _case_validate_producers() -> void:
	var expected: Array = _case_roles()
	_qa_expect(_case_projections.size() == expected.size() and expected.size() == 5,
		"five source-derived roles from actual four-seat human setup")
	for index: int in range(mini(_case_projections.size(), expected.size())):
		var row: Dictionary = _case_projections[index] as Dictionary
		var contract: Dictionary = expected[index] as Dictionary
		var witness: Dictionary = row["producer_witness"] as Dictionary
		_qa_expect(row["role"] == contract["role"] and row["actor_id"] == contract["actor_id"]
			and witness.get("prefix_valid") == true and witness.get("phase") == "submission",
			"actual native producer role and actor order %d" % index)
	_qa_expect(_case_rows.size() == _qa_events.size()
		and _case_native_rows.size() == _qa_native_events.size()
		and _case_transport_rows.size() == _qa_transport.size(),
		"catalogue covers every original native and transport event")
	for index: int in range(_case_rows.size()):
		_qa_expect((_case_rows[index] as Dictionary)["raw_inner_sha256"] == _case_sha(_qa_events[index]),
			"catalogue raw binding %d" % index)
	for index: int in range(_case_native_rows.size()):
		_qa_expect((_case_native_rows[index] as Dictionary)["raw_inner_sha256"] == _case_sha(_qa_native_events[index]),
			"native FIFO raw binding %d" % index)
	for index: int in range(_case_transport_rows.size()):
		_qa_expect((_case_transport_rows[index] as Dictionary)["raw_inner_sha256"] == _case_sha(_qa_transport[index]),
			"transport raw binding %d" % index)

func _case_finish(flow: Node, owner: Node, kernel: Node, extra: Dictionary) -> void:
	var report: Dictionary = {"evidence_class": "production_wiring_component",
		"checks": _qa_checks, "failures": _qa_failures.duplicate(true),
		"enabled": OS.get_environment("V076_MANUAL_MACRO_CONTINUATION"),
		"injection": "", "runtime_phase": owner.call("phase"), "kernel_tick": kernel.call("current_tick"),
		"flow_publication": flow.call("projection_publication_snapshot"),
		"manual_status": owner.call("manual_macro_boundary_snapshot"),
		"source_sha": _case_sources.duplicate(true), "extra": extra,
		"catalogue": "FLOW-PUBLICATION-CATALOGUE.json"}
	_case_write("RESULT.json", JSON.stringify(report, "\t").to_utf8_buffer())
	var catalogue: Dictionary = {
		"schema": "V076FlowPublicationRawCatalogueV1", "candidate_path": CASE_SELF,
		"mode": "ON" if OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") == "1" else "OFF",
		"player_count": _case_player_ids.size(), "player_ids": _case_player_ids.duplicate(true),
		"local_player_id": _case_local_id, "local_automated": owner.get("_automate_local_human"),
		"ai_actor_ids": _case_ai_ids.duplicate(true), "source_bindings": _case_sources.duplicate(true),
		"source_closure_status": "SELECTED_SOURCE_PINS_NOT_FULL_DEPENDENCY_CLOSURE",
		"checks_passed": _qa_failures.is_empty(), "failures": _qa_failures.duplicate(true),
		"files": _case_files.duplicate(true), "events": _case_rows.duplicate(true),
		"native_events": _case_native_rows.duplicate(true), "transport_events": _case_transport_rows.duplicate(true),
		"projections": _case_projections.duplicate(true), "producer_records": _case_producers.duplicate(true),
		"expected_projection_roles": _case_roles(),
		"clock_field_order": ["owner_clock_msec", "kernel_tick", "kernel_elapsed_remainder_us", "owner_last_committed_tick"],
		"transport_contract": "V076BufferedApplicationInputV1_NO_ACCEPTED_NO_AUTHORITY_COMMIT",
		"scope": "PRODUCTION_WIRING_FOUR_SEAT_LAST_LOCAL_MAINTENANCE_RAW_SAMPLE_ONLY",
		"admission": {"enabled_admitted": _case_enabled_admitted,
			"metrics": owner.call("manual_macro_boundary_metrics")},
		"fee_probe_status": "INCOMPLETE_NONZERO_PREREQUISITE_NOT_ESTABLISHED",
		"fault_negative_status": "NOT_RUN_ORIGINAL_HELPER_SCRIPT_IDENTITY_SEAM"}
	_case_write("FLOW-PUBLICATION-CATALOGUE.json", JSON.stringify(catalogue, "\t").to_utf8_buffer())
	flow.queue_free()
	await process_frame
	await process_frame
	print("V076_MANUAL_MACRO_QA|status=%s|passed=%d|total=%d|failures=%s" %
		["PASS" if _qa_failures.is_empty() else "FAIL", _qa_checks - _qa_failures.size(), _qa_checks, JSON.stringify(_qa_failures)])
	quit(0 if _qa_failures.is_empty() else 1)

func _qa_run() -> void:
	if not _case_preflight():
		push_error("Fresh fixed E namespace, exact source pins and explicit isolated Flow QA required")
		quit(2)
		return
	var program: PackedScene = load(CASE_BENCH)
	var flow: Node = program.instantiate()
	root.add_child(flow)
	await process_frame
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var owner: Node = flow.get_node("V075RuntimeOwner")
	var kernel: Node = flow.get_node("V076DeterministicKernel")
	_qa_owner = owner
	_qa_capture = (load("res://tests/fixtures/v076_screen_steps_native_authority_capture.gd") as GDScript).new()
	var count: int = 4
	var started: Dictionary = _qa_intent(flow, "new_game.start", {"player_count": count, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	_qa_expect(bool(started.get("accepted", false)), "official real new game")
	_qa_expect(bool(flow.get("_composition_ready")) and bool(flow.get("_v076_production_ready"))
		and bool(flow.get("_v076_monster_production_ready")) and owner.get("_v076_time_kernel") == kernel
		and owner.get("_v076_projection_port") == flow, "natural production identity and readiness")
	if not bool(started.get("accepted", false)) or not await _qa_drain(flow, owner, kernel):
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	var option: Dictionary = {}
	for choice: Dictionary in owner.call("legal_card_actions", owner.call("local_player_id")) as Array:
		if str(choice.get("card_origin_class", "")) == "starter_bootstrap" \
			and str(choice.get("action_domain", "facility")) == "facility" \
			and int(choice.get("asset_cost", -1)) == 0 and str(choice.get("occupancy", "")) == "empty":
			option = choice.duplicate(true)
			break
	_qa_expect(not option.is_empty(), "official legal permanent zero cost Starter")
	if option.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	_qa_expect(bool(_qa_intent(flow, "card.queue", {"card_instance_id": str(option["card_instance_id"]),
		"target_slot_id": str(option["target_slot_id"])}).get("accepted", false)), "original queue")
	if not await _qa_drain(flow, owner, kernel) or not _qa_failures.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	_qa_expect(bool(_qa_intent(flow, "submission.lock").get("accepted", false)), "original local lock")
	if not await _qa_drain(flow, owner, kernel) or not _qa_failures.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	_qa_expect(bool(_qa_intent(flow, "ui.pacing.set", {"multiplier": 1}).get("accepted", false)), "official 1x")
	if not await _qa_drain(flow, owner, kernel) or not _qa_failures.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	var input_tape: Array = []
	var deadline: int = Time.get_ticks_msec() + 180000
	for unused: int in range(2200):
		if _qa_last_ready(owner) or _qa_fault(flow, kernel) or str(owner.call("phase")) == "settled" or Time.get_ticks_msec() > deadline:
			break
		var input_us: int = 0 if _qa_pending(flow, owner) else int(kernel.call("next_tick_elapsed_input_us"))
		input_tape.append({"tick": kernel.call("current_tick"), "elapsed_us": input_us})
		flow.call("_process", float(input_us) / 1000000.0)
		await process_frame
	if str(owner.call("phase")) == "settled":
		_case_branch_facts = _case_branch(owner)
		_case_write("input-tape.bin", var_to_bytes(input_tape))
		_case_write("commands-setup.bin", var_to_bytes(_qa_commands))
		_case_write("branch-preconditions.bin", var_to_bytes(_case_branch_facts))
		_qa_expect(false, "INCOMPLETE_BRANCH_NOT_APPLICABLE: natural terminal branch, no finish issued")
		await _qa_finish(flow, owner, kernel, {"flow_case_status": "INCOMPLETE_BRANCH_NOT_APPLICABLE",
			"branch_facts": _case_branch_facts, "maintenance_finish_submitted": false})
		return
	_qa_expect(_qa_last_ready(owner), "natural exact last maintenance")
	_qa_expect(bool(_qa_intent(flow, "ui.pacing.set", {"multiplier": 0}).get("accepted", false)), "official pause")
	var setup_drain: bool = await _qa_drain(flow, owner, kernel)
	_qa_expect(setup_drain, "setup FIFO and timers drained")
	_case_write("input-tape.bin", var_to_bytes(input_tape))
	_case_write("commands-setup.bin", var_to_bytes(_qa_commands))
	if not _qa_last_ready(owner) or not setup_drain or not _qa_failures.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	_qa_expect(not bool(owner.get("_projection_emit_coalesced")) and not bool(owner.get("_projection_emit_pending"))
		and not bool(owner.get("_v076_projection_flush_scheduled")), "clean original five publication boundary")
	_qa_expect(_quiet(owner, flow), "unchanged quiet Kernel lease boundary before capture")
	_qa_expect(count == 4 and (owner.call("player_ids") as Array).size() == 4
		and not bool(owner.get("_automate_local_human")) and bool(owner.get("_combat_initialized")),
		"four seats human local and real initialized combat")
	_case_branch_facts = _case_branch(owner)
	var branch_eligible: bool = _case_branch_facts["phase"] == "maintenance" \
		and _case_branch_facts["seat_count"] == 4 and _case_branch_facts["local_automated"] == false \
		and _case_branch_facts["combat_initialized"] == true \
		and _case_branch_facts["victory_qualification_latched"] == false \
		and _case_branch_facts["victory_settlement_pending"] == false \
		and int(_case_branch_facts["terminal_drain_started_tick"]) < 0 \
		and int(_case_branch_facts["batch"]) < int(_case_branch_facts["seat_count"])
	if not branch_eligible:
		_case_write("branch-preconditions.bin", var_to_bytes(_case_branch_facts))
		_qa_expect(false, "INCOMPLETE_BRANCH_NOT_APPLICABLE: no original five-publication branch guaranteed")
		await _qa_finish(flow, owner, kernel, {"flow_case_status": "INCOMPLETE_BRANCH_NOT_APPLICABLE",
			"branch_facts": _case_branch_facts, "maintenance_finish_submitted": false})
		return
	if not _qa_failures.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true})
		return
	_case_player_ids = (owner.call("player_ids") as Array).duplicate(true)
	_case_local_id = str(owner.call("local_player_id"))
	for actor: String in _case_player_ids:
		if actor != _case_local_id:
			_case_ai_ids.append(actor)
	_qa_expect(_case_ai_ids.size() == 3, "three actual nonlocal stance producers")
	_case_write("fee-preconditions.bin", var_to_bytes({
		"phase": owner.call("phase"), "batch": owner.get("_batch_number"),
		"asset_balances": (owner.get("_asset_balances") as Dictionary).duplicate(true),
		"asset_state": (owner.get("_asset_state") as Dictionary).duplicate(true),
		"queues": (owner.get("_queued_by_player") as Dictionary).duplicate(true),
		"local_dbg_state": ((owner.get("_dbg_by_player") as Dictionary)[_case_local_id] as RefCounted).get("_state").duplicate(true),
		"fee_rule_authority": "GDP_CONVERSION_RULE_AUTHORITY_NOT_ESTABLISHED",
		"nonzero_case_executed": false
	}))
	if not _qa_failures.is_empty():
		await _qa_finish(flow, owner, kernel, {"setup_failed": true, "maintenance_finish_submitted": false})
		return
	var pre_authority: PackedByteArray = _case_complete_authority(owner, kernel, flow)
	if pre_authority.is_empty() or not _case_write("authority-pre.bin", pre_authority):
		await _qa_finish(flow, owner, kernel, {"setup_failed": true, "maintenance_finish_submitted": false})
		return
	for channel: String in QA_CHANNELS:
		_qa_expect(flow.has_signal(channel), "official channel " + channel)
		if flow.has_signal(channel):
			_qa_expect(flow.connect(channel, _case_event.bind(channel, flow, owner, kernel)) == OK,
				"connected original Flow signal " + channel)
	_qa_expect(owner.has_signal("map_projection_capture_ready"), "existing native producer signal")
	if owner.has_signal("map_projection_capture_ready"):
		_qa_expect(owner.connect("map_projection_capture_ready", _case_producer_capture.bind(owner, kernel)) == OK,
			"connected original producer observation")
	_qa_recording = true
	var clock: Array = _qa_clock(owner, kernel)
	_case_write("clock-pre.bin", var_to_bytes(clock))
	var before_batch: int = int(owner.get("_batch_number"))
	var intent: Dictionary = flow.call("issue_intent", "maintenance.finish", {}) as Dictionary
	_case_write("finish-intent.bin", var_to_bytes(intent))
	if not _qa_failures.is_empty():
		_qa_recording = false
		await _qa_finish(flow, owner, kernel, {"setup_failed": true, "maintenance_finish_submitted": false})
		return
	var started_usec: int = Time.get_ticks_usec()
	var returned: Dictionary = flow.call("submit_intent", intent) as Dictionary
	_qa_call_usec.append(Time.get_ticks_usec() - started_usec)
	_case_write("finish-return.bin", var_to_bytes(returned))
	var enabled: bool = OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") == "1"
	_case_enabled_admitted = bool(flow.get("_v076_manual_macro_active"))
	_qa_expect(_case_enabled_admitted == enabled, "actual opt-in branch")
	if enabled:
		_qa_expect(bool(returned.get("buffered", false)) and not returned.has("accepted")
			and not bool(returned.get("authority_committed", true)), "transport contains no authority accepted")
	else:
		_qa_expect(bool(returned.get("accepted", false)), "original synchronous finish accepted")
	var completion_frames := 0
	for unused: int in range(1800):
		if not _qa_failures.is_empty() or _qa_fault(flow, kernel) or not _qa_pending(flow, owner):
			break
		await process_frame
		if not _qa_failures.is_empty() or _qa_fault(flow, kernel):
			break
		var before_status: Dictionary = owner.call("manual_macro_boundary_snapshot") as Dictionary
		started_usec = Time.get_ticks_usec()
		flow.call("_process", 0.0)
		_qa_call_usec.append(Time.get_ticks_usec() - started_usec)
		var after_status: Dictionary = owner.call("manual_macro_boundary_snapshot") as Dictionary
		_qa_steps.append({"before": before_status, "after": after_status, "clock": _qa_clock(owner, kernel),
			"phase": owner.call("phase"), "batch": owner.get("_batch_number"),
			"deadline_msec": owner.get("_submission_deadline_msec"),
			"fifo": (flow.get("_v076_projection_fifo") as Array).size()})
		_qa_expect(_qa_clock(owner, kernel) == clock, "fixed exact rule clock remainder at every boundary")
		completion_frames += 1
	_qa_expect(not _qa_fault(flow, kernel) and not _qa_pending(flow, owner), "original complete FIFO drained")
	_qa_expect(_qa_snapshots == count + 1, "all individual original stance and finish publications")
	_qa_expect(int(owner.get("_batch_number")) == before_batch + 1 and str(owner.call("phase")) == "submission",
		"exactly one next batch")
	_qa_expect(int(owner.get("_submission_deadline_msec")) == int(clock[0]) + 30000, "original exact deadline")
	var metrics: Dictionary = owner.call("manual_macro_boundary_metrics") as Dictionary
	for piece: String in PIECES:
		var expected: int = (count if piece == "base_actor" else 1) if enabled else 0
		_qa_expect(int(metrics[piece]["count"]) == expected, "original piece count " + piece)
	var official := 0
	for raw: PackedByteArray in _qa_native_events:
		var event: Dictionary = bytes_to_var(raw) as Dictionary
		var dto: Dictionary = event.get("dto", {}) as Dictionary
		if str(event["channel"]) == "receipt_ready" and str(dto.get("intent_id", "")) == str(intent["intent_id"]):
			official += 1
	_qa_expect(official == 1, "one original authority finish receipt")
	_qa_recording = false
	var final_quiet: bool = _quiet(owner, flow)
	_qa_expect(final_quiet, "unchanged quiet Kernel lease boundary after FIFO release")
	_case_write("clock-post.bin", var_to_bytes(_qa_clock(owner, kernel)))
	_case_validate_producers()
	if final_quiet:
		var post_authority: PackedByteArray = _case_complete_authority(owner, kernel, flow)
		if not post_authority.is_empty():
			_case_write("authority-post.bin", post_authority)
	_case_write("complete-ordered-events.bin", var_to_bytes(_qa_events))
	_case_write("native-ordered-events.bin", var_to_bytes(_qa_native_events))
	_case_write("transport-events.bin", var_to_bytes(_qa_transport))
	_case_write("stage-steps.bin", var_to_bytes(_qa_steps))
	_case_write("native-producer-identity-proofs.bin", var_to_bytes(_qa_identity_proofs))
	for index: int in range(_case_projection_raw.size()):
		_case_write("projection-payload-%03d.bin" % index, _case_projection_raw[index])
	for index: int in range(_case_producer_raw.size()):
		_case_write("producer-snapshot-%03d.bin" % index, _case_producer_raw[index])
	_case_write("event-contexts.bin", var_to_bytes(_case_contexts))
	await _case_finish(flow, owner, kernel, {"completion_frames": completion_frames,
		"clock": clock, "snapshots": _qa_snapshots, "transport_count": _qa_transport.size(),
		"native_event_count": _qa_native_events.size(), "call_usec": _qa_call_usec,
		"metrics": owner.call("manual_macro_boundary_metrics"), "faults": _qa_faults,
		"fault_negative_status": "NOT_RUN_ORIGINAL_HELPER_SCRIPT_IDENTITY_SEAM",
		"fee_probe_status": "INCOMPLETE_NONZERO_PREREQUISITE_NOT_ESTABLISHED",
		"fee_rule_authority": "GDP_CONVERSION_RULE_AUTHORITY_NOT_ESTABLISHED",
		"flow_case_status": "PASS_LOCAL_SAMPLE_ONLY" if _qa_failures.is_empty() else "FAIL",
		"branch_facts": _case_branch_facts.duplicate(true), "maintenance_finish_submitted": true,
		"off_on_comparison": "PENDING_INDEPENDENT_RAW_COMPARER",
		"performance_measured": false, "human_green": false, "production_green": false})
