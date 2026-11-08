extends SceneTree

const CountedOwner := preload("res://tests/fixtures/v074_player_map_counted_owner.gd")
const Adapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const CASES := [
	{"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"},
	{"region_count": 18, "geography_complexity": "COMPLEX", "land_ocean_profile": "ARCHIPELAGO"},
]
const SAMPLES := 5
const ITERATIONS := 3

var _checks := 0
var _failures: Array[String] = []
var _cost_rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for case_variant in CASES:
		_run_case(case_variant as Dictionary)
	print("V074_PLAYER_MAP_SAME_CALL_LEGAL_REUSE_TEST|status=%s|passed=%d|total=%d|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	print("V074_PLAYER_MAP_SAME_CALL_LEGAL_REUSE_COST|%s" % JSON.stringify({
		"scope": "native_v074_player_snapshot_component_only",
		"fluidity_proven": false, "samples": SAMPLES, "iterations_per_sample": ITERATIONS, "rows": _cost_rows,
	}))
	quit(0 if _failures.is_empty() else 1)


func _run_case(config: Dictionary) -> void:
	var label := "%d.%s.%s" % [int(config.get("region_count", 0)), config.get("geography_complexity"), config.get("land_ocean_profile")]
	var owner := CountedOwner.new()
	root.add_child(owner)
	owner.set_process(false)
	var request := config.duplicate(true)
	request["map_seed"] = 900626424
	var started := owner.start_new_game(4, 900626424, false, false, request)
	_expect(bool(started.get("accepted", false)), "%s native match starts" % label)
	if not bool(started.get("accepted", false)):
		owner.free()
		return
	owner.set_process(false)
	var local_id := owner.local_player_id()
	var before := _authority_bytes(owner)
	owner.reuse_same_call = false
	owner.legal_call_count = 0
	var legacy := owner.player_snapshot(local_id)
	_expect(owner.legal_call_count == 2, "%s former map flow makes two native legal producer calls" % label)
	owner.reuse_same_call = true
	owner.legal_call_count = 0
	var reused := owner.player_snapshot(local_id)
	_expect(owner.legal_call_count == 1, "%s same-call flow makes one native legal producer call" % label)
	_expect(not legacy.is_empty() and not reused.is_empty(), "%s both native snapshots build" % label)
	_expect(var_to_bytes(legacy) == var_to_bytes(reused), "%s complete native outer snapshot bytes remain exact" % label)
	_expect(var_to_bytes(legacy.get("map_player_projection", {})) == var_to_bytes(reused.get("map_player_projection", {})), "%s complete sealed map projection bytes remain exact" % label)
	_expect(_authority_bytes(owner) == before, "%s reused legal read leaves authoritative map/RNG/assets/facilities/solar/batch unchanged" % label)
	var legal := reused.get("legal_actions", []) as Array
	var legal_before := var_to_bytes(legal)
	var adapter := Adapter.new()
	var projection := adapter.adapt(local_id, owner.call("_player_map_receipt", true), owner.call("_public_facility_slots"), legal)
	_expect(not projection.is_empty() and bool(Adapter.validation_report(projection).get("valid", false)), "%s same-call legal source still passes final map validation" % label)
	_expect(var_to_bytes(legal) == legal_before, "%s adapter does not mutate reused legal Array" % label)
	for invalid in [{}, {"legal_actions": null}, {"legal_actions": "invalid"}, {"legal_actions": 123}, {"legal_actions": {}}, {"legal_actions": PackedStringArray()}]:
		owner.legal_call_count = 0
		var recovered := owner.call("_player_map_legal_actions", invalid, local_id) as Array
		_expect(owner.legal_call_count == 1, "%s missing/non-Array same-call legal data falls back exactly once" % label)
		_expect(var_to_bytes(recovered) == legal_before, "%s fallback uses complete current native legal data" % label)
	owner.legal_call_count = 0
	var empty := owner.call("_player_map_legal_actions", {"legal_actions": []}, local_id) as Array
	_expect(empty.is_empty() and owner.legal_call_count == 0, "%s legitimate empty Array is reused without producer fallback" % label)
	owner.legal_call_count = 0
	var valid := owner.call("_player_map_legal_actions", reused, local_id) as Array
	_expect(var_to_bytes(valid) == legal_before and owner.legal_call_count == 0, "%s complete valid same-call Array is reused without producer fallback" % label)
	_measure_cost(owner, local_id, label)
	_expect(_authority_bytes(owner) == before, "%s timing reads leave authority unchanged" % label)
	owner.free()


func _measure_cost(owner: Node, viewer_id: String, label: String) -> void:
	var old_samples: Array = []
	var new_samples: Array = []
	for reuse in [false, true]:
		owner.set("reuse_same_call", reuse)
		owner.player_snapshot(viewer_id)
	for sample in range(SAMPLES):
		var order := [false, true] if sample % 2 == 0 else [true, false]
		for reuse in order:
			owner.set("reuse_same_call", reuse)
			owner.set("legal_call_count", 0)
			var started := Time.get_ticks_usec()
			for _iteration in range(ITERATIONS):
				owner.player_snapshot(viewer_id)
			var elapsed := float(Time.get_ticks_usec() - started) / ITERATIONS
			_expect(int(owner.get("legal_call_count")) == ITERATIONS * (1 if reuse else 2), "%s measured flow has exact legal producer count" % label)
			(new_samples if reuse else old_samples).append(elapsed)
	owner.set("reuse_same_call", true)
	var old_median := _median(old_samples)
	var new_median := _median(new_samples)
	_cost_rows.append({
		"case": label, "old_snapshot_us_samples": old_samples, "same_call_snapshot_us_samples": new_samples,
		"old_snapshot_median_us": old_median, "same_call_snapshot_median_us": new_median,
		"snapshot_saved_percent": 100.0 * (1.0 - new_median / maxf(1.0, old_median)),
		"old_legal_calls_per_snapshot": 2, "same_call_legal_calls_per_snapshot": 1,
	})


func _authority_bytes(owner: Node) -> PackedByteArray:
	return var_to_bytes({
		"map": owner.map_genesis_receipt(), "sun": owner.get("_current_sun_direction"),
		"asset_state": owner.get("_asset_state"), "facility_state": owner.get("_facility_state"),
		"solar_state": owner.get("_solar_state"), "region_sunlit": owner.get("_region_sunlit"),
		"batch_number": owner.get("_batch_number"),
	})


func _median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[int(sorted.size() / 2)])


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
