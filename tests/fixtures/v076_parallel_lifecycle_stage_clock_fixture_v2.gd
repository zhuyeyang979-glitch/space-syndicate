extends "res://scripts/ui/v075/v075_public_action_arrangement.gd"

# Diagnostic derived host only: preserve original host state/UI callback first.
# Production module, Tween, timers and their callback order remain unchanged.
var _test_trace_enabled: bool = false
var _test_clock_edges: Array[Dictionary] = []
var _test_last_signature: String = ""

func test_begin_clock_trace() -> void:
	_test_clock_edges.clear()
	_test_last_signature = ""
	_test_trace_enabled = true

func _parallel_public_lanes_state_changed() -> void:
	super._parallel_public_lanes_state_changed()
	if not _test_trace_enabled:
		return
	var state: Dictionary = parallel_public_lanes_snapshot()
	var stage: String = str(state.get("front_stage", "IDLE"))
	var id: String = str(state.get("front_receipt_id", ""))
	var completed: int = int(state.get("completed_waiting_count", 0))
	var signature: String = "%s|%s|%d|%d|%d" % [id, stage, completed, int(state.get("active_count", 0)), int(state.get("waiting_count", 0))]
	if signature == _test_last_signature:
		return
	_test_last_signature = signature
	if _test_clock_edges.size() < 16:
		_test_clock_edges.append({"id": id, "stage": stage, "completed": completed,
			"frame": Engine.get_process_frames(), "wall_usec": Time.get_ticks_usec(),
			"process_delta_sec": get_process_delta_time()})

func test_clock_edges() -> Array[Dictionary]:
	return _test_clock_edges.duplicate(true)
