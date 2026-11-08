extends SceneTree

const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Combat := preload("res://scripts/v075/runtime/v075_combat_runtime_owner.gd")
const OldWire := preload("res://tests/fixtures/semantic_wire_old_canonical_reference.gd")
const NewWire := preload("res://tests/fixtures/semantic_wire_entry_local_candidate.gd")
const BaselineWire := preload("res://tests/fixtures/semantic_wire_b767_entry_reference.gd")
const OldFacility := preload("res://tests/fixtures/v074_facility_old_canonical_reference.gd")
const NewFacility := preload("res://tests/fixtures/v074_facility_native_json_candidate.gd")

var _checks: int = 0
var _failures: Array[String] = []
var _cost_rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_values()
	_test_entry_edges()
	_test_native_workload()
	print("SEMANTIC_WIRE_ENTRY_LOCAL_EXACT_PARITY_TEST|status=%s|passed=%d|total=%d|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	print("SEMANTIC_WIRE_ENTRY_LOCAL_EXACT_PARITY_COST|%s" % JSON.stringify({"component_only": true, "fluidity_proven": false, "rows": _cost_rows}))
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


	var baseline_fingerprint_us: Array = []
	var candidate_fingerprint_us: Array = []
	var baseline_seal_us: Array = []
	var candidate_seal_us: Array = []
	for index in range(3):
		var started: int = Time.get_ticks_usec()
		BaselineWire.fingerprint(value)
		baseline_fingerprint_us.append(Time.get_ticks_usec() - started)
		started = Time.get_ticks_usec()
		NewWire.fingerprint(value)
		candidate_fingerprint_us.append(Time.get_ticks_usec() - started)
		if value is Dictionary:
			started = Time.get_ticks_usec()
			BaselineWire.sealed_copy(value as Dictionary, "entry_measure_fingerprint")
			baseline_seal_us.append(Time.get_ticks_usec() - started)
			started = Time.get_ticks_usec()
			NewWire.sealed_copy(value as Dictionary, "entry_measure_fingerprint")
			candidate_seal_us.append(Time.get_ticks_usec() - started)
	_cost_rows.append({"case": label + ".entry_only", "input_variant_bytes": var_to_bytes(value).size(), "b767_fingerprint_us": baseline_fingerprint_us, "entry_local_fingerprint_us": candidate_fingerprint_us, "b767_seal_us": baseline_seal_us, "entry_local_seal_us": candidate_seal_us})


func _test_entry_edges() -> void:
	var typed_strings: Dictionary[String, String] = {"z": "last", "a": "first"}
	var typed_variants: Dictionary[String, Variant] = {"nested": {"items": ["a", true, 7]}, "bool": false}
	for value: Dictionary in [typed_strings, typed_variants, {}, {"": "empty key", "body": [true, -2]}]:
		var input_before: PackedByteArray = var_to_bytes(value)
		for field: String in ["parity_fingerprint", ""]:
			var old_sealed: Dictionary = OldWire.sealed_copy(value, field)
			var baseline_sealed: Dictionary = BaselineWire.sealed_copy(value, field)
			var new_sealed: Dictionary = NewWire.sealed_copy(value, field)
			_expect(var_to_bytes(old_sealed) == var_to_bytes(new_sealed), "entry typed-safe seal original exact bytes " + field)
			_expect(var_to_bytes(baseline_sealed) == var_to_bytes(new_sealed), "entry typed-safe seal b767 exact bytes " + field)
			_expect(old_sealed.keys() == new_sealed.keys(), "entry seal preserves insertion order " + field)
			if value.has(field):
				_expect(new_sealed.is_empty(), "entry rejects caller existing seal including empty field " + field)
			else:
				_expect(not new_sealed.is_empty() and NewWire.sealed_copy(new_sealed, field).is_empty(), "entry rejects returned existing seal including empty field " + field)
		_expect(var_to_bytes(value) == input_before, "entry typed-safe seal leaves caller input untouched")
	var omitted_inputs: Array = [
		{"seal": "old", "body": [true, 7]}, {"seal": "", "": "keep", "body": {}},
		{"seal": null, "body": true}, {"seal": 0.0, "body": true},
		{"seal": RefCounted.new(), "body": true}, {"seal": OldWire.MAX_SAFE_INTEGER + 1},
		{1: "invalid key", "seal": "old"}, {&"seal": "invalid key"},
	]
	for index in range(omitted_inputs.size()):
		var value: Variant = omitted_inputs[index]
		var input_before: PackedByteArray = var_to_bytes(value)
		for field: String in ["seal", "missing", ""]:
			_expect(OldWire.fingerprint(value, field) == NewWire.fingerprint(value, field), "entry original omitted-field fingerprint exact %d %s" % [index, field])
			_expect(BaselineWire.fingerprint(value, field) == NewWire.fingerprint(value, field), "entry b767 omitted-field fingerprint exact %d %s" % [index, field])
		_expect(var_to_bytes(value) == input_before, "entry omitted field does not mutate caller %d" % index)
		if index >= 2:
			_expect(NewWire.fingerprint(value, "seal").is_empty(), "entry invalid omitted field rejected before erasure %d" % index)
	var input: Dictionary = {"body": {"items": ["original"]}, "flag": true}
	var before: PackedByteArray = var_to_bytes(input)
	var sealed: Dictionary = NewWire.sealed_copy(input, "seal")
	var sealed_body: Dictionary = sealed["body"]
	var sealed_items: Array = sealed_body["items"]
	sealed_items[0] = "caller mutation"
	_expect(var_to_bytes(input) == before, "entry returned seal has no nested caller aliases")
	var scalar_values: Array = ["", true, false, 0, -OldWire.MAX_SAFE_INTEGER, OldWire.MAX_SAFE_INTEGER, ["a", true], typed_strings, typed_variants]
	for value: Variant in scalar_values:
		_expect(BaselineWire.fingerprint(value) == NewWire.fingerprint(value), "entry b767 scalar/container fingerprint exact")


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
