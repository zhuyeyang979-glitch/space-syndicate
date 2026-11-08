extends SceneTree

const REGION_A := "region.alpha"
const REGION_B := "region.beta"
const COLORS := [
	"life", "energy", "industry", "technology", "commerce", "shipping",
]

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_policy_owner_boundary()
	_test_adapter_known_empty_unknown()
	await _test_district_player_text()
	_test_production_wiring_source()
	_finish()


func _test_policy_owner_boundary() -> void:
	var policy: Script = load(
		"res://scripts/v075/region/v075_region_integrity_standard_policy_v1.gd"
	) as Script
	var enriched: Dictionary = policy.call(
		"enrich_region_solar_rows",
		[_solar(REGION_A, true), _solar(REGION_B, false)],
		_projection([
			_integrity(REGION_A, "known", 4, 8, 5000, 0, 2),
			_integrity(REGION_B, "empty", 0, 0, null, 0, 0),
		])
	)
	var rows := enriched.get("rows", []) as Array
	var alpha := _row(rows, REGION_A)
	var beta := _row(rows, REGION_B)
	var gdp: Dictionary = policy.call(
		"completed_standard_gdp_milli",
		"player.local",
		["player.local"],
		[
			_slot(REGION_A, "player.local", "life"),
			_slot(REGION_A, "player.local", "energy"),
		],
		rows,
		_zero_colors()
	)
	_expect(
		bool(enriched.get("accepted", false))
			and rows.size() == 2
			and int(alpha.get("facility_efficiency_multiplier_bps", -1)) == 10000
			and int(beta.get("facility_efficiency_multiplier_bps", -1)) == 0,
		"approved policy composes retained integrity with day/night once per region"
	)
	_expect(
		bool(gdp.get("accepted", false))
			and int((gdp.get("gdp_milli", {}) as Dictionary).get("life", -1)) == 1000
			and int((gdp.get("gdp_milli", {}) as Dictionary).get("energy", -1)) == 1000
			and _sum(gdp.get("gdp_milli", {}) as Dictionary) == 2000,
		"standard GDP applies the shared region multiplier once per owned facility"
	)
	policy = null


func _test_adapter_known_empty_unknown() -> void:
	var adapter: Script = load(
		"res://scripts/v075/region/v075_region_integrity_planet_presentation_adapter_v1.gd"
	) as Script
	var districts := [
		_district(REGION_A, true),
		_district(REGION_B, false),
		_district("region.gamma", false),
	]
	var decorated: Dictionary = adapter.call("decorate_districts", districts, [
		_enriched_solar(REGION_A, true, "known", 3, 12, 2500, 5000),
		_enriched_solar(REGION_B, false, "empty", 0, 0, null, 0),
		_enriched_solar("region.gamma", false, "unknown", 0, 0, null, 0),
	])
	var result := decorated.get("districts", []) as Array
	_expect(
		bool(decorated.get("accepted", false))
			and result.size() == 3
			and int((result[0] as Dictionary).get("hp", -1)) == 3
			and int((result[0] as Dictionary).get("max_hp", -1)) == 12,
		"formal map decorator carries exact public region HP"
	)
	_expect(
		str((result[1] as Dictionary).get("region_integrity_status", "")) == "empty"
			and str((result[2] as Dictionary).get("region_integrity_status", "")) == "unknown",
		"formal map decorator distinguishes empty from unknown history"
	)
	_expect(
		"实际 ×0.50" in str((result[0] as Dictionary).get("products", []))
			and "待同步" in str((result[2] as Dictionary).get("products", [])),
		"formal map decorator exposes actual efficiency without developer diagnostics"
	)
	adapter = null


func _test_district_player_text() -> void:
	var packed: PackedScene = load(
		"res://scenes/ui/map/PlanetDistrictNode.tscn"
	) as PackedScene
	var node := packed.instantiate()
	root.add_child(node)
	await process_frame
	var known := _district(REGION_A, true)
	known.merge({
		"index": 0,
		"name": "晨星区",
		"terrain": "city",
		"hp": 3,
		"max_hp": 12,
		"region_integrity_status": "known",
		"region_integrity_basis_points": 2500,
		"facility_efficiency_multiplier": 0.5,
		"products": ["日照｜实际 ×0.50"],
		"selected": true,
		"compact": false,
		"legal_target": true,
		"accent": "#38bdf8",
		"screen_position": Vector2(200, 120),
	})
	node.call("configure", known)
	var meta: Label = node.get_node("%DistrictMetaLabel")
	var state: Label = node.get_node("%DistrictStateLabel")
	var visible_text := "%s|%s|%s" % [meta.text, state.text, node.tooltip_text]
	_expect(
		"区域生命 3/12" in visible_text and "25%" in visible_text,
		"known district shows exact HP and compact bar percent"
	)
	_expect(
		"实际效率 ×0.50" in visible_text,
		"known district shows the actual composed facility efficiency"
	)
	_expect(
		"retained" not in visible_text
			and "reason" not in visible_text
			and "basis" not in visible_text
			and "候选" not in visible_text,
		"player district text contains no developer diagnostics"
	)
	var empty := known.duplicate(true)
	empty["region_integrity_status"] = "empty"
	empty["hp"] = 0
	empty["max_hp"] = 0
	empty["selected"] = false
	node.call("configure", empty)
	_expect(
		"尚无设施" in state.text and "尚无设施" in node.tooltip_text,
		"empty district is explicit and never shown as full health"
	)
	var unknown := empty.duplicate(true)
	unknown["region_integrity_status"] = "unknown"
	node.call("configure", unknown)
	_expect(
		"区域生命待同步" in state.text and "区域生命待同步" in node.tooltip_text,
		"unknown history stays visible instead of silently becoming full health"
	)
	node.queue_free()
	await process_frame
	packed = null
	await process_frame


func _test_production_wiring_source() -> void:
	var owner_source := _read("res://scripts/v075_runtime/v075_runtime_owner.gd")
	var screen_source := _read("res://scripts/ui/v075/v075_sample_game_screen.gd")
	var map_source := _read("res://scripts/ui/planet_map_view.gd")
	_expect(
		"_planet_presentation_adapter = RegionIntegrityPlanetAdapter.new()" in owner_source
			and "return _v075_standard_completed_gdp_milli(actor_id)" in owner_source,
		"owner reset and standard GDP are wired to the approved projection"
	)
	_expect(
		'snapshot["region_solar"] = _region_solar_projection()' in owner_source,
		"player snapshot cache refresh replaces stale integrity rows"
	)
	_expect(
		"_preview_planet_adapter = RegionIntegrityPlanetAdapter.new()" in screen_source
			and '"region_integrity_basis_points"' in map_source
			and '"facility_efficiency_multiplier"' in map_source,
		"preview and formal map view pass the same integrity fields"
	)


func _slot(region_id: String, owner_id: String, color: String) -> Dictionary:
	return {
		"region_id": region_id,
		"owner_id": owner_id,
		"industry_id": color,
		"occupancy": "occupied",
		"facility_type": "factory",
		"rank": 1,
		"damage_points": 0,
	}


func _solar(region_id: String, sunlit: bool) -> Dictionary:
	return {
		"region_id": region_id,
		"sunlit": sunlit,
		"solar_efficiency_multiplier_bps": 20000 if sunlit else 10000,
	}


func _enriched_solar(
	region_id: String,
	sunlit: bool,
	status: String,
	current_hp: int,
	max_hp: int,
	integrity_bp: Variant,
	effective_bp: int
) -> Dictionary:
	return {
		"region_id": region_id,
		"sunlit": sunlit,
		"solar_efficiency_multiplier_bps": 20000 if sunlit else 10000,
		"region_integrity_status": status,
		"region_integrity_current_hp": current_hp,
		"region_integrity_max_hp": max_hp,
		"region_integrity_basis_points": integrity_bp,
		"retained_destroyed_slot_count": 0,
		"facility_efficiency_multiplier_bps": effective_bp,
		"facility_efficiency_multiplier": float(effective_bp) / 10000.0,
	}


func _projection(rows: Array) -> Dictionary:
	return {"status": "ready", "regions": rows}


func _integrity(
	region_id: String,
	status: String,
	current_hp: int,
	max_hp: int,
	basis_points: Variant,
	destroyed_count: int,
	occupied_count: int
) -> Dictionary:
	return {
		"region_id": region_id,
		"retained_status": status,
		"retained_reason_code": "",
		"retained_current_hp": current_hp,
		"retained_max_hp": max_hp,
		"retained_integrity_basis_points": basis_points,
		"retained_destroyed_slot_count": destroyed_count,
		"occupied_facility_count": occupied_count,
	}


func _district(region_id: String, sunlit: bool) -> Dictionary:
	return {
		"region_id": region_id,
		"name": region_id,
		"terrain": "land",
		"sunlit": sunlit,
	}


func _row(rows: Array, region_id: String) -> Dictionary:
	for value in rows:
		var row := value as Dictionary
		if str(row.get("region_id", "")) == region_id:
			return row
	return {}


func _zero_colors() -> Dictionary:
	var result := {}
	for color in COLORS:
		result[color] = 0
	return result


func _sum(values: Dictionary) -> int:
	var result := 0
	for value in values.values():
		result += int(value)
	return result


func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var content := file.get_as_text()
	file.close()
	return content


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error("V075_REGION_INTEGRITY_RUNTIME_UI_INTEGRATION_TEST_FAIL|%s" % message)


func _finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	print(
		"V075_REGION_INTEGRITY_RUNTIME_UI_INTEGRATION_TEST|status=%s|checks=%d|failures=%d"
		% [status, _checks, _failures.size()]
	)
	quit(0 if _failures.is_empty() else 1)
