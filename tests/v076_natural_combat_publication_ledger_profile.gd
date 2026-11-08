extends "res://tests/v076_natural_combat_projection_sections_profile.gd"

## Observation-only wrapper. All input, seed, pace, completion and frame timing
## remain in the existing natural Main harness. No authority write or full debug.
const LEDGER_BASE_SOURCE_SHA256 := "306569D9A8B8C7896D7345DE9D5E2812B62F6E5D22081944BB136B70A4E770D6"
const LEDGER_SAMPLE_LIMIT := 64
const LEDGER_SAMPLE_INTERVAL_MSEC := 250

var _ledger_observation_count := 0
var _ledger_diagnostic_read_total_usec := 0
var _ledger_diagnostic_read_max_usec := 0
var _ledger_last_sample_msec := -1
var _ledger_samples: Array[Dictionary] = []
var _ledger_first: Dictionary = {}
var _ledger_last: Dictionary = {}
var _ledger_peaks: Dictionary = {}
var _ledger_episode_peaks: Dictionary = {}
var _ledger_episode_active := false
var _ledger_episode_rows: Array[Dictionary] = []


func _run() -> void:
	process_frame.connect(_observe_publication_ledger)
	await super._run()


func _observe_publication_ledger(force_sample: bool = false) -> void:
	if _finished or not is_instance_valid(_flow) \
			or not _flow.has_method("projection_publication_snapshot") \
			or not _flow.has_method("retained_elapsed_snapshot"):
		return
	var read_started_usec := Time.get_ticks_usec()
	var publication: Dictionary = _flow.call("projection_publication_snapshot") as Dictionary
	var elapsed: Dictionary = _flow.call("retained_elapsed_snapshot") as Dictionary
	var row: Dictionary = {
		"wall_msec": Time.get_ticks_msec() - _started_msec,
		"session_sequence": int(_flow.get("_session_sequence")),
		"phase": str(_runtime.get("_phase")) if is_instance_valid(_runtime) else "",
		"batch": int(_runtime.get("_batch_number")) if is_instance_valid(_runtime) else -1,
		"effective_pace_multiplier": int(_flow.get("_effective_playtest_pace_multiplier")),
		"pending": bool(publication.get("pending", false)),
		"capture_active": bool(publication.get("capture_active", false)),
		"pending_event_count": int(publication.get("pending_event_count", 0)),
		"delivered_event_count": int(publication.get("delivered_event_count", 0)),
		"barrier_retained_elapsed_us": int(publication.get("barrier_retained_elapsed_us", 0)),
		"fault_reason": str(publication.get("fault_reason", "")),
		"pending_elapsed_us": int(elapsed.get("pending_elapsed_us", 0)),
		"decision_held_elapsed_us": int(elapsed.get("decision_held_elapsed_us", 0)),
		"gated_pending_elapsed_us": int(elapsed.get("gated_pending_elapsed_us", 0)),
		"render_budget_yield_count": int(elapsed.get("render_budget_yield_count", 0)),
		"last_clear_reason": str(elapsed.get("last_clear_reason", "")),
	}
	# gated_pending is a SUBSET of pending. Do not count it twice.
	row["unsubmitted_elapsed_us"] = int(row["pending_elapsed_us"]) \
		+ int(row["decision_held_elapsed_us"]) \
		+ int(row["barrier_retained_elapsed_us"])
	var read_usec := Time.get_ticks_usec() - read_started_usec
	_ledger_observation_count += 1
	_ledger_diagnostic_read_total_usec += read_usec
	_ledger_diagnostic_read_max_usec = maxi(_ledger_diagnostic_read_max_usec, read_usec)
	if _ledger_first.is_empty():
		_ledger_first = row.duplicate(true)
	_ledger_last = row
	_update_ledger_peaks(_ledger_peaks, row)
	if _ledger_episode_active:
		_update_ledger_peaks(_ledger_episode_peaks, row)
	var now_msec := int(row["wall_msec"])
	if force_sample or _ledger_last_sample_msec < 0 \
			or now_msec - _ledger_last_sample_msec >= LEDGER_SAMPLE_INTERVAL_MSEC:
		_ledger_last_sample_msec = now_msec
		_ledger_samples.append(row.duplicate(true))
		if _ledger_samples.size() > LEDGER_SAMPLE_LIMIT:
			_ledger_samples.pop_front()


func _update_ledger_peaks(peaks: Dictionary, row: Dictionary) -> void:
	for field in ["pending_event_count", "barrier_retained_elapsed_us", \
			"pending_elapsed_us", "decision_held_elapsed_us", \
			"gated_pending_elapsed_us", "unsubmitted_elapsed_us"]:
		var value: int = int(row[field])
		if not peaks.has(field) or value > int((peaks[field] as Dictionary)["value"]):
			peaks[field] = {
				"value": value, "wall_msec": row["wall_msec"],
				"session_sequence": row["session_sequence"],
				"phase": row["phase"], "batch": row["batch"],
			}


func _capture_episode(cue: Dictionary, ordinal: int) -> void:
	_ledger_episode_peaks = {}
	_ledger_episode_active = true
	_observe_publication_ledger(true)
	var before: Dictionary = _ledger_last.duplicate(true)
	await super._capture_episode(cue, ordinal)
	_observe_publication_ledger(true)
	_ledger_episode_active = false
	var row: Dictionary = {
		"ordinal": ordinal,
		"receipt_id": str(cue.get("presentation_receipt_id", "")),
		"event_kind": str(cue.get("event_kind", "")),
		"before": before,
		"after": _ledger_last.duplicate(true),
		"peaks_observed_each_process_frame": _ledger_episode_peaks.duplicate(true),
	}
	_ledger_episode_rows.append(row)
	if not _capture_root.is_empty():
		var directory := "%s/episode-%02d-%s" % [
			_capture_root, ordinal, str(cue.get("event_kind", ""))
		]
		if DirAccess.dir_exists_absolute(directory):
			var saved_row: Dictionary = row.duplicate(true)
			saved_row["recent_samples"] = _ledger_samples.duplicate(true)
			_write_json_evidence("%s/projection-publication-ledger.json" % directory, saved_row)


func _finish() -> void:
	if _finished:
		return
	_observe_publication_ledger(true)
	if not _capture_root.is_empty() and _capture_root.to_lower().begins_with("e:/"):
		_write_json_evidence("%s/projection-publication-ledger.json" % _capture_root, {
			"schema": "V076NaturalProjectionPublicationLedgerV1",
			"base_harness_sha256": LEDGER_BASE_SOURCE_SHA256,
			"observation_only": true,
			"authority_writes": 0,
			"full_debug_calls": 0,
			"sample_limit": LEDGER_SAMPLE_LIMIT,
			"sample_interval_msec": LEDGER_SAMPLE_INTERVAL_MSEC,
			"sample_policy": "last_64_plus_per_episode_first_last_peaks",
			"process_frame_observation_count": _ledger_observation_count,
			"diagnostic_read_total_usec": _ledger_diagnostic_read_total_usec,
			"diagnostic_read_max_usec": _ledger_diagnostic_read_max_usec,
			"first": _ledger_first,
			"last": _ledger_last,
			"peaks_observed_each_process_frame": _ledger_peaks,
			"recent_samples": _ledger_samples,
			"episodes": _ledger_episode_rows,
			"limits": [
				"process_frame_observation_may_lag_node_process_by_one_frame",
				"no_intra_tick_fifo_peak_observation",
				"finite_run_cannot_prove_global_bounded_debt",
				"terminal_zero_does_not_prove_prior_debt_absent",
				"existing_episode_frame_timings_are_the_frame_metric",
			],
		})
	await super._finish()
