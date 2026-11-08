extends SceneTree

const Owner := preload("res://scripts/v074_runtime/v074_runtime_owner.gd")
const Adapter := preload("res://scripts/v074/player/v074_player_map_projection_adapter.gd")
const PopupDto := preload("res://scripts/v074/player/v074_region_popup_dto_v1.gd")
const Fixture := preload("res://scripts/v074/player/v074_player_map_projection_bench.gd")
const Wire := preload("res://scripts/semantic/semantic_wire_v1.gd")
const Genesis := preload("res://scripts/v074/map/v074_map_genesis_core.gd")
const GENESIS_FIELDS := [
	"ruleset_id", "map_id", "map_seed", "map_profile_id", "map_fingerprint",
	"region_count", "region_ids", "terrain_by_region", "adjacency_graph",
	"display_name_by_region",
]
const OMITTED_FIELDS := [
	"microgrid", "region_microcell_membership", "microcell_centers_unit_sphere",
	"region_boundaries_spherical", "region_boundary_lods_spherical",
	"shared_boundary_edges", "facility_slot_registry", "map_genesis_rng",
	"request", "current_sun_direction", "validation_summary",
]
const CASES := [
	{"region_count": 6, "geography_complexity": "SIMPLE", "land_ocean_profile": "BALANCED"},
	{"region_count": 12, "geography_complexity": "STANDARD", "land_ocean_profile": "CONTINENTAL"},
	{"region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"},
	{"region_count": 18, "geography_complexity": "COMPLEX", "land_ocean_profile": "ARCHIPELAGO"},
]
const COST_SAMPLES := 5
const RECEIPT_ITERATIONS := 16
const ADAPT_ITERATIONS := 3

var _checks := 0
var _failures: Array[String] = []
var _cost_rows: Array = []
var _parity_rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var empty_owner := Owner.new()
	_expect((empty_owner.call("_player_map_receipt", true) as Dictionary).is_empty(), "unbound native map rejects narrow read")
	empty_owner.free()
	for case_variant in CASES:
		_run_case(case_variant as Dictionary)
	print("V074_PLAYER_MAP_NARROW_INPUT_TEST|status=%s|passed=%d|total=%d|details=%s" % [
		"PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	print("V074_PLAYER_MAP_NARROW_INPUT_PARITY|%s" % JSON.stringify(_parity_rows))
	print("V074_PLAYER_MAP_NARROW_INPUT_COST|%s" % JSON.stringify({
		"scope": "native_receipt_and_map_adapter_component_only",
		"fluidity_proven": false, "samples": COST_SAMPLES,
		"receipt_iterations_per_sample": RECEIPT_ITERATIONS,
		"adapt_iterations_per_sample": ADAPT_ITERATIONS, "rows": _cost_rows,
	}))
	quit(0 if _failures.is_empty() else 1)


func _run_case(config: Dictionary) -> void:
	var region_count := int(config.get("region_count", 0))
	var label := "%d.%s.%s" % [region_count, config.get("geography_complexity"), config.get("land_ocean_profile")]
	var owner := Owner.new()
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
	var source := owner.map_genesis_receipt()
	_expect(bool(Genesis.validation_report(source).get("valid", false)), "%s full native Genesis remains valid" % label)
	var authoritative_before := _authority_bytes(owner)
	var full_default := owner.call("_player_map_receipt") as Dictionary
	var full_explicit := owner.call("_player_map_receipt", false) as Dictionary
	var narrow := owner.call("_player_map_receipt", true) as Dictionary
	_expect(_same(full_default, full_explicit), "%s default full getter remains exact" % label)
	var expected_full := source.duplicate(true)
	expected_full["solar_state_by_region"] = owner.call("_solar_projection_by_region")
	expected_full["current_sun_direction"] = owner.get("_current_sun_direction")
	_expect(_same(full_default, expected_full), "%s full getter preserves complete receipt and sun" % label)
	for field in GENESIS_FIELDS:
		_expect(narrow.has(field) == source.has(field), "%s %s presence matches native source" % [label, field])
		if source.has(field):
			_expect(_same(narrow.get(field), source.get(field)), "%s %s exact value" % [label, field])
	for field in OMITTED_FIELDS:
		_expect(not narrow.has(field), "%s skips unused %s" % [label, field])
	for field in narrow.keys():
		_expect(str(field) in GENESIS_FIELDS or str(field) == "solar_state_by_region", "%s narrow read has only adapter read fields" % label)
	_expect(_same(narrow.get("solar_state_by_region"), full_default.get("solar_state_by_region")), "%s current solar exact" % label)
	var local_id := owner.local_player_id()
	var facilities := owner.call("_public_facility_slots") as Array
	var legal := owner.legal_card_actions(local_id)
	var projection := _compare_projection(owner, local_id, facilities, legal, label + ".native")
	var snapshot := owner.player_snapshot(local_id)
	_expect(_same(snapshot.get("map_player_projection", {}), projection), "%s production player_snapshot uses exact narrow projection" % label)
	_expect(_authority_bytes(owner) == authoritative_before, "%s reads leave map/RNG/assets/facilities/solar/batch authority unchanged" % label)
	_test_detachment(owner, label)
	_test_changes(owner, region_count, local_id, label)
	_test_rejections(owner, local_id, facilities, legal, label)
	_measure_cost(owner, local_id, facilities, legal, label)
	_expect(_same(owner.map_genesis_receipt(), source), "%s map source and Genesis RNG remain unchanged after all checks" % label)
	owner.free()


func _compare_projection(owner: Node, viewer_id: String, facilities: Array, legal: Array, label: String) -> Dictionary:
	var full := owner.call("_player_map_receipt", false) as Dictionary
	var narrow := owner.call("_player_map_receipt", true) as Dictionary
	var full_adapter := Adapter.new()
	var narrow_adapter := Adapter.new()
	var full_projection := full_adapter.adapt(viewer_id, full, facilities, legal)
	var narrow_projection := narrow_adapter.adapt(viewer_id, narrow, facilities, legal)
	_expect(not full_projection.is_empty() and not narrow_projection.is_empty(), "%s both projections adapt" % label)
	_expect(_same(full_projection, narrow_projection), "%s complete sealed projection byte parity" % label)
	_expect(bool(Adapter.validation_report(narrow_projection).get("valid", false)), "%s final map/privacy/fingerprint validation passes" % label)
	_expect(not Wire.contains_key_recursive(narrow_projection, Adapter.PRIVATE_KEYS), "%s private map fields stay hidden" % label)
	for region_id in narrow.get("region_ids", []) as Array:
		var full_popup := full_adapter.region_popup(str(region_id))
		var narrow_popup := narrow_adapter.region_popup(str(region_id))
		_expect(_same(full_popup, narrow_popup), "%s %s complete popup byte parity" % [label, region_id])
		_expect(bool(PopupDto.validation_report(narrow_popup).get("valid", false)), "%s %s popup validates" % [label, region_id])
	_expect(str(narrow_projection.get("map_fingerprint", "")) == str(full.get("map_fingerprint", "")), "%s native map fingerprint lineage unchanged" % label)
	_parity_rows.append({"case": label, "projection_fingerprint": narrow_projection.get("projection_fingerprint", ""), "projection_bytes": var_to_bytes(narrow_projection).size(), "region_count": narrow_projection.get("region_count", 0)})
	return narrow_projection


func _test_detachment(owner: Node, label: String) -> void:
	var original: Dictionary = owner.map_genesis_receipt()
	var original_solar := owner.call("_solar_projection_by_region") as Dictionary
	var narrow := owner.call("_player_map_receipt", true) as Dictionary
	var ids := narrow.get("region_ids", []) as Array
	var first_id := str(ids[0])
	ids.append("region.detached")
	(narrow.get("terrain_by_region", {}) as Dictionary)[first_id] = "changed.detached"
	var neighbors := (narrow.get("adjacency_graph", {}) as Dictionary).get(first_id, []) as Array
	neighbors.append("region.detached")
	var solar_row := (narrow.get("solar_state_by_region", {}) as Dictionary).get(first_id, {}) as Dictionary
	solar_row["sunlit"] = not bool((original_solar.get(first_id, {}) as Dictionary).get("sunlit", false))
	_expect(_same(owner.map_genesis_receipt(), original), "%s narrow nested writes cannot mutate native source" % label)
	_expect(_same(owner.call("_solar_projection_by_region"), original_solar), "%s narrow solar writes cannot mutate live solar source" % label)
	var next := owner.call("_player_map_receipt", true) as Dictionary
	_expect((next.get("region_ids", []) as Array).size() == int(original.get("region_count", 0)), "%s subsequent narrow read has no retained caller edits" % label)
	var full := owner.call("_player_map_receipt") as Dictionary
	(full.get("microgrid", {}) as Dictionary)["detached_only"] = true
	_expect(_same(owner.map_genesis_receipt(), original), "%s full default stays detached too" % label)


func _test_changes(owner: Node, region_count: int, viewer_id: String, label: String) -> void:
	var facilities := Fixture.make_public_facilities(region_count)
	var legal := Fixture.make_legal_actions(region_count)
	var base := _compare_projection(owner, viewer_id, facilities, legal, label + ".public_fixture")
	var changed_facilities := facilities.duplicate(true)
	(changed_facilities[0] as Dictionary)["rank"] = 2
	(changed_facilities[0] as Dictionary)["damage_points"] = 1
	(changed_facilities[0] as Dictionary)["damage_revision"] = 1
	(changed_facilities[0] as Dictionary)["warehouse_stock"] = {"life": "PRIVATE_SENTINEL"}
	var facility_projection := _compare_projection(owner, viewer_id, changed_facilities, legal, label + ".facility_change")
	_expect(not _same(base, facility_projection), "%s changed public facility is observed on current read" % label)
	var changed_legal := legal.duplicate(true)
	(changed_legal[0] as Dictionary)["selection_revision"] = 7
	(changed_legal[0] as Dictionary)["expected_rank"] = 2
	var legal_projection := _compare_projection(owner, viewer_id, changed_facilities, changed_legal, label + ".legal_change")
	_expect(not _same(facility_projection, legal_projection), "%s changed legal action revision is observed on current read" % label)
	var original_sun: Vector3 = owner.get("_current_sun_direction") as Vector3
	owner.set("_current_sun_direction", -original_sun)
	var rotated_projection := _compare_projection(owner, viewer_id, changed_facilities, changed_legal, label + ".solar_change")
	_expect(not _same(legal_projection, rotated_projection), "%s changed native solar direction is observed on current read" % label)
	owner.set("_current_sun_direction", original_sun)
	var original: Dictionary = owner.map_genesis_receipt()
	var named := original.duplicate(true)
	var names := {}
	for region_id in named.get("region_ids", []) as Array:
		names[str(region_id)] = "Live Region " + str(region_id)
	named["display_name_by_region"] = names
	owner.set("_map_genesis_receipt", named)
	var named_projection := _compare_projection(owner, viewer_id, changed_facilities, changed_legal, label + ".optional_names")
	_expect(not _same(legal_projection, named_projection), "%s optional display names remain current" % label)
	var input := owner.call("_player_map_receipt", true) as Dictionary
	(input.get("display_name_by_region", {}) as Dictionary)[str((named.get("region_ids", []) as Array)[0])] = "detached"
	_expect(_same(owner.map_genesis_receipt(), named), "%s optional names are deep detached" % label)
	owner.set("_map_genesis_receipt", original)


func _test_rejections(owner: Node, viewer_id: String, facilities: Array, legal: Array, label: String) -> void:
	var original: Dictionary = owner.map_genesis_receipt()
	for kind in ["accepted", "authority_id", "validation_invalid", "validation_type"]:
		var rejected := original.duplicate(true)
		match kind:
			"accepted": rejected["accepted"] = false
			"authority_id": rejected["authority_id"] = "untrusted.map.authority"
			"validation_invalid": rejected["validation_summary"] = {"valid": false}
			"validation_type": rejected["validation_summary"] = "invalid"
		owner.set("_map_genesis_receipt", rejected)
		var narrow := owner.call("_player_map_receipt", true) as Dictionary
		_expect(narrow.is_empty(), "%s %s rejected before narrow read" % [label, kind])
		_expect(Adapter.new().adapt(viewer_id, narrow, facilities, legal).is_empty(), "%s %s cannot produce projection" % [label, kind])
		_expect(not (owner.call("_player_map_receipt", false) as Dictionary).is_empty(), "%s %s leaves full default semantics unchanged" % [label, kind])
	for kind in ["ruleset_id", "region_count", "map_fingerprint", "terrain"]:
		var malformed := original.duplicate(true)
		match kind:
			"ruleset_id": malformed["ruleset_id"] = "invalid"
			"region_count": malformed["region_count"] = int(original.get("region_count", 0)) + 1
			"map_fingerprint": malformed["map_fingerprint"] = "invalid"
			"terrain": (malformed.get("terrain_by_region", {}) as Dictionary)[str((malformed.get("region_ids", []) as Array)[0])] = "invalid"
		owner.set("_map_genesis_receipt", malformed)
		var full_adapter := Adapter.new()
		var narrow_adapter := Adapter.new()
		var full := full_adapter.adapt(viewer_id, owner.call("_player_map_receipt", false), facilities, legal)
		var narrow := narrow_adapter.adapt(viewer_id, owner.call("_player_map_receipt", true), facilities, legal)
		_expect(full.is_empty() and narrow.is_empty(), "%s malformed %s fails closed on both paths" % [label, kind])
		_expect(str(full_adapter.debug_snapshot().get("last_reason_code", "")) == str(narrow_adapter.debug_snapshot().get("last_reason_code", "")), "%s malformed %s exact rejection reason" % [label, kind])
	owner.set("_map_genesis_receipt", original)
	var valid := _compare_projection(owner, viewer_id, facilities, legal, label + ".recovered")
	var leaked := valid.duplicate(true)
	var first_region := (leaked.get("regions", []) as Array)[0] as Dictionary
	first_region["ai_plan"] = "PRIVATE_SENTINEL"
	leaked = Wire.sealed_copy(leaked, "projection_fingerprint")
	_expect(not bool(Adapter.validation_report(leaked).get("valid", true)), "%s final private-field validation still rejects sealed leak" % label)
	var tampered := valid.duplicate(true)
	tampered["projection_fingerprint"] = "0".repeat(64)
	_expect(not bool(Adapter.validation_report(tampered).get("valid", true)), "%s final projection fingerprint validation still rejects tamper" % label)


func _authority_bytes(owner: Node) -> PackedByteArray:
	return var_to_bytes({
		"map": owner.map_genesis_receipt(), "sun": owner.get("_current_sun_direction"),
		"asset_state": owner.get("_asset_state"), "facility_state": owner.get("_facility_state"),
		"solar_state": owner.get("_solar_state"), "region_sunlit": owner.get("_region_sunlit"),
		"batch_number": owner.get("_batch_number"),
	})


func _measure_cost(owner: Node, viewer_id: String, facilities: Array, legal: Array, label: String) -> void:
	var full_receipt_samples: Array = []
	var narrow_receipt_samples: Array = []
	var full_adapt_samples: Array = []
	var narrow_adapt_samples: Array = []
	var adapter := Adapter.new()
	for narrow in [false, true]:
		adapter.adapt(viewer_id, owner.call("_player_map_receipt", narrow), facilities, legal)
	for sample in range(COST_SAMPLES):
		var order := [false, true] if sample % 2 == 0 else [true, false]
		for narrow in order:
			var started := Time.get_ticks_usec()
			for _iteration in range(RECEIPT_ITERATIONS):
				owner.call("_player_map_receipt", narrow)
			var per_read_us := float(Time.get_ticks_usec() - started) / RECEIPT_ITERATIONS
			(narrow_receipt_samples if narrow else full_receipt_samples).append(per_read_us)
			started = Time.get_ticks_usec()
			for _iteration in range(ADAPT_ITERATIONS):
				adapter.adapt(viewer_id, owner.call("_player_map_receipt", narrow), facilities, legal)
			var per_adapt_us := float(Time.get_ticks_usec() - started) / ADAPT_ITERATIONS
			(narrow_adapt_samples if narrow else full_adapt_samples).append(per_adapt_us)
	var full_bytes := var_to_bytes(owner.call("_player_map_receipt", false)).size()
	var narrow_bytes := var_to_bytes(owner.call("_player_map_receipt", true)).size()
	var full_receipt_median := _median(full_receipt_samples)
	var narrow_receipt_median := _median(narrow_receipt_samples)
	var full_adapt_median := _median(full_adapt_samples)
	var narrow_adapt_median := _median(narrow_adapt_samples)
	_cost_rows.append({
		"case": label, "full_receipt_native_bytes": full_bytes, "narrow_receipt_native_bytes": narrow_bytes,
		"full_receipt_us_samples": full_receipt_samples, "narrow_receipt_us_samples": narrow_receipt_samples,
		"full_receipt_median_us": full_receipt_median, "narrow_receipt_median_us": narrow_receipt_median,
		"receipt_saved_percent": 100.0 * (1.0 - narrow_receipt_median / maxf(1.0, full_receipt_median)),
		"full_receipt_and_adapt_us_samples": full_adapt_samples, "narrow_receipt_and_adapt_us_samples": narrow_adapt_samples,
		"full_receipt_and_adapt_median_us": full_adapt_median, "narrow_receipt_and_adapt_median_us": narrow_adapt_median,
		"receipt_and_adapt_saved_percent": 100.0 * (1.0 - narrow_adapt_median / maxf(1.0, full_adapt_median)),
	})


func _median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[int(sorted.size() / 2)])


func _same(a: Variant, b: Variant) -> bool:
	return var_to_bytes(a) == var_to_bytes(b)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
