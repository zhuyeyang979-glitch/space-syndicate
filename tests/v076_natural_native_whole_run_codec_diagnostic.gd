extends "res://tests/v076_natural_native_whole_run_save_close_candidate.gd"
## Diagnostic only: actual unchanged GUI batch1, then paused Owner capture.
## No .save write, no restore, no raw authority export, no rule/AI changes.
var _diagnostic_done := false

func _goods_lock_and_resolve(label: String, require_income: bool = false) -> bool:
	var finished: bool = await super._goods_lock_and_resolve(label, require_income)
	if not finished:
		return false
	if not await _loop_wait_for_submission() or not await _loop_set_speed("PauseButton", 0) or not await _sn_ready(_sn_phase_deadline):
		return false
	var captured: Dictionary = _runtime.call("save_candidate_capture_state") as Dictionary
	print("NATIVE_REAL_BATCH_CODEC_DIAG " + JSON.stringify({
		"schema": "V076ActualBatchCodecDiagnosticV1", "actual_batch_count": _goods_batches.size(),
		"accepted": captured.get("accepted"), "reason": str(captured.get("reason_code", "")),
		"normal_input_count": _input_trace.size(), "raw_authority_exported": false,
		"save_file_written": false, "whole_run_resume": false, "diagnostic_only": true,
	}))
	_diagnostic_done = true
	return false

func _wr_finish() -> void:
	if not _capture_root.is_empty() and _sn_source_refs.size() == 1:
		_sn_source_gate("after")
	print("NATIVE_REAL_BATCH_CODEC_DIAG_COMPLETE|status=" + ("PASS" if _diagnostic_done and _failures.is_empty() else "FAIL"))
	await _frames(2)
	quit(0 if _diagnostic_done and _failures.is_empty() else 1)