extends Node

# Independent data bench, never a gameplay Owner or an authority writer.
const Plan := preload("res://scripts/presentation/v076_facility_damage_plan.gd")
const Frozen := preload("res://scripts/presentation/v076_frozen_native_read_context.gd")
var _last_plan: Dictionary = {}
var _last_build_usec: int = 0


func build_detached_plan(input: Dictionary) -> Dictionary:
	var began: int = Time.get_ticks_usec()
	_last_plan = Plan.build(input)
	_last_build_usec = Time.get_ticks_usec() - began
	return _last_plan.duplicate(true)


func observer_summary() -> Dictionary:
	return {"bench_id": "v076.facility_damage_plan.data_bench.v1", "authority_writer": false, "last_build_usec": _last_build_usec, "last_plan_present": not _last_plan.is_empty()}
