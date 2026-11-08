extends "res://tests/v076_natural_first_army_joined_plan_transfer_base_v21.gd"
## Direct diagnostic numbers after original post_draw; inputs/clock/ACK unchanged.
const CPU_MARKER := "V076_NATURAL_FIRST_ARMY_JOINED_PLAN_TRANSFER_DELTAS_V22"
const CPU_PARENT_SHA256 := "D6025C3A9C11B90201DE54471BD82E2E93E42013F836D952270B22AB7F724959"
const CPU_SIDECAR := "cpu-attribution-joined-plan-transfer-default-profile0-v22.json"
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

## Each read below is a direct number read from a fixed diagnostic Dictionary.
const CPU_FRAME_FIRST_CAP := 128
const CPU_FRAME_BEFORE_CAP := 8
const CPU_FRAME_TOP_CAP := 8
const CPU_FRAME_OWNER_KEYS: Array[String] = [
	"ai_legacy_acquire", "ai_acquire_native_prepare", "ai_acquire_native_commit",
	"ai_legacy_private_skill", "ai_legacy_observation", "ai_legacy_available", "player_snapshot",
]
const CPU_FRAME_FLOW_KEYS: Array[String] = [
	"runtime_consume", "tick_callback", "projection_observers", "kernel_excluding_tick_callback",
	"tick_private_settle_ready", "tick_private_withdrawal_query", "tick_private_withdrawal_settle",
	"tick_owner_private_ack_emit", "tick_monster_receipt_drain", "tick_kernel_ack",
]
const CPU_FRAME_SCREEN_KEYS: Array[String] = [
	"copy_phase_roster", "track", "assets", "hand", "queue_targets",
	"planet", "history_context", "acceptance", "planet_payload", "planet_embedded_apply", "planet_board_fanout", "planet_combined_flush", "v075_combat_map_sync_total", "v075_combat_map_sync_prepare", "v075_combat_map_sync_signature", "v075_combat_map_sync_set_map",
	"planet_bounded_prepare", "planet_bounded_apply", "planet_bounded_combat_sync",
]
const CPU_FRAME_SOURCE_PINS := {
	"scripts/ui/planet_map_view.gd": "89D6EF9C232CA84D46362E76FFCEDD661BB731259A583D0860A81CE29B587C0D",
	"scripts/ui/planet_board.gd": "24747AE99AE3C83BB58845A015FD5234293F8E8726A909A3E3D625BD48E27841",
	"scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd": "A69C16D54E2C978CCFF4468F459C15D10926AB3869E8FB462313D49E1D3FE734",
	"tests/v076_natural_first_army_joined_plan_transfer_base_v21.gd": "D6025C3A9C11B90201DE54471BD82E2E93E42013F836D952270B22AB7F724959",
	"scripts/v073_runtime/v073_sample_runtime_owner.gd": "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB",
	"scripts/v075_runtime/v075_runtime_owner.gd": "858D63A97E0A7CBC4860EA333AA51147B73BA17B64A5295C3412CC91EF66443B",
	"scripts/v075_runtime/v075_application_flow.gd": "916B9073CD6F68DAE276E9BB54A18D10C2AC4FFFE08DB93C6CA47EF0703CC05E",
	"scripts/ui/v074/v074_sample_game_screen.gd": "0EB38127FEF11651BB45B999417C02B8B6D8E10015A9096C2682EDD5E2D60603",
	"scripts/ui/v075/v075_sample_game_screen.gd": "B468162E9B7CA3C6571AD3598CC715D0C8E72F509DD825D481D0983B28CE95C6",
	"scripts/v07_semantic/v07_unified_card_track_core.gd": "1537FFD8EF9514FF28A50D32CE80976A5A73A55EF370289041DB7DCAC0A75D7D",
	"scripts/v07_semantic/v07_dbg_deck_core.gd": "09A9FE7EF7ADA808EF281F235A248C279036CD532B7D3068501C50E4EA14E50E",
	"scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "BCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86",
}
const CPU_FRAME_MAP_KEYS: Array[String] = [
	"planet_process_total", "planet_base_process", "planet_projection_signature",
	"planet_projection_nodes_immediate", "planet_draw_cpu",
	"planet_sceneized_full_sync", "planet_sceneized_dynamic_sync",
]
const CPU_FRAME_MAP_BOUNDED_COUNT_FIELDS: Array[String] = [
	"_v076_hidden_sceneized_deferral_count", "_v076_fullscreen_hydration_count",
]
const CPU_V18_DEFAULT_FLAGS := {
	"V076_SCREEN_PROJECTION_STEPS": "1",
	"V076_MILITARY_CLAIM_SCOPED_WITHDRAWAL": "1",
	"V076_MILITARY_PROJECTION_CONTINUATION": "1",
	"V076_STATIC_DISTRICT_NODE_REUSE": "0",
	"V076_MAP_MOTION_CPU_PROFILE": "0",
}
var _cpu_planet_bounded_expected := ""
var _cpu_actual_renderer: Dictionary = {}
const CPU_NATIVE_MAP_SCRIPT := preload("res://scripts/ui/planet_map_view.gd")
const CPU_NATIVE_BOARD_SCRIPT := preload("res://scripts/ui/planet_board.gd")
var _cpu_map_profile_expected := false

const CPU_FRAME_COMPLETION_KEYS: Array[String] = [
	"begin_getmission",
	"consume_damage",
	"settlement_identity",
	"unit_lookup",
	"asset_consume",
	"unit_remove",
	"consequence_envelope",
	"consequence_consume",
	"chapter_witness",
	"pending_authorize",
	"pending_witness",
]
const CPU_CLAIM_SCALAR_FIELDS: Array[String] = ["availability_calls", "availability_supported", "availability_fallback", "remove_calls", "remove_supported", "remove_fallback", "removal_successes"]
const CPU_PLAN_SCALAR_FIELDS: Array[String] = [
	"has_sample",
	"plan_sequence",
	"begin_accepted",
	"begin_fallback_required",
	"context_capture_usec",
	"input_freeze_usec",
	"worker_admission_usec",
	"admission_total_usec",
	"begin_call_elapsed_usec",
	"input_bytes",
	"witness_total_usec",
	"witness_max_usec",
	"poll_count",
	"pending_poll_count",
	"final_poll_observed",
	"final_poll_accepted",
	"final_poll_fallback_required",
	"worker_usec",
	"freshness_check_usec",
	"join_and_proof_usec",
	"main_apply_usec",
	"poll_total_usec",
	"final_poll_call_elapsed_usec",
	"poll_call_total_usec",
	"poll_call_max_usec",
	"original_settle_suffix_usec",
	"original_settle_suffix_accepted",
	"suffix_unit_lookup_usec",
	"suffix_asset_consume_usec",
	"suffix_unit_remove_usec",
	"suffix_consequence_consume_usec",
	"suffix_chapter_witness_usec",
	"ready_main_total_usec", "ready_suffix_hold_count", "ready_suffix_resume_count", "ready_suffix_same_frame_count", "ready_poll_main_usec",
]
var _cpu_frame_sources: Dictionary = {}
var _cpu_frame_enabled := true
var _cpu_frame_previous_counts: Array[int] = []
var _cpu_frame_previous_totals: Array[int] = []
var _cpu_frame_previous_post_usec: int = 0
var _cpu_frame_previous_sampler_usec: int = 0
var _cpu_frame_before: Array[Dictionary] = []
var _cpu_frame_first: Array[Dictionary] = []
var _cpu_frame_top: Array[Dictionary] = []
var _cpu_frame_sampler_count: int = 0
var _cpu_frame_sampler_total_usec: int = 0
var _cpu_frame_sampler_max_usec: int = 0
var _cpu_frame_postcue_count: int = 0
var _cpu_frame_regression_count: int = 0
var _cpu_frame_baseline_count: int = 0

var _cpu_completion_available_this_draw := false
var _cpu_completion_unknown_reason := ""
var _cpu_completion_ever_configured := false
var _cpu_completion_previous_observed_post_usec := 0
var _cpu_completion_first_configured_post_stamp_usec := 0
var _cpu_completion_excluded_interval_count := 0
var _cpu_completion_excluded_draw_count := 0
var _cpu_completion_exclusion_window_count := 0
var _cpu_completion_exclusion_windows: Array[Dictionary] = []

func _run() -> void:
	_cpu_planet_bounded_expected = OS.get_environment("V076_TEST_PLANET_BOUNDED_UI_REFRESH_EXPECTED")
	if _cpu_planet_bounded_expected not in ["0", "1"]:
		_cpu_error("explicit planet-bounded OFF/ON expectation required")
	elif OS.get_environment("V076_PLANET_BOUNDED_UI_REFRESH") != _cpu_planet_bounded_expected:
		_cpu_error("planet-bounded actual flag differs from explicit expectation")
	for flag: String in CPU_V18_DEFAULT_FLAGS:
		if OS.get_environment(flag) != str(CPU_V18_DEFAULT_FLAGS[flag]):
			_cpu_error("current launcher default flag differs: " + flag)
	if OS.get_environment("V076_TEST_MAP_MOTION_EXPECTED") != "0" or OS.get_environment("V076_TEST_SINGLE_PAYLOAD_EXPECTED") != "0":
		_cpu_error("default-profile0 pair requires map diagnostic and single payload expected0")
	var actual_method: String = RenderingServer.get_current_rendering_method()
	var actual_driver: String = RenderingServer.get_current_rendering_driver_name()
	_cpu_actual_renderer = {"method": actual_method, "driver": actual_driver}
	if actual_method != "gl_compatibility":
		_cpu_error("actual default rendering method differs: " + actual_method)
	if actual_driver != "opengl3":
		_cpu_error("actual default rendering driver differs: " + actual_driver)
	_cpu_map_profile_expected = OS.get_environment("V076_TEST_MAP_MOTION_EXPECTED") == "1"
	# Pin the diagnostic producers before the parent's original timer/setup.
	for relative: String in CPU_FRAME_SOURCE_PINS:
		var actual: String = FileAccess.get_sha256("res://" + relative).to_upper()
		_cpu_frame_sources[relative] = {"expected": CPU_FRAME_SOURCE_PINS[relative], "actual_before": actual}
		if actual != str(CPU_FRAME_SOURCE_PINS[relative]):
			_cpu_error("fixed counter source differs before original timing: " + relative)
	await super._run()

func _fa_on_post_draw() -> void:
	var observing: bool = _fa_observing
	# Original clock, row FIFO, threshold/max and original observer cost first.
	super._fa_on_post_draw()
	if not observing or not _cpu_frame_enabled:
		return
	var sampler_started: int = Time.get_ticks_usec()
	var post_usec: int = _fa_last_post_usec
	_cpu_completion_available_this_draw = false
	_cpu_completion_unknown_reason = ""
	var counts: Array[int] = []
	var totals: Array[int] = []
	if not is_instance_valid(_runtime) or not is_instance_valid(_flow) or not is_instance_valid(_screen):
		_cpu_frame_enabled = false
		_cpu_error("fixed frame counter producers unavailable")
	elif not _cpu_frame_read(_runtime.get("_combat_projection_performance"), CPU_FRAME_OWNER_KEYS, "owner", counts, totals):
		_cpu_frame_enabled = false
	elif not _cpu_frame_read(_flow.get("_combat_frame_performance"), CPU_FRAME_FLOW_KEYS, "flow", counts, totals):
		_cpu_frame_enabled = false
	elif not _cpu_frame_read(_screen.get("_v076_projection_section_timings"), CPU_FRAME_SCREEN_KEYS, "screen", counts, totals):
		_cpu_frame_enabled = false
	elif not _cpu_completion_frame_read(counts, totals):
		_cpu_frame_enabled = false
	elif _cpu_completion_available_this_draw and not _cpu_map_frame_read(counts, totals):
		_cpu_frame_enabled = false
	if _cpu_frame_enabled:
		if not _cpu_completion_available_this_draw:
			# Legitimate pre-NewGame absence is unknown, never an all-zero delta.
			_cpu_completion_note_excluded(post_usec, _cpu_completion_unknown_reason)
			_cpu_frame_previous_counts = []
			_cpu_frame_previous_totals = []
			_cpu_frame_previous_post_usec = 0
		else:
			if _cpu_frame_previous_post_usec == 0:
				_cpu_frame_baseline_count += 1
				if _cpu_completion_first_configured_post_stamp_usec == 0:
					_cpu_completion_first_configured_post_stamp_usec = post_usec
				if _cpu_completion_previous_observed_post_usec > 0:
					_cpu_completion_note_excluded(post_usec, "fresh_configured_baseline")
			else:
				var delta_counts: Array[int] = []
				var delta_usec: Array[int] = []
				var regressed: Array[int] = []
				for index: int in range(counts.size()):
					var dc: int = counts[index] - _cpu_frame_previous_counts[index]
					var du: int = totals[index] - _cpu_frame_previous_totals[index]
					delta_counts.append(dc)
					delta_usec.append(du)
					if dc < 0 or du < 0:
						regressed.append(index)
				if not regressed.is_empty():
					_cpu_frame_regression_count += 1
				var contains_cue: bool = _fa_cue_usec > 0 and _cpu_frame_previous_post_usec < _fa_cue_usec and _fa_cue_usec <= post_usec
				var row: Dictionary = {
					"post_draw_usec": post_usec, "previous_post_draw_usec": _cpu_frame_previous_post_usec,
					"interval_usec": post_usec - _cpu_frame_previous_post_usec,
					"process_frame": Engine.get_process_frames(), "frames_drawn": Engine.get_frames_drawn(),
					"count_delta": delta_counts, "total_usec_delta": delta_usec,
					"regressed_columns": regressed, "delta_valid": regressed.is_empty(),
					"previous_cpu_sampler_usec_in_interval": _cpu_frame_previous_sampler_usec,
					"contains_first_cue": contains_cue,
					"completion_counter_delta_available": true,
				}
				if contains_cue:
					row["previous_post_to_cue_usec"] = _fa_cue_usec - _cpu_frame_previous_post_usec
					row["cue_to_post_usec"] = post_usec - _fa_cue_usec
				if _fa_cue_usec == 0:
					_cpu_frame_before.append(row)
					if _cpu_frame_before.size() > CPU_FRAME_BEFORE_CAP:
						_cpu_frame_before.pop_front()
				else:
					_cpu_frame_postcue_count += 1
					if _cpu_frame_first.size() < CPU_FRAME_FIRST_CAP:
						_cpu_frame_first.append(row)
					_cpu_frame_keep_top(row)
			_cpu_frame_previous_counts = counts
			_cpu_frame_previous_totals = totals
			_cpu_frame_previous_post_usec = post_usec
	_cpu_completion_previous_observed_post_usec = post_usec
	var sampler_usec: int = Time.get_ticks_usec() - sampler_started
	_cpu_frame_previous_sampler_usec = sampler_usec
	_cpu_frame_sampler_count += 1
	_cpu_frame_sampler_total_usec += sampler_usec
	_cpu_frame_sampler_max_usec = maxi(_cpu_frame_sampler_max_usec, sampler_usec)

func _cpu_completion_frame_read(counts: Array[int], totals: Array[int]) -> bool:
	var completion_owner: Object = _flow.get("_v076_private_direct_action_owner") as Object
	if not is_instance_valid(completion_owner):
		if _cpu_completion_ever_configured:
			_cpu_error("configured completion producer disappeared")
			return false
		_cpu_completion_unknown_reason = "producer_not_yet_created"
		return true
	var configured: Variant = completion_owner.get("_configured")
	if typeof(configured) != TYPE_BOOL:
		_cpu_error("completion producer configured scalar invalid")
		return false
	if not bool(configured):
		if _cpu_completion_ever_configured:
			_cpu_error("configured completion producer became unconfigured")
			return false
		_cpu_completion_unknown_reason = "producer_not_yet_configured"
		return true
	if not _cpu_frame_read(completion_owner.get("_private_completion_stage_performance"), CPU_FRAME_COMPLETION_KEYS, "input_owner", counts, totals):
		return false
	_cpu_completion_available_this_draw = true
	_cpu_completion_ever_configured = true
	return true

func _cpu_map_frame_read(counts: Array[int], totals: Array[int]) -> bool:
	# Only runs after the real completion producer has been configured.
	# Bound native Nodes and fixed primitive Dictionaries; no getter/clone.
	var board: Object = _screen.get("_planet_board") as Object
	if not is_instance_valid(board) or board.get_script() != CPU_NATIVE_BOARD_SCRIPT:
		_cpu_error("configured native planet Board missing")
		return false
	var embedded: Object = board.get("embedded_map_view") as Object
	var fullscreen: Object = board.get("_fullscreen_map_target") as Object
	if not is_instance_valid(embedded) or not is_instance_valid(fullscreen) or embedded == fullscreen:
		_cpu_error("configured distinct embedded/fullscreen map Nodes missing")
		return false
	if not _cpu_bound_map_read(embedded, "map_embedded", counts, totals):
		return false
	return _cpu_bound_map_read(fullscreen, "map_fullscreen", counts, totals)

func _cpu_bound_map_read(target: Object, label: String, counts: Array[int], totals: Array[int]) -> bool:
	if target.get_script() != CPU_NATIVE_MAP_SCRIPT:
		_cpu_error(label + " is not exact native map Script")
		return false
	var enabled: Variant = target.get("_v076_motion_cpu_profile_enabled")
	if typeof(enabled) != TYPE_BOOL or bool(enabled) != _cpu_map_profile_expected:
		_cpu_error(label + " map-motion diagnostic flag differs")
		return false
	if not _cpu_frame_read(target.get("_v076_motion_cpu_profile"), CPU_FRAME_MAP_KEYS, label, counts, totals):
		return false
	# Count-only operational fields exist with either OFF or ON and profile0.
	# total_usec is explicitly zero because these fields do not measure time.
	for field: String in CPU_FRAME_MAP_BOUNDED_COUNT_FIELDS:
		var value: Variant = target.get(field)
		if typeof(value) != TYPE_INT or int(value) < 0:
			_cpu_error(label + "." + field + " fixed count-only field invalid")
			return false
		counts.append(int(value))
		totals.append(0)
	return true

func _cpu_completion_note_excluded(post_usec: int, reason: String) -> void:
	_cpu_completion_excluded_draw_count += 1
	var has_interval: bool = _cpu_completion_previous_observed_post_usec > 0
	if has_interval:
		_cpu_completion_excluded_interval_count += 1
	if _cpu_completion_exclusion_windows.is_empty() or str(_cpu_completion_exclusion_windows.back()["reason"]) != reason:
		_cpu_completion_exclusion_window_count += 1
		_cpu_completion_exclusion_windows.append({
			"reason": reason, "first_post_draw_usec": post_usec, "last_post_draw_usec": post_usec,
			"previous_post_draw_usec": _cpu_completion_previous_observed_post_usec,
			"draw_count": 1, "excluded_interval_count": 1 if has_interval else 0,
		})
		if _cpu_completion_exclusion_windows.size() > CPU_FRAME_BEFORE_CAP:
			_cpu_completion_exclusion_windows.pop_front()
	else:
		var window: Dictionary = _cpu_completion_exclusion_windows.back()
		window["last_post_draw_usec"] = post_usec
		window["draw_count"] = int(window["draw_count"]) + 1
		window["excluded_interval_count"] = int(window["excluded_interval_count"]) + (1 if has_interval else 0)

func _cpu_frame_read(value: Variant, keys: Array[String], label: String, counts: Array[int], totals: Array[int]) -> bool:
	if not value is Dictionary:
		_cpu_error(label + " fixed frame counter container missing")
		return false
	var data: Dictionary = value as Dictionary
	for key: String in keys:
		# These existing nested diagnostics are created by the first map apply.
		# Before that event, a missing row denotes exactly zero invocations.
		if label == "screen" and key in ["planet_payload", "planet_embedded_apply", "planet_board_fanout", "planet_combined_flush", "v075_combat_map_sync_total", "v075_combat_map_sync_prepare", "v075_combat_map_sync_signature", "v075_combat_map_sync_set_map", "planet_bounded_prepare", "planet_bounded_apply", "planet_bounded_combat_sync"] and not data.has(key):
			counts.append(0)
			totals.append(0)
			continue
		if not data.has(key) or not data[key] is Dictionary:
			_cpu_error(label + "." + key + " fixed frame row missing")
			return false
		var row: Dictionary = data[key] as Dictionary
		if not row.has("count") or not row.has("total_usec") or typeof(row["count"]) != TYPE_INT or typeof(row["total_usec"]) != TYPE_INT or int(row["count"]) < 0 or int(row["total_usec"]) < 0:
			_cpu_error(label + "." + key + " frame counters not nonnegative ints")
			return false
		counts.append(row["count"])
		totals.append(row["total_usec"])
	return true

func _cpu_frame_lower_priority(left: Dictionary, right: Dictionary) -> bool:
	if int(left["interval_usec"]) != int(right["interval_usec"]):
		return int(left["interval_usec"]) < int(right["interval_usec"])
	# Equal intervals keep the earlier actual draw deterministically.
	return int(left["post_draw_usec"]) > int(right["post_draw_usec"])

func _cpu_frame_keep_top(row: Dictionary) -> void:
	if _cpu_frame_top.size() < CPU_FRAME_TOP_CAP:
		_cpu_frame_top.append(row)
		var index: int = _cpu_frame_top.size() - 1
		while index > 0:
			var parent: int = (index - 1) / 2
			if not _cpu_frame_lower_priority(_cpu_frame_top[index], _cpu_frame_top[parent]):
				break
			var swapped: Dictionary = _cpu_frame_top[parent]
			_cpu_frame_top[parent] = _cpu_frame_top[index]
			_cpu_frame_top[index] = swapped
			index = parent
		return
	if not _cpu_frame_lower_priority(_cpu_frame_top[0], row):
		return
	_cpu_frame_top[0] = row
	var index: int = 0
	while true:
		var left: int = index * 2 + 1
		if left >= _cpu_frame_top.size():
			break
		var selected: int = left
		var right: int = left + 1
		if right < _cpu_frame_top.size() and _cpu_frame_lower_priority(_cpu_frame_top[right], _cpu_frame_top[left]):
			selected = right
		if not _cpu_frame_lower_priority(_cpu_frame_top[selected], _cpu_frame_top[index]):
			break
		var swapped: Dictionary = _cpu_frame_top[index]
		_cpu_frame_top[index] = _cpu_frame_top[selected]
		_cpu_frame_top[selected] = swapped
		index = selected

func _cpu_frame_report_after_timing() -> Dictionary:
	var columns: Array[String] = []
	for key: String in CPU_FRAME_OWNER_KEYS:
		columns.append("owner." + key)
	for key: String in CPU_FRAME_FLOW_KEYS:
		columns.append("flow." + key)
	for key: String in CPU_FRAME_SCREEN_KEYS:
		columns.append("screen." + key)
	for key: String in CPU_FRAME_COMPLETION_KEYS:
		columns.append("input_owner." + key)
	for label: String in ["map_embedded", "map_fullscreen"]:
		for key: String in CPU_FRAME_MAP_KEYS:
			columns.append(label + "." + key)
		for field: String in CPU_FRAME_MAP_BOUNDED_COUNT_FIELDS:
			columns.append(label + "." + field)
	for relative: String in CPU_FRAME_SOURCE_PINS:
		var actual: String = FileAccess.get_sha256("res://" + relative).to_upper()
		(_cpu_frame_sources[relative] as Dictionary)["actual_after"] = actual
		if actual != str(CPU_FRAME_SOURCE_PINS[relative]):
			_cpu_error("fixed counter source differs after timing: " + relative)
	return {
		"schema": "V076PostDrawPrimitiveCounterDeltaV7", "columns": columns,
		"source_pins_before_after": _cpu_frame_sources,
		"pre_cue_last8_intervals": _cpu_frame_before,
		"first_postcue_intervals": _cpu_frame_first,
		"top8_all_postcue_intervals_min_heap": _cpu_frame_top,
		"postcue_intervals_observed": _cpu_frame_postcue_count,
		"postcue_first_rows_omitted": maxi(0, _cpu_frame_postcue_count - _cpu_frame_first.size()),
		"first_rows_cap": CPU_FRAME_FIRST_CAP, "pre_cue_cap": CPU_FRAME_BEFORE_CAP, "top_cap": CPU_FRAME_TOP_CAP,
		"baseline_draws_without_delta": _cpu_frame_baseline_count,
		"completion_excluded_interval_count": _cpu_completion_excluded_interval_count,
		"completion_excluded_draw_count": _cpu_completion_excluded_draw_count,
		"completion_first_configured_post_stamp_usec": _cpu_completion_first_configured_post_stamp_usec,
		"completion_unavailable_windows_last8": _cpu_completion_exclusion_windows,
		"completion_unavailable_windows_omitted": maxi(0, _cpu_completion_exclusion_window_count - _cpu_completion_exclusion_windows.size()),
		"completion_availability_scope": "Before actual producer creation/configuration, full-column deltas are excluded and baseline is reset. First configured draw establishes a fresh full baseline; no interval crosses the unknown region. Parent original draw clock/threshold/FIFO still run. A producer disappearing or becoming unconfigured after valid configuration fails CPU attribution.",
		"counter_regression_intervals": _cpu_frame_regression_count,
		"sampler_count": _cpu_frame_sampler_count, "sampler_total_usec": _cpu_frame_sampler_total_usec,
		"sampler_max_usec": _cpu_frame_sampler_max_usec, "sampler_last_usec": _cpu_frame_previous_sampler_usec,
		"no_perframe_getter_or_dictionary_clone": true, "no_perframe_authority_or_debug_snapshot_getters": true,
		"no_perframe_diagnostic_counter_reads": false, "pixels": 0,
		"count_only_columns": ["map_embedded._v076_hidden_sceneized_deferral_count", "map_embedded._v076_fullscreen_hydration_count", "map_fullscreen._v076_hidden_sceneized_deferral_count", "map_fullscreen._v076_fullscreen_hydration_count"],
		"count_only_total_usec_is_not_measured": true,
		"map_motion_diagnostic_timer_enabled": _cpu_map_profile_expected,
		"map_motion_timer_zero_when_disabled_is_not_cpu_absence": true,
		"scope": "Each delta is between numeric reads after adjacent original post_draw stamps. The previous sampler cost belongs to the next actual interval. Counters measure synchronous call elapsed, may nest and may cross boundaries. Deltas identify completed calls in an interval, not the cause of every wall microsecond. First cue split includes production before publication; never infer UI causality from the post-cue slice. Signed regressions are retained and marked invalid, then current numbers become the next baseline.",
	}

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


func _cpu_static_reuse_after_timing() -> Dictionary:
	var result: Dictionary = {}
	if not is_instance_valid(_screen):
		if _failures.is_empty():
			_cpu_error("static reuse after-timing formal Screen missing")
		return {"available": false, "reason": "formal_screen_not_created"}
	var board: Object = _screen.get("_planet_board") as Object
	if not is_instance_valid(board) or board.get_script() != CPU_NATIVE_BOARD_SCRIPT:
		_cpu_error("static reuse after-timing exact native Board missing")
		return {"available": false, "reason": "exact_native_board_unavailable"}
	for binding: Array in [["embedded", "embedded_map_view"], ["fullscreen", "_fullscreen_map_target"]]:
		var target: Object = board.get(str(binding[1])) as Object
		if not is_instance_valid(target) or target.get_script() != CPU_NATIVE_MAP_SCRIPT:
			_cpu_error("static reuse after-timing exact native Map missing")
			return {"available": false, "reason": "exact_native_map_unavailable"}
		var fields: Dictionary = {}
		for field: String in ["_v076_static_district_reuse_full_hit_count", "_v076_static_district_reused_node_count", "_v076_static_district_reuse_fallback_count"]:
			var value: Variant = target.get(field)
			if typeof(value) != TYPE_INT or int(value) < 0:
				_cpu_error("static reuse fixed primitive missing: " + field)
				return {}
			fields[field] = value
		result[str(binding[0])] = fields
	return result

func _cpu_planet_bounded_after_timing() -> Dictionary:
	var result: Dictionary = {}
	if not is_instance_valid(_screen):
		if _failures.is_empty():
			_cpu_error("planet-bounded after-timing formal Screen missing")
		return {"available": false, "reason": "formal_screen_not_created"}
	var board: Object = _screen.get("_planet_board") as Object
	if not is_instance_valid(board) or board.get_script() != CPU_NATIVE_BOARD_SCRIPT:
		_cpu_error("planet-bounded after-timing native Board missing")
		return {"available": false, "reason": "exact_native_board_unavailable"}
	for binding: Array in [["embedded", "embedded_map_view"], ["fullscreen", "_fullscreen_map_target"]]:
		var target: Object = board.get(str(binding[1])) as Object
		if not is_instance_valid(target) or target.get_script() != CPU_NATIVE_MAP_SCRIPT:
			_cpu_error("planet-bounded after-timing exact Map missing")
			return {}
		var dirty: Variant = target.get("_v076_hidden_sceneized_dirty")
		if typeof(dirty) != TYPE_BOOL:
			_cpu_error("planet-bounded after-timing dirty scalar invalid")
			return {}
		var fields: Dictionary = {"hidden_sceneized_dirty": dirty}
		for field: String in CPU_FRAME_MAP_BOUNDED_COUNT_FIELDS:
			var value: Variant = target.get(field)
			if typeof(value) != TYPE_INT or int(value) < 0:
				_cpu_error("planet-bounded after-timing count-only field invalid: " + field)
				return {}
			fields[field] = value
		result[str(binding[0])] = fields
	return result

func _cpu_export_after_timing(stopped_usec: int) -> void:
	if not _capture_root.is_absolute_path() or not _capture_root.to_lower().begins_with("e:/spacesyndicatedata/evidence/"):
		_cpu_error("sidecar requires inherited guarded E evidence root")
		return
	var actual_parent: String = FileAccess.get_sha256("res://tests/v076_natural_first_army_joined_plan_transfer_base_v21.gd").to_upper()
	if actual_parent != CPU_PARENT_SHA256:
		_cpu_error("inherited timing/input parent source differs")
	var collected_started: int = Time.get_ticks_usec()
	var owner_rows: Dictionary = {}
	var flow_rows: Dictionary = {}
	var track_rows: Dictionary = {}
	var checkpoint_rows: Dictionary = {}
	var dbg_rows: Dictionary = {}
	var dbg_epoch_rows: Dictionary = {}
	var completion_rows: Dictionary = {}
	var private_plan_flat: Dictionary = {}
	var claim_metrics: Dictionary = {}
	var completion_available_after_timing := false
	var owner_ai_scalar: Dictionary = {}
	var owner_ai_stage_usec: Dictionary = {}
	var flow_ai_scalar: Dictionary = {}
	var flow_last_completed_scalar: Dictionary = {}
	if not is_instance_valid(_runtime) or not is_instance_valid(_flow):
		_cpu_error("formal Main Owner/Flow unavailable")
	else:
		# Direct fixed primitive field: avoids Owner's DBG/adapter/Track ProfileMerge.
		owner_rows = _cpu_rows(_runtime.get("_combat_projection_performance"), "owner")
		if not _runtime.has_method("v076_claim_scoped_withdrawal_metrics_snapshot_v1"):
			_cpu_error("fixed claim-scoped metrics getter unavailable after timing")
		else:
			var claim_packet: Variant = _runtime.call("v076_claim_scoped_withdrawal_metrics_snapshot_v1")
			if not claim_packet is Dictionary or (claim_packet as Dictionary).size() != 7:
				_cpu_error("claim-scoped metrics package is not exact7 fields")
			else:
				claim_metrics = _cpu_optional_ints(claim_packet, CPU_CLAIM_SCALAR_FIELDS, "claim_scoped_withdrawal")
				if claim_metrics.size() != 7:
					_cpu_error("claim-scoped metrics missing exact7 integer fields")
		flow_rows = _cpu_getter(_flow, "combat_frame_performance_snapshot", "flow")
		var completion_owner: Object = _flow.get("_v076_private_direct_action_owner") as Object
		if not is_instance_valid(completion_owner):
			_cpu_error("fixed completion counter producer unavailable after timing")
		else:
			var completion_configured: Variant = completion_owner.get("_configured")
			if typeof(completion_configured) != TYPE_BOOL:
				_cpu_error("completion configured scalar invalid after timing")
			elif not bool(completion_configured):
				if _cpu_completion_ever_configured:
					_cpu_error("configured completion producer became unconfigured after last draw")
			else:
				completion_available_after_timing = true
				completion_rows = _cpu_rows(completion_owner.get("_private_completion_stage_performance"), "input_owner")
				if not completion_owner.has_method("private_damage_plan_performance_snapshot"):
					_cpu_error("existing privatePlan getter unavailable after timing")
				else:
					# One existing flat packet after all original observation timing stops.
					var packet: Variant = completion_owner.call("private_damage_plan_performance_snapshot")
					if not packet is Dictionary or (packet as Dictionary).size() > 48:
						_cpu_error("privatePlan flat packet invalid after timing")
					else:
						private_plan_flat = _cpu_optional_ints(packet, CPU_PLAN_SCALAR_FIELDS, "latest_unbound_private_plan")
						var schema: Variant = (packet as Dictionary).get("schema")
						if typeof(schema) != TYPE_STRING or (schema as String).length() > 80:
							_cpu_error("privatePlan schema is not bounded String")
						else:
							private_plan_flat["schema"] = schema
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
				# AFTER timing only: one fixed primitive epoch diagnostic per real deck.
				var deck: Object = decks[actor] as Object
				var epoch_value: Variant = deck.get("_native_owned_ready_epoch")
				if deck.get_script() != load("res://scripts/v07_semantic/v07_dbg_deck_core.gd") \
						or not epoch_value is Callable or not (epoch_value as Callable).is_valid():
					_cpu_error("actual native DBG epoch unavailable: " + actor)
				else:
					var epoch_metrics: Variant = (epoch_value as Callable).call("metrics")
					var selected := _cpu_optional_ints(epoch_metrics, ["ready_calls", "cache_hits",
						"complete_misses", "invalidations", "fallbacks", "core_fp_hits",
						"core_fp_computations", "state_fp_hits", "state_fp_computations",
						"hash_active_fallbacks", "readiness_during_hash_mutation"], "dbg_epoch." + actor)
					if not epoch_metrics is Dictionary or typeof((epoch_metrics as Dictionary).get("enabled")) != TYPE_BOOL:
						_cpu_error("actual native DBG epoch enabled type unavailable: " + actor)
					else:
						selected["enabled"] = (epoch_metrics as Dictionary)["enabled"]
						dbg_epoch_rows[actor] = selected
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
	var planet_bounded_after_timing: Dictionary = _cpu_planet_bounded_after_timing()
	var frame_report: Dictionary = _cpu_frame_report_after_timing()
	var collector_usec: int = Time.get_ticks_usec() - collected_started
	var report: Dictionary = {
		"schema": "V076FirstArmyPlanetBoundedDefaultProfile0CpuAttributionV9",
		"status": "PASS" if _cpu_export_errors.is_empty() else "FAIL",
		"errors": _cpu_export_errors.duplicate(),
		"sampling_scope": "Cumulative counters read once after inherited draw timing stops. Lifetime maxima and last-completed phases do not attribute a particular301ms frame. Timing ranges can nest; do not sum parents with children.",
		"measurement_stopped_usec": stopped_usec, "counter_collection_usec_outside_timing": collector_usec,
		"map_motion_expected": OS.get_environment("V076_TEST_MAP_MOTION_EXPECTED"), "map_motion_actual": OS.get_environment("V076_MAP_MOTION_CPU_PROFILE"), "single_payload_expected": OS.get_environment("V076_TEST_SINGLE_PAYLOAD_EXPECTED"), "single_payload_actual": OS.get_environment("V076_SINGLE_EMBEDDED_PLANET_PAYLOAD"),
		"pixels": 0, "new_rules_inputs": 0, "perframe_authority_or_debug_reads_added": 0,
		"perframe_profile_or_counter_reads_added": 1, "test_calls_tick_or_dispatch_added": 0,
		"counter_row_cap": CPU_COUNTER_ROW_CAP, "actor_cap": CPU_ACTOR_CAP, "byte_limit": CPU_BYTE_LIMIT,
		"inherited_parent_sha256_expected": CPU_PARENT_SHA256, "inherited_parent_sha256_actual": actual_parent,
		"fixed_paths": {
			"owner": "_runtime._combat_projection_performance (four ints per row; no ProfileMerge)",
			"map_embedded": "_screen._planet_board.embedded_map_view._v076_motion_cpu_profile (seven fixed primitive rows after configured)",
			"map_fullscreen": "_screen._planet_board._fullscreen_map_target._v076_motion_cpu_profile (seven fixed primitive rows; hidden delivery retained)",
			"claim_scoped_withdrawal": "one Owner.v076_claim_scoped_withdrawal_metrics_snapshot_v1() exact7 int package only after timing stops",
			"flow": "_flow.combat_frame_performance_snapshot()",
			"input_owner": "_flow._v076_private_direct_action_owner._private_completion_stage_performance (eleven fixed rows; direct numbers each post_draw)",
			"private_plan_latest_unbound": "one private_damage_plan_performance_snapshot() only after timing stops; no submission/tick identity",
			"track": "_runtime._track_core.acquisition_operation_performance_snapshot()",
			"dbg_by_player": "_runtime._dbg_by_player[actor].resolution_operation_performance_snapshot()",
			"primitive_acquire_checkpoint": "_runtime._track_port.v076_actor_checkpoint_capture_performance_snapshot()",
			"owner_ai_scalar": "_runtime._v076_ai_pending_state.cpu_usec / stage_elapsed (selected ints only)",
			"flow_ai_scalar": "_flow._v076_ai_pending_cpu_usec / _v076_ai_pending_max_step_usec / _v076_ai_pending_step_count",
			"flow_last_completed_scalar": "_flow._v076_ai_last_pending_tick_performance (selected CPU/wall/count ints only)",
		},
		"frame_deltas": frame_report,
		"planet_bounded_expected": _cpu_planet_bounded_expected,
		"planet_bounded_actual": OS.get_environment("V076_PLANET_BOUNDED_UI_REFRESH"),
		"planet_bounded_after_timing": planet_bounded_after_timing,
		"current_default_execution_flags_verified": CPU_V18_DEFAULT_FLAGS,
		"default_pair_renderer": "gl_compatibility/opengl3",
		"actual_renderer": _cpu_actual_renderer,
		"renderer_validation_source": "RenderingServer current method/driver getters before original timer; OS commandline residual is not checked",
		"map_motion_profile_difference_from_default": false,
		"screen_section_timers_active_with_default_profile0": true,
		"production_diagnostic_snapshot_reads_zero_claimed": false,
		"static_reuse_actual": OS.get_environment("V076_STATIC_DISTRICT_NODE_REUSE"),
		"static_reuse_after_timing": _cpu_static_reuse_after_timing(),
		"owner": owner_rows, "flow": flow_rows, "track": track_rows,
		"dbg_by_player": dbg_rows, "primitive_acquire_checkpoint": checkpoint_rows,
		"dbg_ready_epochs_after_timing": dbg_epoch_rows,
		"input_owner": completion_rows, "private_plan_latest_unbound": private_plan_flat,
		"completion_counter_available_after_timing": completion_available_after_timing,
		"claim_scoped_withdrawal_metrics": claim_metrics,
		"private_plan_sample_bound_to_cue_or_submission": false,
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
