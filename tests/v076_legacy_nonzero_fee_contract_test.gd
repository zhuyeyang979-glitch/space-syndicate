extends "res://scripts/presentation/v076_manual_macro_boundary_continuation.gd"
# Isolated QA MainLoop. Business writes use original Flow intents only.
const FEE_PATH := "res://tests/v076_legacy_nonzero_fee_contract_test.gd"
const FEE_BENCH := "res://scenes/tools/V076LegacyNonzeroFeeBench.tscn"
const FEE_ROOT := "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/fee-success-slot-candidate-20261020-001/actual-run-001/"
const FEE_COLORS := ["life", "energy", "industry", "technology", "commerce", "shipping"]
const FEE_LIMITATIONS := ["GDP_RULE_UNDECIDED_BEHAVIOR_UNCHANGED", "NATURAL_REACHABILITY_NOT_GUARANTEED", "FAULT_NEGATIVE_NOT_RUN", "PERFORMANCE_NOT_MEASURED", "FORMAL_HOLD", "MIRROR_ARITHMETIC_NOT_INDEPENDENT_VARIANT_DECODING"]
const FEE_PINS := {
	"res://scripts/v075_runtime/v075_runtime_owner.gd": "ee93aee7839c4ee6ccc0ee979fabf17a5fcd10f67235b0279482b361d2bc0ddb",
	"res://scripts/v075_runtime/v075_application_flow.gd": "8ee66dd287688d52cf2cf26151fb6f866b678ff7d683b968c676070d0e8b3ab7",
	"res://scripts/presentation/v076_manual_macro_boundary_continuation.gd": "c0f355a1b2ec67e59e58a264c1bede383d17234601a0f4ae9907014fe420fe32",
	"res://scripts/v073_runtime/v073_sample_runtime_owner.gd": "73fb4e32ce74663cf89b44731d5ee2e10295fb5c9476d22ff931283e0cbce7ab",
	"res://scripts/v07_semantic/v07_asset_batch_core.gd": "e3f3c34d025e9111a398ef74cdf45c825781cd5e542557b4fb0155ed04b06ead",
	"res://scripts/v07_semantic/v07_dbg_deck_core.gd": "09a9fe7ef7ada808ef281f235a248c279036cd532b7d3068501c50e4ea14e50e",
	"res://scripts/v075/runtime/v075_public_action_batch_core.gd": "bb75f1eec3d5f5f0af6f22e916f6ee92d0ebb2489cc7085163a2428730a5e994",
	"res://scripts/v076/simulation/v076_deterministic_kernel.gd": "4edf2b638198dcfb642e85f33ce0e5358bcd9a2a30b05ddbc77cacff4a92e639",
	"res://tests/fixtures/v076_screen_steps_native_authority_capture.gd": "3837e3b7ff766c8c4f8d2ad9cf40895053810dd06b5e003741714adc452d9ed8",
	"res://scenes/runtime/V075RuntimeComposition.tscn": "d64ce37daa3634a97ce6fb3cfb5d4b40182839832d62922c7999441762f9f0b9",
}
var _fee_bench_root: Node
var _fee_flow: Node
var _fee_kernel: Node
var _fee_local: String
var _fee_case: String
var _fee_enabled: bool
var _fee_sources: Dictionary = {}
var _fee_files: Array = []
var _fee_strict: Array = []
var _fee_checkpoints: Array = []
var _fee_actions: Array = []
var _fee_complete: Array = []
var _fee_native: Array = []
var _fee_transport: Array = []
var _fee_transport_rows: Array = []
var _fee_intents: Array = []
var _fee_tape: Array = []
var _fee_macros: Array = []
var _fee_recording := false
var _fee_target := false
var _fee_before: Dictionary = {}
var _fee_lock_checkpoint := ""
var _fee_before_id := ""
var _fee_stop := ""
var _fee_sequence := 0
var _fee_buffered_bytes := 0
var _fee_seen_public_receipts: Dictionary = {}

func _fee_expect(ok: bool, label: String) -> bool:
	_qa_expect(ok, label)
	return ok

func _fee_write(name: String, data: PackedByteArray, kind: String, strict: bool = false) -> bool:
	if not _qa_write(name, data):
		return false
	var path: String = _qa_root.path_join(name)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(data)
	var digest: String = hash.finish().hex_encode()
	if not _fee_expect(FileAccess.get_file_as_bytes(path) == data and FileAccess.get_sha256(path) == digest, "full byte readback " + name):
		return false
	_fee_files.append({"path": name, "bytes": data.size(), "sha256": digest, "kind": kind})
	if strict:
		_fee_strict.append(name)
	return true

func _fee_halted() -> bool:
	return not _qa_failures.is_empty() or not _fee_stop.is_empty() \
		or (is_instance_valid(_fee_kernel) and _qa_fault(_fee_flow, _fee_kernel))

func _fee_drain() -> bool:
	for unused: int in range(1800):
		if _fee_halted():
			return false
		if not _qa_pending(_fee_flow, _qa_owner):
			return true
		await process_frame
		if _fee_halted():
			return false
		if _fee_target and _qa_owner.call("phase") == "resolving":
			_fee_before = _fee_copy_state()
			_fee_before_id = _fee_checkpoint("resolution_observation", _fee_before)
		if _fee_halted():
			return false
		_fee_flow.call("_process", 0.0)
	return false

func _fee_copy_state() -> Dictionary:
	return (_qa_owner.get("_asset_state") as Dictionary).duplicate(true)

func _fee_mirror(state: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for actor: String in _qa_owner.call("player_ids") as Array:
		var player: Dictionary = (state.get("players", {}) as Dictionary).get(actor, {}) as Dictionary
		var row: Dictionary = {"assets": {}, "reserved_totals": {}, "reservations": {}}
		for field: String in ["assets", "reserved_totals"]:
			var values: Dictionary = player.get(field, {}) as Dictionary
			_fee_expect(values.size() == 6, "six color " + field)
			for color: String in FEE_COLORS:
				var value: Variant = values.get(color)
				_fee_expect(typeof(value) == TYPE_INT and int(value) >= 0 and int(value) <= 6, "bounded integer " + field + color)
				row[field][color] = value
		for action_id: String in (player.get("reservations", {}) as Dictionary):
			row["reservations"][action_id] = {}
			var reservation: Dictionary = player["reservations"][action_id] as Dictionary
			_fee_expect(reservation.size() == 6, "six color reservation")
			for color: String in FEE_COLORS:
				var value: Variant = reservation.get(color)
				_fee_expect(typeof(value) == TYPE_INT and int(value) >= 0 and int(value) <= 6, "bounded reservation " + color)
				row["reservations"][action_id][color] = value
		result[actor] = row
	return result

func _fee_checkpoint(kind: String, state: Dictionary, authority: bool = false, lock_receipt: Dictionary = {}) -> String:
	_fee_sequence += 1
	var id := "%04d" % _fee_sequence
	var clock: Array = _qa_clock(_qa_owner, _fee_kernel)
	var raw_name := "checkpoint-" + id + ".bin"
	var authority_name := ""
	var raw: Dictionary = {"asset_state": state.duplicate(true), "clock": clock.duplicate(),
		"facility_state": (_qa_owner.get("_facility_state") as Dictionary).duplicate(true),
		"facility_slots": (_qa_owner.get("_facility_slots") as Array).duplicate(true),
		"queued_by_player": (_qa_owner.get("_queued_by_player") as Dictionary).duplicate(true),
		"lock_receipt": lock_receipt.duplicate(true)}
	_fee_write(raw_name, var_to_bytes(raw), kind, true)
	if authority:
		if not _qa_failures.is_empty():
			return ""
		if not _fee_expect(_quiet(_qa_owner, _fee_flow) and not _qa_pending(_fee_flow, _qa_owner) and not _qa_fault(_fee_flow, _fee_kernel)
			and typeof(_fee_kernel.get("_elapsed_remainder_us")) == TYPE_INT and int(_fee_kernel.get("_elapsed_remainder_us")) == 0
			and not bool(_fee_kernel.get("_tick_consumer_active")) and not bool(_fee_kernel.get("_tick_consumer_pending")), "quiet original snapshot boundary"):
			return ""
		var all_bytes: PackedByteArray = _qa_authority(_qa_owner, _fee_kernel, _fee_flow)
		var inventory: Dictionary = bytes_to_var(all_bytes) as Dictionary
		var kernel_snapshot: Dictionary = (inventory.get("owner_complete", {}) as Dictionary).get("kernel_complete_snapshot", {}) as Dictionary
		if not _fee_expect(typeof(kernel_snapshot.get("accepted")) == TYPE_BOOL and kernel_snapshot.get("accepted") == true
			and kernel_snapshot.get("snapshot") is Dictionary and not (kernel_snapshot.get("snapshot") as Dictionary).is_empty(), "accepted original quiet Kernel lease"):
			return ""
		authority_name = "authority-" + id + ".bin"
		_fee_write(authority_name, all_bytes, "full_authority", true)
	_fee_checkpoints.append({"id": id, "kind": kind, "raw_path": raw_name, "authority_path": authority_name,
		"clock": clock, "players": _fee_mirror(state)})
	return id

func _fee_flags(dto: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: String in ["buffered", "pending", "authority_committed", "accepted"]:
		result[key] = {"present": dto.has(key), "type": typeof(dto.get(key)), "value": dto.get(key)}
	return result

func _fee_event(dto: Dictionary, channel: String) -> void:
	if not _fee_recording:
		return
	var raw: PackedByteArray = var_to_bytes({"channel": channel, "dto": dto.duplicate(true)})
	if _fee_buffered_bytes + _qa_write_total + raw.size() * 3 > QA_BUDGET:
		_fee_expect(false, "bounded complete event evidence budget")
		return
	_fee_buffered_bytes += raw.size() * 3
	_fee_complete.append(raw)
	if channel == "receipt_ready" and dto.get("schema") == "V076BufferedApplicationInputV1":
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(raw)
		_fee_transport_rows.append({"index": _fee_transport.size(), "globalindex": _fee_complete.size() - 1,
			"raw_inner_sha256": hash.finish().hex_encode(), "bytes": raw.size(), "flags": _fee_flags(dto),
			"clock": _qa_clock(_qa_owner, _fee_kernel)})
		_fee_transport.append(raw)
		_fee_expect(not dto.has("accepted") and dto.get("buffered") == true and dto.get("pending") == true
			and dto.get("authority_committed") == false, "transport no authority acceptance")
	else:
		_fee_native.append(raw)

func _fee_lock(dto: Dictionary) -> void:
	if not _fee_target or str(dto.get("actor_id", "")) != _fee_local:
		return
	_fee_lock_checkpoint = _fee_checkpoint("accepted_lock_observation", _fee_copy_state(), false, dto)
	var player: Dictionary = ((_qa_owner.get("_asset_state") as Dictionary)["players"] as Dictionary)[_fee_local]
	for action: Dictionary in _fee_actions:
		action["lock_accepted"] = dto.get("accepted") == true
		action["lock_checkpoint"] = _fee_lock_checkpoint
		var reservation: Dictionary = (player.get("reservations", {}) as Dictionary).get(action["action_id"], {}) as Dictionary
		action["reservation"] = reservation.duplicate(true)
		_fee_expect(reservation.size() == 6, "original accepted lock has six color reservation")
		for color: String in FEE_COLORS:
			var expected: int = int(action["asset_cost"]) if color == action["primary_color"] else 0
			_fee_expect(typeof(reservation.get(color)) == TYPE_INT and int(reservation.get(color, -1)) == expected,
				"actual original reservation equals authored fee")
	_fee_before = _fee_copy_state()
	_fee_before_id = _fee_lock_checkpoint

func _fee_result_fields(result: Dictionary) -> Dictionary:
	return {"outcome_id": result.get("outcome_id"), "reason_code": result.get("reason_code"),
		"asset_refund_applied": result.get("asset_refund_applied"), "action_slot_refunded": result.get("action_slot_refunded"),
		"normal_card_destination": result.get("normal_card_destination")}

func _fee_public_fields(dto: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for field: String in ["outcome_id", "reason_code", "asset_reservation_released", "normal_card_destination",
		"action_slot_refunded", "facility_created", "facility_upgraded", "facility_repaired", "facility_action_mode", "target_slot_id"]:
		result[field] = dto.get(field)
	return result

func _fee_resolution(dto: Dictionary) -> void:
	if not _fee_target:
		return
	var after: Dictionary = _fee_copy_state()
	var before_id: String = _fee_before_id
	_fee_expect(not before_id.is_empty(), "actual pre process or prior commit observation")
	var after_id: String = _fee_checkpoint("resolution_observation", after)
	var receipts: Array = after.get("receipts", []) as Array
	if not _fee_expect(not receipts.is_empty(), "actual committed asset receipt"):
		return
	var receipt: Dictionary = receipts.back() as Dictionary
	var facility_state: Dictionary = _qa_owner.get("_facility_state") as Dictionary
	var public_receipts: Array = facility_state.get("resolution_receipts", []) as Array
	if public_receipts.is_empty():
		return
	var public_receipt: Dictionary = public_receipts.back() as Dictionary
	if dto.get("action_domain") != "facility" or dto.get("combat_receipt_id") != public_receipt.get("receipt_id") \
		or dto.get("anonymous_action_id") != public_receipt.get("anonymous_action_id"):
		return
	var public_id: String = str(public_receipt.get("receipt_id", ""))
	if not _fee_expect(not _fee_seen_public_receipts.has(public_id), "each linked public settlement exactly once"):
		return
	_fee_seen_public_receipts[public_id] = true
	_fee_expect(receipt.get("action_id") == public_receipt.get("action_id") and receipt.get("actor_id") == public_receipt.get("actor_id")
		and receipt.get("batch_id") == after.get("batch_id") and after.get("batch_id") == facility_state.get("batch_id"), "original asset public batch identity link")
	var action_id: String = str(receipt.get("action_id", ""))
	for action: Dictionary in _fee_actions:
		if str(action["action_id"]) != action_id:
			continue
		_fee_expect(not bool(action["observed"]), "selected action resolution exactly once")
		action["observed"] = true
		action["resolution_before"] = before_id
		action["resolution_after"] = after_id
		var player: Dictionary = (after["players"] as Dictionary)[_fee_local] as Dictionary
		var result: Dictionary = (player.get("action_results", {}) as Dictionary).get(action_id, {}) as Dictionary
		action["result"] = _fee_result_fields(result)
		action["public_result"] = _fee_public_fields(dto)
		var name := "receipt-%04d.bin" % _fee_sequence
		action["receipt_path"] = name
		var evidence: Dictionary = {"asset_receipt": receipt.duplicate(true), "asset_result": result.duplicate(true),
			"public_receipt": dto.duplicate(true), "facility_receipt": public_receipt.duplicate(true), "facility_state": (_qa_owner.get("_facility_state") as Dictionary).duplicate(true),
			"owner_private_dbg": _qa_owner.call("_dbg_projection", _fee_local),
			"owner_dbg_authority": ((_qa_owner.get("_dbg_by_player") as Dictionary)[_fee_local] as RefCounted).call("core_authority_snapshot"),
			"clock": _qa_clock(_qa_owner, _fee_kernel)}
		_fee_write(name, var_to_bytes(evidence), "selected_original_receipts", true)
		var dbg_facts: Dictionary = (_qa_owner.call("_dbg_projection", _fee_local) as Dictionary).get("facts", {}) as Dictionary
		action["card_zone_counts"] = {}
		for zone: String in ["hand", "committed_escrow", "discard"]:
			var count := 0
			for card: Dictionary in dbg_facts.get(zone, []) as Array:
				if card.get("instance_id") == action["card_instance_id"]:
					count += 1
			action["card_zone_counts"][zone] = count
			_fee_expect(count == (1 if zone == "discard" else 0), "actual selected card discard once and no hand escrow copy")
		_fee_validate_action(action, _fee_before, after, dto, result)
	_fee_before = after
	_fee_before_id = after_id

func _fee_validate_action(action: Dictionary, before: Dictionary, after: Dictionary, dto: Dictionary, result: Dictionary) -> void:
	var old_player: Dictionary = (before.get("players", {}) as Dictionary).get(_fee_local, {}) as Dictionary
	var player: Dictionary = (after.get("players", {}) as Dictionary).get(_fee_local, {}) as Dictionary
	var reservation: Dictionary = action["reservation"] as Dictionary
	var expected: String = str(action["expected"])
	var consume: bool = expected != "refund"
	if consume and dto.get("outcome_id") == "facility_action_fizzled" and result.get("asset_refund_applied") == true:
		_fee_stop = "INCOMPLETE_OTHER_ACTOR_WON_SELECTED_BUILD_SLOT"
		return
	if expected == "refund" and (_fee_actions.is_empty() or _fee_actions[0]["public_result"].get("facility_created") != true):
		_fee_stop = "INCOMPLETE_A_DID_NOT_CREATE_SELECTED_SLOT"
		return
	for color: String in FEE_COLORS:
		var amount: int = int(reservation.get(color, -99))
		_fee_expect(int((old_player.get("assets", {}) as Dictionary).get(color, -99))
			- int((player.get("assets", {}) as Dictionary).get(color, -99)) == (amount if consume else 0), "per commit asset fee delta " + color)
		_fee_expect(int((old_player.get("reserved_totals", {}) as Dictionary).get(color, -99))
			- int((player.get("reserved_totals", {}) as Dictionary).get(color, -99)) == amount, "full reservation release " + color)
	_fee_expect(not (player.get("reservations", {}) as Dictionary).has(action["action_id"]), "selected reservation removed")
	for actor: String in _qa_owner.call("player_ids") as Array:
		if actor != _fee_local:
			_fee_expect(var_to_bytes(((before["players"] as Dictionary)[actor] as Dictionary).get("assets"))
				== var_to_bytes(((after["players"] as Dictionary)[actor] as Dictionary).get("assets")), "other actor balances unchanged")
	_fee_expect(dto.get("facility_action_mode") == "BUILD_NEW" and dto.get("target_slot_id") == action["target_slot_id"]
		and dto.get("normal_card_destination") == "discard" and dto.get("action_slot_refunded") == false,
		"original bound mode target discard action slot")
	if consume:
		_fee_expect(result.get("outcome_id") == "success" and result.get("asset_refund_applied") == false
			and dto.get("outcome_id") == "facility_action_resolved" and dto.get("facility_created") == true, "actual BUILD success")
	else:
		_fee_expect(result.get("outcome_id") == "invalid_target_fizzle_full_asset_refund" and result.get("asset_refund_applied") == true
			and result.get("normal_card_destination") == "discard" and dto.get("outcome_id") == "facility_action_fizzled"
			and dto.get("reason_code") == "facility_target_invalid_slot_occupied" and dto.get("facility_created") == false
			and dto.get("asset_reservation_released") == true, "actual positive BUILD contention full refund")
		_fee_expect(not _fee_actions.is_empty() and bool(_fee_actions[0]["observed"])
			and _fee_actions[0]["public_result"].get("facility_created") == true, "original A built first")

func _fee_issue(kind: String, params: Dictionary = {}) -> Dictionary:
	if _fee_halted():
		return {}
	var intent: Dictionary = _fee_flow.call("issue_intent", kind, params) as Dictionary
	_fee_intents.append(intent.duplicate(true))
	return _fee_flow.call("submit_intent", intent) as Dictionary

func _fee_queue(option: Dictionary, expected: String = "") -> bool:
	var receipt: Dictionary = _fee_issue("card.queue", {"card_instance_id": option["card_instance_id"], "target_slot_id": option["target_slot_id"]})
	if not _fee_expect(receipt.get("accepted") == true, "original queue accepted"):
		return false
	if not expected.is_empty():
		var binding: Dictionary = receipt.get("binding", {}) as Dictionary
		_fee_expect(not str(binding.get("action_id", "")).is_empty(), "original action identity")
		_fee_actions.append({"actor_id": _fee_local, "action_id": str(binding.get("action_id", "")),
			"card_instance_id": option["card_instance_id"], "card_definition_id": option["card_definition_id"],
			"card_level": int((_qa_owner.call("_card_for_queued_action", _fee_local, option["card_instance_id"]) as Dictionary).get("level", -1)),
			"target_slot_id": option["target_slot_id"], "card_zone_counts": {},
			"expected": expected, "asset_cost": option["asset_cost"], "primary_color": option["primary_color"],
			"lock_checkpoint": "", "lock_accepted": false, "resolution_before": "", "resolution_after": "", "receipt_path": "",
			"reservation": {}, "observed": false, "result": {}, "public_result": {}})
	return await _fee_drain()

func _fee_options() -> Array:
	return _qa_owner.call("legal_card_actions", _fee_local) as Array

func _fee_empty_build(option: Dictionary) -> bool:
	return not bool(option.get("queued", false)) and str(option.get("action_domain", "facility")) == "facility" \
		and option.get("facility_action_mode") == "BUILD_NEW" and option.get("occupancy") == "empty"

func _fee_pair() -> Array:
	var options: Array = _fee_options()
	var player: Dictionary = ((_qa_owner.get("_asset_state") as Dictionary).get("players", {}) as Dictionary).get(_fee_local, {}) as Dictionary
	for paid: Dictionary in options:
		if not _fee_empty_build(paid) or paid.get("card_origin_class") != "standard" or int(paid.get("asset_cost", 0)) != 1:
			continue
		var actual_card: Dictionary = _qa_owner.call("_card_in_hand", _fee_local, paid["card_instance_id"]) as Dictionary
		if actual_card.get("origin_class") != "standard" or int(actual_card.get("level", -1)) != 1 \
			or actual_card.get("definition_id") != paid.get("card_definition_id") \
			or int(actual_card.get("primary_asset_cost", -1)) != 1 or int(actual_card.get("secondary_asset_cost", -1)) != 0 \
			or int(actual_card.get("any_asset_cost", -1)) != 0:
			continue
		if int((player.get("assets", {}) as Dictionary).get(paid.get("primary_color"), 0)) < int(paid["asset_cost"]):
			continue
		if _fee_case == "success":
			var selected: Dictionary = paid
			for candidate: Dictionary in options:
				if _fee_empty_build(candidate) \
					and candidate.get("card_instance_id") == paid.get("card_instance_id") \
					and candidate.get("card_definition_id") == paid.get("card_definition_id") \
					and candidate.get("primary_color") == paid.get("primary_color") \
					and candidate.get("asset_cost") == paid.get("asset_cost") \
					and str(candidate.get("target_slot_id", "")) > str(selected.get("target_slot_id", "")):
					selected = candidate
			return [selected]
		for starter: Dictionary in options:
			if _fee_empty_build(starter) and starter.get("card_origin_class") == "starter_bootstrap" and int(starter.get("asset_cost", -1)) == 0 \
				and starter.get("card_instance_id") != paid.get("card_instance_id") and starter.get("target_slot_id") == paid.get("target_slot_id") \
				and starter.get("primary_color") == paid.get("primary_color") and starter.get("facility_type") == paid.get("facility_type"):
				return [starter, paid]
	return []

func _fee_acquire_visible() -> void:
	var core: Object = _qa_owner.get("_track_core")
	var projection: Dictionary = core.call("player_projection_v1", _fee_local) as Dictionary
	var items: Array = (projection.get("viewer_private_facts", {}) as Dictionary).get("own_segment_items", []) as Array
	for item: Dictionary in items:
		if not bool(item.get("claimable", false)) or item.get("card_kind") != "normal_card":
			continue
		_fee_issue("track.acquire", {"source_instance_id": str(item.get("instance_id", ""))})
		await _fee_drain()
		return

func _fee_fill_naturally(limit: int = 3) -> void:
	var used: Dictionary = {}
	for unused: int in range(limit):
		var selected: Dictionary = {}
		for option: Dictionary in _fee_options():
			var id: String = str(option.get("card_instance_id", ""))
			if _fee_empty_build(option) and option.get("card_origin_class") == "starter_bootstrap" \
				and int(option.get("asset_cost", -1)) == 0 and not used.has(id):
				selected = option
				break
		if selected.is_empty():
			break
		used[str(selected["card_instance_id"])] = true
		if not await _fee_queue(selected):
			break

func _fee_to_last() -> bool:
	if not _fee_expect(_fee_issue("ui.pacing.set", {"multiplier": 1}).get("accepted") == true, "original playtest pace"):
		return false
	await _fee_drain()
	for unused: int in range(2400):
		if _qa_last_ready(_qa_owner):
			break
		if not _qa_failures.is_empty() or not _fee_stop.is_empty() or _qa_fault(_fee_flow, _fee_kernel) or str(_qa_owner.call("phase")) in ["failed", "finished", "game_over"]:
			return false
		var input_us: int = 0 if _qa_pending(_fee_flow, _qa_owner) else int(_fee_kernel.call("next_tick_elapsed_input_us"))
		_fee_tape.append({"tick": _fee_kernel.call("current_tick"), "elapsed_us": input_us,
			"batch": _qa_owner.get("_batch_number"), "phase": _qa_owner.call("phase")})
		_fee_before = _fee_copy_state()
		if _fee_target:
			_fee_before_id = _fee_checkpoint("resolution_observation", _fee_before)
		if _fee_halted():
			return false
		_fee_flow.call("_process", float(input_us) / 1000000.0)
		await process_frame
		if _fee_halted():
			return false
	_fee_issue("ui.pacing.set", {"multiplier": 0})
	var drained: bool = await _fee_drain()
	return _qa_last_ready(_qa_owner) and drained

func _fee_finish_boundary() -> bool:
	if not _qa_failures.is_empty() or not _fee_stop.is_empty() or not _qa_last_ready(_qa_owner) \
		or int(_qa_owner.get("_terminal_drain_started_tick")) >= 0:
		_fee_stop = "INCOMPLETE_TERMINAL_OR_LAST_MAINTENANCE_UNAVAILABLE"
		return false
	var clock: Array = _qa_clock(_qa_owner, _fee_kernel)
	var batch: int = int(_qa_owner.get("_batch_number"))
	var metrics_before: Dictionary = _qa_owner.call("manual_macro_boundary_metrics") as Dictionary
	if _fee_target:
		_fee_checkpoint("quiet_authority", _fee_copy_state(), true)
	if not _qa_failures.is_empty():
		return false
	var native_start: int = _fee_native.size()
	var intent: Dictionary = _fee_flow.call("issue_intent", "maintenance.finish", {}) as Dictionary
	_fee_intents.append(intent.duplicate(true))
	var returned: Dictionary = _fee_flow.call("submit_intent", intent) as Dictionary
	var admitted: bool = bool(_fee_flow.get("_v076_manual_macro_active"))
	_fee_expect(admitted == _fee_enabled, "actual manual branch admission")
	_fee_expect((returned.get("buffered") == true and not returned.has("accepted") and returned.get("authority_committed") == false)
		if _fee_enabled else returned.get("accepted") == true, "actual finish return contract")
	var frames := 0
	for unused: int in range(1800):
		if _fee_halted() or not _qa_pending(_fee_flow, _qa_owner):
			break
		await process_frame
		if _fee_halted():
			break
		_fee_flow.call("_process", 0.0)
		frames += 1
		_fee_expect(_qa_clock(_qa_owner, _fee_kernel) == clock, "fixed exact macro clock and remainder")
	var complete: bool = not _qa_pending(_fee_flow, _qa_owner) and not _qa_fault(_fee_flow, _fee_kernel)
	if _fee_target:
		var count := 0
		for index: int in range(native_start, _fee_native.size()):
			var event: Dictionary = bytes_to_var(_fee_native[index]) as Dictionary
			if event.get("channel") == "receipt_ready" and (event.get("dto", {}) as Dictionary).get("intent_id") == intent.get("intent_id"):
				count += 1
		_fee_expect(count == 1, "original authoritative finish receipt exactly once")
	var metrics_after: Dictionary = _qa_owner.call("manual_macro_boundary_metrics") as Dictionary
	var natural_terminal: bool = complete and (int(_qa_owner.get("_terminal_drain_started_tick")) >= 0 or str(_qa_owner.call("phase")) in ["finished", "game_over", "settlement"])
	if natural_terminal:
		_fee_stop = "INCOMPLETE_NATURAL_TERMINAL_AT_FINISH"
	for piece: String in PIECES:
		if natural_terminal:
			continue
		var amount: int = (_qa_owner.call("player_ids") as Array).size() if piece == "base_actor" else 1
		var delta: int = int((metrics_after[piece] as Dictionary)["count"]) - int((metrics_before[piece] as Dictionary)["count"])
		_fee_expect(delta == (amount if _fee_enabled else 0), "each original macro piece exactly once " + piece)
	if not natural_terminal:
		_fee_expect(complete and int(_qa_owner.get("_batch_number")) == batch + 1 and _qa_owner.call("phase") == "submission",
			"original next batch once")
		_fee_expect(int(_qa_owner.get("_submission_deadline_msec")) == int(clock[0]) + 30000, "original exact next deadline")
	_fee_macros.append({"batch_before": batch, "batch_after": _qa_owner.get("_batch_number"), "clock": clock,
		"admitted": admitted, "completed": complete, "expected_enabled": _fee_enabled,
		"metrics_before": metrics_before, "metrics_after": metrics_after, "frames": frames})
	if _fee_target:
		_fee_checkpoint("quiet_authority", _fee_copy_state(), true)
	return complete and not natural_terminal and _qa_failures.is_empty()

func _fee_finish(status: String) -> void:
	_fee_recording = false
	if is_instance_valid(_fee_flow) and not _fee_local.is_empty() and not _fee_halted():
		await _fee_drain()
		if not _qa_pending(_fee_flow, _qa_owner) and not _qa_fault(_fee_flow, _fee_kernel):
			_fee_checkpoint("quiet_authority", _fee_copy_state(), true)
	_fee_write("commands-intents.bin", var_to_bytes(_fee_intents), "original_intents", true)
	_fee_write("input-tape.bin", var_to_bytes(_fee_tape), "original_elapsed_input", true)
	_fee_write("complete-ordered-events.bin", var_to_bytes(_fee_complete), "ordered_events")
	_fee_write("native-ordered-events.bin", var_to_bytes(_fee_native), "native_ordered_events", true)
	_fee_write("transport-events.bin", var_to_bytes(_fee_transport), "transport_events")
	_fee_write("macro-boundaries.bin", var_to_bytes(_fee_macros), "actual_macro_diagnostics")
	for path: String in _fee_sources:
		_fee_expect(FileAccess.get_sha256(path) == _fee_sources[path]["sha256"], "final source pin " + path)
	var final_status: String = "FAIL" if not _qa_failures.is_empty() else ("INCOMPLETE" if not _fee_stop.is_empty() else status)
	var catalogue: Dictionary = {"schema": "V076LegacyNonzeroFeeRawCatalogueV1", "candidate_path": FEE_PATH,
		"mode": "ON" if _fee_enabled else "OFF", "case_id": _fee_case, "status": final_status,
		"checks_passed": _qa_checks - _qa_failures.size(), "failures": _qa_failures.duplicate(),
		"player_ids": _qa_owner.call("player_ids"), "colors": FEE_COLORS,
		"clock_field_order": ["owner_clock_msec", "kernel_tick", "kernel_elapsed_remainder_us", "owner_last_committed_tick"],
		"source_bindings": _fee_sources, "closure": "SOURCE_PINS_ONLY_NOT_FULL_RUNTIME_CLOSURE",
		"files": _fee_files.duplicate(true), "strict_artifacts": _fee_strict.duplicate(), "checkpoints": _fee_checkpoints,
		"actions": _fee_actions, "streams": {"complete": "complete-ordered-events.bin", "native": "native-ordered-events.bin",
			"transport": "transport-events.bin", "transport_rows": _fee_transport_rows},
		"macro_boundaries": {"artifact": "macro-boundaries.bin", "rows": _fee_macros}, "limitations": FEE_LIMITATIONS}
	_fee_write("FEE-RAW-CATALOGUE.json", JSON.stringify(catalogue, "\t").to_utf8_buffer(), "catalogue")
	if not _qa_failures.is_empty():
		final_status = "FAIL"
	_fee_write("RESULT.json", JSON.stringify({"status": final_status, "stop_reason": _fee_stop,
		"formal_status": "HOLD", "comparison": "PENDING_INDEPENDENT_COMPARER", "runtime_fault": _qa_fault(_fee_flow, _fee_kernel),
		"checks": _qa_checks, "failures": _qa_failures, "limitations": FEE_LIMITATIONS}, "\t").to_utf8_buffer(), "result")
	if not _qa_failures.is_empty():
		final_status = "FAIL"
	_fee_bench_root.queue_free()
	await process_frame
	await process_frame
	print("V076_LEGACY_FEE_QA|status=%s|case=%s|checks=%d" % [final_status, _fee_case, _qa_checks])
	quit(0 if final_status == "PASS_LOCAL_SAMPLE_ONLY" else (3 if final_status.begins_with("INCOMPLETE") else 1))

func _qa_run() -> void:
	if Engine.get_main_loop() != self or OS.get_environment("V076_MANUAL_MACRO_QA") != "1" \
		or OS.get_environment("V076_LEGACY_FEE_QA") != "1":
		push_error("Explicit isolated fee QA required")
		quit(2)
		return
	_fee_case = OS.get_environment("V076_LEGACY_FEE_CASE")
	if OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") not in ["0", "1"]:
		push_error("Exact OFF or ON required")
		quit(2)
		return
	_fee_enabled = OS.get_environment("V076_MANUAL_MACRO_CONTINUATION") == "1"
	_qa_root = OS.get_environment("V076_MANUAL_MACRO_QA_ROOT").replace("\\", "/").simplify_path()
	var expected_root: String = FEE_ROOT + _fee_case + "/" + ("on" if _fee_enabled else "off")
	if _fee_case not in ["success", "contention"] or _qa_root != expected_root or not DirAccess.dir_exists_absolute(_qa_root) \
		or not DirAccess.get_files_at(_qa_root).is_empty() or not DirAccess.get_directories_at(_qa_root).is_empty():
		push_error("Exact guarded fresh E case/mode root required")
		quit(2)
		return
	for key: String in ["V076_MANUAL_MACRO_QA_FAIL", "V076_MANUAL_MACRO_QA_MODE", "V076_MANUAL_MACRO_QA_PLAYERS"]:
		if not OS.get_environment(key).is_empty():
			push_error("Fee QA forbids alternate mode, fault injection and player override")
			quit(2)
			return
	if get_script().resource_path != FEE_PATH or get_script().get_base_script() != load(PATH) \
		or get_script().source_code != FileAccess.get_file_as_string(FEE_PATH):
		push_error("Exact compiled QA and original MainLoop base required")
		quit(2)
		return
	var self_sha: String = OS.get_environment("V076_LEGACY_FEE_QA_SOURCE_SHA256")
	if self_sha.length() != 64 or FileAccess.get_sha256(FEE_PATH) != self_sha:
		push_error("Exact externally bound candidate source required")
		quit(2)
		return
	var pins: Dictionary = FEE_PINS.duplicate()
	pins[FEE_PATH] = self_sha
	pins[FEE_BENCH] = OS.get_environment("V076_LEGACY_FEE_BENCH_SHA256")
	for path: String in pins:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if not _fee_expect(str(pins[path]).length() == 64 and FileAccess.get_sha256(path) == pins[path], "actual source pin " + path):
			quit(2)
			return
		_fee_sources[path] = {"bytes": bytes.size(), "sha256": pins[path]}
	var program: PackedScene = load(FEE_BENCH)
	_fee_bench_root = program.instantiate()
	root.add_child(_fee_bench_root)
	_fee_flow = _fee_bench_root.get_node("V075RuntimeComposition")
	await process_frame
	_fee_flow.process_mode = Node.PROCESS_MODE_DISABLED
	_qa_owner = _fee_flow.get_node("V075RuntimeOwner")
	_fee_kernel = _fee_flow.get_node("V076DeterministicKernel")
	_qa_capture = (load("res://tests/fixtures/v076_screen_steps_native_authority_capture.gd") as GDScript).new()
	if not _fee_expect(_qa_owner.get_script() == load(OWNER) and _fee_flow.get_script() == load(FLOW),
		"exact original production owner flow identity"):
		await _fee_finish("FAIL")
		return
	var started: Dictionary = _fee_issue("new_game.start", {"player_count": 8, "seed": 900626424,
		"map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"})
	if not _fee_expect(started.get("accepted") == true, "original fresh game") or not await _fee_drain():
		await _fee_finish("FAIL")
		return
	if not _fee_expect(_qa_owner.get("_v076_time_kernel") == _fee_kernel
		and _qa_owner.get("_v076_projection_port") == _fee_flow,
		"exact original production kernel and projection binding after new game"):
		await _fee_finish("FAIL")
		return
	_fee_local = str(_qa_owner.call("local_player_id"))
	if not _fee_expect(_qa_owner.get("_v076_commodity_policy") == "legacy_facility_proxy"
		and _qa_owner.call("_v076_commodity_enabled") == false, "actual untouched LEGACY policy"):
		await _fee_finish("FAIL")
		return
	_fee_expect(_qa_owner.connect("submission_locked", _fee_lock) == OK, "original lock observation connection")
	_fee_expect(_qa_owner.connect("resolution_presented", _fee_resolution) == OK, "original resolution observation connection")
	for channel: String in QA_CHANNELS:
		_fee_expect(_fee_flow.has_signal(channel) and _fee_flow.connect(channel, _fee_event.bind(channel)) == OK, "original Flow signal " + channel)
	_fee_checkpoint("quiet_authority", _fee_copy_state(), true)
	for batch_attempt: int in range(12):
		if not _qa_failures.is_empty() or _qa_fault(_fee_flow, _fee_kernel):
			break
		if _qa_owner.call("phase") != "submission" \
			or int(_qa_owner.get("_terminal_drain_started_tick")) >= 0:
			_fee_stop = "INCOMPLETE_NATURAL_TERMINAL_PRECEDED_FEE_CASE"
			break
		await _fee_acquire_visible()
		var pair: Array = _fee_pair()
		if not pair.is_empty():
			_fee_target = true
			_fee_recording = true
			_fee_checkpoint("quiet_authority", _fee_copy_state(), true)
			if _fee_case == "contention":
				if not await _fee_queue(pair[0], "zero_build"):
					break
				var refreshed: Dictionary = {}
				for option: Dictionary in _fee_options():
					if _fee_empty_build(option) and option.get("card_instance_id") == pair[1]["card_instance_id"] \
						and option.get("target_slot_id") == pair[1]["target_slot_id"]:
						refreshed = option
						break
				if not _fee_expect(not refreshed.is_empty(), "original B remains legal after A queue") or not await _fee_queue(refreshed, "refund"):
					break
			elif not await _fee_queue(pair[0], "consume"):
				break
		elif batch_attempt != 1:
			await _fee_fill_naturally(1 if batch_attempt == 0 else 3)
		var lock_before: Dictionary = _fee_copy_state()
		var locked: Dictionary = _fee_issue("submission.lock")
		if not _fee_expect(locked.get("accepted") == true, "original local full lock accepted"):
			break
		if _fee_target:
			_fee_expect(not _fee_lock_checkpoint.is_empty(), "actual lock callback observed before resolution")
			var lock_after: Dictionary = _fee_copy_state()
			_fee_expect(var_to_bytes(((lock_before["players"] as Dictionary)[_fee_local] as Dictionary)["assets"])
				== var_to_bytes(((lock_after["players"] as Dictionary)[_fee_local] as Dictionary)["assets"]), "lock reserves without spending")
		if not await _fee_to_last():
			_fee_stop = "INCOMPLETE_NATURAL_LAST_MAINTENANCE_UNAVAILABLE"
			break
		if _fee_target:
			for action: Dictionary in _fee_actions:
				_fee_expect(bool(action["observed"]), "selected original action resolved once")
		if not await _fee_finish_boundary():
			break
		if _fee_target:
			await _fee_finish("PASS_LOCAL_SAMPLE_ONLY")
			return
	if _fee_stop.is_empty():
		_fee_stop = "INCOMPLETE_NATURAL_CARD_BALANCE_SLOT_OR_DRAW_PREREQUISITE"
	await _fee_finish("INCOMPLETE")
