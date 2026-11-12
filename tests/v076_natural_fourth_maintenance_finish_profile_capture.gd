extends "res://tests/v076_natural_fourth_boundary_profile_capture.gd"

const FINISH_KIND := "maintenance.finish"
const FINISH_LIMIT := 16
const FINISH_DRAW_LIMIT := 48
const FINISH_REPORT_LIMIT := 384 * 1024
const MACRO_PIECES := [
	"original_finish", "original_macro", "owner_prepare", "base_prepare",
	"base_actor", "base_finish", "owner_finish",
]

var _finish_scope := false
var _finish_pointer_scope := false
var _finish_sample: Dictionary = {}
var _finish_samples: Array[Dictionary] = []
var _finish_without_intent := 0
var _finish_unmatched: Array[Dictionary] = []
var _finish_gameplay_root: Node
var _finish_enabled := false
var _track_parity_required := OS.get_environment("V076_C4_TRACK_ARRANGEMENT_PARITY") == "1"
var _track_parity: Dictionary = {}


func _chapter_start_selected() -> bool:
	var started := await super._chapter_start_selected()
	if started and _profile_active and not _finish_scope and _finish_gameplay_root == null:
		_finish_gameplay_root = _screen
		_finish_enabled = bool(_flow.get("_v076_manual_macro_enabled"))
		_finish_scope = true
		_finish_gameplay_root.connect(&"application_intent_requested", _finish_on_intent)
	return started


func _loop_click(control: Control, purpose: String, require_pressed: bool = true,
		card_id: String = "", target: Dictionary = {}, purchase_source: Dictionary = {},
		purchase_receipt_start: int = -1) -> bool:
	if not _finish_scope or purpose not in ["normal_maintenance_finish", "normal_maintenance_finish_retry"]:
		return await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	_finish_pointer_scope = true
	var trace_start := _input_trace.size()
	var clicked := await super._loop_click(control, purpose, require_pressed, card_id, target, purchase_source, purchase_receipt_start)
	_finish_pointer_scope = false
	var pointer_rows := _input_trace.slice(trace_start)
	var sample := _finish_sample
	if sample.is_empty() and not _finish_samples.is_empty():
		var last := _finish_samples.back() as Dictionary
		if int(last["trace_start"]) == trace_start:
			sample = last
	if not sample.is_empty() and int(sample["trace_start"]) == trace_start:
		sample["pointer_trace"] = pointer_rows
		if str(sample.get("intent_id", "")).is_empty():
			_finish_without_intent += 1
			_finish_sample = {}
	return clicked


func _push_mouse_button(position: Vector2, pressed: bool) -> void:
	if _finish_pointer_scope and not pressed and _finish_sample.is_empty() and _loop_phase() == "maintenance":
		if _finish_samples.size() >= FINISH_LIMIT:
			_fail("C4 Finish diagnostic reached its sample limit")
		else:
			var state := _finish_endpoint()
			var before_metrics := _finish_metrics()
			_finish_sample = {
				"trace_start": _input_trace.size(),
				"before": state,
				"pre_maintenance_done": (_runtime.get("_maintenance_done") as Dictionary).duplicate(),
				"match_id": str(_runtime.get("_match_id")),
				"before_metrics": before_metrics,
				"intent_id": "",
				"transport": [],
				"official": [],
				"other_matching_receipts": [],
				"draws": [],
				"omitted_draws": 0,
				"authority_advance": {},
				"published_release": {},
			}
			_finish_sample["pointer_release_dispatch_usec"] = Time.get_ticks_usec()
	super._push_mouse_button(position, pressed)


func _finish_on_intent(intent: Dictionary) -> void:
	if not _finish_scope or str(intent.get("intent_kind", "")) != FINISH_KIND:
		return
	var id := str(intent.get("intent_id", ""))
	if id.is_empty() or _finish_sample.is_empty() or not str(_finish_sample["intent_id"]).is_empty():
		_finish_unmatched.append({"event": "gui_intent", "intent_id": id})
		return
	_finish_sample["intent_id"] = id
	_finish_sample["gui_signal_observed_usec"] = Time.get_ticks_usec()


func _loop_on_receipt(receipt: Dictionary) -> void:
	if _finish_scope and str(receipt.get("intent_kind", "")) == FINISH_KIND:
		var id := str(receipt.get("intent_id", ""))
		var schema := str(receipt.get("schema", ""))
		var event := {
			"intent_id": id,
			"schema": schema,
			"seen_usec": Time.get_ticks_usec(),
			"accepted": receipt.get("accepted"),
			"buffered": bool(receipt.get("buffered", false)),
			"pending": bool(receipt.get("pending", false)),
			"authority_committed": receipt.get("authority_committed"),
			"reason_code": str(receipt.get("reason_code", "")),
			"endpoint": _finish_endpoint(),
		}
		var sample := _finish_sample
		if sample.is_empty() or (not str(sample["intent_id"]).is_empty() and str(sample["intent_id"]) != id):
			sample = {}
			for previous: Dictionary in _finish_samples:
				if str(previous["intent_id"]) == id:
					sample = previous
					break
		if sample.is_empty() or id.is_empty():
			_finish_unmatched.append(event)
		elif schema == "V076BufferedApplicationInputV1":
			(sample["transport"] as Array).append(event)
		elif schema == "V075ApplicationReceiptV1" and receipt.get("accepted") == true:
			(sample["official"] as Array).append(event)
		else:
			(sample["other_matching_receipts"] as Array).append(event)
	super._loop_on_receipt(receipt)


func _profile_on_post_draw() -> void:
	if _finish_scope and not _finish_sample.is_empty():
		var sample := _finish_sample
		var state := _finish_endpoint()
		var draws := sample["draws"] as Array
		if draws.is_empty() or int((draws.back() as Dictionary)["drawn_frame"]) != int(state["drawn_frame"]):
			if draws.size() < FINISH_DRAW_LIMIT:
				draws.append(state)
			else:
				sample["omitted_draws"] = int(sample["omitted_draws"]) + 1
		var next_batch := int((sample["before"] as Dictionary)["owner_batch"]) + 1
		var authority_advanced: bool = state["owner_phase"] == "submission" and int(state["owner_batch"]) == next_batch
		if authority_advanced and (sample["authority_advance"] as Dictionary).is_empty():
			sample["authority_advance"] = state
		if authority_advanced and state["published_phase"] == "submission" and int(state["published_batch"]) == next_batch \
				and not bool(state["macro_active"]) and not bool(state["fifo_capture_active"]) \
				and int(state["fifo_size"]) == 0:
			sample["published_release"] = state
			sample["after_metrics"] = _finish_metrics()
			sample["deadline_offset_msec"] = int(_runtime.get("_submission_deadline_msec")) - int((sample["before"] as Dictionary)["clock_msec"])
			_finish_samples.append(sample)
			_finish_sample = {}
			if _track_parity_required and _track_parity.is_empty():
				_verify_published_track_arrangement(sample)
	super._profile_on_post_draw()


func _finish_endpoint() -> Dictionary:
	var now := Time.get_ticks_usec()
	var view := _screen.get("_v075_snapshot") as Dictionary
	var status := _runtime.call("manual_macro_boundary_snapshot") as Dictionary
	return {
		"usec": now,
		"drawn_frame": Engine.get_frames_drawn(),
		"process_frame": Engine.get_process_frames(),
		"owner_batch": int(_runtime.get("_batch_number")),
		"owner_phase": str(_runtime.get("_phase")),
		"clock_msec": int(_runtime.get("_clock_msec")),
		"kernel_tick": int(_profile_kernel.call("current_tick")),
		"kernel_remainder_usec": int(_profile_kernel.get("_elapsed_remainder_us")),
		"committed_tick": int(_runtime.get("_v076_last_committed_tick")),
		"published_phase": str(view.get("phase", "")),
		"published_batch": int(view.get("batch_number", -1)),
		"fifo_size": (_flow.get("_v076_projection_fifo") as Array).size(),
		"fifo_delivered": int(_flow.get("_v076_projection_delivered_count")),
		"fifo_capture_active": bool(_flow.get("_v076_projection_capture_active")),
		"fifo_fault": str(_flow.get("_v076_projection_barrier_fault")),
		"macro_active": bool(_flow.get("_v076_manual_macro_active")),
		"macro_authority_pending": bool(_flow.get("_v076_manual_macro_authority_pending")),
		"macro_stage": str(status.get("stage", "")),
		"macro_actor_index": int(status.get("actor_index", -1)),
		"macro_step_count": int(status.get("step_count", -1)),
		"macro_fault": str(_flow.get("_v076_manual_macro_fault")),
	}


func _verify_published_track_arrangement(sample: Dictionary) -> void:
	var view := _flow.get("_v076_last_published_snapshot") as Dictionary
	var canonical := view.get("canonical_player_projection", {}) as Dictionary
	var track_view := canonical.get("unified_track", {}) as Dictionary
	var facts := track_view.get("public_facts", {}) as Dictionary
	var sequence: Variant = facts.get("scroll_sequence")
	if not sequence is int or int(sequence) <= 0:
		return
	var actor := str(_runtime.call("local_player_id"))
	var track := _runtime.get("_track_core") as RefCounted
	var release := sample["published_release"] as Dictionary
	var native_track: bool = is_instance_valid(track) and track.get_script() == preload("res://scripts/v074/track/v074_shared_sushi_track_core.gd")
	var same_submission: bool = (
		_runtime.get_script() == preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
		and native_track and view.get("viewer_id") == actor and track_view.get("viewer_actor_id") == actor
		and view.get("phase") == "submission" and view.get("match_id") == sample.get("match_id")
		and view.get("batch_number") == release.get("owner_batch")
	)
	var authority_before := _track_parity_authority_bytes(track)
	var arrangement := view.get("v076_public_action_arrangement", {}) as Dictionary
	var legacy := _runtime.call("_v075_public_action_arrangement_projection", actor) as Dictionary
	var native_sequence := int(track.call("authority_scroll_sequence_v1")) if native_track else -1
	var unchanged := authority_before == _track_parity_authority_bytes(track)
	var equal_arrangement := not arrangement.is_empty() and var_to_bytes(arrangement) == var_to_bytes(legacy)
	_track_parity = {
		"match_id": sample.get("match_id"),
		"batch": release.get("owner_batch"),
		"native_sequence": native_sequence,
		"published_sequence": sequence,
		"arrangement_sequence": arrangement.get("handoff_sequence"),
		"same_native_submission": same_submission,
		"legacy_arrangement_bytes_equal": equal_arrangement,
		"authority_unchanged_during_oracle": unchanged,
	}
	_chapter_expect(
		same_submission and equal_arrangement and unchanged
			and native_sequence == sequence and arrangement.get("handoff_sequence") == sequence,
		"published native submission preserves the exact legacy arrangement at nonzero Track sequence"
	)


func _track_parity_authority_bytes(track: RefCounted) -> PackedByteArray:
	return var_to_bytes([
		track.get("_state") if is_instance_valid(track) else {},
		_runtime.get("_facility_state"), _runtime.get("_asset_state"),
		_runtime.get("_queued_by_player"), _runtime.get("_clock_msec"),
	])


func _finish_metrics() -> Dictionary:
	var raw := _runtime.call("manual_macro_boundary_metrics") as Dictionary
	var result: Dictionary = {}
	for piece: String in MACRO_PIECES:
		var value := raw.get(piece, {}) as Dictionary
		result[piece] = [int(value.get("count", 0)), int(value.get("total_usec", 0))]
	return result


func _finish_probe_end() -> void:
	if not _finish_scope:
		return
	_finish_scope = false
	if is_instance_valid(_finish_gameplay_root) and _finish_gameplay_root.is_connected(&"application_intent_requested", _finish_on_intent):
		_finish_gameplay_root.disconnect(&"application_intent_requested", _finish_on_intent)
	if not _finish_sample.is_empty():
		_finish_samples.append(_finish_sample)
		_finish_sample = {}


func _fourth_verify_post_goal_public_step() -> bool:
	var completed := await super._fourth_verify_post_goal_public_step()
	_finish_probe_end()
	return completed


func _finish() -> void:
	if _finished:
		return
	_finish_probe_end()
	if _chapter_status == "PASS" and _finish_samples.is_empty():
		_fail("C4 Finish diagnostic did not observe native maintenance Finish")
	if _chapter_status == "PASS" and _track_parity_required and _track_parity.is_empty():
		_fail("C4 Track arrangement parity did not observe nonzero native sequence")
	if not _capture_root.is_empty():
		var record := {
			"schema": "V076FourthMaintenanceFinishDrawProfileV1",
			"driver_sha256": FileAccess.get_sha256(get_script().resource_path),
			"macro_env": OS.get_environment("V076_MANUAL_MACRO_CONTINUATION"),
			"flow_macro_enabled": _finish_enabled,
			"actor_count": (_runtime.get("_player_ids") as Array).size() if is_instance_valid(_runtime) else 0,
			"chapter_status": _chapter_status,
			"samples": _finish_samples,
			"unmatched_events": _finish_unmatched,
			"released_pointer_without_intent": _finish_without_intent,
			"track_arrangement_parity_requested": _track_parity_required,
			"track_arrangement_parity": _track_parity,
			"piece_values": ["cumulative_count", "cumulative_total_usec"],
			"limits": [
				"An ON run can legitimately use the legacy route. Match the GUI intent ID to transport, official receipts and native piece deltas.",
				"Draw samples are bounded. The first authority transition and FIFO-drained published submission are retained independently.",
				"GUI signal observation can follow a synchronous Flow callback. Pointer dispatch time precedes both.",
			],
		}
		var encoded := JSON.stringify(record) + "\n"
		var path := _capture_root.path_join("maintenance-finish-draw-profile.json")
		if FileAccess.file_exists(path) or encoded.to_utf8_buffer().size() > FINISH_REPORT_LIMIT:
			_fail("bounded C4 Finish diagnostic cannot be persisted")
		else:
			var output := FileAccess.open(path, FileAccess.WRITE)
			if output == null:
				_fail("C4 Finish diagnostic path is unavailable")
			else:
				output.store_string(encoded)
				output.close()
	await super._finish()
