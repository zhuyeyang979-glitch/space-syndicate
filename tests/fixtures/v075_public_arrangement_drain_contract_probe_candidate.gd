extends "res://tests/fixtures/v075_public_arrangement_lazy_compat_v3_probe_candidate.gd"

# Diagnostic fixture only. Every real stage header update compares the new live
# getter against the existing full debug contract; no rule data are injected.
const DRAIN_CONTRACT_STAGE_CODES := {
	"QUEUED": 1, "FOCUSED": 2, "RESOLVING": 4, "EFFECT_PRESENTED": 8,
	"RESOLVED": 16, "FIZZLED": 32, "IDLE": 64,
}
const DRAIN_CONTRACT_KEYS := [
	"active_transition_count", "pending_source_transition_count",
	"inflight_source_transition_count", "pending_anchor_transition_count",
	"inflight_anchor_transition_count", "resolution_queue_count",
	"resolution_current_receipt_id", "resolution_stage", "resolution_window_active",
	"resolution_prestart_failure_count", "resolution_terminal_count",
]
var _drain_contract_enabled: bool = false
var _drain_contract_active: bool = false
var _drain_contract_samples: int = 0
var _drain_contract_stage_mask: int = 0
var _drain_contract_mismatch_mask: int = 0
var _drain_contract_getter_materialization_count: int = 0
var _drain_contract_predicate_mismatch_count: int = 0
var _drain_contract_early_drained_count: int = 0
var _drain_contract_terminal_regression_count: int = 0
var _drain_contract_last_terminal_count: int = 0
var _drain_contract_last_session: int = -1


func set_presentation_drain_contract_probe_enabled(enabled: bool) -> void:
	_drain_contract_enabled = enabled
	if enabled:
		_check_live_drain_contract()


func presentation_drain_contract_probe_snapshot() -> Dictionary:
	return {
		"sample_count": _drain_contract_samples,
		"stage_mask": _drain_contract_stage_mask,
		"mismatch_field_mask": _drain_contract_mismatch_mask,
		"live_getter_materialization_count": _drain_contract_getter_materialization_count,
		"predicate_mismatch_count": _drain_contract_predicate_mismatch_count,
		"early_drained_count": _drain_contract_early_drained_count,
		"terminal_regression_count": _drain_contract_terminal_regression_count,
	}


func _update_resolution_header() -> void:
	super._update_resolution_header()
	_check_live_drain_contract()


func _check_live_drain_contract() -> void:
	if not _drain_contract_enabled or _drain_contract_active or not is_node_ready():
		return
	_drain_contract_active = true
	var materialized_before: int = _legacy_track_materialization_count
	var live: Dictionary = presentation_drain_snapshot()
	_drain_contract_getter_materialization_count += _legacy_track_materialization_count - materialized_before
	var original: Dictionary = arrangement_debug_snapshot()
	_drain_contract_samples += 1
	_drain_contract_stage_mask |= int(DRAIN_CONTRACT_STAGE_CODES.get(live.get("resolution_stage", ""), 0))
	for index: int in range(DRAIN_CONTRACT_KEYS.size()):
		var key: String = DRAIN_CONTRACT_KEYS[index]
		if not live.has(key) or typeof(live.get(key)) != typeof(original.get(key)) or live.get(key) != original.get(key):
			_drain_contract_mismatch_mask |= 1 << index
	if _legacy_screen_drain_predicate(live) != _legacy_screen_drain_predicate(original):
		_drain_contract_predicate_mismatch_count += 1
	if _legacy_screen_drain_predicate(live) and (
		not _resolution_current_receipt.is_empty()
		or not _resolution_receipt_queue.is_empty()
		or _resolution_stage != "IDLE"
		or _resolution_window_active
	):
		_drain_contract_early_drained_count += 1
	if _drain_contract_last_session != _presentation_session_generation:
		_drain_contract_last_session = _presentation_session_generation
		_drain_contract_last_terminal_count = _resolution_terminal_count
	elif _resolution_terminal_count < _drain_contract_last_terminal_count:
		_drain_contract_terminal_regression_count += 1
	_drain_contract_last_terminal_count = _resolution_terminal_count
	_drain_contract_active = false


func _legacy_screen_drain_predicate(data: Dictionary) -> bool:
	return (
		not data.is_empty()
		and int(data.get("active_transition_count", -1)) == 0
		and int(data.get("pending_source_transition_count", -1)) == 0
		and int(data.get("inflight_source_transition_count", -1)) == 0
		and int(data.get("pending_anchor_transition_count", -1)) == 0
		and int(data.get("inflight_anchor_transition_count", -1)) == 0
		and int(data.get("resolution_queue_count", -1)) == 0
		and str(data.get("resolution_current_receipt_id", "missing")).is_empty()
		and str(data.get("resolution_stage", "")) == "IDLE"
		and not bool(data.get("resolution_window_active", true))
		and int(data.get("resolution_prestart_failure_count", -1)) == 0
	)
