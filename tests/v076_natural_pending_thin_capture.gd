extends "res://tests/v076_natural_combat_debt_recovery_capture.gd"

# Diagnostic-only inherited natural inputs and debt/window checks.
# No perframe production debug/profile merge or image readback in the sample.
var _test_thin_sampling_active := false
const THIN_PROFILE_MODE := "THIN_ENGINE_COUNTERS_NO_PER_FRAME_DIAGNOSTICS"
const THIN_SOURCE_BINDINGS := {
 "scripts/v07_adapters/v07_canonical_data_codec.gd": "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9",
 "scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd": "080A5B4362602B77067A06D41E8E85F6EC279C52CBA96236D18A16E3C2D36F10",
 "scripts/v07_semantic/v07_asset_batch_core.gd": "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD",
 "scripts/v07_semantic/v07_track_acquisition_authority_port.gd": "01A82C9F97411A03934778F6E225E8B9C4C9915375E4B433B5F8AC829F95670A",
 "scripts/ui/v075/v075_public_action_arrangement.gd": "B2443D66ED9FB971A1A1149CC779BD02756ED22C1159A56F010D6AB0C3DD37AE",
 "scripts/v073_runtime/v073_sample_runtime_owner.gd": "28EFAAAC19268440150162A3E2079E419B55AE46195DB1CAFA5F97D46AC8199C",
	"scripts/v076/diagnostics/v076_ai_observation_witness_hashes.gd": "69FBBF71B8930B1A12C9E2D8EAA19E35CC6B40EDCA02968E92A6B417CA77E827",
	"tests/v076_natural_combat_debt_recovery_capture.gd": "3B7FA87E7D20C036DE7DA3124182196D9A642AB9FAD14C096E3F885BCBE868BD",
	"tests/v076_natural_combat_publication_ledger_profile.gd": "40CF7F6615573407E73E0322F4E14D7621E70458B054DAD8047D0052EE5B9783",
	"tests/v076_natural_combat_projection_sections_profile.gd": "A20A3AC1151DA50EC42177EB9FDD7749BC7071AB3F7F1A88C922FE156C981E55",
	"scripts/v075_runtime/v075_application_flow.gd": "BC17648D802758F9AA89E1BC1803C68A419633ACC9EFC099DFAC8576300E346A",
	"scripts/v075_runtime/v075_runtime_owner.gd": "60D9EFA04654CD48E1B962F5FE9FA4D5EBDD6697F63CAD8927162977E31598DE",
	"scripts/ui/v075/v075_sample_game_screen.gd": "6137089166B3275A598A1275847A13EB0DFCA943979073859A5CB67069D9DC04",
	"scripts/v076/simulation/v076_deterministic_kernel.gd": "960AEE79DBA33654D0C2C0D740BADA5D5597CD504447A9395A4EBCD06714FE99",
	"scripts/v07_semantic/v07_unified_card_track_core.gd": "60C15D379EDDE69E5DD325165D1502E668E788AFBD82C4BC86581DE9A6BFCC0B",
	"scripts/v07_semantic/v07_dbg_deck_core.gd": "4B42F570208D257ED2110E066CC669B9011C81B9AB410A20AB0C7D74B89C350F"
}


func _run() -> void:
	if OS.get_environment("V076_COMBAT_NO_FRAME_READBACK") != "1":
		_fail("thin natural sampler requires V076_COMBAT_NO_FRAME_READBACK=1")
		await _finish()
		return
	for relative_variant in THIN_SOURCE_BINDINGS.keys():
		var relative_path := str(relative_variant)
		if FileAccess.get_sha256("res://" + relative_path).to_upper() != str(THIN_SOURCE_BINDINGS[relative_path]):
			_fail("THIN_SOURCE_CHANGED: " + relative_path)
			await _finish()
			return
	await super._run()


func _observe_publication_ledger(force_sample: bool = false) -> void:
	if _test_thin_sampling_active:
		return
	super._observe_publication_ledger(force_sample)


func _test_thin_authority_guard(edge: String) -> Dictionary:
	var guard: Dictionary = _flow.call("presentation_authority_guard_snapshot") as Dictionary
	if not bool(guard.get("valid", false)):
		_fail("thin natural sampler actual authority guard invalid at " + edge)
	return guard


func _capture_episode(cue: Dictionary, ordinal: int) -> void:
	var receipt_id := str(cue.get("presentation_receipt_id", ""))
	var kind := str(cue.get("event_kind", ""))
	var directory := "%s/episode-%02d-%s" % [_capture_root, ordinal, kind]
	var directory_error := DirAccess.make_dir_recursive_absolute(directory)
	if directory_error not in [OK, ERR_ALREADY_EXISTS]:
		_fail("cannot create attack frame directory")
		_capture_running = false
		return
	var frames: Array[Dictionary] = []
	var captured_images: Array[Image] = []
	var ui_timing_before := _screen.call("combat_ui_performance_snapshot") as Dictionary if _screen.has_method("combat_ui_performance_snapshot") else {}
	var flow_timing_before := _flow.call("combat_frame_performance_snapshot") as Dictionary if _flow.has_method("combat_frame_performance_snapshot") else {}
	var projection_timing_before := _runtime.call("combat_projection_performance_snapshot") as Dictionary if _runtime.has_method("combat_projection_performance_snapshot") else {}
	var screen_section_timing_before := _profile_screen_section_counters()
	var pending_tick_before: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
	var widget_before: Dictionary = _repeat_widget_counters()
	var _test_thin_guard_before := _test_thin_authority_guard("before")
	var sampled_windows: Array[Dictionary] = [_window_observation(receipt_id, 0)]
	_test_thin_sampling_active = true
	var start_msec := Time.get_ticks_msec()
	var engine_frame_counters_begin := _capture_engine_frame_counters()
	var deadline := start_msec + EPISODE_TIMEOUT_MS
	var _test_thin_sampler_total_usec := 0
	var _test_thin_sampler_max_usec := 0
	var frame_timings: Array[Dictionary] = []
	var previous_draw_msec := start_msec
	var skipped_render_count := 0
	while Time.get_ticks_msec() < deadline:
		await process_frame
		await RenderingServer.frame_post_draw
		# Keep compression and disk IO out of the actual attack timeline. Bound
		# retained images; slow receipts still get samples and a real completion.
		if captured_images.size() >= 80:
			skipped_render_count += 1
			if skipped_render_count % 6 != 0:
				continue
		if captured_images.size() >= 120 and int(_finish_counts.get(receipt_id, 0)) != 1:
			continue
		var _test_thin_sample_started_usec := Time.get_ticks_usec()
		var now_msec := Time.get_ticks_msec()
		var engine_frame_counters := _capture_engine_frame_counters()
		frame_timings.append({"engine_frame_counters": engine_frame_counters, "elapsed_msec": now_msec - start_msec, "frame_interval_msec": now_msec - previous_draw_msec})
		previous_draw_msec = now_msec
		var image: Image
		if not _no_frame_readback:
			image = root.get_texture().get_image()
			if image == null or image.is_empty():
				_fail("headed frame is empty for actual receipt %s" % receipt_id)
				break
		var path := "%s/frame-%06d.png" % [directory, frames.size()]
		var elapsed := Time.get_ticks_msec() - start_msec
		frames.append({"path": "" if _no_frame_readback else path, "elapsed_msec": elapsed, "width": root.size.x, "height": root.size.y, "pixels_captured": not _no_frame_readback})
		if image != null:
			captured_images.append(image)
		var _test_thin_sample_usec := Time.get_ticks_usec() - _test_thin_sample_started_usec
		_test_thin_sampler_total_usec += _test_thin_sample_usec
		_test_thin_sampler_max_usec = maxi(_test_thin_sampler_max_usec, _test_thin_sample_usec)
		if elapsed >= CAPTURE_DURATION_MS and frames.size() >= 2 and int(_finish_counts.get(receipt_id, 0)) == 1:
			break
	var duration := Time.get_ticks_msec() - start_msec
	var engine_frame_counters_end := _capture_engine_frame_counters()
	var engine_frame_counters_delta := {"frames_drawn": int(engine_frame_counters_end["frames_drawn"]) - int(engine_frame_counters_begin["frames_drawn"]), "process_frames": int(engine_frame_counters_end["process_frames"]) - int(engine_frame_counters_begin["process_frames"]), "physics_frames": int(engine_frame_counters_end["physics_frames"]) - int(engine_frame_counters_begin["physics_frames"])}
	_test_thin_sampling_active = false
	var pending_tick_after: Dictionary = _flow.call("pending_submission_tick_snapshot") as Dictionary
	var widget_after: Dictionary = _repeat_widget_counters()
	var _test_thin_guard_after := _test_thin_authority_guard("after")
	sampled_windows.append(_window_observation(receipt_id, duration))
	var finish_count := int(_finish_counts.get(receipt_id, 0))
	for frame_index in range(captured_images.size()):
		if captured_images[frame_index].save_png(str(frames[frame_index]["path"])) != OK:
			_fail("cannot save natural headed frame %s" % str(frames[frame_index]["path"]))
	captured_images.clear()
	var visible_sample_count := 0
	for sample in sampled_windows:
		if bool(sample.get("visible", false)):
			visible_sample_count += 1
	if frames.size() < 2:
		_fail("natural attack produced fewer than two rendered frames")
	if visible_sample_count == 0:
		_fail("actual attack window was not visible during its captured episode")
	if finish_count != 1:
		_fail("actual attack must finish exactly once; %s count=%d" % [receipt_id, finish_count])
	var flow_timing_after := _flow.call("combat_frame_performance_snapshot") as Dictionary
	var projection_timing_after := _runtime.call("combat_projection_performance_snapshot") as Dictionary
	var screen_section_timing_after := _profile_screen_section_counters()
	var ui_timing_after := _screen.call("combat_ui_performance_snapshot") as Dictionary
	var flow_delta := _profile_counter_delta(flow_timing_before, flow_timing_after)
	var owner_delta := _profile_counter_delta(projection_timing_before, projection_timing_after)
	var screen_delta := _profile_counter_delta(screen_section_timing_before, screen_section_timing_after)
	var episode := {
		"pending_tick_before_outside_timer": pending_tick_before,
		"pending_tick_after_outside_timer": pending_tick_after,
		"widget_repeat_before_outside_timer": widget_before,
		"widget_repeat_after_outside_timer": widget_after,
		"ordinal": ordinal,
		"sampling_profile": "THIN_ENGINE_COUNTERS_NO_PER_FRAME_DIAGNOSTICS",
		"no_perframe_world_debug_or_profile_merges": true,
		"perframe_ledger_observer_suspended_during_sample": true,
		"sampler_total_usec": _test_thin_sampler_total_usec,
		"sampler_max_usec": _test_thin_sampler_max_usec,
		"authority_guard_before_outside_timing": _test_thin_guard_before,
		"authority_guard_after_outside_timing": _test_thin_guard_after,
		"visibility_samples_only_outside_timing": true,
		"natural_gameplay": true,
		"event_kind": kind,
		"actual_public_cue": cue,
		"receipt_id": receipt_id,
		"directory": directory,
		"duration_msec": duration,
		"engine_frame_counters_begin": engine_frame_counters_begin,
		"engine_frame_counters_end": engine_frame_counters_end,
		"engine_frame_counters_delta": engine_frame_counters_delta,
		"engine_frame_counter_scope": "Absolute Engine counters after the identical process_frame + post_draw await. Begin/end exclude all endpoint authority/timing/visibility reads. Frame_count remains retained sample count; Engine delta is the actual frame count.",
		"completion_wait_timeout_msec": EPISODE_TIMEOUT_MS,
		"png_encoding_after_capture": true,
		"capture_mode": "NO_FRAME_READBACK" if _no_frame_readback else "ACTUAL_VIEWPORT_IMAGE_READBACK",
		"pixel_capture_count": 0 if _no_frame_readback else frames.size(),
		"frame_timings": frame_timings,
		"ui_timing_before": ui_timing_before,
		"flow_timing_before": flow_timing_before,
		"flow_timing_after": flow_timing_after,
		"projection_timing_before": projection_timing_before,
		"projection_timing_after": projection_timing_after,
		"ui_timing_after": ui_timing_after,
		"screen_section_timing_before": screen_section_timing_before,
		"screen_section_timing_after": screen_section_timing_after,
		"screen_section_timing_delta": screen_delta,
		"flow_timing_delta": flow_delta,
		"projection_timing_delta": owner_delta,
		"timing_scope_notes": {
			"screen_sections": "Eight disjoint V074 inherited apply_snapshot sections. apply_snapshot_total is inclusive. V075 final audit and outer wrapper are outside that inherited total.",
			"flow_projection_observers": "Synchronous production projection_changed.emit; includes UI and any other connected consumers.",
			"composition_debug_during_projection": "Only existing debug getters actually called inside projection observer scope. Global periodic audit debug calls are recorded separately.",
			"owner_emit_remainder": "Existing local_state_emit_excluding_player_snapshot is inclusive of observers, invalidation and parent overhead; it is not pure Owner CPU.",
			"counter_max": "Delta reports lifetime max_after, not a fabricated maximum within this episode. Before/after tables and frame rows remain inspectable.",
			"no_double_count": "Runtime consume contains emit; emit contains Player snapshot and Flow observer; observer contains inherited Screen and debug calls. Do not add nested groups or subtract global periodic audit time as if all of it were inside observer.",
		},
		"frame_count": frames.size(),
		"mean_capture_fps": float(frames.size()) * 1000.0 / maxf(1.0, float(duration)),
		"frames": frames,
		"visible_window_sample_count": visible_sample_count,
		"window_samples": sampled_windows,
		"animation_finish_count": finish_count,
		"animation_finish_evidence": _finish_evidence.get(receipt_id, {}),
	}
	_episodes.append(episode)
	_write_json_evidence("%s/episode.json" % directory, episode)
	# Retain recorded real receipts for the subsequent view lifecycle checks.
	var current_records := _surface.get("_combat_observatory_windows") as Dictionary
	var current_record := current_records.get(receipt_id, {}) as Dictionary
	var pin := current_record.get("pin_button") as Button
	if is_instance_valid(pin) and not pin.button_pressed:
		await _click_button(pin, "natural_attack_pin_recorded_window")
	if kind in ["monster_basic_attack", "monster_private_skill_resolved"] and not FileAccess.file_exists("%s/first-natural-monster-attack.json" % _capture_root):
		_write_json_evidence("%s/first-natural-monster-attack.json" % _capture_root, {
			"schema": "V076FirstNaturalMonsterAttackV1",
			"natural_gameplay": true,
			"evidence_class": "PRODUCTION_MAIN_REAL_POINTER_NATURAL_GAMEPLAY",
			"human_green": false,
			"visual_acceptance_requires_review": true,
			"episode": episode,
			"input_trace": _input_trace,
			"application_receipts": _receipt_trace,
			"human_accepted_monster_purchase_count": _monster_purchase_count,
		})
	_last_capture_msec = Time.get_ticks_msec()
	_capture_running = false
	print("V076_NATURAL_COMBAT_CAPTURE_EPISODE|ordinal=%d|kind=%s|receipt=%s|frames=%d|finish_count=%d" % [ordinal, kind, receipt_id, frames.size(), finish_count])


func _finish() -> void:
	if not _finished and not _capture_root.is_empty() and _capture_root.to_lower().begins_with("e:/"):
		_write_json_evidence("%s/thin-sampler-profile.json" % _capture_root, {
			"schema": "V076NaturalThinEngineSamplerV1",
			"profile_mode": THIN_PROFILE_MODE,
			"source_bindings": THIN_SOURCE_BINDINGS,
			"no_frame_readback_required": true,
			"perframe_profile_merge_calls": 0,
			"perframe_authority_debug_calls": 0,
			"perframe_ledger_suspended_during_episode": true,
			"same_natural_inputs_and_double_await": true,
			"visibility_first_last_only_outside_timer": true,
			"visual_acceptance": false,
			"latest_source_full_five_gate_matrix_rerun": false,
		})
	await super._finish()

func _repeat_widget_counters() -> Dictionary:
	var widget: Node = _screen.get("_central_public_action_arrangement") as Node
	if is_instance_valid(widget) and widget.has_method("repeat_projection_performance_snapshot"):
		return widget.call("repeat_projection_performance_snapshot") as Dictionary
	return {}