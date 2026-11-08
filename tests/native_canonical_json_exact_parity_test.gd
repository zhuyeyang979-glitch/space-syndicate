extends SceneTree

const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const OldWire := preload("res://tests/fixtures/semantic_wire_old_canonical_reference.gd")
const NewWire := preload("res://tests/fixtures/semantic_wire_native_json_candidate.gd")
const OldFacility := preload("res://tests/fixtures/v074_facility_old_canonical_reference.gd")
const NewFacility := preload("res://tests/fixtures/v074_facility_native_json_candidate.gd")

var _checks: int = 0
var _failures: Array[String] = []
var _cost_rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_values()
	_test_native_workload()
	print("NATIVE_CANONICAL_JSON_EXACT_PARITY_TEST|status=%s|passed=%d|total=%d|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	print("NATIVE_CANONICAL_JSON_EXACT_PARITY_COST|%s" % JSON.stringify({"component_only": true, "fluidity_proven": false, "rows": _cost_rows}))
	quit(0 if _failures.is_empty() else 1)


func _test_values() -> void:
	var values: Array = [
		"", "plain", "quote\"slash\\/", "line\nreturn\rtab\tback\bform\f", "汉字é😀", "\u0001\u001f\u007f",
		true, false, 0, -1, 1, OldWire.MAX_SAFE_INTEGER, -OldWire.MAX_SAFE_INTEGER,
		[], {}, ["x", true, false, -2, [], {}],
		{"z": 3, "A": true, "a": false, "10": "ten", "2": "two", "": "empty", "汉": ["😀", 7]},
		{"😀": 1, "é": 2, "e\u0301": 3, "a/b": {"z": [], "a": {"x": false}}},
	]
	var shared: Array = ["shared", {"key": true}]
	values.append({"b": shared, "a": shared})
	var typed_strings: Array[String] = ["typed", "array"]
	var typed_dictionary: Dictionary[String, int] = {"z": 2, "a": 1}
	values.append(typed_strings)
	values.append(typed_dictionary)
	for index in range(values.size()):
		_compare_both(values[index], "valid.%d" % index)
		_expect(not OldWire.canonical_json(values[index]).is_empty(), "valid closed value accepted %d" % index)
	for depth in [1, 8, 32, 64, 65]:
		var nested: Variant = "leaf"
		for index in range(depth):
			nested = {"z": nested} if index % 2 == 0 else [nested]
		_compare_both(nested, "depth.%d" % depth)
		_expect(not NewWire.canonical_json(nested).is_empty(), "Wire retains valid depth %d" % depth)
		_expect(NewFacility._canonical_json(nested).is_empty() == (depth > 64), "Facility original depth bound %d" % depth)
	for nil_value in [null, [null], {"nested": [null, {"nil": null}]}]:
		_compare_both(nil_value, "nil")
		_expect(NewWire.canonical_json(nil_value).is_empty(), "Wire still rejects NIL before serialization")
		_expect(not NewFacility._canonical_json(nil_value).is_empty(), "Facility still accepts pure NIL")
	var signal_node: Node = Node.new()
	var invalid: Array = [
		0.0, 1.25, NAN, INF, -INF, OldWire.MAX_SAFE_INTEGER + 1, -OldWire.MAX_SAFE_INTEGER - 1,
		RefCounted.new(), Callable(self, "_run"), signal_node.tree_entered, Vector3.ZERO,
		PackedStringArray(["packed"]), {1: "non-string key"}, {&"name": 1}, ["valid", 0.0],
		{"valid": [true, {"bad": RefCounted.new()}]},
	]
	for index in range(invalid.size()):
		_compare_both(invalid[index], "invalid.%d" % index)
		_expect(NewWire.canonical_json(invalid[index]).is_empty(), "Wire original rejection %d" % index)
		_expect(NewFacility._canonical_json(invalid[index]).is_empty(), "Facility original rejection %d" % index)
	signal_node.free()
	# No invalid String.chr construction: Godot would sanitize it and emit diagnostics first.


func _compare_both(value: Variant, label: String) -> void:
	var before: PackedByteArray = var_to_bytes(value)
	var wire_old: String = OldWire.canonical_json(value)
	var wire_new: String = NewWire.canonical_json(value)
	var facility_old: String = OldFacility._canonical_json(value)
	var facility_new: String = NewFacility._canonical_json(value)
	_expect(wire_old == wire_new and wire_old.to_utf8_buffer() == wire_new.to_utf8_buffer(), label + " Wire exact canonical bytes")
	_expect(facility_old == facility_new and facility_old.to_utf8_buffer() == facility_new.to_utf8_buffer(), label + " Facility exact canonical bytes")
	_expect(OldWire.fingerprint(value) == NewWire.fingerprint(value), label + " Wire exact fingerprint")
	_expect(OldFacility._fingerprint(value) == NewFacility._fingerprint(value), label + " Facility exact fingerprint")
	_expect(var_to_bytes(value) == before, label + " serializers preserve input bytes")
	# Typed int dictionaries cannot accept a new String seal field in either old API.
	# Canonical bytes/fingerprint/input immutability remain covered above.
	if value is Dictionary and not (value as Dictionary).is_typed():
		var dictionary: Dictionary = value as Dictionary
		_expect(var_to_bytes(OldWire.sealed_copy(dictionary, "parity_fingerprint")) == var_to_bytes(NewWire.sealed_copy(dictionary, "parity_fingerprint")), label + " Wire sealed DTO bytes")
		_expect(var_to_bytes(OldFacility._seal(dictionary, "parity_fingerprint")) == var_to_bytes(NewFacility._seal(dictionary, "parity_fingerprint")), label + " Facility sealed DTO bytes")


func _test_native_workload() -> void:
	var owner: Node = Owner.new()
	root.add_child(owner)
	owner.set_process(false)
	var combat: Node = Combat.new()
	root.add_child(combat)
	combat.set_process(false)
	var binding: Dictionary = owner.bind_combat_owner(combat)
	_expect(bool(binding.get("accepted", false)), "actual Owner binds its production Combat owner")
	var config: Dictionary = {"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED", "map_seed": 900626424}
	var started: Dictionary = owner.start_new_game(8, 900626424, false, false, config)
	_expect(bool(started.get("accepted", false)), "actual 8-player 16-region owner starts")
	if not bool(started.get("accepted", false)):
		owner.free()
		combat.free()
		return
	owner.set_process(false)
	var facility_outer: Dictionary = owner.get("_facility_state")
	var facility_state: Dictionary = facility_outer.get("facility_substate", {})
	var state_before: PackedByteArray = var_to_bytes(facility_state)
	var viewer_id: String = owner.local_player_id()
	var snapshot: Dictionary = owner.player_snapshot(viewer_id)
	var map_projection: Dictionary = snapshot.get("map_player_projection", {})
	_expect(not map_projection.is_empty(), "actual native sealed map projection exists")
	_expect(bool(OldFacility.validation_report(facility_state).get("valid", false)), "independent baseline validates actual large facility state")
	_compare_both(map_projection, "native.map_projection")
	_compare_both(facility_state, "native.facility_state")
	var old_public: Dictionary = OldFacility.public_projection(facility_state)
	var new_public: Dictionary = NewFacility.public_projection(facility_state)
	_expect(not old_public.is_empty() and var_to_bytes(old_public) == var_to_bytes(new_public), "actual full public facility DTO exact bytes")
	_compare_both(old_public, "native.public_facility_dto")
	for player_variant in facility_state.get("player_ids", []) as Array:
		var player_id: String = str(player_variant)
		var old_player: Dictionary = OldFacility.player_projection(facility_state, player_id)
		var new_player: Dictionary = NewFacility.player_projection(facility_state, player_id)
		_expect(not old_player.is_empty() and var_to_bytes(old_player) == var_to_bytes(new_player), "actual player facility DTO exact bytes " + player_id)
	for popup_variant in (map_projection.get("region_popup_by_id", {}) as Dictionary).values():
		_compare_both(popup_variant, "native.full_popup")
	_expect(var_to_bytes(facility_state) == state_before, "actual native facility authority unchanged")
	_measure(facility_state, "native.facility_state")
	_measure(map_projection, "native.map_projection")
	owner.free()
	combat.free()


func _measure(value: Variant, label: String) -> void:
	var legacy_wire: Array = []
	var native_wire: Array = []
	var legacy_facility: Array = []
	var native_facility: Array = []
	for index in range(3):
		var started: int = Time.get_ticks_usec()
		OldWire.canonical_json(value)
		legacy_wire.append(Time.get_ticks_usec() - started)
		started = Time.get_ticks_usec()
		NewWire.canonical_json(value)
		native_wire.append(Time.get_ticks_usec() - started)
		started = Time.get_ticks_usec()
		OldFacility._canonical_json(value)
		legacy_facility.append(Time.get_ticks_usec() - started)
		started = Time.get_ticks_usec()
		NewFacility._canonical_json(value)
		native_facility.append(Time.get_ticks_usec() - started)
	_cost_rows.append({"case": label, "input_variant_bytes": var_to_bytes(value).size(), "wire_old_us": legacy_wire, "wire_native_us": native_wire, "facility_old_us": legacy_facility, "facility_native_us": native_facility})


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
