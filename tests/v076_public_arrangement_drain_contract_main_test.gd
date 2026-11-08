extends SceneTree

# Formal Main and real Flow/Kernel/Owner. UI-only probe script is installed before
# the Main enters the tree. No cards/assets/world facts or receipts are injected.
# Explicit Kernel tick inputs and readonly projection reapplication make this a
# component diagnosis, not natural gameplay, animation or fluidity acceptance.
const MAIN := preload("res://scenes/main.tscn")
const Probe := preload("res://tests/fixtures/v075_public_arrangement_drain_contract_probe_candidate.gd")
const ARRANGEMENT_PATH := "V075GameScreen/RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport/CentralPublicActionArrangement"
const TEST_VIEWPORT := Vector2i(1280, 800)
const STAGE_TICKS := 4

var _application: Node
var _flow: Node
var _screen: Control
var _owner: Node
var _kernel: Node
var _arrangement: Control
var _checks: int = 0
var _failures: Array[String] = []
var _rows: Array = []
var _previous_entries_bytes: PackedByteArray = PackedByteArray()
var _committed_ticks: int = 0
var _nonempty_inputs: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	_application = MAIN.instantiate()
	_arrangement = _application.get_node_or_null(ARRANGEMENT_PATH) as Control
	_expect(_arrangement != null, "formal Main has the actual central arrangement before ready")
	if _arrangement == null:
		await _finish()
		return
	_arrangement.set_script(Probe)
	root.add_child(_application)
	current_scene = _application
	await _frames(8)
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_owner = _flow.get_node_or_null("V075RuntimeOwner") if _flow != null else null
	_kernel = _flow.get_node_or_null("V076DeterministicKernel") if _flow != null else null
	_expect(_flow != null and _screen != null and _owner != null and _kernel != null, "formal composition authority nodes exist")
	if _flow == null or _screen == null or _owner == null or _kernel == null:
		await _finish()
		return
	_expect(_arrangement.has_method("render_cache_performance_snapshot"), "only UI probe counters are available")
	_flow.set_process(false)
	var intent: Dictionary = _flow.call("issue_intent", "new_game.start", {
		"player_count": 8, "seed": 900626424, "map_seed": 900626424,
		"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED",
	}) as Dictionary
	var start: Dictionary = _flow.call("submit_intent", intent) as Dictionary
	_expect(bool(start.get("accepted", false)), "normal typed Main genesis accepts8p16 seed900626424")
	if not bool(start.get("accepted", false)):
		_rows.append({"stage": "genesis_rejected", "reason_code": str(start.get("reason_code", "unknown"))})
		await _finish()
		return
	_flow.set_process(false)
	var menu: Node = _application.get_node_or_null("CommercialMenuLifecycleApplicationFlowController")
	if menu != null and menu.has_method("close_to_table"):
		menu.call("close_to_table")
	await _frames(3)
	var skip: Button = _screen.find_child("CoachSkipAll", true, false) as Button
	if skip != null and skip.is_visible_in_tree() and not skip.disabled:
		skip.pressed.emit()
	await _frames(4)
	_arrangement.call("set_render_cache_probe_enabled", true)
	_arrangement.call("set_presentation_drain_contract_probe_enabled", true)
	_record("genesis", {}, {}, 0)
	for tick_index: int in range(STAGE_TICKS):
		if not await _commit_one_tick("submission", tick_index):
			await _finish()
			return
	# AI uses its existing legal acquisitions/Starter queues on the first real
	# committed tick. A normal local empty submission lock then starts the same
	# public batch, permitting a short real result-changing observation slice.
	var lock_intent: Dictionary = _flow.call("issue_intent", "submission.lock", {}) as Dictionary
	var locked: Dictionary = _flow.call("submit_intent", lock_intent) as Dictionary
	_expect(bool(locked.get("accepted", false)), "local ordinary empty submission lock is legally accepted")
	_rows.append({"stage": "normal_submission_lock", "accepted": bool(locked.get("accepted", false)), "reason_code": str(locked.get("reason_code", "unknown")), "phase": str(_owner.call("phase"))})
	if bool(locked.get("accepted", false)):
		for tick_index: int in range(STAGE_TICKS):
			if not await _commit_one_tick("resolving", tick_index):
				break
	_expect(_committed_ticks >= STAGE_TICKS * 2, "eight real Kernel commits retain exact acknowledgement order")
	_expect(_nonempty_inputs >= STAGE_TICKS, "diagnosis includes multiple real nonempty Owner-produced arrangement DTOs")
	var counters: Dictionary = _arrangement.call("render_cache_performance_snapshot") as Dictionary
	_expect(int(counters.get("sanitize_count", 0)) >= STAGE_TICKS, "production inputs always pass fresh sanitizer")
	for value: Variant in counters.values():
		_expect(typeof(value) in [TYPE_INT, TYPE_BOOL, TYPE_STRING, TYPE_FLOAT], "getter exposes only bounded primitive counters")
	# Let the last actual receipt finish. These explicit diagnostic reads are
	# outside performance acceptance and do not claim natural animation FPS.
	await create_timer(1.5).timeout
	var contract: Dictionary = _arrangement.call("presentation_drain_contract_probe_snapshot") as Dictionary
	_rows.append({"stage": "live_stage_contract", "contract": contract, "explicit_diagnostic_reads": true, "fluidity_proven": false})
	_expect(int(contract.get("sample_count", 0)) >= 6, "real presentation headers exercise multiple contract samples")
	_expect((int(contract.get("stage_mask", 0)) & 95) == 95, "real receipts cover QUEUED FOCUSED RESOLVING EFFECT_PRESENTED RESOLVED IDLE")
	_expect(int(contract.get("mismatch_field_mask", -1)) == 0, "eleven exact live fields agree with original full debug at every actual stage")
	_expect(int(contract.get("live_getter_materialization_count", -1)) == 0, "primitive live getter never constructs compatibility slots")
	_expect(int(contract.get("predicate_mismatch_count", -1)) == 0, "the unchanged ten-field drain predicate has identical results at every stage")
	_expect(int(contract.get("early_drained_count", -1)) == 0, "active receipt queue or theater never reports drained early")
	_expect(int(contract.get("terminal_regression_count", -1)) == 0, "terminal ledger remains monotonic in the same real session")
	var theater: Dictionary = _screen.call("_final_settlement_theater_snapshot") as Dictionary
	_expect((theater.get("arrangement", {}) as Dictionary).size() == 11, "actual Screen production drain consumes primitive getter rather than whole debug DTO")
	_arrangement.call("set_presentation_drain_contract_probe_enabled", false)
	await _finish()


func _commit_one_tick(stage: String, index: int) -> bool:
	var tick_before: int = int(_kernel.call("current_tick"))
	var counters_before: Dictionary = _arrangement.call("render_cache_performance_snapshot") as Dictionary
	var central_before: Dictionary = _central_section()
	var advanced: Dictionary = _kernel.call("advance_ticks", 1) as Dictionary
	_expect(bool(advanced.get("accepted", false)) and int(advanced.get("advanced_tick_count", 0)) == 1, "%s.%d normal Kernel input commits exactly one tick" % [stage, index])
	if not bool(advanced.get("accepted", false)):
		_rows.append({"stage": stage, "index": index, "tick_rejected": true, "reason_code": str(advanced.get("reason_code", "unknown"))})
		return false
	var tick_after: int = int(_kernel.call("current_tick"))
	_expect(tick_after == tick_before + 1 and int(_owner.get("_v076_last_committed_tick")) == tick_after, "%s.%d real Runtime consumes matching committed tick" % [stage, index])
	_committed_ticks += 1
	# Allow the unchanged Owner's existing coalesced publication timer and Main
	# layout/tweens to run. Flow processing is disabled only to avoid extra test
	# clock inputs, not to suppress any observer or render callback.
	await create_timer(0.08).timeout
	await _frames(2)
	var current_snapshot: Dictionary = _flow.call("local_snapshot") as Dictionary
	_expect(not current_snapshot.is_empty(), "%s.%d obtains current readonly official Owner snapshot" % [stage, index])
	_screen.call("apply_snapshot", current_snapshot)
	await _frames(2)
	_record(stage + "." + str(index), counters_before, central_before, tick_after)
	# Reapply the same official snapshot through the real Main consumer to expose
	# geometry-only invalidation separately from changed authoritative entries.
	var reapply_before: Dictionary = _arrangement.call("render_cache_performance_snapshot") as Dictionary
	var reapply_central: Dictionary = _central_section()
	_screen.call("_refresh_central_public_action_arrangement")
	_record(stage + "." + str(index) + ".same_dto_reapply", reapply_before, reapply_central, tick_after)
	return true


func _record(stage: String, before: Dictionary, central_before: Dictionary, tick: int) -> void:
	var snapshot: Dictionary = _screen.get("_v075_snapshot") as Dictionary
	var projection: Dictionary = snapshot.get("v076_public_action_arrangement", {}) as Dictionary
	var entries: Array = projection.get("entries", []) as Array
	var bytes: PackedByteArray = var_to_bytes(entries)
	if not entries.is_empty():
		_nonempty_inputs += 1
	var row: Dictionary = {
		"stage": stage, "tick": tick, "phase": str(_owner.call("phase")),
		"schema_valid": projection.get("schema") == "V076PublicActionArrangementProjectionV1",
		"entry_count": entries.size(), "full_typed_entry_byte_count": bytes.size(),
		"same_full_typed_entry_bytes_as_previous": bytes == _previous_entries_bytes,
		"entry_variant_type_counts": _type_counts(entries),
		"fixed_public_field_type_counts": _field_type_counts(entries),
		"probe_delta": _counter_delta(before, _arrangement.call("render_cache_performance_snapshot") as Dictionary),
		"last_probe": _arrangement.call("render_cache_performance_snapshot"),
		"central_delta": _counter_delta(central_before, _central_section()),
		"manual_presentation_reapply": stage.ends_with("same_dto_reapply"),
		"pixel_readback_count": 0,
	}
	_previous_entries_bytes = bytes
	_rows.append(row)


func _central_section() -> Dictionary:
	if _screen == null or not _screen.has_method("v076_projection_section_performance_snapshot"):
		return {}
	var profile: Dictionary = _screen.call("v076_projection_section_performance_snapshot") as Dictionary
	return (profile.get("sections", {}) as Dictionary).get("v075_central_session", {}) as Dictionary


func _counter_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: Variant in after:
		if typeof(after.get(key)) == TYPE_INT:
			result[key] = int(after.get(key)) - int(before.get(key, 0))
	return result


func _field_type_counts(entries: Array) -> Dictionary:
	var result: Dictionary = {}
	var maximum_row_bytes: int = 0
	for entry: Variant in entries:
		maximum_row_bytes = maxi(maximum_row_bytes, var_to_bytes(entry).size())
		if not (entry is Dictionary):
			continue
		for field: Variant in (entry as Dictionary).keys():
			# Fixed public field names only; unknown key names and all values stay
			# inside the component. This never filters or mutates the source DTO.
			var field_name: String = str(field) if Probe.RENDER_PROBE_ENTRY_FIELDS.has(field) else "OTHER_FIELD"
			var label: String = field_name + ":" + type_string(typeof((entry as Dictionary).get(field)))
			result[label] = int(result.get(label, 0)) + 1
	result["maximum_typed_row_byte_count"] = maximum_row_bytes
	return result


func _type_counts(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	_add_type_count(value, result, 0)
	return result


func _add_type_count(value: Variant, result: Dictionary, depth: int) -> void:
	if depth > 64:
		result["depth_exceeded"] = int(result.get("depth_exceeded", 0)) + 1
		return
	var type: String = type_string(typeof(value))
	result[type] = int(result.get(type, 0)) + 1
	if value is Dictionary:
		for key: Variant in value as Dictionary:
			var key_type: String = "key:" + type_string(typeof(key))
			result[key_type] = int(result.get(key_type, 0)) + 1
			_add_type_count((value as Dictionary).get(key), result, depth + 1)
	elif value is Array:
		for item: Variant in value as Array:
			_add_type_count(item, result, depth + 1)


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _expect(ok: bool, reason: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(reason)


func _finish() -> void:
	print("V076_PUBLIC_ARRANGEMENT_DRAIN_CONTRACT_MAIN_ROWS|%s" % JSON.stringify({"evidence_class": "FORMAL_MAIN_REAL_STAGE_DRAIN_CONTRACT_DIAGNOSIS", "natural_gameplay": false, "fluidity_proven": false, "world_hand_asset_injection_count": 0, "receipt_injection_count": 0, "pixel_readback_count": 0, "configuration": {"players": 8, "regions": 16, "seed": 900626424}, "rows": _rows}))
	print("V076_PUBLIC_ARRANGEMENT_DRAIN_CONTRACT_MAIN|status=%s|passed=%d|total=%d|committed_ticks=%d|nonempty_inputs=%d|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, _committed_ticks, _nonempty_inputs, JSON.stringify(_failures)])
	if _application != null and is_instance_valid(_application):
		current_scene = null
		_application.queue_free()
		await _frames(3)
	quit(0 if _failures.is_empty() else 1)