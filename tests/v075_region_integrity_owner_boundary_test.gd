extends SceneTree

const RuntimeOwner := preload(
	"res://scripts/v075_runtime/v075_runtime_owner.gd"
)
const CombatOwner := preload(
	"res://scripts/v075/runtime/v075_combat_runtime_owner.gd"
)
const FacilityCore := preload(
	"res://scripts/v074/facility/v074_facility_runtime_core.gd"
)
const FacilityDamageBridge := preload(
	"res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd"
)
const DamageIntent := preload(
	"res://scripts/v075/combat/facility_combat_damage_intent_v1.gd"
)
const RegionIntegrityAdapter := preload(
	"res://scripts/v075/region/v075_region_integrity_planet_presentation_adapter_v1.gd"
)
const LegacyPlanetAdapter := preload(
	"res://scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd"
)

var _checks := 0
var _failures: Array[String] = []
var _sequence := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var runtime := RuntimeOwner.new()
	var combat := CombatOwner.new()
	root.add_child(runtime)
	root.add_child(combat)
	_expect(
		bool(runtime.bind_combat_owner(combat).get("accepted", false)),
		"production runtime binds its combat owner"
	)
	_expect(
		bool(runtime.start_new_game(
			4,
			25102026,
			true,
			true,
			{
				"map_seed": 25102026,
				"region_count": 16,
				"geography_complexity": "STANDARD",
				"land_ocean_profile": "BALANCED",
			}
		).get("accepted", false)),
		"production V075 runtime starts"
	)

	var player_id := str(runtime.get("_local_player_id"))
	var region_ids := runtime.call("_runtime_region_ids") as Array
	_expect(not player_id.is_empty() and not region_ids.is_empty(), "runtime exposes a local player and map regions")
	if player_id.is_empty() or region_ids.is_empty():
		await _cleanup(runtime, combat)
		_finish()
		return
	var region_id := str(region_ids[0])
	var empty_a := FacilityCore.build_empty_slot(
		region_id, 1, "factory", "life", 1
	)
	var empty_b := FacilityCore.build_empty_slot(
		region_id, 1, "market", "energy", 1
	)
	var slot_a := _occupied(
		empty_a,
		"facility.integrity.owner.a",
		1,
		player_id,
		1,
		0,
		0
	)
	var slots: Array = [slot_a, empty_b]
	var bridge := _bridge_for(slots, player_id)
	_expect(
		not bridge.is_empty(),
		"real FacilityDamageBridge accepts the focused production slot state"
	)
	_set_runtime_facilities(runtime, slots, bridge)
	_expect(
		_region_values(runtime, region_id) == [4, 4, 10000, 0],
		"new rank-I facility enters the formal owner projection as 4/4"
	)
	_expect(
		_has_empty_region(
			(runtime.call("_v075_region_integrity_projection") as Dictionary).get(
				"regions", []
			) as Array,
			region_id
		),
		"formal owner projection keeps regions without facilities explicitly empty"
	)

	var damage_intent := DamageIntent.build(
		"effect.integrity.owner.damage",
		str(slot_a.get("facility_id", "")),
		int(slot_a.get("facility_generation", 0)),
		2,
		"monster_ground_trample",
		"combat.integrity.owner.damage"
	)
	var damaged := FacilityDamageBridge.apply_intent(bridge, damage_intent)
	var replay := FacilityDamageBridge.apply_intent(
		damaged.get("state", {}) as Dictionary,
		damage_intent
	)
	_expect(
		bool(damaged.get("accepted", false))
			and not bool(damaged.get("duplicate", true))
			and bool(replay.get("accepted", false))
			and bool(replay.get("duplicate", false))
			and replay.get("state", {}) == damaged.get("state", {})
			and int(((replay.get("state", {}) as Dictionary).get(
				"receipt_journal", {}
			) as Dictionary).size()) == 1,
		"same receipt replay is idempotent in the real bridge journal"
	)
	slots = (replay.get("facility_slots", []) as Array).duplicate(true)
	bridge = (replay.get("state", {}) as Dictionary).duplicate(true)
	_set_runtime_facilities(runtime, slots, bridge)
	_expect(
		_region_values(runtime, region_id) == [2, 4, 5000, 0],
		"real bridge damage immediately lowers the formal owner projection"
	)

	var damaged_a := _slot(slots, "factory", "life")
	var repaired_a := _occupied(
		damaged_a,
		str(damaged_a.get("facility_id", "")),
		int(damaged_a.get("facility_generation", 0)) + 1,
		player_id,
		1,
		int(damaged_a.get("damage_revision", 0)) + 1,
		0
	)
	slots = _replace(slots, repaired_a)
	bridge = _rebase(bridge, slots, player_id)
	_set_runtime_facilities(runtime, slots, bridge)
	_expect(
		_region_values(runtime, region_id) == [4, 4, 10000, 0],
		"repair authority output restores the formal owner projection"
	)

	var upgraded_a := _occupied(
		repaired_a,
		str(repaired_a.get("facility_id", "")),
		int(repaired_a.get("facility_generation", 0)) + 1,
		player_id,
		2,
		int(repaired_a.get("damage_revision", 0)),
		0
	)
	slots = _replace(slots, upgraded_a)
	bridge = _rebase(bridge, slots, player_id)
	_set_runtime_facilities(runtime, slots, bridge)
	_expect(
		_region_values(runtime, region_id) == [8, 8, 10000, 0],
		"upgrade changes the retained denominator from 4 to 8"
	)

	var slot_b := _occupied(
		empty_b,
		"facility.integrity.owner.b",
		1,
		player_id,
		1,
		0,
		0
	)
	slots = _replace(slots, slot_b)
	bridge = _rebase(bridge, slots, player_id)
	_set_runtime_facilities(runtime, slots, bridge)
	_expect(
		_region_values(runtime, region_id) == [12, 12, 10000, 0],
		"new construction adds its existing rank-I HP to the denominator"
	)

	var destroy_intent := DamageIntent.build(
		"effect.integrity.owner.destroy",
		str(upgraded_a.get("facility_id", "")),
		int(upgraded_a.get("facility_generation", 0)),
		8,
		"monster_basic_attack",
		"combat.integrity.owner.destroy"
	)
	var destroyed := FacilityDamageBridge.apply_intent(bridge, destroy_intent)
	slots = (destroyed.get("facility_slots", []) as Array).duplicate(true)
	bridge = (destroyed.get("state", {}) as Dictionary).duplicate(true)
	_set_runtime_facilities(runtime, slots, bridge)
	_expect(
		bool(destroyed.get("accepted", false))
			and bool((destroyed.get("receipt", {}) as Dictionary).get(
				"facility_destroyed", false
			))
			and _region_values(runtime, region_id) == [4, 12, 3333, 1],
		"destroyed rank-II slot stays in the retained denominator"
	)

	var destroyed_a := _slot(slots, "factory", "life")
	var rebuilt_a := _occupied(
		destroyed_a,
		"facility.integrity.owner.a.rebuilt",
		1,
		player_id,
		2,
		0,
		0
	)
	slots = _replace(slots, rebuilt_a)
	bridge = _rebase(bridge, slots, player_id)
	_set_runtime_facilities(runtime, slots, bridge)
	_expect(
		_region_values(runtime, region_id) == [12, 12, 10000, 0],
		"rebuild replaces the tombstone instead of double-counting it"
	)

	runtime.call("_invalidate_v075_snapshot_caches")
	var first_snapshot := runtime.call("player_snapshot", player_id) as Dictionary
	var cache_before := runtime.get("_v075_player_snapshot_cache_by_viewer") as Dictionary
	var perf_before := runtime.call("combat_projection_performance_snapshot") as Dictionary
	var hit_before := int((perf_before.get(
		"player_snapshot_cache_hit", {}
	) as Dictionary).get("count", 0))
	var cached_generation := int(runtime.get("_v075_snapshot_generation"))
	var cached_snapshot_before := first_snapshot.duplicate(true)
	var damaged_rebuilt := _occupied(
		rebuilt_a,
		str(rebuilt_a.get("facility_id", "")),
		int(rebuilt_a.get("facility_generation", 0)),
		player_id,
		2,
		int(rebuilt_a.get("damage_revision", 0)) + 1,
		2
	)
	slots = _replace(slots, damaged_rebuilt)
	bridge = _rebase(bridge, slots, player_id)
	_set_runtime_facilities(runtime, slots, bridge)
	var second_snapshot := runtime.call("player_snapshot", player_id) as Dictionary
	var perf_after := runtime.call("combat_projection_performance_snapshot") as Dictionary
	var hit_after := int((perf_after.get(
		"player_snapshot_cache_hit", {}
	) as Dictionary).get("count", 0))
	_expect(
		not first_snapshot.is_empty()
			and not second_snapshot.is_empty()
			and cache_before.has(player_id)
			and int(runtime.get("_v075_snapshot_generation")) == cached_generation
			and hit_after == hit_before + 1,
		"second production player snapshot takes the existing cache-hit path"
	)
	_expect(
		_snapshot_region_values(cached_snapshot_before, region_id) == [12, 12, 10000, 0]
			and _snapshot_region_values(second_snapshot, region_id) == [10, 12, 8333, 0],
		"cache hit recomputes region_solar after HP changes instead of serving stale rows"
	)

	var old_adapter := LegacyPlanetAdapter.new()
	runtime.set("_planet_presentation_adapter", old_adapter)
	runtime.call("_reset_runtime")
	var reset_adapter := runtime.get("_planet_presentation_adapter") as RefCounted
	var reset_projection := runtime.call("_v075_region_integrity_projection") as Dictionary
	_expect(
		reset_adapter != null
			and reset_adapter.get_script() == RegionIntegrityAdapter
			and str(reset_projection.get("status", "")) == "ready"
			and (reset_projection.get("regions", []) as Array).is_empty()
			and (runtime.get("_facility_damage_bridge_state") as Dictionary).is_empty(),
		"runtime reset replaces the inherited legacy adapter with the V075 integrity adapter"
	)

	await _cleanup(runtime, combat)
	_finish()


func _set_runtime_facilities(runtime: Node, slots: Array, bridge: Dictionary) -> void:
	runtime.set("_facility_slots", slots.duplicate(true))
	runtime.set("_facility_damage_bridge_state", bridge.duplicate(true))


func _bridge_for(slots: Array, player_id: String) -> Dictionary:
	var state := _facility_state(slots, player_id)
	return FacilityDamageBridge.create_state(state)


func _rebase(bridge: Dictionary, slots: Array, player_id: String) -> Dictionary:
	var state := _facility_state(slots, player_id)
	return FacilityDamageBridge.rebase_state(bridge, state)


func _facility_state(slots: Array, player_id: String) -> Dictionary:
	_sequence += 1
	return FacilityCore.lock_batch(
		"batch.integrity.owner.%03d" % _sequence,
		[player_id],
		[player_id],
		{player_id: []},
		slots
	)


func _occupied(
	source: Dictionary,
	facility_id: String,
	facility_generation: int,
	owner_id: String,
	rank: int,
	damage_revision: int,
	damage_points: int
) -> Dictionary:
	return FacilityCore.build_occupied_slot(
		str(source.get("region_id", "")),
		int(source.get("region_revision", 0)) + 1,
		str(source.get("facility_type", "")),
		str(source.get("industry_id", "")),
		int(source.get("slot_generation", 0)) + 1,
		facility_id,
		facility_generation,
		owner_id,
		rank,
		damage_revision,
		damage_points,
		str(source.get("solar_efficiency_state", "dark"))
	)


func _replace(slots: Array, replacement: Dictionary) -> Array:
	var result := slots.duplicate(true)
	for index in range(result.size()):
		var current := result[index] as Dictionary
		if (
			str(current.get("region_id", "")) == str(replacement.get("region_id", ""))
			and str(current.get("facility_type", "")) == str(replacement.get("facility_type", ""))
			and str(current.get("industry_id", "")) == str(replacement.get("industry_id", ""))
		):
			result[index] = replacement.duplicate(true)
			return result
	result.append(replacement.duplicate(true))
	return result


func _slot(slots: Array, facility_type: String, industry_id: String) -> Dictionary:
	for value in slots:
		var slot := value as Dictionary
		if (
			str(slot.get("facility_type", "")) == facility_type
			and str(slot.get("industry_id", "")) == industry_id
		):
			return slot.duplicate(true)
	return {}


func _region_values(runtime: Node, region_id: String) -> Array:
	var projection := runtime.call("_v075_region_integrity_projection") as Dictionary
	for value in projection.get("regions", []) as Array:
		var row := value as Dictionary
		if str(row.get("region_id", "")) == region_id:
			return [
				int(row.get("retained_current_hp", -1)),
				int(row.get("retained_max_hp", -1)),
				int(row.get("retained_integrity_basis_points", -1)),
				int(row.get("retained_destroyed_slot_count", -1)),
			]
	return []


func _snapshot_region_values(snapshot: Dictionary, region_id: String) -> Array:
	for value in snapshot.get("region_solar", []) as Array:
		var row := value as Dictionary
		if str(row.get("region_id", "")) == region_id:
			return [
				int(row.get("region_integrity_current_hp", -1)),
				int(row.get("region_integrity_max_hp", -1)),
				int(row.get("region_integrity_basis_points", -1)),
				int(row.get("retained_destroyed_slot_count", -1)),
			]
	return []


func _has_empty_region(rows: Array, excluded_region_id: String) -> bool:
	for value in rows:
		var row := value as Dictionary
		if (
			str(row.get("region_id", "")) != excluded_region_id
			and str(row.get("retained_status", "")) == "empty"
			and row.get("retained_current_hp") == 0
			and row.get("retained_max_hp") == 0
		):
			return true
	return false


func _cleanup(runtime: Node, combat: Node) -> void:
	combat.queue_free()
	runtime.queue_free()
	await process_frame
	await process_frame


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error("V075_REGION_INTEGRITY_OWNER_BOUNDARY_TEST_FAIL|%s" % message)


func _finish() -> void:
	var status := "PASS" if _failures.is_empty() else "FAIL"
	print(
		"V075_REGION_INTEGRITY_OWNER_BOUNDARY_TEST|status=%s|checks=%d|failures=%d"
		% [status, _checks, _failures.size()]
	)
	quit(0 if _failures.is_empty() else 1)
