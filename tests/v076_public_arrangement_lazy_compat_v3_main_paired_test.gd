extends SceneTree

# Formal Main and real Flow/Kernel/Owner. UI-only probe script is installed before
# the Main enters the tree. No cards/assets/world facts or receipts are injected.
# Explicit Kernel tick inputs and readonly projection reapplication make this a
# component diagnosis, not natural gameplay, animation or fluidity acceptance.
const MAIN := preload("res://scenes/main.tscn")
const Reference := preload("res://tests/fixtures/v075_public_arrangement_lazy_compat_v3_probe_reference.gd")
const Candidate := preload("res://tests/fixtures/v075_public_arrangement_lazy_compat_v3_probe_candidate.gd")
const ARRANGEMENT_PATH := "V075GameScreen/RootMargin/Shell/TableArea/PlanetBoard/PlanetRows/PlanetStageViewport/CentralPublicActionArrangement"
const TEST_VIEWPORT := Vector2i(1280, 800)
const STAGE_TICKS := 4

var _case_name: String = ""
var _case_totals: Array = []
var _case_before: Dictionary = {}
var _case_authority_entry_counts: Dictionary = {}
var _case_start_usec: int = 0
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
	for case_name: String in ["REFERENCE", "CANDIDATE"]:
		_case_name = case_name
		_previous_entries_bytes = PackedByteArray()
		_committed_ticks = 0
		_nonempty_inputs = 0
		await _run_case(Reference if case_name == "REFERENCE" else Candidate)
		if _application != null and is_instance_valid(_application):
			current_scene = null
			_application.queue_free()
			await _frames(5)
		_application = null
	await _finish()


func _run_case(probe_script: Script) -> void:
	root.size = TEST_VIEWPORT
	root.content_scale_size = TEST_VIEWPORT
	_application = MAIN.instantiate()
	_arrangement = _application.get_node_or_null(ARRANGEMENT_PATH) as Control
	_expect(_arrangement != null, "formal Main has the actual central arrangement before ready")
	if _arrangement == null:
		return
	_arrangement.set_script(probe_script)
	root.add_child(_application)
	current_scene = _application
	await _frames(8)
	_flow = _application.get_node_or_null("V075RuntimeComposition")
	_screen = _application.get_node_or_null("V075GameScreen") as Control
	_owner = _flow.get_node_or_null("V075RuntimeOwner") if _flow != null else null
	_kernel = _flow.get_node_or_null("V076DeterministicKernel") if _flow != null else null
	_expect(_flow != null and _screen != null and _owner != null and _kernel != null, "formal composition authority nodes exist")
	if _flow == null or _screen == null or _owner == null or _kernel == null:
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
	_record("genesis", {}, {}, 0)
	_case_before = _arrangement.call("render_cache_performance_snapshot") as Dictionary
	_case_start_usec = Time.get_ticks_usec()
	var legacy_before: Dictionary = _legacy_counters()
	for tick_index: int in range(STAGE_TICKS):
		if not await _commit_one_tick("submission", tick_index):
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
	var timed_elapsed_usec: int = Time.get_ticks_usec() - _case_start_usec
	var timed_after: Dictionary = _arrangement.call("render_cache_performance_snapshot") as Dictionary
	var legacy_after: Dictionary = _legacy_counters()
	if _case_name == "CANDIDATE":
		_expect(int(legacy_after.get("materialization_count", 0)) == int(legacy_before.get("materialization_count", 0)), "normal Main event consumption performs no hidden compatibility slot construction")
		_expect(int(timed_after.get("compat_rebuild_count", 0)) == int(_case_before.get("compat_rebuild_count", 0)), "normal candidate events never execute legacy rebuild path")
	_case_totals.append({
		"case": _case_name, "timed_elapsed_usec": timed_elapsed_usec,
		"normal_apply_delta": _counter_delta(_case_before, timed_after),
		"legacy_materialization_delta": _counter_delta(legacy_before, legacy_after),
		"committed_ticks": _committed_ticks, "nonempty_inputs": _nonempty_inputs,
	})
	# Explicit compatibility readers run AFTER the paired normal-event timing.
	# Compare them with a reference consumer configured from the SAME real DTO,
	# without replacing the authority or making any cards/assets/receipt inputs.
	await _verify_explicit_compatibility_reads()


func _legacy_counters() -> Dictionary:
	return _arrangement.call("legacy_track_materialization_performance_snapshot") as Dictionary if _arrangement.has_method("legacy_track_materialization_performance_snapshot") else {}


func _verify_explicit_compatibility_reads() -> void:
	if _case_name != "CANDIDATE":
		return
	var scene: PackedScene = load("res://scenes/ui/CardResolutionTrack.tscn") as PackedScene
	_expect(scene != null, "compatibility reference scene exists")
	if scene == null:
		return
	var reference: Control = scene.instantiate() as Control
	reference.set_script(Reference)
	reference.size = _arrangement.size
	reference.set("compact_public_track", _arrangement.get("compact_public_track"))
	root.add_child(reference)
	await _frames(2)
	var same_state: Dictionary = _arrangement.get("_track_state") as Dictionary
	reference.call("set_track_state", same_state)
	var count_before: int = int(_legacy_counters().get("materialization_count", 0))
	var candidate_debug: Dictionary = _arrangement.call("get_debug_snapshot") as Dictionary
	var reference_debug: Dictionary = reference.call("get_debug_snapshot") as Dictionary
	var old_theater: Dictionary = _arrangement.call("arrangement_debug_snapshot") as Dictionary
	var live_theater: Dictionary = _arrangement.call("presentation_drain_snapshot") as Dictionary
	for key: String in live_theater.keys():
		_expect(live_theater.get(key) == old_theater.get(key), "production live getter preserves exact existing diagnostic value: " + key)
		_expect(typeof(live_theater.get(key)) in [TYPE_INT, TYPE_STRING, TYPE_BOOL], "production live getter remains primitive: " + key)
	_expect(int(_legacy_counters().get("materialization_count", 0)) >= count_before and int(_legacy_counters().get("materialization_count", 0)) <= count_before + 1, "explicit diagnostic read preserves or constructs exactly one current compatibility render as needed")
	for key: String in ["title", "phase", "entry_count", "history_count", "active_count", "queue_count", "next_count", "selected_entry_id", "selected_resolution_id", "selected_slot_ids", "response_action_count"]:
		_expect(candidate_debug.get(key) == reference_debug.get(key), "explicit compatibility " + key + " preserves base rendering contract")
	_expect(not bool(candidate_debug.get("has_private_text", true)), "explicit diagnostic slots remain private-text safe")
	_expect(_legacy_slots_equal(reference), "every explicit compatibility slot has byte-equal current sanitized entry")
	var count_after: int = int(_legacy_counters().get("materialization_count", 0))
	_arrangement.call("get_debug_snapshot")
	_expect(int(_legacy_counters().get("materialization_count", 0)) == count_after, "identical diagnostic read reuses materialized slots")
	# Legacy explicit selection/hover callbacks still operate on current slots.
	var entries: Array = same_state.get("entries", []) as Array
	if not entries.is_empty():
		_arrangement.call("_on_slot_selected", entries[0])
		reference.call("_on_slot_selected", entries[0])
		_expect((_arrangement.call("get_debug_snapshot") as Dictionary).get("selected_slot_ids") == (reference.call("get_debug_snapshot") as Dictionary).get("selected_slot_ids"), "explicit legacy selected slot identities stay equal")
		_arrangement.call("set_hovered_track_action", "public.track.open")
		reference.call("set_hovered_track_action", "public.track.open")
		_expect(str(_arrangement.get("_hovered_track_action")) == str(reference.get("_hovered_track_action")), "explicit legacy hover retains current action identity")
	for rail_name: String in ["history_rail", "active_resolution_slot", "queue_rail", "next_queue_rail"]:
		var rail: Control = _arrangement.get(rail_name) as Control
		_expect(rail != null and not rail.is_visible_in_tree(), "materialized " + rail_name + " remains hidden in Main")
	reference.queue_free()
	await _frames(2)


func _legacy_slots_equal(reference: Control) -> bool:
	for rail_name: String in ["history_rail", "active_resolution_slot", "queue_rail", "next_queue_rail"]:
		var actual: Container = _arrangement.get(rail_name) as Container
		var expected: Container = reference.get(rail_name) as Container
		if actual.get_child_count() != expected.get_child_count():
			return false
		for index: int in range(actual.get_child_count()):
			if var_to_bytes(actual.get_child(index).call("track_entry")) != var_to_bytes(expected.get_child(index).call("track_entry")):
				return false
	return true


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
		"case": _case_name, "stage": stage, "tick": tick, "phase": str(_owner.call("phase")),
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
		"legacy_materialization": _legacy_counters(),
	}
	var count_key: String = stage + ":" + str(tick)
	if _case_name == "REFERENCE":
		_case_authority_entry_counts[count_key] = {"entries": entries.size(), "phase": str(_owner.call("phase"))}
	else:
		var expected: Dictionary = _case_authority_entry_counts.get(count_key, {}) as Dictionary
		_expect(expected.get("entries") == entries.size() and expected.get("phase") == str(_owner.call("phase")), "paired Main authority stage/count agrees: " + stage)
	if _case_name == "CANDIDATE":
		var getter_before: Dictionary = _legacy_counters()
		var drain: Dictionary = _arrangement.call("presentation_drain_snapshot") as Dictionary
		_expect(drain.size() == 11, "production getter exposes exactly eleven existing live values: " + stage)
		_expect(int(_legacy_counters().get("materialization_count", 0)) == int(getter_before.get("materialization_count", 0)), "production getter never materializes diagnostic slots: " + stage)
	var actual_safe: Array = (_arrangement.get("_track_state") as Dictionary).get("entries", []) as Array
	var expected_safe: Dictionary = _arrangement.call("_sanitize_state", {"entries": entries}) as Dictionary
	_expect(var_to_bytes(actual_safe) == var_to_bytes(expected_safe.get("entries", [])), "every official Main event stores complete freshly sanitized input: " + stage)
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
			var field_name: String = str(field) if Reference.RENDER_PROBE_ENTRY_FIELDS.has(field) else "OTHER_FIELD"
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
	print("V076_PUBLIC_ARRANGEMENT_LAZY_COMPAT_V3_MAIN_PAIRED_ROWS|%s" % JSON.stringify({"evidence_class": "FORMAL_MAIN_CURRENT_DTO_COMPONENT_DIAGNOSIS", "natural_gameplay": false, "fluidity_proven": false, "world_hand_asset_injection_count": 0, "receipt_injection_count": 0, "pixel_readback_count": 0, "configuration": {"players": 8, "regions": 16, "seed": 900626424}, "viewport": [TEST_VIEWPORT.x, TEST_VIEWPORT.y], "totals": _case_totals, "rows": _rows}))
	print("V076_PUBLIC_ARRANGEMENT_LAZY_COMPAT_V3_MAIN_PAIRED|status=%s|passed=%d|total=%d|committed_ticks=%d|nonempty_inputs=%d|details=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, _committed_ticks, _nonempty_inputs, JSON.stringify(_failures)])

	quit(0 if _failures.is_empty() else 1)