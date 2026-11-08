extends "res://tests/v076_natural_battle_feedback_capture.gd"

## Bounded, opt-in diagnostic driver. Read only existing primitive CPU counters;
## do not call debug/authority snapshots, introduce production polling, or pixels.
const FRAME_FLOW_KEYS := [
	"kernel_advance", "kernel_excluding_tick_callback", "tick_callback",
	"runtime_consume", "projection_observers", "projection_fifo_prefetch",
	"projection_fifo_poll", "projection_snapshot_copy", "projection_fifo_tail",
	"composition_debug_snapshot", "composition_debug_snapshot_during_projection",
	"tick_private_settle_ready", "tick_private_withdrawal_query",
	"tick_private_withdrawal_settle", "tick_owner_private_ack_emit", "tick_kernel_ack",
	"kernel_qualification", "pacing_observer_refresh", "tick_monster_receipt_drain",
	"composition_runtime_debug_source_during_projection",
]
const FRAME_OWNER_KEYS := [
	"canonical_player_projection", "canonical_track_source", "canonical_dbg_source",
	"canonical_asset_source", "canonical_batch_source", "canonical_facility_source",
	"player_snapshot", "player_snapshot_public_history_scan_hash",
	"player_snapshot_copy_history_and_privacy_scan", "local_state_emit",
	"canonical_asset_batch_source", "submission_asset_affordability",
	"player_snapshot_cache_hit", "player_snapshot_cache_miss", "player_snapshot_super",
	"player_snapshot_post_super_before_combat", "player_snapshot_private_facts",
	"player_snapshot_projection_authority", "player_snapshot_projection_adapter",
	"local_state_emit_excluding_player_snapshot", "projection_tail_main_capture",
	"consume_committed_tick_total", "consume_phase_submission", "consume_phase_resolving",
	"consume_phase_maintenance", "consume_phase_terminal_draining",
	"ai_legacy_queue_total", "ai_legacy_acquire", "ai_legacy_observation_witness",
	"ai_legacy_available", "ai_legacy_lock", "ai_legacy_queue_commit",
	"resolve_total", "resolve_checkpoint", "resolve_domain_effect",
	"resolve_presentation_receipts", "resolve_publish_or_boundary",
]
const FRAME_SCREEN_KEYS := [
	"v075_combat_map_sync_total", "v075_combat_map_sync_prepare",
	"v075_combat_map_sync_signature", "v075_combat_map_sync_set_map",
]
var _frame_profile_prior: Dictionary = {}
var _frame_profile_long_rows: Array[Dictionary] = []
var _frame_profile_omissions := 0
var _frame_profile_reads := 0
var _frame_profile_cpu_total_usec := 0
var _frame_profile_cpu_max_usec := 0


func _bf_on_post_draw() -> void:
	var live := _bf_timing_live
	var previous_post := _bf_last_post_usec
	var now := Time.get_ticks_usec()
	super._bf_on_post_draw()
	if not live or not is_instance_valid(_flow) or not is_instance_valid(_runtime):
		return
	var began := Time.get_ticks_usec()
	var flow_profile := _flow.get("_combat_frame_performance") as Dictionary
	var owner_profile := _runtime.get("_combat_projection_performance") as Dictionary
	# V074's inherited recorder creates these four V075 rows with the same
	# count/total_usec/last_usec shape. Read the actual dictionary, no accessor.
	var screen_profile: Dictionary = _screen.get("_v076_projection_section_timings") as Dictionary if is_instance_valid(_screen) else {}
	var changed: Dictionary = {}
	for group in ["flow", "owner", "screen"]:
		var keys: Array = FRAME_FLOW_KEYS if group == "flow" else (FRAME_OWNER_KEYS if group == "owner" else FRAME_SCREEN_KEYS)
		var profile: Dictionary = flow_profile if group == "flow" else (owner_profile if group == "owner" else screen_profile)
		for section: String in keys:
			if not profile.has(section):
				continue
			var cumulative := profile[section] as Dictionary
			var name: String = str(group) + "." + section
			var current_count := int(cumulative.get("count", 0))
			var current_total := int(cumulative.get("total_usec", 0))
			if _frame_profile_prior.has(name) and _bf_confirm_usec > 0:
				var prior := _frame_profile_prior[name] as Dictionary
				var delta_count := current_count - int(prior["count"])
				var delta_usec := current_total - int(prior["total_usec"])
				if delta_count > 0 or delta_usec > 0:
					changed[name] = {"delta_count": delta_count, "delta_total_usec": delta_usec,
						"last_usec": int(cumulative.get("last_usec", 0))}
			_frame_profile_prior[name] = {"count": current_count, "total_usec": current_total}
	if _bf_confirm_usec > 0 and previous_post > 0 and now - previous_post > 100000:
		if _frame_profile_long_rows.size() < 32:
			_frame_profile_long_rows.append({
				"post_usec": now, "previous_post_usec": previous_post,
				"gap_usec": now - previous_post, "pre_draw_usec": _bf_last_pre_usec,
				"frame": Engine.get_process_frames(), "drawn": Engine.get_frames_drawn(),
				"cue_seen": _bf_cue_usec > 0, "finish_seen": _bf_finish_usec > 0,
				"primitive_section_deltas": changed,
				"sections_may_be_nested_do_not_sum": true,
			})
		else:
			_frame_profile_omissions += 1
	var cost := Time.get_ticks_usec() - began
	_frame_profile_reads += 1
	_frame_profile_cpu_total_usec += cost
	_frame_profile_cpu_max_usec = maxi(_frame_profile_cpu_max_usec, cost)


func _finish() -> void:
	if not _finished:
		var report := {
			"schema": "V076BattleLongDrawExistingCounterDeltasV1",
			"main_scene": _bf_main,
			"actual_diagnostic_driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"actual_base_driver_sha256": FileAccess.get_sha256("res://tests/v076_natural_battle_feedback_capture.gd"),
			"scope": "normal confirm through actual animation finish plus four seconds",
			"long_draw_rows": _frame_profile_long_rows,
			"retained_long_draw_row_limit": 32, "omitted_long_draw_rows": _frame_profile_omissions,
			"primitive_observer_reads": _frame_profile_reads,
			"primitive_observer_total_usec": _frame_profile_cpu_total_usec,
			"primitive_observer_max_usec": _frame_profile_cpu_max_usec,
			"reads_only_existing_count_total_last": true,
			"primitive_profile_sources": {
				"flow": "_combat_frame_performance",
				"owner": "_combat_projection_performance",
				"screen": "_v076_projection_section_timings",
			},
			"screen_counter_shape": "count,total_usec,last_usec; direct identity mapping; max_usec not read",
			"whole_authority_or_debug_snapshots_built": 0,
			"sections_may_be_nested_do_not_sum": true,
			"pixels_requested": _bf_pixels,
			"production_files_modified": false, "performance_acceptance": false,
			"each_file_max_bytes": MAX_REPORT_BYTES,
			"byte_limit_omitted_long_draw_rows": 0,
			"byte_limit_retention_policy": "retain_largest_gaps_preserve_original_order",
		}
		# Report fitting happens only at final persistence, never per render.
		# Keep the largest captured gaps if many changed fixed keys exceed the
		# existing 192 KiB evidence cap; omissions remain explicit in the report.
		while JSON.stringify(report, "\t").to_utf8_buffer().size() + 1 > MAX_REPORT_BYTES and not _frame_profile_long_rows.is_empty():
			var smallest_index := 0
			for index in range(1, _frame_profile_long_rows.size()):
				if int(_frame_profile_long_rows[index]["gap_usec"]) < int(_frame_profile_long_rows[smallest_index]["gap_usec"]):
					smallest_index = index
			_frame_profile_long_rows.remove_at(smallest_index)
			report["omitted_long_draw_rows"] = int(report["omitted_long_draw_rows"]) + 1
			report["byte_limit_omitted_long_draw_rows"] = int(report["byte_limit_omitted_long_draw_rows"]) + 1
		_write_json_evidence(_capture_root.path_join("long-draw-primitive-deltas.json"), report)
	await super._finish()
