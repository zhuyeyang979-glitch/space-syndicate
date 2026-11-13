extends VBoxContainer

# Presentation-only experiment. RuntimeOwner already committed every receipt.
# Each lane owns its own face, Tween and callback lease. No authority API is used.
const Identity := preload("res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd")
const CAPACITY := 6
const HISTORY_LIMIT := 16
const FACE_SCALE := 0.72
# Same fixed public-boundary keys as the existing CombatProjectionAdapter,
# plus explicit private containers; inspect only String keys of pure DTO data.
const PRIVATE_KEYS := [
	"card_action_binding", "authority_lineage_fingerprint", "immutable_identity_fingerprint",
	"authoritative_zone", "zone_revision", "lifecycle_evidence_fingerprint",
	"expected_action_lifecycle", "binding_fingerprint", "candidate_fingerprint",
	"prebound_monster_action", "action_fingerprint", "definition_snapshot",
	"bound_state_revision", "military_target_envelope", "envelope_fingerprint",
	"combat_private_facts", "combat_candidates", "monster_mode_candidates",
	"military_mission_candidates", "military_options", "target_binding",
	"public_information_fingerprint", "private_information_fingerprint", "priority_features",
	"expected_world_revision", "expected_region_revision", "target_source_generation", "target_generation",
	"private_direct_binding", "private_owner_id", "private_hand", "private_state", "bound_skill_binding",
]
var _host: Control
var _session: int = 0
var _lease_sequence: int = 0
var _waiting: Array[Dictionary] = []
var _records: Dictionary = {}
var _order: Array[String] = []
var _seen: Dictionary = {}
var _resources: Dictionary = {}
var _slots: Array[Control] = []
var _pump_scheduled: bool = false
var _frontier_emitting: bool = false
var _closing_generation: int = 0
var _window_active: bool = false
var _failure_count: int = 0
var _collision_count: int = 0
var _duplicate_count: int = 0
var _terminal_count: int = 0
var _peak_active: int = 0
var _start_ids: Array[String] = []
var _ack_ids: Array[String] = []
var _stage_history: Dictionary = {}
var _failed_head_id: String = ""
var _resetting: bool = false

func configure(host: Control) -> void:
	_host = host
	for child in $Grid.get_children():
		_slots.append(child as Control)
	visible = false
	set_process(false)

func consume_public_resolution_receipt(receipt: Dictionary) -> Dictionary:
	if not _alive():
		return {"accepted": false, "reason_code": "resolution_surface_not_active"}
	# Only already-sanitized ordinary public receipts may enter this new surface.
	# The old OFF API remains byte-identical and retains its original contract.
	if _contains_private_field(receipt) or bool(receipt.get("private_direct", false)) or bool(receipt.get("private_direct_action", false)):
		return {"accepted": false, "reason_code": "parallel_public_receipt_private_excluded"}
	if not bool(receipt.get("accepted", false)):
		return {"accepted": false, "reason_code": "resolution_receipt_not_accepted"}
	if str(receipt.get("execution_mode", "")).to_lower().contains("private") or str(receipt.get("projection_role", "")).to_lower().contains("private"):
		return {"accepted": false, "reason_code": "parallel_public_receipt_private_domain_excluded"}
	if str(receipt.get("authority_zone", "")).to_lower().begins_with("pending_private"):
		return {"accepted": false, "reason_code": "parallel_public_receipt_private_zone_excluded"}
	var receipt_id := str(receipt.get("presentation_receipt_id", receipt.get(
		"combat_receipt_id", receipt.get("receipt_id", receipt.get("anonymous_action_id", ""))
	))).strip_edges()
	if receipt_id.is_empty():
		return {"accepted": false, "reason_code": "resolution_receipt_identity_missing"}
	var source := receipt.duplicate(true)
	source.erase("presentation_fingerprint")
	var fingerprint := Identity.canonical_sha256(source)
	if _seen.has(receipt_id):
		if str(_seen[receipt_id]) == fingerprint:
			_duplicate_count += 1
			return {"accepted": true, "replayed": true, "reason_code": "resolution_receipt_duplicate_suppressed"}
		_collision_count += 1
		return {"accepted": false, "reason_code": "resolution_receipt_identity_collision"}
	_seen[receipt_id] = fingerprint
	var queued := receipt.duplicate(true)
	queued["presentation_receipt_id"] = receipt_id
	queued["presentation_fingerprint"] = fingerprint
	_waiting.append(queued)
	_window_active = true
	_closing_generation += 1
	visible = true
	_changed()
	set_process(true)
	_schedule_pump()
	return {"accepted": true, "queued": true, "receipt_id": receipt_id}

func _contains_private_field(value: Variant, depth: int = 0) -> bool:
	if depth > 64:
		return true
	if value is Dictionary:
		for key in value:
			if typeof(key) != TYPE_STRING:
				return true
			if key in PRIVATE_KEYS:
				return true
			if _contains_private_field(value[key], depth + 1):
				return true
	elif value is Array:
		for item in value:
			if _contains_private_field(item, depth + 1):
				return true
	elif typeof(value) == TYPE_FLOAT:
		return not is_finite(float(value))
	elif typeof(value) not in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING]:
		return true
	return false

func _serial_only(receipt: Dictionary) -> bool:
	# Public aftermath is still a required event. Exclude private-domain visuals
	# from compact lanes while retaining the old public face/timeline at FIFO head.
	var domain_variant: Variant = receipt.get("action_domain", receipt.get("domain", ""))
	var mode_variant: Variant = receipt.get("execution_mode", "")
	if typeof(domain_variant) != TYPE_STRING or typeof(mode_variant) != TYPE_STRING:
		return true
	var domain: String = domain_variant.to_lower()
	# Only the three actual ordinary public domains have a region-scoped proof.
	# Unknown domains retain the full serial public surface and original camera.
	if domain not in ["facility", "commodity", "monster"]:
		return true
	var mode: String = mode_variant.to_lower()
	return mode.contains("bound_skill") or mode.contains("monster_skill")

func _alive() -> bool:
	return not _resetting and is_instance_valid(_host) and is_inside_tree() and not is_queued_for_deletion() and bool(_host.call("_presentation_tree_active"))

func _current(receipt_id: String, session: int, lease: int) -> bool:
	return _alive() and session == _session and _records.has(receipt_id) and int(_records[receipt_id].get("lease", -1)) == lease

func _schedule_pump() -> void:
	if _pump_scheduled or _waiting.is_empty() or not _failed_head_id.is_empty() or not _alive():
		return
	_pump_scheduled = true
	call_deferred("_pump", _session)

func _process(_delta: float) -> void:
	# No snapshots or tree walks. A blocked head only reads fixed live ledgers.
	if _waiting.is_empty():
		set_process(false)
	elif not _pump_scheduled and _failed_head_id.is_empty() and _records.size() < CAPACITY:
		if _can_acquire(_resource_keys(_waiting[0]), _resource_context(_waiting[0])):
			_schedule_pump()

func _pump(session: int) -> void:
	# Preserve layout settlement before a start, shared by this admitted FIFO wave.
	await get_tree().process_frame
	if not _alive() or session != _session:
		return
	await get_tree().process_frame
	if not _alive() or session != _session:
		return
	_pump_scheduled = false
	while not _waiting.is_empty() and _records.size() < CAPACITY:
		var head: Dictionary = _waiting[0]
		var resources := _resource_keys(head)
		if not _can_acquire(resources, _resource_context(head)):
			break # Never inspect or start a later receipt past this FIFO head.
		if not _alive() or session != _session:
			return
		var slot := _free_slot()
		if slot < 0:
			break
		var started := _start(head, resources, slot)
		# Signals are synchronous and can reset or replace this scene/session.
		# Never pop a new session's head from the old pump continuation.
		if not _alive() or session != _session:
			return
		if not started:
			break # Keep the failed head visible to the final drain gate.
	_changed()

func _resource_keys(receipt: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	if _serial_only(receipt):
		keys.append("serial_public_surface")
	var region := str(receipt.get("target_region_id", receipt.get("region_id", "")))
	if not region.is_empty():
		if _serial_only(receipt) or not bool(_host.call("parallel_public_scoped_resource_guard_configured")):
			keys.append("camera") # Legacy guard/serial surface retains conservative focus.
		else:
			keys.append("region:" + region) # Compact never moves the shared camera.
	var card := str(receipt.get("card_instance_id", ""))
	if not card.is_empty():
		keys.append("card:" + card)
	var slot := str(receipt.get("facility_slot_id", receipt.get("target_slot_id", receipt.get("slot_id", ""))))
	if not slot.is_empty():
		keys.append("slot:" + region + ":" + slot)
	return keys

func _resource_context(receipt: Dictionary) -> Dictionary:
	# A fresh closed primitive context. Never pass a receipt/private DTO to guard.
	var region_variant: Variant = receipt.get("target_region_id", receipt.get("region_id", ""))
	if typeof(region_variant) != TYPE_STRING:
		return {} # Never stringify a structured/opaque target into a context.
	return {
		"schema": "V076ParallelPublicResourceContextV1",
		"serial_public_surface": _serial_only(receipt),
		"target_region_id": region_variant,
	}

func _can_acquire(keys: Array[String], context: Dictionary) -> bool:
	if not bool(_host.call("_parallel_public_external_resources_clear", context)):
		return false
	if keys.has("serial_public_surface") and not _records.is_empty():
		return false
	if _resources.has("serial_public_surface"):
		return false
	# A camera receipt also waits for existing regionless lanes: it must not move
	# the shared map while another live focus could acquire a link unexpectedly.
	if keys.has("camera") and not _records.is_empty():
		return false
	if _resources.has("camera"):
		return false
	for key in keys:
		if _resources.has(key):
			return false
	return true

func _free_slot() -> int:
	for index in range(_slots.size()):
		var used := false
		for record in _records.values():
			if int(record.get("slot", -1)) == index:
				used = true
				break
		if not used:
			return index
	return -1

func _start(receipt: Dictionary, resources: Array[String], slot_index: int) -> bool:
	var session := _session
	var receipt_id := str(receipt["presentation_receipt_id"])
	var entry: Dictionary = _host.call("_resolution_entry_for_receipt", receipt) as Dictionary
	var face: Control = _host.call("_build_resolution_focus_face", entry) as Control
	if not _alive() or session != _session:
		if is_instance_valid(face):
			face.queue_free()
		return false
	if not is_instance_valid(face):
		_failure_count += 1
		_failed_head_id = receipt_id
		return false
	var serial := _serial_only(receipt)
	var target_scale := 1.0 if serial else FACE_SCALE
	var reduced_motion := bool(_host.call("is_public_resolution_reduced_motion"))
	if serial:
		face.size = _host.call("_resolution_focus_size") as Vector2
		face.pivot_offset = face.size * 0.5
		face.position = _host.call("_resolution_focus_position", face.size) as Vector2
		slot_index = -1
	else:
		var slot: Control = _slots[slot_index]
		var dock := slot.get_node("FaceDock") as Control
		face.reparent(dock, false)
		face.size = Vector2(122.0, 164.0)
		face.position = Vector2(maxf(0.0, (dock.size.x - 122.0 * FACE_SCALE) * 0.5), 0.0)
		face.pivot_offset = Vector2.ZERO
	if not _alive() or session != _session:
		face.queue_free()
		return false
	face.scale = Vector2.ONE * target_scale * (1.0 if reduced_motion else 0.82)
	face.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var target_rect := face.get_global_rect()
	var source_rect: Rect2 = _host.call("resolution_sidecar_global_rect") as Rect2
	if not source_rect.has_area() or not target_rect.has_area() or not target_rect.position.is_finite() or not target_rect.size.is_finite():
		face.queue_free()
		_failure_count += 1
		_failed_head_id = receipt_id
		return false
	_lease_sequence += 1
	var lease := _lease_sequence
	if _waiting.is_empty() or str(_waiting[0].get("presentation_receipt_id", "")) != receipt_id:
		face.queue_free()
		return false
	_records[receipt_id] = {
		"receipt": receipt, "entry": entry, "face": face, "slot": slot_index,
		"resources": resources, "lease": lease, "stage": "FOCUSED", "done": false,
		"acknowledged": false, "finish_emitted": false, "terminal_count": 0,
	}
	_order.append(receipt_id)
	for key in resources:
		_resources[key] = receipt_id
	_waiting.pop_front() # Consume only this validated head before synchronous emit.
	_remember(_start_ids, receipt_id)
	_stage_history[receipt_id] = ["QUEUED", "FOCUSED"]
	_prune_history()
	_peak_active = maxi(_peak_active, _records.size())
	_set_label(receipt_id, "FOCUSED")
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_records[receipt_id]["tween"] = tween
	if not reduced_motion:
		tween.tween_property(face, "scale", Vector2.ONE * target_scale, 0.240)
	tween.tween_property(face, "modulate:a", 1.0, 0.240)
	tween.finished.connect(Callable(self, "_advance").bind(receipt_id, session, lease))
	_host.emit_signal("resolution_presentation_started", receipt.duplicate(true), {
		"schema": "V076PublicResolutionPresentationStartV1", "receipt_id": receipt_id,
		"source_rect": source_rect, "target_rect": target_rect,
		"presentation_only": true, "gameplay_mutation_count": 0,
		"rng_draw_delta": 0, "authority_sequence_delta": 0,
		"parallel_public_lanes": true, "parallel_session": session, "parallel_lease": lease,
	})
	if not _current(receipt_id, session, lease):
		return false
	_changed()
	return _current(receipt_id, session, lease)

func _advance(receipt_id: String, session: int, lease: int) -> void:
	if not _current(receipt_id, session, lease):
		return
	var receipt: Dictionary = _records[receipt_id]["receipt"]
	_host.emit_signal("resolution_focus_ready", receipt.duplicate(true), focus_rect(receipt_id))
	if not _current(receipt_id, session, lease):
		return
	_set_stage(receipt_id, "RESOLVING")
	await get_tree().create_timer(0.210).timeout
	if not _current(receipt_id, session, lease):
		return
	_set_stage(receipt_id, "EFFECT_PRESENTED")
	await get_tree().create_timer(0.210).timeout
	if not _current(receipt_id, session, lease):
		return
	var terminal := "FIZZLED" if bool(_host.call("_resolution_receipt_is_fizzle", receipt)) else "RESOLVED"
	_set_stage(receipt_id, terminal)
	_records[receipt_id]["terminal_count"] = 1
	_terminal_count += 1
	_changed()
	await get_tree().create_timer(0.260).timeout
	if not _current(receipt_id, session, lease):
		return
	_records[receipt_id]["done"] = true
	_changed()
	_flush_frontier()

func _set_stage(receipt_id: String, stage: String) -> void:
	_records[receipt_id]["stage"] = stage
	(_stage_history[receipt_id] as Array).append(stage)
	_set_label(receipt_id, stage)
	_changed()

func _set_label(receipt_id: String, stage: String) -> void:
	if int(_records[receipt_id]["slot"]) < 0:
		return
	var slot := _slots[int(_records[receipt_id]["slot"])]
	(slot.get_node("Stage") as Label).text = str(_host.call("public_state_text", stage))
	var button := slot.get_node("Details") as Button
	button.disabled = false
	var callback := Callable(self, "_show_detail").bind(receipt_id, _session, int(_records[receipt_id]["lease"]))
	for connection in button.pressed.get_connections():
		button.pressed.disconnect(connection["callable"])
	button.pressed.connect(callback)

func _show_detail(receipt_id: String, session: int, lease: int) -> void:
	if _current(receipt_id, session, lease):
		_host.call("_on_face_activated", {}, (_records[receipt_id]["entry"] as Dictionary).duplicate(true))

func _flush_frontier() -> void:
	if _frontier_emitting or not _alive():
		return
	var session := _session
	_frontier_emitting = true
	while not _order.is_empty():
		var receipt_id := _order[0]
		var record: Dictionary = _records[receipt_id]
		var lease := int(record["lease"])
		if not bool(record["done"]):
			break
		if not bool(record["finish_emitted"]):
			record["finish_emitted"] = true
			_host.emit_signal("resolution_presentation_finished", receipt_id, {
				"schema": "V076PublicResolutionPresentationFinishV1", "receipt_id": receipt_id,
				"end_rect": focus_rect(receipt_id), "terminal_stage_count": int(record["terminal_count"]),
				"presentation_only": true, "gameplay_mutation_count": 0,
				"rng_draw_delta": 0, "authority_sequence_delta": 0,
				"parallel_public_lanes": true, "parallel_session": session, "parallel_lease": lease,
			})
			if not _current(receipt_id, session, lease):
				if session == _session:
					_frontier_emitting = false
				return
		# The void signal itself proves nothing. Screen must confirm its exact
		# Director finish succeeded through the closed ID/session/lease handshake.
		if not bool(record["acknowledged"]):
			break
		_retire(receipt_id)
	_frontier_emitting = false
	_changed()
	_schedule_pump()
	if _order.is_empty() and _waiting.is_empty():
		_close_after_delay(_session, _closing_generation)

func acknowledge(receipt_id: String, session: int, lease: int) -> bool:
	if not _current(receipt_id, session, lease) or _order.is_empty() or _order[0] != receipt_id:
		return false
	var record: Dictionary = _records[receipt_id]
	if not bool(record["done"]) or not bool(record["finish_emitted"]) or bool(record["acknowledged"]):
		return false
	record["acknowledged"] = true
	_remember(_ack_ids, receipt_id)
	if not _frontier_emitting:
		_flush_frontier()
	return true

func _retire(receipt_id: String) -> void:
	var record: Dictionary = _records[receipt_id]
	for key in record["resources"]:
		if str(_resources.get(key, "")) == receipt_id:
			_resources.erase(key)
	var face := record["face"] as Control
	if is_instance_valid(face):
		face.queue_free()
	if int(record["slot"]) >= 0:
		var slot := _slots[int(record["slot"])]
		(slot.get_node("Stage") as Label).text = "—"
		(slot.get_node("Details") as Button).disabled = true
	_records.erase(receipt_id)
	_order.pop_front()

func close_drained_window() -> bool:
	if not _alive() or not _window_active or _frontier_emitting \
		or not _order.is_empty() or not _records.is_empty() or not _waiting.is_empty():
		return false
	_closing_generation += 1
	_window_active = false
	visible = false
	_changed()
	return true


func _close_after_delay(session: int, closing: int) -> void:
	await get_tree().create_timer(1.05).timeout
	if session == _session and closing == _closing_generation and close_drained_window():
		_host.call("_parallel_public_lanes_close_window")

func focus_rect(receipt_id: String) -> Rect2:
	if not _records.has(receipt_id):
		return Rect2()
	var face := _records[receipt_id]["face"] as Control
	return face.get_global_rect() if is_instance_valid(face) else Rect2()

func is_compact_receipt(receipt_id: String) -> bool:
	if not _records.has(receipt_id):
		return false
	var record: Dictionary = _records[receipt_id]
	if int(record.get("slot", -1)) < 0:
		return false
	# The admitted resource lease is the proof. A later fresh qualification must
	# not change this in-flight receipt's camera behavior before real retirement.
	var resources: Array = record.get("resources", [])
	for key in resources:
		if typeof(key) == TYPE_STRING and key.begins_with("region:"):
			return true
	return false

func has_consumed_receipts() -> bool:
	return not _seen.is_empty()

func snapshot() -> Dictionary:
	var completed := 0
	for record in _records.values():
		if bool(record["done"]):
			completed += 1
	var front := _order[0] if not _order.is_empty() else ""
	return {
		"enabled": true, "capacity": CAPACITY, "session": _session,
		"active_count": _records.size(), "waiting_count": _waiting.size(),
		"completed_waiting_count": completed, "peak_active": _peak_active,
		"prestart_failure_count": _failure_count, "collision_count": _collision_count,
		"duplicate_suppression_count": _duplicate_count, "terminal_count": _terminal_count,
		"window_active": _window_active, "front_receipt_id": front,
		"front_stage": str(_records[front]["stage"]) if not front.is_empty() else "IDLE",
		"front_receipt": (_records[front]["receipt"] as Dictionary).duplicate(true) if not front.is_empty() else {},
		"start_ids": _start_ids.duplicate(), "ack_ids": _ack_ids.duplicate(),
		"stage_history_by_id": _stage_history.duplicate(true), "camera_lease_owner": str(_resources.get("camera", "")),
	}

func reset(reason: String) -> void:
	if _resetting:
		return
	_resetting = true
	_session += 1 # Invalidate all pending timers before emitting cancellation.
	_closing_generation += 1
	_pump_scheduled = false
	_frontier_emitting = false
	for receipt_id in _order.duplicate():
		var record: Dictionary = _records[receipt_id]
		var tween := record.get("tween") as Tween
		if tween != null and tween.is_valid():
			tween.kill()
		if is_instance_valid(_host) and not bool(record["finish_emitted"]):
			record["finish_emitted"] = true
			_host.emit_signal("resolution_presentation_finished", receipt_id, {
				"schema": "V076PublicResolutionPresentationFinishV1", "receipt_id": receipt_id,
				"end_rect": focus_rect(receipt_id), "terminal_status": "CANCELLED_%s" % reason.to_upper(),
				"presentation_only": true, "gameplay_mutation_count": 0,
				"rng_draw_delta": 0, "authority_sequence_delta": 0,
			})
		var face := record["face"] as Control
		if is_instance_valid(face):
			face.queue_free()
	_waiting.clear()
	_records.clear()
	_order.clear()
	_seen.clear()
	_resources.clear()
	_start_ids.clear()
	_ack_ids.clear()
	_stage_history.clear()
	_failed_head_id = ""
	_failure_count = 0
	_collision_count = 0
	_duplicate_count = 0
	_terminal_count = 0
	_peak_active = 0
	_window_active = false
	visible = false
	set_process(false)
	for slot in _slots:
		(slot.get_node("Stage") as Label).text = "—"
		(slot.get_node("Details") as Button).disabled = true
	_resetting = false
	_changed()

func _remember(ids: Array[String], receipt_id: String) -> void:
	ids.append(receipt_id)
	while ids.size() > HISTORY_LIMIT:
		ids.pop_front()

func _prune_history() -> void:
	for key in _stage_history.keys():
		if not _start_ids.has(str(key)) and not _records.has(key):
			_stage_history.erase(key)

func _changed() -> void:
	if is_instance_valid(_host):
		_host.call("_parallel_public_lanes_state_changed")
