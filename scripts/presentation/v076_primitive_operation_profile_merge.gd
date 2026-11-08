extends RefCounted

# Bounded diagnostic aggregation only. Does not create native gameplay DTOs.
static func collect(
	base: Dictionary,
	dbg_instances: Array,
	ai_adapters: Array,
	adapter_keys: Array,
	track: Object = null
) -> Dictionary:
	var result := base.duplicate(true)
	for native_variant in dbg_instances:
		var native := native_variant as Object
		if not is_instance_valid(native) or not native.has_method("resolution_operation_performance_snapshot"):
			continue
		_merge(result, native.call("resolution_operation_performance_snapshot") as Dictionary)
	for section in adapter_keys:
		result[section] = {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0}
	for adapter_variant in ai_adapters:
		var adapter := adapter_variant as Object
		if not is_instance_valid(adapter) or not adapter.has_method("adapt_operation_performance_snapshot"):
			continue
		_merge(result, adapter.call("adapt_operation_performance_snapshot") as Dictionary)
	if is_instance_valid(track) and track.has_method("acquisition_operation_performance_snapshot"):
		_merge(result, track.call("acquisition_operation_performance_snapshot") as Dictionary)
	return result

static func _merge(result: Dictionary, primitive: Dictionary) -> void:
	for section_variant in primitive.keys():
		var section := str(section_variant)
		var source := primitive.get(section, {}) as Dictionary
		var row := result.get(section, {"count": 0, "total_usec": 0, "last_usec": 0, "max_usec": 0}) as Dictionary
		row["count"] = int(row["count"]) + int(source.get("count", 0))
		row["total_usec"] = int(row["total_usec"]) + int(source.get("total_usec", 0))
		row["last_usec"] = int(source.get("last_usec", 0))
		row["max_usec"] = maxi(int(row["max_usec"]), int(source.get("max_usec", 0)))
		result[section] = row
