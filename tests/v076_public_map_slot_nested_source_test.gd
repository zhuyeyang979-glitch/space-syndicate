extends SceneTree

const Presenter := preload("res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd")
const MapAdapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const Bench := preload("res://scripts/v074/player/v074_player_map_projection_bench.gd")
const Support := preload("res://tests/v074_planet_test_support.gd")
const EXPECTED_SOURCE_SHA := {
  "res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd": "6F64A199927250B4B54E0240E525077AD19ED9BF10203411A0807102F3B5B0A4",
  "res://scripts/v074/player/v074_player_map_projection_adapter.gd": "E382C9A54CC2CB91074CA31949D6E941D46F77386B00E86DF2EEDDA262F91391",
  "res://scripts/v074/player/v074_region_popup_dto_v1.gd": "0DA7050C20961D5EDC92617F6343E15467183C59DADDB95DEE12444808E37621",
  "res://scripts/v074/player/v074_player_map_projection_bench.gd": "131DAEBFECF4035C9FE09D918C0C9F006D3EF0D3C26971ADFA91190BB536BCAD",
  "res://scripts/semantic/semantic_wire_v1.gd": "64B9D6805EFCCDB3BECEEC7D5BCAC34122BCA8D3F44C6682AE902BBE67F10DCA",
  "res://tests/v074_planet_test_support.gd": "4328103424BDA555E29D629C577CF5FD3E9CD53241574C8C806BBCD01A32ADA6"
}

var _checks: int = 0
var _failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	for path_value in EXPECTED_SOURCE_SHA.keys():
		var path: String = str(path_value)
		_expect(FileAccess.get_sha256(path).to_upper() == EXPECTED_SOURCE_SHA[path], "exact source " + path)
	if not _failures.is_empty():
		_finish()
		return
	var map_receipt: Dictionary = Bench.make_map_receipt(6)
	var map_adapter := MapAdapter.new()
	var nested: Dictionary = map_adapter.adapt("player.local", map_receipt, Bench.make_public_facilities(6), [])
	_expect(not nested.is_empty(), "real MapAdapter produced nested public DTO")
	var upstream_valid: bool = bool(MapAdapter.validation_report(nested).get("valid", false))
	_expect(upstream_valid, "upstream sealed schema and privacy validation")
	if nested.is_empty() or not upstream_valid or not (nested.get("public_facility_slots") is Array):
		_expect(false, "producer public slots Array required")
		_finish()
		return
	var public_rows: Array = nested["public_facility_slots"] as Array
	_expect(not public_rows.is_empty(), "producer public slots must be nonempty for this fixture")
	if public_rows.is_empty():
		_finish()
		return
	var outer: Dictionary = {
		"ruleset_id": "v0.7.5", "viewer_id": "player.local",
		"map_fingerprint": map_receipt["map_fingerprint"],
		"facility_contention": {"phase": "submission"},
		"map_player_projection": nested,
	}
	var presenter := Presenter.new()
	var input_bytes: PackedByteArray = var_to_bytes(outer)
	_expect(var_to_bytes(_rows(presenter, outer)) == var_to_bytes(public_rows), "absent legacy keys use exact authorized public rows")
	_expect(_private_field_count(nested) == 0, "private input stock and logistics stripped by producer")
	var receipt := Support.build_receipt(6, "STANDARD")
	receipt.map_fingerprint = str(map_receipt["map_fingerprint"])
	var payload: Dictionary = presenter.build_map_view_payload(receipt, outer)
	var snapshot_value: Variant = payload.get("snapshot")
	_expect(snapshot_value is Object, "real Presenter payload snapshot")
	if not (snapshot_value is Object):
		_finish()
		return
	var snapshot: Object = snapshot_value as Object
	var markers_value: Variant = snapshot.get("city_markers")
	_expect(markers_value is Array, "city marker Array")
	if not (markers_value is Array):
		_finish()
		return
	var markers: Array = markers_value as Array
	var expected_occupied: int = 0
	var expected_slot_ids: Array[String] = []
	for row_value in public_rows:
		_expect(row_value is Dictionary, "producer public row Dictionary")
		if not (row_value is Dictionary):
			_finish()
			return
		var row: Dictionary = row_value as Dictionary
		if row.get("occupancy") == "occupied":
			expected_occupied += 1
			expected_slot_ids.append(str(row.get("slot_id", "")))
	var marker_slot_ids: Array[String] = []
	for marker_value in markers:
		_expect(marker_value is Dictionary, "rendered public marker Dictionary")
		if not (marker_value is Dictionary):
			_finish()
			return
		var marker: Dictionary = marker_value as Dictionary
		marker_slot_ids.append(str(marker.get("slot_id", "")))
		expect_marker_public(marker)
	expected_slot_ids.sort()
	marker_slot_ids.sort()
	_expect(expected_occupied > 0 and markers.size() == expected_occupied, "every occupied authorized slot renders once")
	_expect(marker_slot_ids == expected_slot_ids, "original public slot identity preserved")
	_expect(_private_field_count(markers) == 0, "no private fields in markers")
	_expect(var_to_bytes(outer) == input_bytes, "rendering does not mutate source Array or nested DTO")
	var geometry: Dictionary = payload.get("authoritative_surface", {}) as Dictionary
	_expect(geometry.get("geometry_source") == "MapGenesisReceiptV1", "original authorized geometry")
	_expect(int(geometry.get("presentation_generated_terrain_count", -1)) == 0, "no generated gameplay terrain")

	var top_empty: Dictionary = outer.duplicate(true)
	top_empty["public_facility_slots"] = []
	_expect(_rows(presenter, top_empty).is_empty(), "top explicit empty Array stays authoritative")
	var legacy_empty: Dictionary = outer.duplicate(true)
	legacy_empty["facility_contention"] = {"public_facility_slots": []}
	_expect(_rows(presenter, legacy_empty).is_empty(), "legacy explicit empty Array stays authoritative")
	var legacy_invalid: Dictionary = outer.duplicate(true)
	legacy_invalid["facility_contention"] = {"public_facility_slots": "invalid"}
	_expect(_rows(presenter, legacy_invalid).is_empty(), "legacy malformed present field does not fall through")
	var one_row: Array = [public_rows[0]]
	var top_wins: Dictionary = outer.duplicate(true)
	top_wins["public_facility_slots"] = one_row
	top_wins["facility_contention"] = {"public_facility_slots": []}
	_expect(var_to_bytes(_rows(presenter, top_wins)) == var_to_bytes(one_row), "top Array wins over legacy and nested")
	var legacy_wins: Dictionary = outer.duplicate(true)
	legacy_wins["facility_contention"] = {"public_facility_slots": one_row}
	_expect(var_to_bytes(_rows(presenter, legacy_wins)) == var_to_bytes(one_row), "legacy nonempty Array wins over nested")
	var legacy_only: Dictionary = Support.public_projection(receipt)
	var legacy_payload: Dictionary = presenter.build_map_view_payload(receipt, legacy_only)
	var legacy_snapshot_value: Variant = legacy_payload.get("snapshot")
	_expect(legacy_snapshot_value is Object, "legacy snapshot Object")
	if not (legacy_snapshot_value is Object):
		_finish()
		return
	var legacy_snapshot: Object = legacy_snapshot_value as Object
	var legacy_markers_value: Variant = legacy_snapshot.get("city_markers")
	_expect(legacy_markers_value is Array, "legacy marker Array")
	if not (legacy_markers_value is Array):
		_finish()
		return
	var legacy_markers: Array = legacy_markers_value as Array
	_expect(legacy_markers.size() == 3, "old Support legacy factory market warehouse path unchanged")
	_expect(_private_field_count(legacy_markers) == 0, "legacy renderer privacy filter unchanged")
	_expect(_rows(presenter, outer, "public_routes").is_empty(), "fallback scope only public facility slots")

	var bad_fields: Dictionary = {
		"schema_version": [2, 1.0, "1"],
		"projection_id": ["unknown.projection"],
		"adapter_id": ["unknown.adapter"],
		"ruleset_id": ["v0.7.5"],
		"visibility_scope_id": ["public_only"],
		"viewer_id": ["player.other", ""],
		"map_fingerprint": ["different"],
		"public_facility_slots": [null, {}],
	}
	for field_value in bad_fields.keys():
		var field: String = str(field_value)
		for bad_value in bad_fields[field] as Array:
			var changed: Dictionary = outer.duplicate(true)
			var changed_nested: Dictionary = changed["map_player_projection"] as Dictionary
			changed_nested[field] = bad_value
			_expect(_rows(presenter, changed).is_empty(), "nested mismatch fails closed " + field + " " + str(bad_value))
	for missing_value in ["schema_version", "viewer_id", "map_fingerprint", "public_facility_slots"]:
		var missing: Dictionary = outer.duplicate(true)
		(missing["map_player_projection"] as Dictionary).erase(missing_value)
		_expect(_rows(presenter, missing).is_empty(), "missing nested field " + str(missing_value))
	for wrong_outer_value in ["viewer_id", "map_fingerprint"]:
		var wrong_outer: Dictionary = outer.duplicate(true)
		wrong_outer[wrong_outer_value] = ""
		_expect(_rows(presenter, wrong_outer).is_empty(), "empty outer binding " + str(wrong_outer_value))
	var no_nested: Dictionary = outer.duplicate(true)
	no_nested.erase("map_player_projection")
	_expect(_rows(presenter, no_nested).is_empty(), "missing nested DTO remains empty")
	_finish()

func _rows(presenter: RefCounted, outer: Dictionary, key: String = "public_facility_slots") -> Array:
	var value: Variant = presenter.call("_projection_rows", outer, key)
	_expect(value is Array, "reader returned Array")
	return value as Array if value is Array else []

func expect_marker_public(marker: Dictionary) -> void:
	_expect(str(marker.get("facility_type", "")) in ["factory", "market", "warehouse"], "original supported facility asset")
	_expect(not str(marker.get("region_id", "")).is_empty(), "public target region kept")
	_expect(not str(marker.get("slot_id", "")).is_empty(), "public slot kept")

func _private_field_count(value: Variant) -> int:
	var count: int = 0
	if value is Dictionary:
		for key_value in (value as Dictionary).keys():
			var key: String = str(key_value)
			if key in ["private_stock", "warehouse_stock", "private_logistics_plan", "owner_private_source_rows", "ai_private_decision_trace"]:
				count += 1
			count += _private_field_count((value as Dictionary)[key_value])
	elif value is Array:
		for child in value as Array:
			count += _private_field_count(child)
	return count

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)

func _finish() -> void:
	print("V076_PUBLIC_MAP_SLOT_NESTED_SOURCE|status=%s|passed=%d|total=%d|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)
