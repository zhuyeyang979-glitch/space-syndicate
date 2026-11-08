extends "res://tests/v076_screen_projection_steps_actual_main_focused_draft.gd"
# E-only LIMITED leaf. NOT PARSED / NOT RUN / NOT A PASS.
# Inherits the Root-installed base source pins, native fixture and all oracles.
# Does not run commodity acquisition, combat-window or 3000-tick terminal cases.
const LIMITED_MARKER := "V076_SCREEN_PROJECTION_STEPS_LIMITED_ACTUAL_MAIN_INPUT_FIFO"

func _run() -> void:
	# Root installed the base's fixture3837 pin and maintenance helper7A56 pin.
	# Keep that single source of truth; no binding constants are copied here.
	if not _source_bindings_ready():
		print("%s|status=BLOCKED|failures=%s" % [LIMITED_MARKER, JSON.stringify(_failures)])
		quit(2)
		return
	for key: String in ["V076_SCREEN_PROJECTION_STEPS", "V076_BOUNDED_PUBLIC_RAIL_RENDER",
		"SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER"]:
		_saved_env[key] = OS.get_environment(key)
	OS.set_environment("V076_BOUNDED_PUBLIC_RAIL_RENDER", "0")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING", "0")
	OS.set_environment("SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER", "0")
	root.size = VIEWPORT
	root.content_scale_size = VIEWPORT
	var off: Dictionary = await _paired_case(false)
	var on: Dictionary = await _paired_case(true)
	# Identical original full-field oracles; no payload/presentation fields removed.
	_expect(not off.is_empty() and not on.is_empty(), "both actual Main paired captures complete")
	if not off.is_empty() and not on.is_empty():
		_expect(off["authority"] == on["authority"], "OFF/ON complete known native authority bytes")
		_expect(off["messages"] == on["messages"], "OFF/ON all complete official messages in order")
		_expect(off["sources"] == on["sources"], "OFF/ON exact 24 Owner-produced DTOs in order")
		_expect(off["view"] == on["view"], "OFF/ON final stable widget/card presentation contract")
	await _gate_and_view_case()
	for key: String in _saved_env:
		OS.set_environment(key, str(_saved_env[key]))
	print("%s|status=%s|checks=%d|failures=%s|evidence=%s" % [
		LIMITED_MARKER, "PASS" if _failures.is_empty() else "FAIL", _checks,
		JSON.stringify(_failures), JSON.stringify({
			"class": "LIMITED_ACTUAL_MAIN_INPUT_FIFO", "natural_gameplay": false,
			"performance_acceptance": false, "authority_injection": false,
			"source_dto_injection": false, "old_rail_flag": 0,
			"UNTESTED": ["commodity activation/install/merge", "production combat window select/pin/close/reopen",
				"production terminal/original theater drain", "new session while held"],
			"rows": _evidence,
		}),
	])
	quit(0 if _failures.is_empty() else 1)

