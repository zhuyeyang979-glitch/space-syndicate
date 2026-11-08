extends SceneTree

const Policy := preload(
	"res://scripts/v075/region/v075_region_integrity_standard_policy_v1.gd"
)

const COLORS := [
	"life", "energy", "industry", "technology", "commerce", "shipping",
]

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_contract()
	_test_day_night_integrity_matrix()
	_test_fraction_rounding()
	_test_shared_region_applied_once_per_facility()
	_test_regions_do_not_mix()
	_test_unknown_fails_closed()
	_test_empty_region_is_explicit()
	_finish()


func _test_contract() -> void:
	var contract := Policy.contract_report()
	_expect(
		bool(contract.get("production_approved", false))
			and int(contract.get("gameplay_owner_count", -1)) == 0
			and int(contract.get("gameplay_write_count", -1)) == 0
			and int(contract.get("rng_draw_count", -1)) == 0
			and int(contract.get("commodity_connection_count", -1)) == 0,
		"policy is production-approved pure standard-economy projection"
	)


func _test_day_night_integrity_matrix() -> void:
	var expected := {
		"dark.0": [0, 0],
		"dark.5000": [5000, 500],
		"dark.10000": [10000, 1000],
		"sunlit.0": [0, 0],
		"sunlit.5000": [10000, 1000],
		"sunlit.10000": [20000, 2000],
	}
	for solar_state in ["dark", "sunlit"]:
		for integrity_bp in [0, 5000, 10000]:
			var enriched := _enriched(solar_state, integrity_bp)
			var rows := enriched.get("rows", []) as Array
			var row := rows[0] as Dictionary if rows.size() == 1 else {}
			var gdp := Policy.completed_standard_gdp_milli(
				"player.local",
				["player.local"],
				[_slot("region.alpha", "player.local", "life")],
				rows,
				_zero_colors()
			)
			var key := "%s.%d" % [solar_state, integrity_bp]
			var wanted := expected.get(key, []) as Array
			_expect(
				bool(enriched.get("accepted", false))
					and bool(gdp.get("accepted", false))
					and int(row.get("facility_efficiency_multiplier_bps", -1)) == int(wanted[0])
					and int((gdp.get("gdp_milli", {}) as Dictionary).get("life", -1)) == int(wanted[1]),
				"%s %d bp composes to expected efficiency and GDP" % [solar_state, integrity_bp]
			)


func _test_fraction_rounding() -> void:
	var dark := _enriched("dark", 3333)
	var sunlit := _enriched("sunlit", 3333)
	var dark_gdp := Policy.completed_standard_gdp_milli(
		"player.local", ["player.local"],
		[_slot("region.alpha", "player.local", "life")],
		dark.get("rows", []) as Array, _zero_colors()
	)
	var sunlit_gdp := Policy.completed_standard_gdp_milli(
		"player.local", ["player.local"],
		[_slot("region.alpha", "player.local", "life")],
		sunlit.get("rows", []) as Array, _zero_colors()
	)
	_expect(
		int((dark_gdp.get("gdp_milli", {}) as Dictionary).get("life", -1)) == 333
			and int((sunlit_gdp.get("gdp_milli", {}) as Dictionary).get("life", -1)) == 666,
		"3333 bp floors to 333 dark and 666 sunlit without minting"
	)


func _test_shared_region_applied_once_per_facility() -> void:
	var rows := (_enriched("sunlit", 5000).get("rows", []) as Array)
	var result := Policy.completed_standard_gdp_milli(
		"player.local", ["player.local"],
		[
			_slot("region.alpha", "player.local", "life"),
			_slot("region.alpha", "player.local", "energy"),
		],
		rows, _zero_colors()
	)
	var gdp := result.get("gdp_milli", {}) as Dictionary
	_expect(
		int(gdp.get("life", -1)) == 1000
			and int(gdp.get("energy", -1)) == 1000,
		"shared 50 percent region integrity applies once to each sunlit facility"
	)


func _test_regions_do_not_mix() -> void:
	var base := [_solar("region.alpha", "sunlit"), _solar("region.beta", "dark")]
	var projection := _projection([
		_integrity("region.alpha", 2500),
		_integrity("region.beta", 10000),
	])
	var enriched := Policy.enrich_region_solar_rows(base, projection)
	var result := Policy.completed_standard_gdp_milli(
		"player.local", ["player.local"],
		[
			_slot("region.alpha", "player.local", "life"),
			_slot("region.beta", "player.local", "energy"),
		],
		enriched.get("rows", []) as Array, _zero_colors()
	)
	var gdp := result.get("gdp_milli", {}) as Dictionary
	_expect(
		int(gdp.get("life", -1)) == 500
			and int(gdp.get("energy", -1)) == 1000,
		"different regions retain independent solar and integrity"
	)


func _test_unknown_fails_closed() -> void:
	var row := _integrity("region.alpha", 0)
	row["retained_status"] = "unknown"
	row["retained_current_hp"] = null
	row["retained_max_hp"] = null
	row["retained_integrity_basis_points"] = null
	row["retained_reason_code"] = "history_journal_incomplete"
	var enriched := Policy.enrich_region_solar_rows(
		[_solar("region.alpha", "sunlit")], _projection([row])
	)
	var gdp := Policy.completed_standard_gdp_milli(
		"player.local", ["player.local"],
		[_slot("region.alpha", "player.local", "life")],
		enriched.get("rows", []) as Array, _zero_colors()
	)
	_expect(
		bool(enriched.get("accepted", false))
			and not bool(gdp.get("accepted", true))
			and str(gdp.get("reason_code", "")) == "standard_gdp_region_integrity_unknown",
		"unknown history remains visible but standard GDP fails closed"
	)


func _test_empty_region_is_explicit() -> void:
	var row := _integrity("region.alpha", 0)
	row["retained_status"] = "empty"
	row["retained_current_hp"] = 0
	row["retained_max_hp"] = 0
	row["retained_integrity_basis_points"] = null
	row["occupied_facility_count"] = 0
	var enriched := Policy.enrich_region_solar_rows(
		[_solar("region.alpha", "dark")], _projection([row])
	)
	var result_row := ((enriched.get("rows", []) as Array)[0]) as Dictionary
	_expect(
		bool(enriched.get("accepted", false))
			and str(result_row.get("region_integrity_status", "")) == "empty"
			and int(result_row.get("facility_efficiency_multiplier_bps", -1)) == 0,
		"empty region is explicit and never fabricated as full integrity"
	)


func _enriched(solar_state: String, integrity_bp: int) -> Dictionary:
	return Policy.enrich_region_solar_rows(
		[_solar("region.alpha", solar_state)],
		_projection([_integrity("region.alpha", integrity_bp)])
	)


func _solar(region_id: String, state: String) -> Dictionary:
	var sunlit := state == "sunlit"
	return {
		"region_id": region_id,
		"solar_state": state,
		"sunlit": sunlit,
		"surface_dot_sun": 1.0 if sunlit else -1.0,
		"facility_efficiency_multiplier": 2.0 if sunlit else 1.0,
		"solar_efficiency_multiplier_bps": 20000 if sunlit else 10000,
		"unified_track_supply_affected": false,
	}


func _integrity(region_id: String, bp: int) -> Dictionary:
	return {
		"region_id": region_id,
		"retained_status": "known",
		"retained_reason_code": "",
		"retained_current_hp": bp,
		"retained_max_hp": 10000,
		"retained_integrity_basis_points": bp,
		"occupied_facility_count": 1,
		"retained_destroyed_slot_count": 0,
	}


func _projection(rows: Array) -> Dictionary:
	return {"status": "ready", "regions": rows}


func _slot(region_id: String, owner_id: String, color: String) -> Dictionary:
	return {
		"region_id": region_id,
		"owner_id": owner_id,
		"industry_id": color,
		"occupancy": "occupied",
	}


func _zero_colors() -> Dictionary:
	var result := {}
	for color in COLORS:
		result[color] = 0
	return result


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error("V075_REGION_INTEGRITY_STANDARD_POLICY_TEST_FAIL|%s" % message)


func _finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	print(
		"V075_REGION_INTEGRITY_STANDARD_POLICY_TEST|status=%s|checks=%d|failures=%d"
		% [status, _checks, _failures.size()]
	)
	quit(0 if _failures.is_empty() else 1)
