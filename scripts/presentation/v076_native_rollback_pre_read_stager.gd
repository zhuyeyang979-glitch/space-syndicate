extends RefCounted
class_name V076NativeRollbackPreReadStager

# E-only candidate. Root fills the two normalized source hashes, then recomputes
# SELF_NORMALIZED_SHA and pins the resulting complete helper hash in Owner/Port.
const HELPER_PATH := "res://scripts/presentation/v076_native_rollback_pre_read_stager.gd"
const OWNER_PATH := "res://scripts/v075_runtime/v075_runtime_owner.gd"
const PORT_PATH := "res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd"
const _EXPECTED_OWNER_NORMALIZED_SHA := "1286A04CED5F55970BAE41E7997AFAE09213E73ABA47D1F615E112637B79B9CE"
const _EXPECTED_PORT_NORMALIZED_SHA := "1BEEB9BFBD1DEB6C0F12C2D4C57BD76A7E730E2E6784C043A97061A18F86D001"
const _SELF_NORMALIZED_SHA := "AD04971FEB9F94B39C29BCDEF23E95691863C33C9A2B62DEC7A729216483BBC4"
const Asset := preload("res://scripts/v07_semantic/v07_asset_batch_core.gd")
const CombatAI := preload("res://scripts/v075/ai/v075_combat_ai_adapter.gd")
const WarehouseCatalog := preload("res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const Native := preload("res://scripts/v073_runtime/v073_sample_runtime_owner.gd")
const Dbg := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Track := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const SharedTrack := preload("res://scripts/v074/track/v074_shared_sushi_track_core.gd")

# This binding has no checkpoint/state/source DTO. A replaced binding invalidates
# the existing closed cursor. Rebuilding still reads the actual current Owner.
static var _constructed_allowed_count: int = 0
static var _completed_delegate_capture_count: int = 0
static var _consumed_provider_count: int = 0
static var _fallback_count: int = 0
static var _decision_fault_count: int = 0
static var _binding_source_guard: Callable = Callable():
	set(_untrusted_value):
		_binding_source_guard = _make_source_guard()
var _owner_weak: WeakRef
var _cursor: Callable:
	set(_untrusted_value):
		if _cursor.is_valid():
			# Preserve the original frozen decision anchor under reflection. Only
			# a still-fresh pending cursor may be rebuilt by the native factory.
			_cursor.call("reflection_reset", null, [], {})
			if _cursor.call("status", null, [], {}) not in ["pending", "ready"]:
				return
		_cursor = _make_cursor(_owner_weak)

func _init(owner: Node = null) -> void:
	_owner_weak = weakref(owner) if is_instance_valid(owner) else null
	_cursor = Callable()

static func native_pre_read_diagnostics() -> Dictionary:
	# Primitive diagnostic counters only. Never part of a trusted input/verdict.
	return {"constructed_allowed_count": _constructed_allowed_count, "completed_delegate_capture_count": _completed_delegate_capture_count,
		"consumed_provider_count": _consumed_provider_count, "fallback_count": _fallback_count, "decision_fault_count": _decision_fault_count}

func advance_one() -> String:
	if not _cursor.is_valid():
		_cursor = Callable()
	var result: Variant = _cursor.call("advance", null, [], {})
	return result if result is String else "fallback"

func status() -> String:
	if not _cursor.is_valid():
		return "fallback"
	var result: Variant = _cursor.call("status", null, [], {})
	return result if result is String else "fallback"

static func native_owner_binding_allowed(owner: Node) -> bool:
	if not Thread.is_main_thread() or not is_instance_valid(owner) or owner.get_script() != load(OWNER_PATH) \
			or not bool(owner.get("_v076_ai_pending_lane_active")) or owner.get("_phase") != "submission" \
			or not owner.has_method("_v076_ai_acquisition_backup_plan"):
		return false
	if not _binding_source_guard.is_valid():
		_binding_source_guard = Callable()
	if not bool(_binding_source_guard.call()) or Native.ASSET_BATCH_CORE != Asset or _current_policy_bytes().is_empty():
		return false
	var pending: Variant = owner.get("_v076_ai_pending_state")
	if not (pending is Dictionary) or not ((pending as Dictionary).get("actor_id") is String):
		return false
	var kernel: Node = owner.get("_v076_time_kernel") as Node
	var projection_port: Node = owner.get("_v076_projection_port") as Node
	var players: Variant = owner.get("_player_ids")
	var combat: Node = owner.get("_combat_owner") as Node
	var ai_adapter: RefCounted = owner.get("_combat_ai_adapter") as RefCounted
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var port: RefCounted = owner.get("_track_port") as RefCounted
	var routers: Variant = owner.get("_acquisition_routers")
	if not is_instance_valid(kernel) or not is_instance_valid(projection_port) or owner.get_parent() == null \
			or not is_instance_valid(combat) or combat.get_script() != Combat or ai_adapter == null or ai_adapter.get_script() != CombatAI or not (players is Array) or (players as Array).size() != 8 \
			or not (players as Array).has((pending as Dictionary).get("actor_id")) or track == null or track.get_script() not in [Track, SharedTrack] \
			or port == null or port.get_script() != load(PORT_PATH) or port.get("_track_authority") != track \
			or not (routers is Dictionary) or (routers as Dictionary).size() != 3:
		return false
	var participants: Variant = port.get("_participants")
	if not (participants is Dictionary) or (participants as Dictionary).size() != 3:
		return false
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: RefCounted = (routers as Dictionary).get(role) as RefCounted
		if router == null or router.get_script() != Native.AcquisitionParticipantRouter or router.get("_role") != role \
				or (participants as Dictionary).get(role) != router:
			return false
		var roster: Variant = router.get("_participants_by_actor")
		if not (roster is Dictionary) or (roster as Dictionary).keys() != players:
			return false
		for actor: Variant in (roster as Dictionary).keys():
			if not (actor is String) or not _delegate_is_native((roster as Dictionary).get(actor) as RefCounted, role, track):
				return false
	return true

func consume_for_native_port(port: RefCounted, requirements: Array, intent: Dictionary) -> Dictionary:
	if not _cursor.is_valid():
		return {}
	var result: Variant = _cursor.call("consume", port, requirements, intent)
	return result as Dictionary if result is Dictionary else {}

static func _v076_native_backup_eligible(owner: Node, actor: String, source: String) -> bool:
	if not native_owner_binding_allowed(owner):
		return false
	var plan: Variant = owner.call("_v076_ai_acquisition_backup_plan")
	return plan is Dictionary and _plan_valid(owner, plan as Dictionary) \
		and plan.get("actor_id") == actor and plan.get("source_instance_id") == source

func _make_cursor(binding: WeakRef) -> Callable:
	var owner: Node = binding.get_ref() as Node if binding != null else null
	var source_guard: Callable = _make_source_guard()
	var eligible: bool = Thread.is_main_thread() and is_instance_valid(owner) and bool(source_guard.call()) and owner.get("_v076_native_acquisition_cursor") in [null, self]
	var plan: Dictionary = {}
	if eligible and owner.has_method("_v076_ai_acquisition_backup_plan"):
		var value: Variant = owner.call("_v076_ai_acquisition_backup_plan")
		if value is Dictionary:
			plan = (value as Dictionary).duplicate(true)
	eligible = eligible and _plan_valid(owner, plan)
	# Nonce is a rotating one-use transport token, not the logical AI plan.
	var kernel_binding: WeakRef = weakref(owner.get("_v076_time_kernel")) if eligible else null
	var kernel: Node = kernel_binding.get_ref() as Node if kernel_binding != null else null
	var consumer: Callable = kernel.get("_required_tick_consumer") if is_instance_valid(kernel) else Callable()
	eligible = eligible and _authorized_kernel_nonce(owner, plan, kernel_binding, consumer, true) == int(plan.get("pending_nonce", -1))
	var plan_bytes: PackedByteArray = _logical_plan_bytes(plan) if eligible else PackedByteArray()
	var metadata: PackedByteArray = _metadata_bytes(owner, plan) if eligible else PackedByteArray()
	var policy: PackedByteArray = _current_policy_bytes() if eligible else PackedByteArray()
	var track_bytes: PackedByteArray = _track_input_bytes(owner) if eligible else PackedByteArray()
	var decision_bytes: PackedByteArray = _decision_input_bytes(owner) if eligible else PackedByteArray()
	var post_prefix_bytes: PackedByteArray = _decision_input_bytes(owner, str(plan.get("actor_id", ""))) if eligible else PackedByteArray()
	eligible = eligible and not plan_bytes.is_empty() and not metadata.is_empty() and not policy.is_empty() and not track_bytes.is_empty() and not decision_bytes.is_empty() and not post_prefix_bytes.is_empty()
	if eligible:
		_constructed_allowed_count += 1
	else:
		_fallback_count += 1
	var tasks: Array[Dictionary] = []
	var routers: Dictionary = {}
	if eligible:
		var actual_routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
		for role: String in plan.get("required_roles", []) as Array:
			var router: RefCounted = actual_routers.get(role) as RefCounted
			var roster: Dictionary = router.get("_participants_by_actor") as Dictionary
			routers[role] = {"participant": router, "delegates": {}}
			for actor: String in roster.keys():
				tasks.append({"role": role, "actor": actor, "participant": roster.get(actor)})
	# Mutable values below are private closure cells. No checkpoint, bytes, plan,
	# task roster or validation verdict is held in a reflected Object property.
	var cursor: Array[int] = [0]
	var disabled: Array[bool] = [not eligible]
	var used: Array[bool] = [false]
	var faulted: Array[bool] = [false]
	var last_nonce: Array[int] = [int(plan.get("pending_nonce", -1))]
	var delegate_inputs: Array[PackedByteArray] = []
	var checkpoints: Dictionary = {}
	return func(operation: String, port: RefCounted, requirements: Array, intent: Dictionary) -> Variant:
		# status reports already recorded progress only. In particular it never
		# compares the pre-prefix state after the legal two-counter prefix.
		if operation == "status":
			return "fault" if faulted[0] else "fallback" if disabled[0] else "consumed" if used[0] else "ready" if cursor[0] == tasks.size() else "pending"
		if faulted[0]:
			return "fault" if operation == "advance" else {}
		if disabled[0] or used[0]:
			return "fallback" if operation == "advance" else {}
		var current_owner: Node = binding.get_ref() as Node if binding != null else null
		if not Thread.is_main_thread():
			disabled[0] = true
			_fallback_count += 1
			checkpoints.clear()
			return "fallback" if operation == "advance" else {}
		if not is_instance_valid(current_owner) or _owner_weak != binding or current_owner.get_script() != load(OWNER_PATH) or current_owner.get("_v076_native_acquisition_cursor") != self:
			faulted[0] = true
			_decision_fault_count += 1
			checkpoints.clear()
			routers.clear()
			delegate_inputs.clear()
			return "fault" if operation == "advance" else {}
		var expected_decision: PackedByteArray = post_prefix_bytes if operation == "consume" else decision_bytes
		var native_owner_current: bool = Thread.is_main_thread() and is_instance_valid(current_owner) and _owner_weak == binding and current_owner.get_script() == load(OWNER_PATH)
		var source_current: bool = native_owner_current and bool(source_guard.call())
		# Multiple leaves may share one authorized resume; a repend rotates once.
		# Consumption stays inside the last authorized leaf's atomic suffix.
		var current_nonce: int = _authorized_kernel_nonce(current_owner, plan, kernel_binding, consumer, operation == "reflection_reset") if native_owner_current else -1
		var nonce_current: bool = current_nonce >= 0 and (current_nonce == last_nonce[0] or (operation in ["advance", "reflection_reset"] and current_nonce == last_nonce[0] + 1))
		var logical_context_current: bool = native_owner_current and nonce_current and _current_plan_bytes(current_owner) == plan_bytes
		# No whole Owner/Combat/Track/policy scan on an ordinary advance. Native
		# backup calls are read-only; each leaf keeps its complete before/after
		# input witness. The single final consumer checks the complete closure.
		var complete_inputs_current: bool = true
		if native_owner_current and operation in ["consume", "reflection_reset"]:
			complete_inputs_current = _decision_input_bytes(current_owner) == expected_decision and _current_policy_bytes() == policy
			if operation == "reflection_reset":
				complete_inputs_current = complete_inputs_current and _track_input_bytes(current_owner) == track_bytes
		if native_owner_current and (not source_current or not logical_context_current or not complete_inputs_current):
			faulted[0] = true
			_decision_fault_count += 1
			checkpoints.clear()
			routers.clear()
			delegate_inputs.clear()
			return "fault" if operation == "advance" else {}
		var current_plan: Dictionary = plan.duplicate(false)
		current_plan["pending_nonce"] = current_nonce
		var fresh: bool = native_owner_current and source_current and logical_context_current \
			and current_owner.get("_v076_native_acquisition_cursor") == self and _metadata_bytes(current_owner, current_plan) == metadata
		if not fresh:
			disabled[0] = true
			_fallback_count += 1
			checkpoints.clear()
			routers.clear()
			delegate_inputs.clear()
			return "fallback" if operation == "advance" else {}
		last_nonce[0] = current_nonce
		if operation == "advance":
			if cursor[0] >= tasks.size():
				return "ready"
			var task: Dictionary = tasks[cursor[0]]
			var participant: RefCounted = task.get("participant") as RefCounted
			var role: String = task.get("role")
			var before: PackedByteArray = _delegate_input_bytes(participant, role)
			if before.is_empty():
				disabled[0] = true
				_fallback_count += 1
				return "fallback"
			# Exactly the original delegate call; it performs its original DBG
			# readiness/state checks and its original full seals and deep copies.
			var value: Variant = participant.call("capture_checkpoint_v1")
			if not (value is Dictionary) or _delegate_input_bytes(participant, role) != before:
				disabled[0] = true
				_fallback_count += 1
				return "fallback"
			# A temporarily rejected readiness policy must never leave an empty
			# DBG core in a reused backup after policy restoration. Nonempty
			# Native checkpoints depend on current state and fixed scalar headers;
			# mutable policy only decides whether capture succeeds.
			if (value as Dictionary).is_empty() or (role == "personal_discard" and (not ((value as Dictionary).get("core_checkpoint") is Dictionary) or ((value as Dictionary).get("core_checkpoint") as Dictionary).is_empty())):
				disabled[0] = true
				_fallback_count += 1
				return "fallback"
			var row: Dictionary = routers.get(role) as Dictionary
			(row.get("delegates") as Dictionary)[task.get("actor")] = (value as Dictionary).duplicate(true)
			delegate_inputs.append(before)
			_completed_delegate_capture_count += 1
			cursor[0] += 1
			var role_complete: bool = cursor[0] == tasks.size() or tasks[cursor[0]].get("role") != role
			if role_complete:
				var router: RefCounted = row.get("participant") as RefCounted
				var backup: Dictionary = {
					"delegates": row.get("delegates"),
					"reservation_bindings": (router.get("_reservation_bindings") as Dictionary).duplicate(true),
					"reservation_sequence": int(router.get("_reservation_sequence")),
				}
				# Port keeps its original whole-checkpoint pure gate and deep copy.
				# This stage preserves Router's complete capture shape only.
				checkpoints[str(router.get_instance_id())] = {"participant": router, "checkpoint": backup}
			return "ready" if cursor[0] == tasks.size() else "pending"
		if operation != "consume":
			return {}
		# Attempted consumption burns the provider, including wrong Port/intent,
		# early consumption and stale input. Caller always has the old fallback.
		used[0] = true
		if cursor[0] != tasks.size() or _track_input_bytes(current_owner) != track_bytes \
				or not _consume_context_matches(current_owner, port, requirements, intent, plan):
			checkpoints.clear()
			_fallback_count += 1
			return {}
		for index: int in range(tasks.size()):
			var task: Dictionary = tasks[index]
			if _delegate_input_bytes(task.get("participant") as RefCounted, task.get("role")) != delegate_inputs[index]:
				checkpoints.clear()
				_fallback_count += 1
				return {}
		_consumed_provider_count += 1
		var result: Dictionary = {"accepted": true, "reason_code": "participant_checkpoints_captured", "checkpoints": checkpoints.duplicate(false)}
		checkpoints.clear()
		routers.clear()
		delegate_inputs.clear()
		return result

static func _plan_valid(owner: Node, plan: Dictionary) -> bool:
	if not is_instance_valid(owner) or owner.get_script() != load(OWNER_PATH) \
			or not bool(owner.get("_v076_ai_pending_lane_active")) or owner.get("_phase") != "submission" \
			or plan.size() != 10 or not _eligible_data(plan):
		return false
	for key: String in ["actor_id", "source_instance_id", "source_kind", "source_track_revision", "pending_tick", "pending_nonce", "required_roles", "match_id", "batch", "clock"]:
		if not plan.has(key):
			return false
	if not (plan.get("actor_id") is String) or str(plan.get("actor_id")).is_empty() \
			or not (plan.get("source_instance_id") is String) or str(plan.get("source_instance_id")).is_empty() \
			or plan.get("match_id") != owner.get("_match_id") or plan.get("batch") != owner.get("_batch_number") \
			or plan.get("clock") != owner.get("_clock_msec") or plan.get("pending_tick") != owner.get("_v076_last_committed_tick"):
		return false
	var kernel: Node = owner.get("_v076_time_kernel") as Node
	var projection_port: Node = owner.get("_v076_projection_port") as Node
	if not is_instance_valid(kernel) or not is_instance_valid(projection_port) or owner.get_parent() == null \
			or plan.get("pending_nonce") != kernel.get("_tick_consumer_pending_nonce"):
		return false
	var players: Variant = owner.get("_player_ids")
	if not (players is Array) or (players as Array).size() != 8 or not (players as Array).has(plan.get("actor_id")):
		return false
	var roles: Variant = plan.get("required_roles")
	return roles is Array and ((plan.get("source_kind") == "normal_card" and roles == ["cash", "personal_discard"]) \
		or (plan.get("source_kind") == "commodity_card" and roles == ["commodity_slot"]))

static func _current_plan_bytes(owner: Node) -> PackedByteArray:
	if not is_instance_valid(owner) or not owner.has_method("_v076_ai_acquisition_backup_plan"):
		return PackedByteArray()
	var value: Variant = owner.call("_v076_ai_acquisition_backup_plan")
	return _logical_plan_bytes(value as Dictionary) if value is Dictionary and _plan_valid(owner, value as Dictionary) else PackedByteArray()

static func _logical_plan_bytes(plan: Dictionary) -> PackedByteArray:
	var logical_plan: Dictionary = plan.duplicate(false)
	logical_plan.erase("pending_nonce")
	return _packed(logical_plan)

static func _authorized_kernel_nonce(owner: Node, plan: Dictionary, binding: WeakRef, consumer: Callable, allow_pending: bool) -> int:
	var kernel: Node = binding.get_ref() as Node if binding != null else null
	if not Thread.is_main_thread() or not is_instance_valid(owner) or not is_instance_valid(kernel) \
			or owner.get("_v076_time_kernel") != kernel or not consumer.is_valid() \
			or consumer != Callable(owner.get_parent(), "_on_v076_tick_committed") or kernel.get("_required_tick_consumer") != consumer \
			or kernel.get("_current_tick") != plan.get("pending_tick") or not bool(kernel.get("_tick_consumer_ack_required")) \
			or bool(kernel.get("_tick_consumer_acknowledged")) or kernel.get("_world_consumer_failure") != "":
		return -1
	var pending: Variant = owner.get("_v076_ai_pending_state")
	if not (pending is Dictionary) or (pending as Dictionary).get("actor_id") != plan.get("actor_id") \
			or (pending as Dictionary).get("tick") != plan.get("pending_tick") \
			or (pending as Dictionary).get("match_id") != plan.get("match_id") \
			or (pending as Dictionary).get("batch") != plan.get("batch") or (pending as Dictionary).get("clock") != plan.get("clock"):
		return -1
	var active: bool = bool(kernel.get("_tick_consumer_active")) and bool(kernel.get("_tick_consumer_pending_mode")) \
		and bool(kernel.get("_advancing")) and not bool(kernel.get("_tick_consumer_pending"))
	var paused: bool = allow_pending and bool(kernel.get("_tick_consumer_pending")) \
		and not bool(kernel.get("_tick_consumer_active")) and not bool(kernel.get("_advancing"))
	if not active and not paused:
		return -1
	var connections: Array[Dictionary] = kernel.get_signal_connection_list("tick_committed")
	if connections.size() != 1 or connections[0].get("callable") != consumer or int(connections[0].get("flags", -1)) != 0:
		return -1
	var nonce: Variant = kernel.get("_tick_consumer_pending_nonce")
	return int(nonce) if nonce is int and int(nonce) >= 0 else -1

static func _metadata_bytes(owner: Node, plan: Dictionary) -> PackedByteArray:
	if not _plan_valid(owner, plan):
		return PackedByteArray()
	var port: RefCounted = owner.get("_track_port") as RefCounted
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var all_routers: Variant = owner.get("_acquisition_routers")
	if port == null or port.get_script() != load(PORT_PATH) or track == null \
			or track.get_script() not in [Track, SharedTrack] or not (all_routers is Dictionary):
		return PackedByteArray()
	var routers: Dictionary = all_routers as Dictionary
	var participants: Variant = port.get("_participants")
	var players: Array = owner.get("_player_ids") as Array
	if not (participants is Dictionary) or routers.size() != 3 or (participants as Dictionary).size() != 3 \
			or port.get("_track_authority") != track:
		return PackedByteArray()
	var rows: Array[Dictionary] = []
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: RefCounted = routers.get(role) as RefCounted
		if router == null or router.get_script() != Native.AcquisitionParticipantRouter \
				or (participants as Dictionary).get(role) != router or router.get("_role") != role:
			return PackedByteArray()
		var roster: Variant = router.get("_participants_by_actor")
		if not (roster is Dictionary) or (roster as Dictionary).keys() != players:
			return PackedByteArray()
		var bindings: Array[Dictionary] = []
		for actor: Variant in (roster as Dictionary).keys():
			if not (actor is String):
				return PackedByteArray()
			var delegate: RefCounted = (roster as Dictionary).get(actor) as RefCounted
			if not _delegate_is_native(delegate, role, track):
				return PackedByteArray()
			bindings.append({"actor": actor, "instance_id": delegate.get_instance_id(), "authority_id": delegate.get("_authority_id") if role != "commodity_slot" else Dbg.RNG_AUTHORITY_OWNER_ID,
				"dbg_id": (delegate.get("_dbg") as RefCounted).get_instance_id() if role == "personal_discard" else delegate.get_instance_id() if role == "commodity_slot" else 0})
		rows.append({"role": role, "router_id": router.get_instance_id(), "authority_id": router.get("_authority_id"), "delegated_authority_id": router.get("_delegated_authority_id"), "bindings": bindings,
			"reservation_bindings": router.get("_reservation_bindings"), "reservation_sequence": router.get("_reservation_sequence")})
	return _packed({"owner_id": owner.get_instance_id(), "parent_id": owner.get_parent().get_instance_id(), "port_id": port.get_instance_id(), "track_id": track.get_instance_id(),
		"kernel_id": (owner.get("_v076_time_kernel") as Node).get_instance_id(), "projection_port_id": (owner.get("_v076_projection_port") as Node).get_instance_id(),
		"players": players, "routers": rows, "port_bindings": port.get("_participant_bindings"), "port_track_id": port.get("_track_instance_id"), "port_configured": port.get("_configured")})

static func _delegate_is_native(delegate: RefCounted, role: String, track: RefCounted) -> bool:
	if delegate == null:
		return false
	if role == "cash":
		return delegate.get_script() == Native.CashParticipant
	if role == "personal_discard":
		var dbg: RefCounted = delegate.get("_dbg") as RefCounted
		return delegate.get_script() == Native.PersonalDiscardParticipant and dbg != null and dbg.get_script() == Dbg and dbg.get("_track_receipt_authority") == track
	return role == "commodity_slot" and delegate.get_script() == Dbg and delegate.get("_track_receipt_authority") == track

static func _delegate_input_bytes(delegate: RefCounted, role: String) -> PackedByteArray:
	if delegate == null:
		return PackedByteArray()
	var data: Dictionary = {}
	if role == "cash":
		if delegate.get_script() != Native.CashParticipant:
			return PackedByteArray()
		for field: String in ["_authority_id", "_credits", "_reservations", "_commits", "_cursor"]:
			data[field] = delegate.get(field)
	elif role == "personal_discard":
		if delegate.get_script() != Native.PersonalDiscardParticipant:
			return PackedByteArray()
		for field: String in ["_actor_id", "_authority_id", "_reservations", "_commits", "_cursor"]:
			data[field] = delegate.get(field)
		var dbg: RefCounted = delegate.get("_dbg") as RefCounted
		var dbg_bytes: PackedByteArray = _dbg_input_bytes(dbg)
		if dbg_bytes.is_empty():
			return PackedByteArray()
		data["dbg_id"] = dbg.get_instance_id()
		data["dbg_bytes_hex"] = dbg_bytes.hex_encode()
	elif role == "commodity_slot":
		return _dbg_input_bytes(delegate)
	else:
		return PackedByteArray()
	return _packed(data)

static func _dbg_input_bytes(dbg: RefCounted) -> PackedByteArray:
	if dbg == null or dbg.get_script() != Dbg:
		return PackedByteArray()
	var data: Dictionary = {}
	for field: String in ["_state", "_commodity_slot_reservations", "_commodity_slot_commit_receipts", "_commodity_install_session_id", "_commodity_install_issued_checkpoints", "_commodity_install_compound_scope", "_commodity_install_retired_compound_ids", "_commodity_install_restoring_scoped_checkpoint", "_maintenance_match_id"]:
		data[field] = dbg.get(field)
	var authority: RefCounted = dbg.get("_track_receipt_authority") as RefCounted
	if authority == null or authority.get_script() not in [Track, SharedTrack]:
		return PackedByteArray()
	data["track_id"] = authority.get_instance_id()
	var clock: Variant = dbg.get("_maintenance_clock")
	if clock == null:
		data["clock_id"] = 0
	elif clock is WeakRef:
		var actual_clock: Object = (clock as WeakRef).get_ref()
		data["clock_id"] = actual_clock.get_instance_id() if is_instance_valid(actual_clock) else 0
	else:
		return PackedByteArray()
	return _packed(data)

static func _track_input_bytes(owner: Node) -> PackedByteArray:
	var track: RefCounted = owner.get("_track_core") as RefCounted if is_instance_valid(owner) else null
	var port: RefCounted = owner.get("_track_port") as RefCounted if is_instance_valid(owner) else null
	if track == null or port == null or track.get_script() not in [Track, SharedTrack]:
		return PackedByteArray()
	# Port's mutable request/receipt journals retain every original fresh check
	# before the capture point; they are not Router capture inputs. Historical
	# transactions contain Object rows, so no raw Object serialization is trusted.
	return _packed({"track_state": track.get("_state"), "active_transactions": track.get("_active_acquisition_transactions")})

static func _consume_context_matches(owner: Node, port: RefCounted, requirements: Array, intent: Dictionary, plan: Dictionary) -> bool:
	if port == null or port != owner.get("_track_port") or port.get_script() != load(PORT_PATH) \
			or port.get("_track_authority") != owner.get("_track_core") or not Track.is_pure_data(intent) \
			or intent.get("actor_id") != plan.get("actor_id") or not (intent.get("source_identity") is Dictionary):
		return false
	var source: Dictionary = intent.get("source_identity") as Dictionary
	if source.get("source_instance_id") != plan.get("source_instance_id") or source.get("source_kind") != plan.get("source_kind") \
			or source.get("segment_owner_id") != plan.get("actor_id") or source.get("source_track_revision") != plan.get("source_track_revision"):
		return false
	var actor: String = plan.get("actor_id")
	var expected_request := "request.track.%s.%d.%s" % [actor, int(plan.get("batch")), str(plan.get("source_instance_id")).sha256_text().left(12)]
	var track: RefCounted = owner.get("_track_core") as RefCounted
	var state: Dictionary = track.get("_state") as Dictionary
	var revision := int((state.get("projection_revisions", {}) as Dictionary).get(actor, 0))
	if intent.get("request_id") != expected_request or intent.get("intent_id") != expected_request \
			or intent.get("source_revision") != revision or intent.get("expected_core_revision") != revision:
		return false
	var expected_action := Track.ACTION_PURCHASE_VISIBLE_NORMAL_CARD if plan.get("source_kind") == "normal_card" else Track.ACTION_CLAIM_VISIBLE_COMMODITY
	if intent.get("action_id") != expected_action or requirements.size() != (plan.get("required_roles") as Array).size():
		return false
	var routers: Dictionary = owner.get("_acquisition_routers") as Dictionary
	for index: int in range(requirements.size()):
		if not (requirements[index] is Dictionary):
			return false
		var role: String = (plan.get("required_roles") as Array)[index]
		var requirement: Dictionary = requirements[index] as Dictionary
		var router: RefCounted = routers.get(role) as RefCounted
		if requirement.size() != 3 or requirement.get("participant_role") != role \
				or requirement.get("authority_id") != router.call("acquisition_authority_id_v1") \
				or requirement.get("reservation_kind") != ("cash" if role == "cash" else "destination_capacity"):
			return false
	# Original Track prepare already fully checked source and authorization, and
	# remains before this consumer. No original ready/live/intent check is skipped.
	return true

static func _decision_input_bytes(owner: Node, prefix_actor: String = "") -> PackedByteArray:
	if not is_instance_valid(owner) or owner.get_script() != load(OWNER_PATH):
		return PackedByteArray()
	var combat: Node = owner.get("_combat_owner") as Node
	var ai_adapter: RefCounted = owner.get("_combat_ai_adapter") as RefCounted
	var track: RefCounted = owner.get("_track_core") as RefCounted
	if not is_instance_valid(combat) or combat.get_script() != Combat or ai_adapter == null or ai_adapter.get_script() != CombatAI or track == null or track.get_script() not in [Track, SharedTrack]:
		return PackedByteArray()
	var data: Dictionary = {}
	for field: String in [
		"_asset_state",
		"_facility_state",
		"_facility_slots",
		"_facility_damage_bridge_state",
		"_phase",
		"_match_id",
		"_batch_number",
		"_clock_msec",
		"_player_ids",
		"_local_player_id",
		"_v076_commodity_policy",
		"_v076_native_acquisition_plan",
		"_v075_acquisition_opportunities",
		"_v075_acquisition_facility_count",
		"_v075_acquisition_monster_count",
		"_v075_acquisition_military_count",
		"_v075_acquisition_deferred_count",
		"_v075_acquisition_last_domain",
		"_v075_acquisition_facility_since_combat",
		"_v075_acquisition_last_combat_opportunity",
		"_v075_acquisition_hook_count",
		"_v075_acquisition_rejection_count",
		"_v075_acquisition_no_mutation_violation_count"
	]:
		data[field] = owner.get(field)
	# The only allowed final-prefix differences are the original hook increment
	# and this actor's original old-opportunity + 1. Derive both here from the
	# actual pre-prefix state, never from a caller-supplied mutable token.
	if not prefix_actor.is_empty():
		data["_v075_acquisition_hook_count"] = int(data.get("_v075_acquisition_hook_count", 0)) + 1
		var opportunities: Variant = data.get("_v075_acquisition_opportunities")
		if not (opportunities is Dictionary):
			return PackedByteArray()
		var expected_opportunities: Dictionary = (opportunities as Dictionary).duplicate(true)
		expected_opportunities[prefix_actor] = int(expected_opportunities.get(prefix_actor, 0)) + 1
		data["_v075_acquisition_opportunities"] = expected_opportunities
	var plan_value: Variant = owner.get("_v076_native_acquisition_plan")
	if not (plan_value is Dictionary):
		return PackedByteArray()
	var current_actor: String = str((plan_value as Dictionary).get("actor_id", ""))
	var cash_bindings: Variant = owner.get("_cash_by_player")
	var dbg_bindings: Variant = owner.get("_dbg_by_player")
	if not (cash_bindings is Dictionary) or not (dbg_bindings is Dictionary):
		return PackedByteArray()
	var cash: RefCounted = (cash_bindings as Dictionary).get(current_actor) as RefCounted
	var dbg: RefCounted = (dbg_bindings as Dictionary).get(current_actor) as RefCounted
	if cash == null or cash.get_script() != Native.CashParticipant or dbg == null or dbg.get_script() != Dbg:
		return PackedByteArray()
	data["acting_cash_id"] = cash.get_instance_id()
	data["acting_credits"] = cash.get("_credits")
	data["acting_dbg_id"] = dbg.get_instance_id()
	data["acting_dbg_state"] = dbg.get("_state")
	var combat_data: Dictionary = {}
	# Real Combat owns separate complete native states, not a single _state.
	for field: String in [
		"_initialized",
		"_player_ids",
		"_phase",
		"_batch_id",
		"_batch_index",
		"_topology_snapshot",
		"_monster_state",
		"_skill_state",
		"_military_locks",
		"_processed_missions",
		"_processed_receipt_keys",
		"_processed_movement_ids",
		"_processed_autonomy_plans",
		"_combat_receipt_journal",
		"_effect_commit_witness",
		"_last_autonomy_plan",
		"_tracked_targets_by_source",
		"_public_results",
		"_lineage_id",
		"_revision",
		"_monster_card_mode_counts",
		"_autonomy_target_count",
		"_hungry_fallback_count",
		"_movement_count",
		"_trample_region_receipt_count",
		"_factory_trample_damage_count",
		"_market_trample_damage_count",
		"_warehouse_trample_damage_count",
		"_private_skill_request_count",
		"_private_skill_commit_count",
		"_private_skill_fizzle_count",
		"_private_skill_last_fizzle_reason",
		"_skill_cooldown_recovery_count",
		"_military_region_assault_count",
		"_military_monster_assault_count",
		"_military_withdraw_count",
		"_facility_damage_intent_count",
		"_monster_damage_commit_count",
		"_runtime_error_count",
		"_effect_attempt_count",
		"_effect_replay_count",
		"_effect_duplicate_commit_count",
		"_effect_identity_collision_count",
		"_effect_orphan_replay_count",
		"_effect_invalid_identity_count",
		"_failed_initialization_cleanup_count",
		"_last_failed_initialization_cleanup_stage",
		"_active_initialization_ownership_token",
		"_completed_initialization_cleanup_results_by_token"
	]:
		combat_data[field] = combat.get(field)
	data["ai_adapter_id"] = ai_adapter.get_instance_id()
	# Native AI enumeration counters are diagnostics, not choice inputs. They
	# remain single original policy calls and do not invalidate a selected plan.
	data["combat_id"] = combat.get_instance_id()
	data["combat_parent_id"] = combat.get_parent().get_instance_id() if combat.get_parent() != null else 0
	data["combat"] = combat_data
	data["track_id"] = track.get_instance_id()
	data["track_state"] = track.get("_state")
	# Exact typed bytes preserve tree order, float bits and collection metadata.
	# This witness performs no policy choice, RNG, getter validation or DTO copy.
	return var_to_bytes(data) if _eligible_decision_data(data) else PackedByteArray()

static func _eligible_decision_data(value: Variant, depth: int = 0) -> bool:
	if depth > 64:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_STRING, TYPE_BOOL, TYPE_INT:
			return true
		TYPE_FLOAT:
			return is_finite(float(value))
		TYPE_ARRAY:
			var array: Array = value as Array
			if array.is_typed() and (array.get_typed_builtin() not in [TYPE_STRING, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_ARRAY, TYPE_DICTIONARY] or array.get_typed_script() != null or not array.get_typed_class_name().is_empty()):
				return false
			for child: Variant in array:
				if not _eligible_decision_data(child, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value as Dictionary
			if dictionary.is_typed() and (dictionary.get_typed_key_builtin() != TYPE_STRING or dictionary.get_typed_value_builtin() not in [TYPE_STRING, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_ARRAY, TYPE_DICTIONARY] or dictionary.get_typed_key_script() != null or dictionary.get_typed_value_script() != null or not dictionary.get_typed_key_class_name().is_empty() or not dictionary.get_typed_value_class_name().is_empty()):
				return false
			for key: Variant in dictionary.keys():
				if not (key is String) or not _eligible_decision_data(dictionary.get(key), depth + 1):
					return false
			return true
	return false

static func _current_policy_bytes() -> PackedByteArray:
	var dbg_policy: PackedByteArray = Dbg._native_complete_validator_policy_bytes()
	if dbg_policy.is_empty():
		return PackedByteArray()
	var ai_program: Script = CombatAI as Script
	var constants: Dictionary = ai_program.get_script_constant_map()
	var data: Dictionary = {}
	for key: Variant in constants:
		var value: Variant = constants[key]
		if value is Object:
			match str(key):
				"CapabilityCatalog":
					if value != CombatAI.CapabilityCatalog:
						return PackedByteArray()
				"CombatCandidate":
					if value != CombatAI.CombatCandidate:
						return PackedByteArray()
				"CardDefinitionsV075":
					if value != Dbg.V075CardDefinitions:
						return PackedByteArray()
				_:
					return PackedByteArray()
		else:
			data[str(key)] = value
	# Fresh actual Script policy containers, including imported Array aliases.
	# No remembered policy verdict/data reference crosses the current read.
	var asset_program: Script = Asset as Script
	var asset_constants: Dictionary = asset_program.get_script_constant_map()
	var asset_data: Dictionary = {}
	for key: Variant in asset_constants:
		var value: Variant = asset_constants[key]
		if value is Object:
			match str(key):
				"CardDefinitions":
					if value != Dbg.CardDefinitions:
						return PackedByteArray()
				"FrozenContext":
					if value != Asset.FrozenContext:
						return PackedByteArray()
				_:
					return PackedByteArray()
		else:
			asset_data[str(key)] = value
	return _packed({"dbg_policy_hex": dbg_policy.hex_encode(), "ai_policy": data, "asset_policy": asset_data})

static func _eligible_data(value: Variant, depth: int = 0) -> bool:
	# Linear, conservative typed serialization gate; no alias-pair enumeration.
	# Cycles/deep/Objects/unknown metadata take original synchronous capture.
	if depth > 64:
		return false
	match typeof(value):
		TYPE_STRING, TYPE_BOOL, TYPE_INT:
			return true
		TYPE_ARRAY:
			var array: Array = value as Array
			if array.is_typed() and (array.get_typed_builtin() not in [TYPE_STRING, TYPE_BOOL, TYPE_INT, TYPE_ARRAY, TYPE_DICTIONARY] or array.get_typed_script() != null or not array.get_typed_class_name().is_empty()):
				return false
			for child: Variant in array:
				if not _eligible_data(child, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value as Dictionary
			if dictionary.is_typed() and (dictionary.get_typed_key_builtin() != TYPE_STRING or dictionary.get_typed_value_builtin() not in [TYPE_STRING, TYPE_BOOL, TYPE_INT, TYPE_ARRAY, TYPE_DICTIONARY] or dictionary.get_typed_key_script() != null or dictionary.get_typed_value_script() != null or not dictionary.get_typed_key_class_name().is_empty() or not dictionary.get_typed_value_class_name().is_empty()):
				return false
			for key: Variant in dictionary.keys():
				if not (key is String) or not _eligible_data(dictionary.get(key), depth + 1):
					return false
			return true
	return false

static func _packed(value: Variant) -> PackedByteArray:
	return var_to_bytes(value) if _eligible_data(value) else PackedByteArray()

static func _make_source_guard() -> Callable:
	var verified: Array[Array] = [[]]
	return func() -> bool:
		if not Thread.is_main_thread():
			return false
		var paths: Array[String] = [HELPER_PATH, OWNER_PATH, PORT_PATH,
			"res://scripts/v073_runtime/v073_sample_runtime_owner.gd", "res://scripts/v074_runtime/v074_runtime_owner.gd",
			"res://scripts/v07_semantic/v07_dbg_deck_core.gd", "res://scripts/v07_semantic/v07_unified_card_track_core.gd",
			"res://scripts/v074/track/v074_shared_sushi_track_core.gd", "res://scripts/v07_semantic/v072_card_definition_registry.gd",
			"res://scripts/v074/facility/v074_card_definition_registry.gd", "res://scripts/v075/cards/v075_card_definition_registry.gd", "res://scripts/v074/facility/v074_facility_type_registry.gd", "res://scripts/v075/runtime/v075_combat_runtime_owner.gd", "res://scripts/v075/ai/v075_combat_ai_adapter.gd", "res://scripts/v074/warehouse/v074_warehouse_card_catalog.gd", "res://scripts/v07_semantic/v07_asset_batch_core.gd"]
		var expected: Array[String] = [_SELF_NORMALIZED_SHA, _EXPECTED_OWNER_NORMALIZED_SHA, _EXPECTED_PORT_NORMALIZED_SHA,
			"28EFAAAC19268440150162A3E2079E419B55AE46195DB1CAFA5F97D46AC8199C", "0F8914C0006293F8AE31BFD947274E3C495DF16DF6BA8D8F356F0B25B457A961",
			"4B42F570208D257ED2110E066CC669B9011C81B9AB410A20AB0C7D74B89C350F", "60C15D379EDDE69E5DD325165D1502E668E788AFBD82C4BC86581DE9A6BFCC0B",
			"9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB", "66BFD6D5D019A88CDACE6AA763F3B3A68955A797F0450235BE663C02D0EE6452",
			"D67E6E6C5C6A8F962075EA83FFD6A1AB0DEE7F9C644C0D845D9927152F68FB7E", "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932", "4801EB041311ECF8B5D7616E58CCA49E7B1D98B14380D2F49FF1F966871250FF", "FCF0FB31F1E45C8722231B314B69FE7FA0B4995B9E84A85C35A5C9D11FF2931F", "5864188BE9236D5EFDE8D123260E972DD1C6B23DDAFB467D077F32F07ED12EF5", "E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C", "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD"]
		var programs: Array[Script] = []
		var sources: Array[String] = []
		for path: String in paths:
			var script: Script = load(path) as Script
			if script == null or script.resource_path != path:
				return false
			programs.append(script)
			sources.append(script.source_code)
		if programs[3] != Native or programs[5] != Dbg or programs[6] != Track or programs[7] != SharedTrack \
				or programs[1].get_base_script() != programs[4] or programs[4].get_base_script() != Native \
				or programs[7].get_base_script() != Track or programs[12] != Combat or programs[13] != CombatAI or programs[14] != WarehouseCatalog or programs[15] != Asset or Native.ASSET_BATCH_CORE != Asset:
			return false
		# An unchanged fresh immutable source tuple needs no repeated full hash.
		if not (verified[0] as Array).is_empty() and sources == verified[0]:
			return true
		var complete_helper_sha: String = sources[0].sha256_text().to_upper()
		for index: int in [1, 2]:
			var constant_name: String = "_V076_NATIVE_BACKUP_HELPER_SHA" if index == 1 else "_NATIVE_PRE_READ_HELPER_SHA"
			var constants: Dictionary = programs[index].get_script_constant_map()
			if constants.get(StringName(constant_name)) != complete_helper_sha \
					or not sources[index].contains('const %s := "%s"' % [constant_name, complete_helper_sha]):
				return false
		for index: int in range(sources.size()):
			var text: String = sources[index]
			if index == 0:
				text = text.replace('const _SELF_NORMALIZED_SHA := "%s"' % _SELF_NORMALIZED_SHA, 'const _SELF_NORMALIZED_SHA := ""')
			elif index == 1:
				text = text.replace('const _V076_NATIVE_BACKUP_HELPER_SHA := "%s"' % complete_helper_sha, 'const _V076_NATIVE_BACKUP_HELPER_SHA := ""')
			elif index == 2:
				text = text.replace('const _NATIVE_PRE_READ_HELPER_SHA := "%s"' % complete_helper_sha, 'const _NATIVE_PRE_READ_HELPER_SHA := ""')
			if text.sha256_text().to_upper() != expected[index]:
				return false
		verified[0] = sources.duplicate()
		return true