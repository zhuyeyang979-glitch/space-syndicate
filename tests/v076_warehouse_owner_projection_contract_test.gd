extends SceneTree

# Component only: actual Owner projection consumes an explicit private-view
# fixture. This is not Main gameplay, physical stock validation or visual QA.
const Owner := preload("res://scripts/v075_runtime/v075_runtime_owner.gd")
const Source := preload("res://scripts/v076/economy/v076_commodity_native_source_adapter.gd")
const Profile := preload("res://scripts/v076/economy/v076_commodity_chain_candidate_profile.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const A := "owner.alpha"
const B := "owner.beta"
var checks := 0
var failures: Array[String] = []

class ReadWatch:
	extends RefCounted
	var private_reads := 0
	func private_snapshot(_session: String, _viewer: String) -> Dictionary:
		private_reads += 1
		return {"accepted": false}

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var owner: Object = Owner.new()
	var watch := ReadWatch.new()
	var players: Array[String] = [A, B]
	owner.set("_player_ids", players)
	owner.set("_v076_commodity_policy", Profile.PROFILE_ID)
	owner.set("_v076_commodity_core", watch)
	owner.set("_v076_commodity_bridge", watch)
	_expect(owner.get("_player_ids") == players and owner.get("_v076_commodity_core") == watch, "fixture sets actual typed members")
	var slot := {"slot_id": "slot.w", "facility_id": "facility.w", "facility_generation": 2, "slot_generation": 2, "owner_id": A, "facility_type": "warehouse", "industry_id": "industry", "region_id": "region.003", "region_revision": 1, "rank": 2, "damage_revision": 0, "occupancy": "occupied"}
	slot = Warehouse.decorate_slot(slot, "sunlit")
	var profile := {"capacity_quanta": int(slot.capacity) * Profile.QUANTITY_SCALE, "ingress_rate_numerator": int(slot.ingress_throughput) * Profile.QUANTITY_SCALE, "egress_rate_numerator": int(slot.egress_throughput) * Profile.QUANTITY_SCALE, "rate_denominator": 60 * Profile.TICKS_PER_SECOND, "source_ref": "explicit_component_native_slot_unit_mapping"}
	var adapted: Dictionary = Source.warehouse_buffer_fact(slot, profile)
	_expect(bool(adapted.get("accepted", false)), "actual Source accepts actual V074 decorated slot")
	var buffer := adapted.get("warehouse_buffer", {}) as Dictionary
	var rival := buffer.duplicate(true)
	rival["owner_id"] = B
	rival["facility_id"] = "facility.rival"
	var stock := {"owner_id": A, "facility_id": "facility.w", "facility_generation": 2, "available_quanta": 1250, "received_quanta": 1500, "sold_quanta": 250, "destroyed_quanta": 0}
	var stale := stock.duplicate(true)
	stale["facility_generation"] = 1
	stale["available_quanta"] = 999999
	var foreign := stock.duplicate(true)
	foreign["owner_id"] = B
	foreign["available_quanta"] = 888888
	var view := {"accepted": true, "owner_id": A, "warehouse_buffers": [buffer, rival], "stocks": [stock, stale, foreign]}
	var before := var_to_bytes(view)
	var out: Dictionary = owner.call("_v076_commodity_facility_projection", view, A)
	_expect(out.size() == 1 and out.has("facility.w") and not out.has("facility.rival"), "only current viewer warehouse projected")
	var row := out.get("facility.w", {}) as Dictionary
	_expect(int(row.get("stock_available_quanta", -1)) == 1250 and int(row.get("stock_received_quanta", -1)) == 1500 and int(row.get("stock_sold_quanta", -1)) == 250, "own current-generation physical stock only")
	_expect(int(row.get("capacity_quanta", -1)) == 400000 and int(row.get("ingress_rate_numerator", -1)) == 200000 and int(row.get("egress_rate_numerator", -1)) == 200000, "real L2 sunlit values; capacity not doubled")
	_expect(int(row.get("rate_denominator", -1)) == 1200 and int(row.get("quantity_scale", -1)) == 1000 and int(row.get("ticks_per_minute", -1)) == 1200, "explicit candidate units accompany DTO")
	_expect(watch.private_reads == 0, "same private read reused without additional Core call")
	_expect(var_to_bytes(view) == before, "projection does not mutate input facts")
	row["stock_available_quanta"] = 777
	_expect(var_to_bytes(view) == before, "output detached from private authority data")
	_expect((owner.call("_v076_commodity_facility_projection", view, B) as Dictionary).is_empty(), "mismatched viewer fails closed")
	_expect((owner.call("_v076_commodity_facility_projection", view, "unknown.owner") as Dictionary).is_empty(), "unknown viewer fails closed")
	var refused := view.duplicate(true)
	refused["accepted"] = false
	_expect((owner.call("_v076_commodity_facility_projection", refused, A) as Dictionary).is_empty(), "rejected Core view fails closed")
	owner.set("_v076_commodity_policy", "legacy")
	_expect((owner.call("_v076_commodity_facility_projection", view, A) as Dictionary).is_empty(), "standard legacy gets no candidate quantities")
	_expect(watch.private_reads == 0, "all projection branches remain read-only and call-neutral")
	if owner is Node:
		(owner as Node).free()
	print("V076_WAREHOUSE_OWNER_PROJECTION|status=%s|checks=%d|failures=%d|natural_gameplay=false|visual_acceptance=false" % ["PASS" if failures.is_empty() else "FAIL", checks, failures.size()])
	for failure in failures:
		print("FAIL " + failure)
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)
