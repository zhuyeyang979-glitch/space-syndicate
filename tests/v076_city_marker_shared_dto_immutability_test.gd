extends SceneTree

# Focused production-scene alias regression. This is component evidence only;
# natural C4/army/fullscreen acceptance remains a separate real-main path.
const MarkerScene := preload("res://scenes/ui/map/PlanetCityMarker.tscn")
const EXPECTED_MARKER_SOURCE := "FB1500DA5D9ECD8902F72928A96F6B73E9AE589EAB4FBA0B7B57CB5CF0E23B51"
var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures.append(text)


func _run() -> void:
	_expect(FileAccess.get_sha256("res://scripts/ui/map/planet_city_marker.gd").to_upper() == EXPECTED_MARKER_SOURCE,
		"exact candidate source is required")
	if not failures.is_empty():
		_finish()
		return
	var first := MarkerScene.instantiate() as Control
	var second := MarkerScene.instantiate() as Control
	root.add_child(first)
	root.add_child(second)
	await process_frame
	var original: Dictionary = {
		"marker_id": "alias-probe.marker", "facility_id": "alias-probe.facility",
		"slot_id": "alias-probe.slot", "region_id": "alias-probe.region",
		"facility_type": "factory", "level": 1, "damage_points": 0,
		"damage_revision": 0, "active": true, "compact": true,
		"position": Vector2(123.0, 456.0), "products": ["industry"],
	}
	first.call("configure", original)
	second.call("configure", original)
	var changed := original.duplicate(true)
	changed["damage_points"] = 2
	changed["damage_revision"] = 1
	changed["active"] = false
	var exact_before := var_to_bytes(changed)
	_expect(bool(first.call("update_projection", Vector2(211.0, 233.0), true, changed)),
		"first signature-changing projection uses its real production branch")
	_expect(var_to_bytes(changed) == exact_before and not changed.has("screen_position"),
		"first view does not add geometry to caller's shared public marker DTO")
	_expect(int(first.get("_damage_points")) == 2,
		"first view still renders the changed world damage")
	_expect(bool(second.call("update_projection", Vector2(811.0, 733.0), true, changed)),
		"second view independently consumes the same original DTO")
	_expect(var_to_bytes(changed) == exact_before and not changed.has("screen_position"),
		"second view also leaves the shared public DTO byte-identical")
	_expect(int(second.get("_damage_points")) == 2,
		"second view preserves the changed world damage")
	await process_frame
	_expect(first.position.distance_to(second.position) > 100.0,
		"the two Controls retain different projected screen positions")
	var preexisting := changed.duplicate(true)
	preexisting["screen_position"] = Vector2(-999.0, -888.0)
	preexisting["damage_revision"] = 2
	var preexisting_before := var_to_bytes(preexisting)
	_expect(bool(first.call("update_projection", Vector2(321.0, 345.0), true, preexisting)),
		"changed signature also consumes a DTO with an existing field")
	_expect(var_to_bytes(preexisting) == preexisting_before,
		"an existing caller geometry field is never overwritten")
	first.queue_free()
	second.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("V076_CITY_MARKER_SHARED_DTO_IMMUTABILITY|" + JSON.stringify({
		"schema": "V076CityMarkerSharedDtoImmutabilityV1",
		"passed": failures.is_empty(), "checks": checks, "failures": failures,
		"production_scene": "res://scenes/ui/map/PlanetCityMarker.tscn",
		"natural_gameplay": false, "human_green": false, "fluency_acceptance": false,
	}))
	quit(0 if failures.is_empty() else 1)