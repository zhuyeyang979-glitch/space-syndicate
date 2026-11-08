extends RefCounted

# Dedicated one-shot producer. The worker receives primitive byte packets only.
# Owner, SceneTree, fees, events and Kernel ACK never cross this boundary.
const Plan := preload("res://scripts/presentation/v076_facility_damage_plan.gd")
const PublicCore := preload("res://scripts/v075/runtime/v075_public_action_batch_core.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const MAX_INPUT_BYTES: int = 32 * 1024 * 1024
var _thread: Thread
var _input_packet: PackedByteArray = PackedByteArray()
var _input_witness: PackedByteArray = PackedByteArray()
var _lease_packet: PackedByteArray = PackedByteArray()
var _context_packet: PackedByteArray = PackedByteArray()
var _output_packet: PackedByteArray = PackedByteArray()
var _output_witness: PackedByteArray = PackedByteArray()
# Joined and fully validated native output, frozen once before one-shot transfer.
var _finished_plan: Dictionary = {}
var _begun: bool = false
var _joined: bool = false
var _taken: bool = false
var _cancelled: bool = false


func begin(input: Dictionary, lease: Dictionary) -> Dictionary:
	if not Thread.is_main_thread() or _begun:
		return _fallback("facility_plan_main_one_shot_admission_required")
	_begun = true
	if not Frozen.is_frozen_data(input) or not Frozen.is_frozen_data(lease) or lease.is_empty():
		return _fallback("facility_plan_frozen_input_or_lease_invalid")
	if not (input.get("public_context") is Dictionary):
		return _fallback("facility_plan_native_context_missing")
	var context: Dictionary = input.get("public_context") as Dictionary
	if not bool(PublicCore.read_context_validation_report(context).get("valid", false)):
		return _fallback("facility_plan_native_context_invalid")
	_input_packet = var_to_bytes(input)
	_lease_packet = var_to_bytes(lease)
	_context_packet = var_to_bytes(context)
	if _input_packet.is_empty() or _input_packet.size() > MAX_INPUT_BYTES or _lease_packet.is_empty() or _lease_packet.size() > 8192:
		return _fallback("facility_plan_input_budget_requires_original_path")
	_input_witness = _input_packet.duplicate()
	_thread = Thread.new()
	var error: int = _thread.start(_build_worker.bind(_input_packet.duplicate()))
	if error != OK:
		_thread = null
		return _fallback("facility_plan_worker_start_failed")
	return {"accepted": true, "pending": true, "fallback_required": false, "input_bytes": _input_packet.size()}


func is_completed() -> bool:
	return _thread != null and _thread.is_started() and not _thread.is_alive()


func finish(lease: Dictionary, current_context: Dictionary) -> Dictionary:
	if not Thread.is_main_thread() or _joined:
		return _discard("facility_plan_main_one_shot_finish_required")
	if not is_completed():
		return {"accepted": true, "pending": true, "fallback_required": false}
	# Normal game frames only join already-completed work.
	var returned: Variant = _thread.wait_to_finish()
	_joined = true
	if _cancelled:
		return _discard("facility_plan_cancelled")
	if not Frozen.is_frozen_data(lease) or var_to_bytes(lease) != _lease_packet:
		return _discard("facility_plan_lease_changed")
	if _input_packet.is_empty() or _input_packet != _input_witness:
		return _discard("facility_plan_owned_input_witness_changed")
	if not bool(PublicCore.read_context_validation_report(current_context).get("valid", false)) or var_to_bytes(current_context) != _context_packet:
		return _discard("facility_plan_native_context_changed")
	if not (returned is Array) or (returned as Array).size() != 3:
		return _fallback("facility_plan_worker_return_invalid")
	var output: Array = returned as Array
	if not (output[0] is PackedByteArray) or not (output[1] is PackedByteArray) or typeof(output[2]) != TYPE_INT or output[0] != _input_witness:
		return _fallback("facility_plan_worker_input_proof_invalid")
	_output_packet = (output[1] as PackedByteArray).duplicate()
	_output_witness = _output_packet.duplicate()
	if _output_packet.is_empty() or _output_packet.size() > MAX_INPUT_BYTES:
		return _fallback("facility_plan_worker_output_budget_invalid")
	var decoded: Variant = bytes_to_var(_output_packet)
	if not (decoded is Dictionary):
		return _fallback("facility_plan_worker_output_shape_invalid")
	var plan: Dictionary = Frozen.detached_read_only(decoded as Dictionary)
	if plan.is_empty() or not Frozen.has_exact_fields(plan, ["result", "updates", "counter_deltas"]) or not (plan.get("result") is Dictionary) or not (plan.get("updates") is Dictionary) or not (plan.get("counter_deltas") is Dictionary):
		return _fallback("facility_plan_worker_full_native_plan_missing")
	# Retain this detached read-only native plan for the one-shot consumer.
	# Re-decoding and re-freezing the same witnessed packet in take_finished_plan
	# constructs an identical full state a second time on the main thread.
	_finished_plan = plan
	# This packet comes exclusively from the joined Plan.build producer, which
	# ran the complete original validations; no public caller supplies a plan.
	return {"accepted": true, "pending": false, "fallback_required": false, "worker_usec": output[2], "input_bytes": _input_packet.size()}


func take_finished_plan() -> Dictionary:
	if not Thread.is_main_thread() or not _joined or _taken or _cancelled or _output_packet.is_empty() or _output_packet != _output_witness or _finished_plan.is_empty():
		return {}
	# finish already decoded, validated exact native fields and recursively froze
	# this detached plan. It has never been exposed to a caller; keep the same
	# packet witness and one-shot gate, then transfer the immutable result.
	var plan: Dictionary = _finished_plan
	_finished_plan = {}
	_taken = true
	return plan


func cancel() -> bool:
	if not Thread.is_main_thread() or _taken:
		return false
	_cancelled = true
	_finished_plan = {}
	return true


func close_for_shutdown() -> bool:
	if not Thread.is_main_thread():
		return false
	_cancelled = true
	if _thread != null and _thread.is_started() and not _joined:
		_thread.wait_to_finish()
	_thread = null
	_joined = true
	_taken = true
	_output_packet = PackedByteArray()
	_output_witness = PackedByteArray()
	_finished_plan = {}
	return true


static func _build_worker(packet: PackedByteArray) -> Array:
	var began: int = Time.get_ticks_usec()
	var decoded: Variant = bytes_to_var(packet)
	if not (decoded is Dictionary):
		return []
	var input: Dictionary = Frozen.detached_read_only(decoded as Dictionary)
	if input.is_empty():
		return []
	var plan: Dictionary = Plan.build(input)
	if plan.is_empty():
		return []
	return [packet.duplicate(), var_to_bytes(plan), Time.get_ticks_usec() - began]


static func _fallback(reason: String) -> Dictionary:
	return {"accepted": false, "pending": false, "fallback_required": true, "reason_code": reason}


static func _discard(reason: String) -> Dictionary:
	return {"accepted": false, "pending": false, "fallback_required": false, "reason_code": reason}
