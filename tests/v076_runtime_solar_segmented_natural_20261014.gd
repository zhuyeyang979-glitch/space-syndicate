extends "res://tests/v076_current_natural_military_dbg_reuse_pair_20261014.gd"

# QA only: same legal UI route. No authority mutation, pixels or per-frame DTO.
var _initial_draws: Array[Dictionary] = []
var _initial_last_usec: int = 0
var _initial_call_usec: int = 0
var _initial_return_usec: int = 0

func _loop_start_normal_game(restarted: bool) -> bool:
	_initial_call_usec = Time.get_ticks_usec()
	_initial_last_usec = _initial_call_usec
	RenderingServer.frame_post_draw.connect(_segmented_initial_draw)
	var accepted: bool = await super._loop_start_normal_game(restarted)
	_initial_return_usec = Time.get_ticks_usec()
	if RenderingServer.frame_post_draw.is_connected(_segmented_initial_draw):
		RenderingServer.frame_post_draw.disconnect(_segmented_initial_draw)
	return accepted

func _segmented_initial_draw() -> void:
	var now: int = Time.get_ticks_usec()
	if _initial_draws.size() < 1200:
		_initial_draws.append({"elapsed_ms": float(now - _initial_call_usec) / 1000.0, "draw_gap_ms": float(now - _initial_last_usec) / 1000.0})
	_initial_last_usec = now

func _finish() -> void:
	if _finished:
		return
	if RenderingServer.frame_post_draw.is_connected(_segmented_initial_draw):
		RenderingServer.frame_post_draw.disconnect(_segmented_initial_draw)
	var timings: Dictionary = {}
	var solar_program: Script = load("res://scripts/v07_semantic/v07_solar_victory_core.gd") as Script
	for method: Dictionary in solar_program.get_script_method_list():
		if str(method.get("name", "")) == "solar_apply_timing_snapshot":
			timings = solar_program.call("solar_apply_timing_snapshot") as Dictionary
	var report: Dictionary = {
		"schema": "V076RuntimeSolarSegmentedNaturalV1",
		"solar_timings": timings,
		"initial_ui_route_ms": float(_initial_return_usec - _initial_call_usec) / 1000.0 if _initial_return_usec > 0 else -1.0,
		"initial_draws": _initial_draws,
		"initial_sample_limit": 1200,
		"initial_sample_truncated": _initial_draws.size() >= 1200,
		"pixel_readbacks": 0,
		"per_frame_dto_snapshots": 0,
		"direct_gameplay_commands": 0,
		"arm": OS.get_environment("V076_REPORT_REUSE_ARM")
	}
	if not _capture_root.is_empty():
		_write_json_evidence(_capture_root + "/runtime-solar-segmented-natural.json", report)
	await super._finish()
