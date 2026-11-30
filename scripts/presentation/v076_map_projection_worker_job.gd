extends RefCounted

# One-shot, dedicated pure Map worker. No Node, scene-tree, rendering, authority
# or mutable foreground-adapter access occurs on the worker. Owner must retain
# this job until join, then atomically adopt its one-shot private adapter lease.
const MapSource := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const SnapshotTail := preload("res://scripts/presentation/v076_player_snapshot_tail.gd")
const FrozenContext := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
const MAX_TAIL_PACKET_BYTES := 32 * 1024 * 1024
const JOINED_MAP_META := &"v076_joined_map_memo"

# This proof belongs to one actually joined producer. A later job has to name
# that same live adapter and present the exact next publication token and input.
# The active adapter owns the proof; the proof retains no adapter or scene.
class JoinedMapMemo:
	extends RefCounted
	var _scope: PackedByteArray
	var _input: PackedByteArray
	var _model: PackedByteArray

	func _init(session_id: String, viewer_id: String, sequence: int, adapter: RefCounted, input: PackedByteArray) -> void:
		_scope = var_to_bytes([session_id, viewer_id, sequence, adapter.get_instance_id()])
		_input = input.duplicate()
		_model = (adapter.get("_read_model_verified_packet") as PackedByteArray).duplicate()

	func copy_for(session_id: String, viewer_id: String, next_sequence: int, adapter: RefCounted, input: PackedByteArray) -> PackedByteArray:
		if _scope != var_to_bytes([session_id, viewer_id, next_sequence - 1, adapter.get_instance_id()]) \
				or input != _input or input != adapter.get("_read_memo_input_bytes") \
				or not adapter.call("_read_model_packet_intact") or _model.is_empty() \
				or _model != adapter.get("_read_memo_output_bytes") or _model != adapter.get("_read_model_packet"):
			return PackedByteArray()
		return _model.duplicate()

var _tail_packet := PackedByteArray()
var _tail_witness := PackedByteArray()
var _completed_snapshot_packet := PackedByteArray()
var _completed_snapshot_witness := PackedByteArray()


var _thread: Thread
var _session_id: String = ""
var _event_sequence: int = -1
var _snapshot_generation: int = -1
var _viewer_id: String = ""
var _input_packet := PackedByteArray()
var _input_witness := PackedByteArray()
var _context_packet := PackedByteArray()
var _context_witness := PackedByteArray()
var _metadata_witness := PackedByteArray()
var _begun: bool = false
var _joined: bool = false
var _lease_taken: bool = false
var _finished_adapter: RefCounted
var _finished_outcome: Dictionary = {}
var _admission_usec: int = 0
var _previous_map_offered := false
var _previous_map_reused := false


func begin(session_id: String, event_sequence: int, snapshot_generation: int, viewer_id: String, map_receipt: Dictionary, public_facilities: Array, legal_actions: Array, snapshot: Dictionary = {}, tail_inputs: Dictionary = {}, published_adapter: RefCounted = null) -> Dictionary:
	if _begun:
		return _fallback("job_already_begun")
	_begun = true
	if not Thread.is_main_thread():
		return _fallback("main_thread_admission_required")
	var metadata: Array = [session_id, event_sequence, snapshot_generation, viewer_id]
	if session_id.is_empty() or event_sequence < 0 or snapshot_generation < 0 \
			or not MapSource._read_memo_type_gate(metadata, [4096, MapSource.READ_MEMO_MAX_KEY_BYTES], 0):
		return _fallback("publication_token_invalid")
	var started := Time.get_ticks_usec()
	# This is the ORIGINAL full current-input/type/budget/Unicode admission.
	# Unsupported/unknown values still use the caller's existing synchronous
	# producer path; no new game-state rejection is introduced by this helper.
	var packet: PackedByteArray = MapSource._read_memo_input_bytes_for(viewer_id, map_receipt, public_facilities, legal_actions)
	_admission_usec = Time.get_ticks_usec() - started
	if packet.is_empty():
		return _fallback("input_requires_original_synchronous_path")
	var decoded: Variant = bytes_to_var(packet)
	if not (decoded is Array) or (decoded as Array).size() != 5:
		return _fallback("admitted_input_shape_invalid")
	var input: Array = decoded as Array
	_session_id = session_id
	_event_sequence = event_sequence
	_snapshot_generation = snapshot_generation
	_viewer_id = viewer_id
	_metadata_witness = var_to_bytes(metadata).duplicate()
	_input_packet = packet.duplicate()
	_input_witness = packet.duplicate()
	_context_packet = var_to_bytes(input[4]).duplicate()
	_context_witness = _context_packet.duplicate()
	if not tail_inputs.is_empty():
		# This synchronous main-thread read ends at serialization. Only independent
		# byte buffers cross the worker boundary or survive as witnesses.
		var captured := {"snapshot": snapshot, "tail": tail_inputs}
		if not FrozenContext.is_detachable_data(captured):
			return _fallback("tail_input_requires_original_synchronous_path")
		_tail_packet = var_to_bytes(captured)
		if _tail_packet.is_empty() or _tail_packet.size() > MAX_TAIL_PACKET_BYTES:
			return _fallback("tail_input_budget_requires_original_path")
		_tail_witness = _tail_packet.duplicate()
	elif not snapshot.is_empty():
		return _fallback("tail_input_registration_missing")
	var previous_model := PackedByteArray()
	if published_adapter != null and published_adapter.get_script() == MapSource and published_adapter.has_meta(JOINED_MAP_META):
		var memo := published_adapter.get_meta(JOINED_MAP_META) as JoinedMapMemo
		if memo != null:
			previous_model = memo.copy_for(session_id, viewer_id, event_sequence, published_adapter, packet)
	_previous_map_offered = not previous_model.is_empty()
	_thread = Thread.new()
	# Bound packet is independent from each main-thread witness. Worker returns
	# through Thread only, never writing a result field polled by the main thread.
	var error: int = _thread.start(_build_worker.bind(packet.duplicate(), _tail_packet.duplicate(), previous_model))
	if error != OK:
		_thread = null
		return _fallback("worker_start_failed")
	return {"status": "pending", "fallback_required": false, "session_id": session_id, "event_sequence": event_sequence, "snapshot_generation": snapshot_generation, "viewer_id": viewer_id, "admission_usec": _admission_usec, "input_bytes": packet.size()}


func is_completed() -> bool:
	return _thread != null and _thread.is_started() and not _thread.is_alive()


func finish(expected_session_id: String, expected_event_sequence: int, expected_snapshot_generation: int, expected_viewer_id: String) -> Dictionary:
	if not Thread.is_main_thread():
		return _fallback("main_thread_finish_required")
	if _joined:
		return _fallback("job_already_joined")
	if not is_completed():
		return {"status": "pending", "fallback_required": false}
	var joined_at := Time.get_ticks_usec()
	# is_alive()==false above makes this join nonblocking. Caller must likewise
	# retain stale/cancelled jobs until they complete and are joined.
	var returned: Variant = _thread.wait_to_finish()
	_joined = true
	if not _metadata_matches(expected_session_id, expected_event_sequence, expected_snapshot_generation, expected_viewer_id):
		return _discard("publication_token_mismatch")
	if not _stored_input_proof_intact():
		return _fallback("admitted_input_witness_mismatch")
	var current_context := _current_context_bytes()
	if current_context.is_empty() or current_context != _context_witness:
		return _fallback("validator_context_changed")
	var expected_fields := (7 if _tail_packet.is_empty() else 10) + int(_previous_map_offered)
	if not (returned is Array) or (returned as Array).size() != expected_fields:
		return _fallback("worker_return_shape_invalid")
	var output: Array = returned as Array
	var adapter: RefCounted = output[0] as RefCounted
	if adapter == null or adapter.get_script() != MapSource \
			or not (output[1] is Dictionary) or not (output[2] is Dictionary) \
			or not (output[3] is PackedByteArray) or not (output[4] is Dictionary):
		return _fallback("worker_producer_identity_invalid")
	if (output[3] as PackedByteArray) != _input_witness:
		return _fallback("worker_input_not_exact")
	var projection: Dictionary = output[1] as Dictionary
	var identity: Dictionary = output[2] as Dictionary
	var worker_report: Dictionary = output[4] as Dictionary
	if not bool(worker_report.get("valid", false)) or projection.is_empty():
		return _fallback("worker_projection_requires_original_path")
	# Only the actual joined producer's independent sealed byte packet supplies
	# this proof. There is no caller flag to bless an arbitrary DTO. All full
	# semantic/privacy/seal/type/output gates already ran on the worker.
	if not bool(adapter.call("_read_model_packet_intact")):
		return _fallback("worker_read_model_proof_invalid")
	var model: Array = adapter.call("_read_model_values") as Array
	var actual_identity: Dictionary = adapter.call("_read_model_identity_for", model) as Dictionary
	if model.size() != 3 or identity != actual_identity or var_to_bytes(model[0]) != var_to_bytes(projection) \
			or str(identity.get("viewer_id", "")) != _viewer_id \
			or str(projection.get("viewer_id", "")) != _viewer_id \
			or str(identity.get("projection_fingerprint", "")) != str(projection.get("projection_fingerprint", "")) \
			or str(identity.get("map_fingerprint", "")) != str(projection.get("map_fingerprint", "")):
		return _fallback("worker_projection_packet_mismatch")
	var completed_snapshot: Dictionary = {}
	var worker_tail_usec := 0
	if not _tail_packet.is_empty():
		if not (output[7] is Dictionary) or not (output[8] is PackedByteArray) \
				or (output[8] as PackedByteArray) != _tail_witness \
				or (output[7] as Dictionary).is_empty() \
				or (output[7] as Dictionary).get("viewer_id") != _viewer_id:
			return _fallback("worker_tail_packet_mismatch")
		completed_snapshot = output[7] as Dictionary
		_completed_snapshot_packet = var_to_bytes(completed_snapshot)
		if _completed_snapshot_packet.is_empty() or _completed_snapshot_packet.size() > MAX_TAIL_PACKET_BYTES:
			return _fallback("worker_tail_output_budget_invalid")
		_completed_snapshot_witness = _completed_snapshot_packet.duplicate()
		worker_tail_usec = int(output[9])
	if _previous_map_offered:
		if not (output.back() is bool):
			return _fallback("worker_return_shape_invalid")
		_previous_map_reused = output.back()
	_finished_adapter = adapter
	_finished_outcome = {"status": "ready", "fallback_required": false, "session_id": _session_id, "event_sequence": _event_sequence, "snapshot_generation": _snapshot_generation, "viewer_id": _viewer_id, "projection": projection.duplicate(true), "read_model_identity": identity.duplicate(true), "full_worker_validation": worker_report.duplicate(true), "admission_usec": _admission_usec, "worker_usec": int(output[5]), "worker_full_validation_usec": int(output[6]), "join_and_proof_usec": Time.get_ticks_usec() - joined_at, "input_bytes": _input_witness.size(), "exact_input_witness_verified": true, "context_bytes": _context_witness.size(), "exact_context_witness_verified": true}
	if not _tail_packet.is_empty():
		_finished_outcome["completed_snapshot"] = completed_snapshot.duplicate(true)
		_finished_outcome["worker_tail_usec"] = worker_tail_usec
		_finished_outcome["tail_input_bytes"] = _tail_witness.size()
	return _finished_outcome.duplicate(true)


# Owner-only side channel. The RefCounted is never put in a snapshot/DTO/JSON.
# No unfinished adapter is shared with foreground readers. One successful lease.
func take_finished_adapter() -> RefCounted:
	if not Thread.is_main_thread() or not _joined or _lease_taken \
			or _finished_adapter == null or str(_finished_outcome.get("status", "")) != "ready" \
			or not _stored_input_proof_intact() or _current_context_bytes() != _context_witness \
			or not bool(_finished_adapter.call("_read_model_packet_intact")):
		return null
	_lease_taken = true
	var adapter := _finished_adapter
	_finished_adapter = null
	adapter.set_meta(JOINED_MAP_META, JoinedMapMemo.new(_session_id, _viewer_id, _event_sequence, adapter, _input_witness))
	return adapter


# Only orderly Main teardown may join an alive worker. Normal frame publication
# continues to call finish only after is_completed, never blocking a live frame.
# The producer touches no Node; retain this job/resources until this join returns.
func close_for_shutdown() -> bool:
	if not Thread.is_main_thread():
		return false
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	_begun = true
	_joined = true
	_lease_taken = true
	_finished_adapter = null
	_finished_outcome = {}
	_input_packet = PackedByteArray()
	_input_witness = PackedByteArray()
	_context_packet = PackedByteArray()
	_context_witness = PackedByteArray()
	_metadata_witness = PackedByteArray()
	_tail_packet = PackedByteArray()
	_tail_witness = PackedByteArray()
	_completed_snapshot_packet = PackedByteArray()
	_completed_snapshot_witness = PackedByteArray()
	return true


func admitted_input_witness() -> PackedByteArray:
	return _input_witness.duplicate() if _tail_witness.is_empty() else var_to_bytes([_input_witness, _tail_witness])


func current_context_witness() -> PackedByteArray:
	return _context_witness.duplicate() if _tail_witness.is_empty() else var_to_bytes([_context_witness, _tail_witness])


func _metadata_matches(session_id: String, event_sequence: int, generation: int, viewer_id: String) -> bool:
	return session_id == _session_id and event_sequence == _event_sequence \
		and generation == _snapshot_generation and viewer_id == _viewer_id \
		and var_to_bytes([_session_id, _event_sequence, _snapshot_generation, _viewer_id]) == _metadata_witness


func _stored_input_proof_intact() -> bool:
	return not _input_packet.is_empty() and _input_packet == _input_witness \
		and not _context_packet.is_empty() and _context_packet == _context_witness \
		and _tail_packet == _tail_witness \
		and _completed_snapshot_packet == _completed_snapshot_witness


static func _current_context_bytes() -> PackedByteArray:
	var context: Array = MapSource._read_memo_dependency_state()
	if not MapSource._read_memo_type_gate(context, [MapSource.READ_MEMO_MAX_NODES, MapSource.READ_MEMO_MAX_KEY_BYTES], 0):
		return PackedByteArray()
	return var_to_bytes(context)


static func _build_worker(packet: PackedByteArray, tail_packet: PackedByteArray = PackedByteArray(), previous_model: PackedByteArray = PackedByteArray()) -> Array:
	var began := Time.get_ticks_usec()
	# Objects remain disabled by the one-argument bytes_to_var API. Only the
	# bound packet admitted by the main thread reaches this one-shot worker.
	var decoded: Variant = bytes_to_var(packet)
	if not (decoded is Array) or (decoded as Array).size() != 5:
		return []
	var input: Array = decoded as Array
	if not (input[0] is String) or not (input[1] is Dictionary) \
			or not (input[2] is Array) or not (input[3] is Array):
		return []
	var completed_snapshot: Dictionary = {}
	var tail_usec := 0
	if not tail_packet.is_empty():
		var tail_value: Variant = bytes_to_var(tail_packet)
		if not (tail_value is Dictionary):
			return []
		var captured := FrozenContext.detached_read_only(tail_value as Dictionary)
		if captured.is_empty() or not (captured.get("snapshot") is Dictionary) or not (captured.get("tail") is Dictionary):
			return []
		var completed := SnapshotTail.complete(captured["snapshot"], captured["tail"])
		if completed.is_empty():
			return []
		completed_snapshot = completed["snapshot"]
		tail_usec = int(completed["worker_tail_usec"])
	var adapter := MapSource.new()
	var restored := false
	if not previous_model.is_empty():
		var previous: Variant = bytes_to_var(previous_model)
		if previous is Array and previous.size() == 3 and previous[0] is Dictionary and previous[1] is Dictionary and previous[2] is Array:
			# Re-run the adapter's normal output type/size gate. Only bytes from the
			# just-published, input-matched producer reach this private worker call.
			var installed := adapter._install_read_model(previous)
			if not installed.is_empty() and installed == previous_model:
				adapter._read_memo_input_bytes = packet.duplicate()
				adapter._read_memo_output_bytes = installed.duplicate()
				restored = true
		if not restored:
			adapter = MapSource.new()
	var projection := adapter.adapt(input[0], input[1], input[2], input[3])
	if restored and (projection.is_empty() or adapter._read_model_generation != 1):
		# The fresh input gate declined the memo. Use an ordinary first-generation
		# producer so even the published generation matches a cold start.
		adapter = MapSource.new()
		projection = adapter.adapt(input[0], input[1], input[2], input[3])
		restored = false
	var validation_began := Time.get_ticks_usec()
	var full_report: Dictionary = MapSource.validation_report(projection)
	var validation_usec := Time.get_ticks_usec() - validation_began
	var identity: Dictionary = adapter.call("read_model_identity") as Dictionary
	var actual_input: PackedByteArray = adapter.get("_read_memo_input_bytes") as PackedByteArray
	var result: Array = [adapter, projection, identity, actual_input.duplicate(), full_report, Time.get_ticks_usec() - began, validation_usec]
	if not tail_packet.is_empty():
		result.append(completed_snapshot)
		result.append(tail_packet.duplicate())
		result.append(tail_usec)
	if not previous_model.is_empty():
		result.append(restored)
	return result


static func _fallback(reason: String) -> Dictionary:
	return {"status": "sync_fallback", "fallback_required": true, "reason_code": reason}


static func _discard(reason: String) -> Dictionary:
	return {"status": "discard", "fallback_required": false, "reason_code": reason}