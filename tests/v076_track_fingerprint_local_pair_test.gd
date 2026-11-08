extends SceneTree

const Track := preload("res://scripts/v07_semantic/v07_unified_card_track_core.gd")
const FLAG := "V076_NATIVE_TRACK_FINGERPRINT_SINGLE_DETACH"
var _checks := 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []


func _initialize() -> void:
	var prior := OS.get_environment(FLAG)
	var typed: Dictionary[String, Variant] = {"z": [true, 7], "a": "中文"}
	var values: Array = ["", "quote\"slash\\/\n", "中文", true, false, 0, -1,
		9223372036854775807, -9223372036854775807 - 1, [], {}, typed,
		{"z": [7, false], "a": {"": "leaf"}}, {"seal": "old", "body": {"a": 1}},
		{String.chr(0x10000): "astral", String.chr(0xe000): "bmp", "e\u0301": 3},
		null, [null], 0.0, NAN, INF, Vector2.ZERO, PackedInt32Array([1]),
		{1: "invalid key"}, {"bad": RefCounted.new()}]
	for depth in [1, 8, 32, 64, 65]:
		var nested: Variant = "leaf"
		for index in range(depth):
			nested = {"a": nested}
		values.append(nested)
	for index in range(values.size()):
		var value: Variant = values[index]
		var before := var_to_bytes(value)
		for omitted in ["", "seal", "missing"]:
			OS.set_environment(FLAG, "0")
			var old: String = Track.fingerprint(value, omitted)
			OS.set_environment(FLAG, "1")
			var current: String = Track.fingerprint(value, omitted)
			_expect(old == current, "full hash exact %d/%s" % [index, omitted])
		_expect(var_to_bytes(value) == before, "input immutable %d" % index)
	_lifecycle()
	OS.set_environment(FLAG, prior)
	print("V076_TRACK_FINGERPRINT_LOCAL_PAIR|status=%s|checks=%d|failures=%s|rows=%s|scope=component_not_fps" %
		["PASS" if _failures.is_empty() else "FAIL", _checks, JSON.stringify(_failures), JSON.stringify(_rows)])
	quit(0 if _failures.is_empty() else 1)


func _lifecycle() -> void:
	var players: Array = []
	for index in range(8):
		players.append("player.localpair.%d" % index)
	var off := Track.new()
	var on := Track.new()
	var config := {"match_instance_id": "match.localpair", "local_visible_slot_count": 10}
	OS.set_environment(FLAG, "0")
	var original: Dictionary = off.start_match(players, 900626424, config)
	OS.set_environment(FLAG, "1")
	var candidate: Dictionary = on.start_match(players, 900626424, config)
	_expect(original.get("accepted") == true and var_to_bytes(original) == var_to_bytes(candidate), "real Track eight-seat genesis exact")
	for step in range(4):
		OS.set_environment(FLAG, "0")
		var off_authority: Dictionary = off.core_authority_v1()
		var started: int = Time.get_ticks_usec()
		var off_view: Dictionary = off.player_projection_v1(players[0])
		var off_usec: int = Time.get_ticks_usec() - started
		OS.set_environment(FLAG, "1")
		var on_authority: Dictionary = on.core_authority_v1()
		started = Time.get_ticks_usec()
		var on_view: Dictionary = on.player_projection_v1(players[0])
		var on_usec: int = Time.get_ticks_usec() - started
		_expect(var_to_bytes(off_authority) == var_to_bytes(on_authority), "full authority/revision/RNG exact %d" % step)
		_expect(var_to_bytes(off_view) == var_to_bytes(on_view), "complete own sanitized DTO exact %d" % step)
		_expect(var_to_bytes(off.core_authority_v1()) == var_to_bytes(off_authority), "OFF query no authority write %d" % step)
		_expect(var_to_bytes(on.core_authority_v1()) == var_to_bytes(on_authority), "ON query no authority write %d" % step)
		_rows.append({"step": step, "off_projection_usec": off_usec, "on_projection_usec": on_usec})
		if step == 3:
			break
		OS.set_environment(FLAG, "0")
		var old_intent: Dictionary = off.build_intent_v1("intent.localpair.%d" % step, "system", Track.ACTION_ADVANCE_TRACK, {"steps": 1})
		var old_result: Dictionary = off.apply_intent_v1(old_intent)
		OS.set_environment(FLAG, "1")
		var new_intent: Dictionary = on.build_intent_v1("intent.localpair.%d" % step, "system", Track.ACTION_ADVANCE_TRACK, {"steps": 1})
		var new_result: Dictionary = on.apply_intent_v1(new_intent)
		_expect(var_to_bytes(old_intent) == var_to_bytes(new_intent), "original command identity exact %d" % step)
		_expect(old_result.get("accepted") == true and var_to_bytes(old_result) == var_to_bytes(new_result), "original advance receipt/RNG exact %d" % step)


func _expect(value: bool, label: String) -> void:
	_checks += 1
	if not value:
		_failures.append(label)