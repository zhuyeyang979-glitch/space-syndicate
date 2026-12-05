extends RefCounted

# Private synchronous native acquisition specialization. Never an authority DTO,
# a caller-issued certificate, or a replacement for the original full APIs.
const SELF_PATH := "res://scripts/presentation/v076_native_actor_acquisition_checkpoint.gd"
const SOURCE_DIGEST := "66575A88E03F50482A47384D94F9383DEDAF18EAFBB0CE389B96699298C33FE9"
const PORT_PATH := "res://scripts/v07_semantic/v07_track_acquisition_authority_port.gd"
const PORT_SOURCE_SHA256 := "BCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86"
const OWNER_PATH := "res://scripts/v073_runtime/v073_sample_runtime_owner.gd"
const OWNER_SOURCE_SHA256 := "581DB438012768CE43F419ECBE34399265385B0456FBFAEE02B4C11D50D19854"
const CORE_PATH := "res://scripts/v07_semantic/v07_dbg_deck_core.gd"
const CORE_SOURCE_SHA256 := "09A9FE7EF7ADA808EF281F235A248C279036CD532B7D3068501C50E4EA14E50E"
const TRACK_PATH := "res://scripts/v07_semantic/v07_unified_card_track_core.gd"
const TRACK_SOURCE_SHA256 := "D0CE1DE5007E33494563B7918DB3F687DB023C945C1CCFA3D15D957DBC98FA38"
const SHARED_TRACK_PATH := "res://scripts/v074/track/v074_shared_sushi_track_core.gd"
const SHARED_TRACK_SOURCE_SHA256 := "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB"

static func capture(port: RefCounted, requirements: Array, actor_id: String) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var selected: Dictionary = _eligible_native_participants(port, requirements, actor_id)
	var guard_usec: int = Time.get_ticks_usec() - started
	if selected.is_empty():
		return {"result": {}, "guard_usec": guard_usec, "capture_usec": 0, "scoped": false}
	started = Time.get_ticks_usec()
	var checkpoints: Dictionary = {}
	for requirement_value: Variant in requirements:
		var requirement: Dictionary = requirement_value as Dictionary
		var role: String = requirement.get("participant_role", "")
		var router: RefCounted = selected[role]["router"] as RefCounted
		var delegate: RefCounted = selected[role]["delegate"] as RefCounted
		var value: Variant = delegate.call("capture_checkpoint_v1")
		var track_script: Script = load(TRACK_PATH) as Script
		if not value is Dictionary or not bool(track_script.call("is_pure_data", value)):
			return {"result": {"accepted": false, "reason_code": "participant_checkpoint_invalid.%s" % role, "checkpoints": {}}, "guard_usec": guard_usec, "capture_usec": Time.get_ticks_usec() - started, "scoped": true}
		# All selected delegate fields are captured by the original implementation.
		# Global router routing journal and sequence also remain fully detached.
		var delegates: Dictionary = {}
		delegates[actor_id] = (value as Dictionary).duplicate(true)
		var backup: Dictionary = {"delegates": delegates, "reservation_bindings": (router.get("_reservation_bindings") as Dictionary).duplicate(true), "reservation_sequence": int(router.get("_reservation_sequence"))}
		if not bool(track_script.call("is_pure_data", backup)):
			return {"result": {"accepted": false, "reason_code": "participant_checkpoint_invalid.%s" % role, "checkpoints": {}}, "guard_usec": guard_usec, "capture_usec": Time.get_ticks_usec() - started, "scoped": true}
		checkpoints[str(router.get_instance_id())] = {"participant": router, "checkpoint": backup.duplicate(true)}
	return {"result": {"accepted": true, "reason_code": "participant_checkpoints_captured", "checkpoints": checkpoints}, "guard_usec": guard_usec, "capture_usec": Time.get_ticks_usec() - started, "scoped": true}

static func _eligible_native_participants(port: RefCounted, requirements: Array, actor_id: String) -> Dictionary:
	if not Thread.is_main_thread() or port == null or actor_id.is_empty() or int(port.get("_v076_actor_atomic_depth")) != 1:
		return {}
	var native_port: Script = load(PORT_PATH) as Script
	var native_owner: Script = load(OWNER_PATH) as Script
	var native_core: Script = load(CORE_PATH) as Script
	var native_track: Script = load(TRACK_PATH) as Script
	var native_shared: Script = load(SHARED_TRACK_PATH) as Script
	var own: Script = load(SELF_PATH) as Script
	if native_port == null or native_owner == null or native_core == null or native_track == null or native_shared == null or own == null or port.get_script() != native_port:
		return {}
	var scripts: Array[Script] = [native_port, native_owner, native_core, native_track, native_shared]
	var hashes: Array[String] = [PORT_SOURCE_SHA256, OWNER_SOURCE_SHA256, CORE_SOURCE_SHA256, TRACK_SOURCE_SHA256, SHARED_TRACK_SOURCE_SHA256]
	for index: int in range(scripts.size()):
		if scripts[index].source_code.sha256_text().to_upper() != hashes[index]:
			return {}
	var own_source: String = own.source_code.replace('const SOURCE_DIGEST := "%s"' % SOURCE_DIGEST, 'const SOURCE_DIGEST := ""')
	if own_source.sha256_text().to_upper() != SOURCE_DIGEST:
		return {}
	var transactions: Variant = port.get("_transactions")
	var participants_value: Variant = port.get("_participants")
	var track: RefCounted = port.get("_track_authority") as RefCounted
	if not transactions is Dictionary or not (transactions as Dictionary).is_empty() or not participants_value is Dictionary or (participants_value as Dictionary).size() != 3 or track == null or track.get_script() not in [native_track, native_shared]:
		return {}
	var active_track_transactions: Variant = track.get("_active_acquisition_transactions")
	var port_binding: WeakRef = track.get("_acquisition_authority_port") as WeakRef
	if not active_track_transactions is Dictionary or not (active_track_transactions as Dictionary).is_empty() or port_binding == null or port_binding.get_ref() != port:
		return {}
	# Reuse the existing exact compiled validator closure, and reject callback-
	# capable policy data before any other actor readiness call.
	var core_guard: Variant = native_core.call("_make_native_validator_source_guard", false)
	var core_policy: Variant = native_core.call("_native_complete_validator_policy_bytes")
	if not core_guard is Callable or not bool((core_guard as Callable).call()) or not core_policy is PackedByteArray or (core_policy as PackedByteArray).is_empty():
		return {}
	var budget: Array[int] = [65536]
	for program: Script in track.call("_v076_prepare_constant_bindings") as Array:
		var constants: Dictionary = program.get_script_constant_map()
		for key: Variant in constants:
			var value: Variant = constants[key]
			if not value is Object and not _closed_data(value, budget):
				return {}
	var port_constants: Dictionary = native_port.get_script_constant_map()
	for key: Variant in port_constants:
		var value: Variant = port_constants[key]
		if not value is Object and not _closed_data(value, budget):
			return {}
	var classes: Dictionary = native_owner.get_script_constant_map()
	var router_script: Script = classes.get("AcquisitionParticipantRouter") as Script
	var cash_script: Script = classes.get("CashParticipant") as Script
	var discard_script: Script = classes.get("PersonalDiscardParticipant") as Script
	if router_script == null or cash_script == null or discard_script == null:
		return {}
	var participants: Dictionary = participants_value as Dictionary
	var actors: Array = []
	var rosters: Dictionary = {}
	for role: String in ["cash", "personal_discard", "commodity_slot"]:
		var router: RefCounted = participants.get(role) as RefCounted
		if router == null or router.get_script() != router_script or router.get("_role") != role:
			return {}
		var roster: Variant = router.get("_participants_by_actor")
		if not roster is Dictionary or (roster as Dictionary).size() < 3 or (roster as Dictionary).size() > 8 or not (roster as Dictionary).has(actor_id) or not _closed_data(router.get("_reservation_bindings"), budget):
			return {}
		rosters[role] = roster
		var keys: Array = (roster as Dictionary).keys()
		for key: Variant in keys:
			if typeof(key) != TYPE_STRING:
				return {}
		keys.sort()
		if actors.is_empty():
			actors = keys
		elif keys != actors:
			return {}
	var seen_ids: Dictionary = {}
	for actor: String in actors:
		var cash: RefCounted = rosters["cash"][actor] as RefCounted
		var discard: RefCounted = rosters["personal_discard"][actor] as RefCounted
		var core: RefCounted = rosters["commodity_slot"][actor] as RefCounted
		if cash == null or discard == null or core == null or cash.get_script() != cash_script or discard.get_script() != discard_script or core.get_script() != native_core or discard.get("_actor_id") != actor or discard.get("_dbg") != core or core.get("_track_receipt_authority") != track:
			return {}
		var state: Variant = core.get("_state")
		if not state is Dictionary or (state as Dictionary).get("owner_player_id") != actor:
			return {}
		for member: RefCounted in [cash, discard, core]:
			var instance_id: int = member.get_instance_id()
			if seen_ids.has(instance_id):
				return {}
			seen_ids[instance_id] = true
		for data: Variant in [cash.get("_reservations"), cash.get("_commits"), cash.get("_applied_sale_receipts"), discard.get("_reservations"), discard.get("_commits"), core.get("_commodity_slot_reservations"), core.get("_commodity_slot_commit_receipts")]:
			if not _closed_data(data, budget):
				return {}
		# Retain original health rejection for every unrelated delegate. Only its
		# unused state copy/seals disappear; selected original capture checks itself.
		if actor != actor_id and not bool(core.call("is_ready")):
			return {}
	var selected: Dictionary = {}
	var roles: Array[String] = []
	for requirement: Variant in requirements:
		if not requirement is Dictionary:
			return {}
		var role: Variant = (requirement as Dictionary).get("participant_role")
		if typeof(role) != TYPE_STRING or not participants.has(role) or roles.has(role):
			return {}
		roles.append(role)
		selected[role] = {"router": participants[role], "delegate": rosters[role][actor_id]}
	return selected if roles == ["cash", "personal_discard"] or roles == ["commodity_slot"] else {}

static func _closed_data(value: Variant, budget: Array[int], depth: int = 0) -> bool:
	budget[0] -= 1
	if depth > 64 or budget[0] < 0:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_ARRAY:
			var array: Array = value as Array
			if array.is_typed() and (array.get_typed_builtin() == TYPE_OBJECT or array.get_typed_script() != null or not array.get_typed_class_name().is_empty()):
				return false
			for child: Variant in array:
				if not _closed_data(child, budget, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value as Dictionary
			if dictionary.is_typed() and (dictionary.get_typed_key_builtin() == TYPE_OBJECT or dictionary.get_typed_value_builtin() == TYPE_OBJECT or dictionary.get_typed_key_script() != null or dictionary.get_typed_value_script() != null or not dictionary.get_typed_key_class_name().is_empty() or not dictionary.get_typed_value_class_name().is_empty()):
				return false
			for key: Variant in dictionary:
				if typeof(key) != TYPE_STRING or not _closed_data(dictionary[key], budget, depth + 1):
					return false
			return true
		_:
			return false
