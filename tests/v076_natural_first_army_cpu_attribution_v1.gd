extends "res://tests/v076_natural_first_army_screen_steps_v3.gd"
## Finish-only primitive CPU export. All inputs, draw hooks and ACKs are inherited.
const CPU_MARKER := "V076_NATURAL_FIRST_ARMY_CPU_ATTRIBUTION"
const CPU_PARENT_SHA256 := "90354BC8D32BB6448CC23BDAC48DFC8E5F529752261526A0B659F73E17DD67C8"
const CPU_SIDECAR := "cpu-attribution-after-timing.json"
const CPU_COUNTER_ROW_CAP := 256
const CPU_ACTOR_CAP := 8
const CPU_BYTE_LIMIT := 196608
const CPU_FIELDS: Array[String] = ["count", "total_usec", "last_usec", "max_usec"]
const CPU_AI_STAGES: Array[String] = [
	"ai_legacy_private_skill", "ai_legacy_acquire", "ai_legacy_observation",
	"ai_legacy_observation_witness", "ai_legacy_legal_query", "ai_legacy_available",
	"ai_legacy_preference", "ai_legacy_lock", "ai_legacy_queue_commit",
	"ai_legacy_public_receipt",
]
var _cpu_export_errors: Array[String] = []

func _finish() -> void:
	if _finished:
		return
	# Same stop boundary as the parent. No yield/gameplay call before the export.
	_fa_observing = false
	_fault_probe_enabled = false
	_test_thin_sampling_active = false
	var stopped_usec: int = Time.get_ticks_usec()
	if not _capture_root.is_empty():
		_cpu_export_after_timing(stopped_usec)
	super._finish()

func _cpu_error(message: String) -> void:
	_cpu_export_errors.append(message)
	_fail("CPU attribution: " + message)

func _cpu_rows(value: Variant, label: String) -> Dictionary:
	var output: Dictionary = {}
	if not value is Dictionary:
		_cpu_error(label + " is not a counter Dictionary")
		return output
	var input: Dictionary = value as Dictionary
	if input.size() > CPU_COUNTER_ROW_CAP:
		_cpu_error(label + " exceeds fixed counter row cap; no truncation")
		return output
	for key: Variant in input:
		if typeof(key) != TYPE_STRING:
			_cpu_error(label + " has a non-String row name")
			return {}
		var row_value: Variant = input[key]
		if not row_value is Dictionary or (row_value as Dictionary).size() != CPU_FIELDS.size():
			_cpu_error(label + "." + key + " has non-primitive counter shape")
			return {}
		var row: Dictionary = row_value as Dictionary
		var copied: Dictionary = {}
		for field: String in CPU_FIELDS:
			if not row.has(field) or typeof(row[field]) != TYPE_INT or int(row[field]) < 0:
				_cpu_error(label + "." + key + "." + field + " is not a nonnegative int")
				return {}
			copied[field] = row[field]
		output[key] = copied
	return output

func _cpu_getter(target: Object, method: String, label: String) -> Dictionary:
	if not is_instance_valid(target) or not target.has_method(method):
		_cpu_error(label + " fixed primitive getter unavailable")
		return {}
	return _cpu_rows(target.call(method), label)

func _cpu_optional_ints(value: Variant, fields: Array[String], label: String) -> Dictionary:
	var output: Dictionary = {}
	if not value is Dictionary:
		_cpu_error(label + " scalar container is not Dictionary")
		return output
	var data: Dictionary = value as Dictionary
	for field: String in fields:
		if not data.has(field):
			continue
		if typeof(data[field]) != TYPE_INT or int(data[field]) < 0:
			_cpu_error(label + "." + field + " is not a nonnegative int")
			return {}
		output[field] = data[field]
	return output

func _cpu_export_after_timing(stopped_usec: int) -> void:
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_cpu_error("sidecar requires inherited guarded E evidence root")
		return
	var actual_parent: String = FileAccess.get_sha256("res://tests/v076_natural_first_army_screen_steps_v3.gd").to_upper()
	if actual_parent != CPU_PARENT_SHA256:
		_cpu_error("inherited timing/input parent source differs")
	var collected_started: int = Time.get_ticks_usec()
	var owner_rows: Dictionary = {}
	var flow_rows: Dictionary = {}
	var track_rows: Dictionary = {}
	var checkpoint_rows: Dictionary = {}
	var dbg_rows: Dictionary = {}
	var owner_ai_scalar: Dictionary = {}
	var owner_ai_stage_usec: Dictionary = {}
	var flow_ai_scalar: Dictionary = {}
	var flow_last_completed_scalar: Dictionary = {}
	if not is_instance_valid(_runtime) or not is_instance_valid(_flow):
		_cpu_error("formal Main Owner/Flow unavailable")
	else:
		# Direct fixed primitive field: avoids Owner's DBG/adapter/Track ProfileMerge.
		owner_rows = _cpu_rows(_runtime.get("_combat_projection_performance"), "owner")
		flow_rows = _cpu_getter(_flow, "combat_frame_performance_snapshot", "flow")
		var track: Object = _runtime.get("_track_core") as Object
		var checkpoint: Object = _runtime.get("_track_port") as Object
		track_rows = _cpu_getter(track, "acquisition_operation_performance_snapshot", "track")
		checkpoint_rows = _cpu_getter(checkpoint, "v076_actor_checkpoint_capture_performance_snapshot", "primitive_acquire_checkpoint")
		var decks_value: Variant = _runtime.get("_dbg_by_player")
		if not decks_value is Dictionary or (decks_value as Dictionary).size() > CPU_ACTOR_CAP:
			_cpu_error("DBG roster missing or exceeds original8 seat cap")
		else:
			var decks: Dictionary = decks_value as Dictionary
			for actor: Variant in decks:
				if typeof(actor) != TYPE_STRING:
					_cpu_error("DBG primitive roster key is not String")
					break
				dbg_rows[actor] = _cpu_getter(decks[actor] as Object, "resolution_operation_performance_snapshot", "dbg." + actor)
		# Select numbers only; never duplicate/export observations, legal actions or leases.
		var pending_value: Variant = _runtime.get("_v076_ai_pending_state")
		owner_ai_scalar = _cpu_optional_ints(pending_value, ["cpu_usec"], "owner_ai_current")
		if pending_value is Dictionary and (pending_value as Dictionary).has("stage_elapsed"):
			owner_ai_stage_usec = _cpu_optional_ints((pending_value as Dictionary)["stage_elapsed"], CPU_AI_STAGES, "owner_ai_stage")
		for field: String in ["_v076_ai_pending_cpu_usec", "_v076_ai_pending_max_step_usec", "_v076_ai_pending_step_count"]:
			var scalar: Variant = _flow.get(field)
			if typeof(scalar) != TYPE_INT or int(scalar) < 0:
				_cpu_error("flow." + field + " is not a nonnegative int")
			else:
				flow_ai_scalar[field] = scalar
		flow_last_completed_scalar = _cpu_optional_ints(_flow.get("_v076_ai_last_pending_tick_performance"), ["cpu_usec", "wall_usec", "max_step_usec", "step_count", "capture_end_usec"], "flow_ai_last_completed")
	var collector_usec: int = Time.get_ticks_usec() - collected_started
	var report: Dictionary = {
		"schema": "V076FirstArmyFinishPrimitiveCpuCountersV1",
		"status": "PASS" if _cpu_export_errors.is_empty() else "FAIL",
		"errors": _cpu_export_errors.duplicate(),
		"sampling_scope": "Cumulative counters read once after inherited draw timing stops. Lifetime maxima and last-completed phases do not attribute a particular301ms frame. Timing ranges can nest; do not sum parents with children.",
		"measurement_stopped_usec": stopped_usec, "counter_collection_usec_outside_timing": collector_usec,
		"pixels": 0, "new_rules_inputs": 0, "perframe_authority_or_debug_reads_added": 0,
		"perframe_profile_or_counter_reads_added": 0, "test_calls_tick_or_dispatch_added": 0,
		"counter_row_cap": CPU_COUNTER_ROW_CAP, "actor_cap": CPU_ACTOR_CAP, "byte_limit": CPU_BYTE_LIMIT,
		"inherited_parent_sha256_expected": CPU_PARENT_SHA256, "inherited_parent_sha256_actual": actual_parent,
		"fixed_paths": {
			"owner": "_runtime._combat_projection_performance (four ints per row; no ProfileMerge)",
			"flow": "_flow.combat_frame_performance_snapshot()",
			"track": "_runtime._track_core.acquisition_operation_performance_snapshot()",
			"dbg_by_player": "_runtime._dbg_by_player[actor].resolution_operation_performance_snapshot()",
			"primitive_acquire_checkpoint": "_runtime._track_port.v076_actor_checkpoint_capture_performance_snapshot()",
			"owner_ai_scalar": "_runtime._v076_ai_pending_state.cpu_usec / stage_elapsed (selected ints only)",
			"flow_ai_scalar": "_flow._v076_ai_pending_cpu_usec / _v076_ai_pending_max_step_usec / _v076_ai_pending_step_count",
			"flow_last_completed_scalar": "_flow._v076_ai_last_pending_tick_performance (selected CPU/wall/count ints only)",
		},
		"owner": owner_rows, "flow": flow_rows, "track": track_rows,
		"dbg_by_player": dbg_rows, "primitive_acquire_checkpoint": checkpoint_rows,
		"owner_ai_current_scalar": owner_ai_scalar, "owner_ai_stage_elapsed_usec": owner_ai_stage_usec,
		"flow_ai_current_scalar": flow_ai_scalar, "flow_ai_last_completed_scalar": flow_last_completed_scalar,
	}
	var encoded: String = JSON.stringify(report) + "\n"
	var bytes: PackedByteArray = encoded.to_utf8_buffer()
	if bytes.size() > CPU_BYTE_LIMIT:
		_cpu_error("CPU sidecar exceeds192KiB; no truncation")
		return
	var path: String = _capture_root.path_join(CPU_SIDECAR)
	if FileAccess.file_exists(path):
		_cpu_error("CPU sidecar already exists; no overwrite")
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_cpu_error("CPU sidecar write failed")
		return
	file.store_buffer(bytes)
	file.close()
	if FileAccess.get_file_as_bytes(path) != bytes or FileAccess.get_sha256(path).to_upper() != encoded.sha256_text().to_upper():
		_cpu_error("CPU sidecar exact byte/hash readback failed after close")
	print(CPU_MARKER + "|status=" + ("PASS" if _cpu_export_errors.is_empty() else "FAIL") + "|bytes=" + str(bytes.size()) + "|collector_usec=" + str(collector_usec))
